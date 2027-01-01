-- Solo Overworld Server. Sample once per build, at the same horizontal origin and spacing.
-- Count walkable top faces connected to spawn. The optional jump route
-- requires separate confirmation with StudioChainTraversal on this build.
-- Ignore underpasses, vertical clearance and diagonal paths. Walking speed 16.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and workspace:GetAttribute("LocalSustainedPrototype")==true)
assert(game.GameId==0 and game.PlaceId==0 and game:GetService("RunService"):IsServer())
local world=workspace.ScreamSimulatorWorld
assert(world:FindFirstChild("MasterOverworld"))
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local p=RaycastParams.new()
p.FilterType=Enum.RaycastFilterType.Include
p.FilterDescendantsInstances={world,workspace.Terrain}
p.RespectCanCollide=true
p.IgnoreWater=true
local step=4
local width=321
local heights={}
local count,best,start=0,1e9,0
for j=0,339 do
 local z=-638+j*step
 for i=0,319 do
  local x=-638+i*step
  local hit=workspace:Raycast(Vector3.new(x,250,z),Vector3.new(0,-252,0),p)
  if hit and hit.Normal.Y>=.7 and hit.Position.Y>=-.5 then
   local k=i+width*j
   heights[k]=hit.Position.Y
   local d=(Vector3.new(x,hit.Position.Y+4,z)-layout.Spawn).Magnitude
   if d<best then best,start=d,k end
   count+=1
  end
 end
 if j%20==0 then task.wait() end
end
local queue={start}
local seen={[start]=0}
local n=1
local dirs={1,-1,width,-width}
while n<=#queue do
 local k=queue[n];n+=1
 for _,d in dirs do
  local other=k+d
  if not seen[other] and heights[other] and math.abs(heights[other]-heights[k])<=4 then
   seen[other]=seen[k]+step
   table.insert(queue,other)
  end
 end
end
local out={walkingArea=#queue*step*step,upperArea=count*step*step,seedDistance=best,step=step}
-- Count the isolated boss island only when the approach is connected and
-- the actual pads have samples. Flood from the landing without double
-- counting any existing sample. Keep walk-only distances independent.
local crossing=world.MasterOverworld:FindFirstChild("Astral Chains")
local included=table.clone(seen)
if crossing then
 local extra={}
 for i=0,15 do
  local pad=crossing["Beat"..i]
  local countOnPad=0
  local ix,iz=math.round((pad.Position.X+638)/step),math.round((pad.Position.Z+638)/step)
  for x=ix-2,ix+2 do
   for z=iz-2,iz+2 do
    local k=x+z*width
    if heights[k] then
     local point=Vector3.new(x*step-638,heights[k],z*step-638)
     local localPoint=pad.CFrame:PointToObjectSpace(point)
     if math.abs(localPoint.X)<=pad.Size.X/2+.01 and math.abs(localPoint.Z)<=pad.Size.Z/2+.01
       and math.abs(localPoint.Y-pad.Size.Y/2)<.03 then
      countOnPad+=1
      if not included[k] then included[k]=true;table.insert(extra,k) end
     end
    end
   end
  end
  assert(countOnPad>0,"Grid missed link "..i)
 end
 local index=1
 while index<=#extra do
  local k=extra[index]
  for _,d in dirs do
   local other=k+d
   if not included[other] and heights[other] and math.abs(heights[other]-heights[k])<=4 then
    included[other]=true
    table.insert(extra,other)
   end
  end
  index+=1
 end
 out.chainAndIslandArea=#extra*step*step
end
out.connectedArea=out.walkingArea+(out.chainAndIslandArea or 0)
local function measure(name,x,z)
 local ds,route=1e9,nil
 for k,path in seen do
  local d=Vector2.new((k%width)*step-638-x,math.floor(k/width)*step-638-z).Magnitude
  if d<ds then ds,route=d,path end
 end
 out[name]={math.round(ds*10)/10,route,route/16}
end
for _,boss in require(game.ReplicatedStorage.Shared.BossCatalog).Entries do
 if crossing and boss.id=="conductor" then
  measure("chainStart",layout.ShrineStart.X,layout.ShrineStart.Z)
  assert(out.chainStart[1]<4 and included[math.round((boss.x+638)/step)+math.round((boss.z+638)/step)*width])
 else
  measure(boss.id,boss.x,boss.z)
 end
end
measure("Arena",layout.MasterArenaCenter.X,layout.MasterArenaCenter.Z)
measure("Cafe",layout.CafePickup.X,layout.CafePickup.Z)
measure("Pier",layout.DeliveryStops[3].position.X,layout.DeliveryStops[3].position.Z)
return game:GetService("HttpService"):JSONEncode(out)
