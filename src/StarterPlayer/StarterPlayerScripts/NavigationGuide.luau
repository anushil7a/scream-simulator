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
function Guide.new(ownerGui,isPvP,allowsRouteLights,avoidWater,layout)
 local folder=Instance.new("Folder");folder.Name="LocalNavigationGuide";folder.Parent=Workspace
 local self=setmetatable({folder=folder,dots={},visibleDots=0,isPvP=isPvP,allowsRouteLights=allowsRouteLights,generation=0,busy=false,lastRequest=-math.huge,lastDraw=-math.huge,status="",destroyed=false},Guide)
 self.raycast=RaycastParams.new();self.raycast.FilterType=Enum.RaycastFilterType.Exclude
 self.avoidWater=avoidWater==true
 if self.avoidWater and layout then
  for _,road in ipairs(layout.MapRoads or {}) do
   if road.name=="North gate" then self.north=road end
   if road.name=="West gate" then self.west=road end
  end
  self.beach=layout.Teleports and layout.Teleports.Beach
 end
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
 self.points=nil;self.cursor=nil;self.pathGoal=nil;self.junction=nil;self.descent=nil
 if not keepMarkers then self:_hide() end
end
function Guide:Clear()
 if self.destroyed then return end
 self.shrine=nil;self.leg=nil
 self.replan=nil;self.hint=nil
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
local function nextDirection(self)
 if self.status~="Follow the markers" or not self.root or not self.root.Parent then return end
 for i=1,self.visibleDots do
  if self.marks[i].waypoint<self.cursor then continue end
  local d=self.dots[i].Position-self.root.Position
  if d.X*d.X+d.Z*d.Z>=4 then return d end
 end
end
function Guide:GetStatus(includeStep)
 -- Never aim the compass at an unchecked destination through walls.
 local bearing,cue
 local d=nextDirection(self)
 if d then
  local angle=math.atan2(d.X,-d.Z)
  bearing=BEARINGS[(math.floor(angle/(math.pi/4)+.5)%8)+1]
  local camera=includeStep and Workspace.CurrentCamera
  local right=camera and camera.CFrame.RightVector
  if right and right.X*right.X+right.Z*right.Z>=.01 then
   angle=math.atan2(right.X*d.X+right.Z*d.Z,right.Z*d.X-right.X*d.Z)
   cue=STEPS[(math.floor(angle/(math.pi/4)+.5)%8)+1]
  end
 elseif includeStep and self.status=="Route unavailable" then
  cue=self.hint or "Find a path"
 end
 return self.status,self.distance,bearing,cue,self.leg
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

-- The colosseum's 3-stud tiers are too high to walk UP. A player stuck
-- on them can still walk DOWN into the court, then leave by the aisle.
-- Probe the full descent again at drawing time instead of cutting a
-- diagonal through the current riser. Never apply this to cliffs or water.
local function tier(hit)
 return hit and hit.Instance and string.match(hit.Instance.Name or "","^ArenaTier%d%d")
end
local function tread(self,from,point)
 local floor=groundAt(self.raycast,from,from.Y)
 if not tier(floor) or math.abs(from.Y-floor.Position.Y)>1.5 then return end
 local start=floor.Position
 local delta=Vector3.new(point.X-start.X,0,point.Z-start.Z)
 if delta.Magnitude>SPACING+.01 or Workspace:Raycast(start+LOW_RAY,delta,self.raycast)
  or Workspace:Raycast(start+HIGH_RAY,delta,self.raycast) then return end
 local middle=groundAt(self.raycast,start+delta*.5,start.Y)
 local last=groundAt(self.raycast,point,start.Y)
 if not middle or not last or last.Position.Y>middle.Position.Y+.15 or middle.Position.Y>start.Y+.15
  or start.Y-last.Position.Y>3.2 or not tier(last) and last.Position.Y>.5 then return end
 return last
end
local function escapeStands(self,start)
 if not self.north or not self.west then return end
 local foot=start-HIGH_RAY
 local ground=groundAt(self.raycast,foot,foot.Y)
 if not tier(ground) then return end
 local inward=Vector3.new(self.north.x-start.X,0,self.west.z-start.Z)
 if inward.Magnitude<1 then return end
 local step=inward.Unit*4
 local points={{Position=ground.Position}}
 for _=1,12 do
  local nextFloor=tread(self,ground.Position,ground.Position+step)
  if not nextFloor then break end
  table.insert(points,{Position=nextFloor.Position})
  ground=nextFloor
  if not tier(ground) then break end
 end
 if #points>=2 then return points end
end
-- Use the surveyed walkways for the active map. These are pathfinding
-- goals, never unchecked arrows. Other layouts do not inherit their turns.
local function junction(self,start,goal)
 if self.shrine or not self.avoidWater then return end
 local north,west,beach=self.north,self.west,self.beach
 if north and west and beach and goal.Z>=beach.Z-12 then
  local aisle=west.x+west.width/2-10
  if start.X<beach.X+15 and start.Z<north.z then
   return Vector3.new(north.x,3,north.z+28),"North gate"
  elseif start.X<beach.X+15 and start.Z<beach.Z-24 then
   if start.X>aisle+12 and start.Z<west.z+114 then
    return Vector3.new(aisle,3,west.z+26),"West aisle"
   end
   return Vector3.new(aisle,3,beach.Z-10),"Coast road"
  elseif math.abs(start.Z-beach.Z)<55 and math.abs(goal.X-start.X)>30 then
   local advance=math.clamp(goal.X-start.X,-74,74)
   return Vector3.new(start.X+advance,beach.Y,beach.Z),"Boardwalk"
  end
 end
 -- A distant destination may be outside the streamed world. Take a
 -- shorter leg only if the requested endpoint is supported locally.
 local flat=Vector3.new(goal.X-start.X,0,goal.Z-start.Z)
 if flat.Magnitude<60 then return end
 local point=start+flat.Unit*42
 local hit=groundAt(self.raycast,point,start.Y)
 if hit then return hit.Position+HIGH_RAY,"Find a path" end
