-- Evaluate once on the server after the local stage and terrain have loaded.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId == 0 and game.GameId == 0,
	"Stormbreak probe requires a local zero-ID Studio server")
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"), "World has not loaded")
assert(world:FindFirstChild("MasterOverworld"), "Master Overworld has not loaded")

local V = Vector3.new
local terrain = workspace.Terrain
local characters = {}
for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
	if player.Character then table.insert(characters, player.Character) end
end
local floorRay = RaycastParams.new()
floorRay.FilterType = Enum.RaycastFilterType.Exclude
floorRay.FilterDescendantsInstances = characters
floorRay.RespectCanCollide = true
floorRay.IgnoreWater = true

local seaRay = RaycastParams.new()
seaRay.FilterType = Enum.RaycastFilterType.Include
seaRay.FilterDescendantsInstances = {terrain}
seaRay.IgnoreWater = false
local function surface(x, z, params)
	return workspace:Raycast(V(x, 12, z), V(0, -36, 0), params)
end

local profiles = {}
local home = require(game.ReplicatedStorage.Shared.CompactLayout).BossHomes.leviathan
local shoreX, shoreZ = home.x - 26, home.z + 56
for _, x in {shoreX, shoreX + 16, shoreX + 36, shoreX + 48} do
	local profile = {}
	local previousY
	local wet = false
	for z = shoreZ, shoreZ + 32, 4 do
		local hit = assert(surface(x, z, floorRay), string.format("No solid shore at %d,%d", x, z))
		local y = hit.Position.Y
		local sea = surface(x, z, seaRay)
		assert(hit.Normal.Y > 0.65, string.format("Steep shore at %d,%d", x, z))
		if previousY and (z <= shoreZ + 12 or previousY > -3) then
			assert(previousY - y < 4 and y - previousY < 2,
				string.format("Shore discontinuity at %d,%d from %.2f to %.2f", x, z, previousY, y))
		end
		if z == shoreZ then assert(math.abs(y) <= 1.2, "Shore does not meet the island shelf") end
		if z <= shoreZ + 8 then
			assert(y > -3.7 and (not sea or sea.Material ~= Enum.Material.Water), "Upper shore has no dry ground")
		end
		if sea and sea.Material == Enum.Material.Water then
			assert(z > shoreZ + 8 and math.abs(sea.Position.Y + 4) < 1.1 and y <= sea.Position.Y + 0.05,
				string.format("Unexpected water surface at %d,%d", x, z))
			wet = true
		else
			assert(not wet, string.format("Water recedes within the shoreline transect at %d,%d", x, z))
		end
		if z == shoreZ + 32 then
			assert(sea and sea.Material == Enum.Material.Water and math.abs(sea.Position.Y + 4) < 1.1,
				string.format("Open water missing at %d,%d", x, z))
			assert(y < sea.Position.Y - 1, "No submerged bed below the water surface")
		end
		table.insert(profile, {z = z, y = y, solid = hit.Material.Name, terrain = sea and sea.Material.Name})
		previousY = y
	end
	profiles[tostring(x)] = profile
end

local outside = {}
for _, point in {{-32, 14}, {80, 14}, {16, 42}, {36, 42}} do
	local x, z = shoreX + point[1], shoreZ + point[2]
	local hit = assert(surface(x, z, seaRay), "Missing ocean outside cove")
	assert(hit.Material == Enum.Material.Water and math.abs(hit.Position.Y + 4) < 1.1, "Cove alters surrounding ocean")
	local region = Region3.new(V(x - 2, -16, z - 2), V(x + 2, 4, z + 2))
	local data = terrain:ReadVoxelChannels(region, 4, {"SolidMaterial", "SolidOccupancy", "LiquidOccupancy"})
	local cells = {}
	for y = 1, 5 do
		table.insert(cells, {material = data.SolidMaterial[1][y][1].Name,
			solid = data.SolidOccupancy[1][y][1], liquid = data.LiquidOccupancy[1][y][1]})
	end
	table.insert(outside, {x = x, z = z, waterY = hit.Position.Y, cells = cells})
end

local pathfinding = game:GetService("PathfindingService")
for _, fromZ in {shoreZ - 4, shoreZ + 8} do
	local toZ = 2 * (shoreZ + 2) - fromZ
	local start = assert(surface(shoreX, fromZ, floorRay)).Position + V(0, 2, 0)
	local finish = assert(surface(shoreX, toZ, floorRay)).Position + V(0, 2, 0)
	local path = pathfinding:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false})
	path:ComputeAsync(start, finish)
	local status, waypoints = path.Status, path:GetWaypoints()
	path:Destroy()
	assert(status == Enum.PathStatus.Success and #waypoints >= 2, "Cove dry approach failed from z=" .. fromZ)
	assert(math.abs(waypoints[1].Position.Z - fromZ) <= 3
		and math.abs(waypoints[#waypoints].Position.Z - toZ) <= 3, "Cove path stops short of shoreline")
	for _, waypoint in ipairs(waypoints) do
		assert(waypoint.Action == Enum.PathWaypointAction.Walk and math.abs(waypoint.Position.X - shoreX) <= 5,
			"Cove path jumped or detoured around the dry approach")
	end
end

return {profiles = profiles, outside = outside, dryPaths = 2}
