-- Evaluate in a disposable zero-ID Studio Play server after the Overworld loads.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.GameId == 0 and game.PlaceId == 0,
    "Stormbreak approach probe requires a local zero-ID Studio server")

local world = assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage = assert(world:FindFirstChild("MasterOverworld"))
local approach = assert(stage:FindFirstChild("Stormbreak Coast approach"))
local road = assert(world:FindFirstChild("CoastalWalk"))
local volley = assert(world:FindFirstChild("BeachVolleySand"))
local V = Vector3.new

-- Court markings match the server's in-bounds rectangle and net-height rule.
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local bounds=layout.Volley
local tape=assert(world:FindFirstChild("VolleyTape"),"Missing net tension tape")
local net=world.VolleyNet
local top=tape.Position.Y+tape.Size.Y/2
assert(math.abs(top-net.Position.Y-net.Size.Y/2)<.001 and math.abs(top+1.2-bounds.minimumCrossingHeight)<.001,
    "Net tape conflicts with scoring height")
local poles,edges=0,0
local marked={X={},Z={}}
for _,p in world:GetChildren() do
    if p.Name=="VolleyPost" then
        poles+=1
        assert(math.abs(p.Position.X-tape.Position.X)<tape.Size.X/2+p.Size.X/2,"Gap to volleyball post")
    elseif p.Name=="VolleyBoundary" then
        local axis=p.Size.X>p.Size.Z and "Z" or "X"
        assert(not marked[axis][p.Position[axis]],"Duplicated scoring line")
        marked[axis][p.Position[axis]]=true
        edges+=1
        assert(p.Position[axis]==bounds.min[axis] or p.Position[axis]==bounds.max[axis],"Court line outside scoring boundary")
        assert(math.abs(p.Position.Y-volley.Position.Y-volley.Size.Y/2)<.01,"Court line detached")
    end
    if p:IsA("BasePart") and p.Name:match("^Volley") and p.Name~="VolleyPost" then
        assert(not p.CanTouch and not p.CanQuery and not p.CanCollide,"Volley art obstructs play")
    end
end
assert(poles==2 and edges==4,"Incomplete court")
local solids = RaycastParams.new()
solids.RespectCanCollide = true
solids.FilterType = Enum.RaycastFilterType.Include
solids.FilterDescendantsInstances = {world}
local routeArt = RaycastParams.new()
routeArt.RespectCanCollide = true
routeArt.FilterType = Enum.RaycastFilterType.Include
routeArt.FilterDescendantsInstances = {approach}
local ground = RaycastParams.new()
ground.RespectCanCollide = true
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.FilterDescendantsInstances = {approach}

local walk, signs = {}, 0
local expectedArrows = {["Garden landing wayfinder"]=45, ["Coast road wayfinder"]=0}
local verifiedSigns = {}
local function pointsLeft(arrow)
    local shaft
    for _, stroke in ipairs(arrow:GetChildren()) do
        if stroke:IsA("Frame") and (not shaft or stroke.Size.X.Offset > shaft.Size.X.Offset) then
            shaft = stroke
        end
    end
    if not shaft then return false end
    local above, below = false, false
    for _, stroke in ipairs(arrow:GetChildren()) do
        if stroke:IsA("Frame") and stroke.Position.X.Offset < shaft.Position.X.Offset then
            above = above or stroke.Position.Y.Offset < shaft.Position.Y.Offset
            below = below or stroke.Position.Y.Offset > shaft.Position.Y.Offset
        end
    end
    return above and below
end
for _, part in ipairs(approach:GetChildren()) do
    assert(part:IsA("BasePart") and part.Anchored and not part.CanTouch, part.Name)
    if part.Name == "Limestone walk" then
        table.insert(walk, part)
    end
    local gui = part:FindFirstChild("Stormbreak direction")
    if gui then
        assert(gui.Face == Enum.NormalId.Front and not gui.AlwaysOnTop and part.CFrame.LookVector.Z < -.99, part.Name)
        assert(gui.Destination.Text == "STORMBREAK COAST", part.Name)
        local angle = expectedArrows[part.Name]
        if angle then
            local arrow = gui:FindFirstChild("Arrow")
            assert(arrow and pointsLeft(arrow) and math.abs(arrow.Rotation-angle)<=10,
                part.Name .. " points away from the intended turn")
            local headContact = V(part.Position.X, 4.8, part.Position.Z)
            local hit = workspace:Raycast(headContact+V(0,0,-1), V(0,0,2), routeArt)
            assert(hit and hit.Instance == part, part.Name .. " must meet the avatar's upper body")
            verifiedSigns[part.Name] = true
        end
        signs += 1
    end
    if gui or part.Name == "Cedar sign post" then
        local ahead = part.CFrame.LookVector
        local hit = workspace:Raycast(part.Position + ahead, -ahead * 2, routeArt)
        assert(part.CanCollide and hit and hit.Instance == part, part.Name .. " should make physical contact")
        local support = workspace:Raycast(V(part.Position.X, .5, part.Position.Z), V(0, -2, 0), ground)
        assert(support and not support.Instance:IsDescendantOf(approach), part.Name .. " needs existing ground")
        if not gui then
            assert(math.abs(part.Position.Y-part.Size.Y/2-support.Position.Y)<.04, part.Name .. " must meet the ground")
        end
    else
        assert(not part.CanCollide and not part.CanQuery, part.Name .. " must not affect movement or beams")
    end
