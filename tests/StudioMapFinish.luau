-- Server only, on the local paired Overworld. Sample the visible width of each
-- threshold against the active predicate and check the live staged hierarchy.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0 and game.GameId==0)
local world=workspace.ScreamSimulatorWorld
local stage=world.MasterOverworld
local rules=require(game.ReplicatedStorage.Shared.Config)
local V=Vector3.new
local result={shield=0,arrow=0,arbors=0,orders=0,checks=0,columns=0,crust=0}
local plates=stage["Meridian thresholds"]
local floor=RaycastParams.new()
floor.FilterType=Enum.RaycastFilterType.Include
floor.FilterDescendantsInstances={world}
floor.RespectCanCollide=true
local function trim(p)
    assert(p.Anchored and not p.CanQuery and not p.CanCollide and not p.CanTouch,p:GetFullName())
end
local center=rules.CityLayout.MasterArenaCenter
local north={}
for _,p in plates:GetChildren() do
    trim(p)
    assert(p.Enamel.Face==Enum.NormalId.Front and p.CFrame.LookVector.Y>.99 and not p.Enamel.Active)
    local combat=p.Name=="Crossing"
    if combat then result.arrow+=1 else result.shield+=1 end
    if math.abs(p.Position.X-center.X)<.1 and p.Position.Z<center.Z then north[p.Name]=true end
    assert(not p.Enamel:FindFirstChildOfClass("TextLabel"),"Unnecessary paving label")
    for _,x in {-1,0,1} do
        for _,y in {-1,0,1} do
            local pt=p.CFrame*V(x*p.Size.X/2,y*p.Size.Y/2,0)
            local foot=V(pt.X,19,pt.Z)
            assert(rules.InArena(foot)==combat,p.Name.." disagrees with the server at "..tostring(foot))
            local hit=workspace:Raycast(foot,V(0,-4,0),floor)
            assert(hit and pt.Y>=hit.Position.Y and pt.Y-hit.Position.Y<.56,"Unseated symbol "..tostring(foot))
            result.checks+=1
        end
    end
end
assert(north.Crossing and north.Refuge and result.arrow>=20 and result.shield>=10,"Missing threshold marks")
local furniture=RaycastParams.new()
furniture.FilterType=Enum.RaycastFilterType.Include
local arbors={}
for _,m in stage:GetChildren() do
    if m.Name=="Terrace loggia" then
        table.insert(arbors,m)
        assert(m["Polished seat"].CanCollide and m["Woven shade"].Position.Y>25)
        for _,p in m:GetChildren() do
            if p.CanCollide then
                assert(p.Position.Z-p.Size.Z/2>157 and p.Position.Z+p.Size.Z/2<174,"Furnishing blocks a lane")
            end
        end
    elseif m.Name:match("^Organ pipes ") then
        for _,p in m:GetChildren() do
            trim(p)
            if p.Name=="Column" then result.columns+=1 end
        end
    end
end
result.arbors=#arbors
furniture.FilterDescendantsInstances=arbors
furniture.RespectCanCollide=true
for _,p in stage["Market court"]:GetChildren() do
    trim(p)
    if p.Name=="Ordering lane" then
        assert(math.abs(p.Position.Z-p.Size.Z/2-125)<.01)
        local a=V(p.Position.X,19,111)
        assert(not workspace:Blockcast(CFrame.new(a),V(4,5,1),V(0,0,34),furniture))
        result.orders+=1
    end
end
for _,p in stage["Basalt flow"]:GetChildren() do
    trim(p)
    assert(p.Position.Y>32.71 and p.Position.Y<32.9)
    result.crust+=1
end
assert(result.arbors==2 and result.orders==3 and result.columns==48 and result.crust>=40)
local chain=stage["Astral Chains"]
local signs=0
for _,o in chain:GetDescendants() do
    if o:IsA("TextLabel") then
        assert(o.Text=="DEADLY WATER")
        signs+=1
    end
end
assert(signs==1 and world.DockShelter.DockShelterPlatform and stage["Coastal detail"])
return result
