-- Run on the server in a disposable Master Overworld playtest.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0 and game.GameId == 0)
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage = assert(world:FindFirstChild("MasterOverworld"))

local clock=assert(stage:FindFirstChild("Clockhouse",true))
local pane=assert(clock.Parent:FindFirstChild("Escapement window"))
local offset=clock.CFrame:PointToObjectSpace(pane.Position)
assert(math.abs(offset.Z)-pane.Size.Z/2<=clock.Size.Z/2 and math.abs(offset.Z)+pane.Size.Z/2>clock.Size.Z/2,
	"Escapement window detached or buried")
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

local terrace = assert(stage:FindFirstChild("Chronos · retaining terrace"), "Missing workshop foundations")
local shelf = assert(world:FindFirstChild("IslandCore0"))
local function include(parts)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = parts
	filter.RespectCanCollide = true
	return filter
end
local support = include({terrace, floor})
local structure = include({terrace})
local bottom = include({shelf})
local returns = 0
local cliffEdge = floor.Position.X-floor.Size.X/2
for _, part in terrace:GetChildren() do
	assert(part.Anchored and part.CanCollide and part.CanQuery and not part.CanTouch, "Terrace collision differs from stone")
	if part:IsA("WedgePart") then returns += 1 end
	for _, x in {-1, 1} do for _, y in {-1, 1} do for _, z in {-1, 1} do
		local vertex = part.CFrame * (part.Size * Vector3.new(x,y,z) / 2)
		assert(vertex.X >= -528.71 and vertex.X <= cliffEdge+.01 and vertex.Y <= 32.01
			and vertex.Z >= -347.01 and vertex.Z <= -249.99, "Terrace escaped the shop strip")
	end end end
end
assert(returns == 6 and #terrace:GetChildren() <= 20, "Retaining courses lost their splayed ends or exceeded their budget")
local coping = assert(terrace:FindFirstChild("Workshop coping"))
assert(math.abs(coping.Position.X+coping.Size.X/2-cliffEdge)<.001, "Coping overlaps the original plateau or leaves a gap")
for _, z in {-313, -284} do
	for _, x in {cliffEdge-.06,cliffEdge+.06} do
		local hit=workspace:Raycast(Vector3.new(x,32.1,z),Vector3.new(0,-.3,0),support)
		assert(hit and math.abs(hit.Position.Y-32)<.03, "Retaining coping and plateau do not meet flush")
	end
end
for _, z in {-342.5, -254.5} do
	local hit = workspace:Raycast(Vector3.new(-531,18,z),Vector3.new(12,0,0),structure)
	assert(hit and hit.Instance:IsA("WedgePart") and math.abs(hit.Position.X+523.5)<.06, "Retaining return does not taper into the cliff")
end
for _, z in {-337, -327, -313, -298, -284, -270, -260} do
	local grounded = workspace:Raycast(Vector3.new(-528,1,z), Vector3.new(0,-2,0), bottom)
	assert(grounded and math.abs(grounded.Position.Y)<.03, "Retaining footing lacks a lower shelf")
	for _, y in {.02, 3.18, 15, 24, 30.23, 31.99} do
		local hit = workspace:Raycast(Vector3.new(-531,y,z),Vector3.new(8,0,0),structure)
		assert(hit and hit.Position.X <= -526.98, "Retaining wall opened between the shelf and coping")
	end
end
for _, x in {-546, -539, -532} do
	local sweptLower = workspace:Blockcast(CFrame.new(x,2.65,-349),Vector3.new(4,5,1),Vector3.new(0,0,101),params)
	assert(not sweptLower, "New terrace obstructs the lower shelf")
	for z=-349,-249,5 do
		local hit=workspace:Raycast(Vector3.new(x,3,z),Vector3.new(0,-6,0),params)
		assert(hit and hit.Instance==shelf and math.abs(hit.Position.Y)<.03, "Lower shelf lost flat support")
	end
end
local lowerStart, lowerFinish = Vector3.new(-539,1,-349), Vector3.new(-539,1,-248)
local lowerForward, lowerReverse = lanePath(lowerStart, lowerFinish), lanePath(lowerFinish, lowerStart)

local shops, balconies, atticLights, signs = 0, 0, 0, 0
local footingCorners, supportedOverhangs = 0, 0
for _, shop in world:GetDescendants() do
	if shop.Name ~= "Chronos · horologist workshop" then continue end
	shops += 1
	local sill = assert(shop:FindFirstChild("Ashlar sill"))
	if sill.Position.X < -500 then
		for _, x in {-1,1} do for _, z in {-1,1} do
			local corner = sill.CFrame * Vector3.new(x*(sill.Size.X/2-.1), -sill.Size.Y/2, z*(sill.Size.Z/2-.1))
			local hit = workspace:Raycast(corner+Vector3.new(0,.15,0),Vector3.new(0,-.35,0),support)
			assert(hit and math.abs(hit.Position.Y-corner.Y)<.04, "Workshop sill corner is unsupported")
			footingCorners += 1
			if corner.X < -520 then
				assert(hit.Instance:IsDescendantOf(terrace), "Western sill corner does not meet the new coping")
				supportedOverhangs += 1
			end
		end end
	end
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
assert(footingCorners==12 and supportedOverhangs==6,"Terrace did not support all three western workshops")
return {floorSamples=probes,forwardWaypoints=forward,reverseWaypoints=reverse,balconies=balconies,tradeSigns=signs,
	footingCorners=footingCorners,supportedOverhangs=supportedOverhangs,lowerFloorSamples=63,
	lowerForwardWaypoints=lowerForward,lowerReverseWaypoints=lowerReverse}
