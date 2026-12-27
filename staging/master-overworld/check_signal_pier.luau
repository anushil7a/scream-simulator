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
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
for _,road in layout.MapRoads do roads[road.name]=road end
local pier=layout.DeliveryStops[3].position
local beach=layout.Teleports.Beach
local samples=0
local function surface(x,z,y,name)
    local hit=workspace:Raycast(V(x,9,z),V(0,-24,0),solids)
    assert(hit,("no surface on %s at %.1f,%.1f"):format(name,x,z))
    assert(math.abs(hit.Position.Y-y)<.13,("bad grade %s at %.1f,%.1f: %.2f expected %.2f (%s)")
        :format(name,x,z,hit.Position.Y,y,hit.Instance.Name))
    local r=roads[name]
    assert(r and math.abs(r.x-x)<=r.width/2 and math.abs(r.z-z)<=r.depth/2,"map misses "..name)
    samples+=1
end
-- Slip sockets keep their offsets from the delivery stop even when the causeway moves.
for _,lane in {{"Beach slip",-22,-16,0,-1},{"Outer slip",-106,16,0,1},{"Bell slip",24,0,1,0}} do
    local name,x,z,dx,dz=table.unpack(lane)
    assert(stage[name].Slipway.CanCollide,"missing slip collision")
    for _,offset in {-6,0,6} do
        for i=.5,23.5 do
            surface(pier.X+x+i*dx+offset*dz,pier.Z+z+i*dz+offset*dx,.1-i*10/24,name)
        end
    end
end
for x=pier.X+15.25,pier.X+23.75,.5 do
    for z=pier.Z-7,pier.Z+7 do surface(x,z,.1,"Pier bell") end
end
assert(pier.X>beach.X and pier.Z>beach.Z+32,"Missing pier approach")
for x=beach.X-10,pier.X+14,4 do surface(x,pier.Z,.1,"Timber pier") end
for z=beach.Z+5,pier.Z-17,4 do surface(beach.X,z,.1,"Pier approach") end
for z=pier.Z+17,pier.Z+25 do surface(pier.X-74,z,.1,"Tideglass approach") end
for z=pier.Z+17,pier.Z+31 do surface(pier.X-26,z,.11,"Sparring deck") end
-- The deck can move independently of the NPC generator. Check the actual
-- fighter home and all patrol headings, including the pier-side seam.
local home
for _,model in residents do
    if model:GetAttribute("DisplayName")=="Tidekeeper apprentice · Lv 1" then
        assert(not home and model:GetAttribute("TrainingTier")=="rookie")
        home=model:GetAttribute("TrainingHome")
    end
end
local deck=assert(world:FindFirstChild("Tide-school sparring deck",true))
assert(home and (home-V(deck.Position.X,3.2,deck.Position.Z-5.5)).Magnitude<.05,"Apprentice off deck")
local radius=require(game.ReplicatedStorage.Shared.TrainingRules).RoamRadius
for i=0,71 do
    local a=math.rad(i*5)
    for step=0,radius,1 do
        local p=home+V(math.cos(a)*step,0,math.sin(a)*step)
        local floor=workspace:Raycast(p+V(0,4,0),V(0,-10,0),solids)
        assert(floor and math.abs(floor.Position.Y-.11)<.14,"Unsupported apprentice patrol at "..tostring(p))
    end
end
local stop=world.QuestObjects.PierDelivery
local prompt=stop:FindFirstChildWhichIsA("ProximityPrompt")
assert(stop.Position==pier and pier.Y==4 and stop:GetAttribute("DeliveryStop")=="PierDelivery"
    and prompt and prompt.Enabled and prompt.MaxActivationDistance>=10,"delivery unreachable")
assert(not workspace:Blockcast(CFrame.new(pier.X-47,5,pier.Z),V(2,9,9),V(70,0,0),solids),"delivery lane blocked")
return {samples=samples}
