"""Actual audio adapter and event gate with fake services; no native playback claim."""
from pathlib import Path
import ast,sys,tempfile,subprocess
R=Path(__file__).resolve().parents[1]
tree=ast.parse((R/'tests/gameplay_audio.py').read_text())
setup=next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='setup' for t in n.targets))
setup=setup.replace('GameplayAudioConfig','BossAudioConfig').replace('settings.Asset=function(kind)return settings.Cues[kind] and "rbxassetid://123" end','')
setup=setup.replace('local nodes={}', 'local nodes={};local invalidProbe=false')
setup=setup.replace('class=class,plays=0', 'class=class,IsLoaded=false,plays=0')
setup=setup.replace('IsLoaded=false,plays=0','IsLoaded=false,TimeLength=1.6,plays=0')
setup=setup.replace('nil;fn() end', 'nil;fn(assets[1]) end')
setup=setup.replace(' callback(assets[1],failAll and "Failure" or "Success")', '''
 local probe=assets[1]
 if not (#assets==1 and type(probe)=='table' and probe.class=='Sound' and probe.Name=='BossCuePreload'
  and (probe.Parent==soundService or (probe.Parent and probe.Parent.Parent==workspace)) and probe.Volume==0 and not probe.PlayOnRemove and probe.plays==0) then invalidProbe=true;return end
 probe.IsLoaded=not failAll;probe.TimeLength=if failAll then 0 else 1.6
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
  check(sound.SoundGroup.Volume==3,'Boss emitter group gain changed')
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
local warningGain=bossGain()
check(warningGain>.12 and warningGain<=.240001,'Boss mix exceeded shared budget')
a:SetContext(true,false);a:Step(1,.1)
check(math.abs(bossGain()-warningGain*.25)<.000001,'Voice duck missing')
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
check(original.TimePosition==0 and not authored.entries[1].handle.emitter.filter.Enabled,
 'Original owner recording inherited fallback processing')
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
do
 local trial=Audio.new();loadJobs()
 for variant=1,2 do
  local t=variant*10
  for i=1,4 do
   local beat=t+i*.36
   check(trial:Play('typhon_tell_'..variant,beat,42,{hold=.16}),'Missing Tremor beat')
   local s=trial.entries[1].handle.sound
   check(s.Volume>0 and s.Volume*s.SoundGroup.Volume<=.038401,'Tremor warning too loud')
   trial:Step(beat+.19,.19)
  end
  for _,id in ipairs({'conductor','typhon'}) do
   t+=3
   trial:SetContext(true,false)
   check(trial:Play(id..'_impact_'..variant,t,42),'Missing trimmed impact')
   local s=trial.entries[1].handle.sound
   local start=s.Volume
   check(start>0 and start*3<.027,'Impact duck ceiling exceeded')
   trial:SetContext(false,false);trial:Step(t+.11,.11)
   check(s.Volume<=start,'Impact swelled after speech')
   trial:Step(t+.27,.16)
   check(s.Volume<start and s.Volume>0,'Missing impact decay')
   trial:Step(t+.35,.08)
   check(not s.playing and #trial.entries==0,'Impact tail exceeded one strike')
  end
 end
 trial:Destroy()
end
-- Recorded Studio peaks and strongest 50ms RMS in the earlier local no-music run.
-- A relative gain check with historical data is not fresh playback evidence.
local baselines={
 metronome={1,1,-31.78,-31.03,-53.77,-51.76},aurelia={1,.24,-64.77,-26.84,-78.15,-38.61},
 golem={1,.21,-28.78,-23.12,-42.86,-34.02},typhon={.16,.27,-25.75,-31.94,-38.44,-42.51},
 ignis={1,.48,-32.09,-23.89,-44.96,-32.07},leviathan={1,1,-59.72,-33.12,-71.83,-45.35},
 conductor={1,.22,-45.68,-31.64,-55.25,-41.75},
}
local hits=Audio.new();loadJobs()
local now=100
local signatures={}
for id,v in baselines do
 for turn=1,2 do
  local key=settings.Key(id,'impact',turn)
  local alert=settings.Key(id,'tell',turn)
  now+=3
  check(hits:Play(alert,now,42),'Missing setup')
  local alertHandle=hits.entries[1].handle
  local tone=alertHandle.emitter.filter
  check(tone and tone.Enabled and tone.Parent==alertHandle.sound,'Warning lost its local equalizer')
  check(tone.LowGain<=0 and tone.MidGain<=0 and tone.HighGain<=0,'Warning gained unbudgeted headroom')
  if id=='aurelia' or id=='leviathan' then
   check(alertHandle.sound.TimePosition>=.2,'Quiet warning still starts in the almost silent head')
  end
  if id=='typhon' then check(tone.LowGain<=-12 and tone.MidGain>=-2 and tone.HighGain<=-1,'Drum taps mask the final strike') end
  local warning=hits.entries[1].handle.sound.Volume/settings.TotalVolume
  hits:CancelTell(id)
  check(not tone.Enabled,'Released filter still active')
  now+=2
  check(hits:Play(key,now,42),'Missing final stroke')
  local sound=hits.entries[1].handle.sound
  local filter=hits.entries[1].handle.emitter.filter
  check(filter and filter.Enabled and filter.Parent==sound,'Strike filter missing')
  check(filter.LowGain<=0 and filter.MidGain<=0 and filter.HighGain<=0,'Strike gained unbudgeted headroom')
  if id=='ignis' then check(sound.TimePosition>=.19,'Fire transient still late') end
  if turn==1 then
   local signature=table.concat({tone.LowGain,tone.MidGain,tone.HighGain,filter.LowGain,filter.MidGain,filter.HighGain},',')
   check(not signatures[signature],'Two bosses share their full spectral profile')
   signatures[signature]=true
  end
  local high=filter.HighGain
  local initial=sound.Volume/settings.TotalVolume
  local shift=20*math.log10(initial*v[1]/(warning*v[2]))
  check(v[4]-v[3]+shift>=4 and v[6]-v[5]+shift>=4,'Strike lost its prominence: '..id)
  check(initial<=1 and initial>0 and warning>.05,'Muted setup or unbounded strike')
  local speed=sound.PlaybackSpeed
  hits:Step(now+.05,.05)
  check(sound.Volume>=settings.TotalVolume*initial-.000001 and speed==sound.PlaybackSpeed,'Attack transient cut short')
  hits:Step(now+.22,.17)
  check(filter.HighGain<high,'Strike lost its spectral release')
  check(sound.Volume<settings.TotalVolume*initial and sound.PlaybackSpeed<speed and sound.plays>0,'Impact lost its decaying body')
  hits:Clear()
 end
end
hits:Destroy()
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
# Mock the optional module and native loading separately. Exercise both
# playback paths with production config and the real mix/adapter.
bank_setup=setup.replace(' if callback then callback(probe.SoundId,', ''' if probe.SoundId=="rbxassetid://7001" then error("denied") end
 if probe.SoundId=="rbxassetid://7002" then callback(probe.SoundId,"Failure");return end
 if callback then callback(probe.SoundId,''')
bank_checks=r'''
end)()
local ids=bank
local count=0
local function check(v,m)assert(v,m);count+=1 end
local function findSound(uri)
 for i=#nodes,1,-1 do
  local node=nodes[i]
  if node.class=="Sound" and node.SoundId==uri and node.Parent then return node end
 end
end
local nextId=8000
for id in settings.Themes do nextId+=1;ids[id]="rbxassetid://"..nextId end
local mixer=Audio.new();loadJobs()
check(attempts==21 and not invalidProbe,"Expected 14 stock and 7 bank preloads")
local now=1
for id,uri in ids do
 for variant=1,2 do
  local key=settings.Key(id,"impact",variant)
  local tell=settings.Key(id,"tell",variant)
  check(mixer:Play(tell,now,42) and mixer.entries[1].handle.sound.SoundId==settings.Asset(tell),"Bank replaced a warning")
  mixer:CancelTell(id)
  check(mixer:Play(key,now+1,42),"Authored hit not ready")
  local h=mixer.entries[1].handle
  local s=h.sound
  check(s.SoundId==uri and s.TimePosition==0 and s.PlaybackSpeed==(if variant==1 then 1 else 1.04),"Bank impact lost authored onset or pitch")
  check(math.abs(s.Volume-.87*settings.TotalVolume)<.000001 and not h.interval,"Bank impact gain or clock changed")
  local f=h.emitter.filter
  check(f.LowGain==0 and f.MidGain==0 and f.HighGain==0,"Bank impact inherited stock EQ")
  local speed,plays=s.PlaybackSpeed,s.plays
  mixer:Step(now+1.36,.36)
  check(s.PlaybackSpeed==speed and f.HighGain==0 and s.plays==plays,"Bank impact inherited a stock tail or repeated")
  check(not mixer:Play(settings.Key(id,"impact",3-variant),now+1.4,42),"Busy bank hit escaped to stock")
  mixer:Clear()
  now+=3
 end
end
local uri=ids.ignis
local wav=findSound(uri)
local key="ignis_impact_1"
for _,state in {"unloaded","empty"} do
 wav.IsLoaded=state~="unloaded";wav.TimeLength=if state=="empty" then 0 else 1.5
 check(mixer:Play(key,now,42),"Unready bank impact suppressed stock")
 local h=mixer.entries[1].handle
 check(h.sound.SoundId==settings.Asset(key) and h.sound.TimePosition==.211 and h.trim.drop,"Fallback missed stock profile")
 wav.IsLoaded=true;wav.TimeLength=1.5
 local plays=wav.plays
 mixer:Step(now+.33,.33)
 check(wav.plays==plays and not mixer:Play("ignis_impact_2",now+.35,42),"Late bank load doubled live fallback")
 mixer:Clear()
 now+=1
end
mixer:SetContext(true,false)
check(mixer:Play(key,now,42) and mixer.entries[1].handle.sound==wav,"Restored bank recording ignored")
check(math.abs(wav.Volume-.87*settings.TotalVolume*settings.VoiceDuck)<.000001,"Bank recording ignored speech")
mixer:SetEnabled(false)
check(not wav.playing and not mixer:Play(key,now+1,42),"Muted bank recording survived")
mixer:Destroy()
check(not findSound(uri),"Leaked custom preload")
ids.metronome="rbxassetid://7001";ids.aurelia="";ids.leviathan="rbxassetid://0";ids.typhon=nil
ids.conductor="rbxassetid://7002"
settings.Cues.golem_impact_1.AssetId="12345"
local fallback=Audio.new();loadJobs()
for _,id in {"metronome","aurelia","leviathan","typhon","golem","conductor"} do
 local kind=settings.Key(id,"impact",1)
 check(fallback:Play(kind,now,42),"Unavailable recording suppressed attack")
 local h=fallback.entries[1].handle
 check(h.sound.SoundId==settings.Asset(kind),"Missing or denied recording did not fall back")
 if id=="golem" then
  check(h.sound.SoundId=="rbxassetid://12345" and not h.trim and h.sound.PlaybackSpeed==1,"Bank overrode owner recording")
 end
 fallback:Clear()
end
fallback:Destroy()
print("PASS "..count.." optional bank, unready/denied fallback, owner priority, lease and duck checks (doubles)")
'''
run(bank_setup+source+bank_checks)
missing_bank=setup.replace('local require=function(name)', '''local require=function(name)
 if name=="bank" then error("optional module unavailable") end''')
assert missing_bank!=setup
run(missing_bank+source+r'''
end)()
local mixer=Audio.new();loadJobs()
assert(attempts==14 and mixer:Play("ignis_impact_1",2,42))
assert(mixer.entries[1].handle.sound.SoundId==settings.Asset("ignis_impact_1"))
mixer:Destroy()
print("PASS missing bank still loads stock boss cues")
''')
run("""
local Events=require('../src/StarterPlayer/StarterPlayerScripts/BossAudioEvents')
local Patterns=require('../src/ReplicatedStorage/Shared/BossPatterns')
""" + setup+source+r"""
end)()
local a=Audio.new()
loadJobs()
local styles,taps=0,0
local unique={}
for id in settings.Themes do
 for _,turn in {1,2,5} do
  local attack=Patterns.Build(id,turn,6,8,38,4)
  local style=attack.style
  local rhythm=assert(settings.TellRhythm(id,style,turn),style)
  local key=settings.Key(id,'tell',turn)
  if turn==5 then
   local counts={Syncopation=2,GoldenFan=3,QuarryBreak=3,DrumRoll=4,CinderTrail=5,Riptide=2,EclipseChord=3}
   assert(#rhythm==counts[style],style..' cue count does not match the warning pattern')
  end
  local signature=table.concat(rhythm,',')
  assert(not unique[signature],style..' duplicates another attack')
  unique[signature]=true
  styles+=1
  local clock=styles*10
  local deadline=clock+2
  local count=0
  local source={}
  local gate=Events.new(function(boss,stage,serial,pos,now,seq,index)
   assert(seq==rhythm and stage=='tell' and boss==id and serial==turn)
   count+=1
   local remaining=deadline-now
   assert(settings.Beat(seq,remaining)==count and seq[count]-remaining<.06,style..' drift')
   assert(index==count,style..' lost the committed beat number')
   assert(a:Play(key,now,pos,seq,index),style..' dropped a scheduled beat')
   local entry=a.entries[1]
   local weight=seq.accents[index]
   assert(weight>=.55 and weight<=1 and (#seq==1 or index~=#seq or weight==1),'Warning accents out of range')
   assert(entry.handle.strength==weight and (#seq==1 or index~=1 or weight<1),'Missing contrast on opening tap')
   assert(entry.handle.sound.playing and not entry.handle.interval)
   assert(math.abs(entry.handle.sound.PlaybackSpeed-settings.Speed(key)*(seq.rate or 1))<.00001)
   assert(entry.expires<deadline)
   taps+=1
  end,function(boss,all) a:CancelTell(boss,all) end)
  gate:Step(source,id,0,0,0,0,'Idle',clock,42,true)
  for i=0,40 do
   local now=clock+i*.05
   a:Step(now,.05)
   gate:Step(source,id,turn,deadline,0,0,'Windup',now,42,true,rhythm)
  end
  assert(count==#rhythm and #a.entries==0,style..' lost or extended tap')
 end
end
assert(styles==21 and #settings.Rhythm('golem','WooferSlam')==1 and #settings.Rhythm('golem','FaultLine')==2)
-- A legitimate late warning followed by an on-time beat must survive
-- the duplicate filter. Both samples are within the gate's 100 ms window.
for id in settings.Themes do
 for _,turn in {1,2,5} do
  local style=Patterns.Build(id,turn,6,8,38,4).style
  local rhythm=settings.TellRhythm(id,style,turn)
  local source,deadline,count={},300+turn*5,0
  local gate=Events.new(function(boss,stage,serial,pos,now,seq)
   assert(a:Play(settings.Key(boss,stage,serial),now,pos,seq),style..' lost an eligible beat after jitter')
   count+=1
  end,function(boss,all) a:CancelTell(boss,all) end)
  gate:Step(source,id,0,0,0,0,'Idle',deadline-2.1,42,true)
  gate:Step(source,id,turn,deadline,0,0,'Windup',deadline-2,42,true,rhythm)
  for i,lead in ipairs(rhythm) do
   local now=deadline-lead+(i%2==1 and .09 or 0)
   a:Step(now,.05)
   gate:Step(source,id,turn,deadline,0,0,'Windup',now,42,true,rhythm)
  end
  assert(count==#rhythm)
  a:Clear()
 end
end
local calls=0
local gate=Events.new(function()calls+=1 end,function()end)
local model={}
local function sample(serial,now,eligible)
 gate:Step(model,'golem',serial,10,0,0,'Windup',now,42,eligible,settings.Rhythm('golem','FaultLine'))
end
sample(0,7,true);sample(1,8,true);sample(1,8.3,false);sample(1,8.95,true);sample(1,9.38,true)
assert(calls==0,'Muted pattern restarted')
sample(2,9.6,true);sample(2,9.65,true)
assert(calls==0,'Stale taps caught up')
settings.Cues.golem_tell_1.AssetId='123'
assert(not settings.TellRhythm('golem','FaultLine',1),'Authored tell was retriggered')
a:Destroy()
print('PASS '..styles..' actual patterns, '..taps..' deadline-synchronized taps, no muted or late replay (audio doubles)')
""")
if '--negative-controls' in sys.argv:
 for old,new,expected in (
  (' and preferred.sound.TimeLength>0','','Fallback missed stock profile'),
  ('if preferred.leased or (emitter and emitter.leased)','if false','Busy bank hit escaped to stock'),
  ('ok and success and sound.IsLoaded','ok and sound.IsLoaded','Missing or denied recording did not fall back'),
  ('then 1.04 else 1','then 1.06 else 1','Bank impact lost authored onset or pitch'),
 ):
  assert old in source,old
  run(bank_setup+source.replace(old,new,1)+bank_checks,expected)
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
  ('handle.emitter.filter.Enabled=false','handle.emitter.filter.Enabled=true','Released filter still active'),
  ('trim.eq[3]-trim.damp*fall','trim.eq[3]','Strike lost its spectral release'),
  ('then trim.skip else 0','then 0 else 0','Quiet warning still starts in the almost silent head'),
  ('#self.entries>=Settings.Limit', '#self.entries>Settings.Limit', 'Warning did not replace decorative impact'),
 ):
  assert old in source,old
  run(setup+source.replace(old,new,1)+checks,expected)
 config=(R/'src/ReplicatedStorage/Shared/BossAudioConfig.luau').read_text()
 require='local original=require("../src/ReplicatedStorage/Shared/BossAudioConfig")'
 for old,new,expected in (
  ('GroupVolume=3','GroupVolume=.5','Boss emitter group gain changed'),
  ('TotalVolume=.08','TotalVolume=.14','Boss mix exceeded shared budget'),
  ('VoiceDuck=.25','VoiceDuck=1','Voice duck missing'),
  ('Spatial=true','Spatial=false','Boss cue lost spatial routing'),
  ('NearDistance=38','NearDistance=8','Boss cue range misses combat ring'),
  ('typhon={tell=9125514674', 'omitted={tell=9125514674', 'Missing or incorrect themed boss asset: typhon'),
  (' and not original(cue) and cue.BeatInterval', ' and cue.BeatInterval', 'Original override changed pitch or added generated ticks'),
  ('typhon_tell={gain=.075,', 'typhon_tell={gain=1,', 'Tremor warning too loud'),
  ('eq={-14,-1,-2}','eq={0,-3,-1}','Drum taps mask the final strike'),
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
local plays,cleared=0,false
local dead=Events.new(function() plays+=1 end,function(_,all) if all then cleared=true end end)
dead:Step(m,'conductor',0,0,0,0,'Idle',0,{},true)
dead:Step(m,'conductor',1,3,0,0,'Windup',2,{},true)
dead:Step(m,'conductor',1,3,1,3,'Defeated',3,{},true)
dead:Step(m,'conductor',1,3,1,3,'Idle',3.05,{},true)
check(plays==1 and cleared,'Defeat replayed the gong')
print('PASS '..n..' actual boss event serial/split/stale/cancellation checks')
'''
run(events_require+event_checks)
if '--negative-controls' in sys.argv:
 events=(R/'src/StarterPlayer/StarterPlayerScripts/BossAudioEvents.luau').read_text()
 for old,new,expected in (
  ("if fresh and (impact<=entry.serial or entry.suppressedImpact) then", "if fresh then",
   "Fresh impact was consumed before its attack number arrived"),
  ('if state=="Defeated" then', 'if false then', 'Defeat replayed the gong'),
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

listener_setup=r'''
local function scenario(hall,cancelAt)
 local destroy,poll
 local loaded,started,cleaned,scans=0,0,0,0
 local config={ResonanceLayout=hall and {} or nil}
 local player={GetAttribute=function(self,name)return self[name] end}
 local duck,suppress
 local function cancel(name) if cancelAt==name then destroy() end end
 local deps={WaitForChild=function(_,name) cancel(name);return name end}
 local script={Parent=deps,Destroying={Connect=function(_,f)destroy=f end}}
 local shared={WaitForChild=function(_,name) cancel(name);return name end}
 local store={WaitForChild=function(_,name)assert(name=='Shared');cancel(name);return shared end}
 local run={Heartbeat={Connect=function(_,f)
  poll=f;return {Disconnect=function()poll=nil end}
 end}}
 local services={Players={LocalPlayer=player},ReplicatedStorage=store,RunService=run}
 local game={GetService=function(_,name)return assert(services[name])end}
 local workspace={GetServerTimeNow=function()return 10 end,FindFirstChild=function()scans+=1 end}
 local function noop()end
 local function require(name)
  if name=='Config' then cancel('require');return config end
  loaded+=1
  if name=='BossAudioConfig' then return {} end
  if name=='BossAudioEvents' then return {new=function()return {Clear=noop,RemoveAbsent=noop}end} end
  assert(name=='BossAudio')
  return {new=function(p)
   assert(p==player);started+=1
   return {SetEnabled=noop,SetContext=function(_,voice,muted)duck,suppress=voice,muted end,Step=noop,Clear=noop,Destroy=function()cleaned+=1 end}
  end}
 end
 local function start()
'''
listener_checks=r'''
 end
 start()
 if hall or cancelAt then
  assert(loaded==0 and started==0 and not poll,'Hall or canceled startup loaded boss audio')
 else
  assert(started==1 and poll,'Overworld did not start boss audio')
  poll(.05)
  assert(scans==1,'Overworld stopped checking boss encounters')
  assert(suppress,'Unknown calibration should mute boss audio')
  player.BossAudioEnabled=true;player.BossAudioSuppressed=false
  player.BossAudioVoiceActive=true;player.MusicVoiceActive=false
  poll(.05);assert(duck and not suppress,'No-mic spectator mix lost its quiet level')
  player.BossCombatHint='Dodge';poll(.05);assert(not duck,'No-mic target lost personal warning')
  player.MusicVoiceActive=true;poll(.05);assert(duck,'Personal warning bypassed voice duck')
  player.MusicVoiceActive=false;player.BossCombatHint=nil
  poll(.20);assert(not duck,'Impact lost priority')
  poll(.24);assert(duck,'Failed to return to spectator mix')
 end
 destroy()
 assert(not poll and cleaned==started,'Boss listener leaked on teardown')
end
scenario(true)
scenario(false)
for _,at in {'Shared','Config','require'} do scenario(false,at) end
print('PASS boss listener Hall skip, Overworld startup/poll and interrupted startup cleanup')
'''
run(listener_setup+listener+listener_checks)
if '--negative-controls' in sys.argv:
 run(listener_setup+listener.replace(' or Config.ResonanceLayout','',1)+listener_checks,
     'Hall or canceled startup loaded boss audio')

client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
a=client.index('local function cueContext()');b=client.index('local function playGameplayCue(',a)
run(r'''
local attrs={};local writes=0;local p={SetAttribute=function(_,k,v)attrs[k]=v;writes+=1 end,GetAttribute=function(_,k)return attrs[k]end}
local calibrating,micUnavailable,underTell;local gameplayAudio={enabled=true,SetContext=function(_,voice,suppressed,unavailable,warning)calibrating=suppressed;micUnavailable=unavailable;underTell=warning end}
local mic={ready=false,power=0}
''' +client[a:b]+r'''
cueContext();assert(writes==4 and attrs.MusicVoiceActive==false and attrs.BossAudioEnabled and attrs.BossAudioVoiceActive and attrs.BossAudioSuppressed==false,'No-mic listener missing quiet cues')
assert(not calibrating and micUnavailable==true,'No-mic state must reach the mixer separately from calibration')
cueContext();assert(writes==4,'Unchanged frame rewrote attributes')
mic.phase='quiet';cueContext();assert(attrs.BossAudioSuppressed and writes==5 and calibrating,'Calibration not silent')
mic.phase=nil;mic.ready=true;cueContext();assert(not attrs.BossAudioVoiceActive and not attrs.BossAudioSuppressed and not calibrating and not micUnavailable,'Ready quiet mix stale')
mic.power=.5;cueContext();assert(attrs.MusicVoiceActive,'Actual speech did not duck music')
attrs.BossCombatHint='Step aside';cueContext();assert(underTell,'Missing gameplay cue warning flag')
attrs.BossCombatHint=nil;attrs.ArenaBossCombatHint='Move';cueContext();assert(underTell,'Missing stadium priority')
attrs.ArenaBossCombatHint=nil;gameplayAudio.trainingThreat=true;cueContext()
assert(underTell and attrs.TrainingAudioWarning,'Missing trainer priority')
gameplayAudio.enabled=false;cueContext();assert(attrs.BossAudioEnabled==false,'Gameplay mute not forwarded')
assert(not underTell,'Disabled effects kept cue warning')
print('PASS actual boss preference no-mic/calibration/mute/change-only attribute checks')
''')
