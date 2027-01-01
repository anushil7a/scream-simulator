local SoundService=game:GetService("SoundService")
local Settings=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AttackAudioConfig"))
local Mix=require(script.Parent:WaitForChild("BeamAudioMix"))
local audioPosition=require(script.Parent:WaitForChild("CombatAudioPosition"))
local Audio={}
local sustainCutoff=3.75 -- skip short tails in the last quarter second of a four-second cast
local sustainPulseWindow=.2 -- allow two 100 ms pulse intervals while waiting to start
local openingPulseWindow=.3 -- allow jitter around the 200 ms automatic cast updates
-- Visual unlocks and equipped voices are independent. Carve the held sound
-- with repeating gestures, leaving the owner's playback speed and ID intact.
-- Seconds per gesture, dip depth, low/mid/high cuts (dB), relative crests.
local contours={
 [1]={.8,.08,0,0,-2,{1}},
 [10]={.34,.24,-5,0,0,{1}},
 [20]={.47,.38,-5,-1,-1,{1,.54}}, -- quick rising double
 [30]={.48,.49,-3,0,-2,{1,1,0,0}}, -- paired fractures
 [40]={.74,.38,0,-2,-7,{1,.24,0}}, -- heavy low recoil
 [50]={.42,.42,-7,-1,0,{1,.68,.34,0}}, -- decaying spray
 [60]={.56,.33,-1,-4,-8,{.5,1,0,1}},
 [70]={.58,.55,-4,0,-2,{1,1,1,0,0}}, -- three cuts, then clear sustain
 [80]={.91,.52,0,-2,-8,{1}}, -- slow undertow
 [90]={.35,.46,-8,0,-1,{1,.48,1}}, -- uneven flutter
 [100]={.78,.58,0,-1,-6,{1,.65,.3,.3,.65,1,0}}, -- converging sweeps
}
-- Charge opens the low band, then the body falls back from its launch crest
-- to make room for confirmed hits. No synthetic hit is played on a miss.
local function pressure(charge,decay,body,shade,trim)
 return {charge=charge,decay=decay,body=body,shade=shade,trim=trim or 1}
