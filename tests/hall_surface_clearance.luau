-- Run in the server DataModel of a local Hall playtest.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)
local arena = assert(workspace:FindFirstChild("Hall", true))
local stage = arena.ConcertStage
local gallery = arena.WestGallery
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
            assert(math.abs(math.abs(part.Position.Z+116)-58.5)+part.Size.X/2<2.5,"Aisle overlaps seat bank")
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
    local thickness = cone and part.Size.X or part.Size.Z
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
assert(mounted == 3 * #layout.Speakers)
return checks .. " Hall trim and inlay checks, " .. mounted .. " speaker mounts passed"
