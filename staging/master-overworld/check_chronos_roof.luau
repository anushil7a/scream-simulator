-- Run on the server of a disposable Master Overworld Studio place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0 and game.GameId == 0)
local tower = workspace.ScreamSimulatorWorld.MasterOverworld["Chronos District"]
local origin = tower.Clockhouse.CFrame * CFrame.new(0, -15.5, 0)
local roof = {}
for _, child in tower:GetChildren() do
	if child:IsA("WedgePart") and origin:PointToObjectSpace(child.Position).Y > 29 then
		table.insert(roof, child)
	end
end
assert(#roof == 2, "Expected the two main roof slopes")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = roof
params.RespectCanCollide = true
local function height(x,z)
	local hit = workspace:Raycast(origin:PointToWorldSpace(Vector3.new(x,42,z)),Vector3.new(0,-15,0),params)
	assert(hit, ("Exposed cornice at %.1f, %.1f"):format(x,z))
	return origin:PointToObjectSpace(hit.Position).Y
end
local measured = {}
for _, z in {0, -6.45, 6.45} do
	for _, side in {-1, 1} do
		local ridge = height(side*.15,z)
		local middle = height(side*4,z)
		local eave = height(side*7.75,z)
		assert(ridge > middle and middle > eave and ridge - eave > 4, "Roof falls into a center valley")
		table.insert(measured,{ridge = ridge, middle = middle, eave = eave})
	end
end
return measured
