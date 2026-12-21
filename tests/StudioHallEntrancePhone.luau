-- Run in the local rehearsal client with landscape phone or tablet emulation and the normal HUD visible.
local players = game:GetService("Players")
local run = game:GetService("RunService")
assert(run:IsStudio() and game.PlaceId == 0 and game.GameId == 0 and run:IsClient())
local cam = workspace.CurrentCamera
local size = cam.ViewportSize
assert(game:GetService("UserInputService").TouchEnabled and size.X > size.Y)
local hall = workspace.ScreamSimulatorWorld.Hall
local plate = hall.ApronEntrySign
local face = plate:WaitForChild("ArrivalFace",5)
assert(face.Face == Enum.NormalId.Back)
local hud = players.LocalPlayer.PlayerGui
local previousType, previousFrame, previousFov = cam.CameraType, cam.CFrame, cam.FieldOfView

local function visible(panel)
    if not panel then return false end
    local ancestor = panel
    while ancestor do
        if ancestor:IsA("ScreenGui") then return ancestor.Enabled end
        if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
        ancestor = ancestor.Parent
    end
    return false
end

local function testTouchTarget(button)
    assert(button.AbsoluteSize.X >= 44 and button.AbsoluteSize.Y >= 44, button.Name .. " touch target is too small")
    assert(button.TextFits, button.Name .. " text does not fit")
end

local function testLabel(part, surface, label, panels)
    assert(surface.Enabled and label.Visible and label.TextFits and label.TextBounds.Magnitude > 0, label.Text)
    local side = surface.Face == Enum.NormalId.Back and 1 or -1
    local canvas = surface.SizingMode == Enum.SurfaceGuiSizingMode.FixedSize and surface.CanvasSize
        or Vector2.new(part.Size.X, part.Size.Y) * surface.PixelsPerStud
    local position = Vector2.new(label.Position.X.Scale, label.Position.Y.Scale)
        + Vector2.new(label.Position.X.Offset, label.Position.Y.Offset) / canvas
    local labelSize = Vector2.new(label.Size.X.Scale, label.Size.Y.Scale)
        + Vector2.new(label.Size.X.Offset, label.Size.Y.Offset) / canvas
    local center = position + labelSize * (Vector2.new(.5, .5) - label.AnchorPoint)
    local half = label.TextBounds / canvas / 2
    local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
    for _, x in {-1,1} do
        for _, y in {-1,1} do
            local uv = center + half * Vector2.new(x,y)
            local corner = part.CFrame:PointToWorldSpace(
                Vector3.new(side*(uv.X-.5)*part.Size.X,(.5-uv.Y)*part.Size.Y,side*part.Size.Z/2))
            local point, visible = cam:WorldToScreenPoint(corner)
            assert(visible, label.Text .. " is off screen")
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
    return {left=low.X, top=low.Y, right=high.X, bottom=high.Y}
end

local ok, result = pcall(function()
    -- Match the centered third-person spawn view and rotate around the same player position.
    local spawn = hall.ProtectedHallSpawn.Position
    local function orbit(yaw)
        cam.CFrame = CFrame.new(spawn + Vector3.new(0,8.44,0)) * CFrame.Angles(0,yaw,0)
            * CFrame.new(0,0,12.07) * CFrame.Angles(math.rad(-15.026),0,0)
        run.RenderStepped:Wait()
    end
    cam.CameraType = Enum.CameraType.Scriptable
    cam.FieldOfView = 70
    orbit(0)
    local gui = hud.ScreamUI
    local panels = {}
    for _, name in {"CompactHUD", "ZoneStatus", "PassesToggle"} do
        local panel = assert(hud:FindFirstChild(name, true), name)
        assert(visible(panel), name .. " must be on screen")
        table.insert(panels, panel)
    end
    local shortcut = gui.Navigation.QuestsToggle
    if visible(shortcut) then testTouchTarget(shortcut); table.insert(panels, shortcut) end
    testTouchTarget(gui.Navigation.PassesToggle)

    local gift = assert(gui:FindFirstChild("DailyGift"), "Missing DailyGift launcher")
    local mode = game:GetService("ReplicatedStorage").ScreamRemotes:GetAttribute("DailySignalMode")
    if mode == "local" or mode == "QA" then
        assert(visible(gift), "DailyGift must be visible in the normal Hall HUD when daily rewards are enabled")
    end
    local launcher = assert(gui:FindFirstChild("TestToggle"), "Missing TestToggle launcher")
    local launchers = {}
    for _, button in {launcher, gift} do
        if visible(button) then
            testTouchTarget(button)
            table.insert(launchers, button)
        end
    end
    if visible(gift) then
        assert(gift.Caption.TextFits, "DailyGift caption does not fit")
        table.insert(panels, gift)
        local low, high = gift.AbsolutePosition, gift.AbsolutePosition + gift.AbsoluteSize
        for _, control in {gui.Navigation.ShopToggle, gui.Navigation.PassesToggle, shortcut, launcher,
            gui:FindFirstChild("MiniMap"), gui.Talk, gui.Actions.Cast, gui.Actions.Dodge, gui.Actions.Sprint} do
            if not visible(control) then continue end
            local corner = control.AbsolutePosition
            local far = corner + control.AbsoluteSize
            assert(high.X <= corner.X or low.X >= far.X or high.Y <= corner.Y or low.Y >= far.Y,
                "DailyGift overlaps " .. control.Name)
        end
    end
    local labels = 0
    for _, label in face:GetChildren() do
        if not label:IsA("TextLabel") then continue end
        testLabel(plate, face, label, panels)
        labels += 1
    end
    assert(labels == 2)

    local rally = hall.PulseRally.RallySign
    local rallyLabels = 0
    if #launchers > 0 then
        for _, label in rally.ArrivalFace:GetChildren() do
            if label:IsA("TextLabel") then
                testLabel(rally, rally.ArrivalFace, label, launchers)
                rallyLabels += 1
            end
        end
        assert(rallyLabels == 2)
    end
    local evidence = {entranceLabels=labels, rallyLabels=rallyLabels, shortcut=visible(shortcut) and shortcut.Text or "hidden",
        dailyGift=visible(gift), testLauncher=visible(launcher), dailyMode=mode}
    local prompt = assert(hall.TrainingPortalPromptAnchor:FindFirstChildOfClass("ProximityPrompt"))
    local paired = require(game:GetService("ReplicatedStorage").Shared.Config).ResonanceTravel == true
    assert(prompt:HasTag("HallTravelPortal") == paired, "Hall portal tag does not match the place configuration")
    if not paired then return evidence end
    orbit(math.pi)
    for _, name in {"TrainingPortalHeader","TrainingPortalSign"} do
        local portal = hall:FindFirstChild(name)
        local surface = portal and portal:FindFirstChildOfClass("SurfaceGui")
        if not surface then continue end
        for _, label in surface:GetChildren() do
            if label:IsA("TextLabel") and label.Text:upper():match("%f[%a]OVERWORLD%f[%A]") then
                assert(surface.Face == Enum.NormalId.Front, "Return destination must face the spawn")
                evidence.portalDestination = label.Text
                evidence.portalSign = portal.Name
                evidence.portalBounds = testLabel(portal, surface, label, panels)
                return evidence
            end
        end
    end
    error("Paired Hall portal must identify Overworld")
end)
cam.CFrame, cam.FieldOfView, cam.CameraType = previousFrame, previousFov, previousType
assert(ok, tostring(result))
return result
