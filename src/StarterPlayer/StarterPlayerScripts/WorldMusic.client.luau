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
local id=tracks[key]
if type(id)~="number" or id<=0 or id>=2^53 or id%1~=0 then return end
if service:FindFirstChild("LocalWorldMusic") then return end

track=Instance.new("Sound")
track.Name="LocalWorldMusic"
track.SoundId="rbxassetid://"..string.format("%.0f",id)
track.Volume=0
track.Looped=true
track.PlayOnRemove=false
track.Parent=service
for attempt=1,3 do
 if closed then return end
 pcall(function() content:PreloadAsync({track}) end)
 if closed then return end
 if track.IsLoaded then break end
 if attempt<3 then task.wait(attempt) end
end
if closed then return end
if not track.IsLoaded then finish();return end
-- Silence the street musician before fading in. OFF means no music,
-- including street music. A missing or failed score leaves ambience intact.
player:SetAttribute("WorldMusicReady",true)
-- Ready and Played listeners can synchronously tear down the owner.
if closed then return end
track:Play()
if closed then return end
clock=run.Heartbeat:Connect(function(dt)
 if closed then return end
 local mode=player:GetAttribute("WorldMusicLevel")
 local muted=mode=="OFF" or player:GetAttribute("BossAudioSuppressed")~=false
 if muted then track.Volume=0;return end
 local duck=player:GetAttribute("SustainedActive")==true or player:GetAttribute("MusicVoiceActive")==true
 local ceiling=mode=="NORMAL" and .12 or .055
 local target=ceiling*(duck and .30 or 1)
 -- Drop under speech immediately, then ease back over the next second.
 track.Volume=math.min(target,track.Volume+(target-track.Volume)*(1-math.exp(-math.clamp(dt,0,.25)*2.5)))
end)
