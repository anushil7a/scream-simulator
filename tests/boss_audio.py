"""Actual audio adapter and event gate with fake services; no native playback claim."""
from pathlib import Path
import ast,sys,tempfile,subprocess
R=Path(__file__).resolve().parents[1]
tree=ast.parse((R/'tests/gameplay_audio.py').read_text())
setup=next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='setup' for t in n.targets))
setup=setup.replace('GameplayAudioConfig','BossAudioConfig').replace('settings.Asset=function(kind)return settings.Cues[kind] and "rbxassetid://123" end','')
setup=setup.replace('local nodes={}', 'local nodes={};local invalidProbe=false')
setup=setup.replace('class=class,plays=0', 'class=class,IsLoaded=false,plays=0')
setup=setup.replace('nil;fn() end', 'nil;fn(assets[1]) end')
setup=setup.replace(' callback(assets[1],failAll and "Failure" or "Success")', '''
 local probe=assets[1]
 if not (#assets==1 and type(probe)=='table' and probe.class=='Sound' and probe.Name=='BossCuePreload'
  and (probe.Parent==soundService or (probe.Parent and probe.Parent.Parent==workspace)) and probe.Volume==0 and not probe.PlayOnRemove and probe.plays==0) then invalidProbe=true;return end
 probe.IsLoaded=not failAll
 if callback then callback(probe.SoundId,failAll and "Failure" or "Success") end''')
