-- Run in the Server DataModel of the local Resonance Arena place during Play.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0, "Use Studio in a disposable local Hall rehearsal")
local world=workspace:FindFirstChild("ScreamSimulatorWorld") or workspace:WaitForChild("ResonanceArena",5)
assert(world and world.Hall and world.TrainingPreview, "Standalone Hall or training preview is missing")
local player=assert(game.Players:GetPlayers()[1], "Start a local rehearsal with a player")
local character=assert(player.Character, "The rehearsal player has no spawned character")
local humanoid=assert(character:FindFirstChildOfClass("Humanoid"))
local root=character:WaitForChild("HumanoidRootPart",5)
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={world}
ray.RespectCanCollide=true
local function cast(origin,direction)
 return workspace:Raycast(origin,direction,ray)
end
local function floorAt(point,name)
 local hit=cast(point+Vector3.yAxis*10,Vector3.new(0,-25,0))
 assert(hit and hit.Instance.Name==name and math.abs(hit.Position.Y)<.01,"Missing or uneven walking surface at "..tostring(point).." expected "..name.." got "..(hit and hit.Instance.Name or "nil"))
end
local parts,solid=0,0
for _,item in ipairs(world:GetDescendants()) do
 if item:IsA("BasePart") then
  parts+=1
  if item.CanCollide then solid+=1 end
  assert(item.Anchored and not item.CanTouch and item.CanCollide==item.CanQuery,"Unexpected contact/query flags")
 end
end
local layout=require(game.ReplicatedStorage.Shared.ResonanceLayout)
assert(parts<=560 and solid<=65,"The draft exceeded its simple geometry budget")
local west,east=world.Hall.WestGallery,world.Hall.EastGallery
local function inside(part,point)
 local localPoint=part.CFrame:PointToObjectSpace(point):Abs()
 local half=part.Size/2
 return localPoint.X<=half.X and localPoint.Y<=half.Y and localPoint.Z<=half.Z
end
local counts={}
for _,item in west:GetChildren() do
 counts[item.Name]=(counts[item.Name] or 0)+1
 assert(not item.CanCollide and not item.CanQuery and not item.CanTouch, "Gallery decoration gained physical flags")
 if item.Name=="HarpString" then
  local offset=Vector3.yAxis*item.Size.Y/2
  assert(inside(west.GalleryCap,item.Position-offset),"String missed canopy")
  local connected=false
  for _,chord in west:GetChildren() do
   if chord.Name=="HarpChord" and inside(chord,item.Position+offset) then connected=true end
  end
  assert(connected,"String missed chord")
 end
 if item.Name=="EaveStrut" or item.Name=="HarpChord" then
  local start=item.Position-item.CFrame.LookVector*item.Size.Z/2
  local finish=item.Position+item.CFrame.LookVector*item.Size.Z/2
  assert(math.max(start.X,finish.X)<-layout.Hall.width/2,"West frame entered the arena")
  assert(math.max(math.abs(start.Z-west.GalleryCap.Position.Z),math.abs(finish.Z-west.GalleryCap.Position.Z))<141,"West frame escaped the canopy")
  if item.Name=="EaveStrut" then
   assert(math.abs(start.Y-33)<.01 and finish.Y>=47 and finish.Y<=51,"Detached west eave")
  else
   assert(start.Y>=47 and start.Y<=51 and finish.Y>=76,"Detached harp frame")
  end
 end
end
assert(counts.GalleryCap==1 and counts.GalleryPier==3 and counts.GalleryTier==3 and counts.GalleryAisle==2, "West gallery lost its cap, piers, tiers, or aisles")
assert(counts.EaveStrut==6 and counts.HarpChord==4 and counts.HarpString==6,"Incomplete west rig")
assert(not east:FindFirstChild("GalleryCap"),"EastGallery retained a slab below the folded shell")
local panels,ribs,stanchions={},0,{}
local ledger=east.AcousticLedger
local function aboveGallery(part)
 return part.Position.X>layout.Hall.width/2 and part.Position.X<layout.Hall.width/2+48
  and math.abs(part.Position.Z-ledger.Position.Z)+part.Size.Z/2<=ledger.Size.Z/2
end
local function panelEnd(part,side)
 -- The pitched sheets overlap by one stud at the fold.
 return part.Position+part.CFrame.LookVector*side*(part.Size.Z-1)/2
end
for _,part in ipairs(east:GetChildren()) do
 if part.Name=="AcousticPanel" then
  table.insert(panels,part)
  assert(part.Position.X-part.Size.X/2>layout.Hall.width/2
   and part.Position.X+part.Size.X/2<layout.Hall.width/2+48,"Shell pitch escaped the gallery")
  assert(panelEnd(part,-1).Z>-layout.Hall.depth/2+100
   and panelEnd(part,1).Z<layout.Apron.startZ,"Shell encroached on stage or portal")
 elseif part.Name=="AcousticRib" then
  ribs+=1
  assert(aboveGallery(part) and part.Position.Y>ledger.Position.Y,"Folded rib escaped the gallery")
 elseif part.Name=="AcousticStanchion" then
  table.insert(stanchions,part)
  local aligned=false
  for _,pier in ipairs(east:GetChildren()) do
   if pier.Name=="GalleryPier" and math.abs(pier.Position.X-part.Position.X)<.01
    and math.abs(pier.Position.Z-part.Position.Z)<.01 then
    aligned=math.abs(pier.Position.Y+pier.Size.Y/2-(part.Position.Y-part.Size.Y/2))<.01
   end
  end
  assert(aligned,"A canopy stanchion lost its original pier")
 end
