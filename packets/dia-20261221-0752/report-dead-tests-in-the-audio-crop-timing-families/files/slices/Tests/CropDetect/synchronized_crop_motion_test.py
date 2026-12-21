#!/usr/bin/env python3
def gor_src(name):
    """Resolve a product Swift source by content, never by stored path (Step-0 harness rule):
    unique basename, else unique `// MARK: - <name>` fold section, else unique fold header
    comment, else unique principal-type definition. Raises with candidates, never guesses."""
    import pathlib as _p, re as _r
    d = _p.Path(__file__).resolve().parent
    while not (d/'Sources/gor').is_dir():
        assert d != d.parent, 'Sources/gor not found above '+str(__file__)
        d = d.parent
    files = list((d/'Sources/gor').rglob('*.swift'))
    hits = [p for p in files if p.name == name]
    if len(hits) != 1:
        texts = {p: p.read_text(errors='ignore') for p in files}
        pats = [lambda t: ('// MARK: - '+name) in t,
                lambda t: _r.search(r'(?m)^//\s*'+_r.escape(name)+r'\s', t),
                lambda t: _r.search(r'\b(class|struct|enum|actor)\s+'+_r.escape(name[:-6])+r'[\w]*\b', t)]
        for pat in pats:
            hits = [p for p, t in texts.items() if pat(t)]
            if len(hits) == 1: break
    assert len(hits) == 1, 'gor_src '+name+' candidates: '+(', '.join(str(p) for p in hits) or 'none')
    return hits[0]


"""Execute live crop transition methods with only window/IPC/clock/timer services doubled.
This is not native AppKit/Metal pixel acceptance.
"""
from pathlib import Path
import os, subprocess, tempfile, shutil, re
root=Path(__file__).resolve().parents[2]
pp=(gor_src('PPController.swift')).read_text();cd=(gor_src('CropDetector.swift')).read_text()
ipc=(gor_src('MPVCommand.swift')).read_text()  # section 1 extracts Engine types; section 2 re-reads below
clock=cd[cd.index('struct CropMotionClock {'):cd.index('\nfinal class CropDetector')]

# --- Verbatim member closure from the real PPController (drift-proof: any member the
# transition methods reference is extracted from source, never hand-copied) ---
lines=pp.split('\n')
member_re=re.compile(r'^    (?:private\(set\) |private |fileprivate |static |class |internal |public |final |lazy |override |weak |private static |private\(set\) static )*(var|let|func|struct|enum|typealias) (\w+)')
members={}
i=0
while i<len(lines):
 m=member_re.match(lines[i])
 if m:
  kind,name=m.group(1),m.group(2)
  if '{' in lines[i] and not lines[i].rstrip().endswith('}'):
   j=i
   while not re.match(r'^    \}\s*$',lines[j]): j+=1
   text='\n'.join(lines[i:j+1]);i=j+1
  else:
   text=lines[i];i+=1
  members.setdefault(name,[]).append(text)
 else: i+=1
# Overload split: requestRealCrop etc. keyed by base name only (single decls in practice).
MOCK=set("window cropMotionTimer embeddedSourceCrop embeddedCropWindow ipcClient persistentConnection commands surfaceSamples stereoSamples appliedVideoFrame appliedVideoFrameWindowSize bounds refuseEmbedded surfaceDrawableReceipt refitWindowForCrop cancelFitAnimation ipcCommand applyVideoFrame refreshStereoMenuGeometry publishSurfaceWindowCrop cropDetector spineUI vr180Controller playbackOperations drawableAvailable effectiveVrGap videoLayoutRotation fullSourceCrop gorFitScriptActive currentFilePath cropRect cropMotionGeneration cropMotionActive cropMotionPlanning cropGeometryOwnedUntil cropMotionWindowTarget cropMotionTargetRect cropPresentationRect visualCropRect embeddedBackend menuCropOwnsSelection vrModeEnabled surfaceToolsEnabled surfaceCropAwaitingDrawable stereoProjectionBaseAspect nativeVideoAspect stereoManualAspect stereoMenuCropAspect manualMenuCropAspect sourceCropPropertyRequested fenceCropMeasurementForSeek scheduleCropFreshFollowthrough scheduleCropCommandRecovery showCropDetectOSD".split())
# Local binding names inside extracted bodies that collide with member names (not member refs).
LOCALS={'seek','layout'}
SEEDS=['requestRealCrop','cancelCropMotion','interruptCropMotion','cropWindowAspect','applyCropPresentation',
       'CropWindowMotionHold','acceptCropPacketToken']
