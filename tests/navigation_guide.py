"""NavigationGuide production-module lifecycle tests with deterministic Roblox doubles.
Not native pathfinding, collision, streaming or visual evidence.
"""
from pathlib import Path
import argparse,subprocess,tempfile
R=Path(__file__).resolve().parents[1]
source=(R/'src/StarterPlayer/StarterPlayerScripts/NavigationGuide.luau').read_text()
setup=r'''
local V={};V.__index=function(t,k)if k=='Magnitude' then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) elseif k=='Unit' then return t/t.Magnitude else return V[k] end end
V.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
V.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
V.__div=function(a,b)return Vector3.new(a.X/b,a.Y/b,a.Z/b)end
function V:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V:Cross(b)return Vector3.new(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end}
local CFrame={fromMatrix=function(pos,right,up)
 local look=up:Cross(right)
 assert(math.abs(look.Magnitude-1)<.001 and math.abs(right:Dot(up))<.001,'Non-unit marker frame')
 return {Position=pos,LookVector=look,UpVector=up,RightVector=right}
end}
local nativeType=typeof;typeof=function(v)return getmetatable(v)==V and 'Vector3' or nativeType(v)end
local function signal() local s={};function s:Connect(fn)self.fn=fn;return {Disconnect=function()s.fn=nil end}end;return s end
local frameProp={__newindex=function(t,k,v)
 if k=='CFrame' then t.Position=v.Position;t.frame=v else rawset(t,k,v)end
end,__index=function(t,k)if k=="CFrame" then return t.frame end end}
local objects={};Instance={new=function(class)local o=setmetatable({ClassName=class,Destroying=signal()},frameProp);function o:Destroy()self.destroyed=true;if self.Destroying.fn then self.Destroying.fn() end end;table.insert(objects,o);return o end}
Color3={fromRGB=function(...)return {...}end};Enum={RaycastFilterType={Exclude=1},Material={SmoothPlastic=1,Water=2},PathStatus={Success=1}}
RaycastParams={new=function()return {}end}
local tasks={};task={spawn=function(fn)table.insert(tasks,fn)end}
local paths={};local corner=nil;local fail=false;local wall=false;local ground=true;local lowWall=false;local laterWall;local backWall;local floorCase;local floorPart={Color={R=.2,G=.2,B=.2},Transparency=0};local rayCount=0
local normal=Vector3.new(0,1,0)
local world={Terrain={}};function world:Raycast(origin,direction,params)
 rayCount+=1
 if floorCase then
  local hitFloor=floorCase~='fake floor' and floorPart or {}
  if direction.Y==-9 then
   if floorCase=='gap' and origin.X>1 and origin.X<3 then return nil end
   local floorY=floorCase=='steep' and -origin.X or floorCase=='ramp' and -.16*origin.X or 0
   return {Instance=floorPart,Position=Vector3.new(origin.X,floorY,origin.Z),Normal=Vector3.new(0,1,0)}
  end
  local endY=origin.Y+direction.Y
  local factor=floorCase=='ramp' and .16 or floorCase=='steep' and direction.Y< -2.5 and 1 or 0
  local rampY=-factor*(origin.X+direction.X)
  if direction.X>0 and direction.Y<0 and origin.Y>0 and endY<rampY then
   return {Instance=hitFloor,Normal=Vector3.new(0,1,0)}
  end
  if floorCase=='wall' and direction.X>0 and origin.Y<1.5 and origin.X<2 and origin.X+direction.X>=2 then
   return {Normal=Vector3.new(-1,0,0)}
  end
 end
 -- Newly streamed vertical barrier at X=2, from floor to 1.5 studs high.
 if lowWall and origin.Y<1.5 and direction.X>0 and origin.X<2 and origin.X+direction.X>=2 then return {} end
 if laterWall and origin.Y<1.5 and direction.X>0 and origin.X<laterWall and origin.X+direction.X>=laterWall then return {} end
 if backWall and origin.Y<1.5 and direction.X<0 and origin.X>backWall and origin.X+direction.X<=backWall then return {} end
 if direction.Y==-9 then if ground then return {Instance=floorPart,Material=floorPart.Material,Position=Vector3.new(origin.X,0,origin.Z),Normal=normal} end
 elseif wall then return {} end
 return nil
end
local service={};function service:CreatePath(options)
 assert(options.AgentCanJump==false)
 local p={Blocked=signal(),options=options};function p:ComputeAsync(a,b)self.start=a;self.goal=b;self.Status=fail and 0 or 1 end
 function p:GetWaypoints()return corner or {{Position=self.start-Vector3.new(0,2.5,0)},{Position=self.goal}}end
 function p:Destroy()self.destroyed=true end
 table.insert(paths,p);return p
end
game={GetService=function(_,name)return name=='Workspace' and world or service end}
local Guide=(function()
'''
checks=r'''
end)()
local count=0;local function check(v,s)assert(v,s);count+=1 end
local function flush()local q=tasks;tasks={};for _,fn in ipairs(q)do fn()end end
local root={Position=Vector3.new(0,2.5,0),Parent={}}
local owner={Destroying=signal()};local g=Guide.new(owner)
check(#g.dots==18,'bounded marker allocation');check(#objects==19,'no HUD controls')
g:Step(root,0,true);check(#tasks==0,'no automatic target')
g:SetTarget({position=Vector3.new(100,0,0),label='Boss'});g:Step(root,0,true)
check(#tasks==1,'first computation');g:Step(root,1,true);check(#tasks==1,'single in-flight');flush()
g:Step(root,1.2,true);check(g.dots[1].Transparency<1,'route shown');check(g.status=='Follow the markers','route status')
check(g.path.options.Costs==nil,'Paired water policy leaked to an ordinary world')
local function direction()
 local _,_,_,cue=g:GetStatus(true)
 return cue
end
world.CurrentCamera={CFrame={RightVector=Vector3.new(1,0,0)}}
check(direction()=="Go right","Missing camera-relative route cue")
world.CurrentCamera.CFrame.RightVector=Vector3.new(0,0,1)
check(direction()=="Go forward","Camera turn did not update cue")
local first=g.dots[1].Position
g.dots[1].Position=root.Position+Vector3.new(-4,0,-4)
check(direction()=="Back left","Guide pointed at destination instead of next marker")
g.dots[1].Position=first
local lowestEdge=g.dots[1].Position.Y-g.dots[1].Size.Y/2
check(lowestEdge>.3375 and g.dots[1].Position.Y<.6,'Guide dot intersects low paving or floats above the route')
g:Step(root,1.4,false);check(g.dots[1].Transparency==1,'modal hide');check(direction()==nil,'Hidden trail kept cue')
check(#objects==53,'Static chevron stroke pool missing')
for _,part in objects do
 if part.ClassName=='Part' then check(part.Transparency==1 and part.CanCollide==false and part.CanQuery==false and part.CanTouch==false
  and part.Anchored and not part.CastShadow,'Hidden guide left a visible or physical stroke') end
end
wall=true;g:Step(root,1.6,true);check(g.points==nil and g.dots[1].Transparency==1,'new wall fails closed');wall=false
g:Step(root,2,true);check(#tasks==0,'retry throttle');g:Step(root,3,true);check(#tasks==1,'retry after throttle')
g:SetTarget({position=Vector3.new(0,0,100)});flush();check(g.points==nil,'old goal result ignored')
g:Step(root,3.2,true);fail=true;flush();check(g.status=='Route unavailable' and g.points==nil,'failure never produces straight trail')
check(g.distance>100,'distance preserved');local _,_,bearing=g:GetStatus();check(bearing==nil,'Failure pointed straight through the scenery');fail=false
g:Step(root,7,true);g:Clear();flush();check(g.target==nil and g.points==nil,'clear during asynchronous work')
g:SetTarget({position=Vector3.new(100,0,0)});g:Step(root,8,true);local root2={Position=Vector3.new(5,2.5,0),Parent={}}
g:Step(root2,8.2,true);flush();check(g.points==nil,'respawn discards old result');g:Step(root2,8.4,true);flush()
check(g.points~=nil,'respawn re-routes');g:Step(root2,8.6,true);local p=g.path
p.Blocked.fn(2);check(g.points==nil and p.destroyed,'blocked cleanup')
g:Step(root2,12,true);flush();ground=false;g:Step(root2,12.2,true)
check(g.dots[1].Transparency==1 and g.status=='Route unavailable','unstreamed ground omitted');ground=true
g:_request(root2,15)
check(g.points==nil and g.path==nil,'missing first step kept obsolete path and blocked alternate solve')
flush()
root2.Position=Vector3.new(100,2.5,0);g:Step(root2,15.2,true);check(g.status=='Arrived' and g.target~=nil,'arrival preserves choice')
check(#objects==53,'reused route allocated more strokes')
g:SetTarget({position=Vector3.new(0/0,0,0)});check(g.target==nil,'reject NaN')
g:SetTarget({position=Vector3.new(math.huge,0,0)});check(g.target==nil,'reject infinity')
g:SetTarget({position=Vector3.new(20,0,0)});g:Step(root2,20,true);owner.Destroying.fn();flush()
check(g.destroyed and g.folder.destroyed and g.points==nil,'owner and pending task cleanup');g:Destroy();g:Step(root2,21,true)
check(owner.Destroying.fn==nil,'owner connection disconnected')
-- Arrival is proximity state, even while pathfinding is throttled or in flight.
local arrival=Guide.new(nil)
local approach={Position=Vector3.new(86,2.5,0),Parent={}}
arrival:SetTarget({position=Vector3.new(100,2.5,0)})
arrival:Step(approach,0,true)
approach.Position=Vector3.new(95,2.5,0);arrival:Step(approach,.1,true)
check(arrival.status=='Arrived' and arrival.visibleDots==0,'Pending path hid arrival')
flush()
check(arrival.status=='Arrived' and not arrival.path,'Late route completion overrode arrival')
approach.Position=Vector3.new(90,2.5,0);arrival:Step(approach,.2,true)
check(arrival.status=='Finding route' and #tasks==0 and arrival.visibleDots==0,
 'Leaving the arrival radius kept stale instructions during retry')
arrival:Step(approach,3.2,true);flush();arrival:Step(approach,3.4,true)
check(arrival.status=='Follow the markers' and arrival.visibleDots>0,'Guide did not resume after departure')
local retained=arrival.path
approach.Position=Vector3.new(94,2.5,0);arrival:Step(approach,3.45,true)
check(arrival.status=='Arrived' and arrival.visibleDots==0,'Return did not stop the guide')
approach.Position=Vector3.new(90,2.5,0);arrival:Step(approach,3.46,true)
check(arrival.status=='Follow the markers' and arrival.path==retained and #tasks==0,
 'A valid retained route did not restore its status before the next draw')
approach.Position=Vector3.new(94,2.5,0);arrival:Step(approach,3.5,true)
retained.Blocked.fn(2)
check(arrival.status=='Arrived' and not arrival.path,'A blocked retained route dismissed arrival')
arrival:Destroy()
local crossing=Guide.new(nil)
approach.Position=Vector3.new(86,2.5,0)
crossing:SetTarget({position=Vector3.new(100,2.5,0)});crossing:Step(approach,0,true)
approach.Position=Vector3.new(94,2.5,0);flush()
check(not crossing.path,'Late computation used distance from the previous step')
crossing:Destroy()
local portal=Guide.new(nil)
portal:SetTarget({position=Vector3.new(100,2.5,0),label="PvP Arena Portal",arrivalDistance=10})
approach.Position=Vector3.new(86,2.5,0);portal:Step(approach,0,true)
approach.Position=Vector3.new(91,2.5,0);portal:Step(approach,.1,true)
check(portal.status=='Arrived' and portal.visibleDots==0,'The guide kept routing inside portal prompt range')
flush()
check(portal.status=='Arrived' and not portal.path,'Late path installed inside portal prompt range')
approach.Position=Vector3.new(90,2.5,0);portal:Step(approach,.2,true)
check(portal.status=='Arrived','Guide missed the inclusive portal range')
approach.Position=Vector3.new(89.9,2.5,0);portal:Step(approach,.3,true)
check(portal.status~='Arrived','Portal hold guidance survived leaving prompt range')
portal:Destroy()
local boss=Guide.new(nil)
local function bossAt(x,y,z,t)
 approach.Position=Vector3.new(x,y,z);boss:Step(approach,t,true)
end
boss:SetTarget({position=Vector3.new(100,2.5,0),label="Captain",encounter={floor=-.5,radius=24,height=12}})
bossAt(72,2.5,0,0);flush();bossAt(72,2.5,0,.1)
check(boss.status=='Follow the markers' and boss.visibleDots>0,'Boss guide stopped outside the encounter')
bossAt(84,2.5,0,.2)
check(boss.status=='Arrived' and boss.visibleDots==0,'Boss guide kept routing 16 studs inside the encounter')
bossAt(76,11.5,0,.3)
check(boss.status=='Arrived','Boss guide missed inclusive encounter bounds at the floor-relative top')
bossAt(76,11.51,0,.4)
check(boss.status~='Arrived','Boss guide arrived above the encounter')
bossAt(100,-12.5,0,.5)
check(boss.status=='Arrived','Boss guide missed the floor-relative bottom')
bossAt(100,-12.51,0,.6)
check(boss.status~='Arrived','Boss guide arrived below the encounter')
bossAt(80,2.5,20,.7)
check(boss.status~='Arrived','Boss guide used a square encounter footprint')
bossAt(84,2.5,0,.8)
check(boss.status=='Arrived','Boss guide failed to register reentry')
boss:Clear()
boss:SetTarget({position=Vector3.new(100,2.5,0),encounter={floor=-.5,radius=24,height=12}})
bossAt(72,2.5,0,0)
approach.Position=Vector3.new(84,2.5,0);flush()
check(not boss.path,'Late boss route installed after encounter entry')
boss:Destroy()
do
 local shrine=Guide.new(nil,nil,nil,true)
 local stage={start=Vector3.new(214,32,-250),finish=Vector3.new(268,64,-390),center=Vector3.new(228,64,-440),radius=68}
 local destination={position=Vector3.new(228,67,-440),label="Conductor",encounter={floor=64,radius=25,height=12},shrine=stage}
 local avatar={Parent={},Position=Vector3.new(185,35,-229)}
 shrine:SetTarget(destination)
 shrine:Step(avatar,0,true);flush()
 local first=shrine.path
 check(first and (first.goal-Vector3.new(214,35,-246)).Magnitude<.01,"Mainland guide skipped the chain start")
 check(first.options.Costs and first.options.Costs.Water==math.huge,"Mainland path allows swimming")
 check(destination.position.Z==-440 and not shrine.target.encounter,"Interim route overwrote map pin or used boss radius")
 floorPart.Material=Enum.Material.Water
 shrine:Step(avatar,.2,true)
 check(shrine.visibleDots==0,"A guide marker invited walking onto water")
 floorPart.Material=nil
 shrine:Step(avatar,.4,true)
 check(shrine.visibleDots>0,"No mainland approach dots")
 avatar.Position=Vector3.new(214,35,-245)
 shrine:Step(avatar,.6,true)
 check(shrine.status=="Jump the chain" and first.destroyed and shrine.visibleDots==0,"Chain entry claimed arrival or left walking dots")
 avatar.Position=Vector3.new(250,58,-320)
 shrine:Step(avatar,.8,true)
 check(shrine.target.position==destination.position and shrine.status=="Jump the chain" and #tasks==0,"Guide sent a jumper back or pathfound over gaps")
 avatar.Position=Vector3.new(268,67,-390)
 shrine:Step(avatar,1,true);flush()
 check(shrine.path and shrine.path.goal==destination.position,"Island landing did not resume boss route")
 avatar.Position=Vector3.new(246,67,-440)
 shrine:Step(avatar,1.2,true)
 check(shrine.status=="Arrived","Final boss encounter bounds lost")
 local respawn={Position=Vector3.new(-300,36,-260),Parent={}}
 shrine:Step(respawn,1.3,true)
 check(shrine.target.position.Z==-246,"Respawn did not restore chain approach")
 respawn.Position=Vector3.new(214,35,-250)
 shrine:Step(respawn,1.4,true);flush()
 check(not shrine.path and shrine.status=="Jump the chain","Stale path overrode the chain warning")
 local survey={position=Vector3.new(292,66.4,-435),label="Astral crystal",arrivalDistance=3,shrine=stage}
 shrine:SetTarget(survey)
 respawn.Position=Vector3.new(292,68,-435)
 shrine:Step(respawn,1.5,true)
 check(shrine.status=="Arrived","Guide ignored a direct return to the crystal")
 respawn.Position=Vector3.new(292,68,-428)
 shrine:Step(respawn,1.6,true);flush()
 check(shrine.path and shrine.path.goal==survey.position and shrine.status~="Arrived","Crystal guide lost its tighter prompt radius")
 respawn.Position=Vector3.new(82,35,-323)
 shrine:Step(respawn,1.8,true);flush()
 check(shrine.path and shrine.path.goal.Z==-246,"West amphitheatre incorrectly switched to the island")
 shrine:SetTarget({position=Vector3.new(20,35,-337),label="Other boss"})
 shrine:Step(respawn,2,true);flush()
 check(shrine.path and shrine.path.goal.Z==-337,"Shrine leg leaked into another destination")
 check(shrine.path.options.Costs and shrine.path.options.Costs.Water==math.huge,"Non-shrine guide permits lethal water")
 shrine:Destroy()
end
local stable=Guide.new(nil);local r={Position=Vector3.new(0,2.5,0),Parent={}}
stable:SetTarget({position=Vector3.new(100,0,0)});stable:Step(r,0,true);flush()
stable:Step(r,4,true);check(#tasks==0,'healthy route not recalculated each throttle period')
stable:Step(r,9,true);check(#tasks==1,'old routes revalidated');flush()
r.Position=Vector3.new(0,2.5,40);stable:Step(r,12,true);check(#tasks==1 and stable.points==nil,'off-route invalidation');flush()
stable:Destroy()
local refreshing=Guide.new(nil)
r.Position=Vector3.new(0,2.5,0)
refreshing:SetTarget({position=Vector3.new(100,0,0)});refreshing:Step(r,0,true);flush()
refreshing:Step(r,4.9,true)
local firstPath=refreshing.path
check(#tasks==0 and refreshing.visibleDots>0,'Route began refresh too early')
refreshing:Step(r,5,true)
check(#tasks==1 and refreshing.path==firstPath and refreshing.visibleDots>0,'Guide did not refresh before expiry while keeping the checked trail')
refreshing:Step(r,6,true);flush()
check(firstPath.destroyed and refreshing.path~=firstPath and refreshing.visibleDots>0,'Replacing a route blanked the checked trail')
refreshing:Step(r,11,true);check(#tasks==1,'Replacement did not refresh on its own clock')
refreshing:Step(r,14.1,true)
check(refreshing.path==nil and refreshing.visibleDots==0 and refreshing.status=='Finding route','Expired path still showed markers or said to follow them')
flush();refreshing:Step(r,14.3,true)
check(refreshing.visibleDots>0 and refreshing.status=='Follow the markers','Late valid refresh did not restore the trail')
refreshing:Destroy()
local turning=Guide.new(nil)
corner={{Position=Vector3.new(0,0,0)},{Position=Vector3.new(5,0,0)},{Position=Vector3.new(20,0,0)},{Position=Vector3.new(100,0,0)}}
turning:SetTarget({position=corner[4].Position});turning:Step(r,0,true);flush()
turning:Step(r,5,true)
local oldTurn=turning.path
r.Position=Vector3.new(6,2.5,0);turning:Step(r,5.2,true)
r.Position=Vector3.new(9,2.5,0);backWall=8;turning:Step(r,5.4,true)
flush();turning:Step(r,5.6,true)
check(turning.path==oldTurn and not oldTurn.destroyed and turning.visibleDots>0,'A refresh behind the player blanked a usable route around a corner')
backWall=nil;corner=nil;turning:Destroy()
local moving=Guide.new(nil)
moving:SetTarget({position=Vector3.new(28,0,0)});moving:Step(root,0,true)
moving:SetTarget({position=Vector3.new(32,0,0)},true);flush()
check(moving.points and moving.path.goal.X==28,'Small moving target update cleared a compatible route')
moving:Step(root,.2,true);check(#tasks==0,'Moving destination bypassed the path retry limit')
check(moving.visibleDots>0,'Compatible moving route has no drawn breadcrumbs')
moving:Step(root,3,true);check(#tasks==1,'Moving destination did not retry')
check(moving.points and moving.path.goal.X==28,'Guide dropped before a replacement was ready')
flush();check(moving.path.goal.X==32,'Retry aimed at stale destination')
moving:SetTarget({position=Vector3.new(36,0,0)},true)
moving:Step(root,6,true);fail=true;flush();fail=false
check(moving.path and moving.path.goal.X==32,'Failed replacement destroyed a compatible route')
moving:SetTarget({position=Vector3.new(44,0,0)},true)
check(not moving.points,'A large move kept a stale route')
corner={{Position=Vector3.new(0,0,0)},{Position=Vector3.new(50,0,0)}}
moving:Step(root,9,true)
moving:SetTarget({position=Vector3.new(56,0,0)},true);flush()
check(not moving.points,'A large move admitted an old in-flight route')
corner=nil
moving:Step(root,12,true);flush()
check(moving.path.goal.X==56,'Guide did not recover after large target movement')
moving:SetTarget({position=Vector3.new(60,0,0),label='Mar work area'},true)
check(not moving.points,'Different destination identity kept old markers')
moving:Destroy()
local offset=Guide.new(nil)
corner={{Position=Vector3.new(0,0,0)},{Position=Vector3.new(21,0,0)}}
offset:SetTarget({position=Vector3.new(28,0,0)});offset:Step(root,0,true)
offset:SetTarget({position=Vector3.new(35,0,0)},true);flush()
check(not offset.points,'A replacement endpoint too far from live Mar was accepted')
offset:SetTarget({position=Vector3.new(28,0,0)},true);offset:Step(root,3,true);flush()
check(offset.path and offset.path.goal.X==28,'A valid offset endpoint was rejected')
offset:SetTarget({position=Vector3.new(35,0,0)},true)
check(not offset.points,'A retained endpoint too far from live Mar was left visible')
offset:Destroy()
local bend=Guide.new(nil);local bendRoot={Position=Vector3.new(0,2.5,0),Parent={}}
corner={{Position=Vector3.new(0,0,0)},{Position=Vector3.new(5,0,0)},{Position=Vector3.new(5,0,-15)}}
bend:SetTarget({position=Vector3.new(5,0,-15)});bend:Step(bendRoot,0,true);flush()
bend:Step(bendRoot,.2,true);check(bend.cursor==2,'nearby corner skipped');check(bend.dots[1].Position.X==5 and bend.dots[1].Position.Z==0,'route cut corner')
check(select(3,bend:GetStatus())=="E","Compass skipped the first checked junction")
check(bend.dots[1].CFrame.LookVector.Z<-.99,'Turn arrow continued beyond the corner')
check(bend.dots[4].Size.X==bend.dots[4].Size.Z and bend.dots[4].Size.X>=1 and bend.marks[4].left.Transparency<1,
 'Destination diamond and brackets missing')
bendRoot.Position=Vector3.new(4,2.5,0);bend:Step(bendRoot,.24,true)
check(bend.cursor==3,'Fast sprint skipped a waypoint between draws')
world.CurrentCamera.CFrame.RightVector=Vector3.new(1,0,0)
bendRoot.Position=Vector3.new(5,2.5,-3);bend:Step(bendRoot,.29,true)
check(select(4,bend:GetStatus(true))=="Go forward",'Guide pointed back to a turn already passed')
bendRoot.Position=Vector3.new(4,2.5,0);bend:Step(bendRoot,.4,true);check(bend.cursor==3,'corner fails to progress when reached');bend:Destroy()
corner=nil
local slow=Guide.new(nil);local slowRoot={Position=Vector3.new(0,2.5,0),Parent={}}
slow:SetTarget({position=Vector3.new(100,0,0)});slow:Step(slowRoot,0,true)
slow:Step(slowRoot,9,true);flush();slow:Step(slowRoot,9.2,true)
check(slow.points~=nil and #tasks==0,'slow successful computation immediately expired')
slow:Step(slowRoot,17.2,true);check(#tasks==1,'completed slow route never expires');flush();slow:Destroy()
local obstacle=Guide.new(nil)
obstacle:SetTarget({position=Vector3.new(100,0,0)});obstacle:Step(slowRoot,0,true);flush()
lowWall=true;obstacle:Step(slowRoot,.2,true)
check(obstacle.points==nil and obstacle.visibleDots==0,'trail crosses a newly streamed low wall')
lowWall=false;obstacle:Destroy()
local prefix=Guide.new(nil)
prefix:SetTarget({position=Vector3.new(100,0,0)});prefix:Step(slowRoot,0,true);flush()
prefix:Step(slowRoot,.01,true)
check(prefix.marks[2].left.Transparency==0,'Expected a clear trail before streaming in the wall')
laterWall=12;prefix:Step(slowRoot,.2,true)
check(prefix.points and prefix.visibleDots==2 and prefix.dots[3].Transparency==1,'A later obstacle hid the checked-clear path or showed a dot past it')
check(prefix.marks[2].left.Transparency==1 and prefix.marks[2].right.Transparency==1 and prefix.dots[2].Size.X<1,
 'Incomplete path claimed arrival or pointed through a barrier')
slowRoot.Position=Vector3.new(10,2.5,0);prefix:Step(slowRoot,.4,true)
check(not prefix.points and prefix.visibleDots==0,'An immediate obstacle did not invalidate the remaining path')
laterWall=nil;slowRoot.Position=Vector3.new(0,2.5,0);prefix:Destroy()
corner={{Position=Vector3.new(0,0,0)},{Position=Vector3.new(4,-2,0)},{Position=Vector3.new(100,0,0)}}
for _,case in ipairs({'flat','ramp','gap','steep','wall','fake floor'}) do
 floorCase=case
 local descent=Guide.new(nil)
 descent:SetTarget({position=Vector3.new(100,0,0)});descent:Step(slowRoot,0,true);flush()
 descent:Step(slowRoot,.2,true)
 if case=='flat' or case=='ramp' then
  check(descent.points and descent.visibleDots>0 and descent.dots[1].Position.X==4,'Walkable descent lost to the waypoint chord')
  check(math.abs(descent.dots[1].Position.Y-(case=='flat' and .45 or -.19))<.0001,'Recovered guide dot does not sit above the floor')
 else
  check(not descent.points and descent.visibleDots==0,'Floor recovery showed a route across '..case)
 end
 descent:Destroy()
end
floorCase=nil;corner=nil
local cadence=Guide.new(nil)
cadence:SetTarget({position=Vector3.new(100,0,0)});cadence:Step(slowRoot,0,true);flush()
rayCount=0;cadence:Step(slowRoot,.2,true);check(rayCount<=54,'ray work exceeds bounded two-height checks')
local filter=cadence.raycast.FilterDescendantsInstances
local previousRays=rayCount;cadence:Step(slowRoot,.25,true);check(rayCount==previousRays,'ray work escaped 150ms cadence')
normal=Vector3.new(.4,1,0).Unit;cadence:Step(slowRoot,.405,true)
check(cadence.dots[1].CFrame.UpVector:Dot(normal)>.999 and cadence.marks[1].left.CFrame.UpVector:Dot(normal)>.999
 and cadence.marks[1].right.CFrame.UpVector:Dot(normal)>.999,'Trail did not follow the floor normal')
normal=Vector3.new(0,1,0)
cadence:Step(slowRoot,.4,true);check(filter==cadence.raycast.FilterDescendantsInstances,'filter reallocated with unchanged character')
cadence:Destroy()
local crossing=true
local route=Guide.new(nil,function(ground)
 check(ground.Y==0,'PvP classifier received the dot offset instead of its support')
 return crossing and ground.X>=10
end,function(ground) return ground.X<10 or ground.X>=20 end)
local goldColor=route.dots[1].Color
route:SetTarget({position=Vector3.new(100,0,0)});route:Step(slowRoot,0,true);flush()
route:Step(slowRoot,.2,true)
check(route:HasPvPAhead() and route.dots[1].Color==goldColor and route.dots[2].Color~=goldColor,'Dangerous and safe dots did not show distinct states')
route:Step(slowRoot,.4,false)
check(not route:HasPvPAhead() and route.visibleDots==0,'A hidden guide retained its PvP warning')
crossing=false;route:Step(slowRoot,.6,true)
check(not route:HasPvPAhead() and route.dots[2].Color==goldColor,'A recycled breadcrumb retained its danger tint')
crossing=true;laterWall=9;route:Step(slowRoot,.8,true)
check(not route:HasPvPAhead() and route.visibleDots==1,'A blocked PvP dot contributed an advance warning')
laterWall=nil;route:Step(slowRoot,1,true)
check(route:HasPvPAhead(),'Clear route did not restore the PvP warning')
route:Clear()
check(not route:HasPvPAhead(),'A cleared guide retained its PvP warning')
route:SetTarget({position=Vector3.new(100,0,0)});route:Step(slowRoot,2,true);flush()
route:Step(slowRoot,2.2,true)
local dangerColor=route.dots[2].Color
route:Step(slowRoot,2.4,true,true)
check(route.marks[2].left.Color==route.marks[1].left.Color and route.marks[2].left.Color~=dangerColor
 and route.dots[2].Size.X>route.dots[2].Size.Z and route.dots[1].Size.X<route.dots[1].Size.Z,
 'Route Lights lost cyan wings or PvP lacked a distinct crossbar')
check(route.dots[1].Color~=goldColor and route.dots[2].Color==dangerColor and route.dots[4].Color==dangerColor and route:HasPvPAhead(),'Route Lights overrode the red warning or missed the safe tint')
crossing=false;route:Step(slowRoot,2.6,true,true)
check(route.dots[1].Color~=goldColor and route.dots[2].Color==goldColor and not route:HasPvPAhead(),'Route Lights painted PvP ground on a route without a warning')
route:Step(slowRoot,2.8,true,false)
check(route.dots[1].Color==goldColor,'Route Lights tint persisted after access was removed')
-- Pale sandstone at the first Academy turn, followed by dark and invisible floors.
floorPart.Color={R=200/255,G=174/255,B=132/255}
route:Step(slowRoot,3,true,false)
local bronze=route.dots[1].Color
check(bronze~=goldColor and route.dots[1].Transparency==0,'Ordinary markers washed out on pale sandstone')
crossing=true;route:Step(slowRoot,3.2,true,true)
check(route.marks[1].left.Color~=route.dots[1].Color,"Pale paving lost contrasting teal arrowheads")
check(route.dots[1].Color~=bronze and route.dots[1].Color~=goldColor and route.dots[2].Color==dangerColor,
 'Pale floor replaced the Route Lights or PvP tint')
crossing=false;floorPart.Transparency=1;route:Step(slowRoot,3.4,true,false)
check(route.dots[1].Color==goldColor,'Invisible support dictated path tint')
floorPart.Transparency=0;floorPart.Color={R=.18,G=.13,B=.1};route:Step(slowRoot,3.6,true,false)
check(route.dots[1].Color==goldColor and route.dots[1].Transparency==.22,'Dark floor retained pale-floor marker style')
local ordinaryFloor=floorPart
world.Terrain.Color={R=1,G=1,B=1};world.Terrain.Transparency=0
floorPart=world.Terrain;route:Step(slowRoot,3.8,true,false)
check(route.dots[1].Color==goldColor,'Terrain inherited tint from an unrelated part color')
floorPart=ordinaryFloor;route:Destroy()
do
 local v=Vector3.new
 local layout={MapRoads={{name="North gate",x=-330,z=-7.5},{name="West gate",x=-464,z=120,width=88}},
  Teleports={Beach=v(-268,4,276)}}
 local spawn=v(-330,3,214)
 local beach=v(-228,1.9,311)
 local avatar={Parent={},Position=spawn}
 local make=service.CreatePath
 local originalRay=world.Raycast
 local choice="radius"
 function service:CreatePath(options)
  local path=make(self,options)
  function path:ComputeAsync(a,b)
   assert(options.AgentCanJump==false and options.Costs.Water==math.huge)
   self.start=a;self.goal=b
   self.Status=(choice=="radius" and options.AgentRadius==2 and options.AgentHeight==5
    or choice=="junction" and b.X==-430 and b.Z>120 and b.Z<200) and Enum.PathStatus.Success or 0
   if choice=="stale" then avatar.Position=spawn+v(50,0,0) end
  end
  return path
 end
 local function start()
  local guide=Guide.new(nil,nil,nil,true,layout)
  guide:SetTarget({label="Collect bottle",position=beach})
  guide:Step(avatar,0,true);flush();guide:Step(avatar,.2,true)
  return guide
 end
 local n=#paths
 local compact=start()
 check(#paths==n+2 and paths[n+1].destroyed and compact.visibleDots>0 and compact.path.goal==beach,
  "Walk-only fallback failed on a tight route")
 compact:Destroy()
 -- A blocked event beyond a safe turn leaves those checked dots, without
 -- the last arrow inviting the player into the obstacle.
 corner={{Position=spawn},{Position=v(-335,0,214)},{Position=v(-340,0,214)},
  {Position=v(-345,0,214)},{Position=beach}}
 local partial=start()
 partial.path.Blocked.fn(4)
 check(partial.visibleDots==2 and partial.marks[2].left.Transparency==1 and partial.target.position==beach,
  "Blocked event dropped safe prefix or kept its outgoing arrow")
 partial:Step(avatar,.4,true)
 check(partial.visibleDots==2 and partial.marks[2].right.Transparency==1,"Blocked prefix redrew into the wall")
 partial:Step(avatar,3.3,true);flush();partial:Step(avatar,3.5,true)
 check(partial.visibleDots>2 and not partial.junction,"Full route did not resume after obstruction cleared")
 partial:Destroy();corner=nil
 choice="junction";n=#paths
 local aisle=start()
 check(aisle.path and aisle.path.goal.X==-430 and aisle.target.position==beach and #paths<=n+3,
  "Unreachable beach skipped the surveyed coastal aisle or replaced its map pin")
 check(aisle.visibleDots>0 and select(3,aisle:GetStatus())=="NW","Junction cue pointed through the south stands")
 avatar.Position=aisle.path.goal
 aisle:Step(avatar,.45,true)
 check(aisle.status~="Arrived" and aisle.visibleDots==0,"A junction was mistaken for a bottle")
 aisle:Destroy()
 avatar.Position=v(-154,3,301);choice="coast"
 local first=#paths
 local boardwalk=start()
 local status,_,heading,hint=boardwalk:GetStatus(true)
 check(#paths-first==3 and status=="Route unavailable" and not heading and hint=="Boardwalk",
  "Beach failure kept a blind bearing or omitted the next junction")
 boardwalk:Destroy();avatar.Position=spawn
 avatar.Position=spawn;choice="stale"
 local stale=start()
 check(not stale.points and stale.visibleDots==0,"Delayed fallback guided from an obsolete origin")
 stale:Destroy()
 avatar.Position=v(-330,9,238)
 choice="stairs"
 local tier={Name="ArenaTier10",Color=floorPart.Color,Transparency=0}
 local terrain="stairs"
 function world:Raycast(origin,direction,params)
  if direction.Y==-9 then
   local z=origin.Z
   local y=z>=235 and 6 or z>=228 and 3 or 0
   if terrain=="gap" and z<238 then return nil end
   if terrain=="cliff" and z<238 then y=0 end
   return {Position=v(origin.X,y,z),Normal=v(0,1,0),Instance=y~=0 and tier or floorPart,
    Material=terrain=="water" and Enum.Material.Water or Enum.Material.SmoothPlastic}
  end
  if terrain=="wall" then return {Normal=v(1,0,0)} end
 end
 local stairs=start()
 check(stairs.visibleDots>=2 and stairs.dots[1].Position.Z<238 and stairs.dots[1].Position.Y<6,
  "Guide did not step down the stands to the court")
 check(stairs.target.position==beach and stairs.status=="Follow the markers","Step route lost the final target")
 stairs:Destroy()
 for _,condition in {"wall","gap","water","cliff"} do
  terrain=condition
  local failed=start()
  local status,_,bearing,cue=failed:GetStatus(true)
  check(failed.visibleDots==0 and not bearing and cue and status=="Route unavailable",
   "Unverified or silent route across "..condition)
  failed:Destroy()
 end
 service.CreatePath=make;world.Raycast=originalRay
end
print('PASS '..count..' NavigationGuide mocked lifecycle checks; native pathfinding/streaming unverified')
'''
def run(module):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',delete=False) as f:
  f.write(setup+module+checks);p=Path(f.name)
 try:return subprocess.run(['luau',str(p)],cwd=R,capture_output=True,text=True)
 finally:p.unlink()

