-- Blend at walking speed across regional boundaries. A single local grade leaves
-- tell colors readable and never changes sun direction or combat illumination.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local bosses = require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
local palette = {
    metronome = Color3.fromRGB(244, 247, 255),
    golem = Color3.fromRGB(249, 238, 255),
    ignis = Color3.fromRGB(255, 239, 223),
    leviathan = Color3.fromRGB(231, 245, 255),
    conductor = Color3.fromRGB(235, 235, 255),
}
local white = Color3.new(1, 1, 1)
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "RegionalDaylight"
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Name = "LandmarkHighlights"
bloom.Threshold = 1.65
bloom.Size = 12
bloom.Intensity = 0.08
bloom.Parent = Lighting
local player = Players.LocalPlayer
while script.Parent do
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local tint, strength = white, 0
    if root then
        local pos = root.Position
        for _, boss in ipairs(bosses.Entries) do
            local color = palette[boss.id]
            if color then
                local distance = Vector2.new(pos.X-boss.x, pos.Z-boss.z).Magnitude
                local weight = math.clamp((180-distance)/90, 0, 1)
                if weight > strength then
                    strength = weight
                    tint = white:Lerp(color, weight)
                end
            end
        end
    end
    if grade.TintColor ~= tint then grade.TintColor = tint end
    bloom.Enabled = player:GetAttribute("BossReducedEffects") == false
    task.wait(0.35)
end
