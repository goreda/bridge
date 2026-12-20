// Controller/Session.swift
// Player session: barrier adapter, context, drain plan, file transport, native sink, pipe drain and runtime resources.
// Uses: Foundation, Darwin, Glibc
// Engine: none
import Foundation
import Darwin
#if canImport(Glibc)
import Glibc
#endif

// MARK: - PlayerSessionBarrierAdapter.swift

/// Serialized bridge from real per-child evidence to the helper's one-bit drain.
/// Run on a lifecycle worker, never the AppKit main queue. This owns no child
/// termination policy and must be called before admitting or launching a child.
protocol PlayerSessionFileCommands:AnyObject {
    func begin(token:String,pid:Int32,producers:[String])throws
    func register(token:String,producer:String)throws
    func setClosing(token:String)throws
    func markDrained(token:String,producer:String)throws
    func publish(token:String,crash:Bool)throws->String
}
final class PlayerSessionBarrierAdapter {
    enum Failure:Error {case invalidRegistration,closed,barriersPending,invalidEvidence}
    private let lock=NSRecursiveLock()
    private let plan:PlayerSessionDrainPlan
    private let files:PlayerSessionFileCommands
    let token:String
    let diagnostic:PlayerSessionDrainPlan.Producer
    private var closing=false
    private var finalized=false
    private var sent:Set<UUID>=[]
    init(files:PlayerSessionFileCommands,pid:Int32)throws {
        let p=PlayerSessionDrainPlan()
        plan=p;self.files=files;token=p.session.uuidString.replacingOccurrences(of:"-",with:"").lowercased()
        diagnostic=p.register(kind:"diagnostic",barriers:["queue-drained"])!
        try files.begin(token:token,pid:pid,producers:[diagnostic.id.uuidString])
    }
    func register(kind:String,barriers:Set<String>)throws->PlayerSessionDrainPlan.Producer {
        lock.lock();defer{lock.unlock()}
        guard !closing,!finalized else{throw Failure.closed}
        guard !kind.isEmpty,!barriers.isEmpty,!barriers.contains("") else{throw Failure.invalidRegistration}
        let id=UUID()
        // Register externally before adding native pending state. A refused
        // registration cannot leave a phantom native producer behind.
        try files.register(token:token,producer:id.uuidString)
        guard let p=plan.register(kind:kind,barriers:barriers,id:id) else{throw Failure.invalidRegistration}
        return p
    }
    func observe(_ barrier:String,producer:PlayerSessionDrainPlan.Producer)throws {
        lock.lock();defer{lock.unlock()}
        guard !finalized,plan.observed(barrier,producer:producer) else{throw Failure.invalidEvidence}
        if closing {try flushReady()}
    }
    func close()throws {
        lock.lock();defer{lock.unlock()}
        guard !finalized else{throw Failure.closed}
        if !closing {
            try files.setClosing(token:token)
            precondition(plan.beginClose());closing=true
        }
        try flushReady()
    }
    private func flushReady()throws {
        for p in plan.satisfiedProducers() where !sent.contains(p.id) {
            try files.markDrained(token:token,producer:p.id.uuidString)
            sent.insert(p.id)
        }
    }
    func evidenceSatisfied(excludingKinds:Set<String> = [])->Bool {
        lock.lock();defer{lock.unlock()}
        return plan.allSatisfied(excludingKinds:excludingKinds)
    }
    func finish(crash:Bool=false)throws->String {
        lock.lock();defer{lock.unlock()}
        guard !finalized else{throw Failure.closed}
        if !crash {
            guard closing,plan.allSatisfied else{throw Failure.barriersPending}
            try flushReady()
        }
        // A failed publication is retryable. Do not retire native state first.
        let path=try files.publish(token:token,crash:crash)
        guard plan.finish(crash:crash) != nil else{throw Failure.barriersPending}
        finalized=true;return path
    }
}

// MARK: - PlayerSessionContext.swift

