-- Read-only server check once the paired Overworld has finished loading.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0,"Run in the disposable Overworld rehearsal")
assert(workspace:GetAttribute("LocalSustainedPrototype")==true,"Local rehearsal flag missing")
local world=workspace.ScreamSimulatorWorld
local stadium=world.Map10Finishing.Stadium
local skyline=world.OverworldSkyline
local v=Vector3.new
local function close(a,b) return math.abs(a-b)<.003 end
local function top(p) return p.Position.Y+p.Size.Y/2 end
local function bottom(p) return p.Position.Y-p.Size.Y/2 end
local west=world.CentralGardenTerrace1
local south=world.CentralGardenTerrace2
local wall=west.Position.X-west.Size.X/2
local edge=south.Position.Z+south.Size.Z/2
local test=RaycastParams.new()
test.FilterType=Enum.RaycastFilterType.Include
test.RespectCanCollide=true
local function surface(p)
    return workspace:Raycast(p+v(0,.5,0),v(0,-1,0),test)
end
local cuts,checks=0,0
for _,side in {1,3} do
    local bank=world.MasterOverworld["Anthem gallery "..side]
    local terrace=side==1 and south or west
    local function distance(pos)
        return side==1 and pos.Z-edge or wall-pos.X
    end
    for _,p in bank:GetChildren() do
        -- Test the true convex corners. A wedge bounding box would extend
        -- across the wall even when its sloping face touches it exactly.
        for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
            if p:IsA("WedgePart") and y>z then continue end
            local corner=p.CFrame*(v(x,y,z)*p.Size/2)
            assert(distance(corner)>-.005,p.Name.." buried under garden")
        end end end
        if p.CanCollide and p:IsA("WedgePart") then
            local lip=p.Position+v(0,p.Size.X/2,0)
            assert(close(distance(lip),0),"Gap at cut end "..p.Name)
            local outward=side==1 and v(0,0,.16) or v(-.16,0,0)
            test.FilterDescendantsInstances={p}
            assert(surface(lip+outward) and not surface(lip-outward),"Seat runs through garden wall")
            test.FilterDescendantsInstances={terrace}
            assert(surface(v(lip.X,top(terrace),lip.Z)-outward),"Missing neighboring grass")
            cuts+=1
        end
        checks+=1
    end
end
assert(cuts==10,"Expected ten trimmed gallery ends")
local entrance=skyline.StadiumEntryFrieze
local marquee=skyline.StadiumMarquee
local title=marquee.LandmarkSign
local center=world.GardenArena.Position.Z
assert(close(entrance.Position.Z,center) and close(marquee.Position.Z,center),"Gate off the garden ramp axis")
assert(close(entrance.Position.Y-top(west),27) and close(entrance.Position.Y,marquee.Position.Y),"Raised stadium marquee and frieze changed height")
assert(close(skyline.StadiumEntryArchStone4.Position.Z,center)
    and close(skyline.StadiumEntryArchStone4.Position.Y-top(west),39.47654),"Keystone lost its original rise")
assert(title.Face==Enum.NormalId.Front and not title.AlwaysOnTop and marquee.CFrame.LookVector.X>.999
    and title.LandmarkTitle.Text=="AURELIA COLOSSEUM" and title.EncounterDetail.Text~="","Marquee or encounter text missing")
-- Both lines must remain on the outside of the frieze, with the original
-- small standoff that keeps their faces distinct at the approach.
local gap=marquee.Position.X-marquee.Size.Z/2-entrance.Position.X-entrance.Size.X/2
assert(gap>0 and gap<.05,"Marquee is detached or inside the frieze")
for i=0,2 do
    local reed=skyline["StadiumEntryReed"..i]
    assert(close(reed.Position.Z,center+(i-1)*3.2) and close(reed.Position.Y-top(west),39.4),"Stadium crest reed moved off the frieze")
end
for _,side in {-1,1} do
    local key="StadiumEntry"..side
    local base,post,cap=skyline[key.."Plinth"],skyline[key.."Stone"],skyline[key.."Seat"]
    assert(close(base.Position.Z,center+side*34) and close(post.Position.Z,base.Position.Z)
        and close(cap.Position.Z,base.Position.Z),"East gate pier off center")
    assert(close(post.Size.Y,19) and close(top(base)-bottom(post),.8)
        and close(top(post)-bottom(cap),.25),"Lost full-height gate support or masonry joint")
    local foot=skyline["StadiumEntryArchStone"..(side==1 and 0 or 8)]
    local low=foot.Position.Y-(math.abs(foot.CFrame.RightVector.Y)*foot.Size.X
        +math.abs(foot.CFrame.UpVector.Y)*foot.Size.Y)/2
    assert(top(cap)-low>.18 and math.abs(cap.Position.Z-foot.Position.Z)<2,
        "Springing stone detached from gate pier")
    test.FilterDescendantsInstances={side==-1 and west or south}
    for _,x in {-.49,.49} do for _,z in {-.49,.49} do
        assert(surface(base.CFrame*(v(x,-.5,z)*base.Size)),"Gate foundation not seated on lawn")
    end end
