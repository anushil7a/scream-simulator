-- Location-bound scenery audio. Roblox handles live voice independently.
local Run=game:GetService("RunService")
local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local destroyed=false
-- Install terminal startup guard before dependency waits or a yielding require.
script.Destroying:Connect(function() destroyed=true end)
local replicated=game:GetService("ReplicatedStorage")
local shared=replicated:WaitForChild("Shared");if destroyed then return end
local configModule=shared:WaitForChild("Config");if destroyed then return end
local Config=require(configModule);if destroyed or Config.ResonanceLayout then return end
local Players=game:GetService("Players")
local baseVolume=.55
local surfReady=false
-- Keep the speech envelope independent of settings packets, even while muted.
local duckGain=1
local quietHold,warningHold=0,0
local function cityVolume()
 local player=Players.LocalPlayer
 if not surfReady or not player or player:GetAttribute("BossAudioSuppressed")~=false then return 0 end
 return baseVolume*duckGain
end
local assets={}
local group=Instance.new("SoundGroup");group.Name="CityAmbience";group.Volume=0;group.Parent=SoundService
local folder=Instance.new("Folder");folder.Name="LocalCitySoundscape";folder.Parent=workspace
local function source(name,position,id,volume,near,far)
 local anchor=Instance.new("Part");anchor.Name=name;anchor.Size=Vector3.one;anchor.Position=position;anchor.Transparency=1;anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false;anchor.CastShadow=false;anchor.Parent=folder
 local sound=Instance.new("Sound");sound.Name=name;sound.SoundId=id;sound.Looped=true;sound.Volume=volume;sound.RollOffMode=Enum.RollOffMode.InverseTapered;sound.RollOffMinDistance=near;sound.RollOffMaxDistance=far;sound.SoundGroup=group;sound.Parent=anchor
 assets[id]=assets[id] or {};table.insert(assets[id],sound)
 return sound
end
local surfPositions=Config.CompactCity and Config.CityLayout.Ambience.surfPositions or {Vector3.new(-540,1,590),Vector3.new(-180,1,590),Vector3.new(180,1,590),Vector3.new(540,1,590)}
-- Project one emitter onto the closest segment of the authored coastline
-- instead of summing synchronized copies or leaving gaps between anchors.
-- Calm water has no breaking waves. Use a soft air bed on the open coast.
local surf=source("CoastalBreeze",surfPositions[1],"rbxasset://sounds/action_falling.ogg",0,26,138)
surf.PlaybackSpeed=.84
-- Keep the open-air texture on the promenade. As the player moves inland
-- let the high end recede first so it won't read as surf from the streets.
local air=Instance.new("EqualizerSoundEffect")
air.LowGain=-8
air.MidGain=-2
air.HighGain=-14
air.Parent=surf
local function closestShore(point)
 local nearest,distance=nil,math.huge
 for i=2,#surfPositions do
  local a=surfPositions[i-1]
  local edge=surfPositions[i]-a
  local length2=edge:Dot(edge)
  local t=length2>0 and math.clamp((point-a):Dot(edge)/length2,0,1) or 0
  local sample=a+edge*t
  local d=(point-sample).Magnitude
  if d<distance then nearest,distance=sample,d end
 end
 return nearest,distance
end
local function updateSurf(dt)
 local camera,player=workspace.CurrentCamera,Players.LocalPlayer
 if group.Volume<=0 or not camera or not player then
  surf.Volume=0
  return
 end
 local shore,distance=closestShore(camera.CFrame.Position)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local proximity=1
 if root then
  local _,playerDistance=closestShore(root.Position)
  proximity=math.clamp((surf.RollOffMaxDistance-playerDistance)/36,0,1)
 end
 if distance>=surf.RollOffMaxDistance or proximity<=0 then
  surf.Volume=0
  return
 end
 surf.Parent.Position=shore
 local exposure=math.clamp((104-distance)/70,0,1)
 air.HighGain+=(-14+15*exposure-air.HighGain)*(1-math.exp(-dt*3))
 -- City volume and speech duck remain on the group.
 surf.Volume+=(.032*proximity-surf.Volume)*math.min(dt*5,1)
end
-- The former stage loop now belongs exclusively to WorldMusic.
-- Load each shared asset once, then start its emitters together. A transient
-- CDN failure gets two retries; failed ambience never blocks gameplay or loops
-- requests forever. A pending load cannot restart audio after cleanup.
for _,sounds in pairs(assets) do
 task.spawn(function()
  local representative=sounds[1]
  for attempt=1,3 do
   if destroyed then return end
   representative:SetAttribute("LoadAttempts",attempt)
   pcall(function() Content:PreloadAsync({representative}) end)
   if destroyed then return end
   if representative.IsLoaded then
    for _,sound in sounds do sound:Play() end
    return
   end
   if attempt<3 then task.wait(attempt*2) end
  end
 end)
end
local heartbeat=Run.Heartbeat:Connect(function(dt)
 if destroyed then return end
 if Players.LocalPlayer then
  local lp=Players.LocalPlayer
  local duck=lp:GetAttribute("SustainedActive")==true or lp:GetAttribute("BossAudioVoiceActive")==true
  quietHold=duck and .24 or math.max(0,quietHold-dt)
  warningHold=lp:GetAttribute("BossCombatHint")~=nil and .65 or math.max(0,warningHold-dt)
  local target=warningHold>0 and .30 or quietHold>0 and .42 or 1
  duckGain+=(target-duckGain)*math.min(dt*(target<duckGain and 15 or 2.8),1)
 end
 group.Volume=cityVolume()
 updateSurf(dt)
end)
local connection
script.Destroying:Connect(function() destroyed=true;heartbeat:Disconnect();if connection then connection:Disconnect() end;folder:Destroy();group:Destroy() end)
local remotes=game:GetService("ReplicatedStorage"):WaitForChild("ScreamRemotes")
if destroyed then return end
local state=remotes:WaitForChild("State")
if destroyed then return end
connection=state.OnClientEvent:Connect(function(data)
 if destroyed then return end
 local volume=type(data)=="table" and type(data.settings)=="table" and data.settings.volume
 if type(volume)=="number" and volume==volume then
  baseVolume=math.clamp(volume,0,1)
  surfReady=true
  group.Volume=cityVolume()
 end
end)
local action=remotes:WaitForChild("Action")
if destroyed then return end
action:FireServer("Sync")