/// One player-process capture. Internal roots are not the output: every close
/// publishes this player's own timecoded ZIP under the archive parent.
final class PlayerSessionContext {
    static let shared:PlayerSessionContext? = {
        guard let resources=Bundle.main.resourceURL else{return nil}
        do {return try PlayerSessionContext(resources:resources,pid:ProcessInfo.processInfo.processIdentifier)}
        catch {NSLog("[GOR] player log capture unavailable: %@",String(describing:error));return nil}
    }()
    private let directReader=DispatchQueue(label:"gor.player-session.direct",qos:.utility)
    private let directDone=DispatchSemaphore(value:0)
    private var directSink:PlayerSessionNativeSink?
    private var directPipe:Pipe?
    private var directProducer:PlayerSessionDrainPlan.Producer?
    private var directFailure:Error?
    private let sinkLock=NSRecursiveLock()
    private var sharedRawSinks:[String:PlayerSessionNativeSink]=[:]
    private let closeQueue=DispatchQueue(label:"gor.player-session.close",qos:.utility)
    let transport:PlayerSessionFileTransport
    let adapter:PlayerSessionBarrierAdapter
    var token:String {adapter.token}
    var rawRoot:URL {transport.rawRoot}
    /// All temporary resources of this player map here. Never allocates a new
    /// context or id; shared is constructed before startup cleanup/producer run.
    func path(_ original:String)->String {
        rawRoot.appendingPathComponent(URL(fileURLWithPath:original).lastPathComponent).path
    }
    init(resources:URL,pid:Int32)throws {
        let files=try PlayerSessionFileTransport(resources:resources)
        let barriers=try PlayerSessionBarrierAdapter(files:files,pid:pid)
        transport=files;adapter=barriers
    }
    @discardableResult static func appendAppRow(_ data:Data)->Bool {
        guard let context=shared else{return false}
        do {try context.transport.appendAppRow(data);return true}catch {return false}
    }
    @discardableResult func writeAux(name:String,data:Data)->Bool {
        guard ["av-session.jsonl","input-session.jsonl"].contains(name) else{return false}
        do {_ = try sharedSink(name:name).append(data);return true}catch {return false}
    }
    /// One immutable raw-file owner for the entire player lifetime, independent
    /// of WT child generations. Each child still owns its own exit/EOF proof.
    /// Callers append synchronously but MUST NOT drain this shared sink.
    func sharedSink(name:String)throws->PlayerSessionNativeSink {
        sinkLock.lock();defer{sinkLock.unlock()}
        if let sink=sharedRawSinks[name] {return sink}
        let p=try register(kind:"raw-file",barriers:["queue-drained"])
        let sink=try makeSink(name:name,producer:p,acknowledgeDrain:{ [self] in
            try observe("queue-drained",producer:p)
        })
        sharedRawSinks[name]=sink;return sink
    }
    /// Called once before any stdout/stderr producer starts. No second writer
    /// process, no shared file fallback, no unbounded queued Data.
    func startDirectCapture()throws {
        let producer=try register(kind:"direct",barriers:["pipe-eof-tail"])
        let sink=try makeSink(name:"gor_direct.log",producer:producer,acknowledgeDrain:{ [self] in
            try observe("pipe-eof-tail",producer:producer)
        })
        let pipe=Pipe()
        directSink=sink;directPipe=pipe;directProducer=producer
        directReader.async { [self] in
            defer {directDone.signal()}
            var failed=false
            do {
                while true {
                    let consumeChunk = { () throws -> Bool in
                        let bytes=try PlayerSessionPipeDrain.readAvailableChunk(pipe.fileHandleForReading)
                        if bytes.isEmpty { return false }
                        if !failed {
                            do {_ = try sink.append(bytes)}catch {self.directFailure=error;failed=true}
                        }
                        return true
                    }
                    #if canImport(ObjectiveC)
                    let more = try autoreleasepool(invoking: consumeChunk)
                    #else
                    let more = try consumeChunk()
                    #endif
                    if !more { break }
                }
                // All chunks, including the final non-newline bytes, have been
                // consumed synchronously before the EOF/queue acknowledgment.
                if !failed {try sink.drain()}
            }catch {directFailure=error}
        }
        fflush(stdout);fflush(stderr)
        guard dup2(pipe.fileHandleForWriting.fileDescriptor,STDOUT_FILENO)>=0,
              dup2(pipe.fileHandleForWriting.fileDescriptor,STDERR_FILENO)>=0 else {throw PlayerSessionNativeSink.Failure.io}
        try pipe.fileHandleForWriting.close()
    }
    /// Lifecycle worker only. Missing producer evidence never becomes success.
    /// Failure leaves raw owned and lets the external death watcher publish an
    /// explicitly incomplete crash ZIP after the app can no longer write.
    func finishAfterProducerShutdown(drainDiagnostics:@escaping ()throws->Void,
                                     completion:@escaping(Result<String,Error>)->Void) {
        closeQueue.async { [self] in
            do {
                try adapter.close()
                // Child parsers still print their final rows into direct/diag.
                // Prove every child exit+EOF+tail BEFORE closing those sinks.
                let childrenDeadline=Date().addingTimeInterval(2)
                while !adapter.evidenceSatisfied(excludingKinds:["diagnostic","direct","raw-file"]),Date()<childrenDeadline {Thread.sleep(forTimeInterval:0.01)}
                guard adapter.evidenceSatisfied(excludingKinds:["diagnostic","direct","raw-file"]) else{throw PlayerSessionBarrierAdapter.Failure.barriersPending}
                fflush(stdout);fflush(stderr)
                let null=open("/dev/null",O_WRONLY)
                guard null>=0 else{throw PlayerSessionNativeSink.Failure.io}
                _ = dup2(null,STDOUT_FILENO);_ = dup2(null,STDERR_FILENO);close(null)
                if directPipe != nil {
                    directDone.wait()
                    if let directFailure {throw directFailure}
                }
                try drainDiagnostics()
                // Metadata is cheap; real pipe and queue owners deliver their
                // own evidence. No sleep is accepted as an EOF acknowledgment.
                let deadline=Date().addingTimeInterval(2)
                while Date()<deadline {
                    if adapter.evidenceSatisfied(excludingKinds:["raw-file"]) {
                        sinkLock.lock()
                        let sinks=Array(sharedRawSinks.values)
                        sinkLock.unlock()
                        for sink in sinks {try sink.drain()}
                    }
                    do {completion(.success(try adapter.finish()));return}
                    catch PlayerSessionBarrierAdapter.Failure.barriersPending {Thread.sleep(forTimeInterval:0.01)}
                }
                throw PlayerSessionBarrierAdapter.Failure.barriersPending
            }catch {completion(.failure(error))}
        }
    }
    func makeSink(name:String,producer:PlayerSessionDrainPlan.Producer,
                  acknowledgeDrain:@escaping ()throws->Void)throws->PlayerSessionNativeSink {
        let admission=try transport.admitNative(token:token,name:name,producer:producer.id.uuidString)
        return try PlayerSessionNativeSink(parent:rawRoot,admission:admission,commitStatus:{ [self] status in
            if status.capReached {try transport.nativeCapReached(token:token,name:name,producer:producer.id.uuidString)}
            if status.writeFailed {throw PlayerSessionNativeSink.Failure.io}
        },acknowledgeDrain:acknowledgeDrain)
    }
    /// For Node/child configuration only. No effect on another process's env.
    var childEnvironment:[String:String] {
        var env=ProcessInfo.processInfo.environment
        env["GOR_PLAYER_LOG_ROOT"]=rawRoot.path
        env["GOR_PLAYER_LOG_TOKEN"]=token
        return env
    }
    func register(kind:String,barriers:Set<String>)throws->PlayerSessionDrainPlan.Producer {
        try adapter.register(kind:kind,barriers:barriers)
    }
    func observe(_ barrier:String,producer:PlayerSessionDrainPlan.Producer)throws {
        try adapter.observe(barrier,producer:producer)
    }
    /// Admit only used files, before the raw producer is started.
    func admit(name:String,producer:PlayerSessionDrainPlan.Producer)throws {
        try transport.admit(token:token,name:name,producer:producer.id.uuidString)
    }
}

