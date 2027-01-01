-- This client has one non-spatial score for the whole visit. Changes to the
-- microphone, avatar or volume do not seek or restart a loaded track.
local player=game:GetService("Players").LocalPlayer
local service=game:GetService("SoundService")
local content=game:GetService("ContentProvider")
local run=game:GetService("RunService")
local closed,clock,track=false,nil,nil
local hallBus
local function finish()
 if closed then return end
 closed=true
 if clock then clock:Disconnect() end
 if track then
  track:Stop()
  track:Destroy()
  if hallBus then hallBus:Destroy() end
  player:SetAttribute("WorldMusicReady",nil)
 end
end
script.Destroying:Connect(finish)
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
if closed then return end
local configModule=shared:WaitForChild("Config")
if closed then return end
local config=require(configModule)
if closed then return end
local musicModule=shared:WaitForChild("WorldMusicConfig")
if closed then return end
local tracks=require(musicModule)
if closed then return end
local key=config.ResonanceLayout and "Hall" or "Overworld"
local function asset(id)
 if type(id)=="number" and id>0 and id<2^53 and id%1==0 then
  return "rbxassetid://"..string.format("%.0f",id)
 end
end
local hall=key=="Hall"
local pulse=hall and tracks.HallFallback
local fallback=pulse and pulse.tone or asset(tracks.Fallback)
local primary=asset(tracks[key]) or fallback
if not primary then return end
if service:FindFirstChild("LocalWorldMusic") then return end

track=Instance.new("Sound")
track.Name="LocalWorldMusic"
track.SoundId=primary
track.Volume=0
track.Looped=true
track.PlayOnRemove=false
track.Parent=service
local function preload(sources)
 for attempt=1,3 do
  if closed then return false end
  pcall(function() content:PreloadAsync(sources) end)
  if closed then return false end
  local ready=true
  for _,source in sources do if not source.IsLoaded then ready=false end end
  if ready then return true end
  if attempt<3 then task.wait(attempt) end
 end
 return false
end
local loaded=preload({track})
if not loaded and not closed and fallback and fallback~=primary then
 track.SoundId=fallback
 loaded=preload({track})
end
if closed then return end
if not loaded then finish();return end
-- A missing Hall master uses three client-bundled grains. The two
-- pitched voices use seven cycles between matching zero crossings.
-- The percussion uses the same air tail as the beam effects.
local brass,room
if pulse and track.SoundId==pulse.tone then
 hallBus=Instance.new("SoundGroup")
 hallBus.Volume=0
 hallBus.Name="LocalWorldMusic"
 hallBus.Parent=service
 local function stem(sound,name,source,first,last)
  sound.Name=name
  if sound.SoundId~=source then sound.SoundId=source end
  sound.Volume=0
  sound.SoundGroup=hallBus
  sound.PlayOnRemove=false
  sound.Looped=true
  sound.PlaybackRegionsEnabled=true
  sound.PlaybackRegion=NumberRange.new(first,last)
  sound.LoopRegion=sound.PlaybackRegion
  sound.TimePosition=first
  sound.Parent=hallBus
  return sound
 end
 stem(track,"HallBass",pulse.tone,.08791667,.1058125)
 brass=stem(Instance.new("Sound"),"HallBrass",pulse.tone,.08791667,.1058125)
 room=stem(Instance.new("Sound"),"HallAir",pulse.room,.5090930,.6034921)
 if not preload({brass,room}) then finish();return end
end
local bus=hallBus or track
local tone=Instance.new("EqualizerSoundEffect")
tone.Name="ScoreFocus"
tone.LowGain=hall and -1.5 or -.5
tone.MidGain=0
tone.HighGain=0
tone.Parent=bus
-- One track for the whole visit, independent of the character or camera.
player:SetAttribute("WorldMusicReady",true)
-- Ready and Played listeners can synchronously tear down the owner.
if closed then return end
track:Play()
if closed then return end
if hallBus then
 brass:Play()
 if closed then return end
 room:Play()
 if closed then return end
end
local speechHold,combatHold,focus=0,0,0
local transport=0
clock=run.Heartbeat:Connect(function(dt)
 if closed then return end
 local elapsed=math.clamp(dt,0,.25)
 -- Let syllables and adjacent attack ticks share one dip. Keep some score
 -- under local warning and impact, even if the player hasn't fired back.
 local duck=player:GetAttribute("SustainedActive")==true or player:GetAttribute("MusicVoiceActive")==true
 local threat=player:GetAttribute("HallCombatLock")==true or player:GetAttribute("BossCombatHint")~=nil
  or player:GetAttribute("ArenaBossCombatHint")~=nil or player:GetAttribute("TrainingAudioWarning")==true
 speechHold=duck and .26 or math.max(0,speechHold-elapsed)
 combatHold=threat and .7 or math.max(0,combatHold-elapsed)
 local mode=player:GetAttribute("WorldMusicLevel")
 local muted=mode=="OFF" or player:GetAttribute("BossAudioSuppressed")~=false
 if hallBus then transport=(transport+dt)%56 end
 if muted then bus.Volume=0;return end
 if hallBus then
  local root,weight,note,response,air,rate=pulse.frame(transport)
  track.PlaybackSpeed=root/391.1525
  track.Volume=weight
  brass.PlaybackSpeed=note/391.1525
  brass.Volume=response
  room.PlaybackSpeed=rate
  room.Volume=air
 end
 -- Keep the pulse underneath a warning, while pulling piano attacks and
 -- brass out of the speech band. Use one insert for the entire visit.
 -- Let go more slowly than we engage so rapid taps don't chatter.
 local targetFocus=math.max(speechHold>0 and .72 or 0,combatHold>0 and (hall and .58 or 1) or 0)
 local nextFocus=focus+(targetFocus-focus)*(1-math.exp(-elapsed*(targetFocus>focus and 35 or 3.6)))
 if math.abs(nextFocus-targetFocus)<.001 then nextFocus=targetFocus end
 if focus~=nextFocus then
  focus=nextFocus
  tone.LowGain=(hall and -1.5 or -.5)-focus
  tone.MidGain=-5*focus
  tone.HighGain=-3*focus
 end
 local ceiling=mode=="NORMAL" and .12 or .055
 -- A firing beam and a personal tell used to compete at the same score
 -- level as a lone beam. Reserve space for the taps through the impact.
 local boss=not hall and combatHold>0
 local underVoice=boss and .21 or .30
 local target=ceiling*(speechHold>0 and underVoice or boss and .44 or combatHold>0 and .56 or 1)
 -- Clamp immediately for speech and quieter user choices. Shape the
 -- combat attack separately so the first warning has room without a cut.
 local rate=bus.Volume>target and 16 or 2.2
 local limit=ceiling*(speechHold>0 and underVoice or 1)
 bus.Volume=math.min(limit,bus.Volume+(target-bus.Volume)*(1-math.exp(-elapsed*rate)))
end)
