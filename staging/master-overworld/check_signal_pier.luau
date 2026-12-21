-- Run on the server in a disposable local Overworld Play session.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer()
    and game.PlaceId==0 and game.GameId==0)
local world=workspace.ScreamSimulatorWorld
local stage=world.MasterOverworld
local V=Vector3.new
local solids=RaycastParams.new()
-- The apprentice walks across the deck samples. Measure static surfaces only.
local residents={}
for _,model in world:GetChildren() do
    if model:GetAttribute("NpcId") then table.insert(residents,model) end
end
solids.IncludeInstances={world,workspace.Terrain}
solids.ExcludeInstances=residents
solids.RespectCanCollide=true
solids.IgnoreWater=true
local roads={}
for _,road in require(game.ReplicatedStorage.Shared.CompactLayout).MapRoads do roads[road.name]=road end
local samples=0
local function surface(x,z,y,name)
    local hit=workspace:Raycast(V(x,9,z),V(0,-24,0),solids)
    assert(hit and math.abs(hit.Position.Y-y)<.13,("bad grade %s at %.1f,%.1f"):format(name,x,z))
    local r=roads[name]
    assert(r and math.abs(r.x-x)<=r.width/2 and math.abs(r.z-z)<=r.depth/2,"map misses "..name)
    samples+=1
end
for _,lane in {{"Beach slip",158,594,0,-1},{"Outer slip",74,626,0,1},{"Bell slip",204,610,1,0}} do
    local name,x,z,dx,dz=table.unpack(lane)
    assert(stage[name].Slipway.CanCollide,"missing slip collision")
    for _,offset in {-6,0,6} do
        for i=.5,23.5 do
            surface(x+i*dx+offset*dz,z+i*dz+offset*dx,.1-i*10/24,name)
        end
    end
end
for x=195.25,203.75,.5 do
    for z=603,617 do surface(x,z,.1,"Pier bell") end
end
for x=-230,194,4 do surface(x,610,.1,"Timber pier") end
for z=425,593,4 do surface(-220,z,.1,"Pier approach") end
for z=627,635 do surface(106,z,.1,"Tideglass approach") end
for z=627,641 do surface(154,z,.11,"Sparring deck") end
local stop=world.QuestObjects.PierDelivery
local prompt=stop:FindFirstChildWhichIsA("ProximityPrompt")
assert(stop.Position==V(180,4,610) and stop:GetAttribute("DeliveryStop")=="PierDelivery"
    and prompt and prompt.Enabled and prompt.MaxActivationDistance>=10,"delivery unreachable")
assert(not workspace:Blockcast(CFrame.new(133,5,610),V(2,9,9),V(70,0,0),solids),"delivery lane blocked")
return {samples=samples}
