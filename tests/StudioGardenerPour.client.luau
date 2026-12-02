-- Run as a disposable LocalScript with the player standing near the three Map10 garden beds.
-- Uses the real animated attachment. Particle trajectories are calculated, not read from the renderer.
local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsClient() and game.GameId == 0 and game.PlaceId == 0,
	"Use an unpublished local Studio client")
local world = workspace:WaitForChild("ScreamSimulatorWorld", 10)
assert(world, "Map10 world missing")
local mar = assert(world:WaitForChild("Mar Soler_TrainingNPC", 10), "Mar has not streamed in")
local water = assert(mar:FindFirstChild("WaterDrops", true), "Mar has no water emitter")
assert(water.EmissionDirection == Enum.NormalId.Front and water.Acceleration.Y < 0
	and water.Acceleration.X == 0 and water.Acceleration.Z == 0 and water.Drag == 0
	and water.SpreadAngle == Vector2.zero and water.VelocityInheritance == 0,
	"Update trajectory check for changed water physics")
local soils = {}
local samples = {}
for index = 0, 2 do
	local soil = assert(world:FindFirstChild("Flowers" .. index, true), "Move the player near the beds")
	table.insert(soils, soil)
	samples[soil] = 0
end

local function reachesSoil(soil, outlet, speed)
	local origin, velocity = outlet.Position, outlet.LookVector * speed
	local gravity = -water.Acceleration.Y
	local height = origin.Y - (soil.Position.Y + soil.Size.Y / 2)
	if height < 0 then return false end
	local time = (velocity.Y + math.sqrt(velocity.Y ^ 2 + 2 * gravity * height)) / gravity
	if time > water.Lifetime.Min then return false end
	local impact = origin + velocity * time + water.Acceleration * (0.5 * time ^ 2)
	local point = soil.CFrame:PointToObjectSpace(impact)
	return math.abs(point.X) <= soil.Size.X / 2 and math.abs(point.Z) <= soil.Size.Z / 2
end

local deadline = os.clock() + 100
repeat
	task.wait(0.2)
	if water.Enabled and workspace:GetServerTimeNow() - (mar:GetAttribute("WorkStarted") or 0) > 1 then
		local outlet = water.Parent.WorldCFrame
		local closest = soils[1]
		for _, soil in ipairs(soils) do
			if (soil.Position - outlet.Position).Magnitude < (closest.Position - outlet.Position).Magnitude then closest = soil end
		end
		assert(reachesSoil(closest, outlet, water.Speed.Min) and reachesSoil(closest, outlet, water.Speed.Max),
			"Steady pour misses " .. closest.Name .. " or outlasts the shortest droplet")
		samples[closest] += 1
	end
until math.min(samples[soils[1]], samples[soils[2]], samples[soils[3]]) >= 5 or os.clock() >= deadline
for _, soil in ipairs(soils) do
	assert(samples[soil] >= 5, "No complete work sample at " .. soil.Name)
end
print("PASS Mar watering at all three beds", samples[soils[1]], samples[soils[2]], samples[soils[3]])
