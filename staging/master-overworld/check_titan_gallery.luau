local RunService=game:GetService("RunService")
assert(RunService:IsStudio() and game.PlaceId==0 and game.GameId==0,
    "Titan gallery probe requires a local zero-ID Studio place")
local world=assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local stage=assert(world:FindFirstChild("MasterOverworld"))
local ruins=assert(stage:FindFirstChild("Titan Stadium"))
local modelName="Titan Stadium · raked gallery"
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={world}
params.RespectCanCollide=true
params.IgnoreWater=true
local ruinSight=RaycastParams.new()
ruinSight.FilterType=Enum.RaycastFilterType.Include
ruinSight.FilterDescendantsInstances={ruins}
ruinSight.RespectCanCollide=true
local function surface(point,top,bottom,filter)
    return workspace:Raycast(Vector3.new(point.X,top,point.Z),Vector3.new(0,bottom-top,0),filter or params)
end
local checks,galleries=0,0
for _,gallery in stage:GetChildren() do
    if gallery.Name~=modelName then continue end
    galleries+=1
    local rear=assert(gallery:FindFirstChild("Gallery parapet"))
    local coping=assert(gallery:FindFirstChild("Inscribed coping"))
    local frame=rear.CFrame*CFrame.new(0,-5.7,-72.3)
    local west=frame.Position.X>rear.Position.X
    local sills,nosings=0,0
    for _,trim in gallery:GetChildren() do
        if trim.Name~="Gallery entry sill" and trim.Name~="Silver aisle nosing" then continue end
        assert(not trim.CanCollide and not trim.CanTouch and not trim.CanQuery,"Aisle trim created a physical obstacle")
        local point=frame:PointToObjectSpace(trim.Position)
        assert(math.abs(math.abs(point.X)-12.7)<.01 and trim.Size.X<=2.4,"Aisle trim left the stair")
        if trim.Name=="Gallery entry sill" then
            assert(point.Y<.07 and math.abs(point.Z-54.8)<.01,"Entry sill lost its flush alignment")
            sills+=1
        else
            nosings+=1
        end
    end
    assert(sills==(west and 2 or 0) and nosings==(west and 6 or 0),"Aisle accents leaked or disappeared")
    assert(rear.CanCollide and coping.CanCollide and coping.Size.X>=rear.Size.X,"Gallery lost its rear coping")
    if west then
        local target=frame*Vector3.new(0,6,0)
        for _,x in {-7,0,7} do
            local eye=frame*Vector3.new(x,13.1,70)
            local obstruction=workspace:Raycast(eye,target-eye,ruinSight)
            assert(not obstruction,"Ruin obstructs Titan top-row view from "..tostring(eye))
        end
    end
    for row=0,5 do
        for _,side in {-1,1} do
            for _,step in {
                {56.35+row*2.6,1.45*(row+1)-.72,"Aisle half-step"},
                {57.65+row*2.6,1.45*(row+1),"Aisle landing"},
            } do
                local z,height,name=table.unpack(step)
                for _,edge in {-.8,0,.8} do
                    local point=frame*Vector3.new(side*12.7+edge,height,z)
                    local hit=surface(point,height+7.2,height-.15)
                    assert(hit and hit.Instance.Parent==gallery and hit.Instance.Name==name
                        and math.abs(hit.Position.Y-height)<.05,
                        string.format("Blocked or missing aisle at %s (%g,%g,%g)",tostring(point),side,row,z))
                    checks+=1
                end
            end
        end
        local height=1.45*(row+1)
        local seat=surface(frame*Vector3.new(0,height,57+row*2.6),height+6,height-.15)
        assert(seat and seat.Instance.Parent==gallery and seat.Instance.Name=="Cut-stone seating",
            "Seating was obscured or removed")
    end
    for _,side in {-1,1} do
        for _,z in {51,53,55} do
            local point=frame*Vector3.new(side*12.7,0,z)
            local hit=surface(point,7.2,-.15)
            assert(hit and not hit.Instance:IsDescendantOf(ruins) and math.abs(hit.Position.Y)<.15,
                "Side approach is blocked or unsupported at "..tostring(point))
        end
    end
