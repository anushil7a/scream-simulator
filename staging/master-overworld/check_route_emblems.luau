-- Disposable local Studio server, once the Nexus and travel bindings load.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.GameId==0 and game.PlaceId==0)
local world = workspace.ScreamSimulatorWorld
local nexus = world.MasterOverworld.NexusCity
local landing = assert(nexus:FindFirstChild("TempoLanding"), "Missing Academy crossing")
local base = landing.Rim
local spine, bridge = world.AcademySpine, world.AcademyAmphitheatre
local radius = base.Size.Z / 2
assert(base.Shape == Enum.PartType.Cylinder and math.abs(base.CFrame.RightVector.Y) > .999)
for _, road in {spine, bridge} do
	local endX = if road == spine then road.Position.X + road.Size.X/2 else road.Position.X - road.Size.Z/2
	local half = if road == spine then road.Size.Z/2 else road.Size.X/2
	local gap = base.Position.Y + base.Size.X/2 - road.Position.Y - road.Size.Y/2
	assert(gap > .045 and gap < .3, "Landing is buried or raised above the road")
	for _, side in {-1,1} do
		local corner = Vector3.new(endX,base.Position.Y,road.Position.Z + side*half)
		assert((corner - base.Position).Magnitude < radius, "Exposed corner at the Academy crossing")
	end
end
for _, part in landing:GetChildren() do
	assert(part.Anchored and not part.CanTouch and not part.CanQuery and not part.CanCollide and not part.CastShadow)
end
local total = {training=0, hall_portal=0}
local fork = {}
for _, stone in nexus:GetChildren() do
	local id = stone.Name:match("^Inlay_(.+)$")
	if not id then continue end
	total[id] += 1
	assert(stone.Anchored and not stone.CanCollide and not stone.CanQuery and not stone.CanTouch)
	assert(stone.Position.Z<-245 and -stone.CFrame.LookVector.Y>.999)
	local face = stone.RouteEnamel
	assert(face.Face==Enum.NormalId.Back and not face.Active and not face.AlwaysOnTop)
	local art = face["Route_"..id]
	assert(art:FindFirstChild(id=="training" and "Thumb" or "Arch4"))
	local turns = 0
	for _,stroke in face:GetChildren() do
		if stroke.Name~="Turn" then continue end
		turns += 1
		assert((stroke.Position.X.Offset>face.CanvasSize.X/2)==(id=="hall_portal"))
	end
	if turns>0 then
		assert(turns==2 and not fork[id] and stone.CFrame.UpVector.Z<-.999)
		fork[id] = stone.Position.X-world.AcademySpine.Position.X
	end
end
assert(total.training==5 and fork.training<0)
if world:FindFirstChild("HallGateway") then
	assert(total.hall_portal==2 and fork.hall_portal>0)
else
	assert(total.hall_portal==0)
end
return total
