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
return checks .. " Hall trim and inlay clearance checks passed"