// MARK: - PlayerSessionDrainPlan.swift

///199bh: per-player immutable producer barriers. This file owns no UI or child
///termination policy. Callers must report actual exit/EOF/queue-barrier evidence.
final class PlayerSessionDrainPlan {
    struct Producer: Hashable {
        let session: UUID
        let id: UUID
        let kind: String
    }
    struct Finish {
        let session: UUID
        let complete: Bool
        let missing: [String]
    }
    private let lock=NSLock()
    let session: UUID
    private var closing=false
    private var finished=false
    private var producers:[Producer:Set<String>]=[:]
    private var required:[Producer:Set<String>]=[:]
    init(session:UUID=UUID()) {self.session=session}
    func register(kind:String,barriers:Set<String>,id:UUID=UUID())->Producer? {
        lock.lock();defer{lock.unlock()}
        guard !closing,!finished,!kind.isEmpty,!barriers.isEmpty else{return nil}
        let p=Producer(session:session,id:id,kind:kind)
        producers[p]=[];required[p]=barriers
        return p
    }
    func observed(_ barrier:String,producer:Producer)->Bool {
        lock.lock();defer{lock.unlock()}
        guard !finished,producer.session==session,
              required[producer]?.contains(barrier)==true else{return false}
        producers[producer,default:[]].insert(barrier)
        return true
    }
    func satisfiedProducers()->[Producer] {
        lock.lock();defer{lock.unlock()}
        return required.compactMap { p,wanted in wanted.isSubset(of:producers[p] ?? []) ? p:nil }
    }
    var allSatisfied:Bool {
        lock.lock();defer{lock.unlock()}
        return required.allSatisfy { p,wanted in wanted.isSubset(of:producers[p] ?? []) }
    }
    func allSatisfied(excludingKinds:Set<String>)->Bool {
        lock.lock();defer{lock.unlock()}
        return required.allSatisfy { p,wanted in
            excludingKinds.contains(p.kind) || wanted.isSubset(of:producers[p] ?? [])
        }
    }
    func beginClose()->Bool {
        lock.lock();defer{lock.unlock()}
        guard !closing,!finished else{return false}
        closing=true;return true
    }
    func finish(crash:Bool=false)->Finish? {
        lock.lock();defer{lock.unlock()}
        guard !finished,(closing || crash) else{return nil}
        let missing=required.flatMap {p,wanted in
            wanted.subtracting(producers[p] ?? []).map{p.kind+":"+p.id.uuidString+":"+$0}
        }.sorted()
        guard crash || missing.isEmpty else{return nil}
        finished=true
        return Finish(session:session,complete:!crash && missing.isEmpty,missing:missing)
    }
}

// MARK: - PlayerSessionFileTransport.swift

/// Launches the bundled disk-session helper directly, never through a shell.
/// All operations are serialized; begin must finish before any producer starts.
final class PlayerSessionFileTransport {
    enum Failure:Error {case missingHelper,helperFailed(Int32,String),outputTooLarge}
    private let helper:URL
    private(set) var rawRoot=URL(fileURLWithPath:"/dev/null",isDirectory:false)
    private var allocated=false
    private let queue=DispatchQueue(label:"gor.player-session.files",qos:.utility)
    init(resources:URL)throws {
        helper=resources.appendingPathComponent("player_session_log_cli.py")
        guard FileManager.default.isReadableFile(atPath:helper.path) else{throw Failure.missingHelper}
    }
    private func perform(_ arguments:[String],input:Data?=nil)throws->String {
        let p=Process(),output=Pipe(),stdin=Pipe()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/python3")
        p.arguments=[helper.path]+(allocated ? ["--root",rawRoot.path]:[])+arguments
        p.standardInput=input==nil ? FileHandle.nullDevice:stdin
        #if canImport(Darwin)
        if input != nil {_ = fcntl(stdin.fileHandleForWriting.fileDescriptor,F_SETNOSIGPIPE,1)}
        // Darwin-only: F_SETNOSIGPIPE existence/behavior is NOT proven by Linux runs.
        #endif
        p.standardOutput=output;p.standardError=output
        try p.run()
        var rowWriteFailed=false
        if let input {
            // Raw rows never ride on argv (visible to other local users). Exact
            // length framing (LEN\nPAYLOAD): the helper validates the full
            // length before fanout, so a short write commits NO prefix.
            var framed=Data(String(input.count).utf8);framed.append(0x0a);framed.append(input)
            #if os(Linux)
            // Thread-scoped SIGPIPE guard: no global ignore. Block SIGPIPE on
            // THIS thread around the write, consume a pending one, restore.
            do{try writeAllGuarded(stdin.fileHandleForWriting.fileDescriptor,framed)}
            catch{rowWriteFailed=true}
            #else
            // Darwin: F_SETNOSIGPIPE (set above) + FileHandle.write. NOT
            // certified by Linux runs; Mac verification pending at Ops.
            do{try stdin.fileHandleForWriting.write(contentsOf:framed)}catch{rowWriteFailed=true}
            #endif
            try? stdin.fileHandleForWriting.close()
        }
        // Only bounded helper status, never a raw log stream. Drain while child
        // runs so a failure cannot deadlock waiting on a full pipe.
        var result=Data()
        while true {
            let data=output.fileHandleForReading.availableData
            if data.isEmpty {break}
            guard result.count+data.count<=65536 else {
                p.terminate();_=reapExitCode(p);throw Failure.outputTooLarge
            }
            result.append(data)
        }
        let code=reapExitCode(p)
        let text=String(data:result,encoding:.utf8) ?? "invalid helper output"
        if rowWriteFailed {throw Failure.helperFailed(-1,"row write incomplete")}
        guard code==0 else{throw Failure.helperFailed(code,text)}
        return text
    }