needed={}
queue=list(SEEDS)
while queue:
 n=queue.pop()
 if n in needed or n in MOCK or n not in members: continue
 needed[n]=members[n]
 for text in members[n]:
  scrubbed=re.sub(r'//[^\n]*','',text).replace('Self.','').replace('PPController.','').replace('self?.','').replace('self.','').replace('host.','')
  for ident in re.findall(r'(?<![\w.])[A-Za-z_]\w*',scrubbed):
   if ident in members and ident not in needed and ident not in MOCK and ident not in LOCALS: queue.append(ident)
def norm(t):
 t=t.replace('private(set) var','var').replace('private static','static').replace('private var','var')
 t=t.replace('private let','let').replace('private func','func').replace('private struct','struct')
 return t.replace('ProcessInfo.processInfo.systemUptime','TestTime.now').replace('Timer(','TestTimer(').replace('RunLoop.main','TestLoop.main').replace('self.reconcileCropPropertyWindow()','_ = self.reconcileCropPropertyWindow()').replace('host.reconcileCropPropertyWindow()','_ = host.reconcileCropPropertyWindow()')
methods='\n'.join(norm(t) for n in sorted(needed) for t in needed[n])
# --- Verbatim Engine types from MPVCommand.swift ---
def span(text,marker):
 a=text.index(marker);return text[a:text.index('\n}\n',a)+3]
types='\n'.join(span(ipc,m) for m in [
 'protocol PlayerPersistentWriteChannel','protocol PlayerCropPacketChannel','struct PlayerPlaybackOperations',
 '@MainActor protocol PlayerCommandTransport','enum PlayerCropSample','struct PlayerCropPacket',
 'struct PlayerCropEpoch','struct PlayerCropReceipt','enum PlayerFitProtocol'])
def span4(text,marker):
 a=text.index(marker);return text[a:text.index('\n    }\n',a)+6]
