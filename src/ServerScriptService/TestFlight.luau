-- Server-authoritative, explicitly activated developer-test flight only.
-- Bounds are server-owned. The standalone local fixture supplies localOnly;
-- the full game supplies its online preview authorization callback too.
-- No client CFrame, velocity or speed is accepted.
local Flight={}
local RunService=game:GetService("RunService")
local function localOnly(bounds)
 return RunService:IsStudio() and game.GameId==0 and game.PlaceId==0 and type(bounds)=="table" and bounds.localOnly==true
end
local function allowedScope(p,bounds)
 return localOnly(bounds) or (type(bounds)=="table" and type(bounds.previewAuthorized)=="function" and bounds.previewAuthorized(p)==true)
end
local SPEED=32
local MAX_DT=.1
local INPUT_TIMEOUT=.3
local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function validBounds(bounds)
 if type(bounds)~="table" or typeof(bounds.min)~="Vector3" or typeof(bounds.max)~="Vector3" then return false end
 for _,axis in ipairs({"X","Y","Z"}) do
  if not finite(bounds.min[axis]) or not finite(bounds.max[axis]) or bounds.min[axis]>=bounds.max[axis] then return false end
 end
 return true
end
local function live(p,f)
 return p.Character==f.character and f.character.Parent~=nil and f.root.Parent==f.character
  and f.character:FindFirstChild("HumanoidRootPart")==f.root
  and f.humanoid.Parent==f.character and f.humanoid.Health>0
end
function Flight.Active(s)return type(s)=="table" and s.flight~=nil end
function Flight.Stop(p,s,landHere)
 local f=s.flight;if not f then return end
 s.flight=nil;p:SetAttribute("TestFlight",false) -- callbacks/duplicate stops cannot reuse the session
 if f.connection then f.connection:Disconnect() end
 if f.root.Parent then
  -- A voluntary landing releases gravity at the last server-swept position.
  -- Revocation and teardown still restore the original position.
  if landHere~=true or not live(p,f) then f.root.CFrame=f.origin end
  f.root.AssemblyLinearVelocity=Vector3.zero;f.root.AssemblyAngularVelocity=Vector3.zero
  f.root.Anchored=f.anchored
  if not f.anchored then
   pcall(function()
    if f.networkAuto then f.root:SetNetworkOwnershipAuto() else f.root:SetNetworkOwner(f.networkOwner) end
   end)
  end
 end
 if f.humanoid.Parent then f.humanoid.AutoRotate=f.autoRotate end
end
function Flight.Start(p,s,authorized,bounds,now)
 if authorized~=true or not allowedScope(p,bounds) or type(s.testBaseline)~="table" then return false,"Start a developer test session first." end
 if not finite(now) or not validBounds(bounds) then return false,"Invalid flight bounds or clock." end
 if Flight.Active(s) then return false,"Flight is already active." end
 local character=p.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not character or not character.Parent or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health<=0 then return false,"A living character is required." end
 if root.Anchored or humanoid.Sit or humanoid.SeatPart or humanoid.PlatformStand or now<(s.knockedUntil or 0) or now<(s.dodgingUntil or 0) then return false,"Wait until standing normally before flying." end
 local pos=root.Position
 if pos.X<bounds.min.X or pos.Y<bounds.min.Y or pos.Z<bounds.min.Z or pos.X>bounds.max.X or pos.Y>bounds.max.Y or pos.Z>bounds.max.Z then return false,"Character is outside flight bounds." end
 local auto,owner=true,nil
 pcall(function()auto=root:GetNetworkOwnershipAuto();owner=root:GetNetworkOwner()end)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={character};params.RespectCanCollide=true
 -- Leave a small gap above the floor at takeoff so the cast starts clear.
 local feet=math.clamp(humanoid.HipHeight+root.Size.Y*.5-.15,1.5,5)
 local f={character=character,root=root,humanoid=humanoid,origin=root.CFrame,anchored=root.Anchored,autoRotate=humanoid.AutoRotate,
  networkAuto=auto,networkOwner=owner,input=Vector3.zero,inputAt=now,clock=now,velocity=Vector3.zero,
  castOffset=Vector3.new(0,(2-feet)*.5,0),castSize=Vector3.new(2,feet+2,2),params=params}
 -- Anchored flight has no client physics ownership; restoring the original ownership is best-effort.
 if not root.Anchored then pcall(function()root:SetNetworkOwner(nil)end) end
 root.Anchored=true;humanoid.AutoRotate=false
 root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
 s.flight=f;p:SetAttribute("TestFlight",true)
 -- Standalone Academy fixtures already drive Step. Full-game flight needs
 -- frame time, not the 100 ms quest/AI loop.
 if bounds.check then
  f.connection=RunService.Heartbeat:Connect(function(dt)
   if s.flight==f then Flight.Step(p,s,bounds.check(p),bounds,os.clock(),dt) end
  end)
 end
 return true,"Test flight enabled."