    #if os(Linux)
    /// Linux-only: write all bytes to the helper's stdin without SIGPIPE
    /// killing the process when the child closed its end early. SIGPIPE is
    /// blocked on the CALLING thread for the write's duration only (never a
    /// global ignore); a signal raised by this write is consumed before the
    /// previous mask is restored. EINTR retries; EPIPE/other -> typed throw.
    private func writeAllGuarded(_ fd:Int32,_ data:Data)throws {
        var block=sigset_t();sigemptyset(&block);sigaddset(&block,SIGPIPE)
        var before=sigset_t();_=sigpending(&before)
        let preExisting=sigismember(&before,SIGPIPE)==1
        var old=sigset_t()
        guard pthread_sigmask(SIG_BLOCK,&block,&old)==0 else {
            // Without the block a short write can kill the process: refuse.
            throw Failure.helperFailed(-1,"sigmask block failed; write refused")
        }
        var thrown:Error?=nil
        do { try data.withUnsafeBytes { raw in
            guard let base=raw.baseAddress else{return}
            var off=0
            while off<raw.count {
                let n=write(fd,base.advanced(by:off),raw.count-off)
                if n>0 {off+=n;continue}
                if n == -1 && errno==EINTR {continue}
                if n == -1 && errno==EPIPE {throw Failure.helperFailed(-1,"helper stdin closed early")}
                throw Failure.helperFailed(-1,"row write failed errno=\(errno)")
            }
        } } catch { thrown=error }
        // Consume ONLY a signal this write raised: a SIGPIPE already pending
        // on entry belongs to its owner and is preserved (standard signals
        // coalesce to one pending bit, so leaving it is the safe choice).
        if !preExisting {
            var after=sigset_t();_=sigpending(&after)
            if sigismember(&after,SIGPIPE)==1 {
                var info=siginfo_t();var ts=timespec(tv_sec:0,tv_nsec:0)
                while sigtimedwait(&block,&info,&ts) == -1 && errno==EINTR {}
            }
        }
        let restoreErr=pthread_sigmask(SIG_SETMASK,&old,nil)
        if let thrown {throw thrown}
        guard restoreErr==0 else {throw Failure.helperFailed(-1,"sigmask restore failed")}
    }
    #endif
    /// Linux: corelibs waitUntilExit can miss a helper that exited while its
    /// pipe was draining (observed with the 'watch' helper forking its
    /// detached watcher: output EOFs, waitUntilExit never returns). Reap
    /// directly with blocking waitpid + EINTR retry. ECHILD means corelibs
    /// already reaped the child; fall back to Process state. Darwin keeps
    /// waitUntilExit; the Darwin path is NOT proven by Linux runs.
    private func reapExitCode(_ p:Process)->Int32 {
        #if os(Linux)
        var st:Int32=0
        while true {
            let r=waitpid(p.processIdentifier,&st,0)
            if r==p.processIdentifier {
                if (st & 0x7f)==0 {return (st>>8)&0xff} // WIFEXITED: WEXITSTATUS
                return 128+(st & 0x7f) // signaled
            }
            if r == -1 && errno==EINTR {continue}
            if r == -1 && errno==ECHILD {
                var spins=0
                while p.isRunning && spins<1000 {usleep(1000);spins+=1}
                return p.terminationStatus
            }
            break
        }
        #endif
        p.waitUntilExit()
        return p.terminationStatus
    }
    func begin(token:String,pid:Int32,producers:[String])throws {
        try queue.sync {
            let text=try perform(["allocate",token,String(pid)]+producers)
            struct Allocation:Decodable {let root:String;let token:String}
            let a=try JSONDecoder().decode(Allocation.self,from:Data(text.utf8))
            guard a.token==token,a.root.hasPrefix("/"),a.root != "/tmp" else{throw Failure.helperFailed(2,"invalid allocation")}
            rawRoot=URL(fileURLWithPath:a.root,isDirectory:true);allocated=true
            _ = try perform(["watch",token,String(pid)])
        }
    }
    func appendAppRow(_ data:Data)throws {
        guard data.count<=65536 else{throw Failure.outputTooLarge}
        // Owner hang report 2026-12-06 22:49 (24 s, main thread): perform() ends in Process.waitUntilExit, which keeps the main run
        // loop turning, so another main-queue job (goravFallbackToMPV -> showEngineRoute -> session marker) re-entered this method
        // on the same thread while the first call still owned `queue`: a same-thread nested sync on a serial queue never returns.
        // A nested call on this thread is queued behind the running one instead of waiting for it.
        let key="gor.appendAppRow.running"
        let dict=Thread.current.threadDictionary
        if dict[key] != nil {
            queue.async { [self] in _ = try? perform(["app-row"],input:data) }
            return
        }
        dict[key]=true
        defer {dict.removeObject(forKey:key)}
        try queue.sync {_ = try perform(["app-row"],input:data)}
    }
    func register(token:String,producer:String)throws {
        try queue.sync {_ = try perform(["register",token,producer])}
    }
    func admit(token:String,name:String,producer:String)throws {
        try queue.sync {_ = try perform(["admit",token,name,producer])}
    }
    struct NativeAdmission:Decodable {
        let token:String
        let name:String
        let producer:String
        let dev:UInt64
        let ino:UInt64
        let cap:UInt64
        let stateRoot:String
    }
    func admitNative(token:String,name:String,producer:String)throws->NativeAdmission {
        try queue.sync {
            let text=try perform(["admit-native",token,name,producer])
            let a=try JSONDecoder().decode(NativeAdmission.self,from:Data(text.utf8))
            guard a.token==token,a.name==name,a.producer==producer,a.cap>=256 else{throw Failure.helperFailed(2,"invalid admission descriptor")}
            return a
        }
    }
    func nativeCapReached(token:String,name:String,producer:String)throws {
        try queue.sync {_ = try perform(["cap-native",token,name,producer])}
    }
    func close(token:String,completion:@escaping(Result<Void,Error>)->Void) {
        queue.async {
            do {_ = try self.perform(["closing",token]);completion(.success(()))}
            catch {completion(.failure(error))}
        }
    }
    func drained(token:String,producer:String,completion:@escaping(Result<Void,Error>)->Void) {
        queue.async {
            do {_ = try self.perform(["drained",token,producer]);completion(.success(()))}
            catch {completion(.failure(error))}
        }
    }
    func finish(token:String,crash:Bool=false,completion:@escaping(Result<String,Error>)->Void) {
        queue.async {
            do {completion(.success(try self.perform([crash ? "crash":"finish",token])))}
            catch {completion(.failure(error))}
        }
    }
}

