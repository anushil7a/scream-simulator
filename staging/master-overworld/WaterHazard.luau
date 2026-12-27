-- Paired Overworld only. The tide in Ridgelines and StormbreakCove is Y=-4.
-- A low avatar is a candidate, not a hit. Resolve actual Terrain water so
-- dry sand, stairs, the pier and decorative water parts stay safe.
local run = game:GetService("RunService")
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
surface.FilterDescendantsInstances = {workspace.Terrain}
surface.IgnoreWater = false
local direction = Vector3.new(0, -12, 0)
local tide = -4
local function wet(point)
    if point.Y > tide + 1 then return false end
    local hit = workspace:Raycast(Vector3.new(point.X, 4, point.Z), direction, surface)
    return hit and hit.Material == Enum.Material.Water and point.Y <= hit.Position.Y
end

local signs = {-1, 1}
local function touches(part)
    local cf, half = part.CFrame, part.Size * .5
    local down = cf:VectorToObjectSpace(-Vector3.yAxis)
    local depth = math.abs(down.X)*half.X + math.abs(down.Y)*half.Y + math.abs(down.Z)*half.Z
    if cf.Position.Y - depth > tide + 1 then return false end
    -- Test the lowest face center and the corners for partial immersion on
    -- angled shorelines. Include hands and the head if an avatar tumbles.
    local x, y, z = math.abs(down.X), math.abs(down.Y), math.abs(down.Z)
    local center
    if x > y and x > z then
        center = Vector3.new(math.sign(down.X)*half.X, 0, 0)
    elseif y > z then
        center = Vector3.new(0, math.sign(down.Y)*half.Y, 0)
    else
        center = Vector3.new(0, 0, math.sign(down.Z)*half.Z)
    end
    if wet(cf * center) then return true end
    for _, a in signs do
        for _, b in signs do
            for _, c in signs do
                if wet(cf * Vector3.new(a*half.X,b*half.Y,c*half.Z)) then return true end
            end
        end
    end
    return false
end

local function check(character)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or root.Position.Y > tide + 7 then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    -- Standard R6 and R15 limbs are direct children. An accessory or an
    -- equipped tool below the feet must not count as a player touching water.
    for _, part in character:GetChildren() do
        if part ~= root and part:IsA("BasePart") and touches(part) then
            -- ForceFields protect against combat. Environmental death uses
            -- Roblox's respawn and our normal CharacterRemoving/Added flow.
            humanoid.Health = 0
            return
        end
    end
end

return function(sessions)
    -- Sample after physics, before the Heartbeat-based void rescue. A fast
    -- fall can pass the surface and the rescue threshold in a single tick.
    run.PostSimulation:Connect(function()
        for player, session in sessions do
            local character = session.character
            if character and player.Character == character and character.Parent then check(character) end
        end
    end)
end