make=span4(ipc,'    static func make(_ args: [Any]) -> String {')
vp=(gor_src('Viewport.swift')).read_text()
outcome=[l for l in vp.split('\n') if l.startswith('enum GorGeometryOutcome')][0]
head=r"""
import Foundation
#if canImport(CoreFoundation)
import CoreFoundation
#endif
#if canImport(CoreGraphics)
import CoreGraphics
#endif
typealias NSRect=CGRect
final class AppDelegate {var pictureInPictureActive=false;var playerFullscreenState=false;var windowGeometryTransitionActive=false;func refitPictureInPicture(aspect:Double){}}
enum NSApp {static var delegate:AnyObject?}
final class NSScreen {static let main:NSScreen?=NSScreen()}
final class Window {var frame=CGRect(x:0,y:0,width:800,height:450);var screen=NSScreen.main}
enum TestTime {static var now=0.0}
final class TestTimer {
 let body:(TestTimer)->Void;var valid=true
 init(timeInterval:Double,repeats:Bool,block:@escaping(TestTimer)->Void){body=block}
 func invalidate(){valid=false}
 func fire(){body(self)}
}
final class TestLoop {
 static let main=TestLoop();var timers:[TestTimer]=[]
 enum Mode {case common}
 func add(_ timer:TestTimer,forMode:Mode){timers.append(timer)}
}
enum GorOpeningFit {enum Mask {case borderless};static let mpvWindowMask=Mask.borderless;static func clampGeometry(frame:CGRect,screen:NSScreen,chromeStyleMask:Mask)->String?{"\(frame.minX),\(frame.minY),\(frame.width),\(frame.height)"}}
enum CropInvariant {static func fits(x:Int,y:Int,w:Int,h:Int,srcW:Int,srcH:Int)->Bool{x>=0 && y>=0 && x+w<=srcW && y+h<=srcH}}
final class Detector {var sourcePixelWidth=1920,sourcePixelHeight=1080;func resetLastFile(){}}
final class Spine {func showMPVOSD(_ text:String,force:Bool){}}
final class VR {var flatUIEyeAspect:Double?;func clearMeasuredEyeAspect(){}}
enum StereoMenuGeometry {
 struct Plan{}
 struct Viewport {let windowAspect:Double}
 static func plan(sourceAspect:Double,aspectOverride:Double?,cropAspect:Double?,gap:Double)->Plan?{Plan()}
 static func viewport(_ p:Plan,detected:CGRect?,menuOwns:Bool)->Viewport{Viewport(windowAspect:1.8)}
}
struct Gap {let value:Double}
"""+outcome+"\nenum MPVCommand {\n"+make+"\n}\n"+types+r"""
final class PersistentStub: PlayerPersistentWriteChannel {var writes:[String]=[];func write(_ payload:String){writes.append(payload)}}
final class CropIPCStub: PlayerCropPacketChannel {
 let record:([String])->Void
 var offered:[([String],UInt64,Bool,Bool)]=[]
 init(_ record:@escaping([String])->Void){self.record=record}
 func resetCropPackets(_ generation:UInt64){}
 func sendCropPacket(_ lines:[String],generation:UInt64,final:Bool,receiverFenced:Bool){offered.append((lines,generation,final,receiverFenced));record(lines)}
}
@MainActor final class PPController: PlayerCommandTransport {
 static let fullSourceCrop=CGRect(x:0,y:0,width:1,height:1)
 static var gorFitScriptActive=true
 var currentFilePath="file-a";var cropRect:CGRect?
 var cropMotionTimer:TestTimer?;var cropMotionGeneration:UInt64=0;var cropMotionActive=false,cropMotionPlanning=false
 var cropGeometryOwnedUntil=0.0
 var cropMotionWindowTarget:CGRect?;var cropMotionTargetRect:CGRect?;var cropPresentationRect=fullSourceCrop
 var visualCropRect:CGRect?{cropMotionActive ? cropPresentationRect:cropRect}
 var window:Window?=Window();var embeddedBackend=false;var embeddedSourceCrop:((String,CGRect)->String?)?
 var embeddedCropWindow:((CGRect,Double,Bool)->Bool)?
 var menuCropOwnsSelection=false,vrModeEnabled=false,surfaceToolsEnabled=false,surfaceCropAwaitingDrawable=false,drawableAvailable=true
 var vr180Controller:VR?=VR();var stereoProjectionBaseAspect:Double?;var nativeVideoAspect:Double?=16.0/9
 var stereoManualAspect:Double?;var stereoMenuCropAspect:Double?;var manualMenuCropAspect:Double?
 var effectiveVrGap:Gap?;var videoLayoutRotation=0.0;let cropDetector=Detector();let spineUI=Spine()
 lazy var ipcClient=CropIPCStub { [weak self] in self?.commands.append(contentsOf:$0) }
 let persistentConnection=PersistentStub()
 var playbackOperations: PlayerPlaybackOperations {PlayerPlaybackOperations(command:self,persistent:persistentConnection,packet:ipcClient)}
 var sourceCropPropertyRequested=false;var commands:[String]=[];var surfaceSamples:[CGRect]=[];var stereoSamples:[CGRect]=[]
 var appliedVideoFrame=CGRect.zero,appliedVideoFrameWindowSize=CGSize.zero;var bounds=CGRect.zero
 func refuseEmbedded(_ text:String)->Bool{true}
 func surfaceDrawableReceipt()->(Int,Int)?{drawableAvailable ? (800,450):nil}
 func refitWindowForCrop(aspect:Double?){if cropMotionPlanning{cropMotionWindowTarget=CGRect(x:100,y:100,width:800,height:400)}}
 func refitWindowForCrop(aspect:Double?,settledFrame:NSRect?=nil,completion:((GorGeometryOutcome)->Void)?=nil)->Bool {
  refitWindowForCrop(aspect:aspect);return cropMotionWindowTarget != nil
 }
 func cancelFitAnimation(){}
 func ipcCommand(_ command:String){commands.append(command)}
 func applyVideoFrame(bounds:CGRect){}
 func refreshStereoMenuGeometry(force:Bool){stereoSamples.append(visualCropRect!)}
 func publishSurfaceWindowCrop(x:Double,y:Double,cx:Double,cy:Double)->Bool {
  surfaceSamples.append(CGRect(x:cx-x/2,y:cy-y/2,width:x,height:y));return drawableAvailable
 }
 // Compile-satisfied machinery never reached in this harness: the token reply drives
 // seek_generation==cropReceiverSeekGeneration, so noteReceiverCropSeek returns before the
 // seek fence; the recovery scheduler lives inside a main-queue asyncAfter that no runloop
 // fires here. Both paths are covered by the receiver/fake-peer suites, not doubled to pass.
 func fenceCropMeasurementForSeek(){}
 func scheduleCropFreshFollowthrough(){}
 func scheduleCropCommandRecovery(){}
 func showCropDetectOSD(_ text:String){spineUI.showMPVOSD(text,force:true)}
"""
cases=r"""
}
func close(_ a:CGFloat,_ b:CGFloat)->Bool{abs(a-b)<0.000001}
func packetRows(_ lines:[String])->[[String]] {
 guard let first=lines.first,let data=first.data(using:.utf8),let obj=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
       let cmd=obj["command"] as? [String],cmd.count>=4,cmd[2]=="crop-packet",
       let payload=cmd[3].data(using:.utf8),let env=try? JSONSerialization.jsonObject(with:payload) as? [String:Any],
       let rows=env["commands"] as? [[String:Any]] else {return []}
 return rows.compactMap{$0["command"] as? [String]}
}
func packetCrops(_ lines:[String])->[String] {packetRows(lines).compactMap{$0.count==3 && $0[0]=="set_property" && $0[1]=="video-crop" ? $0[2] : nil}}
func packetFrames(_ lines:[String])->[(Double,Double,Double,Double,String)] {
 packetRows(lines).compactMap{row in
  guard row.count==5,row[0]=="script-message-to",row[1]=="gor_fit",row[2]=="crop-frame" else {return nil}
  let v=row[3].split(separator:",").map{Double($0) ?? -1};guard v.count==4 else {return nil}
  return (v[0],v[1],v[2],v[3],row[4])
 }
}
@MainActor func tokenReply(_ host:PPController) {
 guard let pending=host.cropPacketPending else {preconditionFailure("no token query in flight")}
 host.acceptCropPacketToken(pending.id,true,["session":PPController.cropPacketSession,"path":host.currentFilePath,"count":1,"seek_generation":0],host.cropPacketLocalStamp)
}
@MainActor func runCropCases() {
let full=PPController.fullSourceCrop,target=CGRect(x:0,y:0.1,width:1,height:0.8)
let native=PPController();native.embeddedBackend=true;var crops:[CGRect]=[];var windows:[CGRect]=[]
native.embeddedSourceCrop={source,rect in precondition(source=="file-a");crops.append(rect);return nil}
native.embeddedCropWindow={frame,aspect,done in windows.append(frame);return true}
native.cropRect=target;native.requestRealCrop(target);let first=native.cropMotionTimer!
precondition(crops.last==full && windows.last==native.window!.frame)
TestTime.now=0.21;first.fire();precondition(close(crops.last!.minY,0.05) && close(windows.last!.minX,50))
TestTime.now=0.42;first.fire();precondition(crops.last==target && windows.last==CGRect(x:100,y:100,width:800,height:400) && !native.cropMotionActive)
// Supersession starts at the currently displayed rect; a stale timer cannot cancel or advance its replacement.
TestTime.now=1;native.cropRect=full;native.requestRealCrop(full);let old=native.cropMotionTimer!
TestTime.now=1.21;old.fire();let midpoint=crops.last!
let next=CGRect(x:0.1,y:0,width:0.8,height:1);native.cropRect=next;native.requestRealCrop(next);let newer=native.cropMotionTimer!
precondition(crops.last==midpoint);old.fire();precondition(native.cropMotionTimer === newer && native.cropMotionActive)
TestTime.now=1.64;newer.fire();precondition(crops.last==next && !native.cropMotionActive)
// Path fence cancels future samples without applying to a replacement source.
TestTime.now=2;native.cropRect=full;native.requestRealCrop(full);let fenced=native.cropMotionTimer!,count=crops.count
native.currentFilePath="file-b";TestTime.now=2.21;fenced.fire();precondition(crops.count==count && !native.cropMotionActive)
// mpv scripted token-bound crop-packet arm: no 60 Hz timer; the first crop request acquires a
// receiver token, the validated token reply re-drives the intent, and the transition is one
// final validated packet (real requestCropPacketToken/acceptCropPacketToken, doubled socket only).
let mpv=PPController();TestTime.now=3;mpv.cropRect=target;mpv.requestRealCrop(target)
precondition(mpv.cropMotionTimer==nil && mpv.cropPacketToken==nil && mpv.cropPacketPending != nil)
precondition(mpv.persistentConnection.writes.contains{$0.contains("crop-epoch-state")})
tokenReply(mpv)
precondition(mpv.cropPacketToken != nil && !mpv.cropMotionActive)
precondition(mpv.ipcClient.offered.contains{packetCrops($0.0).contains("1920x864+0+108")})
precondition(mpv.ipcClient.offered.contains{packetFrames($0.0).contains{abs($0.0-100)<0.000001 && abs($0.1-100)<0.000001 && abs($0.2-800)<0.000001 && abs($0.3-400)<0.000001 && $0.4=="done"}})
precondition(mpv.ipcClient.offered.contains{$0.2})
precondition(mpv.ipcClient.offered.allSatisfy{$0.3})  // every scripted crop-packet offer is receiver-fenced
// Reset owns the menu but must still morph the physical crop instead of clearing it immediately.
mpv.menuCropOwnsSelection=true;mpv.cropRect=nil;mpv.requestRealCrop(full)
precondition(mpv.ipcClient.offered.contains{packetCrops($0.0).contains("")})
// A scripted cancel line precedes the replacement intent; a replaced source leaves no live motion.
mpv.cropRect=target;mpv.requestRealCrop(target)
precondition(mpv.commands.contains(MPVCommand.make(["script-message-to","gor_fit","cancel"])))
let offerCount=mpv.ipcClient.offered.count
mpv.currentFilePath="file-b"
precondition(mpv.cropMotionTimer==nil && !mpv.cropMotionActive && mpv.ipcClient.offered.count==offerCount)
// VR/surface receive this sample, not the committed endpoint.
let vr=PPController();vr.vrModeEnabled=true;TestTime.now=4;vr.cropRect=target;vr.requestRealCrop(target)
TestTime.now=4.21;vr.cropMotionTimer!.fire();precondition(close(vr.stereoSamples.last!.minY,0.05))
// A scripted non-embedded cancel goes through the real cancel path.
vr.cancelCropMotion();precondition(vr.commands.last==MPVCommand.make(["script-message-to","gor_fit","cancel"]))
let surface=PPController();surface.surfaceToolsEnabled=true;TestTime.now=5;surface.cropRect=target;surface.requestRealCrop(target)
TestTime.now=5.21;surface.cropMotionTimer!.fire();precondition(close(surface.surfaceSamples.last!.minY,0.05))
let held=PPController();held.surfaceToolsEnabled=true;held.drawableAvailable=false;held.cropRect=target;held.requestRealCrop(target)
precondition(held.cropMotionTimer==nil && held.surfaceCropAwaitingDrawable && held.cropRect==target)
// Timer service retention does not retain the controller. Native close can release it.
weak var weakHost:PPController?
do {let h=PPController();weakHost=h;TestTime.now=6;h.cropRect=target;h.requestRealCrop(target)}
precondition(weakHost==nil)
print("PASS actual shared-clock crop/window methods: native and mpv endpoints, supersession/stale timer, source fence, token-bound packet arm (final-only, receiver-fenced), VR/surface sample, drawable deferral, lifetime")
}
MainActor.assumeIsolated {runCropCases()}
"""
variants={'green':methods,
 'red-native-endpoint-jump':methods.replace('CropMotionClock.mix(from,rect,phase)','rect'),
 'red-independent-window-endpoint':methods.replace('CropMotionClock.mix(a,b,phase)','b'),
 'red-stale-timer-cancels-new':methods.replace('guard self.cropMotionGeneration==generation else{return}','guard self.cropMotionGeneration==generation else{self.cancelCropMotion();return}'),
 'red-cancel-keeps-lua-ownership':methods.replace('if cropMotionActive,!embeddedBackend,Self.gorFitScriptActive','if false'),
 'red-path-fence':methods.replace('guard self.currentFilePath==source else {self.cancelCropMotion();return}','').replace('guard host.cropMotionGeneration==generation,host.currentFilePath==source,host.cropPacketToken==openingToken else{return}','guard host.cropMotionGeneration==generation else{return}')}
