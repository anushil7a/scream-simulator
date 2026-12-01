-- Only explicit travel test builds include this module and its settings.
local settings=require(script.Parent.TravelSettings)
local studio=game:GetService("RunService"):IsStudio()
local rehearsal=settings.rehearsal
local clientTest=settings.clientTest==true
assert(studio~=clientTest and (rehearsal and not clientTest and game.GameId==0 and game.PlaceId==0
 or not rehearsal and game.GameId==settings.universe and game.PlaceId==settings.source),
 "Open this travel test build in its configured place and runtime")
local players=game:GetService("Players")
local transporter=not rehearsal and game:GetService("TeleportService") or nil
local pending={}
local serial=0
local statusSerial=0
local combat=settings.combat==true
local Travel={}
local prepare

function Travel.SetPreparation(callback)
 assert(combat and not prepare and type(callback)=="function","Unexpected playable portal setup")
 prepare=callback
end

local function setTravelStatus(player,message)
 -- Carry the revision with the message so identical portal results still change the attribute.
 statusSerial+=1
 player:SetAttribute("TravelStatus",statusSerial.."|"..message)
 player:SetAttribute("TravelArrivalStatus",nil)
end

local function failed(player,attempt,message)
 if pending[player]~=attempt then return end
 pending[player]=nil
 setTravelStatus(player,message)
end

if transporter then
 transporter.TeleportInitFailed:Connect(function(player,_,_,destination,options)
  if not pending[player] or destination~=settings.destination or not options then return end
  local data=options:GetTeleportData()
  if type(data)=="table" then
   failed(player,data.travelAttempt,"Travel failed. You can try the portal again.")
  end
 end)
end
players.PlayerRemoving:Connect(function(player)pending[player]=nil end)

-- Stage the same landing in zero-ID rehearsal. Actual test places require the
-- engine's peer IDs; teleport payloads never select a destination or reward.
function Travel.BindArrival(destination,message)
 local seen={}
 local function joined(player)
  if player.Parent~=players or seen[player] then return end
  if not rehearsal then
   local from=player:GetJoinData()
   if from.SourceGameId~=settings.universe or from.SourcePlaceId~=settings.destination then return end
  end
  seen[player]=true
  local function land()
   local deadline=os.clock()+10
   repeat
    if player.Parent~=players or not seen[player] then return end
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if root and root.Parent==character and humanoid and humanoid.Health>0 and character:IsDescendantOf(workspace) then
     character:PivotTo(destination)
     root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
     local arrivalStatus=(rehearsal and "Arrival rehearsal. " or "")..message
     player:SetAttribute("TravelArrivalStatus",arrivalStatus)
     player.CharacterRemoving:Once(function(removed)
      if removed==character and player:GetAttribute("TravelArrivalStatus")==arrivalStatus then
       player:SetAttribute("TravelArrivalStatus",nil)
      end
     end)
     return
    end
    -- The first character can die or be replaced before it is usable.
    task.wait(.05)
   until os.clock()>=deadline
  end
  if player.Character then task.defer(land)
  else player.CharacterAdded:Once(land) end
 end
 players.PlayerRemoving:Connect(function(player)seen[player]=nil end)
 players.PlayerAdded:Connect(joined)
 for _,player in ipairs(players:GetPlayers()) do joined(player) end
end

function Travel.Bind(prompt)
 prompt.KeyboardKeyCode=Enum.KeyCode.F
 if rehearsal then prompt.ActionText="Preview portal" end
 prompt.Triggered:Connect(function(player)
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local human=character and character:FindFirstChildOfClass("Humanoid")
  local function ready()
   return player.Parent==players and player.Character==character and prompt.Enabled and prompt.Parent
    and root and root.Parent==character and human and human.Parent==character and human.Health>0
    and (root.Position-prompt.Parent.Position).Magnitude<=prompt.MaxActivationDistance
  end
  if not ready() then return end
  if pending[player] then
   -- Repeat the current status on another hold without issuing another transfer.
   local current=player:GetAttribute("TravelStatus")
   local message=type(current)=="string" and current:match("^%d+|(.+)$")
   if message then setTravelStatus(player,message) end
   return
  end
  if combat and (not prepare or not prepare(player,character) or not ready()) then return end
  if rehearsal then
   setTravelStatus(player,"Portal reached. This local rehearsal stays in the same place.")
   return
  end
  serial+=1
  local attempt=serial
  pending[player]=attempt
  setTravelStatus(player,"Opening the other world...")
  task.delay(6,function()
   if pending[player]==attempt and player.Parent==players then
    setTravelStatus(player,"Portal is still connecting. If it fails, use the portal again.")
   end
  end)
  local ok=pcall(function()
   local options=Instance.new("TeleportOptions")
   options:SetTeleportData({travelAttempt=attempt})
   transporter:TeleportAsync(settings.destination,{player},options)
  end)
  if not ok then failed(player,attempt,"Travel failed. You can try the portal again.") end
 end)
end
return Travel