end
function Flight.Input(p,s,arg,now)
 local f=s.flight
 if not f or type(s.testBaseline)~="table" or not live(p,f) or not finite(now) or now<f.clock or now<(f.lastInputAt or 0) then return false end
 if type(arg)~="table" then return false end
 for k in pairs(arg) do if k~="x" and k~="y" and k~="z" then return false end end
 for _,key in ipairs({"x","z"}) do local v=arg[key];if not finite(v) or math.abs(v)>1 then return false end end
 if arg.y~=-1 and arg.y~=0 and arg.y~=1 then return false end
 local stop=arg.x==0 and arg.y==0 and arg.z==0
 -- Refresh at most the normal preview packet cadence; an immediate zero
 -- still clears directional intent when the client loses focus.
 if not stop and f.lastInputAt and now-f.lastInputAt+.000001<.04 then return false end
 f.input=Vector3.new(arg.x,arg.y,arg.z);f.inputAt=now;f.lastInputAt=now
 return true
end
function Flight.Step(p,s,authorized,bounds,now,dt)
 local f=s.flight;if not f then return false end
 if authorized~=true or not allowedScope(p,bounds) or type(s.testBaseline)~="table" or not live(p,f) or not validBounds(bounds)
  or f.humanoid.Sit or f.humanoid.SeatPart or f.humanoid.PlatformStand or now<(s.knockedUntil or 0)
  or not finite(now) or now<f.clock or not finite(dt) or dt<0 then Flight.Stop(p,s);return false end
 f.clock=now
 local input=now-f.inputAt<=INPUT_TIMEOUT and f.input or Vector3.zero
 local forward=f.root.CFrame.LookVector;forward=Vector3.new(forward.X,0,forward.Z)
 if forward.Magnitude<.001 then forward=Vector3.new(0,0,-1) else forward=forward.Unit end
 local right=Vector3.new(-forward.Z,0,forward.X)
 -- z=1 is forward (W); movement is aligned with server character heading, not client camera.
 local direction=right*input.X+Vector3.new(0,input.Y,0)+forward*input.Z
 if direction.Magnitude>1 then direction=direction.Unit end
 local elapsed=math.min(dt,MAX_DT)
 local target=direction*SPEED
 -- Integrate an exponential speed ramp exactly across different frame rates.
 -- Zero intent (focus loss, timeout, release) brakes without any drift.
 if target.Magnitude==0 then f.velocity=Vector3.zero;return true end
 local response=24
 local alpha=1-math.exp(-response*elapsed)
 local difference=f.velocity-target
 local delta=target*elapsed+difference*(alpha/response)
 f.velocity=target+difference*(1-alpha)
 if delta.Magnitude>.0001 then
  local pos=f.root.Position
  local goal=pos+delta
  goal=Vector3.new(math.clamp(goal.X,bounds.min.X,bounds.max.X),math.clamp(goal.Y,bounds.min.Y,bounds.max.Y),math.clamp(goal.Z,bounds.min.Z,bounds.max.Z))
  delta=goal-pos
  if delta.Magnitude>.0001 then
   local hit=workspace:Blockcast(f.root.CFrame+f.castOffset,f.castSize,delta,f.params)
   if hit then delta=delta.Unit*math.max(0,math.min(delta.Magnitude,hit.Distance-.1)) end
   f.root.CFrame=f.root.CFrame+delta
  end
 end
 return true
end
return Flight
