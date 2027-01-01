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
-- At the Hall entry the flanking cabinets are 39 studs away. Leave room
-- for the third-person listener behind the avatar, then fade to silence.
local range = hall and 64 or 48
local pileOffset = Vector3.new(0, 15, 0)
local function isRipple(part)
	return part.Name == "Water landing ripple"
end
local function selectSources(origin)
	local first, second
	local d1, d2 = range, range
	local function consider(part)
		if not part or not part:IsA("BasePart") then return end
		local offset = (hall or isRipple(part)) and Vector3.zero or pileOffset
		local distance = (part.Position + offset - origin).Magnitude
		if distance >= range then return end
		-- Don't swap two playing voices back and forth at a bisector.
		if active[part] then distance -= 2 end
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
		local pool = world:FindFirstChild("FountainWater")
		if pool and pool:IsA("BasePart") and (pool.Position - origin).Magnitude < 65 then
			local stage = world:FindFirstChild("MasterOverworld")
			local nexus = stage and stage:FindFirstChild("NexusCity")
			local outlets = nexus and nexus:FindFirstChild("AcademySpillways")
			if outlets then
				local visible = false
				for _, part in outlets:GetChildren() do
					if isRipple(part) and part:IsA("BasePart") then
						visible = true
						consider(part)
					end
				end
				if visible then return pool, first end
			end
		end
	end
	return first, second
end

local function start(part, group)
	local water = isRipple(part)
	local bed = part.Name == "FountainWater"
	local anchor = Instance.new("Attachment")
	anchor.Name = "LocalLandmarkAudio"
	anchor.Position = (hall or water or bed) and Vector3.zero or pileOffset
	anchor.Parent = part
	local sound = Instance.new("Sound")
	sound.Name = hall and "CabinetAir" or bed and "FountainFlow" or water and "SpillwayDrops" or "MooringStrain"
	-- Slow the bundled wind bed to a fan rumble. A separate, stretched
	-- friction transient with irregular rests suggests tension on a line.
	sound.SoundId = (hall or bed) and "rbxasset://sounds/action_falling.ogg"
		or water and "rbxasset://sounds/impact_water.mp3" or "rbxasset://sounds/action_get_up.mp3"
	sound.PlaybackSpeed = hall and random:NextNumber(.48, .57) or bed and 1.43 or 1
	sound.Looped = hall ~= nil or bed
	sound.PlayOnRemove = false
	sound.Volume = 0
	sound.SoundGroup = group
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = hall and 20 or bed and 21 or 10
	sound.RollOffMaxDistance = bed and 78 or range
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = hall and 3 or bed and -22 or water and -14 or -8
	tone.MidGain = hall and -4 or bed and 1 or -2
	tone.HighGain = hall and -20 or bed and 4 or water and -6 or -15
	tone.Parent = sound
	sound.Parent = anchor
	active[part] = {anchor = anchor, sound = sound, water = water, bed = bed, age = math.huge, delay = 0}
end

-- A continuous, high-passed rush stays at the basin as the nearest
-- spillway changes. Only sparse, much quieter details follow the player.
local nextDrop, nextCreak = random:NextNumber(1, 2), random:NextNumber(.5, 1.6)
local function flow(slot, dt, distance, duck)
	local sound = slot.sound
	local reach = slot.bed and 61 or 44
	local proximity = math.clamp((reach - distance) / (reach - 22), 0, 1)
	proximity = proximity * proximity * (3 - 2 * proximity)
	if slot.bed then
		if not sound.IsLoaded then return end
		if not slot.started then
			sound.TimePosition = random:NextNumber(0, 7)
			sound:Play()
			slot.started = true
		end
		sound.Volume += (.08 * proximity * duck - sound.Volume) * (1 - math.exp(-dt * 6))
		return
	end
	slot.age += dt
	if nextDrop <= 0 and proximity > .1 and sound.IsLoaded then
		sound.Volume = 0
		sound:Stop()
		sound.PlaybackSpeed = random:NextNumber(1.05, 1.38)
		sound.TimePosition = random:NextNumber(1.02, 1.16)
		sound:Play()
		slot.age = 0
		nextDrop = random:NextNumber(1.8, 4.7)
	end
	local blend = math.clamp(math.min(slot.age / .13, (.55 - slot.age) / .28), 0, 1)
	sound.Volume = .008 * proximity * duck * blend * blend * (3 - 2 * blend)
end

local elapsed = 0
local duck, hold = 1, 0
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
	hold = quiet and .24 or math.max(0, hold - dt)
	local target = player:GetAttribute("HallCombatLock") and .24 or hold > 0 and .42 or 1
	duck += (target - duck) * math.min(dt * (target < duck and 15 or 2.8), 1)
	nextDrop -= dt
	nextCreak -= dt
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
		if slot.water or slot.bed then
			flow(slot, dt, (part.Position - root.Position).Magnitude, duck)
			continue
		end
		local gain = hall and .13 * duck or .04
		sound.Volume += (gain - sound.Volume) * math.min(5 * dt, 1)
		slot.delay -= dt
		if slot.delay <= 0 and sound.IsLoaded and (hall or nextCreak <= 0) then
			if hall then
				sound.TimePosition = random:NextNumber(0, 7)
				slot.delay = math.huge
			else
				sound.PlaybackSpeed = random:NextNumber(.52, .67)
				slot.delay = random:NextNumber(6, 11)
				nextCreak = random:NextNumber(4.5, 7)
			end
			sound:Play()
		end
	end
end)
