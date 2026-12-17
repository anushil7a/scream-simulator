local SoundService=game:GetService("SoundService")
local Settings=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AttackAudioConfig"))
local Mix=require(script.Parent:WaitForChild("BeamAudioMix"))
local Audio={}
local sustainCutoff=3.75 -- skip short tails in the last quarter second of a four-second cast
local sustainPulseWindow=.2 -- allow two 100 ms pulse intervals while waiting to start
local openingPulseWindow=.3 -- allow jitter around the 200 ms automatic cast updates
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
 local mix=Mix.new(Settings,create,function(handle,position,volume,pitch,fading,age,distance)
  local sound=handle.sound
  if handle.usingFallback then
   local cue=handle.fallback
   local elapsed=age-(handle.playedAge or age)
   local progress=math.clamp(elapsed/cue.SweepTime,0,1)
   pitch=cue.StartSpeed+(cue.EndSpeed-cue.StartSpeed)*progress
   local pulse=.5-.5*math.cos(2*math.pi*cue.PulseRate*elapsed)
   volume*=.85*(1-cue.PulseDepth*pulse)
   if handle.sustainAt then
    volume*=math.clamp((age-handle.sustainAt)/Settings.FadeIn,0,1)
   end
  end
  -- The listener follows the camera. Compensate only for zoom beyond the
  -- usual third-person view, preserving bearing and avatar range limits.
  local camera=workspace.CurrentCamera
  if camera and distance and distance<=Settings.Range then
   local eye=camera.CFrame.Position
   local extra=vector.magnitude(eye-camera.Focus.Position)-14
   if extra>0 then
    local offset=position-eye
    local depth=vector.magnitude(offset)
    local limit=math.max(14,distance,depth-extra)
    if depth>limit then position=eye+offset*(limit/depth) end
   end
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
   else
    -- Never start audio from a callback. The mixer must still admit the cast.
    sound.Ended:Once(function() handle.completed=true end)
   end
   handle.everStarted=true
   handle.started=true
   handle.playedAge=age
   sound:Play()
  end
 end,function(handle) handle.sound:Stop();handle.anchor:Destroy() end,function(handle,fading,age,lastPulse,pulseAge)
  local sound=handle.sound
  -- Do not restart a recording or fill a gap after an interrupted cast.
  -- Only a fresh pulse after natural completion can request a held tail.
  if handle.started then
   if not handle.completed or handle.usingFallback then return sound.IsPlaying end
   handle.finishedPulse=handle.finishedPulse or lastPulse
   if fading or lastPulse<=handle.finishedPulse or age>=sustainCutoff then return false end
   handle.started=false
   handle.playedAge=nil
   handle.sustaining=true
  end
  if fading then return false end
  -- Loading and calibration can delay playback past the last live pulse.
  if handle.sustaining and (age>=sustainCutoff or pulseAge>sustainPulseWindow) then
   handle.sustainAt=nil
   return false
  end
  if pulseAge>openingPulseWindow then return false end
  if not handle.usingFallback then
   if not handle.sustaining and sound.IsLoaded then return true end
   if not handle.sustaining and age<Settings.OwnerLoadGrace then return false end
   handle.usingFallback=true
   sound.SoundId=handle.fallback.Asset
   return false
  end
  if not sound.IsLoaded then return false end
  if handle.sustaining then handle.sustainAt=handle.sustainAt or age end
  return true
 end,Settings.FallbackForLevel,function(handle) return handle.everStarted end)
 local prepared={}
 local equippedAsset,previewAsset
 local function retain(asset)
  if not asset or prepared[asset] then return end
  -- Keep the loaded content referenced between casts without starting playback.
  local sound=Instance.new("Sound");sound.Name="PreparedBeamCue";sound.Volume=0;sound.SoundId=asset
  sound.Parent=SoundService;prepared[asset]=sound
 end
 local function refreshPrepared(enabled)
  local equipped=enabled and equippedAsset
  local preview=enabled and previewAsset
  for asset,sound in pairs(prepared) do
   if asset~=equipped and asset~=preview then
    sound:Destroy();prepared[asset]=nil
   end
  end
  retain(equipped);retain(preview)
 end
 function mix:PrepareLocal(equippedTier,previewTier)
  if self.destroyed then return end
  local equipped=Settings.AssetForLevel(equippedTier)
  local preview=Settings.AssetForLevel(previewTier)
  if equipped==equippedAsset and preview==previewAsset then return end
  equippedAsset,previewAsset=equipped,preview
  refreshPrepared(self.enabled)
 end
 local setLevel=mix.SetLevel
 function mix:SetLevel(level)
  local wasEnabled=self.enabled
  if not setLevel(self,level) then return false end
  if wasEnabled~=self.enabled then refreshPrepared(self.enabled) end
  return true
 end
 local destroy=mix.Destroy
 function mix:Destroy() destroy(self);refreshPrepared(false);group:Destroy() end
 return mix
end
return Audio
