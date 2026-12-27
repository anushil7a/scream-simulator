-- Run in a disposable solo Overworld Play server after the surveys appear.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local world=workspace.ScreamSimulatorWorld
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local links=world.MasterOverworld["Resonance Trail"]["Trail links"]
local v=Vector3.new
-- The runs must agree across the actual joints, not only within a ramp.
local stage=world.MasterOverworld
local surfaces=0
local function matched(p,road)
    assert(p.Color==road.Color and p.Material==road.Material,p:GetFullName().." changes the paving finish")
    surfaces+=1
end
for _,p in {world.GardenCoast,world.AcademyGarden,world.AcademyAmphitheatre,world.AcademySpine,
        stage.NexusCity.TempoLanding.Paving,world.CoastalWalk,world.PierLanding,world.SportsApproach} do
    matched(p,world.GardenNorth)
end
local coast,nexus=0,0
for _,p in stage["Stormbreak Coast approach"]:GetChildren() do
    if p.Name=="Limestone walk" then matched(p,world.GardenCoast);coast+=1 end
end
for _,p in stage["Nexus record walk"]:GetChildren() do
    if math.min(p.Size.X,p.Size.Z)>1 then matched(p,world.AcademyGarden);nexus+=1 end
end
assert(coast>0 and nexus>0)
matched(world.VolcanoBridgeSouth,world.VolcanoBridgeNorth)
matched(links["Stage aisle"],world.VolcanoBridgeNorth)
for _,p in links:GetChildren() do
    if p.Name=="Slate turn" then matched(p,world.VolcanoBridgeNorth) end
end
local floors=RaycastParams.new()
floors.FilterType=Enum.RaycastFilterType.Include
floors.FilterDescendantsInstances={world.AmphitheatrePlateau0,world.VolcanoPlateau0,world.VolcanoPlateau1,
    world.CentralGardenTerrace4,world.VolcanoBridgeNorth,world.VolcanoBridgeSouth,world.GardenCoast,world.AcademyGarden}
floors.RespectCanCollide=true
local counts={}
local samples=0
local function supported(p,point)
    local hit=workspace:Raycast(point+v(0,1,0),v(0,-2,0),floors)
    assert(hit and math.abs(hit.Position.Y-point.Y)<.28,p.Name.." above a gap at "..tostring(point))
    samples+=1
end
local last,first=false,false
local stones={}
local crossings=0
-- A navmesh test alone missed a decorative shard across the chain route.
for _,p in world.Map10Finishing.East:GetChildren() do
    if p.Name:match("^EastRim") or p.Name:match("^EastMineral") then
        for _,pad in links:GetChildren() do
            if pad.Name~="Summit trail" then continue end
            for _,height in {1,4,7} do
                local delta=p.CFrame:PointToObjectSpace(pad.Position+v(0,height,0))
                local half=p.Size/2
                assert(math.abs(delta.X)>half.X+2 or math.abs(delta.Z)>half.Z+2
                    or math.abs(delta.Y)>half.Y+2,p.Name.." covers summit trail")
            end
        end
    end
end
-- Test all four planar separating axes without assuming instance order.
local function separation(a,b)
    local function gap(axis,half)
        local reach=math.abs(axis:Dot(b.CFrame.RightVector))*b.Size.X/2
            +math.abs(axis:Dot(b.CFrame.LookVector))*b.Size.Z/2
        return math.abs(axis:Dot(b.Position-a.Position))-half-reach
    end
    return math.max(gap(a.CFrame.LookVector,a.Size.Z/2),gap(a.CFrame.RightVector,a.Size.X/2))
