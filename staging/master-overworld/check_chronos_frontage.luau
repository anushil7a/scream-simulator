-- Run on the server in a disposable Master Overworld playtest.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0 and game.GameId == 0)
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
assert(world:FindFirstChild("MasterOverworld"))

local ignore = {}
for _, player in game:GetService("Players"):GetPlayers() do
	if player.Character then table.insert(ignore, player.Character) end
end
local params = RaycastParams.new()
params.RespectCanCollide = true
params.FilterDescendantsInstances = ignore
local floor = assert(world:FindFirstChild("AcademyPlateau0"))
local paths = game:GetService("PathfindingService")
local function lanePath(start, finish)
	local path = paths:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false})
	path:ComputeAsync(start, finish)
	local status, points = path.Status, path:GetWaypoints()
	path:Destroy()
	assert(status == Enum.PathStatus.Success and #points >= 2, "Walk is disconnected")
	for _, point in points do
		assert(point.Action == Enum.PathWaypointAction.Walk, "Frontage requires a jump")
		assert(math.abs(point.Position.X - start.X) <= 3, "Route detoured around the frontage")
	end
	return #points
end

-- Pathfinding alone could route around a low obstruction. Check both shoulder
-- lanes and a standing avatar's full clearance along the street.
local probes = 0
for _, x in {-502, -500, -498} do
	for z = -345, -255, 5 do
		local point = Vector3.new(x, 38, z)
		local hit = workspace:Raycast(point, Vector3.new(0, -7, 0), params)
		assert(hit and hit.Instance == floor and math.abs(hit.Position.Y - 32) < .1,
			("Unexpected support at %d,%d"):format(x,z))
		probes += 1
	end
end
local swept = workspace:Blockcast(CFrame.new(-500, 34.8, -345), Vector3.new(4, 5, 1), Vector3.new(0, 0, 90), params)
assert(not swept, "The watchmakers' walk has a collidable obstacle")
local start, finish = Vector3.new(-500,33,-345), Vector3.new(-500,33,-255)
local forward, reverse = lanePath(start, finish), lanePath(finish, start)

local shops, balconies, atticLights, signs = 0, 0, 0, 0
for _, shop in world:GetDescendants() do
	if shop.Name ~= "Chronos · horologist workshop" then continue end
	shops += 1
	local deck = shop:FindFirstChild("Cantilever balcony")
	if deck then
		local door = assert(shop:FindFirstChild("Dark balcony door frame"), "Balcony opens onto a blank wall")
		local clearance = door.Position.Y - door.Size.Y/2 - (deck.Position.Y + deck.Size.Y/2)
		assert(math.abs(clearance) < .1, "Balcony door sill and deck disagree")
		balconies += 1
	else
		assert(shop:FindFirstChild("Attic window glazing"), "Short shop lacks attic glazing")
		atticLights += 1
	end
	if shop:FindFirstChild("Turned clock casing") then
		local dials, hands, indices = 0, 0, 0
		for _, piece in shop:GetChildren() do
			if piece.Name == "Clock enamel dial" then dials += 1 end
			if piece.Name == "Clock hand" then hands += 1 end
			if piece.Name == "Clock dial index" then indices += 1 end
		end
		assert(dials == 2 and hands == 4 and indices == 24, "Trade clock missing dial details")
		signs += 1
	end
end
assert(shops == 4 and balconies == 2 and atticLights == 2 and signs == 1, "Incomplete workshop row")
return {floorSamples = probes, forwardWaypoints = forward, reverseWaypoints = reverse, balconies = balconies, tradeSigns = signs}
