-- Server-side inspection after the disposable Overworld finishes construction.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0,"Run in the disposable Overworld rehearsal")
assert(workspace:GetAttribute("LocalSustainedPrototype")==true,"Local rehearsal flag missing")
local world=workspace.ScreamSimulatorWorld
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local checked,seated,minY,near=0,0,math.huge,math.huge
local v=Vector3.new
local home=layout.BossHomes.ignis
local function checkShoulder(id)
 local skyline=world.OverworldSkyline
 local base=skyline["VolcanicRidge"..id]
 local model=world.MasterOverworld["Cinder shoulder "..id]
 local facets=model:GetChildren()
 local trim=world.Map10Finishing.Landmark
 local long="LandmarkBasalt"..id.."Long"
 table.insert(facets,skyline:FindFirstChild(long) or trim[long])
 table.insert(facets,trim["LandmarkBasalt"..id.."Cut"])
 assert(base.Anchored and base.CanCollide and #facets==16,"Lost cover or chipped faces")
 local seatedVertices={}
 local bridges={}
 for _,part in facets do
  checked+=1
  assert(part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch,
   "Decorative cliff changed movement or ray tests")
  local half=part.Size/2
  local root=base.Size/2
  local foot=math.huge
  local corners={}
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   if part:IsA("WedgePart") and y==1 and z==-1 then continue end
   local corner=part.CFrame*v(x*half.X,y*half.Y,z*half.Z)
   table.insert(corners,corner)
   local p=base.CFrame:PointToObjectSpace(corner)
   minY=math.min(minY,corner.Y)
   local dist=math.sqrt((corner.X-home.x)^2+(corner.Z-home.z)^2)
   near=math.min(near,dist)
   local edge=math.max(math.abs(p.X)-root.X,math.abs(p.Z)-root.Z)
   foot=math.min(foot,math.max(edge,math.abs(p.Y)-root.Y))
   assert(edge<2.8 and p.Y-root.Y<9.4,"Decorative rock left its host")
   assert(corner.Y>home.y+12 and dist>50,"Low relief or encroachment into Ignis arena")
  end end end
  if foot<.01 then
   seated+=1
   for _,pt in corners do table.insert(seatedVertices,pt) end
  else
   assert(part.Name=="Crown","Loose flank or ember seam")
   table.insert(bridges,corners)
  end
 end
 -- The two central half-facets meet the seated flanks along their ridge.
 for _,bridge in bridges do
  local joined=0
  for _,point in bridge do
   for _,solid in seatedVertices do
    if (point-solid).Magnitude<=.51 then joined+=1;break end
   end
  end
  assert(joined>=2,"Floating cap half")
 end
end
for _,id in {0,1,2,3,6,7,8,9} do checkShoulder(id) end
return {facets=checked,direct=seated,lowest=minY,nearestCorner=near}
