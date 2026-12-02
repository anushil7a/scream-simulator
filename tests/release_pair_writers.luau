-- Offline, opt-in. Run: lune run tests/release_pair_writers.luau PAIR_DIR HALL_SHA256 OVERWORLD_SHA256
-- Supply independently reviewed digests. Executes only pinned packaged modules against an in-memory store.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local rb = require("@lune/roblox")
local serde = require("@lune/serde")

local dir, hallHash, worldHash = table.unpack(process.args)
assert(#process.args == 3, "Expected a private pair directory, Hall SHA-256, and Overworld SHA-256")
local manifest = serde.decode("json", fs.readFile(dir .. "/pair.json"))
local hallId, worldId, universe = 129633453937072, 115277690549844, 10776634121
assert(manifest.mode == "private-release" and manifest.persistentProfiles == true
    and manifest.rootPlaceId == hallId and manifest.universeId == universe and #manifest.places == 2, "Wrong private pair")

local function readPlace(index, role, file, id, destination, digest)
    local record = manifest.places[index]
    assert(record.role == role and record.file == file and record.placeId == id
        and record.destinationPlaceId == destination, "Wrong private role or destination: " .. role)
    assert(#digest == 64 and digest:match("^%x+$"), "Expected a full SHA-256 for " .. role)
    local bytes = fs.readFile(dir .. "/" .. file)
    local actual = serde.hash("sha256", bytes)
    assert(actual == digest:lower() and actual == record.sha256, "Private place hash mismatch: " .. role)
    return rb.deserializePlace(bytes)
end

local hall = readPlace(1, "Hall", "ResonanceHall-PrivateRelease.rbxl", hallId, worldId, hallHash)
local world = readPlace(2, "Overworld", "MasterOverworld-PrivateRelease.rbxl", worldId, hallId, worldHash)

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in value do result[key] = copy(item) end
    return result
end

local durable, guid = nil, 0
local store = {}
function store:UpdateAsync(key, transform)
    assert(key == "Player_7", "Unexpected fixture key")
    local record = transform(copy(durable))
    if record ~= nil then durable = copy(record) end
    return copy(record)
end

local function writer(place, role, id)
    local shared = place:GetService("ReplicatedStorage").Shared
    local services = {
        ReplicatedStorage = {Shared = {Config = "Config", ProfileLease = "ProfileLease"}},
        RunService = {IsStudio = function() return false end},
        Workspace = {GetAttribute = function(_, key) assert(key == "LocalSustainedPrototype"); return nil end},
        DataStoreService = {GetDataStore = function(_, name) assert(name == "ScreamSimulator_v1"); return store end},
        HttpService = {GenerateGUID = function() guid += 1; return "offline-" .. guid end},
    }
    local game = {GameId = universe, PlaceId = id, JobId = "offline-" .. role,
        GetService = function(_, name) return assert(services[name], name) end}
    local modules = {}
    local names = {"Healing", "VoiceCombat", "Progression", "CompactLayout", "GearCatalog", "ProfileLease"}
    if role == "Hall" then table.insert(names, "ResonanceLayout") end
    table.insert(names, "Config")
    table.insert(names, "Profiles")
    for _, name in names do
        local container = if name == "Profiles" then place:GetService("ServerScriptService") else shared
        local module = assert(container:FindFirstChild(name), role .. "/" .. name)
        assert(module:IsA("ModuleScript"), name)
        local environment = {
            game = game, script = {Parent = {WaitForChild = function(_, child) return child end}},
            require = function(child) return assert(modules[child], "Unapproved dependency " .. tostring(child)) end,
            Vector3 = rb.Vector3, Color3 = rb.Color3,
            os = {time = function() return 1000 end, clock = function() return 100 end},
            task = {wait = function() error("Unexpected retry in uncontended simulation") end},
            warn = function(message) error(message) end,
        }
        modules[name] = luau.load(module.Source, {debugName = role .. "/" .. name, environment = environment})()
    end
    return {profiles = modules.Profiles, config = modules.Config, job = game.JobId}
end

local h, w = writer(hall, "Hall", hallId), writer(world, "Overworld", worldId)
local ids = {"nick", "garden", "beach", "delivery", "crowd", "sprint", "dodge", "arena", "practice_beams", "arena_assist"}
assert(#h.config.Quests == 0 and #h.config.ProfileQuestCatalog == #ids and #w.config.Quests == #ids)
local function verify(actual, seed)
    for _, id in ids do
        assert(actual.availableQuests[id] == true, "Discovery lost: " .. id)
        local q, expected = actual.quests[id], seed.quests[id]
        if expected then
            assert(q and q.progress == expected.progress and q.claimed == expected.claimed, "Quest changed: " .. id)
        else
            assert(q == nil, "Unexpected progress: " .. id)
        end
    end
    assert(actual.coins == 177 and actual.xp == 7 and actual.level == 20, "Economy changed")
    assert(actual.megaphoneOwned and actual.gearOwned.MosaicMic and actual.gearEquipped == "MosaicMic", "Gear changed")
end

local function cycle(route, state)
    local seed = w.profiles.Default()
    seed.level, seed.xp, seed.coins = 20, 7, 577
    for _, gear in {"Megaphone", "MosaicMic"} do assert(w.config.Gear.Act(seed, gear, "buy")) end
    for _, id in ids do
        local q = assert(w.config.GetQuest(id), id)
        seed.availableQuests[id] = true
        if state ~= "discovered" then
            seed.quests[id] = {progress = if state == "partial" then q.goal - 1 else q.goal, claimed = state == "claimed"}
        end
    end
    durable = copy(seed)
    for _, server in route do
        local data, writable = server.profiles.Load(7, true)
        assert(writable and durable._lease.owner == server.job, "Incorrect acquisition owner")
        verify(durable, seed)
        verify(data, seed)
        assert(server.profiles.Save(7, data, true) and durable._lease == nil, "Writer retained lease")
        assert(not server.profiles.Save(7, data, false), "Released writer could still save")
        verify(durable, seed)
    end
end

for _, route in {{h, w, h}, {w, h, w}} do
    for _, state in {"partial", "complete", "claimed", "discovered"} do cycle(route, state) end
end
-- A Hall build that drops the persistence catalog must fail for an identified loss.
h.config.ProfileQuestCatalog = nil
local ok, reason = pcall(cycle, {h}, "claimed")
assert(not ok and tostring(reason):find("Discovery lost: nick", 1, true), "Hall catalog-loss control did not discriminate: " .. tostring(reason))
print("PASS 24 acquisitions/releases, 16 reciprocal handoffs, ten quest IDs, four states, economy and earned gear; Hall catalog-loss control rejected.")