parser=argparse.ArgumentParser()
parser.add_argument('--negative-controls',action='store_true')
result=run(source)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
if parser.parse_args().negative_controls:
 for old,new,message in (
  ('if self.avoidWater then options.Costs={Water=math.huge} end','','Mainland path allows swimming'),
  ('if self.avoidWater then options.Costs','if self.shrine then options.Costs','Non-shrine guide permits lethal water'),
  ('route=compute(destination,2)','route=nil','Walk-only fallback failed on a tight route'),
  ('route=escapeStands(self,root.Position)','route=nil','Guide did not step down the stands to the court'),
  ('start.Y-last.Position.Y>3.2','false','Unverified or silent route across cliff'),
  ('if index>self.cursor and index<=#self.points','if false and index<=#self.points','Blocked event dropped safe prefix or kept its outgoing arrow'),
  ('if hit and hit.Material==Enum.Material.Water then return nil end','','A guide marker invited walking onto water'),
  ('if leg=="chain" then','if false then','Chain entry claimed arrival or left walking dots'),
  ('if pos.Y>=route.center.Y and','if false and','Island landing did not resume boss route'),
  ('self.dots[i].Position-self.root.Position','self.target.position-self.root.Position','Guide pointed at destination instead of next marker'),
  ('right.Z*d.X-right.X*d.Z','right.X*d.Z-right.Z*d.X','Camera turn did not update cue'),
  ('and now-self.pathAt<MAX_AGE-RETRY then return end','then return end',
   'Guide did not refresh before expiry while keeping the checked trail'),
  ('self:_dropPath(true);self.path=path','self:_dropPath();self.path=path',
   'Replacing a route blanked the checked trail'),
  ('or offRoute then self:_dropPath();self.status="Finding route"','or offRoute then self:_dropPath()',
   'Expired path still showed markers or said to follow them'),
  ('if length<.1 or not checkedGround(self.raycast,from,from+delta.Unit*math.min(SPACING,length)) then',
   'if false then','A refresh behind the player blanked a usable route around a corner'),
  ('if root.Parent and hasArrived(self.target,root.Position) then',
   'if false then','Late route completion overrode arrival'),
  ('if root.Parent and hasArrived(self.target,root.Position) then',
   'if root.Parent and self.distance<=self.target.arrivalDistance then','Late computation used distance from the previous step'),
  ('if hasArrived(self.target,root.Position,delta,self.distance) then','if self.distance<=ARRIVAL_DISTANCE then',
   'The guide kept routing inside portal prompt range'),
  ('if root.Parent and hasArrived(self.target,root.Position) then',
   'if root.Parent and (self.target.position-root.Position).Magnitude<=ARRIVAL_DISTANCE then',
   'Late path installed inside portal prompt range'),
  ('local bounds=target.encounter','local bounds=nil',
   'Boss guide kept routing 16 studs inside the encounter'),
  ('math.abs(position.Y-bounds.floor)<=bounds.height','math.abs(delta.Y)<=bounds.height',
   'Boss guide arrived above the encounter'),
  ('if root.Parent and hasArrived(self.target,root.Position) then',
   'if root.Parent and (self.target.encounter==nil and hasArrived(self.target,root.Position)) then',
   'Late boss route installed after encounter entry'),
  ('if self.status~="Arrived" then self.status="Finding route" end',
   'self.status="Finding route"','A blocked retained route dismissed arrival'),
  ('if self.status=="Arrived" then','if false then',
   'Leaving the arrival radius kept stale instructions during retry'),
  ('if keepThrottle and valid and self.target and self.target.label==label then','if false then','Small moving target update cleared a compatible route'),
  ('if self.points and ((self.pathGoal-target.position).Magnitude>MAX_TARGET_DRIFT\n   or (self.points[#self.points].Position-target.position).Magnitude>MAX_TARGET_DRIFT) then','if false then','A large move kept a stale route'),
  ('and (self.target.position-destination).Magnitude<=MAX_TARGET_DRIFT','','A large move admitted an old in-flight route'),
  ('or (not via and (points[#points].Position-self.target.position).Magnitude>MAX_TARGET_DRIFT) then','then','A replacement endpoint too far from live Mar was accepted'),
  ('or (self.points[#self.points].Position-target.position).Magnitude>MAX_TARGET_DRIFT) then',') then','A retained endpoint too far from live Mar was left visible'),
  ('if count>0 then break end','', 'A later obstacle hid the checked-clear path or showed a dot past it'),
  ('local recovered=lowHit and floorClearance(raycast,from,point,lowHit,previousGround)','local recovered=nil','Walkable descent lost to the waypoint chord'),
  ('or not mildDescent(start.Position,middle.Position)\n  or not mildDescent(middle.Position,finish.Position)','', 'Floor recovery showed a route across steep'),
  ('if Workspace:Raycast(start.Position+LOW_RAY,delta,raycast)\n  or Workspace:Raycast(start.Position+HIGH_RAY,delta,raycast) then return end','', 'Floor recovery showed a route across wall'),
  ('self:_trim(0);self.pvpAhead=false','self:_trim(0)','A hidden guide retained its PvP warning'),
  ('local delta=nextPoint and nextPoint-pos or pos-previous','local delta=pos-previous','Turn arrow continued beyond the corner'),
  ('mark.normal=ground.Normal','mark.normal=Vector3.new(0,1,0)','Trail did not follow the floor normal'),
  ('local terminal=i==count and index>#points','local terminal=false and index>#points','Destination diamond and brackets missing'),
  ('if not arrow and not terminal then','if not arrow and not terminal and not mark.left then','Incomplete path claimed arrival or pointed through a barrier'),
  ('local tint=routeLights and ROUTE_LIGHTS_COLOR or mark.color','local tint=mark.color','Route Lights lost cyan wings or PvP lacked a distinct crossbar'),
  ('self.cursor=advanceCursor(self.points,self.cursor,root.Position)','','Fast sprint skipped a waypoint between draws'),
  ('if self.marks[i].waypoint<self.cursor then continue end','','Guide pointed back to a turn already passed'),
  ('brightness>=.60 and BRONZE_COLOR or ROUTE_COLOR','ROUTE_COLOR','Ordinary markers washed out on pale sandstone'),
  ('if pvp then color=PVP_COLOR','if pvp then color=ROUTE_COLOR','Dangerous and safe dots did not show distinct states'),
  (' and self.allowsRouteLights(ground.Position)','', 'Route Lights painted PvP ground on a route without a warning'),
  ('elseif routeLights and self.allowsRouteLights', 'elseif self.allowsRouteLights', 'Dangerous and safe dots did not show distinct states'),
  ('if pvp then color=PVP_COLOR\n  elseif routeLights and self.allowsRouteLights and self.allowsRouteLights(ground.Position) then color=ROUTE_LIGHTS_COLOR',
   'if routeLights and self.allowsRouteLights and self.allowsRouteLights(ground.Position) then color=ROUTE_LIGHTS_COLOR elseif pvp then color=PVP_COLOR',
   'Route Lights overrode the red warning or missed the safe tint'),
  ('self.isPvP(ground.Position)==true','self.isPvP(ground.Position+Vector3.new(0,.45,0))==true','PvP classifier received the dot offset instead of its support'),
 ):
  assert source.count(old)==1,old
  result=run(source.replace(old,new))
  assert result.returncode and message in result.stderr,result.stdout+result.stderr
  print('PASS negative control:',message)