swift=os.environ.get('SWIFTC') or shutil.which('swiftc') or '/tmp/swift-install/usr/bin/swiftc'
# TSAN harness artifact (not a product signal): the Swift crash backtracer's fork hangs under the
# thread sanitizer, so a crashing RED-mutant binary never reports. Disable it in the spawned binaries.
runenv={**os.environ,'SWIFT_BACKTRACE':'enable=no'}
with tempfile.TemporaryDirectory() as td:
 t=Path(td)
 for name,m in variants.items():
  p=t/'main.swift';p.write_text(head+clock+m+cases);out=t/name
  if name=='green':Path('/tmp/crop-motion-generated.swift').write_text(p.read_text())
  c=subprocess.run([swift,'-swift-version','5',str(p),'-o',str(out)],capture_output=True,text=True)
  assert c.returncode==0,(name,c.stderr)
  v=subprocess.run([str(out)],capture_output=True,text=True,env=runenv,timeout=5)
  if name=='green':assert v.returncode==0,v.stderr;print(v.stdout.strip())
  else:assert v.returncode!=0,'mutant survived: '+name;print('PASS runtime RED: '+name)


# Execute the actual pure production slot/counter, not a Python reimplementation.
ipc=(gor_src('MPVCommand.swift')).read_text()
a=ipc.index('struct IPCResponseCounter {')
b=ipc.index('// BEGIN relocated IPCClient',a)
transport=ipc[a:b]
transport_cases=r'''
func bytes(_ text:String)->Data{Data(text.utf8)}
let slot=LatestCropPacketSlot();slot.reset(1)
precondition(slot.offer("source-a\nwindow-a",generation:1,final:false,receiverFenced:true))
for i in 0..<100 {precondition(!slot.offer("source-\(i)\nwindow-\(i)",generation:1,final:false,receiverFenced:true))}
precondition(slot.take()!.payload=="source-99\nwindow-99")
// A blocked sender has at most one pending packet; final replaces intermediate and is sticky.
precondition(!slot.offer("source-final\nwindow-final",generation:1,final:true,receiverFenced:true))
precondition(!slot.offer("late-intermediate",generation:1,final:false,receiverFenced:true))
precondition(!slot.offer("duplicate-final",generation:1,final:true,receiverFenced:true))
precondition(slot.finish() != nil);let final=slot.take()!
precondition(final.final && final.payload=="source-final\nwindow-final" && slot.current(final.generation))
precondition(slot.finish()==nil)
// Source/new-transition barrier cancels queued prior-generation state, including a pending final.
slot.reset(2);precondition(slot.offer("old-final",generation:2,final:true,receiverFenced:true));slot.reset(3)
precondition(slot.take()==nil && !slot.current(2))
precondition(!slot.offer("stale",generation:2,final:true,receiverFenced:true))
precondition(!slot.offer("new-final",generation:3,final:true,receiverFenced:true));precondition(slot.finish() != nil)
precondition(slot.take()!.payload=="new-final");precondition(slot.finish()==nil)
// A worker scheduled before a discrete source/cancel barrier cannot consume the new generation.
slot.reset(4);precondition(slot.offer("old",generation:4,final:false,receiverFenced:true));slot.reset(5)
precondition(!slot.offer("new-after-barrier",generation:5,final:true,receiverFenced:true))
precondition(slot.take(scheduled:4)==nil)
precondition(slot.finish()==5)
precondition(slot.take(scheduled:5)!.payload=="new-after-barrier")
precondition(slot.finish()==nil)
var replies=IPCResponseCounter(expected:2)
precondition(!replies.consume(bytes("{\"event\":\"property-change\"}\n")))
precondition(!replies.consume(bytes("{\"event\":\"end-file\",\"error\":\"loading failed\"}\n")))
precondition(!replies.consume(bytes("{\"error\":\"success\",\"data\":1")))
precondition(!replies.consume(bytes("}\ninvalid\n")))
precondition(replies.count==1)
precondition(replies.consume(bytes("{\"error\":\"property unavailable\"}\n")))
precondition(replies.count==2) // Error responses also complete a command; not proof of applied crop.
var empty=IPCResponseCounter(expected:0);precondition(!empty.consume(bytes("{\"error\":\"success\"}\n")))
print("PASS actual production crop slot: 100-to-one, paired payload, sticky final, source barrier; batch reply counter: chunks/events/invalid/error/empty")
'''
mutants={
 'green':transport,
 'red-final-replaced':transport.replace('guard generation==next,!finalOffered','guard generation==next'),
 'red-stale-generation':transport.replace('guard generation==next,!finalOffered','guard !finalOffered'),
 'red-reset-keeps-pending':transport.replace('generation=next;pending=nil;finalOffered=false','generation=next;finalOffered=false'),
 'red-old-worker-crosses-barrier':transport.replace('if let scheduled, pending?.generation != scheduled {return nil}',''),
 'red-event-as-reply':transport.replace('object["event"] == nil, object["error"] is String','!object.isEmpty'),
 'red-error-event-as-reply':transport.replace('object["event"] == nil, ',''),
 'red-no-chunk-buffer':transport.replace('buffer.append(chunk)','buffer=chunk')}
