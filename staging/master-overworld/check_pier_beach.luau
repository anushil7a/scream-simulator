-- Run on the server in an isolated Overworld Play session once terrain has loaded.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId==0 and game.GameId==0)
local world=workspace.ScreamSimulatorWorld
local stage=world.MasterOverworld
local watch=stage["Pier watch"]
local boat=stage["Stormbreak outrigger"]
local V=Vector3.new
local solids=RaycastParams.new()
solids.FilterType=Enum.RaycastFilterType.Include
solids.FilterDescendantsInstances={world,workspace.Terrain}
solids.RespectCanCollide=true
solids.IgnoreWater=true
local sea=RaycastParams.new()
sea.FilterType=Enum.RaycastFilterType.Include
sea.FilterDescendantsInstances={workspace.Terrain}
local function floor(x,z)
    return assert(workspace:Raycast(V(x,12,z),V(0,-32,0),solids),("no floor %d,%d"):format(x,z))
end

-- Include both reported stops and both sides of the stepped island corners.
local samples=0
for _,x in {-178,-152,-148,-116,-92,-12,64,78,80,82,98,158,200,220,298,302,330} do
    local start=x< -150 and 510 or x<80 and 525 or x<300 and 510 or 480
    local previous=floor(x,start-2).Position.Y
    local wet=false
    for z=start-1,578 do
        local hit=floor(x,z)
        local y=hit.Position.Y
        assert(not hit.Instance.Name:find("CliffFacet"),"exposed old slab")
        assert(math.abs(y-previous)<1.4,("beach step %d,%d"):format(x,z))
        previous=y
        samples+=1
        if y< -4 then wet=true end
        assert(not wet or y< -3.5,"dry ridge in the swim channel")
        if y< -7 then break end
    end
    assert(wet,"beach never reaches tide")
    local channel=workspace:Raycast(V(x,12,581),V(0,-28,0),sea)
    assert(channel and channel.Material==Enum.Material.Water,"closed channel")
end
local overlap=OverlapParams.new()
overlap.FilterType=Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances={world}
overlap.RespectCanCollide=true
local function passage(x,y,z,width,length)
    local at=CFrame.new(x,y,z)
    local size=V(width,5,3)
    return #workspace:GetPartBoundsInBox(at,size,overlap)==0
        and not workspace:Blockcast(at,size,V(0,0,length),solids)
end
for i=1,6 do
    local marker=world.QuestObjects["Bottle"..i]
    local prompt=marker:FindFirstChildWhichIsA("ProximityPrompt",true)
    assert(prompt and prompt.MaxActivationDistance>=5,"missing bottle prompt")
    local point=marker.Position
    assert(passage(point.X,3,439,3,point.Z-439),"pickup blocked")
end
for _,x in {80,200} do
    assert(passage(x,3.5,445,5,62),"blocked return")
end
for x=-110,-76 do
    local y=math.min(8,(-76-x)*8/26)
    assert(math.abs(floor(x,491).Position.Y-y)<.15,"watch ramp grade")
end
assert(watch["Observation deck"].CanCollide and boat.Keel.CanCollide,"missing deck or hull collision")
for _,obj in boat:GetChildren() do
    assert(obj.Anchored and obj.Position.Z>465 and obj.Position.Z<504,"boat outside dry berth")
end
assert(floor(-220,500).Instance.Name=="DockMain" and floor(148,610).Instance.Name=="DockCross","dock route")
return {samples=samples,watch=#watch:GetChildren(),boat=#boat:GetChildren()}
