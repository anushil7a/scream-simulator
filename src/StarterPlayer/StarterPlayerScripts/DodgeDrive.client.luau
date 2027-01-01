-- Run only the owning player's server-approved dodge or extra jump. Keeping normal physics
-- ownership avoids the two replication stalls caused by transferring the root.
local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local storage=game:GetService("ReplicatedStorage")
local shared=storage:WaitForChild("Shared")
local motion=require(shared:WaitForChild("DodgeMotion"))
local config=require(shared:WaitForChild("Config"))
local effect=storage:WaitForChild("ScreamRemotes"):WaitForChild("Effect")
local latest=0
local airborne=false
local lastLanding=0
-- Discard a delayed approval if the owner landed and already took off
-- again while the server was observing the original jump.
local ground=run.PreSimulation:Connect(function()
 local character=player.Character
 local h=character and character:FindFirstChildOfClass("Humanoid")
 local air=h~=nil and h.FloorMaterial==Enum.Material.Air
 if airborne and not air then lastLanding=workspace:GetServerTimeNow() end
 airborne=air
end)
local connection=effect.OnClientEvent:Connect(function(kind,origin,id,direction,limit,started,character,travel)
 if (kind~="Dodge" and kind~="ExtraJump") or id~=player.UserId or not character or player.Character~=character
  or type(started)~="number" or started<=latest then return end
 local root=character:FindFirstChild("HumanoidRootPart")
 local h=character:FindFirstChildOfClass("Humanoid")
 if not root or not h then return end
 latest=started
 local age=math.max(0,workspace:GetServerTimeNow()-started)
 if kind=="ExtraJump" then
  if type(travel)~="number" or travel<=lastLanding or workspace:GetServerTimeNow()-travel>.35 then return end
  -- The authorized impulse and absolute ceiling occupy the direction/limit
  -- slots. Intersect with the current arena roof after the network delay.
  if age>.35 or not root.Parent or not h.Parent or root.Anchored or h.Health<=0 or h.Sit or h.SeatPart
   or h.PlatformStand or h.FloorMaterial~=Enum.Material.Air or player:GetAttribute("TestFlight")
   or workspace:GetServerTimeNow()<math.max(player:GetAttribute("DodgeEnds") or 0,player:GetAttribute("KnockdownEnds") or 0) then return end
  local ceiling=limit
  if config.InArena(root.Position) then
   local garden=config.CompactCity and config.InGardenPvp(root.Position)
    and not (config.InMeridianBowl and config.InMeridianBowl(root.Position))
   local roof=garden and config.CityLayout.GardenPvpMaxY or config.ZoneMax.Y
   ceiling=math.min(ceiling,roof-1)
  end
  local remaining=ceiling-root.Position.Y
  if remaining<=0 then return end
  local impulse=math.min(direction,45,math.sqrt(2*workspace.Gravity*remaining))
  local v=root.AssemblyLinearVelocity
  root.AssemblyLinearVelocity=Vector3.new(v.X,impulse,v.Z)
  root:SetAttribute("ExtraJumpAt",started)
  return
 end
 -- Replication can arrive after the player has already walked part of
 -- the projected path. Never make up those frames with a velocity spike.
 local drift=root.Position-origin
 local distance,duration=motion.Remaining(limit,travel,drift,direction,config.DodgeDuration,age)
 if distance<=0 then return end
 local launch=root.Position
 local observed=false
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character}
 params.RespectCanCollide=true
 motion.Drive(run,workspace,root,h,direction,distance,duration,params,function()
  if player.Character~=character or latest~=started or not root.Parent or not h.Parent
   or h.Health<=0 or h.PlatformStand or h.SeatPart or h.Sit or root.Anchored then return false end
  local current=player:GetAttribute("DodgeStarted")
  local ends=player:GetAttribute("DodgeEnds")
  if current and current>started+.001 then return false end
  if current and math.abs(current-started)<.001 and ends and ends>started then observed=true
  elseif observed then return false end
  if travel>config.DodgeDistance and (root.Position-launch):Dot(direction)>=config.DodgeDistance
   and h.MoveDirection:Dot(direction)<.25 then return false end
  return not observed or ends>workspace:GetServerTimeNow()
 end)
end)
script.Destroying:Connect(function()
 latest=math.huge
 ground:Disconnect()
 connection:Disconnect()
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local anchor=root and root:FindFirstChild("DodgeDrive")
 if anchor and anchor:IsA("Attachment") then anchor:Destroy() end
end)
