-- Run on the server in a local Master Overworld after the districts are built.
local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage = assert(world:FindFirstChild("MasterOverworld"))
local landmarks = world.Map10Finishing.Landmark
local terraces = assert(stage:FindFirstChild("Nexus · civic garden terraces"))
local V = Vector3.new
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local plaza, overlook, trunkHits = 0, 0, 0
local heights = {
    ["-388_-326"] = 13.4, ["-216_-326"] = 12.9, ["-400_-369"] = 12.6,
    ["-205_-369"] = 13.5, ["-469_-218"] = 12.2, ["-128_-217"] = 13.1,
    [1] = 12.2, [2] = 16.2, [3] = 13.7,
}

local function checkShrub(plant,soil,round)
	assert(plant and plant:IsA("Model") and plant.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,
		"Ground planting is missing or reverted to a ball")
	local pivot=plant:GetPivot()
	local scale=plant:GetScale()
	local soilTop=soil.Position.Y+(round and soil.Size.X or soil.Size.Y)/2
	assert(math.abs(pivot.Position.Y-soilTop+.09)<.015,"Ground planting lost soil contact")
	-- Source OBJ box, normalized to four studs high before baking. The
	-- rotated unions' bounding boxes include empty space outside the leaves.
	for _,sx in {-1,1} do
		for _,sz in {-1,1} do
			local point=pivot:PointToWorldSpace(V(sx*4.60*scale,0,sz*3.79*scale))
			local delta=point-soil.Position
			if round then
				assert(Vector2.new(delta.X,delta.Z).Magnitude<soil.Size.Y/2,"Shrub leaves round bed")
			else
				assert(math.abs(delta.X)<soil.Size.X/2 and math.abs(delta.Z)<soil.Size.Z/2,"Shrub leaves court soil")
			end
		end
	end
	assert(#plant:GetChildren()==4,"Shrub lost its four authored foliage masses")
	for index=1,4 do
		local leaf=assert(plant:FindFirstChild("Foliage"..index))
		assert(leaf:IsA("UnionOperation") and leaf.Anchored and leaf.Transparency==0
			and not leaf.CanTouch and not leaf.CanQuery and not leaf.CanCollide,
			"Ground foliage blocks movement or beams")
	end
end

for _, tree in stage:GetDescendants() do
	local key = tree.Name:match("^Nexus plaza tree (.+)$")
	local east = tree.Name:match("^East overlook pine (%d+)$")
	if not (key or east) then continue end
	local base = assert(tree:FindFirstChild("Pine trunk base"))
	local soil, soilTop
	if key then
		local prefix = "LandmarkPlazaGarden" .. key
		soil = assert(landmarks:FindFirstChild(prefix .. "Soil"))
		soilTop = soil.Position.Y + soil.Size.X / 2
		checkShrub(landmarks:FindFirstChild(prefix .. "Cypress2"),soil,true)
		for _, obsolete in {"Trunk1", "Cypress1", "Cypress0"} do
			assert(not landmarks:FindFirstChild(prefix .. obsolete), "Old trunk or suspended crown survived")
		end
		local offset = (base.Position - soil.Position) * V(1, 0, 1)
		assert(offset.Magnitude + base.Size.Y / 2 < soil.Size.Z / 2, "Trunk leaves circular planting bed")
		plaza += 1
	else
		soil = assert(terraces:FindFirstChild("East garden soil"))
		soilTop = soil.Position.Y + soil.Size.Y / 2
		local offset = soil.CFrame:PointToObjectSpace(base.Position)
		assert(math.abs(offset.X) + base.Size.Y / 2 < soil.Size.X / 2
			and math.abs(offset.Z) + base.Size.Y / 2 < soil.Size.Z / 2, "Trunk leaves overlook bed")
		overlook += 1
	end
	assert(tree.PrimaryPart == nil and math.abs(tree:GetPivot().Position.Y - soilTop) < .025)
	assert(math.abs(tree:GetScale() * 10 - heights[key or tonumber(east)]) < .01, "Mature tree planted at wrong scale")
	local lowerEnd = base.Position.Y - math.abs(base.CFrame.RightVector.Y) * base.Size.X / 2
	assert(lowerEnd <= soilTop + 0.03 and lowerEnd > soilTop - 0.7, "Trunk detached from soil")
	assert(tree:IsA("Model") and tree.ModelStreamingMode == Enum.ModelStreamingMode.Atomic)
	assert(base:IsA("Part") and base.Shape == Enum.PartType.Cylinder and base.Transparency == 1)
	assert(#tree:GetChildren() == 3, "Expected one bark union, one foliage union and one collider")
	for _, key in {"Bark", "Crown"} do
		local art = assert(tree:FindFirstChild(key))
		assert(art:IsA("UnionOperation") and art.Transparency == 0 and art.Anchored
			and not art.CanTouch and not art.CanQuery and not art.CanCollide,
			"Incomplete tree geometry or a decoration intercepts gameplay")
		assert(art.Material == (key == "Bark" and Enum.Material.Wood or Enum.Material.SmoothPlastic))
	end
	assert(base.Anchored and base.CanCollide and base.CanQuery and not base.CanTouch)
	params.FilterDescendantsInstances = {tree}
	assert(math.abs(base.CFrame.RightVector.Y) * base.Size.X > 2.5, "Trunk collider too short for a walking player")
	for _, along in {-.32, .32} do
		local p = base.CFrame:PointToWorldSpace(Vector3.xAxis * base.Size.X * along)
		for _, axis in {Vector3.xAxis, Vector3.zAxis} do
			local hit = workspace:Raycast(p - axis * 3, axis * 6, params)
			assert(hit and hit.Instance == base, "Grounded trunk does not intercept a cross-tree ray")
			trunkHits += 1
		end
	end
	local top = tree:GetPivot().Position + Vector3.yAxis * (8.5 * tree:GetScale())
	assert(not workspace:Raycast(top - Vector3.xAxis * 12, Vector3.xAxis * 24, params),
		"Canopy stops an otherwise clear beam")
end
assert(plaza == 6 and overlook == 3, "Expected six occupied plaza planters and three overlook trees")
local layout = require(game:GetService("ReplicatedStorage").Shared.CompactLayout)
local palms = 0
for _, spec in layout.PartSpecs do
	local name = spec.id:match("^(Palm[3-9])Trunk$") or spec.id:match("^(GardenTree3)Trunk$")
	if not name then continue end
	local trunk = assert(world:FindFirstChild(spec.id))
	local rotation = spec.rotation or Vector3.zero
	local expected = CFrame.new(spec.position) * CFrame.Angles(0, math.rad(rotation.Y), 0)
		* CFrame.Angles(math.rad(rotation.X), 0, math.rad(rotation.Z))
	assert(trunk.CFrame:FuzzyEq(expected, 0.001) and trunk.Size:FuzzyEq(spec.size, 0.001)
		and trunk.Anchored and trunk.Shape == Enum.PartType.Block and trunk.Material == Enum.Material[spec.material]
		and trunk:GetAttribute("GroundSurface") == true and trunk.CanQuery and trunk.CanCollide and not trunk.CanTouch,
		"Original palm cover changed")
	local core = assert(trunk:FindFirstChild("Palm bark core"))
	assert(trunk.Transparency == 0 and core:IsA("SpecialMesh") and core.MeshType == Enum.MeshType.Brick
		and core.Scale:FuzzyEq(V(.64, 1, .64), 0.001), "Palm collider lost its visible fallback core")
	local bark = assert(trunk:FindFirstChild("Rounded palm bark"))
	local diameter = math.min(spec.size.X, spec.size.Z) * .955
	local barkFrame = expected * CFrame.Angles(0, 0, math.pi / 2)
	assert(bark:IsA("Part") and bark.Shape == Enum.PartType.Cylinder and bark.Material == Enum.Material.Wood
		and bark.CFrame:FuzzyEq(barkFrame, 0.001) and bark.Size:FuzzyEq(V(spec.size.Y, diameter, diameter), 0.001)
		and bark.Transparency == 0 and bark.Anchored and not bark.CanTouch and not bark.CanQuery and not bark.CanCollide,
		"Palm bark is detached, misaligned or intercepts gameplay")
	local crown = assert(stage:FindFirstChild(name .. " feathered crown"), "Missing replacement palm fronds")
	for i = 0, 4 do assert(not world:FindFirstChild(name .. "Palm" .. i), "Old paddle survived") end
	local tips, leaflets = 0, 0
	for _, part in crown:GetChildren() do
		assert(part:IsA("BasePart") and part.Anchored and not part.CanTouch and not part.CanQuery
			and not part.CanCollide, "A frond intercepts movement or beams")
		if part.Name == "Frond tip" then tips += 1 end
		if part.Name == "Frond leaflet" then leaflets += 1 end
	end
	assert(tips == 6 and leaflets == 20, "Palm lost its divided leaves")
	palms += 1
end
assert(palms == 8, "Expected eight legacy palms to retain their trunks")
local north=world.Map10Finishing.North
for index=0,3 do
	checkShrub(north:FindFirstChild("NorthCourtShrub"..index.."A"),north["NorthCourtSoil"..index],false)
	assert(not north:FindFirstChild("NorthCourtShrub"..index.."B"),"Duplicate legacy court shrub survived")
end
return {plaza = plaza, overlook = overlook, trunkHits = trunkHits, palms = palms, shrubs = plaza+4}
