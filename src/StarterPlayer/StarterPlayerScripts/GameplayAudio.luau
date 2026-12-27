local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local Settings=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameplayAudioConfig"))
local Mix=require(script.Parent:WaitForChild("CueAudioMix"))
local isRoblox=typeof(game)=="Instance"
local Audio={}
-- Rising major arpeggio, then a short pickup and high tonic.
local unlockPitches={.9,1.134,1.35,1.8,1.35,2.27,1.8}
local unlockTimes={0,.13,.26,.39,.67,.80,.95}
function Audio.new()
 local destroyed=false;local ready={}
 local group=Instance.new("SoundGroup");group.Name="QuietGameplayEffects";group.Volume=Settings.GroupVolume;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-3;eq.MidGain=-2;eq.HighGain=-3;eq.Parent=group
 local function create(kind,position)
  local asset=Settings.Asset(kind)
  if not asset or not ready[kind] then return nil end
  local parent=SoundService;local anchor
  if Settings.Cues[kind].Spatial then
   anchor=Instance.new("Part");anchor.Name="LocalGameplayAudio"
   anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
   anchor.CastShadow=false;anchor.Transparency=1;anchor.Size=Vector3.one;anchor.Position=position;anchor.Parent=workspace
   parent=anchor
  end
  local sound=Instance.new("Sound");sound.Name="Gameplay"..kind;sound.SoundId=asset
  local fallback=Settings.Fallbacks[kind]
  sound.Looped=false;sound.Volume=0;sound.PlaybackSpeed=fallback and asset==fallback.Asset and fallback.Speed or 1;sound.PlayOnRemove=false
  sound.RollOffMode=Enum.RollOffMode.InverseTapered
  sound.RollOffMinDistance=Settings.NearDistance;sound.RollOffMaxDistance=Settings.Range
  sound.SoundGroup=group;sound.Parent=parent
  local shape=fallback and asset==fallback.Asset and fallback.Finish and fallback
  return {anchor=anchor,sound=sound,unlock=kind=="BeamUnlock",shape=shape,lifetime=Settings.Cues[kind].Lifetime}
 end
 local mix=Mix.new(Settings,create,function(handle,volume,age)
  local shape=handle.shape
  if shape then
   local t=math.clamp(age/shape.Sweep,0,1)
   handle.sound.PlaybackSpeed=shape.Finish+(shape.Speed-shape.Finish)*(1-t)^2
   if not handle.started and shape.Offset then handle.sound.TimePosition=shape.Offset end
   -- Allow one frame of onset even at low frame rates. The mix already
   -- supplies the last 35 ms of the fade and caps total gain.
   local onset=shape.Attack and math.clamp((age+.006)/shape.Attack,0,1) or 1
   volume*=onset*math.clamp((handle.lifetime-age)/shape.Release,0,1)
  end
  handle.sound.Volume=volume
  if handle.unlock then
   local note=handle.note or 1
   while unlockTimes[note+1] and age>=unlockTimes[note+1] do note+=1 end
   if unlockPitches[note] and note~=handle.note and volume>0 then
    if handle.note then handle.sound:Stop() end
    handle.note=note
    handle.sound.PlaybackSpeed=unlockPitches[note]
    handle.sound.TimePosition=0
    handle.sound:Play()
   end
  elseif not handle.started and volume>0 then
   handle.started=true;handle.sound:Play()
  end
 end,
  function(handle)handle.sound:Stop();if handle.anchor then handle.anchor:Destroy() else handle.sound:Destroy() end end)
 local destroy=mix.Destroy
 function mix:Destroy()
  if self.destroyed then return end
  destroyed=true;destroy(self);group:Destroy()
 end
 -- Preload once per configured cue with bounded retries. No short-lived emitter
 -- is allocated until cached; slow/failed loads never stall gameplay or play late.
 for kind in pairs(Settings.Cues) do
  local cueKind=kind;local asset=Settings.Asset(kind)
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
