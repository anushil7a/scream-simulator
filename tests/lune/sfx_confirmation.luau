-- Run from the checkout: lune run tests/lune/sfx_confirmation.luau
-- Real mixer, recipes and packaged asset resolver, synthetic handles only.
-- No Sound playback, marketplace access, credentials, microphone or saves.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local source=fs.readFile("src/ReplicatedStorage/Shared/GameplayAudioConfig.luau")
local Mix=require("../../src/StarterPlayer/StarterPlayerScripts/CueAudioMix")
local offline=luau.load(source)()
-- Only typeof(game) is needed for the engine fallback path. A Folder has
-- no service access, so the test cannot accidentally query a real account.
local gameDouble=rb.Instance.new("Folder")
local settings=luau.load(source,{environment={game=gameDouble}})()
local cues=settings.Cues
local kinds={"Hit","Launch","EvadeConfirm","Hurt","TrainingWarning"}
local position=rb.Vector3.new(5,0,4)
local checks=0
local function check(ok,reason)
 assert(ok,reason)
 checks+=1
end
local function close(a,b) return math.abs(a-b)<1e-6 end
local function fixture(config)
 local live={}
 local total,removed=0,0
 local mixer=Mix.new(config or settings,function(kind,pos)
  local handle={kind=kind,position=pos,volume=0}
  live[handle]=true
  total+=1
  return handle
 end,function(handle,volume,age)
  assert(live[handle] and age>=0 and volume>=0 and volume<=settings.TotalVolume+1e-6,"Invalid voice update")
  handle.volume=volume
 end,function(handle)
  assert(live[handle],"Double destruction")
  live[handle]=nil
  removed+=1
 end)
 local function read(kind)
  local amount,count,sum=0,0,0
  for handle in live do
   count+=1
   sum+=handle.volume
   if not kind or kind==handle.kind then amount+=handle.volume end
  end
  assert(count==#mixer.entries and count<=settings.Limit,"Unbounded or orphaned voices")
  assert(sum<=settings.TotalVolume*(mixer.voiceActive and settings.VoiceDuck or 1)+1e-6,"Gameplay mix exceeded headroom")
  return amount,count
 end
 local function finish()
  mixer:Destroy();mixer:Destroy()
  check(removed==total and next(live)==nil,"Mixer leaked handles")
  mixer:SetEnabled(true);mixer:SetContext(false,false,true,false,true)
  check(not mixer:Play("Hit",999) and not mixer:Play("Hurt",999),"Destroyed mixer restarted")
 end
 return mixer,read,finish
end

check(settings.Limit==6 and settings.VoiceDuck>0 and settings.VoiceDuck<1,"Invalid gameplay voice budget")
do
 local mix,read,finish=fixture(offline)
 mix:SetContext(false,false,true,false,true)
 for _,kind in kinds do
  local cue=cues[kind]
  check(cue and cue.Cooldown>0 and cue.Lifetime>0,kind.." missing bounded cue")
  local asset=settings.Asset(kind)
  check(asset and asset:match("^rbxasset://sounds/") and asset==settings.Fallbacks[kind].Asset,kind.." has no packaged fallback")
  check(not offline.Asset(kind) and not mix:Play(kind,1,position),kind.." played without an available recipe")
 end
 check(read()==0,"Missing assets allocated sound")
 finish()
end

for _,kind in {"Hit","Launch"} do
 local mix,read,finish=fixture()
 mix:SetContext(false,false,true)
 check(not mix:Play(kind,1),kind.." ignored missing microphone")
 mix:SetContext(false,false,true,false,"true")
 check(not mix:Play(kind,1),kind.." accepted a non-boolean Hold flag")
 mix:SetContext(false,false,true,false,true)
 check(mix:Play(kind,1) and read(kind)>0,kind.." unavailable in authorized Hold")
 check(not mix:Play(kind,1) and not mix:Play(kind,1+cues[kind].Cooldown*.99),kind.." repeated before cooldown")
 mix:SetContext(false,false,true,false,false)
 check(not mix:Play(kind,2) and read()==0,kind.." stayed live after Hold ended without a mic")
 mix:SetContext(false,false,false,false,false)
 check(mix:Play(kind,3) and read(kind)>0,kind.." lost the ordinary mic path")
 mix:SetContext(false,false,true)
 check(read()==0 and not mix:Play(kind,4),kind.." lingered after mic loss")
 finish()
end

do
 local mix,read,finish=fixture()
 mix:SetContext(false,false,true,false,true)
 local played=0
 for i=0,19 do
  local now=2+i*.2
  mix:Step(now,.2)
  if mix:Play("Hit",now) then played+=1 end
 end
 check(played==10,"Sustained damage should not sound like twenty footfalls")
 finish()
end
for _,pair in {{"EvadeConfirm","Hurt"},{"Hurt","EvadeConfirm"}} do
 local a,b=pair[1],pair[2]
 local mix,read,finish=fixture()
 mix:SetContext(false,false,true,false,false)
 check(cues[a].MicOptional and cues[a].CooldownKey=="Defender","Defender feedback must not require voice")
 check(mix:Play(a,5) and read(a)>0,a.." silent")
 check(not mix:Play(a,5),"Defender cue doubled")
 if b=="Hurt" then
  check(mix:Play(b,5.08) and read(a)==0 and read(b)>0,"Hurt failed to replace a recent evade")
  check(not mix:Play(b,5.11) and not mix:Play(a,5.13),"Hurt replayed too soon")
 else
  check(not mix:Play(b,5+cues[b].Cooldown*.99),"Dodge masked damage")
 end
 check(mix:Play(b,5.08+cues[b].Cooldown+.001) and read(b)>0,"Shared defender cooldown did not expire")
 finish()
end

do
 local mix,read,finish=fixture()
 mix:SetContext(false,false,true,false,true)
 check(not mix:Play("Invalid",0) and not mix:Play("Hurt",0/0),"Malformed event accepted")
 check(mix:Play("Hit",0) and mix:Play("Hurt",0),"Could not prime active mixer")
 mix:SetContext(false,true,true,true,true)
 check(read()==0,"Calibration left active feedback")
 for _,kind in kinds do check(not mix:Play(kind,2,position),"Calibration leaked "..kind) end
 mix:SetContext(false,false,true,false,true)
 mix:Step(3,.2)
 check(read()==0,"Calibration released deferred sounds")
 check(mix:Play("EvadeConfirm",4) and read()>0,"Post-calibration feedback failed")
 mix:SetEnabled(false)
 check(read()==0,"Mute failed to stop active sounds")
 for _,kind in kinds do check(not mix:Play(kind,6,position),"Muted "..kind.." played") end
 mix:SetEnabled(true)
 mix:Step(7,.2)
 check(read()==0,"Muted events replayed after enabling audio")
 check(mix:Play("Launch",8),"Re-enabled gameplay effects stayed silent")
 finish()
end

do
 local mix,read,finish=fixture()
 mix:SetContext(false,false,true,false,true)
 check(mix:Play("Sprint",0),"Missing baseline cue")
 local plain=read("Sprint")
 mix:SetContext(false,false,true,true,true)
 mix:Step(.01,.01)
 check(read("Sprint")>0 and read("Sprint")<plain*.5,"Windup did not lower ordinary sounds")
 check(cues.TrainingWarning.MicOptional and cues.TrainingWarning.Priority,"Trainer tell lost priority")
 check(mix:Play("TrainingWarning",.01,position),"Mic-free training warning denied")
 check(read("TrainingWarning")>read("Sprint"),"Movement buried the warning")
 check(not mix:Play("TrainingWarning",.01,position),"Repeated warning was not debounced")
 local loud=read()
 mix:SetContext(true,false,true,true,true)
 mix:Step(.011,.001)
 check(close(read(),loud*settings.VoiceDuck),"Speaking failed to duck all gameplay voices")
 finish()
end
do
 local mix,read,finish=fixture()
 mix:SetContext(true,false,true,true,true)
 for _,kind in {"Sprint","BoardMount","Land","DailyClaim","LevelUp","Receipt"} do
  check(mix:Play(kind,10),"Could not fill ordinary slots")
  read()
 end
 check(not mix:Play("Rise",10),"Ordinary cue exceeded cap")
 check(mix:Play("TrainingWarning",10,position) and read("TrainingWarning")>0,"No room for trainer tell")
 check(mix:Play("SelfDodge",10) and read("TrainingWarning")>0,"Dodge displaced a priority tell")
 local _,count=read()
 check(count==settings.Limit,"Replacement changed voice budget")
 for i=1,120 do
  local t=10+i/60
  mix:Play(kinds[(i-1)%#kinds+1],t,position)
  mix:Step(t,1/60)
  read()
 end
 mix:Step(20,.25)
 check(read()==0 and #mix.entries==0,"Stale sounds survived expiry")
 finish()
end
gameDouble:Destroy()
print(("PASS %d SFX confirmation checks, 120 crowded frames, synthetic handles only"):format(checks))
