-- Run on the server of a disposable Master Overworld Studio place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)
local world = workspace:WaitForChild("ScreamSimulatorWorld")
local sign=assert(world:FindFirstChild("EastShrineMarquee",true))
assert(sign.CFrame.LookVector.X>.99 and not sign.CanCollide and not sign.CanQuery)
for _,side in {-1,1} do
	local cap=assert(world:FindFirstChild("EastPortalCapital"..side,true))
	local offset=cap.CFrame:PointToObjectSpace(sign.Position)
	local face=cap.Size.Z/2
	assert(math.abs(offset.X)<(sign.Size.X+cap.Size.X)/2 and math.abs(offset.Y)+sign.Size.Y/2<=cap.Size.Y/2
		and offset.Z-sign.Size.Z/2<face and offset.Z+sign.Size.Z/2>face,
		"Shrine sign lost its mounting or faces into the capital")
end
local region = world.MasterOverworld["Inferno Caldera"]
local entrance = world.ShrineAscent
local ground = RaycastParams.new()
ground.RespectCanCollide = true
local characters = {}
for _, player in game:GetService("Players"):GetPlayers() do
	if player.Character then table.insert(characters, player.Character) end
end
ground.FilterDescendantsInstances = characters

-- A valid detour on the navmesh can coexist with a buried bridge entrance.
for x = 438, 462, 2 do
	for z = -270, -252, 2 do
		local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -110, 0), ground)
		assert(hit and hit.Instance == entrance, ("Shrine ascent buried at %d,%d"):format(x, z))
	end
end

local plateaus = {world.VolcanoPlateau0, world.VolcanoPlateau1, world.VolcanoPlateau2}
for i = 0, 10 do
	local shard = world.Map10Finishing.East["EastRimShard" .. i]
	assert(shard.Anchored and not shard.CanCollide and not shard.CanTouch and not shard.CanQuery,
		shard.Name .. " became gameplay geometry")
	for _, x in {-1, 1} do
		for _, z in {-1, 1} do
			local corner = shard.CFrame * (shard.Size * Vector3.new(x, -1, z) / 2)
			local seated = false
			for _, slab in plateaus do
				local p = slab.CFrame:PointToObjectSpace(corner)
				local half = slab.Size / 2
				if math.abs(p.X) < half.X and math.abs(p.Y) < half.Y and math.abs(p.Z) < half.Z then
					seated = true
					break
				end
			end
			assert(seated, shard.Name .. " floats above the caldera")
		end
	end
end

local summit = assert(region:FindFirstChild("Caldera summit"), "Missing summit")
local vent = assert(summit:FindFirstChild("Summit vent"), "Missing throat")
assert(not region:FindFirstChild("Caldera core") and not region:FindFirstChild("Crater flank"), "Old summit collision remains")
assert(vent.Anchored and not vent.CanCollide and not vent.CanQuery and not vent.CanTouch, "Throat became a platform")
local solids = {}
local exposures = {}
for _, part in summit:GetChildren() do
	if part == vent then continue end
	if part.Name == "Breach exposure" then
		assert(part:IsA("WedgePart") and part.Material==Enum.Material.Neon and part.Anchored
			and not part.CanCollide and not part.CanQuery and not part.CanTouch and not part.CastShadow,
			"Exposed heat gained physical or query geometry")
		table.insert(exposures,part)
		continue
	end
	assert(part:IsA("WedgePart") and part.Anchored and part.CanCollide and part.CanQuery and not part.CanTouch
		and part.Transparency == 0 and part.Material == Enum.Material.Basalt, "Summit collision differs from visible rock")
	table.insert(solids, part)
end
assert(#solids <= 80 and #exposures>=7 and #exposures<=14, "Summit rock or breach geometry budget changed")
local summitRays = RaycastParams.new()
summitRays.FilterType = Enum.RaycastFilterType.Include
summitRays.FilterDescendantsInstances = solids
summitRays.RespectCanCollide = true
local function surface(x,z)
	local hit = workspace:Raycast(Vector3.new(x,120,z),Vector3.new(0,-100,0),summitRays)
	assert(hit, ("Hole in summit at %.2f, %.2f"):format(x,z))
	return hit.Position.Y
end
local throat = vent.Position
local west, east, deep = false,false,false
for _,patch in exposures do
	-- The centroid is inside a WedgePart's triangular face, unlike the
	-- bounding-box center which lies directly on the hypotenuse.
	local center=patch.CFrame:PointToWorldSpace(Vector3.new(0,-patch.Size.Y/6,patch.Size.Z/6))
	local normal=patch.CFrame.RightVector
	if normal.Y<0 then normal=-normal end
	local hit=workspace:Raycast(center+normal*.5,-normal*.8,summitRays)
	assert(hit and hit.Distance>.43 and hit.Distance<.58,"Breach exposure floats or is buried in basalt")
	local offset=center-throat
	assert(offset.Z>0 and offset.X<16 and offset.X> -14 and offset.Y> -15 and offset.Y<11,
		"Exposed heat escaped the southern breach")
	west=west or offset.X< -1
	east=east or offset.X>6
	deep=deep or offset.Y< -5
end
assert(west and east and deep,"Breach no longer reaches both approach faces and the upper shoulder")
assert(math.abs(throat.X-363)<.05 and math.abs(throat.Z+164)<.05, "Summit moved toward the route")
for _,dir in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis} do
	local last = -math.huge
	for _,r in {21,17,13,10} do
		local sample = throat+dir*r
		local height = surface(sample.X,sample.Z)
		assert(height>last+.5, "Summit flank steps down before the rim")
		last = height
	end
