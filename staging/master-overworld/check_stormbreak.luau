-- Evaluate on the server after the Master Overworld staging scene has loaded.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId == 0 and game.GameId == 0)
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"), "World has not loaded")
assert(world:FindFirstChild("MasterOverworld"), "Stormbreak checks require Master Overworld staging")

local V = Vector3.new
local pathfinding = game:GetService("PathfindingService")
local characters = {}
for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
	if player.Character then table.insert(characters, player.Character) end
end
local params = RaycastParams.new()
params.RespectCanCollide = true
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = characters

local function pathBetween(name, start, finish)
	local path = pathfinding:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false})
	path:ComputeAsync(start, finish)
	local status, waypoints = path.Status, path:GetWaypoints()
	path:Destroy()
	assert(status == Enum.PathStatus.Success and #waypoints >= 2, name .. " path failed: " .. status.Name)
	return waypoints
end

local function ray(start, finish)
	return workspace:Raycast(start, finish - start, params)
end

local home = require(game.ReplicatedStorage.Shared.CompactLayout).BossHomes.leviathan
local gateX, gateZ = home.x - 7, home.z + 44
local frontZ, backZ = gateZ - 13, gateZ + 11
local front, back = V(gateX, 3, frontZ), V(gateX, 3, backZ)
local waypoints = pathBetween("Stormbreak gate", front, back)
assert(waypoints[1].Position.Z < gateZ - 4 and waypoints[#waypoints].Position.Z > gateZ + 4,
	"Stormbreak gate path did not reach both sides")
-- A successful detour around the wall does not prove the gate is open.
for _, waypoint in ipairs(waypoints) do
	assert(math.abs(waypoint.Position.X - gateX) <= 3 and waypoint.Action == Enum.PathWaypointAction.Walk,
		"Stormbreak gate path left the opening or required a jump")
end

for _, y in {0.6, 4.5} do
	local start, finish = V(gateX, y, frontZ), V(gateX, y, backZ)
	assert(not ray(start, finish) and not ray(finish, start), "Stormbreak opening blocks clearance at height " .. y)
	for _, x in {gateX - 8, gateX + 8} do
		local cover = ray(V(x, y, frontZ), V(x, y, backZ))
		assert(cover and math.abs(cover.Position.Z - gateZ) <= 5, "Stormbreak lost flanking cover at x=" .. x)
	end
end

for _, z in {gateZ - 5, gateZ, gateZ + 6, backZ} do
	local floor = ray(V(gateX, 2, z), V(gateX, -1, z))
	assert(floor and math.abs(floor.Position.Y - 0.25) <= 0.15 and floor.Normal.Y > 0.9,
		"Stormbreak lookout deck has a gap or step at z=" .. z)
end
local rear = ray(V(gateX, 1.6, backZ), V(gateX, 1.6, backZ + 4))
assert(rear and rear.Position.Z > backZ, "Stormbreak seaward edge lost its guard")
for _, side in {-1, 1} do
	local guard = ray(V(gateX, 1.6, backZ - 2), V(gateX + side * 8, 1.6, backZ - 2))
	assert(guard and math.abs(guard.Position.X - gateX) >= 5, "Stormbreak lookout side lost its guard")
end

local survey, captain = V(home.x - 50, 3, home.z + 26), V(home.x, 3, home.z)
assert(require(game.ReplicatedStorage.Shared.SurveySites).Entries[4].origin == survey - V(0, 3, 0),
	"Stormbreak survey target no longer matches the Captain approach")
pathBetween("Stormbreak survey to Captain", survey, captain)
pathBetween("Stormbreak survey to gate approach", survey, front)
pathBetween("Stormbreak Captain to gate approach", captain, front)

-- Sample inside both halves of every roof face. Each inner hit must rise towards
-- the finial, and the underlying flat lantern cap must never satisfy this check.
local tower = assert(world:FindFirstChild("Stormbreak Coast", true))
local cap = assert(tower:FindFirstChild("Lantern cap"))
local base = V(cap.Position.X, cap.Position.Y - 39.75, cap.Position.Z)
local peak = base + V(0,46.3,0)
local function eave(angle)
	return base + V(7.35 * math.cos(angle), 40.48, 7.35 * math.sin(angle))
end
local roofProbes = 0
for i = 0, 7 do
	local left, right = eave(i * math.pi / 4), eave((i + 1) * math.pi / 4)
	for _, side in {0.22, 0.78} do
		local edge = left:Lerp(right, side)
		for _, slope in {0.25, 0.7} do
			local point = edge:Lerp(peak, slope)
			local hit = ray(point + V(0, 6, 0), point - V(0, 6, 0))
			assert(hit and hit.Instance.Name == "Copper roof facet" and hit.Instance:IsDescendantOf(tower)
				and math.abs(hit.Position.Y - point.Y) < 0.18 and hit.Normal.Y > 0.6,
				string.format("Missing pitched lantern surface on face %d at %.2f, %.2f", i, side, slope))
			roofProbes += 1
		end
	end
end

return {gateWaypoints = #waypoints, beamClearance = true, deckAndGuards = true, routes = 4, roofProbes = roofProbes}
