// Progressive cache for the one selected archive.org video MEMBER, never its container.
import AppKit
import Foundation

final class ArchiveMemberStream {
    static let shared = ArchiveMemberStream()
    private var process: Process?, stdout: Pipe?, stderr: Pipe?
    private var scriptDirectory: URL?
    private var generation = 0
    private var quitObserver: NSObjectProtocol?
    private init() {
        quitObserver = NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in self?.stop() }
    }
    private(set) var playbackURL: String?
    private var readyCompletion: ((String?) -> Void)?
    func report(_ text: String) { status(text) }
    private func status(_ text: String) {
        let app = NSApp.delegate as? AppDelegate
        let panel = app?.overlayWin?.contentView?.subviews.first { $0 is ArchiveBrowserPanel } as? ArchiveBrowserPanel
        if panel?.showMegaRelayStatus(text) != true { app?.controller?.spineUI.showMPVOSD(text) }
    }
    func stop() {
        dispatchPrecondition(condition: .onQueue(.main))
        generation &+= 1; playbackURL = nil
        let callback = readyCompletion; readyCompletion = nil
        stdout?.fileHandleForReading.readabilityHandler = nil; stderr?.fileHandleForReading.readabilityHandler = nil
        stdout = nil; stderr = nil
        if let child = process, child.isRunning { child.terminate(); DispatchQueue.global(qos:.utility).async { child.waitUntilExit() } }
        process = nil
        if let folder = scriptDirectory { try? FileManager.default.removeItem(at:folder) }; scriptDirectory = nil
        callback?(nil)
    }
    func stopUnlessPlaying(_ value: String) {
        if process != nil && value != playbackURL { stop() }
    }
    func inspectCommands(_ payload: String) {
        guard Thread.isMainThread else { return } // all media selection owners dispatch on main
        for line in payload.split(separator: "\n") {
            guard let data = String(line).data(using:.utf8),
                  let object = try? JSONSerialization.jsonObject(with:data) as? [String:Any] else { continue }
            if let command = object["command"] as? [String:Any], command["name"] as? String == "loadfile",
               let url = command["url"] as? String { stopUnlessPlaying(url) }
            if let command = object["command"] as? [Any], let name = command.first as? String {
                if name == "stop" || name == "quit" || name == "quit-watch-later" { stop() }
                else if name == "loadfile", command.count > 1, let url = command[1] as? String { stopUnlessPlaying(url) }
            }
        }
    }
    func start(source: String, bytes: Int64, completion: @escaping (String?) -> Void) {
        dispatchPrecondition(condition: .onQueue(.main)); stop()
        guard bytes > 0, bytes <= 8*1024*1024*1024 else { status("member exceeds 8 GiB cache limit"); completion(nil); return }
        let node = Bundle.main.path(forResource:"node",ofType:nil,inDirectory:"vendor/node")
        guard let node, FileManager.default.isExecutableFile(atPath:node) else { status("bundled node unavailable"); completion(nil); return }
        do {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("gor-archive-launch-"+UUID().uuidString)
            try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            scriptDirectory = folder
            let script = folder.appendingPathComponent("relay.mjs")
            try Self.script.write(to:script,atomically:true,encoding:.utf8)
            let child = Process(); child.executableURL = URL(fileURLWithPath:node)
            child.arguments = [script.path,source,String(bytes),String(ProcessInfo.processInfo.processIdentifier)]
            let output = Pipe(), errors = Pipe(); child.standardOutput = output; child.standardError = errors
            process = child; stdout = output; stderr = errors; readyCompletion = completion
            let current = generation, outLines = ByteLineAccumulator(), errorLines = ByteLineAccumulator()
            output.fileHandleForReading.readabilityHandler = { [weak self,weak child] handle in
                let data = handle.availableData; guard !data.isEmpty else { return }
                for line in outLines.append(data) where line.hasPrefix("STREAM:") {
                    let url = String(line.dropFirst(7))
                    DispatchQueue.main.async {
                        guard let self, let child, self.process === child, self.generation == current,
                              let parts = URLComponents(string:url), parts.scheme == "http",parts.host == "127.0.0.1",
                              parts.port != nil, parts.path.hasSuffix("/member") else { return }
                        self.playbackURL = url
                        let callback = self.readyCompletion; self.readyCompletion = nil; callback?(url)
                    }
                }
            }
            errors.fileHandleForReading.readabilityHandler = { [weak self,weak child] handle in
                let data = handle.availableData; guard !data.isEmpty else { return }
                for line in errorLines.append(data) where line.hasPrefix("STATUS:") || line.hasPrefix("ERROR:") {
                    DispatchQueue.main.async {
                        guard let self, let child, self.process === child, self.generation == current else { return }
                        self.status(String(line.dropFirst(line.hasPrefix("ERROR:") ? 6:7)))
                        if line.hasPrefix("ERROR:") { ArchiveContainerBrowser.invalidateMemberListing(source); let callback = self.readyCompletion; self.readyCompletion = nil; callback?(nil) }
                    }
                }
            }
            child.terminationHandler = { [weak self,weak child] _ in DispatchQueue.main.async {
                guard let self, let child, self.process === child else { return }
                self.stop()
            } }
            status("preparing selected member; tail-indexed video may wait for the member cache")
            try child.run()
        } catch {
            status("archive member relay could not start")
            let pending = readyCompletion != nil
            stop()
            if !pending { completion(nil) }
        }
    }
    private static let script = #"""