end
assert(#walk > 0, "Approach needs a visible walk")
for name in pairs(expectedArrows) do
    assert(verifiedSigns[name], "Missing " .. name)
end

local function paved(x, z)
    for _, part in ipairs(walk) do
        local localPoint = part.CFrame:PointToObjectSpace(V(x, part.Position.Y, z))
        local size = part.Size
        -- Flat wedges use local X for thickness and rise toward local +Z.
        if math.abs(localPoint.Y) <= size.Y/2+.002 and math.abs(localPoint.Z) <= size.Z/2+.002
            and localPoint.Y <= localPoint.Z*size.Y/size.Z+.002 then return true end
    end
    return false
end

local joinZ = road.Position.Z-road.Size.Z/2
local stations = {
    V(-9,0,204), V(-9,0,213), V(-2,0,223), V(13,0,231),
    V(21,0,239), V(27,0,250), V(35,0,joinZ),
}
local ramp = world.GardenCoast
local foot = ramp.CFrame * V(0,ramp.Size.Y/2,ramp.Size.Z/2)
assert((foot-stations[1]).Magnitude < .05, "Garden ramp misses the coastal walk")
local floorSamples = 0
for i=1,#stations-1 do
    local first, last = stations[i], stations[i+1]
    local direction = (last-first).Unit
    local side = V(direction.Z,0,-direction.X)
    for _, radius in {-3, 0, 3} do
        for step=1,15 do
            local point = first:Lerp(last, (step-.5)/15)+side*radius
            point = V(point.X, 0, math.min(point.Z, joinZ-.03))
            assert(paved(point.X, point.Z), "Paving seam at " .. tostring(point))
            local floor = workspace:Raycast(point+V(0,2,0), V(0,-3,0), solids)
            assert(floor and not floor.Instance:IsDescendantOf(approach) and math.abs(floor.Position.Y)<.17,
                "Existing ground missing at " .. tostring(point))
            floorSamples += 1
        end
        for _, height in {1.1,3.5} do
            local start = first+side*radius+V(0,height,0)
            assert(not workspace:Raycast(start, last-first, solids), "New obstruction in walk at " .. tostring(start))
        end
    end
end

local east = volley.Position.X+volley.Size.X/2
for z=volley.Position.Z-volley.Size.Z/2,volley.Position.Z+volley.Size.Z/2 do
    assert(not paved(east,z), "Paving enters the volleyball court")
end
for x=stations[#stations].X-4,stations[#stations].X+4 do
    assert(paved(x,joinZ-.02) and not paved(x,joinZ+.02), "Paving must finish at the shore road edge")
end
-- CoastalWalk is visual. Check the real shelf underneath, including the
-- western corner where the shortened boardwalk turns onto the causeway.
local roadSamples=0
for x=road.Position.X-road.Size.X/2+1,road.Position.X+road.Size.X/2-1,2 do
    for z=joinZ+1,joinZ+road.Size.Z-1,4 do
        local hit=workspace:Raycast(V(x,.35,z),V(0,-.55,0),solids)
        assert(hit and hit.Instance~=road,("Unsupported CoastalWalk at %d,%d"):format(x,z))
        roadSamples+=1
    end
end
local shade=assert(stage:FindFirstChild("Breakwater shade"))
ground.FilterDescendantsInstances={approach,shade}
local bases,sails,fronds=0,0,0
for _,part in shade:GetDescendants() do
    if not part:IsA("BasePart") then continue end
    assert(part.Anchored and not part.CanTouch and part.CanCollide==part.CanQuery)
    if part.Name=="Date palm" or part.Name=="Bench foot" or part.Name=="Sail mast" then
        local base=part.Position-V(0,part.Size.Y/2,0)
        local hit=workspace:Raycast(base+V(0,.2,0),V(0,-.4,0),ground)
        assert(part.CanCollide and hit and not hit.Instance:IsDescendantOf(shade) and math.abs(hit.Position.Y-base.Y)<.01)
        bases+=1
    elseif part.Name=="Shade sail" then
        assert(not part.CanQuery and part.Position.Y>10)
        sails+=1
    elseif part.Parent.Name=="Beach fronds" then
        assert(not part.CanQuery)
        fronds+=1
    end
end
assert(bases==18 and sails==12 and fronds==8)
-- Walk west of the playable court, then across the south edge of the canopies.
local west = bounds.playerMin.X-5
local north = bounds.playerMin.Z
for _,leg in {{V(west,3,north),V(0,0,joinZ-north)},{V(west-100,3,joinZ-2),V(112,0,0)}} do
    assert(not workspace:Blockcast(CFrame.new(leg[1]),V(8,5,8),leg[2],solids),"Beach through route blocked")
end
-- Sweep the entire timed sprint, including the finish marker. Wandering
-- residents are not part of the permanent path geometry.
local first,last
for _,marker in layout.QuestMarkers do
    if marker.id=="BoardwalkStart" then first=marker.position end
    if marker.id=="PierFinish" then last=marker.position end
end
local static=RaycastParams.new()
local residents={}
for _,model in world:GetChildren() do
    if model:GetAttribute("NpcId") then table.insert(residents,model) end
end
static.IncludeInstances={world,workspace.Terrain}
static.ExcludeInstances=residents
static.RespectCanCollide=true
local leg=last-first
assert(leg.X>0 and leg.Z==0 and first.Z==road.Position.Z)
local obstacle=workspace:Blockcast(CFrame.new(first.X-4,3.5,first.Z),V(2,6,16),leg+V(8,0,0),static)
assert(not obstacle,obstacle and "Sprint blocked by "..obstacle.Instance:GetFullName())
return {continuousFloorSamples=floorSamples, roadSamples=roadSamples, clearVolley=true, sprintLength=leg.Magnitude,
    coastalRoadJoin=true, physicalSigns=signs}