end
local profiles={
 [1]=pressure(.108,.43,.76,3.4),
 [10]=pressure(.132,.32,.72,3.7),
 [20]=pressure(.177,.48,.77,3.5),
 [30]=pressure(.102,.24,.69,4.1),
 [40]=pressure(.119,.54,.72,5.2),
 [50]=pressure(.156,.41,.74,4.4),
 [60]=pressure(.181,.35,.68,5.4,.78),
 [70]=pressure(.096,.31,.75,4.8),
 [80]=pressure(.225,.64,.80,5.1),
 [90]=pressure(.126,.38,.72,4.6),
 [100]=pressure(.202,.58,.76,5.3,.91),
}
local function smooth(t)
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
local function applyContour(handle,age,fading,distance,voiceActive)
 if fading then return handle.bodyGain or 1 end
 local c=handle.contour
 local profile=handle.pressure
 local charge=smooth(age/profile.charge)
 local settle=smooth((age-profile.charge)/profile.decay)
 local soften=smooth((age-.9)/1.9)
 local far=smooth(((distance or 0)-Settings.RemoteKnee)/(Settings.Range-Settings.RemoteKnee))
 local crests=c[6]
 local phase=(age%c[1])/c[1]*#crests
 local crest=crests[math.floor(phase)%#crests+1]
 local wave=crest*(.5-.5*math.cos(phase*2*math.pi))*(.40+.60*settle)
 local eq=handle.tone
 eq.LowGain=c[3]*(1-wave)-6*(1-charge)
 eq.MidGain=c[4]-(voiceActive and 2 or 0)
 eq.HighGain=c[5]*(1-.52*wave)-wave*2-profile.shade*settle-2*soften-5*far
 -- Only a loaded, playing onset can duck its own matching voice.
 local onset=handle.onset
 local dip=onset and onset.sound.IsPlaying and onset.envelope or 0
 local depth=handle.usingFallback and .55 or 1
 local envelope=(.66+.34*charge)*(1-(1-profile.body)*settle)*(1-.14*soften)
 handle.bodyGain=profile.trim*envelope*(1-c[2]*depth*wave)*(1-.55*dip)
 return handle.bodyGain
end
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
 local mix=Mix.new(Settings,create,function(handle,position,volume,pitch,fading,age,distance,voiceActive)
  local sound=handle.sound
  if handle.contour then volume*=applyContour(handle,age,fading,distance,voiceActive) end
  if handle.usingFallback then
   local cue=handle.fallback
   local elapsed=age-(handle.playedAge or age)
   if fading then
    -- Freeze the last modulation so the pulse cannot swell again on release.
    handle.releaseAge=handle.releaseAge or age
    local release=math.clamp((age-handle.releaseAge)/Settings.FadeOut,0,1)
    pitch=(handle.lastSpeed or cue.EndSpeed)*(1-.47*release)
    volume=math.min(volume*(handle.lastGain or 0),sound.Volume)
   else
    -- A short upward rip resolves into a falling, irregular electric rasp.
    -- A tail after an equipped recording joins at sustain, without a second attack.
    local t=handle.sustaining and elapsed+1 or elapsed
    local lift=handle.pressure and handle.pressure.charge*.66 or .078
    local rise=smooth(t/lift)
    local bend=math.exp(-math.max(0,t-lift)*3/cue.SweepTime)
    local wave=math.sin(2*math.pi*(cue.PulseRate*t+.3*math.sin(6*t)))
    local ripple=math.sin(2*math.pi*(14*t+.12*math.sin(11*t)))
    pitch=(cue.EndSpeed+(cue.PeakSpeed-cue.EndSpeed)*bend)*(.48+.52*rise)
     *(1+.024*ripple+.06*wave+.018*math.sin(35*t))
    local power=.70*(1-cue.PulseDepth*(.5-.5*wave))
    if not handle.sustaining and (handle.playedAge or age)>Settings.FadeIn then
     power*=math.clamp((elapsed+.012)/.08,0,1)
    end
    if handle.sustainAt then power*=math.clamp((age-handle.sustainAt)/Settings.FadeIn,0,1) end
    handle.lastSpeed=pitch;handle.lastGain=power
    volume*=power
   end
  end
  handle.anchor.Position=audioPosition(workspace.CurrentCamera,position,distance,Settings.Range)
  sound.Volume=volume;sound.PlaybackSpeed=pitch
  -- Roblox can queue Play on an unloaded sound and start it during the fade.
  if not handle.started and not fading and volume>0 and sound.IsLoaded then
   if handle.usingFallback then
    local cue=handle.fallback
    sound.PlaybackRegionsEnabled=true
    sound.PlaybackRegion=NumberRange.new(cue.LoopStart,cue.LoopEnd)
    sound.LoopRegion=sound.PlaybackRegion
    sound.TimePosition=cue.LoopStart
    sound.Looped=true
    local flange=Instance.new("FlangeSoundEffect")
    flange.Depth=.48;flange.Mix=.36;flange.Rate=cue.FlangeRate;flange.Parent=sound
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
  if not handle.sustaining and age>=sustainCutoff then return false end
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
 -- Carve out the tell transient in held beams and tails without turning up
 -- drums or weakening the bottom end. Follow the mixer's personal warning
 -- envelope, including its impact hold. No additional sources or polling.
 local step=mix.Step
 local lastCut=0
 function mix:Step(now,dt,voiceActive,calibrating,threat,holdActive)
  if self.destroyed then return end
  step(self,now,dt,voiceActive,calibrating,threat,holdActive)
  local cut=1-(self.warningGain or 1)
  if math.abs(cut-lastCut)>.005 or cut==0 and lastCut~=0 then
   eq.MidGain=-3-4*cut
   eq.HighGain=-4-2*cut
   lastCut=cut
  end
 end
 function mix:SetBeamTier(id,sequence,tier,onset)
  local entry=self.entries[id]
  if not entry or entry.sequence~=sequence or entry.stopped or not contours[tier] then return end
  local handle=entry.sound
  if handle.contour then return end
  handle.fallback=Settings.FallbackForLevel(tier)
  handle.contour=contours[tier]
  handle.pressure=profiles[tier]
  handle.tone=Instance.new("EqualizerSoundEffect")
  handle.tone.Parent=handle.sound
  handle.onset=onset
 end
 local prepared={}
 local equippedAsset,previewAsset
 local function retain(asset)
  if not asset or prepared[asset] then return end
  -- Keep the loaded content referenced between casts without starting playback.
  local sound=Instance.new("Sound");sound.Name="PreparedBeamCue";sound.Volume=0;sound.SoundId=asset
  sound.Parent=SoundService;prepared[asset]=sound
  local ok,content=pcall(function() return game:GetService("ContentProvider") end)
  if ok and content and type(content.PreloadAsync)=="function"
   and type(task)=="table" and type(task.spawn)=="function" then
   task.spawn(function()
    if mix.destroyed or prepared[asset]~=sound then return end
    pcall(function() content:PreloadAsync({sound}) end)
   end)
  end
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