end
function Guide:_request(root,now)
 if self.busy or now-self.lastRequest<RETRY then return end
 -- Allow one scan to recover streamed ground. An empty prefix must not
 -- suppress alternative routes once the next solve is due.
 if self.replan and self.points and self.visibleDots==0 then self:_dropPath() end
 if self.pathGoal and not self.junction and not self.replan and (self.pathGoal-self.target.position).Magnitude<REPATH_DRIFT
  and now-self.pathAt<MAX_AGE-RETRY then return end
 self.busy=true;self.lastRequest=now
 local generation=self.generation
 local start,destination=root.Position,self.target.position
 task.spawn(function()
  local path,via,descent,hint
  local function current()
   return not self.destroyed and self.generation==generation and self.root==root and root.Parent
    and (root.Position-start).Magnitude<=18 and (self.target.position-destination).Magnitude<=MAX_TARGET_DRIFT
  end
  local function compute(goal,radius)
   if path then path:Destroy();path=nil end
   local options={AgentRadius=radius,AgentHeight=radius==3 and 6 or 5,AgentCanJump=false,AgentCanClimb=false,WaypointSpacing=SPACING}
   if self.avoidWater then options.Costs={Water=math.huge} end
   path=PathfindingService:CreatePath(options)
   local success=pcall(function()path:ComputeAsync(start,goal)end)
   if not success or path.Status~=Enum.PathStatus.Success or not current() then return end
   local route=path:GetWaypoints()
   if #route<2 or #route>1024 or (route[#route].Position-goal).Magnitude>8 then return end
   if self.avoidWater then
    local from=root.Position-HIGH_RAY
    local delta=route[advanceCursor(route,2,root.Position)].Position-from
    if delta.Magnitude<.1 or not checkedGround(self.raycast,from,from+delta.Unit*math.min(SPACING,delta.Magnitude)) then return end
   end
   return route
  end
  local ok,points=pcall(function()
   local route=compute(destination,3)
   if route or not self.avoidWater or not current() then return route end
   route=compute(destination,2)
   if route or not current() or self.points then return route end
   route=escapeStands(self,root.Position)
   if route then
    path:Destroy();path=nil
    via=route[#route].Position;descent=true
    return route
   end
   via,hint=junction(self,root.Position,destination)
   if via and (via-root.Position).Magnitude>8 then return compute(via,2) end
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
  if not current() then
   if path then path:Destroy() end
   if not self.points then self.status="Finding route" end
   return
  end
  -- A successful path must actually reach the chosen destination.
  if not ok or not points or (not via and (points[#points].Position-self.target.position).Magnitude>MAX_TARGET_DRIFT) then
   if path then path:Destroy() end
   if not self.points then self.status="Route unavailable";self.hint=hint end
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
  self.junction=via and points[#points].Position;self.descent=descent;self.replan=nil;self.hint=nil
  self.lastDraw=-math.huge
  self.pathAt=self.lastStepAt or now;self.status="Follow the markers"
  if not path then return end
  self.blocked=path.Blocked:Connect(function(index)
   if not self.destroyed and self.path==path and index>=self.cursor then
    if index>self.cursor and index<=#self.points and self.status~="Arrived" then
     local kept=0
     while kept<self.visibleDots and self.marks[kept+1].waypoint<index do kept+=1 end
     if kept>0 then
      local prefix={}
      for i=1,index-1 do prefix[i]=self.points[i] end
      self.points=prefix;self.junction=prefix[#prefix].Position
      self:_trim(kept)
      local last=self.marks[kept]
      if last.left then last.left.Transparency=1;last.right.Transparency=1 end
      self.dots[kept].Size=last.pvp and WARNING or STOP
      self.pvpAhead=false
      for i=1,kept do if self.marks[i].pvp then self.pvpAhead=true;break end end
      self.lastDraw=-math.huge
      return
     end
    end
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
 if self.filterCharacter~=root.Parent then
  self.filterCharacter=root.Parent
  self.raycast.FilterDescendantsInstances={self.folder,root.Parent}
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
 if self.junction and (root.Position-self.junction).Magnitude<4 then
  self:_dropPath();self.status="Finding route"
 end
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
 local points=self.points
 self.cursor=advanceCursor(points,self.cursor,root.Position)
 local from=root.Position-HIGH_RAY
 local previousGround
 local index,count,distance=self.cursor,0,0
 self.replan=nil
 while index<=#points and count<MAX_DOTS and distance<90 do
  local goal=points[index].Position
  local delta=goal-from
  if self.descent then delta=Vector3.new(delta.X,0,delta.Z) end
  local length=delta.Magnitude
  if length<.1 then index+=1;continue end
  local step=math.min(SPACING,length)
  local point=from+delta.Unit*step
  -- Keep only the already checked prefix. Replan when the obstacle blocks the first step.
  local ground,blocked,recovered
  if self.descent then
   ground=tread(self,from,point);blocked=not ground;recovered=ground
  else
   ground,blocked,recovered=checkedGround(self.raycast,from,point,previousGround)
  end
  if blocked then
   self.replan=true
   if count>0 then break end
   self:_dropPath();self.status="Finding route";return
  end
  if not ground then self.replan=true;break end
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
  local terminal=i==count and index>#points and not self.junction and hasArrived(self.target,mark.position)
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
