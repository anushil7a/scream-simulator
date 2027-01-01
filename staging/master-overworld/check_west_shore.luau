-- Run on the disposable Overworld Play server after terrain generation.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId == 0 and game.GameId == 0)
local world = workspace.ScreamSimulatorWorld
local stage = world.MasterOverworld
local deck = stage["West shore"]
local V = Vector3.new
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {world, workspace.Terrain}
ray.RespectCanCollide = true
ray.IgnoreWater = true
local samples = 0
local function ground(x,z)
    samples += 1
    local hit = workspace:Raycast(V(x,9,z),V(0,-26,0),ray)
    return assert(hit,("missing floor %d,%d"):format(x,z)).Position.Y
end

for _,z in {65,69,73} do
    for x=-577,-508 do
        local height = 1.4 * math.clamp((-x-536)/20,0,1)
        assert(math.abs(ground(x,z)-height)<.16,("pier grade %d,%d"):format(x,z))
    end
end
for _,x in {-532,-528,-524} do
    for z=-81,75 do
        assert(math.abs(ground(x,z))<.16,("strand grade %d,%d"):format(x,z))
    end
end
for _,leg in {{V(-528,4,-79),V(0,0,148)},{V(-509,5,69),V(-68,0,0)}} do
    local hit = workspace:Blockcast(CFrame.new(leg[1]),V(4,6,4),leg[2],ray)
    assert(not hit,"blocked passage")
end
for _,z in {8,36,96} do
    local last = ground(-544,z)
    for x=-545,-575,-1 do
        local y = ground(x,z)
        assert(math.abs(last-y)<.85,("beach step %d,%d"):format(x,z))
        last = y
    end
end
for _,z in {56.8,81.2} do
    local rail = workspace:Raycast(V(-569,3.7,69),V(0,0,z-69),ray)
    assert(rail and rail.Instance.Name=="Side rail","deck side open")
end
local sea = RaycastParams.new()
sea.FilterType = Enum.RaycastFilterType.Include
sea.FilterDescendantsInstances = {workspace.Terrain}
for _,z in {-370,-245,-160,-75,-50,8,36,96,185,227} do
    local slab = z>=144 and world.IslandCoreStadium or world.IslandCore0
    local west = slab.Position.X-slab.Size.X/2
    local coast = workspace:Raycast(V(west-5,22,z),V(0,-32,0),sea)
    local ocean = workspace:Raycast(V(-598,22,z),V(0,-32,0),sea)
    assert(coast and coast.Position.Y>-3.5 and coast.Material~=Enum.Material.Water,"missing coast")
    assert(ocean and ocean.Material==Enum.Material.Water,"missing ocean")
end
local palms = 0
for _,model in stage:GetChildren() do
    if model.Name=="Strand palm" then
        local trunk = model.Trunk
        local base = trunk.CFrame * V(-trunk.Size.X/2,0,0)
        assert(base.Y<=0 and base.Y>-.8 and (base.X < -534 or base.Z>82),"palm base")
        assert(trunk.CanCollide and model:FindFirstChild("Fronds"),"palm incomplete")
        palms += 1
    end
end
assert(palms==7 and deck.Gangway.CanCollide,"shore incomplete")
return {samples=samples,palms=palms}
