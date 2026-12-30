-- A single client-side daylight grade. Keep the authored sun, CityGrade,
-- shadows and all combat illumination intact. Read the staged map positions
-- so compact and full-sized rehearsals have the same colour at each venue.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Gui = game:GetService("GuiService")
local stopped, cleanup = false, nil
script.Destroying:Connect(function()
    stopped = true
    if cleanup then cleanup() end
end)
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
if stopped then return end
local layoutModule = shared:WaitForChild("CompactLayout")
if stopped then return end
local layout = require(layoutModule)
if stopped then return end
local catalog = shared:WaitForChild("BossCatalog")
if stopped then return end
local bosses = require(catalog)
if stopped then return end
local player = Players.LocalPlayer
local white = Color3.new(1, 1, 1)
-- Coral stone, pale ivory, violet soundstage, cool brass, furnace,
-- saltwater, moonlit shrine. Haze offsets stay small enough to leave the
-- far edge of a combat ring readable against the deck at every quality.
local palette = {
    metronome = {Color3.fromRGB(244, 247, 255), -.045},
    aurelia = {Color3.fromRGB(255, 249, 234), -.10},
    typhon = {Color3.fromRGB(247, 241, 255), -.065},
    golem = {Color3.fromRGB(249, 238, 255), -.04},
    ignis = {Color3.fromRGB(255, 239, 223), .09},
    leviathan = {Color3.fromRGB(231, 245, 255), .035},
    conductor = {Color3.fromRGB(235, 235, 255), .115},
}
local seaGlass = Color3.fromRGB(237, 253, 255)
local coast
for _,region in ipairs(layout.MapRegions) do
    if region.name == "Coast" then coast = region; break end
end

local function smooth(n)
    n = math.clamp(n, 0, 1)
    return n*n*(3-2*n)
end

local function sample(pos)
    if not pos then return white, 0 end
    local coastWeight = 0
    if coast then
        -- Carry the sea tint from the boardwalk to the pier, feathering
        -- sideways before the stadium and Captain's rocky headland.
        local inland = pos.Z - (coast.z - coast.depth*.5)
        local side = math.abs(pos.X - coast.x) - coast.width*.5
        coastWeight = smooth((inland+54)/85)*smooth(1-side/96)
    end
    local base = white:Lerp(seaGlass, coastWeight)
    local tint, haze, total = white, 0, 0
    for _,boss in ipairs(bosses.Entries) do
        local look = palette[boss.id]
        local dx, dz = pos.X-boss.x, pos.Z-boss.z
        local square = dx*dx + dz*dz
        if look and square < 170*170 then
            -- Blend all overlapping sites. A closest-site switch would
            -- flicker at ties even for a player standing nearly still.
            local weight = smooth((170-math.sqrt(square))/110)
            if weight > 0 then
                total += weight
                tint = tint:Lerp(look[1],weight/total)
                haze += look[2]*weight
            end
        end
    end
    local blend = math.min(1,total)
    return base:Lerp(tint,blend), .07*coastWeight*(1-blend) + haze/math.max(1,total)
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "RegionalDaylight"
grade.TintColor = white
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Name = "LandmarkHighlights"
bloom.Threshold = 1.65
bloom.Size = 12
bloom.Intensity = .06
bloom.Enabled = false
bloom.Parent = Lighting

local atmosphere, baseline, applied
local function restore()
    if atmosphere and applied and atmosphere.Haze == applied then atmosphere.Haze = baseline end
    atmosphere, baseline, applied = nil, nil, nil
end
local function easeHaze(offset)
    local current = Lighting:FindFirstChild("CityHaze")
    if current ~= atmosphere then
        restore()
        atmosphere = current
    end
    if not current then return end
    -- Respect a replacement atmosphere or a newly replicated base value.
    if not applied or current.Haze ~= applied then baseline = current.Haze end
    local value = math.clamp(baseline + offset,0,10)
    if math.abs(value-current.Haze) > .0005 then current.Haze = value end
    applied = current.Haze
end

local elapsed, tint, offset = 0, white, 0
local function reducedMotion()
    return Gui.ReducedMotionEnabled
end
local function update(dt)
    elapsed += dt
    local steps = math.floor(elapsed*20+1e-6)
    if steps < 1 then return end
    -- Consume whole intervals exactly once, retaining a fractional frame.
    -- A device stall should not jump straight to a new region.
    elapsed = math.max(0,elapsed-steps*.05)
    local alpha = 1-math.exp(-math.min(2,steps)*.05/.32)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local target, depth = sample(root and root.Position)
    local ok, osReduced = pcall(reducedMotion)
    local reduced = player:GetAttribute("BossReducedEffects") ~= false or not ok or osReduced ~= false
    local enabled = not reduced and root ~= nil
    if bloom.Enabled ~= enabled then bloom.Enabled = enabled end
    if reduced then
        target = white:Lerp(target,.5)
        depth *= .5
    end
    tint = tint:Lerp(target,alpha)
    local last = grade.TintColor
    if math.max(math.abs(tint.R-last.R),math.abs(tint.G-last.G),math.abs(tint.B-last.B)) > 1/2048 then
        grade.TintColor = tint
    end
    offset += (depth-offset)*alpha
    easeHaze(offset)
end

local heartbeat = Run.Heartbeat:Connect(update)
cleanup = function()
    heartbeat:Disconnect()
    restore()
    grade:Destroy()
    bloom:Destroy()
end
