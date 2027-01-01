-- Run on the server of a disposable Master Overworld Studio place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0 and game.GameId == 0,"Run in the disposable Overworld rehearsal")
local world = workspace:WaitForChild("ScreamSimulatorWorld")
local layout = require(game.ReplicatedStorage.Shared.CompactLayout)
local homes = layout.BossHomes
local dx, dz = homes.ignis.x - 350, homes.ignis.z + 80
assert(homes.conductor.x==228 and homes.conductor.z==-440,"Conductor home coordinates changed")
assert(not world:FindFirstChild("ShrineAscent") and not world:FindFirstChild("ShrineApproach")
	and not world:FindFirstChild("IslandCoreViaduct") and not world.MasterOverworld:FindFirstChild("Astral Viaduct"),"Retired shrine approaches remain")
local sign=assert(world:FindFirstChild("EastShrineMarquee",true))
assert(sign.CFrame.LookVector.X>.99 and not sign.CanCollide and not sign.CanQuery,"Shrine sign must face the approach and remain nonphysical")
for _,side in {-1,1} do
	local cap=assert(world:FindFirstChild("EastPortalCapital"..side,true))
	local offset=cap.CFrame:PointToObjectSpace(sign.Position)
	local face=cap.Size.Z/2
	assert(math.abs(offset.X)<(sign.Size.X+cap.Size.X)/2 and math.abs(offset.Y)+sign.Size.Y/2<=cap.Size.Y/2
		and offset.Z-sign.Size.Z/2<face and offset.Z+sign.Size.Z/2>face,
		"Shrine sign lost its mounting or faces into the capital")
end
local region = world.MasterOverworld["Inferno Caldera"]
-- The stock camera can sit under a hollow step when the player fights near
-- the ring edge. Test the reproduced low camera and its six rotated peers.
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
local steps = {}
for _, segment in {0, 1, 3, 4, 5, 6, 7} do
	for tier = 0, 2 do
		table.insert(steps, assert(world:FindFirstChild("ShrineTier" .. tier .. segment)))
	end
end
sight.FilterDescendantsInstances = steps
local focus = Vector3.new(homes.conductor.x,86,homes.conductor.z)
for _, step in steps do
	local bottom = step.Position.Y - step.Size.Y / 2
	local top = bottom + step.Size.Y
	local expected = if step.Name:match("Tier1") then 70 else 67
	if step.Name:match("Tier2") then
		local eye = step.CFrame * Vector3.new(1.72, 68.87 - step.Position.Y, -.56)
		for _, target in {focus, focus + Vector3.yAxis * 6.7} do
			assert(not workspace:Raycast(eye, target - eye, sight), step.Name .. " hides the Conductor")
		end
	end
	assert(step.CanCollide and math.abs(bottom - 64) < .01 and math.abs(top - expected) < .06,
		step.Name .. " must meet the shrine deck and preserve jumpable steps")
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

local summit = assert(world.OverworldSkyline:FindFirstChild("Caldera summit"), "Missing persistent summit")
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
assert(math.abs(throat.X-(363+dx))<.05 and math.abs(throat.Z-(-164+dz))<.05, "Summit moved toward the route")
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
local lip = surface(365 + dx, -157.3 + dz)
local crest = surface(357.2 + dx, -168.9 + dz)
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
local chain = world.MasterOverworld["Astral Chains"]
local deck = world.FloatingShrine
local joint=deck.Position.Y-deck.Size.X/2
for i=0,4 do
	local layer=world["ShrineUnderFacet"..i]
	assert(math.abs(layer.Position.Y+layer.Size.Y/2-joint)<.01, "Gap under shrine layer "..i)
	joint=layer.Position.Y-layer.Size.Y/2
end
assert((deck.Position-Vector3.new(homes.conductor.x,57,homes.conductor.z)).Magnitude < .1,"Shrine deck is off the Conductor home")
local previous
local minGap,maxGap=20,0
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={world,workspace.Terrain}
ray.RespectCanCollide=true
for i=0,15 do
	local pad=chain["Beat"..i]
	local top=pad.Position+Vector3.yAxis*pad.Size.Y/2
	assert(pad.Anchored and pad.CanCollide and pad.CanQuery and pad.Transparency==0,"Shrine stepping pad lost its visible walkable surface")
	local surfaceHit=workspace:Raycast(top+Vector3.yAxis*8,-Vector3.yAxis*9,ray)
	assert(surfaceHit and surfaceHit.Instance==pad,"Covered tread "..i)
	if previous then
		local delta=pad.Position-previous.Position
		local direction=Vector3.new(delta.X,0,delta.Z)
		local rise=delta.Y
		local gap=direction:Dot(pad.CFrame.LookVector)-(previous.Size.Z+pad.Size.Z)/2
		assert(gap>4.25 and gap<5.7 and rise>1 and rise<3 and direction.Magnitude<10.1,"Shrine chain spacing exceeds the traversal envelope")
		minGap,maxGap=math.min(minGap,gap),math.max(maxGap,gap)
		local middle=pad.Position:Lerp(previous.Position,.5)
		local below=workspace:Raycast(middle,-Vector3.yAxis*90,ray)
		assert(below and below.Material==Enum.Material.Water,"Dry shortcut under gap "..i)
	end
	previous=pad
end
assert(links==64 and #chain:GetChildren()<220 and not chain:FindFirstChild("Shackle"),"Shrine links or geometry budget changed")
for _,p in chain:GetChildren() do
	assert(p.CanCollide==(p.Name:match("^Beat%d+$")~=nil),p.Name.." is an unexpected foothold")
end
return {links=links, jumps=15, minGap=minGap, maxGap=maxGap, sightlines=14, summon=deck.Name}
