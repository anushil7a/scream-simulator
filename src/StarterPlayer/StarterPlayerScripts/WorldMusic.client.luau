-- This client has one non-spatial score for the whole visit. Changes to the
-- microphone, avatar or volume do not seek or restart a loaded track.
local player=game:GetService("Players").LocalPlayer
local service=game:GetService("SoundService")
local content=game:GetService("ContentProvider")
local run=game:GetService("RunService")
local closed,clock,track=false,nil,nil
local function finish()
 if closed then return end
 closed=true
 if clock then clock:Disconnect() end
 if track then
  track:Stop()
  track:Destroy()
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
local fallback=asset(tracks.Fallback)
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
local function preload()
 for attempt=1,3 do
  if closed then return false end
  pcall(function() content:PreloadAsync({track}) end)
  if closed then return false end
  if track.IsLoaded then return true end
  if attempt<3 then task.wait(attempt) end
 end
 return false
end
local loaded=preload()
if not loaded and not closed and fallback and fallback~=primary then
 track.SoundId=fallback
 loaded=preload()
end
if closed then return end
if not loaded then finish();return end
-- One track for the whole visit, independent of the character or camera.
player:SetAttribute("WorldMusicReady",true)
-- Ready and Played listeners can synchronously tear down the owner.
if closed then return end
track:Play()
if closed then return end
local speechHold,combatHold=0,0
clock=run.Heartbeat:Connect(function(dt)
 if closed then return end
 local elapsed=math.clamp(dt,0,.25)
 -- Let syllables and adjacent attack ticks share one dip. Keep some score
 -- under local warning and impact, even if the player hasn't fired back.
 local duck=player:GetAttribute("SustainedActive")==true or player:GetAttribute("MusicVoiceActive")==true
 local threat=player:GetAttribute("HallCombatLock")==true or player:GetAttribute("BossCombatHint")~=nil
 speechHold=duck and .26 or math.max(0,speechHold-elapsed)
 combatHold=threat and .7 or math.max(0,combatHold-elapsed)
 local mode=player:GetAttribute("WorldMusicLevel")
 local muted=mode=="OFF" or player:GetAttribute("BossAudioSuppressed")~=false
 if muted then track.Volume=0;return end
 local ceiling=mode=="NORMAL" and .12 or .055
 -- A firing beam and a personal tell used to compete at the same score
 -- level as a lone beam. Reserve space for the taps through the impact.
 local boss=key=="Overworld" and combatHold>0
 local underVoice=boss and .21 or .30
 local target=ceiling*(speechHold>0 and underVoice or boss and .44 or combatHold>0 and .56 or 1)
 -- Clamp immediately for speech and quieter user choices. Shape the
 -- combat attack separately so the first warning has room without a cut.
 local rate=track.Volume>target and 16 or 2.2
 local limit=ceiling*(speechHold>0 and underVoice or 1)
 track.Volume=math.min(limit,track.Volume+(target-track.Volume)*(1-math.exp(-elapsed*rate)))
end)
