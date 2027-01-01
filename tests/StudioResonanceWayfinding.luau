-- Run in the Server DataModel of the unpublished Hall draft during Play.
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
 assert(hit and hit.Instance.Name==name and math.abs(hit.Position.Y)<.01,"Missing or uneven walking surface")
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
local geometry=world.Hall:FindFirstChild("HallShell") or world.Hall
assert(geometry.ArenaFloor.Size==Vector3.new(layout.Hall.width,3,layout.Hall.depth), "Hall floor dimensions drifted from the layout")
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
local marquee=assert(world.Hall:FindFirstChild("ApronEntrySign"),"Missing directions in the Hall arrival view")
assert(not marquee.CanCollide and not marquee.CanQuery and not marquee.CastShadow, "Hall arrival marquee gained physical flags or casts a shadow")
assert(marquee.Position.X+marquee.Size.X/2<=-4,"Entry sign obstructs the center duel sightline")
local eye=entry+Vector3.yAxis*2
assert(prompt.Parent.Position.Z>entry.Z and marquee.Position.Z<entry.Z and not cast(eye,marquee.Position-eye),
 "Mixing desk marquee is obstructed from the arrival apron")
local marqueeGui=marquee:FindFirstChild("ArrivalFace")
assert(marqueeGui and marqueeGui.Face==Enum.NormalId.Back,"Mixing desk marquee faces away from arriving players")
local directionLines={}
for _,label in ipairs(marqueeGui:GetChildren()) do directionLines[label.Text]=true end
assert(directionLines["RESONANCE HALL"] and directionLines["PvP PAST CYAN LINE"] and prompt.ObjectText=="TRAINING LANDING",
 "Arrival directions do not match the local training portal")
assert(not world.Hall:FindFirstChild("TrainingPortalField"), "Hall return camera still looks through a portal pane")
local headerWaves=0
for _,part in ipairs(world.Hall:GetChildren()) do
 if part.Name=="TrainingPortalWave" then
  assert(part.Position.Y-part.Size.Y/2>=13,"A Hall waveform bar still blocks the portal opening")
  headerWaves+=1
 end
end
assert(headerWaves==7 and world.TrainingPreview:FindFirstChild("ArenaPortalField"), "Portal art changed outside the Hall header")


local spawn=assert(world.Hall:FindFirstChild("ProtectedHallSpawn"))
assert(layout.IsSafeApron(spawn.Position))
local laneX,turnZ=layout.Hall.width/2-30,layout.HallEntry.z
local markedRoutes=0
local lineCount=0
for _,part in world.Hall:GetChildren() do
 if part.Name=="TrainingLane" or part.Name=="TrainingTurn" then
  lineCount+=1
  assert(not part.CanQuery and not part.CanCollide and part.Material~=Enum.Material.Neon,
   "Training line looks like the safe apron or alters combat geometry")
 end
end
assert(lineCount==4,"Missing the continuous training route")
for _,side in ipairs({-1,1}) do
 local start=Vector3.new(side*laneX,3.5,-turnZ)
 local corner=Vector3.new(side*laneX,3.5,turnZ)
 local portalApproach=Vector3.new(side*2,3.5,turnZ)
 for _,leg in ipairs({{start,corner},{corner,portalApproach}}) do
  assert(not cast(leg[1],leg[2]-leg[1]),"Training route is obstructed")
  for sample=0,16 do floorAt(leg[1]:Lerp(leg[2],sample/16),"ArenaFloor") end
  markedRoutes+=1
 end
end
local speed=humanoid.WalkSpeed
local jumping=humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
humanoid.WalkSpeed=16
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
local travelOwner=root:GetNetworkOwner()
root:SetNetworkOwner(nil)
local before=character:GetPivot()
character:PivotTo(CFrame.new(18,3.5,turnZ-27))
root.AssemblyLinearVelocity=Vector3.zero
humanoid:MoveTo(root.Position)
task.wait(.2)
local trainingWalkStarted=os.clock()
for _,waypoint in ipairs({Vector3.new(18,3.5,turnZ),Vector3.new(0,3.5,turnZ)}) do
 humanoid:MoveTo(waypoint)
 local deadline=os.clock()+6
 repeat task.wait(.05) until (root.Position-waypoint).Magnitude<2 or os.clock()>=deadline
 assert((root.Position-waypoint).Magnitude<2,"Humanoid left the signed training route")
end
assert(layout.IsSafeApron(root.Position) and (root.Position-prompt.Parent.Position).Magnitude<prompt.MaxActivationDistance,
 "Signed route did not reach the protected portal")
local trainingWalkSeconds=os.clock()-trainingWalkStarted
character:PivotTo(before)
root:SetNetworkOwner(travelOwner)
humanoid.WalkSpeed=speed
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,jumping)
return {parts=parts,solid=solid,markedSpawns=1,markedRouteLegs=markedRoutes,trainingWalkSeconds=trainingWalkSeconds}
