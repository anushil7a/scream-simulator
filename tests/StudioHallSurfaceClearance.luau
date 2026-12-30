-- Run in the server DataModel of a local Hall playtest.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)
local arena = assert(workspace:FindFirstChild("Hall", true))
local board=assert(arena:FindFirstChild("ApronEntrySign"))
local mast=assert(arena:FindFirstChild("ApronSignPost"))
local rail=assert(arena:FindFirstChild("ApronSignRail"))
local posts=0
for _,p in arena:GetChildren() do
    if p.Name=="ApronSignPost" then posts+=1 end
end
assert(posts==1 and mast.CanCollide and mast.Position.X+mast.Size.X/2 < -arena.TrainingPortalDeck.Size.X/2,"Keep one mast outside the approach")
assert(math.abs(mast.Position.Y-mast.Size.Y/2)<.001 and math.abs(mast.Position.Z-board.Position.Z)<.001)
assert(math.abs(mast.Position.Y+mast.Size.Y/2-rail.Position.Y+rail.Size.Y/2)<.001 and not rail.CanQuery)
assert(math.abs(rail.Position.Y+rail.Size.Y/2-board.Position.Y+board.Size.Y/2)<.001)
-- Check the painted junctions independently of unobstructed walking routes.
local function mark(name, side, half)
    for _, p in arena:GetChildren() do
        if p.Name == name and p.Position.X * side > 0 and (not half or p.Position.Z * half > 0) then
            assert(not p.CanCollide and not p.CanTouch and not p.CanQuery)
            local floor = arena.ArenaFloor
            local height = p.Position.Y + p.Size.Y/2 - floor.Position.Y - floor.Size.Y/2
            assert(math.abs(height - .065) < .001, name .. " paint height " .. height)
            return p
        end
    end
    error("Missing " .. name)
end
local function join(a,b)
    local gap = (a.Position-b.Position):Abs() - (a.Size+b.Size)/2
    assert(math.abs(math.max(gap.X,gap.Z)) < .001 and math.min(gap.X,gap.Z) <= -1,
        a.Name .. "/" .. b.Name .. " gap or overlap " .. tostring(gap))
end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={arena}
local lane=mark("CenterLane",-1,1)
local hit=workspace:Blockcast(CFrame.new(lane.Position.X,3,mast.Position.Z+10),Vector3.new(4,5,2),Vector3.new(0,0,-20),params)
assert(not hit,"West approach blocked by "..(hit and hit.Instance.Name or ""))
for _, side in {-1,1} do
    local outer = mark("TrainingLane",side)
    local turn = mark("TrainingTurn",side)
    for _, half in {-1,1} do
        local cross = mark("BayCrossing",side,half)
        local center = mark("CenterLane",side,half)
        join(cross,outer)
        join(cross,center)
        if half > 0 then join(center,turn) end
        assert(math.min(center.Size.X,cross.Size.Z,outer.Size.X,turn.Size.Z) >= 1.5)
    end
    join(turn,outer)
    assert(mark("SideTrack",side).Size.X >= 2)
end
local stage = arena.ConcertStage
local gallery = arena.WestGallery
-- The graphics on the side routes are non-queryable. A successful Blockcast
-- alone misses boards and posts cutting through a passing avatar.
local sideChecks=0
for _,lanePart in arena:GetChildren() do
    if lanePart.Name~="TrainingTurn" and lanePart.Name~="TrainingLane" then continue end
    local turn=lanePart.Name=="TrainingTurn"
    for _,p in arena:GetChildren() do
        if p.Name~="TrainingDirection" and p.Name~="TrainingSignPost" then continue end
        local d=(p.Position-lanePart.Position):Abs()-p.Size/2
        local dx=d.X-(if turn then lanePart.Size.X/2 else 0)
        local dz=d.Z-(if turn then 0 else lanePart.Size.Z/2)
        assert(dx>=2 or dz>=2 or p.Position.Y-p.Size.Y/2>=6,"Sign intersects blue route")
        sideChecks+=1
    end