end
assert(#panels==2 and ribs==6 and #stanchions==3 and #east:GetChildren()==22,"Acoustic shell exceeded its compact structure")
table.sort(panels,function(a,b)return a.Position.Z<b.Position.Z end)
assert((panelEnd(panels[1],1)-panelEnd(panels[2],-1)).Magnitude<.01,"Acoustic shell opened at the fold")
assert(panels[1].CFrame.LookVector.Y>.10 and panels[2].CFrame.LookVector.Y<-.24
 and panels[1].Size.Z>2*panels[2].Size.Z,"East roof lost its asymmetric skyline")
for _,stanchion in ipairs(stanchions) do
 local point=stanchion.Position
 local onNorthPitch=point.Z<=panelEnd(panels[1],1).Z
 local panel=panels[onNorthPitch and 1 or 2]
 local along=panel.CFrame.LookVector
 local surface=panel.Position.Y+(point.Z-panel.Position.Z)*along.Y/along.Z
 local top=point.Y+stanchion.Size.Y/2
 assert(point.Z>=panelEnd(panel,-1).Z and point.Z<=panelEnd(panel,1).Z
  and math.abs(point.X-panel.Position.X)<panel.Size.X/2
  and surface-top>=0 and surface-top<=1.5,"Acoustic roof detached from a pier and rib")
end
local geometry=world.Hall:FindFirstChild("HallShell") or world.Hall
assert(geometry.ArenaFloor.Size==Vector3.new(layout.Hall.width,3,layout.Hall.depth), "Hall floor dimensions drifted from the layout")
assert(world.Hall.ProtectedHallSpawn and layout.IsSafeApron(world.Hall.ProtectedHallSpawn.Position), "Hall spawn is outside the protected apron")
local apron=geometry.TrainingPortalDeck
local threshold=geometry.SafeApronThreshold
assert(math.abs(apron.Position.Z-apron.Size.Z/2-layout.Apron.startZ)<.01 and apron.Size.X==layout.Apron.halfWidth*2, "Apron deck no longer matches the protected footprint")
assert(math.abs(threshold.Position.Z-threshold.Size.Z/2-layout.Apron.startZ)<.01 and threshold.Size.X==apron.Size.X, "Apron threshold shifted or no longer spans the deck")
local edges=0
for _,part in ipairs(geometry:GetChildren()) do
 if part.Name=="SafeApronEdge" then
  assert(math.abs(math.abs(part.Position.X)+part.Size.X/2-layout.Apron.halfWidth)<.01, "Apron edge no longer marks the protected boundary")
  assert(not part.CanCollide and not part.CanQuery and not part.CastShadow, "Apron edge gained physical flags or casts a shadow")
  edges+=1
 end
end
assert(edges==2 and not threshold.CanCollide and not threshold.CanQuery, "Apron threshold is physical or an edge is missing")
local prompt=assert(world.Hall:FindFirstChild("TrainingPortal",true))
local entry=Vector3.new(layout.HallEntry.x,3.8,layout.HallEntry.z)
assert((entry-prompt.Parent.Position).Magnitude<prompt.MaxActivationDistance and layout.IsSafeApron(entry), "Portal is out of reach from the protected Hall entry")
floorAt(entry,"ArenaFloor")

local cover=cast(Vector3.new(0,3.5,-25),Vector3.new(0,0,50))
assert(cover and cover.Instance.Name=="MixingDesk","Central obstacle does not block chest-height line of sight")
for _,side in ipairs({-1,1}) do
 assert(not cast(Vector3.new(side*18,3.5,-24),Vector3.new(0,0,48)),"Central flank obstructed")
end
for _,bay in ipairs(layout.Bays) do
 floorAt(Vector3.new(bay.x+18,3.5,bay.z),"ArenaFloor")
end
local rally=assert(world.Hall:FindFirstChild("PulseRally"),"Missing first combat meeting point")
local center=rally.RallyRim.Position
assert(center.Z<layout.Apron.startZ and not layout.IsSafeApron(center),"Rally encroaches on protected spawn")
for _,side in {-1,1} do
 local duelPoint=center+Vector3.new(side*10,3.5,0)
 floorAt(duelPoint,"ArenaFloor")
 assert(not cast(duelPoint,Vector3.new(-side*20,0,0)),"The opening duel line is obstructed")
end
for _,item in rally:GetDescendants() do
 if item:IsA("BasePart") then
  assert(not item.CanCollide and not item.CanTouch and not item.CanQuery,"A rally decoration intercepts movement or beams")
 end
end
local mounts={}
for _,item in world.Hall.EntranceLighting:GetChildren() do
 assert(item.Anchored and not item.CanCollide and not item.CanQuery and not item.CanTouch,
  "Entrance lighting changed a combat or movement contact")
 if item.Name=="MountShoe" then
  local hit=cast(item.Position+Vector3.yAxis,Vector3.new(0,-4,0))
  assert(hit and hit.Instance.Name=="SpeakerCover" and math.abs(hit.Position.Y-(item.Position.Y-item.Size.Y/2))<.03,
   "A lighting mast is no longer seated on its cabinet")
  assert(hit.Position.Z<center.Z,"A lighting mast moved ahead of the rally point on approach")
  mounts[math.sign(hit.Position.X)]=true
 end
end
assert(mounts[-1] and mounts[1],"Entrance lights must frame both sides of the rally")
local halfWidth,halfDepth=layout.Hall.width/2,layout.Hall.depth/2
for _,side in ipairs({-1,1}) do
 floorAt(Vector3.new(side*(halfWidth-12),3.5,0),"ArenaFloor")
 floorAt(Vector3.new(0,3.5,side*(halfDepth-12)),"ArenaFloor")
end
floorAt(Vector3.new(layout.PracticeEntry.x,3.5,layout.PracticeEntry.z),"TrainingDeck")
local limit=54.75
local exits={}
local exposed=Vector3.new(entry.X,3.5,layout.Apron.startZ-9)
assert(not layout.IsSafeApron(exposed), "Exposed duel position is inside the protected apron")
for _,side in ipairs({-1,1}) do
 local pocket=Vector3.new(side*28,3.5,halfDepth-47)
 local rayStart=pocket-Vector3.zAxis*21
 local shelter=cast(rayStart,pocket-rayStart)
 assert(shelter and shelter.Instance.Name=="SpeakerCover","Arrival retreat pocket lacks cover")
 for _,leg in ipairs({{entry,exposed},{exposed,pocket},{pocket,exposed},{exposed,entry}}) do
  local offset=leg[2]-leg[1]
  for _,margin in ipairs({-2,0,2}) do
   local pad=offset.Unit:Cross(Vector3.yAxis)*margin
   assert(not cast(leg[1]+pad,offset),"An apron/cover route is obstructed")
   for step=0,4 do floorAt(leg[1]+pad+offset*(step/4),"ArenaFloor") end
  end
  exits[#exits+1]=leg
 end
end
-- Each movement leg is independent; no jump or teleport through its corridor.
local before=character:GetPivot()
local originalOwner=root:GetNetworkOwner()
root:SetNetworkOwner(nil)
local walkSpeed=humanoid.WalkSpeed
local previousJump=humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
humanoid.WalkSpeed=16
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
for i,exit in ipairs(exits) do
 character:PivotTo(CFrame.new(exit[1]))
 root.AssemblyLinearVelocity=Vector3.zero
 task.wait(.15)
 humanoid:MoveTo(exit[2])
 local deadline=os.clock()+5
 repeat task.wait(.05) until (root.Position-exit[2]).Magnitude<2 or os.clock()>=deadline
 assert((root.Position-exit[2]).Magnitude<2,"Humanoid failed to walk spawn exit "..i)
end
humanoid.WalkSpeed=walkSpeed
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,previousJump)
local practice=layout.Practice
local rails={
 {28,248,45,248}, {29,248,45,248}, {31,248,45,248}, {32,248,45,248},
 {-29,248,-45,248}, {20,230,20,215}, {20,265,20,282}, {29,265,44,281},
}
local checked=0
local failed
for i,leg in ipairs(rails) do
 local x,z,targetX,targetZ=table.unpack(leg)
 z+=practice.z-248;targetZ+=practice.z-248
 character:PivotTo(CFrame.new(x,3.8,z))
 root.AssemblyLinearVelocity=Vector3.zero
 humanoid:MoveTo(root.Position)
 task.wait(.3)
 local settled=os.clock()+.7
 repeat task.wait() until humanoid.FloorMaterial~=Enum.Material.Air or os.clock()>=settled
 local origin=root.Position
 humanoid:MoveTo(Vector3.new(targetX,origin.Y,targetZ))
 humanoid.Jump=true
 local deadline=os.clock()+1.4
 local jumped=false
 repeat
  task.wait()
  local position=root.Position
  jumped=jumped or position.Y>origin.Y+3
  if not layout.Contains(practice,position) or position.Y<0 then
   failed="Jump bypassed practice rail on leg "..i.." at "..tostring(position)
   break
  end
 until os.clock()>=deadline
 if failed then break end
 if not jumped then failed="No jump occurred on practice leg "..i;break end
 checked+=1
end
humanoid:MoveTo(root.Position)
character:PivotTo(before)
root.AssemblyLinearVelocity=Vector3.zero
root:SetNetworkOwner(originalOwner)
assert(not failed,failed)
return {parts=parts,solid=solid,walked=#exits,railJumps=checked,normalRange=limit}
