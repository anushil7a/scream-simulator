-- Two local detail voices at most. Use the same visit preference and calibration
-- gate as Game sounds. The pier also inherits City audio's gain and voice duck.
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local audio = game:GetService("SoundService")
local replicated = game:GetService("ReplicatedStorage")
local random = Random.new()
local active = {}
local stopped, heartbeat = false, nil

local function discard(part, slot)
	active[part] = nil
	slot.anchor:Destroy()
end

local function clear()
	for part, slot in active do discard(part, slot) end
end

script.Destroying:Connect(function()
	stopped = true
	if heartbeat then heartbeat:Disconnect() end
	clear()
end)

local shared = replicated:WaitForChild("Shared")
if stopped then return end
local module = shared:WaitForChild("Config")
if stopped then return end
local config = require(module)
if stopped then return end
local hall = config.ResonanceLayout
if not hall and not (config.CompactCity and config.CityLayout.MapId == "Map10") then return end

-- Resolve authored geometry by name, including bays streamed in after spawn.
-- Avoid a world descendant scan or a listener on every part.
local bays = {}
if hall then
	for _, bay in hall.Bays do
		table.insert(bays, string.format("CombatBay_%d_%d", bay.x, bay.z))
	end
end
local piles = {"DockPile0", "DockPile3", "DockPile6", "DockPile9", "DockPile12"}
local range = hall and 37 or 48
local offset = hall and Vector3.zero or Vector3.new(0, 15, 0)
local function selectSources(origin)
	local first, second
	local d1, d2 = range, range
	local function consider(part)
		if not part or not part:IsA("BasePart") then return end
		local distance = (part.Position + offset - origin).Magnitude
		if distance < d1 then
			second, d2 = first, d1
			first, d1 = part, distance
		elseif distance < d2 then
			second, d2 = part, distance
		end
	end
	local world = workspace:FindFirstChild("ScreamSimulatorWorld")
	if hall then
		local floor = world and world:FindFirstChild("Hall")
		if floor then
			for _, name in bays do
				local bay = floor:FindFirstChild(name)
				if bay then
					for _, part in bay:GetChildren() do
						if part.Name == "SpeakerCover" then consider(part) end
					end
				end
			end
		end
	elseif world then
		for _, name in piles do consider(world:FindFirstChild(name)) end
	end
	return first, second
end

local function start(part, group)
	local anchor = Instance.new("Attachment")
	anchor.Name = "LocalLandmarkAudio"
	anchor.Position = offset
	anchor.Parent = part
	local sound = Instance.new("Sound")
	sound.Name = hall and "CabinetAir" or "MooringStrain"
	-- Slow the bundled wind bed to a fan rumble. A separate, stretched
	-- friction transient with irregular rests suggests tension on a line.
	sound.SoundId = hall and "rbxasset://sounds/action_falling.ogg" or "rbxasset://sounds/action_get_up.mp3"
	sound.PlaybackSpeed = hall and random:NextNumber(.42, .48) or random:NextNumber(.52, .67)
	sound.Looped = hall ~= nil
	sound.PlayOnRemove = false
	sound.Volume = 0
	sound.SoundGroup = group
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = range
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = hall and 2 or -8
	tone.MidGain = hall and -9 or -2
	tone.HighGain = hall and -28 or -15
	tone.Parent = sound
	sound.Parent = anchor
	active[part] = {anchor = anchor, sound = sound, delay = hall and 0 or random:NextNumber(.5, 1.6)}
end

local elapsed = 0
local duck = 1
heartbeat = run.Heartbeat:Connect(function(dt)
	if stopped then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local city
	if not hall then city = audio:FindFirstChild("CityAmbience") end
	if not root or player:GetAttribute("BossAudioEnabled") ~= true
		or player:GetAttribute("BossAudioSuppressed") ~= false
		or (not hall and (not city or city.Volume <= 0)) then
		clear()
		return
	end
	local quiet = player:GetAttribute("SustainedActive") or player:GetAttribute("BossAudioVoiceActive")
	duck += ((quiet and .42 or 1) - duck) * math.min(dt * 6, 1)
	elapsed += dt
	if elapsed >= .15 then
		elapsed = 0
		local first, second = selectSources(root.Position)
		for part, slot in active do
			if part ~= first and part ~= second then discard(part, slot) end
		end
		if first and not active[first] then start(first, city) end
		if second and not active[second] then start(second, city) end
	end
	for part, slot in active do
		local sound = slot.sound
		if not part:IsDescendantOf(workspace) or slot.anchor.Parent ~= part or sound.SoundGroup ~= city then
			discard(part, slot)
			continue
		end
		local gain = hall and .13 * duck or .04
		sound.Volume += (gain - sound.Volume) * math.min(5 * dt, 1)
		slot.delay -= dt
		if slot.delay <= 0 and sound.IsLoaded then
			sound:Play()
			slot.delay = hall and math.huge or random:NextNumber(6, 11)
		end
	end
end)