end
assert(sideChecks==64)
-- Players reading a Front sign look along +Z. At that angle +X appears
-- on the left. Project the destination onto the reader's own right axis.
local turnArrows,readable=0,0
for _,p in arena:GetChildren() do
    if p.Name~="TrainingDirection" then continue end
    local gui=assert(p:FindFirstChildOfClass("SurfaceGui"))
    local towardSign=-p.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face))
    assert(towardSign.Z>.99,"Return sign turned away from incoming players")
    local laneX=math.sign(p.Position.X)*(arena.ArenaFloor.Size.X/2-30)
    for _,setback in {12,30,45} do
        local eye=Vector3.new(laneX,5,p.Position.Z-setback)
        for _,offset in {-7,0,7} do
            local target=p.Position+Vector3.xAxis*offset
            assert(not workspace:Raycast(eye,target-eye,params),"Cover masks an edge of the return sign")
            readable+=1
        end
    end
    if p.Position.Z<arena.ProtectedHallSpawn.Position.Z then continue end
    local toGate=arena.TrainingPortalDeck.Position-p.Position
    local arrow=if toGate:Dot(towardSign:Cross(Vector3.yAxis))>0 then "→ " else "← "
    local valid=false
    for _,label in gui:GetChildren() do
        if label:IsA("TextLabel") and label.Text:sub(1,#arrow)==arrow then valid=true end
    end
    assert(valid,"Arrow points away from the protected portal")
    turnArrows+=1
end
assert(readable==72 and turnArrows==2,"Check all eight side signs and both return corners")
local display=stage.DisplayCabinet
assert(math.abs(display.Position.Z-display.Size.Z/2-stage.StageBack.Position.Z-stage.StageBack.Size.Z/2)<.001,
    "Stage display detached from back wall")
assert(math.abs(display.Position.Z+display.Size.Z/2-stage.DisplayFace.Position.Z+stage.DisplayFace.Size.Z/2)<.001,
    "Stage screen detached from cabinet")
assert(math.abs(arena.HallSign.Position.Z-arena.HallSign.Size.Z/2+arena.ArenaFloor.Size.Z/2-2)<.001,
    "Hall title detached from north wall")
local checks, failures = 0, {}
local function check(part, clearance)
    checks += 1
    assert(not part.CanCollide and not part.CanQuery and not part.CanTouch)
    if clearance < 0.02 then
        table.insert(failures, part:GetFullName() .. " gap=" .. tostring(clearance))
    end
end

local function stack(lower,upper)
    local seam=upper.Position.Y-upper.Size.Y/2-(lower.Position.Y+lower.Size.Y/2)
    assert(math.abs(seam)<.001,upper:GetFullName().." stacked seam "..seam)
end
stack(stage.StageFoundation,stage.StageBack)
assert(math.abs(stage.StageApron.Position.Z-stage.StageApron.Size.Z/2
    -stage.StageBack.Position.Z-stage.StageBack.Size.Z/2)<.001,"Stage apron intersects rear wall")
local edge=require(game.ReplicatedStorage.Shared.ResonanceLayout).Hall.width/2
for _,stand in {gallery,arena.EastGallery} do
    local tiers,aisles={},0
    for _,part in stand:GetChildren() do
        if part.Name=="GalleryTier" then table.insert(tiers,part) end
        if part.Name=="GalleryAisle" then
            aisles+=1
            local center = (stand:FindFirstChild("GalleryCap") or stand.AcousticLedger).Position.Z
            assert(math.abs(math.abs(part.Position.Z-center)-58.5)+part.Size.X/2<2.5,"Aisle overlaps seat bank")
            assert(part.Anchored and not part.CanQuery and not part.CanTouch and not part.CanCollide)
            for _,z in {-1,1} do
                for _,y in {-1,1} do
                    local corner=part.CFrame:PointToWorldSpace(Vector3.new(0,y*part.Size.Y/2,z*part.Size.Z/2))
                    assert(math.abs(corner.X)>edge,"Aisle entered the combat floor")
                end
            end
        end
    end
    table.sort(tiers,function(a,b)return a.Position.Y<b.Position.Y end)
    assert(#tiers==3 and aisles==2)
    for i=2,3 do
        stack(tiers[i-1],tiers[i])
        local face=tiers[i].Seating
        assert(not face.Active and not face.AlwaysOnTop and #face:GetChildren()==14)
        assert(Vector3.FromNormalId(face.Face).X*tiers[i].Position.X<0,"Seats facing away from players")
    end
end
local cap, trim = gallery.GalleryCap, gallery.GalleryFascia
check(trim, trim.Position.X + trim.Size.X/2 - (cap.Position.X + cap.Size.X/2))
check(trim, (cap.Size.Z - trim.Size.Z)/2 - math.abs(cap.Position.Z - trim.Position.Z))
for _, part in stage:GetChildren() do
    if part.Name ~= "ColumnFascia" then continue end
    for _, column in stage:GetChildren() do
        if column.Name == "CanopyColumn" and column.Position.X == part.Position.X then
            check(part, part.Position.Z + part.Size.Z/2 - (column.Position.Z + column.Size.Z/2))
        end
    end
end
local function top(disk)
    return disk.Position.Y + disk.Size.X/2
end
for _, bay in arena:GetChildren() do
    local rim = bay:FindFirstChild("RecordOuter")
    if not rim then continue end
    check(bay.RecordGroove, top(bay.RecordGroove) - top(rim))
    check(bay.RecordInner, top(bay.RecordInner) - top(bay.RecordGroove))
    check(bay.RecordLabel, top(bay.RecordLabel) - top(bay.RecordInner))
    for _, lane in arena:GetChildren() do
        if lane.Name ~= "CenterLane" then continue end
        local delta = lane.Position - rim.Position
        if math.abs(delta.X) < rim.Size.Z/2 and math.abs(delta.Z) < (lane.Size.Z + rim.Size.Z)/2 then
            check(rim, top(rim) - (lane.Position.Y + lane.Size.Y/2))
        end
    end
end
assert(checks == 39, "Unexpected Hall surface coverage " .. checks)
assert(#failures == 0, table.concat(failures, "\n"))
-- Each driver and header should touch its own cabinet or raised baffle.
local mounted = 0
for _, part in arena:GetDescendants() do
    local cone = part.Name == "SpeakerCone"
    if not cone and part.Name ~= "SpeakerHeader" then continue end
    local gap = math.huge
    if not cone then
        assert(not part.CanQuery and not part.CanTouch and not part.CanCollide)
        local seated = false
        for _, body in part.Parent:GetChildren() do
            if body.Name ~= "SpeakerCover" then continue end
            local d = part.Position - body.Position
            if math.abs(d.X) > .001 or math.abs(d.Z) > .001 then continue end
            local lip = (part.Size - body.Size)/2
            local setback = body.Size.Y/2 - d.Y
            assert(lip.X >= .05 and lip.X <= .12 and lip.Z >= .16 and lip.Z <= .22)
            assert(setback > part.Size.Y/2 and setback + part.Size.Y/2 < body.Size.Y*.07)
            seated = true
        end
        assert(seated, "Missing wraparound trim " .. part:GetFullName())
        mounted += 1
        continue
    end
    local thickness = part.Size.X
    for _, body in part.Parent:GetChildren() do
        if (body.Name == "SpeakerCover" or body.Name == "Baffle") and body.Position.X == part.Position.X then
            local distance = math.abs(body.Position.Z - part.Position.Z)
            gap = math.min(gap, distance - (body.Size.Z + thickness)/2)
        end
    end
    assert(gap <= .001 and gap > -thickness/2, "Floating or buried " .. part:GetFullName())
    mounted += 1
end
local layout = require(game.ReplicatedStorage.Shared.ResonanceLayout)
local originals=0
for _,item in layout.Speakers do if not item.role then originals+=1 end end
assert(originals==46 and mounted==3*originals)
-- Regression: the old mast blocked retreat from just past the line to west cover.
local approach=Vector3.new(0,3,layout.Apron.startZ-9)
local pocket=Vector3.new(-28,3,layout.Hall.depth/2-47)
assert(not workspace:Blockcast(CFrame.new(approach),Vector3.new(4,5,4),pocket-approach,params),"West cover route obstructed")
local vinyl=arena.ArenaFloor.VinylInlays
assert(not vinyl.Active and not vinyl.AlwaysOnTop and vinyl.Face==Enum.NormalId.Top)
local floor=arena.ArenaFloor
assert(vinyl.CanvasSize==Vector2.new(floor.Size.Z,floor.Size.X),"Top canvas axes reversed")
local rings,ticks,cuts={},0,{WingCut=0,HomeCut=0,PushCut=0}
local approachZ=0
for _,bay in layout.Bays do
    if bay.x==0 and bay.z>approachZ then approachZ=bay.z end
end
for _,marking in vinyl:GetChildren() do
    local x=marking.Position.Y.Offset-floor.Size.X/2
    local z=floor.Size.Z/2-marking.Position.X.Offset
    if cuts[marking.Name] then
        cuts[marking.Name]+=1
        assert(math.abs(x)<floor.Size.X/2-4 and math.abs(z)<floor.Size.Z/2-4)
        assert(not workspace:Raycast(Vector3.new(x,16,z), Vector3.new(0,-15,0),params),"Covered lane arrow")
    elseif marking.Name=="FaderTick" then
        assert(math.abs(x)-marking.Size.Y.Offset/2>19 and z>approachZ+52 and z<approachZ+76,"Fader crosses route or groove")
        ticks+=1
    else
        assert(marking.Size.X.Offset<=layout.OuterGroove*2,"Groove exceeds available cover pocket")
        local key=x..","..z
        rings[key]=(rings[key] or 0)+1
    end
end
assert(cuts.WingCut==4 and cuts.HomeCut==8 and cuts.PushCut==4)
assert(ticks==10 and #vinyl:GetChildren()==2*#layout.Bays+ticks+16)
for _,bay in layout.Bays do
    assert(rings[bay.x..","..bay.z]==2,"Grooves off record center")
end
local pipes,meters=0,0
for _,part in arena:GetDescendants() do
    if part.Name=="Resonator" then
        stack(stage.Canopy,part)
        local offset=(part.Position-stage.Canopy.Position):Abs()+part.Size/2
        assert(offset.X<=stage.Canopy.Size.X/2 and offset.Z<=stage.Canopy.Size.Z/2,"Pipe off roof")
        assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
        pipes+=1
    elseif part.Name=="SpeakerCover" and part:FindFirstChild("Marquee") then
        local face=part.Marquee
        assert(face.Face==Enum.NormalId.Back and not face.Active and not face.AlwaysOnTop and face.MaxDistance==180)
        if part.Position.Z>approachZ then
            for _,strip in face:GetChildren() do
                assert(strip.Position.X.Scale+strip.Size.X.Scale<.35 or strip.Position.X.Scale>.65,"Meter hides driver")
            end
        end
        meters+=1
    end
end
assert(pipes==7 and meters==6,"Missing arrival trim")
local towers=0
for _,p in stage:GetChildren() do
    if p.Name~="SoundTower" then continue end
    towers+=1
    local radius=Vector2.new(p.Size.X,p.Size.Z).Magnitude/2
    assert(math.abs(p.Position.X)-radius>layout.Hall.width/2 or math.abs(p.Position.Z)-radius>layout.Hall.depth/2)
    assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Position.Y-p.Size.Y/2<=-50)
    assert(not p.Marquee.Active and not p.Marquee.AlwaysOnTop)
end
assert(towers==22,"Missing venue skyline")
local roofs=0
for _,roof in stage:GetChildren() do
    if roof.Name~="TowerCrown" and roof.Name~="TowerStep" then continue end
    assert(roof.Anchored and not roof.CanCollide and not roof.CanTouch and not roof.CanQuery,"Solid skyline roof")
    local supported=false
    for _,tower in stage:GetChildren() do
        if tower.Name~="SoundTower" then continue end
        local offset=tower.CFrame:PointToObjectSpace(roof.Position)
        if math.abs(offset.Y-(roof.Size.Y+tower.Size.Y)/2)<.001
            and math.abs(offset.X)*2+roof.Size.X<=tower.Size.X and math.abs(offset.Z)*2+roof.Size.Z<=tower.Size.Z
            and roof.CFrame.LookVector:Dot(tower.CFrame.LookVector)>.999 then supported=true end
    end
    assert(supported,"Unseated skyline roof")
    roofs+=1
end
assert(roofs==6,"Missing stepped skyline")
local faces={}
for _,gui in arena.MixingDesk:GetChildren() do
    if gui:IsA("SurfaceGui") then
        assert(not gui.Active and not gui.AlwaysOnTop,"Desk display intercepts combat")
        faces[gui.Face]=true
    end
end
assert(faces[Enum.NormalId.Front] and faces[Enum.NormalId.Back],"Missing desk face")
local lights,printed,drivers,fronts=0,0,0,0
for _,gui in arena:GetDescendants() do
    if gui.Name=="DriverFace" then
        local cap=gui.Parent
        local outward=cap.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face))
        local hit=workspace:Raycast(cap.Position,-outward*1.2,params)
        assert(hit and hit.Instance.Name=="SpeakerCover","Driver face points into cover")
        assert(gui.MaxDistance==125 and not gui.Active and not gui.AlwaysOnTop)
        assert(gui.VoiceCoil and gui.Surround and gui.Dome)
        drivers+=1
    end
    if gui.Name=="SpeakerCover" then
        local found=false
        for _,face in gui:GetChildren() do
            if not face:IsA("SurfaceGui") or not face:FindFirstChild("FaderWell") then continue end
            -- A meter on the reverse may share the orientation of an entrance
            -- meter. Only count the face on the actual diaphragm side.
            local dir=gui.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face.Face))
            for _,part in gui.Parent:GetChildren() do
                if part.Name~="DustCap" then continue end
                local delta=part.Position-gui.Position
                if math.abs(delta.X)>.01 or math.abs(delta:Dot(dir)-gui.Size.Z/2-.17)>.01 then continue end
                assert(face.EdgeRail and (face:FindFirstChild("MeterPrint") or face:FindFirstChild("MeterSegment")))
                assert(face.MaxDistance==180 and not face.Active and not face.AlwaysOnTop)
                found=true;break
            end
        end
        assert(found,"Missing driver-side meter")
        fronts+=1
    end
    if gui:IsA("SurfaceGui") and gui:GetAttribute("BayCode") and gui.Name~="RecordBadge" and gui.Name~="ArrayMeters" then
        local body=gui.Parent
        assert(body.Name=="SpeakerCover" or body.Name=="DuelBaffle" or body.Name=="StageAmplifier")
        assert(not gui.Active and not gui.AlwaysOnTop and gui.MaxDistance==180)
        assert(gui.EdgeRail and gui.FaderWell and gui.VoiceCoil and gui.BaySymbol and gui.RowBar)
        local n=0
        for _,child in gui:GetChildren() do
            if child.Name=="DriverRim" then
                n+=1
                assert(math.abs(child.Size.X.Scale*body.Size.X-child.Size.Y.Scale*body.Size.Y)<.001,"Stretched driver")
            end
        end
        assert(n==2)
        printed+=1
    end
    if not gui:IsA("SurfaceGui") or gui.Name~="Marquee" then continue end
    local owner=gui.Parent.Name
    if owner=="TrainingReturnMarquee" or owner=="MixingDesk" or owner=="SoundTower" or owner=="TowerCrown" then
        assert(not gui.Active and not gui.AlwaysOnTop,"Display masks a fighter")
        lights+=#gui:GetChildren()
    end