end
for _,p in links:GetChildren() do
    counts[p.Name]=(counts[p.Name] or 0)+1
    assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch and not p.CastShadow)
    local pos,size=p.Position,p.Size
    if p.Name=="GardenCoast line" or p.Name=="AcademyGarden line" then
        local deck=world[p.Name:match("^%S+")]
        local localPos=deck.CFrame:PointToObjectSpace(pos)
        assert(math.abs(localPos.Y-(size.Y+deck.Size.Y)/2)<.002,"Floating route line")
        assert(math.abs(localPos.Z)+size.Z/2<=deck.Size.Z/2 and math.abs(localPos.X)+size.X/2<deck.Size.X/2,
            "Route line extends through a junction")
        assert(p.CFrame.UpVector:Dot(deck.CFrame.UpVector)>.99999)
    end
    if p.Name=="Coral crossing" then
        assert(layout.InGardenPvpXZ(pos.X,pos.Z) and pos.Z>125 and pos.Z<150)
        assert(p.Color==Color3.fromRGB(195,88,73) and size.X<2,"Keep the PvP grass visible")
    end
    if p.Name=="Summit trail" then
        first=first or (pos-v(90,32,-133)).Magnitude<19
        last=last or (pos-v(214,32,-246)).Magnitude<5
        assert(pos.Z-size.Z/2>=-246,"Crossed into chain entry")
    end
    if p.Name=="Summit trail" or p.Name=="Survey stone" or p.Name=="South trail" or p.Name=="Crossing tread" then
        for _,other in stones do
            assert(math.max(separation(p,other),separation(other,p))>.1,p.Name.." has overlapping tops")
        end
        table.insert(stones,p)
    end
    if p.Shape==Enum.PartType.Cylinder then
        supported(p,pos-v(0,size.X/2,0))
    else
        for _,x in {-1,1} do
            for _,z in {-1,1} do
                supported(p,p.CFrame*v(x*size.X/2,-size.Y/2,z*size.Z/2))
            end
        end
    end
end
assert(first and last and counts["Summit trail"]>=18,"Broken chain departure route")
assert(counts["Coral crossing"]==8 and counts["Bridge edge"]==4 and counts["Brass turn"]==2)
assert(counts["AcademyGarden line"]==2 and counts["GardenCoast line"]==2)
assert(counts["Stage aisle"]==1 and counts["Survey stone"]==1 and counts["South trail"]>=11)
assert(not layout.InGardenPvpXZ(-9,125) and layout.InGardenPvpXZ(-9,137) and not layout.InGardenPvpXZ(-9,151))
-- These parts are intentionally nonqueryable. Compare oriented footprints
-- instead of relying on rays that would pass straight through the lava.
local east=world.Map10Finishing.East
for _,index in {0,6,12,17} do
    local base=links["Basalt crossing "..index]
    local width=base.Size.X
    local ledges,treads=0,0
    for _,p in links:GetChildren() do
        if p.Name~="Basalt lip" and p.Name~="Crossing tread" then continue end
        local localPos=base.CFrame:PointToObjectSpace(p.Position)
        if localPos.Magnitude>10 then continue end
        assert(base.CFrame.RightVector:Dot(p.CFrame.RightVector)>.9999)
        if p.Name=="Basalt lip" then
            ledges+=1
            assert(math.abs(math.abs(localPos.Z)-(base.Size.Z+p.Size.Z)/2)<.002)
            assert(p.Size.X==width and math.abs(localPos.X)<.002 and p.Position.Y+p.Size.Y/2>32.82)
            for _,stone in stones do
                assert(math.max(separation(p,stone),separation(stone,p))>.01,"Lip overlaps "..stone.Name)
            end
        else
            treads+=1
            assert(math.abs(localPos.Z)+p.Size.Z/2<base.Size.Z/2)
            assert(math.abs(localPos.X)+p.Size.X/2<width/2)
            assert(math.abs(localPos.Y-(p.Size.Y+base.Size.Y)/2)<.002,"Floating or buried tread")
        end
    end
    assert(ledges==2 and treads==3,"Missing raised crossing detail")
    for _,layer in {"Shoulder","Melt","Heart"} do
        for _,side in {-1,1} do
            local p=east["EastLava"..index..layer..(side>0 and "Return" or "")]
            local localPos=base.CFrame:PointToObjectSpace(p.Position)
            assert(p.Size.Z>1 and not p.CanCollide and base.CFrame.LookVector:Dot(p.CFrame.LookVector)>.9999)
            assert(math.abs(localPos.X)<.002 and p.Size.X<=width-1+.002)
            assert(math.abs(side*localPos.Z-p.Size.Z/2-5)<.002,"Lava is detached from or cutting through lip")
            for _,stone in stones do
                assert(math.max(separation(p,stone),separation(stone,p))>.01,"Lava obscures "..stone.Name)
            end
        end
    end
    crossings+=1
end
return {parts=#links:GetChildren(),footingSamples=samples,counts=counts,crossings=crossings,matchingFinishes=surfaces}
