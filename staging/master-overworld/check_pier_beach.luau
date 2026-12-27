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

local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local beach=layout.Teleports.Beach
local pier=layout.DeliveryStops[3].position
local shore=world.CoastalWalk
local south=shore.Position.Z+shore.Size.Z/2
-- Cover both sides of each stepped corner, both swim returns and the dunes.
-- Start on the actual shelf that feeds the beach, before the wet terrain begins.
local samples=0
local shelves={world.IslandCore3,world.IslandCore4,world.IslandCore5}
local function shelfEdge(x)
    for _,shelf in shelves do
        if math.abs(x-shelf.Position.X)<shelf.Size.X/2 then
            return shelf.Position.Z+shelf.Size.Z/2
        end
    end
    error("missing beach shelf at x="..x)
end
for _,x in {-226,-208,-184,-144,-116,-112,-108,-90,-60,-26,16,32,82,112,134,138,152,162} do
    local start=shelfEdge(x)
    assert(start and start>south and start<pier.Z-30,"missing beach shelf at x="..x)
    local previous=floor(x,start-2).Position.Y
    local wet=false
    for z=start-1,pier.Z-32 do
        local hit=floor(x,z)
        local y=hit.Position.Y
        assert(not hit.Instance.Name:find("CliffFacet"),"exposed old slab")
        assert(math.abs(y-previous)<1.4,("beach step %d,%d: %.2f to %.2f (%s)"):format(x,z,previous,y,hit.Instance.Name))
        previous=y
        samples+=1
        if y< -4 then wet=true end
        assert(not wet or y< -3.5,"dry ridge in the swim channel")
        if y< -7 then break end
    end
    assert(wet,"beach never reaches tide")
    local channel=workspace:Raycast(V(x,12,pier.Z-29),V(0,-28,0),sea)
    assert(channel and channel.Material==Enum.Material.Water,"closed channel")
end
local overlap=OverlapParams.new()
overlap.FilterType=Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances={world}
overlap.RespectCanCollide=true
local function passage(label,x,y,z,width,length)
    local at=CFrame.new(x,y,z)
    local size=V(width,5,3)
    assert(length>0,"missing approach to "..label)
    local start=workspace:GetPartBoundsInBox(at,size,overlap)[1]
    if start then error(label.." starts inside "..start:GetFullName()) end
    local hit=workspace:Blockcast(at,size,V(0,0,length),solids)
    if hit then error(label.." blocked by "..hit.Instance:GetFullName().." at "..tostring(hit.Position)) end
end
for i=1,6 do
    local marker=world.QuestObjects["Bottle"..i]
    local prompt=marker:FindFirstChildWhichIsA("ProximityPrompt",true)
    assert(prompt and prompt.MaxActivationDistance>=5,"missing bottle prompt")
    local point=marker.Position
    passage(marker.Name,point.X,3,south+1,3,point.Z-south-1)
end
for _,x in {beach.X+300,beach.X+420} do
    local depth=shelfEdge(x)-3-(south+7)
    passage("Swim return x="..x,x,3.5,south+7,5,depth)
end
local deck=watch["Observation deck"]
local center=deck.Position
assert(center.Z-deck.Size.Z/2>south and center.Z+deck.Size.Z/2<shelfEdge(center.X),"watch outside dry beach")
for offset=1,35 do
    local y=math.min(8,(35-offset)*8/26)
    assert(math.abs(floor(center.X+offset,center.Z).Position.Y-y)<.15,"watch ramp grade at "..offset)
end
assert(deck.CanCollide and boat.Keel.CanCollide,"missing deck or hull collision")
for _,obj in boat:GetChildren() do
    assert(obj.Anchored and obj.Position.Z>south and obj.Position.Z<shelfEdge(obj.Position.X),"boat outside dry berth")
end
assert(floor(beach.X,beach.Z+80).Instance.Name=="DockMain"
    and floor(pier.X-32,pier.Z).Instance.Name=="DockCross","dock route")
return {samples=samples,watch=#watch:GetChildren(),boat=#boat:GetChildren()}
