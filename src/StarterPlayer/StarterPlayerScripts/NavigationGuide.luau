-- Local, opt-in world guidance. Never drives characters, remotes, saves or combat.
-- Pathfinding may fail with streamed-out geometry: distance is still useful, but
-- no straight-line trail is fabricated. Markers never animate or draw through walls.
local PathfindingService=game:GetService("PathfindingService")
local Workspace=game:GetService("Workspace")
local Guide={}
Guide.__index=Guide
local MAX_DOTS,SPACING,RETRY,MAX_AGE=18,5,3,8
local REPATH_DRIFT,MAX_TARGET_DRIFT,ARRIVAL_DISTANCE=3,8,8
local LOW_RAY,HIGH_RAY=Vector3.new(0,.5,0),Vector3.new(0,2.5,0)
local GROUND_RAY=Vector3.new(0,-9,0)
local ROUTE_COLOR,PVP_COLOR=Color3.fromRGB(255,207,99),Color3.fromRGB(255,105,100)
local BRONZE_COLOR=Color3.fromRGB(114,66,14)
local ROUTE_LIGHTS_COLOR=Color3.fromRGB(135,212,255)
local INK_TEAL=Color3.fromRGB(5,76,96)
local BEARINGS={"N","NE","E","SE","S","SW","W","NW"}
local STEM=Vector3.new(.36,.10,1.14)
local WARNING=Vector3.new(2.04,.10,.40)
local STOP=Vector3.new(.66,.10,.66)
local DIAMOND=Vector3.new(1.12,.10,1.12)
local WING=Vector3.new(.32,.09,1.32)
local RAIL=Vector3.new(.24,.09,1.10)
local function stroke(parent,name,size)
 local part=Instance.new("Part")
 part.Name=name;part.Size=size;part.Anchored=true;part.CastShadow=false
 part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
 part.Material=Enum.Material.SmoothPlastic;part.Color=ROUTE_COLOR
 part.Transparency=1;part.Parent=parent
 return part
end
local function validPosition(p)
 return typeof(p)=="Vector3" and p.X==p.X and p.Y==p.Y and p.Z==p.Z
  and math.abs(p.X)<1e7 and math.abs(p.Y)<1e7 and math.abs(p.Z)<1e7
end
local function hasArrived(target,position,delta,distance)
 delta=delta or target.position-position
 local bounds=target.encounter
 if bounds then
  return math.abs(position.Y-bounds.floor)<=bounds.height
   and delta.X*delta.X+delta.Z*delta.Z<=bounds.radius*bounds.radius
 end
 return (distance or delta.Magnitude)<=target.arrivalDistance
end
function Guide.new(ownerGui,isPvP,allowsRouteLights,avoidWater)
 local folder=Instance.new("Folder");folder.Name="LocalNavigationGuide";folder.Parent=Workspace
 local self=setmetatable({folder=folder,dots={},visibleDots=0,isPvP=isPvP,allowsRouteLights=allowsRouteLights,generation=0,busy=false,lastRequest=-math.huge,lastDraw=-math.huge,status="",destroyed=false},Guide)
 self.raycast=RaycastParams.new();self.raycast.FilterType=Enum.RaycastFilterType.Exclude
 self.avoidWater=avoidWater==true
 self.raycast.RespectCanCollide=true
 self.marks={}
 for i=1,MAX_DOTS do
  self.dots[i]=stroke(folder,"Route"..i,STEM)
  self.marks[i]={}
 end
 if ownerGui then self.ownerConnection=ownerGui.Destroying:Connect(function() self:Destroy() end) end
 return self
end
function Guide:_trim(count)
 for i=count+1,self.visibleDots do
  self.dots[i].Transparency=1
  local mark=self.marks[i]
  if mark.left then mark.left.Transparency=1;mark.right.Transparency=1 end
 end
 self.visibleDots=count
end
function Guide:_hide()
 self:_trim(0);self.pvpAhead=false
end
function Guide:HasPvPAhead() return self.pvpAhead==true end
function Guide:_dropPath(keepMarkers)
 if self.blocked then self.blocked:Disconnect();self.blocked=nil end
 if self.path then self.path:Destroy();self.path=nil end
 self.points=nil;self.cursor=nil;self.pathGoal=nil
 if not keepMarkers then self:_hide() end
