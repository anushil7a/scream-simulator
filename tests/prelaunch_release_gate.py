"""Actual local release gate: no deployment, permissions or native service calls."""
from pathlib import Path
import importlib.util
import hashlib
import json
import subprocess
import tempfile
from unittest.mock import patch

import build_candidate
from quest_writer_preflight import validate_candidate
R=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('gate',R/'tools/developer_access_preflight.py');gate=importlib.util.module_from_spec(spec);spec.loader.exec_module(gate)
source=(R/'src/ServerScriptService/DeveloperAccess.luau').read_text();checks=0
def check(ok,message):
 global checks
 assert ok,message;checks+=1
check(gate.release_gate()['status']=='PASS_LOCAL_DISABLED_CONFIG_ONLY','Reviewed disabled config rejected')
flag='Access.PrelaunchAllTesters = false'
check(gate.release_gate(source.replace(flag,'Access.PrelaunchAllTesters = true'))['status']=='BLOCKED','Enabled tools passed release')
for bad in ['',source.replace(flag,''),source.replace(flag,'Access.PrelaunchAllTesters = nil'),source.replace(flag,'Access.PrelaunchAllTesters = "false"'),source.replace(flag,flag+' or true'),source+'\nAccess.PrelaunchAllTesters = true',source.replace('creatorId == Access.OwnerUserId','true'),source.replace('Access.OwnerUserId = 11499795799','Access.OwnerUserId = 1'),source.replace('[10769005350] = true','[1] = true'),source.replace('Access.PrelaunchUniverseIds[universeId] == true','true')]:
 check(gate.release_gate(bad)['status']=='BLOCKED','Unknown/malformed/unsafe source accepted')
check(gate.release_gate(source.replace('and placeId == 90337242377543',''))['status']=='BLOCKED','Exact City Preview helper bypass accepted')
check(gate.release_gate(source.replace('Access.CityPreviewOwnerTools = true','Access.CityPreviewOwnerTools = false'))['status']=='BLOCKED','Changed owner-tool policy passed release')
for old,new in (
 ('WORLD_PAIR_OWNER_TOOLS = true','WORLD_PAIR_OWNER_TOOLS = false'),
 ('WORLD_PAIR_OWNER_USER_ID = 218290636','WORLD_PAIR_OWNER_USER_ID = 11499795799'),
 ('WORLD_PAIR_UNIVERSE_ID = 10776634121','WORLD_PAIR_UNIVERSE_ID = 10776634122'),
 ('placeId == 115277690549844','true'),
 ('DEC14_UNIVERSE_ID = 10787608691','DEC14_UNIVERSE_ID = 10787608692'),
 ('placeId == 113152333117169','true'),
 ('placeId == 140676738075387','true'),
):
 check(old in source and gate.release_gate(source.replace(old,new))['status']=='BLOCKED','Unreviewed world-pair policy passed release')
old=gate.ACCESS;gate.ACCESS=R/'build'/'intentionally-absent-prelaunch-config.luau'
try:check(gate.release_gate()['status']=='BLOCKED','Missing config accepted')
finally:gate.ACCESS=old
builder=(R/'tests/build_candidate.py').read_text()
check("'prelaunchTestTools':developer_access_gate()" in builder,'Candidate omits gate')
print('PASS',checks,'actual prelaunch release gate assertions; local source only')

