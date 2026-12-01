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
for _, part in viaduct:GetChildren() do
	assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide
		and not part.CanQuery and not part.CanTouch, "Gameplay-affecting viaduct part: " .. part.Name)
end
-- Both branches of the elbow should land on their original collision deck.
for _, sample in {{446, -417, world.ShrineApproach}, {452, -419, entrance}} do
	local hit = workspace:Raycast(Vector3.new(sample[1], 85, sample[2]), Vector3.new(0, -30, 0), ground)
	assert(hit and hit.Instance == sample[3], "Changed footing at the viaduct turn")
end
local path = game:GetService("PathfindingService"):CreatePath({AgentRadius = 3, AgentHeight = 6, AgentCanJump = false})
path:ComputeAsync(Vector3.new(450, 35, -192), Vector3.new(450, 50, -328))
local status, points = path.Status, path:GetWaypoints()
path:Destroy()
assert(status == Enum.PathStatus.Success and #points > 1, "No walking route to the ascent")
for _, point in points do
	assert(math.abs(point.Position.X - 450) <= 13, "Guide leaves the marked approach")
end
return ("130 floor rays, %d tether elements, %d guide waypoints"):format(links, #points)
