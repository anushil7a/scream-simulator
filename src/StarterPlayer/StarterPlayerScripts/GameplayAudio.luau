local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Settings=require(Shared:WaitForChild("GameplayAudioConfig"))
local SoundBank=require(Shared:WaitForChild("SoundBank"))
local Mix=require(script.Parent:WaitForChild("CueAudioMix"))
local isRoblox=typeof(game)=="Instance"
local Audio={}
local variations={1,.957,1.035,.98,1.054}
-- Reuse the loaded mono recordings only when idle. A quick vault lifts
-- through the attack, while a landing settles according to speed and floor.
-- Board cruise uses just the airy acceleration after the mounting transient.
local motionCuts={
 -- Clip the electronic attack before its long sweep. The landing thump
 -- stays reserved for actual ground contact.
 Hit={Source="BoardMount",Speed=2.28,Finish=.94,Sweep=.077,Release=.075,Vary=true},
 LevelUp={Source="DailyClaim",Speed=.83,Finish=1.29,Sweep=.186,Release=.13},
 -- Quiet crossings in the 48 kHz originals, in source seconds. Isolate
 -- the sprint's second breath, the gear latch and the board's closing
 -- thud, without repeating the movement or purchase feedback up front.
 EvadeConfirm={Source="Sprint",Offset=.060875,Speed=.77,Finish=1.63,Sweep=.098,Attack=.013,Release=.105},
 TrainingWarning={Source="GearReceipt",Offset=.0683125,Speed=1.46,Finish=1.13,Sweep=.046,Attack=.008,Release=.08},
 Hurt={Source="BoardStow",Offset=.0970625,Speed=.93,Finish=.63,Sweep=.09,Attack=.009,Release=.125,Vary=true},
 -- Reuse the gear pluck only while free. A rising answer belongs to
 -- the confirmed sound check, never to a meter tick or a payment.
 SoundCheck={Source="GearReceipt",Speed=.87,Finish=1.38,Sweep=.14,Release=.095},
 DoubleJump={Source="Rise",Speed=.96,Finish=1.42,Sweep=.115,Release=.065},
 LandSoft={Source="Land",Speed=1.08,Finish=1.21,Sweep=.08,Offset=.038,Attack=.014,Release=.10},
 LandHard={Source="Land",Speed=.94,Finish=.78,Sweep=.095,Release=.09},
 BoardCruise={Source="BoardMount",Speed=.79,Finish=1.25,Sweep=.19,Offset=.076854,Attack=.036,Release=.12},
}
local function shapeSound(sound,shape,age,lifetime,variation,started)
 local t=math.clamp(age/shape.Sweep,0,1)
 sound.PlaybackSpeed=(shape.Finish+(shape.Speed-shape.Finish)*(1-t)^2)*variation
 if not started and shape.Offset then sound.TimePosition=shape.Offset end
 local onset=shape.Attack and math.clamp((age+.006)/shape.Attack,0,1) or 1
 return onset*math.clamp((lifetime-age)/shape.Release,0,1)