end
function Guide:Clear()
 if self.destroyed then return end
 self.shrine=nil;self.leg=nil
 self.generation+=1;self.target=nil;self.root=nil;self.distance=nil;self.status="";self.lastRequest=-math.huge
 self.filterCharacter=nil;self.raycast.FilterDescendantsInstances={self.folder}
 self:_dropPath()
end
function Guide:SetTarget(target,keepThrottle)
 if self.destroyed then return end
 local valid=type(target)=="table" and validPosition(target.position)
 local label=valid and type(target.label)=="string" and string.sub(target.label,1,100) or "Destination"
 local requestedDistance=valid and target.arrivalDistance
 local arrivalDistance=type(requestedDistance)=="number" and requestedDistance>0 and requestedDistance<math.huge
  and requestedDistance or ARRIVAL_DISTANCE
 if keepThrottle and valid and self.target and self.target.label==label then
  -- Keep a nearby, already validated path visible while Mar is moving.
  self.target.position=target.position
  self.target.arrivalDistance=arrivalDistance
  self.target.encounter=target.encounter
  if self.points and ((self.pathGoal-target.position).Magnitude>MAX_TARGET_DRIFT
   or (self.points[#self.points].Position-target.position).Magnitude>MAX_TARGET_DRIFT) then
   self:_dropPath();self.status="Finding route"
  end
  return
 end
 local lastRequest,root=self.lastRequest,self.root
 self:Clear()
 if not valid then return end
 if keepThrottle then self.lastRequest=lastRequest;self.root=root end
 self.target={position=target.position,label=label,arrivalDistance=arrivalDistance,encounter=target.encounter}
 if target.shrine then
  self.shrine={route=target.shrine,final=self.target,
   -- End four studs inland. The first angled plate at the edge leaves
   -- no walk-only navmesh at its toe for either supported agent radius.
   approach={position=target.shrine.start+Vector3.new(0,3,4),label="Astral chain",arrivalDistance=8}}
 end
 self.status="Finding route"
end
-- A walking path ends on the mainland. On the links, show the danger cue
-- instead of drawing a chord across the gaps. Re-evaluate from position so
-- a return dial, retreat or respawn needs no stored unlock state.
local function shrineLeg(route,pos)
 local offset=pos-route.center
 if pos.Y>=route.center.Y and offset.X^2+offset.Z^2<=route.radius^2 then return "island" end
 local d=pos-route.start
 local span=route.finish-route.start
 local t=math.clamp((span.X*d.X+span.Z*d.Z)/(span.X^2+span.Z^2),0,1)
 local width=t>0 and 18 or 12
 if d.Y>=0 and (d.X-t*span.X)^2+(d.Z-t*span.Z)^2<=width^2 then return "chain" end
 return "approach"
end
-- Phone HUD panels can cover the trail. Describe the next checked step
-- in camera-relative movement directions, even when the path bends.
local STEPS={"Go forward","Ahead right","Go right","Back right","Go back","Back left","Go left","Ahead left"}
local function nextStep(self)
 local camera=Workspace.CurrentCamera
 if not camera or self.status~="Follow the markers" or not self.root or not self.root.Parent then return end
 local right=camera.CFrame.RightVector
 if right.X*right.X+right.Z*right.Z<.01 then return end
 for i=1,self.visibleDots do
  if self.marks[i].waypoint<self.cursor then continue end
  local d=self.dots[i].Position-self.root.Position
  if d.X*d.X+d.Z*d.Z>=4 then
   local angle=math.atan2(right.X*d.X+right.Z*d.Z,right.Z*d.X-right.X*d.Z)
   return STEPS[(math.floor(angle/(math.pi/4)+.5)%8)+1]
  end
 end
end
function Guide:GetStatus(includeStep)
 local bearing=nil
 if self.target and self.root and self.root.Parent then
  local delta=self.target.position-self.root.Position
  if delta.X*delta.X+delta.Z*delta.Z>1 then
   -- Roblox world north is -Z; direction is informational, not a traversable route.
   local angle=math.atan2(delta.X,-delta.Z)
   bearing=BEARINGS[(math.floor(angle/(math.pi/4)+.5)%8)+1]
  end
 end
 return self.status,self.distance,bearing,includeStep and nextStep(self) or nil,self.leg
end
-- Use the already checked floor to keep ordinary markers visible on pale authored paving.
local function floorMarkerColor(part)
 if part==Workspace.Terrain or part.Transparency>=.5 then return ROUTE_COLOR end
 local c=part.Color
 local brightness=.2126*c.R+.7152*c.G+.0722*c.B
 return brightness>=.60 and BRONZE_COLOR or ROUTE_COLOR
end
local function groundAt(raycast,point,height)
 local hit=Workspace:Raycast(Vector3.new(point.X,height+3,point.Z),GROUND_RAY,raycast)
 if hit and hit.Material==Enum.Material.Water then return nil end
 return hit and hit.Normal.Y>=.6 and hit or nil
end
local function mildDescent(first,last)
 local delta=last-first
 local horizontal=math.sqrt(delta.X^2+delta.Z^2)
 return horizontal>.01 and delta.Y<=.05 and -delta.Y<=horizontal*.5+.05
end
local function floorClearance(raycast,from,point,lowHit,previousGround)
 -- A navmesh waypoint chord can dip into a walkable surface at a ramp lip.
 if not lowHit.Normal or lowHit.Normal.Y<.6 or Workspace:Raycast(from+HIGH_RAY,point-from,raycast) then return end
 local start=previousGround or groundAt(raycast,from,from.Y)
 if not start then return end
 local middle=groundAt(raycast,(from+point)*.5,start.Position.Y)
 local finish=groundAt(raycast,point,start.Position.Y)
 if not middle or not finish or not mildDescent(start.Position,middle.Position)
  or not mildDescent(middle.Position,finish.Position) then return end
 if lowHit.Instance~=start.Instance and lowHit.Instance~=middle.Instance and lowHit.Instance~=finish.Instance then return end
 local delta=finish.Position-start.Position
 if Workspace:Raycast(start.Position+LOW_RAY,delta,raycast)
  or Workspace:Raycast(start.Position+HIGH_RAY,delta,raycast) then return end
 return finish
end
local function checkedGround(raycast,from,point,previousGround)
 local lowHit=Workspace:Raycast(from+LOW_RAY,point-from,raycast)
 local recovered=lowHit and floorClearance(raycast,from,point,lowHit,previousGround)
 if (lowHit and not recovered) or (not lowHit and Workspace:Raycast(from+HIGH_RAY,point-from,raycast)) then
  return nil,true
 end
 return recovered or groundAt(raycast,point,point.Y),false,recovered
end
local function advanceCursor(points,cursor,position)
 -- Advance sequentially; don't jump across a wall or cut past a nearby corner.
 while cursor<#points do
  local delta=points[cursor].Position-position
  if delta.X*delta.X+delta.Z*delta.Z>6.25 or math.abs(delta.Y)>6 then break end
  cursor+=1
 end
 return cursor
end
function Guide:_request(root,now)
 if self.busy or now-self.lastRequest<RETRY then return end
 if self.pathGoal and (self.pathGoal-self.target.position).Magnitude<REPATH_DRIFT
  and now-self.pathAt<MAX_AGE-RETRY then return end
 self.busy=true;self.lastRequest=now
 local generation=self.generation
 local start,destination=root.Position,self.target.position
 task.spawn(function()
  local path
  local ok,points=pcall(function()
   local options={AgentRadius=3,AgentHeight=6,AgentCanJump=false,WaypointSpacing=SPACING}
   if self.avoidWater then options.Costs={Water=math.huge} end
   path=PathfindingService:CreatePath(options)
   path:ComputeAsync(start,destination)
   if path.Status~=Enum.PathStatus.Success then return nil end
   return path:GetWaypoints()
  end)
  self.busy=false
  if self.destroyed or self.generation~=generation or self.root~=root then
   if path then path:Destroy() end
   return
  end
  -- Proximity may change while ComputeAsync yields.
  if root.Parent and hasArrived(self.target,root.Position) then
   if path then path:Destroy() end
   return
  end
  if not root.Parent or (root.Position-start).Magnitude>18
   or (self.target.position-destination).Magnitude>MAX_TARGET_DRIFT then
   if path then path:Destroy() end
   if not self.points then self.status="Finding route" end
   return
  end
  -- A successful path must actually reach the chosen destination.
  if not ok or not points or #points<2 or #points>1024 or (points[#points].Position-destination).Magnitude>8
   or (points[#points].Position-self.target.position).Magnitude>MAX_TARGET_DRIFT then
   if path then path:Destroy() end
   if not self.points then self.status="Route unavailable" end
   return
  end
  -- A fresh path can start behind a player who rounded a corner while it computed.
  -- Keep the visible route until the replacement's first marker passes the same checks.
  if self.visibleDots>0 then
   local first=points[advanceCursor(points,2,root.Position)].Position
   local from=root.Position-HIGH_RAY
   local delta=first-from;local length=delta.Magnitude
   if length<.1 or not checkedGround(self.raycast,from,from+delta.Unit*math.min(SPACING,length)) then
    path:Destroy();return
   end
  end
  self:_dropPath(true);self.path=path;self.points=points;self.cursor=2;self.pathGoal=destination
  self.lastDraw=-math.huge
  self.pathAt=self.lastStepAt or now;self.status="Follow the markers"
  self.blocked=path.Blocked:Connect(function(index)
   if not self.destroyed and self.path==path and index>=self.cursor then
    self:_dropPath()
    if self.status~="Arrived" then self.status="Finding route" end
   end
  end)
 end)
end
-- The next *checked* sample supplies the heading at turns. A truncated
-- trail ends in a flat stop, never an arrow into unverified space.
local function paint(part,size,position,right,up,color,alpha)
 if part.Size~=size then part.Size=size end
 if part.Color~=color then part.Color=color end
 if part.Transparency~=alpha then part.Transparency=alpha end
 part.CFrame=CFrame.fromMatrix(position,right,up)
end
local function drawMarker(dot,mark,nextPoint,previous,terminal,routeLights)
 local pos,up=mark.position,mark.normal
 local delta=nextPoint and nextPoint-pos or pos-previous
 local heading=Vector3.new(delta.X,0,delta.Z)
 local short=heading.Magnitude<1.45
 local right=(short and Vector3.new(0,0,-1) or heading):Cross(up).Unit
 local forward=up:Cross(right)
 local finish=terminal and not mark.pvp
 local arrow=not short and nextPoint~=nil
 local centerSize=mark.pvp and WARNING or finish and DIAMOND or arrow and STEM or STOP
 paint(dot,centerSize,pos,finish and (right+forward).Unit or right,up,mark.color,mark.color==BRONZE_COLOR and 0 or .22)
 if not arrow and not terminal then
  if mark.left then mark.left.Transparency=1;mark.right.Transparency=1 end
  return
 end
 -- Allocate on demand only. Keep the original 18 traced centers, no
 -- additional raycasts, light sources, UI surfaces or remote traffic.
 if not mark.left then
  mark.left=stroke(dot,"Left",WING);mark.right=stroke(dot,"Right",WING)
 end
 local tint=routeLights and ROUTE_LIGHTS_COLOR or mark.color
 if routeLights and mark.pale then tint=INK_TEAL end
 if terminal then
  paint(mark.left,RAIL,pos-right*1.03,right,up,tint,0)
  paint(mark.right,RAIL,pos+right*1.03,right,up,tint,0)
 else
  local tip=pos+forward*.51+up*.045
  paint(mark.left,WING,tip-right*.46,(right-forward).Unit,up,tint,0)
  paint(mark.right,WING,tip+right*.46,(right+forward).Unit,up,tint,0)
 end
end
function Guide:Step(root,now,visible,routeLights)
 if self.destroyed or not self.target then return end
 if type(now)~="number" or now~=now or math.abs(now)==math.huge then return end
 -- Use the latest client clock when asynchronous computation completes, not its start.
 self.lastStepAt=now
 if root~=self.root then
  self.generation+=1;self.root=root;self:_dropPath();self.lastRequest=-math.huge
 end
 if not root or not root.Parent or not validPosition(root.Position) then
  self.distance=nil;self.status="Waiting for character";self:_hide();return
 end
 if self.shrine then
  local leg=shrineLeg(self.shrine.route,root.Position)
  if self.leg~=leg then
   self.generation+=1;self:_dropPath()
   self.leg=leg
   self.target=leg=="approach" and self.shrine.approach or self.shrine.final
   self.lastRequest=-math.huge;self.lastDraw=-math.huge;self.status="Finding route"
  end
  if leg=="chain" then
   self.distance=nil;self.status="Jump the chain";return
  end
 end
 local delta=self.target.position-root.Position
 self.distance=delta.Magnitude
 if not visible then self:_hide();return end
 if hasArrived(self.target,root.Position,delta,self.distance) then self.status="Arrived";self:_hide();return end
 if self.points then
  -- Sprint can cover several waypoints between the 150 ms terrain scans.
  self.cursor=advanceCursor(self.points,self.cursor,root.Position)
  local previous=self.points[math.max(1,self.cursor-1)].Position
  local segment=self.points[self.cursor].Position-previous
  local lengthSquared=segment:Dot(segment)
  local t=lengthSquared>0 and math.clamp((root.Position-previous):Dot(segment)/lengthSquared,0,1) or 0
  local offRoute=(root.Position-(previous+segment*t)).Magnitude>20
  if now-self.pathAt>MAX_AGE or offRoute then self:_dropPath();self.status="Finding route" end
 end
 if self.status=="Arrived" then
  self.status=self.points and "Follow the markers" or "Finding route"
 end
 self:_request(root,now)
 if now-self.lastDraw<.15 then return end
 self.lastDraw=now;self.pvpAhead=false
 if not self.points then self:_hide();return end
 if self.filterCharacter~=root.Parent then
  self.filterCharacter=root.Parent
  self.raycast.FilterDescendantsInstances={self.folder,root.Parent}
 end
 local points=self.points
 self.cursor=advanceCursor(points,self.cursor,root.Position)
 local from=root.Position-HIGH_RAY
 local previousGround
 local index,count,distance=self.cursor,0,0
 while index<=#points and count<MAX_DOTS and distance<90 do
  local goal=points[index].Position
  local delta=goal-from;local length=delta.Magnitude
  if length<.1 then index+=1;continue end
  local step=math.min(SPACING,length)
  local point=from+delta.Unit*step
  -- Keep only the already checked prefix. Replan when the obstacle blocks the first step.
  local ground,blocked,recovered=checkedGround(self.raycast,from,point,previousGround)
  if blocked then
   if count>0 then break end
   self:_dropPath();self.status="Finding route";return
  end
  if not ground then break end
  -- Ground rays ignore decorative paving, so place markers above its shallow inlays.
  count+=1
  local mark=self.marks[count]
  mark.waypoint=index
  local pvp=self.isPvP and self.isPvP(ground.Position)==true
  self.pvpAhead=self.pvpAhead or pvp==true
  local color
  if pvp then color=PVP_COLOR
  elseif routeLights and self.allowsRouteLights and self.allowsRouteLights(ground.Position) then color=ROUTE_LIGHTS_COLOR
  else color=floorMarkerColor(ground.Instance) end
  mark.position=ground.Position+Vector3.new(0,.45,0)
  mark.normal=ground.Normal;mark.color=color;mark.pvp=pvp
  mark.pale=routeLights and floorMarkerColor(ground.Instance)==BRONZE_COLOR
  distance+=step;from=recovered and ground.Position or point;previousGround=ground
  if step>=length then index+=1 end
 end
 self:_trim(count)
 local previous=root.Position
 for i=1,count do
  local mark=self.marks[i]
  local nextPoint=i<count and self.marks[i+1].position or nil
  local terminal=i==count and index>#points and hasArrived(self.target,mark.position)
  drawMarker(self.dots[i],mark,nextPoint,previous,terminal,routeLights)
  previous=mark.position
 end
 if count==0 then self.status="Route unavailable" else self.status="Follow the markers" end
end
function Guide:Destroy()
 if self.destroyed then return end
 self:Clear();self.destroyed=true
 if self.ownerConnection then self.ownerConnection:Disconnect();self.ownerConnection=nil end
 self.folder:Destroy()
end
return Guide