end
assert(galleries==6 and checks==432,"Missing gallery or aisle samples")
local land=RaycastParams.new()
land.FilterType=Enum.RaycastFilterType.Include
land.FilterDescendantsInstances={assert(world:FindFirstChild("IslandCoreTitan")),assert(world:FindFirstChild("IslandCore1"))}
land.RespectCanCollide=true
local footings=0
for _,plinth in ruins:GetChildren() do
    if plinth.Name~="Stepped plinth" and plinth.Name~="Dressed stone plinth" and plinth.Name~="Ruined inscription beam" then continue end
    footings+=1
    for _,side in {-1,1} do
        for _,endSide in {-1,1} do
            local corner=plinth.CFrame*Vector3.new(side*(plinth.Size.X/2-.15),0,endSide*(plinth.Size.Z/2-.15))
            local hit=surface(corner,.1,-.2,land)
            assert(hit and math.abs(hit.Position.Y)<.05,"Ruin plinth overhangs island shelf")
        end
    end
end
assert(footings==8,"Titan ruin precinct lost a footing")
local floor=assert(stage:FindFirstChild("Titan Stadium · resonator floor"))
local field=assert(floor:FindFirstChild("Dressed resonator field"))
local rim=assert(floor:FindFirstChild("Resonator outer course"))
local road=assert(world:FindFirstChild("CoastArena"))
local encounter=assert(world:FindFirstChild("BossEncounters")):FindFirstChild("golem")
assert(encounter,"Missing Decibel Golem encounter")
assert(#floor:GetChildren()==18,"Unexpected Titan floor part count")
local function finishHeight(part)
    assert(part.Shape==Enum.PartType.Cylinder and part.CFrame.RightVector.Y>.999,
        "Resonator disc must be flat")
    return part.Position.Y+part.Size.X/2
end
local fieldTop,rimTop=finishHeight(field),finishHeight(rim)
local roadTop=road.Position.Y+road.Size.Y/2
local pipTop,pipRadius
for _,piece in encounter:GetChildren() do
    if piece.Name~="Boundary" then continue end
    local top=piece.Position.Y+piece.Size.Y/2
    assert(not pipTop or math.abs(top-pipTop)<.001,"Uneven boss boundary")
    pipTop=top
    local delta=piece.Position-field.Position
    local radius=Vector2.new(delta.X,delta.Z).Magnitude
    assert(not pipRadius or math.abs(radius-pipRadius)<.01,"Field not centered on boss boundary")
    pipRadius=radius
end
assert(pipTop and pipRadius,"Missing authoritative boss boundary")
local function checkHeights(outerTop,innerTop)
    assert(outerTop-roadTop>=.02 and innerTop-outerTop>=.015,"Road or outer course can pierce the decorative floor")
    assert(pipTop-innerTop>=.09,"Titan floor hides the boss boundary")
    assert(pipTop-.375+.44-innerTop>=.15,"Titan floor crowds committed warning height")
end
checkHeights(rimTop,fieldTop)
assert(not pcall(checkHeights,roadTop-.001,fieldTop),"Negative control accepted a road piercing the floor")
assert(not pcall(checkHeights,rimTop,pipTop+.001),"Negative control accepted a buried boss boundary")
assert(math.abs(field.Size.Y/2-(pipRadius+3.4))<.01 and math.abs(rim.Size.Y/2-(pipRadius+10))<.01,
    "Resonator bounds no longer clear the committed arena")
for _,part in floor:GetChildren() do
    assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery,
        "Resonator added physics or took over ground queries")
    if part~=field and part~=rim then
        for _,x in {-1,1} do
            for _,z in {-1,1} do
                local corner=part.CFrame*Vector3.new(x*part.Size.X/2,0,z*part.Size.Z/2)
                local delta=corner-field.Position
                local radius=Vector2.new(delta.X,delta.Z).Magnitude
                assert(radius>field.Size.Y/2 and radius<rim.Size.Y/2,"Decorative geometry entered the combat field or projected beyond the outer course")
            end
        end
    end
end
for x=-32,32,8 do
    for z=-32,32,8 do
        if x*x+z*z>pipRadius^2 then continue end
        local point=field.Position+Vector3.new(x,0,z)
        local hit=surface(point,fieldTop+.02,-.1)
        assert(hit and (hit.Instance.Name=="IslandCoreTitan" or hit.Instance.Name=="IslandCore1")
            and math.abs(hit.Position.Y)<.01,"Resonator replaced authoritative ground")
    end
end
print("PASS Titan floor composition, road and boundary clearance, unmodified ground and two red controls")
print(string.format("PASS %d Titan galleries, %d aisle checks, approaches and plinth support",galleries,checks))