// One selected archive MEMBER, streamed once to an owned temporary cache.
import http from 'node:http';
import https from 'node:https';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
const [source,sizeText,parentText]=process.argv.slice(2);
const total=Number(sizeText), parent=Number(parentText);
const cap=8*1024**3, reserve=1024**3;
function safePath(value){return value.length>0&&!/[\\:\x00-\x1f\x7f]/.test(value)&&value.split('/').every(p=>p&&p!=='.'&&p!=='..');}
function allowed(raw) {
 try { const u=new URL(raw);if(u.protocol!=='https:'||u.username||u.password||u.port||u.hash)return false;
  if(u.hostname==='archive.org'&&!u.search){const p=decodeURIComponent(u.pathname);return p.startsWith('/download/')&&safePath(p.slice(10))&&/\.(zip|rar)\//i.test(p.slice(10));}
  if(!u.hostname.endsWith('.us.archive.org')||u.pathname!=='/view_archive.php'||[...u.searchParams].length!==2)return false;
  const archive=u.searchParams.get('archive'),file=u.searchParams.get('file');
  return !!archive&&(/^\/\d+\/items\/[^/]+\/.+\.(zip|rar)$/i.test(archive))&&safePath(archive.slice(1))&&/\.(zip|rar)$/i.test(archive)&&!!file&&safePath(file);
 } catch { return false; }
}
if(typeof fs.statfsSync!=='function'){console.error('ERROR:bundled Node 18.15 or newer required for safe cache space checks');process.exit(1);}
if(!allowed(source)||!Number.isSafeInteger(total)||total<=0||total>cap) {console.error('ERROR:member exceeds the 8 GiB cache limit or has invalid metadata');process.exit(1);}
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'gor-archive-member-'));
fs.chmodSync(dir,0o700);
const launchFile=new URL(import.meta.url).pathname;
const filename=path.join(dir,'member'); const fd=fs.openSync(filename,'wx+',0o600);
const token=crypto.randomBytes(24).toString('hex');
let received=0,done=false,failure=null,upstream=null,lastProgress=Date.now(),closing=false;
const waiters=new Set(), clients=new Set();
function notify(){for(const wake of [...waiters])wake();}
function fail(message){if(failure||closing)return;failure=message;upstream?.destroy();console.error('ERROR:'+message);notify();setTimeout(cleanup,30000).unref();}
function spaceOK(remaining){const s=fs.statfsSync(dir);return Number(s.bavail)*Number(s.bsize)>=remaining+reserve;}
function cleanup(){if(closing)return;closing=true;upstream?.destroy();notify();for(const r of clients)r.destroy();server.close();try{fs.closeSync(fd);}catch{}try{fs.rmSync(dir,{recursive:true,force:true});}catch{}
try{const launchDir=path.dirname(launchFile);if(path.basename(launchDir).startsWith('gor-archive-launch-')&&path.basename(launchFile)==='relay.mjs')fs.rmSync(launchDir,{recursive:true,force:true});}catch{}process.exit(0);}
function waitForBytes(end,res){return new Promise(resolve=>{
 let timer;const wake=()=>{if(received>=end||failure||closing||res.destroyed){clearTimeout(timer);waiters.delete(wake);res.removeListener('close',wake);resolve(received>=end&&!failure&&!closing&&!res.destroyed);}};
 timer=setTimeout(()=>{waiters.delete(wake);res.removeListener('close',wake);resolve(false);},20*60*1000);waiters.add(wake);res.once('close',wake);wake();
});}
const server=http.createServer(async(req,res)=>{
 if(req.headers.origin||req.url!==`/${token}/member`||req.headers.host!==`127.0.0.1:${server.address().port}`){res.writeHead(404).end();return;}
 if(req.method!=='GET'&&req.method!=='HEAD'){res.writeHead(405).end();return;}
 let start=0,end=total-1,partial=false;
 if(req.headers.range){const m=/^bytes=(\d*)-(\d*)$/.exec(req.headers.range);if(!m||(!m[1]&&!m[2])){res.writeHead(416,{'Content-Range':`bytes */${total}`}).end();return;}
  partial=true;if(!m[1]){const n=Number(m[2]);if(!Number.isSafeInteger(n)||n<=0){res.writeHead(416).end();return;}start=Math.max(0,total-n);}else start=Number(m[1]);
  if(m[1]&&m[2])end=Math.min(total-1,Number(m[2]));
  if(!Number.isSafeInteger(start)||!Number.isSafeInteger(end)||start<0||start>end||start>=total){res.writeHead(416,{'Content-Range':`bytes */${total}`}).end();return;}
 }
 if(failure){res.writeHead(502).end();return;}
 clients.add(res);res.once('close',()=>clients.delete(res));
 // Do not lie that an unavailable range is an empty successful body.
 if(req.method==='GET'&&!(await waitForBytes(start+1,res))){if(!res.destroyed)res.writeHead(failure?502:504).end();return;}
 const headers={'Accept-Ranges':'bytes','Content-Type':'application/octet-stream','Content-Length':String(end-start+1),'Cache-Control':'no-store'};
 if(partial)headers['Content-Range']=`bytes ${start}-${end}/${total}`;
 res.writeHead(partial?206:200,headers);if(req.method==='HEAD'){res.end();return;}
 let position=start;
 try{
  while(position<=end&&!res.destroyed){
   if(position>=received){if(!(await waitForBytes(position+1,res)))throw Error('member data unavailable');}
   if(failure)throw Error('upstream failed');
   const n=Math.min(256*1024,received-position,end-position+1);if(n<=0)throw Error('truncated member');
   const data=Buffer.allocUnsafe(n);const count=fs.readSync(fd,data,0,n,position);if(count<=0)throw Error('cache read failed');position+=count;
   if(!res.write(data.subarray(0,count)))await new Promise(resolve=>{const next=()=>{res.removeListener('drain',next);res.removeListener('close',next);resolve();};res.once('drain',next);res.once('close',next);});
  }
  if(position>end)res.end();else res.destroy();
 }catch{res.destroy();}
});
function fetchMember(raw,hops=0){
 if(!allowed(raw)||hops>5){fail('unsafe archive redirect');return;}
 const r=https.get(raw,{headers:{'Accept-Encoding':'identity','User-Agent':'gor-archive-stream/1'},timeout:30000},response=>{
  upstream=response;
  if([301,302,303,307,308].includes(response.statusCode)){const dest=response.headers.location;response.destroy();try{fetchMember(new URL(dest,raw).href,hops+1);}catch{fail('invalid archive redirect');}return;}
  if(response.statusCode!==200){response.destroy();fail('archive member HTTP '+response.statusCode);return;}
  if(response.headers['content-encoding']&&response.headers['content-encoding']!=='identity'){fail('unexpected content encoding');return;}
  const length=response.headers['content-length']===undefined?null:Number(response.headers['content-length']);if(length!==null&&Number.isFinite(length)&&length!==total){fail('member size changed; reopen its folder');return;}
  response.on('data',chunk=>{
   if(failure)return;
   try{if(received+chunk.length>total||received+chunk.length>cap)throw Error('member exceeded declared size');
    if(!spaceOK(total-received))throw Error('not enough free cache space');
    let offset=0;while(offset<chunk.length){const wrote=fs.writeSync(fd,chunk,offset,chunk.length-offset,received+offset);if(wrote<=0)throw Error('cache write failed');offset+=wrote;}received+=chunk.length;lastProgress=Date.now();notify();
   }catch(e){fail(e.message);}
  });
  response.on('end',()=>{if(received!==total){fail('archive member ended early');return;}done=true;notify();console.error('STATUS:member ready; backward and forward ranges cached');});
  response.on('error',()=>fail('archive member connection failed'));
  response.on('aborted',()=>{if(!done)fail('archive member transfer interrupted');});
 });upstream=r;r.on('timeout',()=>{r.destroy();fail('archive connection timed out');});r.on('error',()=>fail('archive connection failed'));
}
server.listen(0,'127.0.0.1',()=>{
 try{if(!spaceOK(total))throw Error('not enough free space for this member plus 1 GiB reserve');}
 catch(e){console.error('ERROR:'+e.message);cleanup();return;}
 console.log(`STREAM:http://127.0.0.1:${server.address().port}/${token}/member`);
 console.error('STATUS:caching selected member; tail-indexed videos wait for preparation');fetchMember(source);
});
setInterval(()=>{if(!done&&!failure&&Date.now()-lastProgress>120000)fail('archive member stalled');try{process.kill(parent,0);}catch{cleanup();}},2000).unref();
setInterval(()=>{if(!done&&!failure)console.error(`STATUS:preparing member ${Math.floor(received/total*100)}%`);},5000).unref();
for(const signal of ['SIGTERM','SIGINT','SIGHUP'])process.on(signal,cleanup);
process.on('uncaughtException',()=>{console.error('ERROR:archive relay failed');cleanup();});

"""#
}