with tempfile.TemporaryDirectory() as td:
 t=Path(td)
 for name,body in mutants.items():
  p=t/'main.swift';p.write_text('import Foundation\n'+body+transport_cases);out=t/name
  c=subprocess.run([swift,'-swift-version','5',str(p),'-o',str(out)],capture_output=True,text=True)
  assert c.returncode==0,(name,c.stderr)
  v=subprocess.run([str(out)],capture_output=True,text=True,env=runenv,timeout=5)
  if name=='green':assert v.returncode==0,v.stderr;print(v.stdout.strip())
  else:assert v.returncode!=0,'mutant survived: '+name;print('PASS transport runtime RED: '+name)


# Exercise the real IPCClient publication/drain methods on their actual serial queue.
# Only the socket peer is a recording double; no AppKit/window substitute is used here.
a=ipc.index('    private let cropPacketSlot=LatestCropPacketSlot()')
b=ipc.index('    // MARK: - Queries',a)
sender=ipc[a:b]
queue_head=r"""
import Foundation
// Harness boundary double: this segment asserts packet coalescing on the wire, never latency rows;
// the real CommandLatencyTrace (Sources/gor/Core/Diag.swift) persists rows to the session context.
final class CommandLatencyTrace {
 static let shared=CommandLatencyTrace()
 func record(kind:String,queuedMS:Double,sendMS:Double){}
}
final class IPCClient {
 static let cmdQueue=DispatchQueue(label:"crop.test.commands")
 let path="/tmp"
 static let sent=DispatchSemaphore(value:0)
 static var writes:[String]=[]
 static func socketRoundtrip(path:String,payload:String,timeout:TimeInterval,sendOnly:Bool)->[String] {
  writes.append((sendOnly ? "sendOnly:" : "wait:")+payload);sent.signal();return []
 }
"""
queue_case=r"""
}
var client:IPCClient?=IPCClient(),blocked=DispatchSemaphore(value:0)
IPCClient.cmdQueue.async {blocked.wait()}
client!.resetCropPackets(1)
client!.sendCropPacket(["old-source","old-window"],generation:1,final:false,receiverFenced:true)
IPCClient.cmdQueue.async {IPCClient.writes.append("load-barrier")}
client!.resetCropPackets(2)
for i in 0..<100 {client!.sendCropPacket(["source-\(i)","window-\(i)"],generation:2,final:false,receiverFenced:true)}
client!.sendCropPacket(["new-final-source","new-final-window"],generation:2,final:true,receiverFenced:true)
blocked.signal()
precondition(IPCClient.sent.wait(timeout:.now()+2) == .success)
IPCClient.cmdQueue.sync {}
precondition(IPCClient.writes==["load-barrier","wait:new-final-source\nnew-final-window\n"])
// Dispatch matrix on the real queue: scripted intermediate sends without the reply wait;
// scripted final, raw intermediate and raw final all keep it.
client!.resetCropPackets(3)
client!.sendCropPacket(["i-fenced"],generation:3,final:false,receiverFenced:true);IPCClient.cmdQueue.sync {}
client!.sendCropPacket(["i-raw"],generation:3,final:false,receiverFenced:false);IPCClient.cmdQueue.sync {}
client!.sendCropPacket(["f-fenced"],generation:3,final:true,receiverFenced:true);IPCClient.cmdQueue.sync {}
client!.resetCropPackets(4)
client!.sendCropPacket(["f-raw"],generation:4,final:true,receiverFenced:false);IPCClient.cmdQueue.sync {}
precondition(IPCClient.writes==["load-barrier","wait:new-final-source\nnew-final-window\n","sendOnly:i-fenced\n","wait:i-raw\n","wait:f-fenced\n","wait:f-raw\n"])
// Harness-only ASAN hygiene: the queue work is drained above; dropping the last strong reference
// lets the client deinit and release its weak side table before process exit (artifact r140/r141).
client=nil
print("PASS actual IPCClient queue: blocked sender 100 samples coalesce to final pair after discrete source barrier")
"""
# Raw Python strings must still give Swift the intended interpolation/newline escapes.
queue_case=queue_case.replace('\\\\','\\')
for name,methods in {'green':sender,'red-wrong-scheduled-generation':sender.replace('take(scheduled:scheduled)','take()')}.items():
 with tempfile.TemporaryDirectory() as td:
  p=Path(td)/'main.swift';p.write_text('import Foundation\n'+transport+queue_head+methods+queue_case);out=Path(td)/'queue'
  c=subprocess.run([swift,'-swift-version','5',str(p),'-o',str(out)],capture_output=True,text=True)
  assert c.returncode==0,(name,c.stderr)
  v=subprocess.run([str(out)],capture_output=True,text=True,env=runenv,timeout=5)
  if name=='green':assert v.returncode==0,v.stderr;print(v.stdout.strip())
  else:assert v.returncode!=0,'queue mutant survived: '+name;print('PASS queue runtime RED: '+name)


