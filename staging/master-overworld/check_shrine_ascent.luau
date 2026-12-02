-- Run on the server of a disposable Master Overworld Studio place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)
local world = workspace:WaitForChild("ScreamSimulatorWorld")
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

local solids = {}
for _, part in region:GetChildren() do
	if part.Name == "Caldera core" or part.Name == "Crater flank" then table.insert(solids, part) end
end
assert(#solids > 0, "Missing summit")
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
