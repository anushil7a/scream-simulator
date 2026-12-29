"""Exercise actual world-score LocalScript and menu control with local service doubles."""
from pathlib import Path
from hashlib import sha256
import json
import re
import subprocess
import tempfile
import wave

root = Path(__file__).resolve().parents[1]
audio = root / 'assets/audio'
scores = json.loads((audio / 'world-scores.json').read_text(encoding='utf8'))['scores']
assert set(scores)=={'Overworld','Hall'}
catalog = (root / 'src/ReplicatedStorage/Shared/WorldMusicConfig.luau').read_text(encoding='utf8')
for world, score in scores.items():
    ids = re.findall(rf'^\s*{world}\s*=\s*(\d+),', catalog, re.MULTILINE)
    assert ids == [score['robloxAssetId']] and int(ids[0]) > 0, f'{world} score does not match the uploaded master'
    master = audio / score['master']
    assert master.name==world+'.wav' and sha256(master.read_bytes()).hexdigest()==score['sha256']
    with wave.open(str(master)) as wav:
        assert (wav.getnchannels(),wav.getframerate(),wav.getsampwidth())==(2,48000,2)
        assert abs(wav.getnframes()/48000-score['seconds'])<1e-6
client = root / 'src/StarterPlayer/StarterPlayerScripts'
script = (client / 'WorldMusic.client.luau').read_text(encoding='utf8')
menu = (client / 'Client.client.luau').read_text(encoding='utf8')
control = menu[menu.index('  if p:GetAttribute("WorldMusicReady")==true then'):menu.index('  setting("AttackAudio"')]
cache = menu[menu.index('local function menuKey()'):menu.index('render=function()')]
start = menu.index('connectClient(p:GetAttributeChangedSignal("WorldMusicReady")')
refresh = menu[start:menu.index('\nend)', start)+5]
fixture = r'''
local count=0
local function check(test,label) assert(test,label); count+=1 end
do
 local selected,modal="Settings",{Visible=true}
 local gui,content={AbsoluteSize={X=800,Y=500}},{Size={X={Offset=-40}}}
 local UIS={PreferredInput={Name="Gamepad"}}
 local data,academy,mic,p={},{},{},{}
 local ready,update
 function p:GetAttribute(key) assert(key=="WorldMusicReady");return ready end
 function p:GetAttributeChangedSignal(key) return key end
 local function connectClient(signal,fn) assert(signal=="WorldMusicReady");update=fn end
 local game={GetService=function(_,name)
  assert(name=="HttpService")
  return {JSONEncode=function(_,fields)return tostring(fields.music) end}
 end}
 -- INCLUDE CACHE
 local key,rebuilds,calls=menuKey(),0,0
 local function render()
  calls+=1
  local nextKey=menuKey()
  if nextKey~=key then key=nextKey;rebuilds+=1 end
 end
 -- INCLUDE REFRESH
 ready=true;update();check(rebuilds==1,"Music did not appear when loading finished")
 update();check(rebuilds==1,"Unchanged music availability rebuilt settings")
 ready=nil;update();check(rebuilds==2,"Music control survived an unavailable track")
 modal.Visible=false;ready=true;update()
 modal.Visible=true;selected="Shop";ready=nil;update()
 check(calls==3,"Music event refreshed closed or unrelated menu")
end
local function catalog()
 -- INCLUDE CATALOG
end
local function scenario(hall,id,failures,stopAt,fallback)
 local f={tries=0,waits=0,attrs={},voices={}}
 local function signal()
  local s={}
  function s:Connect(fn)
   self.fn=fn
   return {Disconnect=function() s.fn=nil end}
  end
  return s
 end
 local script={Destroying=signal()}
 local function stop() script.Destroying.fn() end
 local function point(at) if stopAt==at then stop() end end
 local p={}
 function p:GetAttribute(k) return f.attrs[k] end
 function p:SetAttribute(k,v)
  f.attrs[k]=v
  if k=="WorldMusicReady" and v then point("ready") end
 end
 local service={FindFirstChild=function()return stopAt=="duplicate" end}
 local run={Heartbeat=signal()}
 local content={PreloadAsync=function(_,objects)
  f.tries+=1
  for _,source in objects do source.IsLoaded=f.tries>failures and not (stopAt=="missingRoom" and source.Name=="HallAir") end
  if #objects==2 then point("stems") end
  point("loading")
 end}
 local storage={WaitForChild=function()
  point("Shared")
  return {WaitForChild=function(_,name) point(name);return name end}
 end}
 local services={Players={LocalPlayer=p},SoundService=service,RunService=run,ContentProvider=content,ReplicatedStorage=storage}
 local game={GetService=function(_,name)return assert(services[name]) end}
 local function require(name)
  point("require"..name)
  if name=="Config" then return {ResonanceLayout=hall and {} or nil} end
  assert(name=="WorldMusicConfig")
  local ids={Overworld=123,Hall=234,Fallback=fallback}
  if fallback==true then ids=catalog() end
  if id~=nil then ids[hall and "Hall" or "Overworld"]=id end
  return ids
 end
 local task={wait=function() f.waits+=1;point("retry") end}
 local NumberRange={new=function(a,b)assert(a<b);return {Min=a,Max=b} end}
 local Instance={new=function(class)
  if class=="EqualizerSoundEffect" then
   assert(f.track and f.track.IsLoaded and not f.tone)
   f.tone={}
   return f.tone
  end
  if class=="SoundGroup" then
   assert(not f.group)
   f.group={disposed=0}
   function f.group:Destroy()
    self.disposed+=1
    for _,child in f.voices do
     if child.Parent==self then child:Destroy() end
    end
   end
   return f.group
  end
  assert(class=="Sound" and #f.voices<3)
  local voice={plays=0,stops=0,disposed=0,PlaybackSpeed=1}
  if not f.track then f.track=voice end
  table.insert(f.voices,voice)
  function voice:Play()
   assert(self.Volume==0 and self.Parent==(f.group or service) and self.IsLoaded)
   self.plays+=1
   point("playing")
  end
  function voice:Stop() self.stops+=1 end
  function voice:Destroy() self.disposed+=1;self.Parent=nil end
  return voice
 end}
 local function setting(name,_,_,read,change)
  assert(name=="WorldMusic")
  f.read,f.change=read,change
 end
 local function boot()
 -- INCLUDE SCRIPT
 end
 boot()
 -- INCLUDE CONTROL
 f.stop=stop
 f.clock=run.Heartbeat
 return f
end
local tracks=catalog()
check(tracks.Fallback==15675051846,"Changed authorized fallback")
check(tracks.Hall==0 or tracks.Hall~=tracks.Overworld,"Both worlds use the same score")
for _,hall in {false,true} do
 local id=hall and tracks.Hall or tracks.Overworld
 check(type(id)=="number" and id%1==0 and id>=0 and id<2^53 and id~=tracks.Fallback,"Invalid original track ID")
 local visit=scenario(hall,nil,0,nil,true)
 local expected=hall and id==0 and tracks.HallFallback.tone or "rbxassetid://"..string.format("%.0f",id==0 and tracks.Fallback or id)
 check(visit.attrs.WorldMusicReady and visit.track.SoundId==expected,"Configured score missing")
 local bus=visit.group or visit.track
 check(visit.tone.Parent==bus and visit.tone.Name=="ScoreFocus","Wrong insert ownership")
 visit.attrs.BossAudioSuppressed=false
 for i=1,120 do visit.clock.fn(.05) end
 check(bus.Volume>0 and visit.track.Looped and visit.track.plays==1,"No continuous score without a stage or character")
 visit.change();visit.change();visit.clock.fn(.1)
 check(bus.Volume==0 and visit.attrs.WorldMusicReady,"Mute did not silence world fallback")
 visit.stop()
 local rescue=scenario(hall,nil,3,nil,15675051846)
 check(rescue.tries==4 and rescue.track.SoundId=="rbxassetid://15675051846" and rescue.track.plays==1,"World fallback did not recover after failed approved ID")
 check(rescue.track.PlaybackSpeed==1 and rescue.tone.HighGain==0,"Injected fallback altered")
 rescue.stop()
 local first=scenario(hall,nil,0,nil,15675051846)
 check(first.tries==1 and first.track.SoundId==(hall and "rbxassetid://234" or "rbxassetid://123"),"Fallback replaced approved music")
 check(first.track.PlaybackSpeed==1 and first.tone.HighGain==0,"Emergency treatment leaked onto an original")
 first.stop()
 local failed=scenario(hall,0,100,nil,15675051846)
 check(not failed.read and failed.tries==3 and not failed.attrs.WorldMusicReady and failed.track.disposed==1,"Broken fallback looped retries or leaked")
 local malformed=scenario(hall,0,0,nil,-1)
 check(not malformed.track and malformed.tries==0,"Invalid fallback allocated an emitter")
 for _,id in {0,-1,"12",true,12.5,0/0,math.huge,2^53} do
  local f=scenario(hall,id,0)
  check(not f.track and not f.read and not f.clock.fn,"Unconfigured score allocated")
 end
 for _,phase in {"Shared","Config","requireConfig","WorldMusicConfig","requireWorldMusicConfig","duplicate"} do
  local f=scenario(hall,nil,0,phase)
  check(not f.track and not f.clock.fn,"Teardown guard failed "..phase)
 end
 for _,phase in {"loading","retry","failed"} do
  local f=scenario(hall,nil,3,phase)
  check(not f.clock.fn and not f.read and f.track.plays==0 and f.track.disposed==1,"Failed track played or leaked")
  check(f.tries==(phase=="failed" and 3 or 1),"Retry limit changed")
 end
 for _,phase in {"ready","playing"} do
  local interrupted=scenario(hall,nil,0,phase)
  check(not interrupted.clock.fn and not interrupted.attrs.WorldMusicReady and interrupted.track.disposed==1,
   "Late music listener after "..phase.." teardown")
  check(interrupted.track.plays==(phase=="playing" and 1 or 0),"Attempted playback after teardown")
 end
 local f=scenario(hall,nil,2)
 local t=f.track
 check(t.SoundId==(hall and "rbxassetid://234" or "rbxassetid://123"),"World mismatch")
 check(t.Looped and not t.PlayOnRemove and f.tries==3 and f.waits==2 and f.attrs.WorldMusicReady,"Load or loop failure")
 check(f.read()=="LOW","Wrong music default")
 local tick=f.clock.fn
 tick(.1);check(t.Volume==0,"Unknown mic calibration leaked")
 f.attrs.BossAudioSuppressed=false
 tick(.1);local first=t.Volume
 tick(.1);check(first>0 and first<t.Volume and t.Volume<=.055,"No gentle onset")
 f.change();check(f.read()=="NORMAL","Music level not independent")
 for i=1,30 do tick(.1) end
 check(t.Volume>.11 and t.Volume<=.12,"Volume ceiling")
 f.attrs.BossAudioVoiceActive=true
 tick(.1);check(t.Volume>.11,"Missing mic ducked exploration music")
 for _,key in {"SustainedActive","MusicVoiceActive"} do
  f.attrs[key]=true
  tick(.01);check(t.Volume<=.036001,"Duck late on "..key)
  f.attrs[key]=false
  for _=1,12 do tick(.02);check(t.Volume<=.036001,"Pumped between syllables") end
  tick(.05);check(t.Volume>.036 and t.Volume<.06,"Release abrupt")
  for _=1,24 do tick(.1) end
 end
 local warning=hall and "HallCombatLock" or "BossCombatHint"
 f.attrs[warning]=hall or "Move"
 local score=hall and .0672 or .0528
 tick(.05);check(t.Volume>score and t.Volume<.10,"Attack failed to make space gradually")
 for _=1,12 do tick(.05) end
 check(math.abs(t.Volume-score)<.0001,"Combat score gain")
 check(math.abs(f.tone.MidGain-(hall and -2.9 or -5))<.001 and f.tone.HighGain<0,"Midrange still masks personal warning")
 f.attrs.MusicVoiceActive=true;tick(.01)
 check(math.abs(t.Volume-(hall and .036 or .0252))<.0001,"Voice priority in combat")
 f.attrs.MusicVoiceActive=false;f.attrs.SustainedActive=true
 for _=1,12 do tick(.05) end
 check(math.abs(t.Volume-(hall and .036 or .0252))<.0001,"Beam and music masked the boss")
 f.attrs.SustainedActive=false
 for _=1,32 do tick(.1) end
 check(math.abs(t.Volume-score)<.0001,"Recovery ignored combat")
 f.attrs[warning]=nil
 for _=1,6 do tick(.1);check(t.Volume<.068,"Lost attack impact hold") end
 check(f.tone.MidGain<-2.85,"Attack gap brought brass or keys back early")
 for _=1,36 do tick(.1) end
 check(t.Volume>.119 and t.plays==1,"Did not recover exploration score")
 check(f.tone.MidGain==0 and f.tone.HighGain==0,"Restoring timbre skipped on exit")
 for i=1,120 do
  f.attrs[warning]=i%2==1 and "Dodge" or nil
  tick(.016)
  check(f.tone.MidGain>=-5 and f.tone.MidGain<=0 and t.plays==1 and t.Volume<=.12,"Rapid threat transitions exceeded score budget")
 end
 f.attrs.BossAudioSuppressed=true
 tick(.01);check(t.Volume==0,"Calibration bleed")
 f.attrs.BossAudioSuppressed=false
 f.change();tick(.2);check(f.read()=="OFF" and t.Volume==0 and f.attrs.WorldMusicReady,"Muted music or busker leaked")
 f.change();tick(.1);check(f.read()=="LOW" and t.Volume>0 and t.plays==1,"Level reset playback")
 f.stop();f.stop();tick(.05)
 check(not f.attrs.WorldMusicReady and not f.clock.fn and t.stops==1 and t.disposed==1,"Teardown failed")
end
for _,phase in {"stems","ready","playing","missingRoom"} do
 local interrupted=scenario(true,0,0,phase,true)
 check(interrupted.group.disposed==1 and not interrupted.clock.fn and not interrupted.attrs.WorldMusicReady,"Leaked group after "..phase)
 for _,voice in interrupted.voices do check(voice.disposed==1,"Orphaned stem") end
end
local full=scenario(true,777,0,nil,true)
check(not full.group and full.track.SoundId=="rbxassetid://777" and #full.voices==1,"Fallback displaced full Hall master")
full.stop()
local hall=scenario(true,777,3,nil,true)
local _,_,_,swell=tracks.HallFallback.frame(1.375)
local _,_,_,reply=tracks.HallFallback.frame(3.57)
local _,_,_,release=tracks.HallFallback.frame(3.9999)
check(swell>.4 and reply>.35 and release<.001,"Bowed reply or release missing")
check(hall.group and #hall.voices==3 and hall.tries==5,"Denied Hall asset did not enter local playback")
hall.attrs.BossAudioSuppressed=false
local bass,brass,air=table.unpack(hall.voices)
for _,v in hall.voices do
 check(v.SoundGroup==hall.group and v.PlaybackRegionsEnabled and v.PlaybackRegion==v.LoopRegion and v.TimePosition==v.LoopRegion.Min,"Unbounded stem")
 check(v.SoundId:sub(1,11)=="rbxasset://","Local voice requires remote asset")
end
hall.clock.fn(.11)
local root=bass.PlaybackSpeed
hall.clock.fn(16)
check(bass.PlaybackSpeed<root and brass.PlaybackSpeed>root,"Missed phrase change after hitch")
hall.clock.fn(40)
check(bass.PlaybackSpeed==root,"Fallback drift across loop point")
for i=1,3360 do
 hall.clock.fn(1/60)
 assert(bass.Volume>=0 and bass.Volume<=1.76 and brass.Volume>=0 and brass.Volume<=.69 and air.Volume>=0 and air.Volume<=.24)
 assert(air.PlaybackSpeed==1 or air.PlaybackSpeed==3.6)
end
hall.attrs.MusicVoiceActive=true;hall.clock.fn(.02)
check(hall.group.Volume<=.055*.30,"Hall fallback fought speech")
hall.attrs.BossAudioSuppressed=true;hall.clock.fn(.02)
check(hall.group.Volume==0,"Hall fallback leaked during calibration")
hall.stop()
for _,voice in hall.voices do check(voice.disposed==1 and voice.plays==1,"Unexpected stem retrigger or leak") end
print("PASS "..count.." world music checks, simulated service and menu inputs")
'''
source = fixture.replace('-- INCLUDE CATALOG', catalog).replace('-- INCLUDE SCRIPT', script).replace('-- INCLUDE CONTROL', control)
source = source.replace('-- INCLUDE CACHE', cache).replace('-- INCLUDE REFRESH', refresh)
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'music.luau'
    path.write_text(source, encoding='utf8')
    subprocess.run(['luau', str(path)], check=True)