extension PlayerSessionFileTransport:PlayerSessionFileCommands {
    func setClosing(token:String)throws {
        try queue.sync {_ = try perform(["closing",token])}
    }
    func markDrained(token:String,producer:String)throws {
        try queue.sync {_ = try perform(["drained",token,producer])}
    }
    func publish(token:String,crash:Bool)throws->String {
        try queue.sync {try perform([crash ? "crash":"finish",token])}
    }
}

// MARK: - PlayerSessionNativeSink.swift

/// One admitted file owner. Raw records are written synchronously on a serial
/// queue, never queued in an unbounded RAM spool. Caller must not use this sink
/// as a second independent owner of another producer's admitted file. A held
/// file flock rejects a second native sink; Python/raw descriptor writers must
/// still be excluded by composer. File flock is acquired only at admission,
/// never waited on under the helper lock.
final class PlayerSessionNativeSink {
    typealias Admission = PlayerSessionFileTransport.NativeAdmission
    struct DrainStatus {
        let admission: Admission
        let capReached: Bool
        let writeFailed: Bool
    }
    enum Failure: Error { case invalidAdmission, unsafeRoot, staleSession, replacedFile, closed, io, metadata }
    enum AppendResult: Equatable { case accepted, capReached }
    private let queue = DispatchQueue(label: "gor.player-session.native-sink", qos: .utility)
    private let admission: Admission
    private let parent: URL
    private let stateRoot: URL
    private var fd: Int32 = -1
    private var closing = false
    private var drained = false
    private var capped = false
    private var writeFailed = false
    private var droppedBytes:UInt64=0
    private let reserve: UInt64 = 160
    /// This is metadata handoff only, called once at drain, not per raw record.
    /// Composer MUST commit cap/io status to helper before acknowledging drain.
    private let commitStatus: (DrainStatus) throws -> Void
    /// Composer maps this to adapter.observe("queue-drained",producer:...).
    private let acknowledgeDrain: () throws -> Void

