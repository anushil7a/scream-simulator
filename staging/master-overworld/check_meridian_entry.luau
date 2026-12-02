local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and game.PlaceId == 0 and game.GameId == 0,
	"Meridian entry probe requires a local zero-ID Studio place")

local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage = assert(world:FindFirstChild("MasterOverworld"))
local bowl = assert(stage:FindFirstChild("Meridian Bowl"))
local road = assert(world:FindFirstChild("GardenNorth"))
local threshold = assert(bowl:FindFirstChild("Limestone promenade threshold"))
local spur = assert(bowl:FindFirstChild("North approach paving"))
local rim = assert(bowl:FindFirstChild("Coral combat boundary"))
local tablet = assert(bowl:FindFirstChild("Meridian Bowl gate tablet"))

local function top(part)
	return part.Position.Y + part.Size.Y/2
end

local function insidePlan(part, point)
	local offset = part.CFrame:PointToObjectSpace(point)
	return math.abs(offset.X) <= part.Size.X/2 and math.abs(offset.Z) <= part.Size.Z/2
end

local function visualOnly(part)
	assert(part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch,
		part.Name.." changed movement or queries")
end

local function include(root)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = {root}
	filter.RespectCanCollide = true
	filter.IgnoreWater = true
	return filter
end

visualOnly(threshold)
visualOnly(spur)
assert(rim.Shape == Enum.PartType.Cylinder and rim.CFrame.RightVector.Y > .999,
	"Meridian boundary changed shape or orientation")
local roadEdge = road.Position.Z + road.Size.Z/2
local thresholdEdge = threshold.Position.Z + threshold.Size.Z/2
local spurStart = spur.Position.Z - spur.Size.Z/2
local spurEnd = spur.Position.Z + spur.Size.Z/2
local rimEdge = rim.Position.Z - rim.Size.Z/2
assert(insidePlan(road, threshold.Position) and thresholdEdge > roadEdge,
	"Threshold does not straddle the promenade edge")
assert(top(threshold)-top(road) >= .02 and top(threshold)-top(road) <= .06,
	"Threshold is buried or raised above the promenade")
assert(thresholdEdge-spurStart >= .2 and insidePlan(threshold, Vector3.new(spur.Position.X, 0, spurStart)),
	"Threshold misses the spur")
assert(rimEdge-spurEnd >= .5 and rimEdge-spurEnd <= 2,
	"Spur overlaps the coral boundary or stops too far away")
assert(insidePlan(threshold, tablet.Position), "Inscription fell outside the threshold")

local arenaRays = include(bowl)
local groundRays = include(world)
local terrace = assert(world:FindFirstChild("CentralGardenTerrace0"))
for _,mark in {threshold.Position, spur.Position} do
	local hit = workspace:Raycast(Vector3.new(mark.X, top(threshold)+.1, mark.Z), Vector3.new(0,-2,0), groundRays)
	assert(hit and hit.Instance == terrace and top(spur)-hit.Position.Y >= .06,
		"Paving overlaps authoritative ground or lacks terrace support")
end

local piers, feet = {}, {}
for _,part in bowl:GetChildren() do
	if part.Name == "Limestone meter pier" then
		assert(part.Anchored and part.CanCollide and part.CanQuery and not part.CanTouch,
			"Visible pier lacks solid raycast geometry")
		assert(not piers[math.sign(part.Position.X)], "Duplicate meter pier")
		piers[math.sign(part.Position.X)] = part
	elseif part.Name == "Meter footing" then
		visualOnly(part)
		assert(not feet[math.sign(part.Position.X)], "Duplicate meter footing")
		feet[math.sign(part.Position.X)] = part
	elseif part.Name == "Bronze approach edge" or part.Name == "Folded meter crown"
		or part.Name == "Recessed meter face" or part.Name == "Coral meter index" then
		visualOnly(part)
	end
end
for _,side in {-1,1} do
	local pier = assert(piers[side], "Missing meter pier")
	local foot = assert(feet[side], "Missing meter footing")
	local base = pier.CFrame*Vector3.new(0,-pier.Size.Y/2,0)
	assert(insidePlan(foot, base) and base.Y < top(foot) and foot.Position.Y-foot.Size.Y/2 <= top(terrace)+.01,
		"Meter pier or footing is unsupported")
	for _,x in {-1,1} do
		for _,z in {-1,1} do
			assert(insidePlan(threshold, foot.CFrame*Vector3.new(x*foot.Size.X/2, 0, z*foot.Size.Z/2)),
				"Meter footing misses the threshold")
		end
	end
	local hit = workspace:Raycast(pier.Position+Vector3.new(0,0,-8), Vector3.new(0,0,16), arenaRays)
	assert(hit and hit.Instance == pier, "Collision ray missed visible meter pier")
end

local corridorRays = 0
for _,x in {-4,0,4} do
	for _,height in {1.5,3.5} do
		local start = Vector3.new(spur.Position.X+x,top(terrace)+height,threshold.Position.Z-5)
		local stopZ = rim.Position.Z+rim.Size.Y/2+2
		assert(not workspace:Raycast(start, Vector3.new(0,0,stopZ-start.Z), arenaRays),
			"Meridian center crossing is obstructed")
		corridorRays += 1
	end
end

print(string.format("PASS Meridian promenade joins threshold (+%.3f stud), spur overlaps %.2f, coral clearance %.2f",
	top(threshold)-top(road), thresholdEdge-spurStart, rimEdge-spurEnd))
print(string.format("PASS two supported solid meter piers and %d open center corridor rays", corridorRays))