end
assert(printed==86 and fronts==46 and drivers==92,"Missing venue artwork")
assert(lights<=440,"Venue light budget exceeded")
local spectrum=arena.TrainingReturnMarquee.Marquee
assert(spectrum.Face==Enum.NormalId.Front and #spectrum:GetChildren()==17,"Missing desk spectrum")
local line=arena.SafeApronThreshold
local front=line.Position.Z-line.Size.Z/2
assert(math.abs(front-layout.Apron.startZ)<.001 and line.Size.Z>=.7,"Thin or displaced PvP boundary")
assert(not line.CanCollide and not line.CanTouch and not line.CanQuery)
local beats,edges=0,0
for _,part in arena:GetChildren() do
    if part.Name=="SafeApronEdge" or part.Name=="BoundaryBeat" then
        assert(not part.CanCollide and not part.CanTouch and not part.CanQuery)
        assert(part.Color==line.Color and part.Position.Z-part.Size.Z/2>=front+line.Size.Z-.001)
        if part.Name=="SafeApronEdge" then
            edges+=1
            assert(math.abs(math.abs(part.Position.X)+part.Size.X/2-layout.Apron.halfWidth)<.001)
        else
            beats+=1
            assert(layout.IsSafeApron(part.Position) and math.abs(part.Position.X)>6)
        end
    end
end
assert(edges==2 and beats==6)
assert(layout.IsSafeApron(line.Position) and not layout.IsSafeApron(Vector3.new(0,0,front-.01)))
return checks .. " Hall trim and inlay checks, " .. mounted .. " speaker mounts, " ..
    readable .. " side sign sightlines and " .. turnArrows .. " return arrows passed"