source=(R/'src/StarterPlayer/StarterPlayerScripts/BossAudio.luau').read_text()
position_source=(R/'src/StarterPlayer/StarterPlayerScripts/CombatAudioPosition.luau').read_text()
source=source.replace('require(script.Parent:WaitForChild("CombatAudioPosition"))','(function()\n'+position_source+'\nend)()')
checks=r'''
end)()
local n=0;local function check(v,m)assert(v,m);n+=1 end
local expected={metronome={9114125864,9114126496},aurelia={1840525342,9119072660},golem={9125869504,9118617342},
 typhon={9125514674,9113343286},ignis={9114446852,9117985933},leviathan={9113467357,9119742466},
 conductor={9116394545,9114630316}}
for id,pair in pairs(expected)do
 for i,stage in ipairs({'tell','impact'})do
  for variant=1,2 do
   local key=settings.Key(id,stage,variant)
   check(key and settings.Asset(key)=='rbxassetid://'..pair[i],'Missing or incorrect themed boss asset: '..id..' '..stage)
  end
 end
end
local unique={};for k in pairs(settings.Cues)do unique[settings.Asset(k)]=true end
local count=0;for _ in pairs(unique)do count+=1 end
local a=Audio.new();check(not a:Play('metronome_tell_1',0,42),'Cold playback allocated')
loadJobs();check(not invalidProbe,'Boss preload did not use a silent Sound instance')
check(attempts==count,'Preload not deduplicated')
local spatial=0
for _,sound in ipairs(nodes) do
 if sound.class=='Sound' and sound.Name=='BossCuePreload' then
  spatial+=1
  check(sound.SoundGroup.Volume==4,'Boss emitter group gain changed')
  check(sound.Parent.Name=='LocalBossAudio' and sound.Parent.Parent==workspace and sound.RollOffMode==Enum.RollOffMode.InverseTapered,'Boss cue lost spatial routing')
  check(sound.RollOffMinDistance==38 and sound.RollOffMaxDistance==70,'Boss cue range misses combat ring')
 end
end
check(spatial==count,'Boss emitter coverage changed')
check(a:Play('metronome_tell_1',.25,42),'Sound instance preload did not unlock the cue')
local lease=a.entries[1].handle
check(lease.sound.plays==1,'Cached metronome failed to play its first tick')
check(not a:Play('metronome_tell_2',.5,123) and lease.anchor.Position==42 and #a.entries==1,
 'Busy asset accepted a second lease or moved')
a:Clear()
check(lease.sound.Parent==lease.anchor and lease.sound.Volume==0 and not lease.sound.playing,'Release failed to keep a silent loaded emitter')
check(a:Play('metronome_tell_2',.75,123) and a.entries[1].handle.sound==lease.sound and lease.anchor.Position==123
 and lease.sound.TimePosition==0 and lease.sound.PlaybackSpeed==settings.Speed('metronome_tell_2'),'New lease did not reuse/reset loaded emitter')
a:Clear()
local function probes()
 local total=0
 for _,node in ipairs(nodes)do
  if node.Name=='BossCuePreload' then
   total+=1;check(node.destroys==1 and not node.Parent,'Pooled preload Sound leaked')
  end
 end
 return total
end

for i,key in ipairs({'metronome_tell_1','golem_tell_1','ignis_tell_1','leviathan_tell_1'})do
 check(a:Play(key,1,42),'Theme not playable after success')
 check(a.entries[i].handle.sound.playing,'Ready theme did not start immediately: '..key)
end
check(not a:Play('conductor_tell_1',1,42),'Global concurrency cap escaped')
local function bossGain()
 local gain=0
 for _,e in ipairs(a.entries) do
  local sound=e.handle.sound
  gain+=sound.Volume*sound.SoundGroup.Volume
 end
 return gain
end
check(math.abs(bossGain()-.32)<.000001,'Boss mix missed 8x budget')
a:SetContext(true,false);a:Step(1,.1)
check(math.abs(bossGain()-.08)<.000001,'Voice duck missing')
a:CancelTell('golem');check(#a.entries==3,'Canceled tell retained')
a:SetEnabled(false);check(#a.entries==0 and not a:Play('conductor_tell_1',2,42),'Mute did not stop/reject')
a:SetEnabled(true);a:SetContext(false,true);check(not a:Play('conductor_tell_1',2,42),'Calibration allowed playback')
a:SetContext(false,false);check(a:Play('conductor_impact_2',3,42),'Impact2 unavailable')
local h=a.entries[1].handle;check(not h.sound.Looped and h.sound.PlaybackSpeed==settings.Cues.conductor_impact_2.Speed,'Pattern pitch/one-shot changed')
check(not h.anchor.CanCollide and not h.anchor.CanTouch and not h.anchor.CanQuery,'Audio altered geometry')
a:Step(5,.1);check(#a.entries==0 and h.anchor.destroys==0 and not h.sound.playing and h.sound.Volume==0,'Lifetime leaked')
a:SetContext(false,false)
for _,key in ipairs({'metronome_impact_1','golem_impact_1','ignis_impact_1','leviathan_impact_1'})do check(a:Play(key,6,42),'Impact fill failed')end
check(a:Play('conductor_tell_1',6,42) and #a.entries==4,'Warning did not replace decorative impact')
a:Destroy();a:Destroy();check(not a:Play('metronome_tell_1',8,42) and lease.anchor.destroys==1,'Destroyed adapter revived or leaked an anchor')
check(probes()==count,'Preload allocated more than one Sound per asset')
failAll=true;local failed=Audio.new();local before=attempts;loadJobs();check(attempts-before==count*3,'Failed preload unbounded')
check(not failed:Play('metronome_tell_1',9,42) and #failed.entries==0,'Missing asset made emitter')
failed:Destroy();failAll=false
check(probes()==count*2,'Retry allocated extra preload Sounds or failed cleanup')
local gone=Audio.new();before=attempts;gone:Destroy();loadJobs();check(attempts==before,'Queued work after teardown')
local muted=Audio.new();muted:SetEnabled(false);loadJobs();check(not muted:Play('metronome_tell_1',10,42),'Late load unmuted');muted:Destroy()
local interrupted=Audio.new()
duringLoad=function(probe)interrupted:Destroy();check(probe.destroys==1 and not probe.Parent,'Teardown leaked an in-flight probe')end
before=attempts;loadJobs();check(attempts==before+1,'Teardown retried an interrupted preload')

local rhythm=Audio.new();loadJobs()
check(rhythm:Play('metronome_tell_1',20,42),'Metronome tell not admitted')
local tick=rhythm.entries[1].handle.sound
local function walk(start,finish)
 for _,age in ipairs({.08,.16,.24,.32,.34,.42,.50,.58,.66,.68,.76,.84,.92,1})do
  if age>start and age<=finish then rhythm:Step(20+age,.04) end
 end
end
walk(0,.32);check(tick.plays==1 and tick.stops==1,'First tick did not stop before the next beat')
walk(.32,.66);check(tick.plays==2,'Second tick missed its .34-second beat')
walk(.66,1);check(tick.plays==3 and tick.stops==3 and #rhythm.entries==1,'Third tick missed .68 or the sequence created extra emitters')
rhythm:CancelTell('metronome');check(#rhythm.entries==0,'Confirmed release did not cancel old ticks')
check(rhythm:Play('metronome_impact_1',21.5,42),'Single confirmed tock not admitted')
local tock=rhythm.entries[1].handle.sound;rhythm:Step(21.84,.04);rhythm:Step(22.18,.04)
check(tock.plays==1 and tock.PlaybackSpeed<tick.PlaybackSpeed,'Confirmed impact added ticks or was not lower pitched')
rhythm:Clear()
rhythm:Play('metronome_tell_1',25,42);local stalled=rhythm.entries[1].handle.sound
local stalledPlays=stalled.plays
rhythm:Step(25.7,.7);rhythm:Step(25.75,.05)
check(stalled.plays==stalledPlays,'A stalled tell caught up missed beats')
rhythm:CancelTell('metronome');rhythm:Step(25.8,.05);check(stalled.plays==stalledPlays and #rhythm.entries==0,'Canceled tell replayed a beat')
rhythm:Play('metronome_tell_2',27,42);local disabled=rhythm.entries[1].handle.sound
local disabledPlays=disabled.plays
rhythm:SetEnabled(false);rhythm:Step(27.34,.04);rhythm:SetEnabled(true);rhythm:Step(27.68,.04)
check(disabled.plays==disabledPlays and #rhythm.entries==0,'Disabled tell resumed its previous beat schedule')

rhythm:Play('golem_tell_1',28,42);local slow=rhythm.entries[1].handle.sound;rhythm:Clear()
slow.IsLoaded=false
check(not rhythm:Play('golem_tell_1',29,42),'Unloaded sound was queued for late playback')
local oldPlays=slow.plays
slow.IsLoaded=true;rhythm:Step(29.2,.2);check(slow.plays==oldPlays,'Expired emitter played after loading')
rhythm:Play('metronome_tell_1',31,42);rhythm:Play('golem_tell_1',31,42)
local duckTick=rhythm.entries[1].handle.sound
local duckPlays=duckTick.plays
rhythm:Step(31.16,.16);rhythm:Step(31.24,.08);rhythm:Step(31.32,.08)
rhythm:SetContext(true,false);rhythm:Step(31.34,.02)
check(duckTick.plays==duckPlays+1 and duckTick.totalAtPlay<=settings.TotalVolume*settings.VoiceDuck+.000001,
 'Repeated tick began before the other cue was ducked')
rhythm:Destroy()

local custom=settings.Cues.metronome_tell_2
custom.AssetId='4444'
local authored=Audio.new();loadJobs()
check(authored:Play('metronome_tell_2',40,42),'Original owner override failed')
local original=authored.entries[1].handle.sound
for _,age in ipairs({.08,.16,.24,.32,.34,.42,.50,.58,.66,.68})do authored:Step(40+age,.04) end
check(original.SoundId=='rbxassetid://4444' and original.PlaybackSpeed==1.06 and original.plays==1,
 'Original override changed pitch or added generated ticks')
authored:Destroy();custom.AssetId=''
do
 local origin=vector.create(0,2,0)
 local root={Position=origin}
 local player={Character={FindFirstChild=function(_,name)if name=="HumanoidRootPart" then return root end end}}
 local zoom=Audio.new(player);loadJobs()
 local eye=origin+vector.create(126,0,168)
 local source=origin+vector.create(32,0,-24)
 local camera={CFrame={Position=eye},Focus={Position=origin}}
 workspace.CurrentCamera=camera
 for i,kind in ipairs({"metronome_tell_1","ignis_impact_1"}) do
  local now=50+i
  check(zoom:Play(kind,now,source),"Zoom cue dropped")
  local h=zoom.entries[1].handle
  local function checkBearing()
   local delta=source-camera.CFrame.Position
   check(vector.magnitude(h.anchor.Position-(camera.CFrame.Position+vector.normalize(delta)*40))<.001,
    "Boss cue lost zoom bearing or player distance")
  end
  checkBearing()
  camera.CFrame.Position=origin+vector.create(210,0,0)
  zoom:Step(now+.04,.04);checkBearing()
  camera.CFrame.Position=origin+vector.create(0,0,12)
  zoom:Step(now+.08,.04)
  check(h.anchor.Position==source and h.sound.plays==1,"Zoom return moved or replayed boss cue")
  camera.CFrame.Position=eye
  root.Position=origin+vector.create(0,0,90)
  zoom:Step(now+.12,.04)
  check(h.anchor.Position==source,"Distant boss gain extended")
  root.Position=origin
  zoom:Step(now+.16,.04);checkBearing()
  player.Character=nil
  zoom:Step(now+.2,.04)
  check(h.anchor.Position==source,"Lost character retained projected boss cue")
  player.Character={FindFirstChild=function()return root end}
  zoom:Clear()
 end
 zoom:Destroy()
end
print('PASS '..n..' actual boss adapter bounded-loading/mix checks')
'''
def run(text, expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',delete=False)as f:f.write(text);p=Path(f.name)
 try:
  if expected:
   result=subprocess.run(['luau',str(p)],cwd=R,capture_output=True,text=True)
   assert result.returncode and expected in result.stderr,result.stdout+result.stderr
   print('PASS negative control:',expected)
  else:
   subprocess.run(['luau',str(p)],cwd=R,check=True)
 finally:p.unlink()
run(setup+source+checks)
if '--negative-controls' in sys.argv:
 for old,new,expected in (
  ('handle.anchor.Position=audioPosition(workspace.CurrentCamera,handle.position,distance,Settings.Range)',
   'handle.anchor.Position=handle.position','Boss cue lost zoom bearing or player distance'),
  ('distance<=range','true','Distant boss gain extended'),
  ('if handle.anchor then','if handle.anchor and (root or not player) then','Lost character retained projected boss cue'),
  ('PreloadAsync({sound}', 'PreloadAsync({asset}', 'Boss preload did not use a silent Sound instance'),
  ('math.min(2,math.floor', 'math.min(1,math.floor', 'Third tick missed .68'),
  (' and (not handle.lastAge or age-handle.lastAge<=.12)', '', 'A stalled tell caught up missed beats'),
  ('local sound=emitter.sound\n  sound.Name', 'local sound=Instance.new("Sound")\n  sound.Name', 'Cached metronome failed to play its first tick'),
  (' and not emitter.busy', '', 'Busy asset accepted a second lease or moved'),
  (' and emitter.sound.IsLoaded', '', 'Unloaded sound was queued for late playback'),
  ('#self.entries>=Settings.Limit', '#self.entries>Settings.Limit', 'Warning did not replace decorative impact'),
 ):
  assert old in source,old
  run(setup+source.replace(old,new,1)+checks,expected)
 config=(R/'src/ReplicatedStorage/Shared/BossAudioConfig.luau').read_text()
 require='local original=require("../src/ReplicatedStorage/Shared/BossAudioConfig")'
 for old,new,expected in (
  ('GroupVolume=4','GroupVolume=.5','Boss emitter group gain changed'),
  ('TotalVolume=.08','TotalVolume=.14','Boss mix missed 8x budget'),
  ('VoiceDuck=.25','VoiceDuck=1','Voice duck missing'),
  ('Spatial=true','Spatial=false','Boss cue lost spatial routing'),
  ('NearDistance=38','NearDistance=8','Boss cue range misses combat ring'),
  ('typhon={tell=9125514674', 'omitted={tell=9125514674', 'Missing or incorrect themed boss asset: typhon'),
  (' and not original(cue)', '', 'Original override changed pitch or added generated ticks'),
 ):
  assert old in config and require in setup,old
  mutated=setup.replace(require,'local original=(function()\n'+config.replace(old,new,1)+'\nend)()')
  run(mutated+source+checks,expected)
events_require="local Events=require('../src/StarterPlayer/StarterPlayerScripts/BossAudioEvents')"
event_checks=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local calls={};local cancels=0
local gate=Events.new(function(...)table.insert(calls,{...})end,function()cancels+=1 end)
local model={};local function step(serial,deadline,impact,at,state,now,allowed)gate:Step(model,'golem',serial,deadline,impact,at,state,now,{},allowed~=false)end
step(0,0,0,0,'Idle',0);check(#calls==0,'Initial playback')
step(1,0,0,0,'Idle',1);check(#calls==0,'Split serial burned or played early')
step(1,3,0,0,'Windup',1.05);check(#calls==1 and calls[1][2]=='tell','Split tell not retried')
step(1,3,0,0,'Windup',1.1);check(#calls==1,'Duplicate tell')
step(1,3,1,0,'Recovery',3);check(#calls==1,'Impact before timestamp')
step(1,3,1,3,'Recovery',3.05);check(#calls==2 and calls[2][2]=='impact','Split impact not retried')
step(1,3,1,3,'Recovery',3.1);check(#calls==2,'Duplicate impact')
step(2,6,1,3,'Windup',4,false);step(2,6,1,3,'Windup',4.1,true);check(#calls==2,'Mute/range replay')
step(2,6,2,5,'Recovery',6);check(#calls==2,'Stale impact played')
step(3,9,2,5,'Windup',7);check(#calls==3,'Next tell rejected');local before=cancels
step(3,9,2,5,'Idle',7.1);check(cancels>before,'Canceled attack tell retained')
model={};step(8,12,8,10,'Recovery',10);check(#calls==3,'Replacement replay')
gate:RemoveAbsent({});check(next(gate.seen)==nil,'Unstreamed boss retained');gate:Clear()
local played={};local g=Events.new(function(...)table.insert(played,{...})end,function()end)
local m={}
g:Step(m,'golem',0,0,0,0,'Idle',0,{},true)
g:Step(m,'golem',1,2,0,0,'Windup',1,{},true)
g:Step(m,'golem',1,2,1,2,'Recovery',2,{},true)
g:Step(m,'golem',2,5,1,2,'Windup',3,{},true)
g:Step(m,'golem',2,5,2,2,'Recovery',5,{},true)
check(#played==3,'Previous positive timestamp played/consumed new impact')
g:Step(m,'golem',2,5,2,5,'Recovery',5.05,{},true)
check(#played==4 and played[4][2]=='impact','New timestamp did not rescue pending impact')
g:Step(m,'golem',2,5,2,5,'Recovery',5.1,{},true);check(#played==4,'Retried impact duplicated')
local started={};local stopped=0
local split=Events.new(function(_,stage)table.insert(started,stage)end,function()stopped+=1 end)
local function push(serial,deadline,impact,at,state,now)
 split:Step(m,'golem',serial,deadline,impact,at,state,now,{},true)
end
push(0,0,0,0,'Idle',0)
push(1,3,1,0,'Windup',2.95)
check(#started==0,'Confirmed impact started a late tell from stale Windup')
push(1,3,0,0,'Windup',2.97)
check(#started==0,'Pending tell admission returned after confirmed impact was observed')
push(1,3,1,3,'Recovery',3.04)
check(#started==1 and started[1]=='impact','Fresh impact did not follow delayed timestamp')
push(1,3,1,3,'Recovery',3.09)
check(#started==1,'Split order duplicated the impact')
push(2,5,1,3,'Windup',4.65)
check(#started==2 and started[2]=='tell','New ordinary windup lost its tell')
local cancelBefore=stopped
push(2,5,2,3,'Windup',5.03)
check(stopped==cancelBefore+1 and #started==2,'Confirmed impact left the active tell running until timestamp')
push(2,5,2,5,'Recovery',5.07)
check(#started==3 and started[3]=='impact','Confirmed late impact did not play once')
local function earlyImpact(lag,allowed)
 local recorded={}
 local early=Events.new(function(_,stage,number)table.insert(recorded,{stage,number})end,function()end)
 early:Step(m,'golem',1,2,1,2,'Recovery',2,{},true)
 -- Confirm the next impact while the attack number still refers to the previous cast.
 early:Step(m,'golem',1,2,2,5,'Recovery',5.02,{},allowed)
 check(#recorded==0,'Impact escaped the matching attack-number check')
 early:Step(m,'golem',2,5,2,5,'Recovery',5+lag,{},true)
 early:Step(m,'golem',2,5,2,5,'Recovery',5+lag+.02,{},true)
 return recorded
end
local recovered=earlyImpact(.14,true)
check(#recovered==1 and recovered[1][1]=='impact' and recovered[1][2]==2,'Fresh impact was consumed before its attack number arrived')
check(#earlyImpact(.27,true)==0,'Delayed attack number replayed an expired impact')
check(#earlyImpact(.14,false)==0,'An impact first seen while disabled replayed after enabling')
local muted={}
local muteGate=Events.new(function(_,stage)table.insert(muted,stage)end,function()end)
muteGate:Step(m,'golem',1,3,0,0,'Windup',2.8,{},true)
muteGate:Step(m,'golem',1,3,1,0,'Recovery',3.01,{},false)
muteGate:Step(m,'golem',1,3,1,3,'Recovery',3.08,{},true)
check(#muted==0,'Impact with a stale timestamp replayed after enabling')
muteGate:Step(m,'golem',2,6,1,3,'Windup',5,{},true)
muteGate:Step(m,'golem',2,6,2,6,'Recovery',6,{},true)
check(#muted==2 and muted[1]=='tell' and muted[2]=='impact','Suppression carried into the next attack')
print('PASS '..n..' actual boss event serial/split/stale/cancellation checks')
'''
run(events_require+event_checks)
if '--negative-controls' in sys.argv:
 events=(R/'src/StarterPlayer/StarterPlayerScripts/BossAudioEvents.luau').read_text()
 for old,new,expected in (
  ("if fresh and (impact<=entry.serial or entry.suppressedImpact) then", "if fresh then",
   "Fresh impact was consumed before its attack number arrived"),
  ("if not eligible then entry.suppressedImpact=true end", "",
   "An impact first seen while disabled replayed after enabling"),
  ("and not entry.suppressedImpact and impact==entry.serial", "and impact==entry.serial",
   "Impact with a stale timestamp replayed after enabling"),
  (";entry.suppressedImpact=false", "",
   "Suppression carried into the next attack"),
  ("if confirmed then entry.tell=true", "if false then entry.tell=true", "Confirmed impact started a late tell from stale Windup"),
  ("(confirmed or state~='Windup')", "(state~='Windup')", "Confirmed impact left the active tell running until timestamp"),
 ):
  assert events.count(old)==1
  run("local Events=(function()\n"+events.replace(old,new)+"\nend)()"+event_checks,expected)
service=(R/'src/ServerScriptService/BossService.luau').read_text()
assert 'phase(b,"Windup",startAt)' in service
listener=(R/'src/StarterPlayer/StarterPlayerScripts/BossAttackAudio.client.luau').read_text()
assert 'audio=Adapter.new(player)' in listener
for key in ['BossAttackSerial','BossAttackAt','BossAttackImpactSerial','BossAttackImpactAt','BossAudioSuppressed','BossAudioEnabled']:assert key in listener
print('PASS exact production Windup phase and audio-only metadata/preferences contract')

client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
a=client.index('local function cueContext()');b=client.index('local function playGameplayCue(',a)
run(r'''
local attrs={};local writes=0;local p={SetAttribute=function(_,k,v)attrs[k]=v;writes+=1 end}
local calibrating,micUnavailable;local gameplayAudio={enabled=true,SetContext=function(_,voice,suppressed,unavailable)calibrating=suppressed;micUnavailable=unavailable end}
local mic={ready=false,power=0}
''' +client[a:b]+r'''
cueContext();assert(writes==3 and attrs.BossAudioEnabled and attrs.BossAudioVoiceActive and attrs.BossAudioSuppressed==false,'No-mic listener missing quiet cues')
assert(not calibrating and micUnavailable==true,'No-mic state must reach the mixer separately from calibration')
cueContext();assert(writes==3,'Unchanged frame rewrote attributes')
mic.phase='quiet';cueContext();assert(attrs.BossAudioSuppressed and writes==4 and calibrating,'Calibration not silent')
mic.phase=nil;mic.ready=true;cueContext();assert(not attrs.BossAudioVoiceActive and not attrs.BossAudioSuppressed and not calibrating and not micUnavailable,'Ready quiet mix stale')
gameplayAudio.enabled=false;cueContext();assert(attrs.BossAudioEnabled==false,'Gameplay mute not forwarded')
print('PASS actual boss preference no-mic/calibration/mute/change-only attribute checks')
''')
