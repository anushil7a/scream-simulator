local rb = require("@lune/roblox")
local transform = rb.CFrame.new(6, 0, -2) * rb.CFrame.Angles(0, math.rad(15), 0)
local point = transform:PointToWorldSpace(rb.Vector3.new(0, 0, -12))
local recovered = transform:PointToObjectSpace(point)
assert((recovered - rb.Vector3.new(0, 0, -12)).Magnitude < 0.0001, "frame roundtrip failed")
local expectedX = 6 - 12 * math.sin(math.rad(15))
local root = rb.Instance.new("Folder")
root.Name = "OfflineFixture"
local bytes = rb.serializeModel({root})
assert(rb.deserializeModel(bytes)[1].Name == root.Name, "model roundtrip failed")
local args = require("@lune/process").args
if args[1] == "negative" then expectedX = 6 end
assert(math.abs(point.X - expectedX) < 0.0001, "wrong projected beam position")
print("PASS Roblox CFrame and RBXM model roundtrips")