end
local floor = surface(throat.X+.3,throat.Z+.2)
local lip = surface(365,-157.3)
local crest = surface(357.2,-168.9)
assert(floor < throat.Y and throat.Y-floor < 4 and lip > throat.Y+1 and crest > lip+5,
	"Crater lost its recessed throat, low breach or high basalt rim")
local overlaps = OverlapParams.new()
overlaps.FilterType = Enum.RaycastFilterType.Include
overlaps.FilterDescendantsInstances = solids
local links = 0
for _, part in world:GetDescendants() do
	if part:IsA("BasePart") and part.Name:match("^Chain1_") then
		links += 1
		assert(#workspace:GetPartsInPart(part, overlaps) == 0, part.Name .. " buried in summit")
	end
end
assert(links > 0, "Missing eastern shrine tether")
local viaduct = world.MasterOverworld:FindFirstChild("Astral Viaduct")
assert(viaduct and #viaduct:GetChildren() > 0, "Missing viaduct dressing")
local landfall = 0
for _, part in viaduct:GetChildren() do
	assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide
		and not part.CanQuery and not part.CanTouch, "Gameplay-affecting viaduct part: " .. part.Name)
	if part.Name:match("^Landfall ") then
		local cf, size = part.CFrame, part.Size
		local extent = (math.abs(cf.RightVector.X) * size.X + math.abs(cf.UpVector.X) * size.Y
			+ math.abs(cf.LookVector.X) * size.Z) / 2
		assert(part.Position.X - extent > 415.75 and part.Position.X + extent <= 431.01,
			"Landfall art reaches beyond the exposed approach")
		landfall += 1
	end
end
assert(landfall == 13, "Missing the landfall bridge trim")
local approach = world.ShrineApproach
local turn = approach.CFrame * CFrame.new(0, 0, -approach.Size.Z / 2)
local turnPaving = assert(viaduct:FindFirstChild("Turn paving"))
local landfallPaving = assert(viaduct:FindFirstChild("Landfall paving"))
local function pavingBounds(part)
	local center = turn:PointToObjectSpace(part.Position)
	assert(part.Material == Enum.Material.Slate and part.Size.X >= approach.Size.X - 1.25
		and part.CFrame.LookVector:Dot(turn.LookVector) > .999, "Approach paving moved off its deck")
	return center.Z - part.Size.Z / 2, center.Z + part.Size.Z / 2, center.Y + part.Size.Y / 2
end
local turnStart, turnEnd, turnTop = pavingBounds(turnPaving)
local landfallStart, landfallEnd, landfallTop = pavingBounds(landfallPaving)
assert(math.abs(turnStart) < .01 and math.abs(turnEnd - landfallStart) < .01
	and math.abs(landfallEnd - 33.55) < .01 and math.abs(turnTop - landfallTop) < .005,
	"Approach paving leaves a gap or step between the elbow and shrine")
local arrow, headCount = assert(viaduct:FindFirstChild("Turn arrow stem")), 0
local stem = turn:PointToObjectSpace(arrow.Position)
assert(stem.Y + arrow.Size.Y / 2 > turnTop + .02, "Paving buries the turn arrow")
for _, part in viaduct:GetChildren() do
	if part.Name ~= "Turn arrow head" then continue end
	local head = turn:PointToObjectSpace(part.Position)
	assert(head.Z > stem.Z and head.Y + part.Size.Y / 2 > turnTop + .02,
		"Turn arrow head is buried or points away from the shrine")
	headCount += 1
end
assert(headCount == 2, "Turn arrow head is incomplete")
-- Both branches of the elbow should land on their original collision deck.
for _, sample in {{446, -417, world.ShrineApproach}, {452, -419, entrance}} do
	local hit = workspace:Raycast(Vector3.new(sample[1], 85, sample[2]), Vector3.new(0, -30, 0), ground)
	assert(hit and hit.Instance == sample[3], "Changed footing at the viaduct turn")
end
for _, x in {420, 424, 428, 432} do
	for _, z in {-430, -420, -410} do
		local hit = workspace:Raycast(Vector3.new(x, 85, z), Vector3.new(0, -30, 0), ground)
		assert(hit and hit.Instance == world.ShrineApproach and math.abs(hit.Position.Y - 64.08) < .01,
			"Landfall art changed the original approach deck")
	end
end
local path = game:GetService("PathfindingService"):CreatePath({AgentRadius = 3, AgentHeight = 6, AgentCanJump = false})
path:ComputeAsync(Vector3.new(450, 35, -192), Vector3.new(450, 50, -328))
local status, points = path.Status, path:GetWaypoints()
path:Destroy()
assert(status == Enum.PathStatus.Success and #points > 1, "No walking route to the ascent")
for _, point in points do
	assert(math.abs(point.Position.X - 450) <= 13, "Guide leaves the marked approach")
end
return ("130 ramp rays, 12 landfall rays, %d tether elements, %d guide waypoints"):format(links, #points)
