-- Run manually in a disposable Studio Play client via MCP. Returns JSON, never saves.
-- Supply visible, mutually exclusive GuiObjects keyed by safe labels for a HUD sample.
local function sample(boxes, context)
    local RunService = game:GetService("RunService")
    assert(RunService:IsStudio() and RunService:IsClient(), "Studio client only")
    local camera = workspace.CurrentCamera
    local viewport = camera.ViewportSize
    local result = {
        viewport = {viewport.X, viewport.Y},
        camera = {camera.CFrame:GetComponents()},
        fov = camera.FieldOfView,
        boxes = {},
    }
    for name, object in pairs(boxes) do
        assert(object:IsA("GuiObject") and object.Visible, "Expected visible UI")
        local pos, size = object.AbsolutePosition, object.AbsoluteSize
        result.boxes[name] = {pos.X, pos.Y, size.X, size.Y}
    end
    if context then
        result.profile = context.profile
        result.build = context.build
        result.scene = context.scene
        result.device = context.device
        result.graphics = context.graphics
        result.workload = context.workload
        result.frame_ms = {}
        for i = 1, 300 do
            result.frame_ms[i] = RunService.RenderStepped:Wait() * 1000
        end
    end
    return game:GetService("HttpService"):JSONEncode(result)
end

return sample({}, nil)
