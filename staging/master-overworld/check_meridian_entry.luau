local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and game.PlaceId == 0 and game.GameId == 0,
	"Meridian entry probe requires a local zero-ID Studio place")

local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.Config)
local layout = require(shared.CompactLayout)
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage = assert(world:FindFirstChild("MasterOverworld"))
local bowl = assert(stage:FindFirstChild("Meridian Bowl"))
local road = assert(world:FindFirstChild("GardenNorth"))
local threshold = assert(bowl:FindFirstChild("Limestone promenade threshold"))
local spur = assert(bowl:FindFirstChild("North approach paving"))
local rim = assert(bowl:FindFirstChild("Bronze field rim"))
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
	"Meridian rim changed shape or orientation")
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
	"Spur overlaps the Bowl rim or stops too far away")
assert(insidePlan(threshold, tablet.Position), "Inscription fell outside the threshold")

local marks = assert(world:FindFirstChild("GardenPvPBoundary"))
assert(#marks:GetChildren() == #layout.GardenPvpEdges, "World marks differ from the shared PvP boundary")
local markedSpurEnd
for index, edge in ipairs(layout.GardenPvpEdges) do
	local stripe = assert(marks:FindFirstChild("GardenPvP"..index))
	visualOnly(stripe)
	local x, z = (edge.x1+edge.x2)/2, (edge.z1+edge.z2)/2
	assert(math.abs(stripe.Position.X-x-edge.inX*.48)<.01 and math.abs(stripe.Position.Z-z-edge.inZ*.48)<.01,
		"Rendered PvP line drifted away from the shared edge")
	if math.abs(z-spurEnd)<.01 and edge.z1==edge.z2 and edge.x1<0 and edge.x2>0 then
		markedSpurEnd = stripe
	end
end
assert(markedSpurEnd, "Garden PvP line missing at approach crossing")
assert(not config.InArena(spur.Position+Vector3.new(0,3,0)), "North approach is exposed to PvP")
assert(config.InArena(markedSpurEnd.Position+Vector3.new(0,3,0)), "Garden PvP line lies on the safe side")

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

print(string.format("PASS Meridian promenade joins threshold (+%.3f stud), safe spur overlaps %.2f, Bowl rim clearance %.2f",
	top(threshold)-top(road), thresholdEdge-spurStart, rimEdge-spurEnd))
print(string.format("PASS two supported solid meter piers and %d open center corridor rays", corridorRays))