end
-- Rising major arpeggio, then a short pickup and high tonic.
local unlockPitches={.9,1.134,1.35,1.8,1.35,2.27,1.8}
local unlockTimes={0,.13,.26,.39,.67,.80,.95}
function Audio.new()
 local destroyed=false;local ready={}
 local prepared={}
 local group=Instance.new("SoundGroup");group.Name="QuietGameplayEffects";group.Volume=Settings.GroupVolume;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-3;eq.MidGain=-2;eq.HighGain=-3;eq.Parent=group
 local live,accentOwner,cycle=0,nil,{}
 local function dropAccent()
  local a=accentOwner.accent
  a.sound:Stop();a.sound:Destroy()
  accentOwner.accent=nil;accentOwner=nil
 end
 local function create(kind,position)
  local asset=Settings.Asset(kind)
  if not asset or not ready[kind] then return nil end
  local cached=prepared[kind]
  local recipe=motionCuts[kind]
  local motionCut
  if recipe and asset==Settings.Fallbacks[kind].Asset then
   local source=prepared[recipe.Source]
   if source and source.fromBank then cached=source;motionCut=recipe end
  end
  local sound
  if cached then
   if cached.ready and not cached.busy and cached.sound.IsLoaded and cached.sound.TimeLength>0 then
    sound=cached.sound;cached.busy=true
    asset=sound.SoundId;sound.TimePosition=0
   else
    -- A denied, evicted or still-busy sample must never delay a cue.
    asset=Settings.Fallbacks[kind].Asset
   end
  end
  local parent=SoundService;local anchor
  if Settings.Cues[kind].Spatial then
   anchor=Instance.new("Part");anchor.Name="LocalGameplayAudio"
   anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
   anchor.CastShadow=false;anchor.Transparency=1;anchor.Size=Vector3.one;anchor.Position=position;anchor.Parent=workspace
   parent=anchor
  end
  local fallback=Settings.Fallbacks[kind]
  local stock=fallback and asset==fallback.Asset
  local handle={anchor=anchor,unlock=stock and kind=="BeamUnlock",shape=stock and fallback.Finish and fallback or sound and motionCut,
   lifetime=Settings.Cues[kind].Lifetime,variation=1}
  if handle.shape and handle.shape.Vary then
   local index=(cycle[kind] or 0)%#variations+1;cycle[kind]=index
   handle.variation=variations[index]
  end
  if live>=Settings.Limit-1 and accentOwner then dropAccent() end
  local cut=stock and Settings.Accents[kind]
  if cut and not accentOwner and live<Settings.Limit-1 then
   local accent=Instance.new("Sound");accent.Name="Gameplay"..kind.."Accent"
   accent.SoundId=cut.Asset;accent.PlayOnRemove=false;accent.Looped=false;accent.Volume=0
   accent.SoundGroup=group;accent.Parent=parent
   handle.accent={sound=accent,cut=cut};accentOwner=handle
  end
  live+=1
  if sound then handle.cached=cached
  else
   sound=Instance.new("Sound");sound.Name="Gameplay"..kind;sound.SoundId=asset
  end
  sound.Looped=false;sound.Volume=0;sound.PlaybackSpeed=stock and fallback.Speed or 1;sound.PlayOnRemove=false
  sound.RollOffMode=Enum.RollOffMode.InverseTapered
  sound.RollOffMinDistance=Settings.NearDistance;sound.RollOffMaxDistance=Settings.Range
  sound.SoundGroup=group;sound.Parent=parent
  handle.sound=sound
  return handle
 end
 local mix=Mix.new(Settings,create,function(handle,volume,age)
  local shape=handle.shape
  local a=handle.accent
  local primary=volume
  if a then
   local cut=a.cut
   local time=age-cut.Delay
   primary*=1-cut.Share
   if time>=0 then
    if not a.started and time>.095 then dropAccent();a=nil
    else
     a.sound.Volume=volume*cut.Share*shapeSound(a.sound,cut,time,handle.lifetime-cut.Delay,handle.variation,a.started)
    end
   end
  end
  if shape then primary*=shapeSound(handle.sound,shape,age,handle.lifetime,handle.variation,handle.started) end
  handle.sound.Volume=primary
  if a and not a.started and a.sound.Volume>0 then a.started=true;a.sound:Play() end
  if handle.unlock then
   local note=handle.note or 1
   while unlockTimes[note+1] and age>=unlockTimes[note+1] do note+=1 end
   if unlockPitches[note] and note~=handle.note and primary>0 then
    if handle.note then handle.sound:Stop() end
    handle.note=note
    handle.sound.PlaybackSpeed=unlockPitches[note]
    handle.sound.TimePosition=0
    handle.sound:Play()
   end
  elseif not handle.started and primary>0 then
   handle.started=true;handle.sound:Play()
  end
 end,
  function(handle)
   if accentOwner==handle then dropAccent() end
   live-=1
   handle.sound:Stop()
   if handle.cached then
    handle.sound.Volume=0
    if handle.anchor then
     handle.sound.Parent=SoundService
     handle.anchor:Destroy()
    end
    handle.cached.busy=false
   elseif handle.anchor then handle.anchor:Destroy() else handle.sound:Destroy() end
  end)
 local destroy=mix.Destroy
 function mix:Destroy()
  if self.destroyed then return end
  destroyed=true;destroy(self)
  for _,entry in prepared do entry.sound:Destroy() end
  table.clear(prepared);group:Destroy()
 end
 -- Preload once per configured cue with bounded retries. No short-lived emitter
 -- is allocated until cached; slow/failed loads never stall gameplay or play late.
 for kind in pairs(Settings.Cues) do
  local cueKind=kind;local asset=Settings.Asset(kind)
  local bankKey=Settings.BankKeys[kind]
  if bankKey and asset and isRoblox then
   local fallback=Settings.Fallbacks[kind].Asset
   -- Explicit IDs win. Keep Studio's temporary-file preview independent.
   local uri
   if asset==fallback then uri=SoundBank.asset(bankKey)
   elseif asset=="rbxassetid://"..(Settings.Cues[kind].AssetId or "")
    or kind=="GearReceipt" and asset=="rbxassetid://"..(Settings.Cues.Receipt.AssetId or "") then
    uri=asset
   end
   if uri and uri:match("^rbxassetid://[1-9]%d*$") then
    -- Preload the exact instance used for playback, not just the URL.
    -- This work never starts playback or changes an active fallback.
    local sound=Instance.new("Sound")
    sound.Name="Gameplay"..kind;sound.Volume=0;sound.Looped=false;sound.PlayOnRemove=false
    sound.SoundGroup=group;sound.SoundId=uri;sound.Parent=SoundService
    local entry={sound=sound,fromBank=asset==fallback}
    prepared[kind]=entry
    task.spawn(function()
     for attempt=1,3 do
      if destroyed then return end
      local success=false
      local ok=pcall(function()
       Content:PreloadAsync({sound},function(_,status)
        if status==Enum.AssetFetchStatus.Success then success=true end
       end)
      end)
      if destroyed then return end
      if ok and success and sound.IsLoaded and sound.TimeLength>0 then entry.ready=true;return end
      if attempt<3 then task.wait(attempt) end
     end
    end)
    asset=fallback
   end
  end
  if asset then
   if isRoblox and asset:sub(1,11)=="rbxasset://" then
    ready[cueKind]=true
   else
    task.spawn(function()
     for attempt=1,3 do
      if destroyed then return end
      local loaded=false
      pcall(function()
       Content:PreloadAsync({asset},function(_,status)
        if status==Enum.AssetFetchStatus.Success then loaded=true end
       end)
      end)
      if destroyed then return end
      if loaded then ready[cueKind]=true;return end
      if attempt<3 then task.wait(attempt) end
     end
    end)
   end
  end
 end
 return mix
end
return Audio
