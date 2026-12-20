import importlib.util, tempfile, io, contextlib, re
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def load(path):
    spec=importlib.util.spec_from_file_location('arch_edge',path); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
src=(root/'tools/architecture.py').read_text()
def member(key='gor',name='gor',package='.',deps=('GorAVCore',)):
    return {'key':key,'name':name,'path':'Sources/gor','package':package,'dependencies':set(deps),'local_names':set(),'sources':None,'exclude':[],'resources':[]}
def run(a,imp,members=None,complete=True,current='gor'):
    with tempfile.TemporaryDirectory() as t:
        t=Path(t); f='Sources/gor/Picture/X.swift'; (t/f).parent.mkdir(parents=True); (t/f).write_text('import Foundation\nimport %s\n'%imp)
        g=a.TargetGraph(); g.members=members if members is not None else [member()]; g.complete=complete
        rows=[[f,'swift',current,'-','x','2','']]
        with contextlib.redirect_stdout(io.StringIO()):
            return {r for (_,r) in a.violations(t,rows,g)}
def core_clean(r): return not any(x in r for x in ('edge:GorAVCore','gorav-internal:GorAVCore'))
def core_fail(r): return 'gorav-internal:GorAVCore' in r or 'edge:GorAVCore' in r
a=load(root/'tools/architecture.py')
# positive: canonical root gor target with direct GorAVCore
r=run(a,'GorAVCore'); assert core_clean(r), r
print('PASS root gor + direct GorAVCore: neither edge nor gorav-internal finding')
# negatives, each must still FAIL
CASES={
 'no direct dependency':dict(members=[member(deps=())]),
 'foreign gor-named target (other package)':dict(members=[member(package='Packages/foreign')]),
 'incomplete graph':dict(complete=False),
 'overlapping owners':dict(members=[member(),member(key='GorOther',name='GorOther')]),
 'other root target':dict(members=[member(key='GorOther',name='GorOther')]),
 'current is not gor':dict(current='-'),
 'no members (unassigned)':dict(members=[]),
}
for label,kw in CASES.items():
    r=run(a,'GorAVCore',**kw); assert core_fail(r), (label,r)
    print('PASS refused:',label)
for bad in ['GorAVMetalPresenter','GorAVPlaybackCore','GorAVFFmpegAdapter']:
    r=run(a,bad); assert 'edge:'+bad in r and 'gorav-internal:'+bad in r, (bad,r)
    print('PASS unauthorized gor import refused (edge and gorav-internal):',bad)
# mutants of the checker: the test must detect each one
def mutant(old,new):
    assert src.count(old)>=1, old
    m=src.replace(old,new,1)
    assert m!=src
    with tempfile.TemporaryDirectory() as t:
        p=Path(t)/'architecture.py'; p.write_text(m); return load(p)
m=mutant("or (root_core_edge and imported == 'GorAVCore')","")
assert not core_clean(run(m,'GorAVCore')); print('PASS mutant (exception removed): positive case fails')
m=mutant("(root_core_edge and imported == 'GorAVCore')","(root_core_edge)")
assert 'gorav-internal:GorAVPlaybackCore' not in run(m,'GorAVPlaybackCore'); print('PASS mutant (any GorAV import): detectable, PlaybackCore would pass')
m=mutant("owner['package'] == '.' and ","")
assert core_clean(run(m,'GorAVCore',members=[member(package='Packages/foreign')])); print('PASS mutant (package check dropped): foreign target would pass')
m=mutant("targets.complete and owner is not None and current == 'gor'","owner is not None and current == 'gor'")
assert core_clean(run(m,'GorAVCore',complete=False)); print('PASS mutant (complete check dropped): incomplete graph would pass')
m=mutant("and 'GorAVCore' in direct and ","and ")
assert core_clean(run(m,'GorAVCore',members=[member(deps=())])); print('PASS mutant (direct dependency check dropped): would pass')
m=mutant(" and owner.get('name', owner['key']) == 'gor'","")
assert core_clean(run(m,'GorAVCore',members=[member(key='GorOther',name='GorOther')])); print('PASS mutant (gor name check dropped): other root target would pass')
# allowance table mutant: removing ALLOWED['gor'] Core must report edge:GorAVCore
# gorencode joined the allowance with the provider C shim (architecture.py:48, PRODUCT_C pinned); the mutant drops only GorAVCore
m=mutant("{'GorAVCore', 'gorencode'}","{'gorencode'}")
assert 'edge:GorAVCore' in run(m,'GorAVCore'); print('PASS mutant (allowance removed) fails with edge:GorAVCore')
wide=src.replace("{'GorAVCore', 'gorencode'}","{'GorAVCore','GorAVPlaybackCore', 'gorencode'}",1)
with tempfile.TemporaryDirectory() as t:
    p=Path(t)/'architecture.py'; p.write_text(wide); w=load(p)
    assert 'edge:GorAVPlaybackCore' not in run(w,'GorAVPlaybackCore')
print('PASS widening mutant is detectable by this test (PlaybackCore would pass if widened)')