end
for i=0,1 do
    local base=stadium["StadiumButtress3_"..i.."Base"]
    assert(close(bottom(base),0) and close(base.Position.X+base.Size.Z/2,wall),"Buried gallery buttress")
end
local sign=world.WestGardenGardensSign
test.FilterDescendantsInstances={stadium,skyline}
for i=-4,4 do
    local origin=sign.CFrame*v(i*sign.Size.X/9,0,-sign.Size.Z/2)
    assert(not workspace:Raycast(origin,sign.CFrame.LookVector*10,test),"Garden sign hidden by stadium")
end
local road,landing=world.CoastalWalk,world.PierLanding
assert(road.Material==landing.Material and road.Color==landing.Color,"Pier paving breaks at the join")
assert(close(landing.Position.X+landing.Size.X/2,road.Position.X-road.Size.X/2))
assert(close(landing.Position.X-landing.Size.X/2,world.DockMain.Position.X-world.DockMain.Size.X/2))
-- Court facing never participates in movement or hit detection, so test
-- the visible solids directly instead of casting against the floor below.
local court=world.MasterOverworld["Anthem court"]
local floor,ramp=world.ArenaFloor,world.GardenArena
local panels={floor}
local lines,keys=0,0
for _,part in court:GetChildren() do
    if part.Name=="Court wing" or part.Name=="Court mitre" then
        table.insert(panels,part)
    elseif part.Name=="Aisle line" or part.Name=="Aisle key" then
        if part.Name=="Aisle line" then lines+=1 else keys+=1 end
        for _,x in {-.5,.5} do for _,z in {-.5,.5} do
            local p=part.CFrame*(v(x,0,z)*part.Size)
            assert(Vector2.new(p.X-floor.Position.X,p.Z-floor.Position.Z).Magnitude>48,
                "An aisle marking entered the boss collar")
        end end
    end
end
assert(lines==8 and keys==8 and #panels==8,"Incomplete entrance paving")
for _,part in panels do
    assert(part.Material==ramp.Material and part.Color==ramp.Color,"Changed limestone at "..part.Name)
    assert(not part.CanCollide and not part.CanQuery and not part.CanTouch,"Court trim changes physics or spatial queries")
end
for _,p in {court["West approach"],court["North approach"],court["Coastal aisle"],world.CoastArena,
    world.WestGardenDescent} do
    assert(p.Material==ramp.Material and p.Color==ramp.Color,"Aisle paving mismatch at "..p.Name)
end
local toe=ramp.CFrame*v(0,ramp.Size.Y/2,ramp.Size.Z/2)
local reveal=court["Anthem reveal"]
assert(math.abs(toe.X-reveal.Position.X)>=reveal.Size.Y/2-.002,"Dark ring crosses the ramp mouth")
local pavingSamples=0
for x=-107.7,108,3 do for z=-107.3,108,3 do
    local q=floor.Position+v(x,0,z)
    local expected=math.abs(x)+math.abs(z)<108*math.sqrt(2) and (q.X<wall or q.Z>edge)
    local count=0
    for _,p in panels do
        local a=p.CFrame:PointToObjectSpace(q)
        local h=p.Size/2
        if math.abs(a.X)<h.X and math.abs(a.Y)<h.Y and math.abs(a.Z)<h.Z
            and (not p:IsA("WedgePart") or a.Y<=a.Z) then count+=1 end
    end
    assert(count==(expected and 1 or 0),"Missing or overlapping court stone at "..tostring(q))
    pavingSamples+=1
end end
local params=OverlapParams.new()
params.RespectCanCollide=true
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={stadium,skyline,world.MasterOverworld["Anthem gallery 0"],
    world.MasterOverworld["Anthem gallery 1"],world.StallCounter3,world["StallPost312"],world["StallPost3-12"]}
for _,p in {road,landing,world.GardenWest} do
    local obstacles=workspace:GetPartBoundsInBox(CFrame.new(p.Position.X,top(p)+3,p.Position.Z),
        v(p.Size.X-.05,5.8,p.Size.Z-.05),params)
    assert(#obstacles==0,p.Name.." crosses "..tostring(obstacles[1]))
end
return {galleryParts=checks,cutRows=cuts,foundationCorners=8,signRays=9,clearRoutes=3,
    gardenPierHeight=skyline.StadiumEntry1Stone.Size.Y,gateAxis=center,marqueeGap=gap,
    pavingSamples=pavingSamples,aisleLines=lines}
