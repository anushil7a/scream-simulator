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
local nextRequest={}
local serial=0
local statusSerial=0
local combat=settings.combat==true
local Travel={}
local prepare,blocked
local CHANNEL_SECONDS=5
local MOVEMENT_TOLERANCE=2.5

function Travel.SetPreparation(callback,check)
 assert(combat and not prepare and type(callback)=="function" and type(check)=="function","Unexpected playable portal setup")
 prepare,blocked=callback,check
end

local function setTravelStatus(player,message)
 -- Carry the revision with the message so identical portal results still change the attribute.
 statusSerial+=1
 local revision=statusSerial.."|"..message
 player:SetAttribute("TravelStatus",revision)
 player:SetAttribute("TravelArrivalStatus",nil)
 return revision
end

-- Only an explicit denied request starts feedback. Never queue a transfer.
local function showRetry(player,character,remaining,combatAt)
 local seconds=math.ceil(remaining)
 local revision=setTravelStatus(player,("Recent combat. Retry in %ds"):format(seconds))
 -- Wake just past the next whole second. Never invite a retry during debounce.
 local delay=remaining-seconds+1+.02
 if seconds==1 then delay=math.max(delay,nextRequest[player]-os.clock()) end
 task.delay(delay,function()
  if not nextRequest[player] or player.Parent~=players or pending[player] or player:GetAttribute("TravelStatus")~=revision then return end
  if player.Character~=character then
   player:SetAttribute("TravelStatus",nil)
   return
  end
  local reason,left,latest=blocked(player,character)
  if left and latest==combatAt then
   showRetry(player,character,left,combatAt)
  else
   setTravelStatus(player,reason or "Combat lock ended. Request travel again.")
  end
 end)
end

local function clearPending(player,attempt)
 if pending[player]~=attempt then return end
 pending[player]=nil
 if attempt.release then attempt.release() end
 return true
end

local function failed(player,attempt,message)
 if clearPending(player,attempt) and player.Parent==players then setTravelStatus(player,message) end
end

if transporter then
 transporter.TeleportInitFailed:Connect(function(player,_,_,destination,options)
  local attempt=pending[player]
  if not attempt or not attempt.dispatched or destination~=settings.destination or not options then return end
  local data=options:GetTeleportData()
  if type(data)=="table" and data.travelAttempt==attempt.id then
   failed(player,attempt,"Travel failed. You can try the portal again.")
  end
 end)
end
players.PlayerRemoving:Connect(function(player)
 local attempt=pending[player]
 if attempt then clearPending(player,attempt) end
 nextRequest[player]=nil
end)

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

local function requestTravel(player,prompt)
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local human=character and character:FindFirstChildOfClass("Humanoid")
  local function ready()
   return player.Parent==players and player.Character==character
    and root and root.Parent==character and human and human.Parent==character and human.Health>0
    and character:IsDescendantOf(workspace)
    and (not prompt or prompt.Enabled and prompt.Parent and (root.Position-prompt.Parent.Position).Magnitude<=prompt.MaxActivationDistance)
  end
  if not ready() then return end
  if combat then
   if not prepare then return end
   local now=os.clock()
   if now<(nextRequest[player] or 0) then return end
   nextRequest[player]=now+.5
  end
  if pending[player] then
   -- Repeat the current status on another hold without issuing another transfer.
   local current=player:GetAttribute("TravelStatus")
   local message=type(current)=="string" and current:match("^%d+|(.+)$")
   if message then setTravelStatus(player,message) end
   return
  end
  serial+=1
  local attempt={id=serial}
  if combat then
   local reason,remaining,combatAt=blocked(player,character)
   if remaining then showRetry(player,character,remaining,combatAt);return end
   if reason then setTravelStatus(player,reason);return end
   local origin,health=root.Position,human.Health
   local function interrupted()
    if pending[player]~=attempt or not ready() or (root.Position-origin).Magnitude>MOVEMENT_TOLERANCE or human.Health<health then
     return "Travel cancelled. Stay still and safe to travel."
    end
    health=human.Health
    return blocked(player,character)
   end
   pending[player]=attempt
   local deadline=os.clock()+CHANNEL_SECONDS
   local lastTick
   repeat
    local remaining=deadline-os.clock()
    local tick=math.ceil(remaining)
    if tick>0 and tick~=lastTick then
     lastTick=tick
     setTravelStatus(player,("Teleport in %ds · Stay still"):format(tick))
    end
    task.wait(math.clamp(remaining,0,.1))
    reason=interrupted()
    if reason then failed(player,attempt,reason);return end
   until os.clock()>=deadline
   setTravelStatus(player,"Preparing travel...")
   local ok,prepared,detail=pcall(prepare,player,character,settings.persistent==true,not rehearsal)
   if ok and prepared then attempt.release=detail end
   reason=interrupted()
   if reason or not ok or not prepared then
    if pending[player]~=attempt and attempt.release then attempt.release() end
    failed(player,attempt,reason or (ok and not prepared and detail) or "Could not prepare travel. Please try again.")
    return
   end
  end
  if rehearsal then
   clearPending(player,attempt)
   setTravelStatus(player,"Portal reached. This local rehearsal stays in the same place.")
   return
  end
  pending[player]=attempt
  attempt.dispatched=true
  setTravelStatus(player,"Opening the other world...")
  task.delay(6,function()
   if pending[player]==attempt and player.Parent==players then
    setTravelStatus(player,"Portal is still connecting. If it fails, use the portal again.")
   end
  end)
  local ok=pcall(function()
   local options=Instance.new("TeleportOptions")
   options:SetTeleportData({travelAttempt=attempt.id})
   transporter:TeleportAsync(settings.destination,{player},options)
  end)
  if not ok then failed(player,attempt,"Travel failed. You can try the portal again.") end
end

function Travel.Bind(prompt)
 prompt.KeyboardKeyCode=Enum.KeyCode.F
 if rehearsal then prompt.ActionText="Preview portal" end
 prompt.Triggered:Connect(function(player)requestTravel(player,prompt)end)
end

function Travel.BindButton(remote)
 assert(combat,"Playable travel button requires combat checks")
 remote.OnServerEvent:Connect(function(player,...)
  if select("#",...)==0 then requestTravel(player,nil) end
 end)
end
return Travel
