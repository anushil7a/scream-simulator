"""Synthetic local reporter lifecycle checks; no aggregate/native/network execution."""
import hashlib,json,os,subprocess,sys,tempfile
from pathlib import Path
from local_run_report import Report,snapshot
n=0
def check(ok,message):
 global n
 assert ok,message;n+=1
with tempfile.TemporaryDirectory(prefix="local-report-") as directory:
 root=Path(directory);(root/"src").mkdir();(root/"tests").mkdir();(root/"tools").mkdir();(root/"vault").mkdir()
 (root/"src/A.luau").write_text("return 1")
 (root/"tests/tmp-preserve.luau").write_text("excluded")
 (root/"vault/secret.py").write_text("excluded")
 (root/"prototypes/resonance-arena").mkdir(parents=True)
 (root/"prototypes/resonance-arena/Arena.luau").write_text("return 1")
 (root/"prototypes/other.luau").write_text("excluded")
 check(list(snapshot(root))==["prototypes/resonance-arena/Arena.luau","src/A.luau"],"Hall source omitted or unrelated prototype fingerprinted")
 def read(r):return json.loads(r.path.read_text())
 stage=root/"staging/master-overworld"
 stage.mkdir(parents=True)
 inputs=[stage/name for name in ("Nexus.luau","build.py","CivicTrees.rbxm")]
 for source in inputs:source.write_bytes(b"baseline")
 (stage/"review.jpg").write_bytes(b"excluded")
 (root/"staging/draft.luau").write_text("excluded")
 run=Report(root,"build/overworld.json",["synthetic"])
 try:
  with run.session():
   for source in inputs:source.write_bytes(b"updated")
 except RuntimeError as e:
  check("INPUTS_CHANGED" in str(e),"Wrong status after Overworld changed")
 else:raise AssertionError("Changed Overworld accepted as verified")
 evidence=read(run)
 changed={k for k,v in evidence["inputsBefore"].items() if evidence["inputsAfter"].get(k)!=v}
 check(changed=={p.relative_to(root).as_posix() for p in inputs},"Missing changed map script, overlay or model")
 check("staging/draft.luau" not in evidence["inputsBefore"] and "staging/master-overworld/review.jpg" not in evidence["inputsBefore"],"Unrelated staging files included")

 r=Report(root,"build/pass.json",["synthetic"])
 check(read(r)["status"]=="RUNNING","Initial report falsely passed")
 with r.session():
  r.run([sys.executable,"-c","import sys;print('output');print('error',file=sys.stderr)"],os.environ.copy(),True)
 d=read(r);log=r.logpath.read_bytes()
 check(d["status"]=="PASSED" and d["inputsUnchanged"],"Successful run not recorded")
 check(d["commands"][0]["exitCode"]==0 and d["commands"][0]["elapsedSeconds"]>=0,"Command result missing")
 check(b'output' in log and b'error' in log and hashlib.sha256(log).hexdigest()==d["log"]["sha256"],"Log incomplete/hash mismatch")
 check(d["execution"]=="local-not-CI" and 'testedCommit' not in d,"Overstated commit/CI")
 check(d["baseCommit"] is None and d["workingTreeDirty"] is None,"Nonrepository metadata invented")
 check(all(v is None for v in d["referenceSha256"].values()),"Missing references invented")
 for mode in ('failed','interrupted','error','changed'):
  q=Report(root,"build/"+mode+".json",[mode])
  raised=False
  try:
   with q.session():
    if mode=='failed':q.run([sys.executable,'-c','raise SystemExit(7)'],os.environ.copy(),True)
    elif mode=='interrupted':raise KeyboardInterrupt()
    elif mode=='error':q.run(['nonexistent-local-report-command'],os.environ.copy())
    else:(root/'src/A.luau').write_text('return 2')
  except (KeyboardInterrupt,subprocess.CalledProcessError,FileNotFoundError,RuntimeError):raised=True
  check(raised,"Non-success run returned successful exit "+mode)
  d=read(q);check(d['status']=={'failed':'FAILED','interrupted':'INTERRUPTED','error':'ERROR','changed':'INPUTS_CHANGED'}[mode],'False completion '+mode)
  check('endedAtUtc' in d and q.log.closed,'Finalization omitted '+mode)
  if mode=='failed':check(d['commands'][0]['exitCode']==7,'Wrong failure exit')
  if mode=='error':check(d['commands'][0]['status']=='ERROR' and d['commands'][0]['exitCode'] is None,'Launch error pretends exit')
 try:Report(root,'tests/overwrite.json',[])
 except ValueError:check(True,'outside denied')
 else:raise AssertionError('Report permitted outside build')
 # Finalization failures fail the caller, while original child failures survive.
 import local_run_report as reporting
 original_snapshot=reporting.snapshot
 for fail_child in (False,True):
  q=Report(root,'build/finalize.json',[]);calls=[0]
  def broken_snapshot(root):
   calls[0]+=1
   if calls[0]>1:raise OSError('synthetic finalization failure')
   return original_snapshot(root)
  reporting.snapshot=broken_snapshot
  try:
   try:
    with q.session():
     if fail_child:raise subprocess.CalledProcessError(9,['synthetic'])
   except subprocess.CalledProcessError as exc:check(fail_child and exc.returncode==9,'Original exception replaced')
   except RuntimeError:check(not fail_child,'Finalization masked child error')
   else:raise AssertionError('Finalization failure returned success')
   check(read(q)['status']=='ERROR','Finalization did not record ERROR')
  finally:reporting.snapshot=original_snapshot
 # A binary used by a root Rojo project is part of the tested source inputs.
 (root/'assets').mkdir()
 asset=root/'assets/Beam.rbxm'
 asset.write_bytes(b'version-one')
 (root/'default.project.json').write_text(json.dumps({'tree':{'Beam':{'$path':'assets/Beam.rbxm'}}}))
 check(snapshot(root).get('assets/Beam.rbxm')==hashlib.sha256(asset.read_bytes()).hexdigest(),
       'Project asset missing from tested inputs')
 q=Report(root,'build/asset-changed.json',['synthetic'])
 try:
  with q.session():
   asset.write_bytes(b'version-two')
 except RuntimeError:check(read(q)['status']=='INPUTS_CHANGED','Asset change did not invalidate the run')
 else:raise AssertionError('Asset change left a passing report')
 # A self-consistent older pair can pass its own sidecars. It cannot replace the verified ZIP.
 import zipfile
 sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
 from package_local_playtest import PLAYTEST_FILES, package, playtest_hashes
 outputs={}
 for name in PLAYTEST_FILES:
  if name.endswith('.rbxl'):
   outputs[name]=name.encode()
   outputs[Path(name).stem+'.provenance.json']=json.dumps({
       'artifactSha256':hashlib.sha256(outputs[name]).hexdigest(),
       'build':Path(name).stem,'sourceSha256':'verified-pair'
   }).encode()
 for name,body in outputs.items(): (root/'build'/name).write_bytes(body)
 inputs=snapshot(root)
 verified={'status':'PASSED','inputsUnchanged':True,'inputsBefore':inputs,'inputsAfter':inputs,
           'suiteCounts':{'buildsRequested':True},'commands':[{'exitCode':0}],
           'playtestArtifacts':playtest_hashes(outputs)}
 archive=package(root,verified,'test-head')
 previous=archive.read_bytes()
 with zipfile.ZipFile(archive) as bundle:
  check(json.loads(bundle.read('MANIFEST.json'))['sourceCommit']=='test-head'
        and all(bundle.read(name)==body for name,body in outputs.items()),'Zip did not contain exact verified bytes')
 stale=dict(outputs)
 for name in ('CityPlayableTravelRehearsal','HallPlayableTravelRehearsal'):
  stale[name+'.rbxl']=b'older'+stale[name+'.rbxl']
  stale[name+'.provenance.json']=json.dumps({
    'artifactSha256':hashlib.sha256(stale[name+'.rbxl']).hexdigest(),
    'build':name,'sourceSha256':'matching-old-pair'
  }).encode()
  for suffix in ('.rbxl','.provenance.json'):
   (root/'build'/(name+suffix)).write_bytes(stale[name+suffix])
 check(playtest_hashes(stale)!=verified['playtestArtifacts'],'Stale pair fixture was not self-consistent')
 mixed={**outputs,'HallPlayableTravelRehearsal.rbxl':stale['HallPlayableTravelRehearsal.rbxl'],
        'HallPlayableTravelRehearsal.provenance.json':stale['HallPlayableTravelRehearsal.provenance.json']}
 try:playtest_hashes(mixed)
 except ValueError as error:check('different inputs' in str(error),'Mixed pair failed for the wrong reason')
 else:raise AssertionError('A mixed pair was reported as one verified build')
 try:package(root,verified,'test-head')
 except ValueError as error:
  check('differ from the verified build' in str(error) and archive.read_bytes()==previous,
        'Old pair overwrote the verified ZIP or failed for the wrong reason')
 else:raise AssertionError('Older matching pair was accepted')
 for name,body in outputs.items(): (root/'build'/name).write_bytes(body)
 asset.write_bytes(b'version-three')
 try:package(root,verified,'test-head')
 except ValueError as error:
  check('inputs differ' in str(error) and archive.read_bytes()==previous,'Changed asset lost the last verified ZIP')
 else:raise AssertionError('Changed source was packaged with stale evidence')
 confused=root/'excluded.project.json'
 confused.write_text(json.dumps({'tree':{'Generated':{'$path':'build/AutomaticVoiceCandidate.rbxl'}}}))
 try:snapshot(root)
 except ValueError as error:check('excluded' in str(error),'Generated file failed for the wrong reason')
 else:raise AssertionError('A generated build file was treated as a source input')
 confused.unlink()
 # A directory named like a project is not a file to hash.
 (root/'fake.project.json').mkdir()
 (root/'.hidden.project.json').write_text('{}');(root/'tmp-project.project.json').write_text('{}')
 check(not any(k.startswith(('.', 'tmp')) for k in snapshot(root)),'Hidden/tmp project inputs included')
 check('fake.project.json' not in snapshot(root),'Directory included as project')
 from unittest.mock import patch
 # snapshot canonicalizes its root; TEMP may use an 8.3 alias on Windows.
 target=root.resolve()/'link.project.json';target.write_text('{}')
 original_link=Path.is_symlink
 with patch.object(Path,'is_symlink',lambda p:p==target or original_link(p)):
  try:snapshot(root)
  except ValueError:check(True,'Project symlink rejected')
  else:raise AssertionError('Project symlink followed')
 target.unlink()
 # Abrupt stop representation is deliberately nonterminal, not inherited PASS.
 q=Report(root,'build/pass.json',['new unfinished run'])
 check(read(q)['status']=='RUNNING','Old pass survived new initialization');q.log.close()
 q.data['status']='PASSED'
 transient=PermissionError('simulated Windows sharing violation')
 transient.winerror=32
 replace=os.replace
 with patch.object(os,'replace') as swapping, patch.object(reporting.time,'sleep') as delay:
  def replace_after_lock(source,destination):
   if swapping.call_count<=2:raise transient
   replace(source,destination)
  swapping.side_effect=replace_after_lock
  q.save()
 check(read(q)['status']=='PASSED' and swapping.call_count==3 and delay.call_count==2,'Transient lock did not recover')
 q.data['status']='ERROR'
 for error,attempts in ((transient,6),(OSError('unrelated replacement error'),1)):
  with patch.object(os,'replace',side_effect=error) as swapping, patch.object(reporting.time,'sleep') as delay:
   try:q.save()
   except OSError as caught:check(caught is error,'Replacement changed the terminal error')
   else:raise AssertionError('Replacement failure returned success')
  check(swapping.call_count==attempts and delay.call_count==attempts-1,'Incorrect retry bound or unexpected retry')
  check(read(q)['status']=='PASSED','Failed replacement damaged the prior report')
 if os.name=='nt':
  import ctypes
  from ctypes import wintypes
  kernel=ctypes.WinDLL('kernel32',use_last_error=True)
  kernel.CreateFileW.argtypes=[wintypes.LPCWSTR,wintypes.DWORD,wintypes.DWORD,wintypes.LPVOID,wintypes.DWORD,wintypes.DWORD,wintypes.HANDLE]
  kernel.CreateFileW.restype=wintypes.HANDLE
  kernel.CloseHandle.argtypes=[wintypes.HANDLE]
  kernel.CloseHandle.restype=wintypes.BOOL
  # Open for reading without allowing replacement until the first retry.
  handle=kernel.CreateFileW(str(q.path),0x80000000,1,None,3,0x80,None)
  assert handle!=ctypes.c_void_p(-1).value,ctypes.get_last_error()
  def release_reader(_):
   global handle
   assert kernel.CloseHandle(handle),ctypes.get_last_error()
   handle=None
  try:
   with patch.object(reporting.time,'sleep',side_effect=release_reader) as delay:q.save()
   check(delay.call_count==1 and read(q)['status']=='ERROR','Actual Windows read lock did not recover')
   print('PASS actual Windows no-delete-share reader conflicts with replacement and recovers on retry')
  finally:
   if handle is not None:kernel.CloseHandle(handle)
 check(not list((root/'build').glob('*.tmp')),'Atomic temporary files leaked')
