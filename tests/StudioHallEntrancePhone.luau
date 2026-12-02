-- Run in the local rehearsal client with landscape phone emulation and the normal HUD visible.
local players = game:GetService("Players")
local run = game:GetService("RunService")
assert(run:IsStudio() and game.PlaceId == 0 and game.GameId == 0 and run:IsClient())
local cam = workspace.CurrentCamera
local size = cam.ViewportSize
assert(game:GetService("UserInputService").TouchEnabled and size.X > size.Y and size.Y < 540)
local hall = workspace.ScreamSimulatorWorld.Hall
local plate = hall.ApronEntrySign
local face = plate:FindFirstChildOfClass("SurfaceGui")
assert(face.Face == Enum.NormalId.Back)
local hud = players.LocalPlayer.PlayerGui
local previousType, previousFrame, previousFov = cam.CameraType, cam.CFrame, cam.FieldOfView

local ok, result = pcall(function()
    -- Recreate the centered third-person spawn view used by the paired screenshots.
    local spawn = hall.ProtectedHallSpawn.Position
    cam.CameraType = Enum.CameraType.Scriptable
    cam.FieldOfView = 70
    cam.CFrame = CFrame.new(spawn.X, spawn.Y + 8.44, spawn.Z + 12.07) * CFrame.Angles(math.rad(-15.026), 0, 0)
    run.RenderStepped:Wait()
    local panels = {}
    for _, name in {"CompactHUD", "ZoneStatus", "PassesToggle"} do
        local panel = assert(hud:FindFirstChild(name, true), name)
        assert(panel.Visible and panel:FindFirstAncestorWhichIsA("ScreenGui").Enabled, name .. " must be on screen")
        table.insert(panels, panel)
    end
    local labels = 0
    for _, label in face:GetChildren() do
        if not label:IsA("TextLabel") then continue end
        assert(label.TextFits and label.TextBounds.Magnitude > 0)
        local canvas = Vector2.new(plate.Size.X, plate.Size.Y) * face.PixelsPerStud
        local center = Vector2.new(label.Position.X.Scale + label.Size.X.Scale/2, label.Position.Y.Scale + label.Size.Y.Scale/2)
        local half = label.TextBounds / canvas / 2
        local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
        for _, x in {-1,1} do
            for _, y in {-1,1} do
                local uv = center + half * Vector2.new(x,y)
                local corner = plate.CFrame:PointToWorldSpace(Vector3.new((uv.X-.5)*plate.Size.X,(.5-uv.Y)*plate.Size.Y,plate.Size.Z/2))
                local point, visible = cam:WorldToScreenPoint(corner)
                assert(visible, "Entrance warning is off screen")
                local at = Vector2.new(point.X, point.Y)
                low, high = low:Min(at), high:Max(at)
            end
        end
        for _, panel in panels do
            local corner = panel.AbsolutePosition
            local far = corner + panel.AbsoluteSize
            assert(high.X <= corner.X or low.X >= far.X or high.Y <= corner.Y or low.Y >= far.Y,
                label.Text .. " obscured by " .. panel.Name)
        end
        labels += 1
    end
    assert(labels == 2)
    return labels
end)
cam.CFrame, cam.FieldOfView, cam.CameraType = previousFrame, previousFov, previousType
assert(ok, tostring(result))
return result