    init(parent: URL, admission: Admission,
         commitStatus: @escaping (DrainStatus) throws -> Void,
         acknowledgeDrain: @escaping () throws -> Void) throws {
        let tokenOK = admission.token.count == 32 && admission.token.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
        let expected: UInt64 = admission.name == "gor_diag.log" ? 20 * 1024 * 1024 : 10 * 1024 * 1024
        guard tokenOK, !admission.producer.isEmpty, admission.name == URL(fileURLWithPath: admission.name).lastPathComponent,
              !admission.name.hasPrefix("."), admission.cap >= 256, admission.cap == expected else { throw Failure.invalidAdmission }
        self.parent = parent; self.stateRoot = URL(fileURLWithPath: admission.stateRoot, isDirectory: true); self.admission = admission
        self.commitStatus = commitStatus; self.acknowledgeDrain = acknowledgeDrain
        try withSessionLock {
            try validateReceipt()
            let opened = open(parent.appendingPathComponent(admission.name).path, O_WRONLY | O_APPEND | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
            guard opened >= 0 else { throw Failure.replacedFile }
            fd = opened
            do {
                _ = try validateFile()
                guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { throw Failure.replacedFile }
            } catch { close(opened); fd = -1; throw error }
        }
    }
    deinit { if fd >= 0 { close(fd) } } // no invented drain acknowledgment

    /// Serialized, bounded-by-caller backpressure; no per-record Process or async Data capture.
    @discardableResult func append(_ record: Data) throws -> AppendResult {
        try queue.sync { try Self.inPool {
            guard !closing, !drained, !writeFailed else { throw Failure.closed }
            return try withSessionLock {
                try validateReceipt()
                let size = try validateFile()
                let count=UInt64(record.count)
                if !capped,size+count<=admission.cap {
                    do {try writeAll(record)}catch {writeFailed=true;throw error}
                    return .accepted
                }
                // Bounded disk head+tail. Only half a raw-file cap is read;
                // no session-sized in-memory spool and no unbounded queue.
                let reserve=UInt64(160),bodyCap=admission.cap-reserve
                let head=bodyCap/2,tailCap=bodyCap-head
                if !capped,size<head {
                    // A first oversized append still contributes its beginning
                    // to the retained head, not a sparse zero-filled gap.
                    try writeAll(Data(record.prefix(Int(min(head-size,count)))))
                }
                let reader=open(parent.appendingPathComponent(admission.name).path,O_RDONLY|O_NOFOLLOW|O_CLOEXEC)
                guard reader>=0 else{writeFailed=true;throw Failure.io}
                if capped,size==head+reserve+tailCap,count<tailCap {
                    // Steady state: slide the retained tail left by `count` in 64 KiB chunks (forward copy, destination
                    // always behind source) and append the record. No 5 MiB read per append.
                    defer{close(reader)}
                    let keep=tailCap-count,dest0=head+reserve,src0=dest0+count
                    RunForensics.bump("sink_bytes_slid", Int(keep))
                    var moved:UInt64=0
                    var buf=[UInt8](repeating:0,count:65536)
                    let flags0=fcntl(fd,F_GETFL)
                    guard flags0>=0,fcntl(fd,F_SETFL,flags0 & ~O_APPEND)==0 else{writeFailed=true;throw Failure.io}
                    defer {_ = fcntl(fd,F_SETFL,flags0)}
                    let priorPayload=bodyCap
                    droppedBytes += priorPayload+count>bodyCap ? priorPayload+count-bodyCap:0
                    var note=Data(("\nTRUNCATED \(droppedBytes) bytes\n").utf8)
                    if note.count<Int(reserve) {note.append(Data(repeating:32,count:Int(reserve)-note.count))}
                    guard lseek(fd,off_t(head),SEEK_SET)>=0 else{writeFailed=true;throw Failure.io}
                    try writeAll(note)
                    while moved<keep {
                        let n=Int(min(UInt64(buf.count),keep-moved))
                        let got=buf.withUnsafeMutableBytes{pread(reader,$0.baseAddress,n,off_t(src0+moved))}
                        guard got>0 else{writeFailed=true;throw Failure.io}
                        guard lseek(fd,off_t(dest0+moved),SEEK_SET)>=0 else{writeFailed=true;throw Failure.io}
                        try buf.withUnsafeBytes{raw in
                            var at=0
                            while at<got {
                                let w=write(fd,raw.baseAddress!.advanced(by:at),got-at)
                                if w<0&&errno==EINTR{continue}
                                guard w>0 else{throw Failure.io}
                                at+=w
                            }
                        }
                        moved+=UInt64(got)
                    }
                    guard lseek(fd,off_t(dest0+keep),SEEK_SET)>=0 else{writeFailed=true;throw Failure.io}
                    try writeAll(record)
                    return .capReached
                }
                let handle=FileHandle(fileDescriptor:reader,closeOnDealloc:true)
                let oldTailCount=min(size>head ? size-head:0,tailCap)
                try handle.seek(toOffset:size-oldTailCount)
                let oldTail=try handle.read(upToCount:Int(oldTailCount)) ?? Data()
                RunForensics.bump("sink_bytes_read", oldTail.count)
                var tail=Data()
                if record.count>=Int(tailCap) {tail=record.suffix(Int(tailCap))}
                else {
                    tail.append(oldTail.suffix(max(0,Int(tailCap)-record.count)));tail.append(record)
                }
                let priorPayload=capped ? bodyCap:size
                droppedBytes += priorPayload+count>bodyCap ? priorPayload+count-bodyCap:0
                var note=Data(("\nTRUNCATED \(droppedBytes) bytes\n").utf8)
                if note.count<Int(reserve) {note.append(Data(repeating:32,count:Int(reserve)-note.count))}
                guard lseek(fd,off_t(head),SEEK_SET)>=0 else{writeFailed=true;throw Failure.io}
                // O_APPEND must be cleared for compaction under the owner lock.
                let flags=fcntl(fd,F_GETFL)
                guard flags>=0,fcntl(fd,F_SETFL,flags & ~O_APPEND)==0 else{writeFailed=true;throw Failure.io}
                defer {_ = fcntl(fd,F_SETFL,flags)}
                try writeAll(note);try writeAll(tail)
                guard ftruncate(fd,off_t(head+UInt64(note.count)+UInt64(tail.count)))==0 else{writeFailed=true;throw Failure.io}
                capped=true;return .capReached
            }
        } }
    }

    /// Long-lived worker threads never return to a run loop, so drain Foundation temporaries per call.
    private static func inPool<T>(_ body: () throws -> T) rethrows -> T {
        #if canImport(ObjectiveC)
        return try autoreleasepool(invoking: body)
        #else
        return try body()
        #endif
    }

    /// Serial queue barrier runs after every prior synchronous append. No queue
    /// drain success until fd sync/close AND helper status commit have succeeded.
    /// A failed metadata callback may be retried; no further appends are admitted.
    func drain() throws {
        try queue.sync {
            if drained { return }
            closing = true
            if fd >= 0 {
                try withSessionLock {
                    try validateReceipt()
                    _ = try validateFile()
                    if fsync(fd) != 0 { writeFailed = true }
                    let old = fd; fd = -1
                    if close(old) != 0 { writeFailed = true }
                }
            }
            try withSessionLock { try validateReceipt() }
            try commitStatus(DrainStatus(admission: admission, capReached: capped, writeFailed: writeFailed))
            guard !writeFailed else { throw Failure.io }
            try acknowledgeDrain()
            drained = true
        }
    }

    private func withSessionLock<T>(_ body: () throws -> T) throws -> T {
        var root = stat(), parentInfo = stat()
        guard lstat(stateRoot.path, &root) == 0, (root.st_mode & S_IFMT) == S_IFDIR,
              lstat(parent.path, &parentInfo) == 0, (parentInfo.st_mode & S_IFMT) == S_IFDIR else { throw Failure.unsafeRoot }
        guard root.st_uid == geteuid(), (root.st_mode & 0o077) == 0 else { throw Failure.unsafeRoot }
        let ownerFD = open(stateRoot.appendingPathComponent(".owner").path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        guard ownerFD >= 0 else { throw Failure.unsafeRoot }
        defer { close(ownerFD) }
        var ownerInfo = stat(), ownerBytes = [UInt8](repeating: 0, count: 64)
        guard fstat(ownerFD, &ownerInfo) == 0, (ownerInfo.st_mode & S_IFMT) == S_IFREG,
              ownerInfo.st_nlink == 1, ownerInfo.st_size == 19 else { throw Failure.unsafeRoot }
        let ownerCount = read(ownerFD, &ownerBytes, ownerBytes.count)
        guard ownerCount == 19, String(bytes: ownerBytes.prefix(19), encoding: .utf8) == "gor-log-archives-v2" else { throw Failure.unsafeRoot }
        // Must exist from helper begin; sink does not create/adopt state paths.
        let lockFD = open(stateRoot.appendingPathComponent(".lock").path, O_RDWR | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        guard lockFD >= 0 else { throw Failure.unsafeRoot }
        defer { _ = flock(lockFD, LOCK_UN); close(lockFD) }
        var lockInfo = stat()
        guard fstat(lockFD, &lockInfo) == 0, (lockInfo.st_mode & S_IFMT) == S_IFREG, lockInfo.st_nlink == 1,
              flock(lockFD, LOCK_EX) == 0 else { throw Failure.unsafeRoot }
        return try body()
    }
    private func validateReceipt() throws {
        let receipt = stateRoot.appendingPathComponent("player-session.json")
        let input = open(receipt.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        guard input >= 0 else { throw Failure.metadata }
        let handle = FileHandle(fileDescriptor: input, closeOnDealloc: true)
        var info = stat()
        guard fstat(input, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG, info.st_nlink == 1 else { throw Failure.metadata }
        guard info.st_size >= 0, info.st_size <= 1024 * 1024 else { throw Failure.metadata }
        let data = try handle.read(upToCount: 1024 * 1024 + 1) ?? Data()
        guard data.count <= 1024 * 1024 else { throw Failure.metadata }
        RunForensics.bump("validate_json_count"); RunForensics.bump("validate_json_bytes", data.count)
        guard let r = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              r["token"] as? String == admission.token,
              ["open", "closing"].contains(r["state"] as? String ?? ""),
              let producers = r["producers"] as? [String: Bool], producers[admission.producer] == false,
              let files = r["files"] as? [String: [String: Any]], let m = files[admission.name],
              m["producer"] as? String == admission.producer,
              (m["dev"] as? NSNumber)?.uint64Value == admission.dev,
              (m["ino"] as? NSNumber)?.uint64Value == admission.ino,
              (m["cap"] as? NSNumber)?.uint64Value == admission.cap else { throw Failure.staleSession }
        if (r["caps"] as? [String] ?? []).contains(admission.name) { capped = true }
    }
    private func validateFile() throws -> UInt64 {
        var descriptor = stat(), path = stat()
        guard fd >= 0, fstat(fd, &descriptor) == 0,
              lstat(parent.appendingPathComponent(admission.name).path, &path) == 0,
              (descriptor.st_mode & S_IFMT) == S_IFREG, descriptor.st_nlink == 1,
              (path.st_mode & S_IFMT) == S_IFREG, path.st_nlink == 1,
              UInt64(descriptor.st_dev) == admission.dev, UInt64(descriptor.st_ino) == admission.ino,
              descriptor.st_dev == path.st_dev, descriptor.st_ino == path.st_ino,
              descriptor.st_size >= 0, UInt64(descriptor.st_size) <= admission.cap else { throw Failure.replacedFile }
        return UInt64(descriptor.st_size)
    }
    private func writeAll(_ data: Data) throws {
        try data.withUnsafeBytes { raw in
            var at = 0
            while at < raw.count {
                let n = write(fd, raw.baseAddress!.advanced(by: at), raw.count - at)
                if n < 0 && errno == EINTR { continue }
                guard n > 0 else { throw Failure.io }
                at += n
            }
        }
    }
}

// MARK: - PlayerSessionPipeDrain.swift

/// Isolated lifecycle preparation, not a production hook. Owns exactly one
/// child's already-configured combined stdout/stderr read handle. Register
/// before spawning the child. The supplied consume callback owns raw delivery
/// and line parsing; finishTail must flush that parser's final partial row.
/// No raw spool, timeout-based completion, or child termination policy here.
final class PlayerSessionPipeDrain {
    enum Failure: Error { case alreadyStarted, notStarted }
    private let gate = NSLock()
    private let reader = DispatchQueue(label: "gor.player-session.pipe-drain", qos: .utility)
    private let files: PlayerSessionBarrierAdapter?
    let producer: PlayerSessionDrainPlan.Producer?
    private let consume: (Data) throws -> Void
    private let finishTail: () throws -> Void
    private var started = false
    private var failure: Error?
    private var terminalFailure = false
    private var exitSeen = false
    private var exitAcknowledged = false
    private var eofSeen = false
    private var tailFinished = false
    private var eofAcknowledged = false

    init(adapter: PlayerSessionBarrierAdapter?, kind: String,
         consume: @escaping (Data) throws -> Void,
         finishTail: @escaping () throws -> Void) throws {
        files = adapter
        producer = try adapter?.register(kind: kind, barriers: ["exit", "combined-eof"])
        self.consume = consume; self.finishTail = finishTail
    }

    /// One kernel read returns the bytes currently available, without waiting
    /// for a 64KiB Foundation fill. This keeps a live child's protocol timely.
    static func readAvailableChunk(_ handle:FileHandle)throws->Data {
        var buffer=[UInt8](repeating:0,count:65536)
        while true {
            let count=buffer.withUnsafeMutableBytes { raw in
                read(handle.fileDescriptor,raw.baseAddress,raw.count)
            }
            if count<0 && errno==EINTR {continue}
            guard count>=0 else{throw NSError(domain:NSPOSIXErrorDomain,code:Int(errno))}
            RunForensics.bump("pipe_drain_iter_count"); RunForensics.bump("pipe_drain_bytes", count)
            return Data(buffer.prefix(count))
        }
    }
    /// Starts one bounded-chunk blocking reader on its own worker, never main.
    /// Both child streams must point at this same pipe before launch. A child
    /// or descendant holding a writer open keeps EOF pending, even after exit.
    func start(handle: FileHandle) throws {
        gate.lock()
        guard !started else { gate.unlock(); throw Failure.alreadyStarted }
        started = true
        gate.unlock()
        reader.async { [self] in
            do {
                var discard=false
                while true {
                    let consumeChunk = { () throws -> Bool in
                        let data=try Self.readAvailableChunk(handle)
                        if data.isEmpty { return false }
                        if !discard {
                            do {try self.consume(data)}
                            catch {self.recordFailure(error,terminal:true);discard=true}
                        }
                        return true
                    }
                    #if canImport(ObjectiveC)
                    let more = try autoreleasepool(invoking: consumeChunk)
                    #else
                    let more = try consumeChunk()
                    #endif
                    if !more { break }
                }
            } catch { recordFailure(error, terminal: true); return }
            // Real EOF, not Process termination or a timer.
            gate.lock(); eofSeen = true; gate.unlock()
            do { try acknowledgeEOF() } catch { recordFailure(error) }
        }
    }

    /// Call from that exact child's termination handler only. This does not
    /// infer EOF; pending tail/pipe bytes still prevent helper drain.
    func childExited() {
        gate.lock(); exitSeen = true; gate.unlock()
        do { try acknowledgeExit() } catch { recordFailure(error) }
    }

    /// Metadata failure can be retried without replaying raw chunks or the
    /// tail. A consume/read/tail failure is not recoverable through this API:
    /// caller must use an incomplete/crash route and preserve its evidence.
    func retryEvidence() throws {
        try acknowledgeExit()
        try acknowledgeEOF()
    }
    var lastFailure: Error? { gate.lock(); defer { gate.unlock() }; return failure }

    private func recordFailure(_ error: Error, terminal: Bool = false) {
        gate.lock(); if failure == nil { failure = error }; terminalFailure = terminalFailure || terminal; gate.unlock()
    }
    private func acknowledgeExit() throws {
        gate.lock(); defer { gate.unlock() }
        guard exitSeen, !exitAcknowledged else { return }
        if let files, let producer { try files.observe("exit", producer: producer) }
        exitAcknowledged = true
    }
    private func acknowledgeEOF() throws {
        gate.lock(); defer { gate.unlock() }
        guard eofSeen, !eofAcknowledged, !terminalFailure else { return }
        if !tailFinished {
            do { try finishTail() }
            catch { terminalFailure = true; throw error }
            tailFinished = true
        }
        if let files, let producer { try files.observe("combined-eof", producer: producer) }
        eofAcknowledged = true
    }
}

// MARK: - PlayerRuntimeResources.swift

/// Non-log runtime files are never adopted or removed by the log publisher.
/// One private directory per app process, including when log capture is absent.
/// This preserves existing resource sizes; it is not a disk quota mechanism.
enum PlayerRuntimeResources {
    private static let allocation: Result<URL, Error> = Result {
        // mkdtemp creates the final owned directory atomically with mode 0700.
        // Do not follow or adopt an existing resource directory by name.
        var template = Array((NSTemporaryDirectory() + "gor-runtime-\(ProcessInfo.processInfo.processIdentifier)-XXXXXX").utf8CString)
        // mkdtemp rewrites the template in place. The returned C pointer
        // aliases the inout bridge buffer and must not escape the call; read
        // the owned array instead (Linux -O traps otherwise, UB anywhere).
        guard mkdtemp(&template) != nil else { throw CocoaError(.fileWriteUnknown) }
        let path = template.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
        return URL(fileURLWithPath: path, isDirectory: true)
    }
    static func root() throws -> URL { try allocation.get() }
    static func path(_ original: String) throws -> String {
        let name = URL(fileURLWithPath: original).lastPathComponent
        guard !name.isEmpty, name != ".", name != "..", !name.hasPrefix(".") else { throw CocoaError(.fileWriteInvalidFileName) }
        return try root().appendingPathComponent(name).path
    }
    // No deinit/global sweep. Child-specific owners may remove their exact
    // resources only after their real writer lifetime has been established.
}