# Test the standalone builder against an isolated checkout and mock tool output.
with tempfile.TemporaryDirectory(prefix='candidate-build-regression-') as directory:
 root=Path(directory)
 output=root/'build';output.mkdir()
 (root/'src').mkdir()
 (root/'src'/'Example.luau').write_text('return 1')
 (root/'default.project.json').write_text('{"tree":{"Workspace":{}}}')
 artifact=output/'AutomaticVoiceCandidate.rbxl'
 sidecar=output/'AutomaticVoiceCandidate.provenance.json'
 previous=b'previous verified candidate'
 previous_metadata=json.dumps({'artifactSha256':hashlib.sha256(previous).hexdigest()})
 artifact.write_bytes(previous);sidecar.write_text(previous_metadata)

 def fake_rojo(command,**kwargs):
  target=Path(command[-1])
  if target.suffix=='.rbxlx':
   target.write_text('<roblox><Item class="ModuleScript"><Properties><string name="Source">return 1</string></Properties></Item>'
                     +voice_xml+'</roblox>')
  else:
   target.write_bytes(candidate_bytes)
   if failed_compile:
    raise subprocess.CalledProcessError(1,command)
   if input_changes:
    (root/'src'/'Example.luau').write_text('return 2')

 with (patch.object(build_candidate,'ROOT',root),patch.object(build_candidate.subprocess,'run',side_effect=fake_rojo)):
  candidate_bytes=b'candidate bytes'
  input_changes=False
  enabled_voice = ('<Item class="VoiceChatService"><Properties><token name="UseAudioApi">2</token>'
                   '<bool name="EnableDefaultVoice">true</bool></Properties></Item>')
  failed_compile=False
  for voice_xml in ('',enabled_voice.replace('>2<','>0<'),enabled_voice.replace('>true<','>false<')):
   try:build_candidate.main()
   except ValueError as error:check('VoiceChatService' in str(error),'Wrong voice configuration diagnostic')
   else:raise AssertionError('Candidate accepted unusable serialized voice configuration')
   check(artifact.read_bytes()==previous and sidecar.read_text()==previous_metadata,
         'Invalid voice config replaced the last verified City build')
  voice_xml=enabled_voice
  failed_compile=True
  try:build_candidate.main()
  except subprocess.CalledProcessError:pass
  else:raise AssertionError('Injected candidate compiler failure was ignored')
  check(artifact.read_bytes()==previous and sidecar.exists() and sidecar.read_text()==previous_metadata,
        'Failed binary build replaced the last verified City candidate')

  failed_compile=False
  input_changes=True
  try:build_candidate.main()
  except RuntimeError as error:check('Sources changed' in str(error),'Wrong changed-input diagnostic')
  else:raise AssertionError('Changed source was ignored')
  check(artifact.read_bytes()==previous and sidecar.read_text()==previous_metadata,
        'Changed inputs replaced the last verified City candidate')
  (root/'src'/'Example.luau').write_text('return 1')
  input_changes=False

  real_replace=Path.replace
  def replace(path,target):
   if target==locked:
    raise PermissionError('Simulated open candidate output')
   return real_replace(path,target)

  locked=artifact
  with patch.object(Path,'replace',replace):
   try:build_candidate.main()
   except PermissionError:pass
   else:raise AssertionError('Locked binary replacement was ignored')
  check(artifact.read_bytes()==previous and sidecar.read_text()==previous_metadata,
        'Locked binary replacement invalidated the last verified City candidate')

  build_candidate.main()
  check(artifact.read_bytes()==candidate_bytes and
        json.loads(sidecar.read_text())['artifactSha256']==hashlib.sha256(artifact.read_bytes()).hexdigest(),
        'Candidate and its provenance disagree after a successful build')

  locked=sidecar
  candidate_bytes=b'other binary'
  with patch.object(Path,'replace',replace):
   try:build_candidate.main()
   except PermissionError:pass
   else:raise AssertionError('Locked provenance replacement was ignored')
  check(artifact.read_bytes()==candidate_bytes,'The sidecar lock did not exercise the partially installed state')
  metadata=json.loads(sidecar.read_text())
  project_hash=hashlib.sha256((root/'default.project.json').read_bytes()).hexdigest()
  sources={str(Path('src','Example.luau')):hashlib.sha256(b'return 1').hexdigest()}
  try:validate_candidate(metadata,artifact.read_bytes(),sources,project_hash,{})
  except ValueError as error:check('artifact hash does not match' in str(error),'Wrong preflight rejection')
  else:raise AssertionError('Preflight accepted stale provenance after an interrupted installation')

print('PASS',checks,'local release metadata and candidate staging assertions')