# Exercise the actual runner entry point without running its aggregate.
import verify_local
with tempfile.TemporaryDirectory(prefix="runner-dispatch-") as directory:
 root=Path(directory);(root/'src').mkdir();(root/'tests').mkdir();(root/'tools').mkdir()
 oldroot,oldargv,oldverify=verify_local.ROOT,sys.argv,verify_local.verify
 try:
  verify_local.ROOT=root;sys.argv=['verify_local.py','--report','build/run.json']
  seen=[]
  def fake_verify(args,report=None):
   seen.append((args.build,report is not None))
   report.run([sys.executable,'-c','print("dispatched")'],os.environ.copy(),True)
  verify_local.verify=fake_verify;verify_local.main()
  check(seen==[(False,True)],'Actual runner did not dispatch report')
  check(json.loads((root/'build/run.json').read_text())['status']=='PASSED','Actual entry lost success')
  verify_local.verify=oldverify;oldwhich=verify_local.shutil.which;verify_local.shutil.which=lambda *a,**k:None
  try:
   try:verify_local.main()
   except SystemExit:pass
   else:raise AssertionError('Missing tool accepted')
   check(json.loads((root/'build/run.json').read_text())['status']=='ERROR','Missing tool retained prior PASS')
  finally:verify_local.shutil.which=oldwhich
  sys.argv=['verify_local.py'];verify_local.verify=lambda args,report=None:seen.append(report)
  verify_local.main();check(seen[-1] is None,'Default invocation enabled reporting')
 finally:verify_local.ROOT=oldroot;verify_local.verify=oldverify;sys.argv=oldargv
print('PASS',n,'local reporter lifecycle assertions; synthetic child commands only')