# A real Darwin Unix socket peer keeps its write side open after both replies.
# Extract the production POSIX function verbatim, so an EOF-wait mutant must time out.
if os.uname().sysname=='Darwin':
 a=ipc.index('    static func socketRoundtrip(')
 b=ipc.index('    // ── Convenience:',a)
 roundtrip=ipc[a:b]
 socket_case=r"""
let path="/tmp/crop-"+String(UUID().uuidString.prefix(8))+".sock"
let server=socket(AF_UNIX,SOCK_STREAM,0);precondition(server>=0)
defer {Darwin.close(server);unlink(path)}
var address=sockaddr_un();address.sun_family=sa_family_t(AF_UNIX)
path.withCString {src in withUnsafeMutablePointer(to:&address.sun_path) {$0.withMemoryRebound(to:CChar.self,capacity:104) {_=strncpy($0,src,103)}}}
let bound=withUnsafePointer(to:address) {$0.withMemoryRebound(to:sockaddr.self,capacity:1) {Darwin.bind(server,$0,socklen_t(MemoryLayout<sockaddr_un>.size))}}
precondition(bound==0 && listen(server,1)==0)
let release=DispatchSemaphore(value:0),done=DispatchSemaphore(value:0)
DispatchQueue.global().async {
 let peer=accept(server,nil,nil);precondition(peer>=0)
 defer {Darwin.close(peer);done.signal()}
 var request=Data(),buffer=[UInt8](repeating:0,count:1024)
 while request.filter({$0==10}).count<2 {let n=Darwin.read(peer,&buffer,buffer.count);precondition(n>0);request.append(contentsOf:buffer.prefix(n))}
 let messages=["{\"event\":\"property-change\"}\n{\"error\":\"suc", "cess\",\"data\":1}\n{\"error\":\"success\",\"data\":2}\n"]
 for message in messages {message.utf8CString.withUnsafeBufferPointer {p in precondition(Darwin.write(peer,p.baseAddress!,p.count-1)==p.count-1)};Thread.sleep(forTimeInterval:0.01)}
 // Do not send EOF until the caller has returned. The old read-until-EOF path waits 1.5s.
 _=release.wait(timeout:.now()+4)
}
let began=ProcessInfo.processInfo.systemUptime
let result=IPCClient.socketRoundtrip(path:path,payload:"{\"command\":[\"get_property\",\"a\"]}\n{\"command\":[\"get_property\",\"b\"]}\n",timeout:1.5)
let elapsed=ProcessInfo.processInfo.systemUptime-began
release.signal();precondition(done.wait(timeout:.now()+2) == .success)
precondition(elapsed<1.0 && result.count==3)
print("PASS actual production socketRoundtrip returns after replies with peer open, elapsed=\(elapsed)")
"""
 # Normalize only the test string escaping, not extracted production code.
 socket_case=socket_case.replace('\\\\','\\')
 for name,method in {'green':roundtrip,'red-read-until-eof':roundtrip.replace('if responses.consume(chunk) {break}','_ = responses.consume(chunk)')}.items():
  with tempfile.TemporaryDirectory() as td:
   p=Path(td)/'main.swift';p.write_text('import Foundation\nimport Darwin\n'+transport+'\nenum IPCClient {\n'+method+'\n}\n'+socket_case);out=Path(td)/'socket'
   c=subprocess.run([swift,'-swift-version','5',str(p),'-o',str(out)],capture_output=True,text=True)
   assert c.returncode==0,(name,c.stderr)
   v=subprocess.run([str(out)],capture_output=True,text=True,env=runenv,timeout=8)
   if name=='green':assert v.returncode==0,v.stderr;print(v.stdout.strip())
   else:assert v.returncode!=0,'socket mutant survived: '+name;print('PASS socket runtime RED: '+name)
else:
 print('Darwin socketRoundtrip execution NOT_RUN on this platform')

