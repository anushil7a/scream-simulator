local SoundService=game:GetService("SoundService")
local Settings=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AttackAudioConfig"))
local Mix=require(script.Parent:WaitForChild("BeamAudioMix"))
local Audio={}
function Audio.new()
 local group=Instance.new("SoundGroup");group.Name="QuietAttackEffects";group.Volume=Settings.GroupVolume;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-3;eq.MidGain=-3;eq.HighGain=-4;eq.Parent=group
 local function create(position,tier)
  local asset=Settings.AssetForLevel(tier)
  local fallback=Settings.FallbackForLevel(tier)
  if not fallback then return nil end
  local anchor=Instance.new("Part");anchor.Name="LocalAttackAudio"
  anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
  anchor.CastShadow=false;anchor.Transparency=1;anchor.Size=Vector3.one;anchor.Position=position;anchor.Parent=workspace
  local sound=Instance.new("Sound");sound.Name="EnergyBeam";sound.SoundId=asset or fallback.Asset
  sound.Looped=false;sound.Volume=0;sound.PlaybackSpeed=1;sound.PlayOnRemove=false
  sound.RollOffMode=Enum.RollOffMode.InverseTapered
  sound.RollOffMinDistance=Settings.NearDistance;sound.RollOffMaxDistance=Settings.Range
  sound.SoundGroup=group;sound.Parent=anchor
  return {anchor=anchor,sound=sound,fallback=fallback,usingFallback=not asset}
 end
 local mix=Mix.new(Settings,create,function(handle,position,volume,pitch,fading,age)
  local sound=handle.sound
  if handle.usingFallback then
   local cue=handle.fallback
   local elapsed=age-(handle.playedAge or age)
   local progress=math.clamp(elapsed/cue.SweepTime,0,1)
   pitch=cue.StartSpeed+(cue.EndSpeed-cue.StartSpeed)*progress
   local pulse=.5-.5*math.cos(2*math.pi*cue.PulseRate*elapsed)
   volume*=.85*(1-cue.PulseDepth*pulse)
  end
  handle.anchor.Position=position;sound.Volume=volume;sound.PlaybackSpeed=pitch
  -- Roblox can queue Play on an unloaded sound and start it during the fade.
  if not handle.started and not fading and volume>0 and sound.IsLoaded then
   if handle.usingFallback then
    -- Skip the stock impact transient. Loop its body until the beam releases.
    sound.PlaybackRegionsEnabled=true
    sound.PlaybackRegion=NumberRange.new(.09,.611)
    sound.LoopRegion=NumberRange.new(.172,.611)
    sound.Looped=true
    local flange=Instance.new("FlangeSoundEffect")
    flange.Depth=.55;flange.Mix=.6;flange.Rate=handle.fallback.FlangeRate;flange.Parent=sound
   end
   handle.started=true
   handle.playedAge=age
   sound:Play()
  end
 end,function(handle) handle.sound:Stop();handle.anchor:Destroy() end,function(handle,fading,age)
  -- Keep a completed one-shot from replaying without reserving mix gain.
  if handle.started then return handle.sound.IsPlaying end
  if fading then return false end
  local sound=handle.sound
  if sound.IsLoaded then return true end
  if not handle.usingFallback and age>=Settings.OwnerLoadGrace then
   handle.usingFallback=true
   sound.SoundId=handle.fallback.Asset
  end
  return false
 end,Settings.FallbackForLevel,function(handle) return handle.started end)
 local destroy=mix.Destroy
 function mix:Destroy() destroy(self);group:Destroy() end
 return mix
end
return Audio
