-- Static review of the Dec 14 Overworld-first package. Never require, compile
-- or execute code from either place. Unknown source shapes require review.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local serde = require("@lune/serde")
local universe = 10787608691
local targets = {Overworld = 113152333117169, Hall = 140676738075387}
local titles = {Overworld = "MasterOverworld", Hall = "ResonanceHall"}
-- Filter line and bracket comments before looking for the builder's static
-- markers. This is deliberately conservative, not a Luau control-flow parser.
-- Hash and compare the complete source separately.
local function markerText(source)
    return (source:gsub("%-%-%[(=*)%[.-%]%1%]", " "):gsub("%-%-[^\n]*",""))
end
local function has(source, token)
    return source:find(token, 1, true) ~= nil
end

local function inspect(world, role, advertised, issue, public)
    local hall = role == "Hall"
    local peer = hall and "Overworld" or "Hall"
    local route = "universe=" .. universe .. ",source=" .. targets[role] .. ",destination=" .. targets[peer]
    local guard = 'if game:GetService("RunService"):IsStudio()~=false\n or game.GameId~='
        .. universe .. ' or game.PlaceId~=' .. targets[role] .. ' then return end\n'
    local executable, failed, disabled, scripts = 0, 0, 0, {}
    for _, obj in world:GetDescendants() do
        if not obj:IsA("LuaSourceContainer") then continue end
        local path = obj:GetFullName()
        if scripts[path] then issue("DUPLICATE_SCRIPT_PATH") end
        scripts[path] = obj
        if obj:IsA("Script") or obj:IsA("LocalScript") then
            executable += 1
            if obj.Disabled then disabled += 1 end
            local source = obj.Source:gsub("\r\n", "\n")
            if source:sub(1, #guard) ~= guard then failed += 1 end
        end
    end
    if failed > 0 then issue("WRONG_OR_MISSING_EXECUTABLE_GUARD") end
    if disabled > 0 then issue("DISABLED_EXECUTABLE") end
    local function source(name, class, parent)
        local script = scripts[(parent or "ServerScriptService.") .. name]
        if not script or script.ClassName ~= (class or "ModuleScript") then
            issue("MISSING_OR_WRONG_" .. name)
            return ""
        end
        return (script.Source:gsub("\r\n", "\n"))
    end
    local shared, client = "ReplicatedStorage.Shared.", "StarterPlayer.StarterPlayerScripts."
    local bootstrap = markerText(source("Bootstrap", "Script"))
    source("Client", "LocalScript", client)
    source("Arena", hall and "Script" or "ModuleScript")
    local config = markerText(source("Config", "ModuleScript", shared))
    if hall then
        if not has(config, "Config.ProfileQuestCatalog=Config.Quests\nConfig.Quests={}") then
            issue("HALL_QUEST_RETENTION_UNVERIFIED")
        end
        if not has(config, "Config.ResonanceTravelLinked=true") then issue("HALL_TRAVEL_UNLINKED") end
    else
        source("CityPortal")
        if not has(bootstrap, "require(script.Parent.CityPortal)") then issue("CITY_TRAVEL_UNLINKED") end
    end
    local travel = source("TravelSettings")
    if travel:match("^%s*(.-)%s*$") ~= "return {rehearsal=false," .. route
        .. ",clientTest=true,combat=true,persistent=true}"
        or not has(markerText(source("TravelGate")), "transporter:TeleportAsync(settings.destination") then
        issue("TRAVEL_BINDING")
    end
    local profiles = source("Profiles")
    local lease = source("ProfileLease", "ModuleScript", shared)
    local storeMarkers = markerText(profiles)
    if has(storeMarkers, "ScreamSimulator_IsolatedQA_v1") then issue("QA_PROFILE_STORE")
    elseif not has(storeMarkers, 'DataStoreService:GetDataStore(RunService:IsStudio() and "ScreamSimulator_Studio_v2" or "ScreamSimulator_v1")') then
        issue("UNKNOWN_PROFILE_STORE")
    end
    local access = source("DeveloperAccess")
    local storage = world:FindFirstChild("ServerStorage")
    if storage and storage:GetAttribute("EarlyTesterCode") ~= nil then issue("TESTER_CODE_PRESENT") end
    -- developer_access_preflight.py pins the current owner-only private policy.
    -- A source change is a review event, never automatic proof of safe access.
    local policy = if public then "f75155c6278093e9f0fa8a6a9bf9e95f093e7e1df4f8d3442a924ba14ae676d0"
        else "872e833692c3b7063cbeb624ede03d6743a4ef2042a8028d0981e2ce4872e1da"
    if serde.hash("sha256",access) ~= policy then
        issue("TESTER_ACCESS_UNVERIFIED")
    end
    if has(markerText(access), "WORLD_PAIR_OWNER_TOOLS = true") then issue("OWNER_TEST_TOOLS_REVIEW") end
    local entitlements = markerText(source("Entitlements"))
    if public and not has(entitlements, "function Entitlements.CanTestPasses() return false end") then
        issue("PASS_TRIAL_NOT_DISABLED")
    end
    if has(entitlements, "return game.GameId==" .. universe) and has(bootstrap, '"TestPasses"') then
        issue("OWNER_PASS_TRIAL_REVIEW")
    end
    local commerce = markerText(source("Commerce"))
    local catalog = markerText(source("ShopCatalog", "ModuleScript", shared))
    local branch = catalog:match("elseif game and game%.GameId==" .. universe .. "(.-)\nend") or ""
    local locked = has(commerce, "allowed=function() return false end") and has(branch, "Catalog.SalesEnabled=false")
    if not locked then issue("CHECKOUT_LOCK_UNVERIFIED") end
    if advertised.checkout then issue(locked and "CHECKOUT_ADVERTISED_DISABLED" or "CHECKOUT_PURCHASE_TESTS_REQUIRED") end

    local daily = markerText(source("DailyRewards", "ModuleScript", client))
    local mode = bootstrap:match('remotes:SetAttribute%("DailySignalMode",%s*"(%w+)"%)')
    local claim = scripts["ServerScriptService.DailySignalClaim"]
    local wired = claim and claim:IsA("ModuleScript") and has(bootstrap, "require(script.Parent.DailySignalClaim)")
        and has(bootstrap, 'verb=="ClaimDailySignal"') and has(daily, 'action:FireServer("ClaimDailySignal")')
    if mode == "QA" or mode == "local" then issue("NONPUBLIC_DAILY_MODE") end
    if public then
        if mode~="Public" or not wired or not has(bootstrap,"state, xp, true)") then issue("PUBLIC_DAILY_MISSING") end
        if not has(storeMarkers,"local CURRENT_SCHEMA=6") then issue("UNREVIEWED_PROFILE_SCHEMA") end
        if world:GetService("Workspace"):GetAttribute("LocalSustainedPrototype")~=nil then issue("REHEARSAL_ATTRIBUTE") end
    end
    if advertised.daily and (not wired or not mode or mode == "QA" or mode == "local"
        or not has(daily, 'mode=="' .. mode .. '"')) then issue("DAILY_PUBLIC_CLAIM_UNVERIFIED") end
    if not advertised.daily and (mode or wired) then issue("DAILY_PRESENT_OUTSIDE_PLAN") end
    return {executables=executable, disabledExecutables=disabled, guardFailures=failed, rehearsal=has(travel, "rehearsal=true"),
        checkout=locked and "disabled" or "unverified",
        daily=if not wired then "unavailable" else mode or "review",
        writer=serde.hash("sha256",profiles .. "\0" .. lease)}
end

local function review(manifest, read, advertised)
    local blockers = {WRITER_FLEET_UNVERIFIED=true, TWO_PLACE_ROLLBACK_UNVERIFIED=true}
    local report = {status="BLOCKED", blockers=blockers, places={}, advertised=advertised}
    report.scope = "Static source markers and packaged properties only. No runtime, listing or fleet verification."
    local mode = manifest.mode
    local public = mode=="public-candidate"
    if public then
        report.mode=mode
        if manifest.creatorTargetId~=218290636 or manifest.creatorType~="User" or manifest.checkout~=false
            or manifest.testTools~=false or manifest.daily~="Public" or manifest.profileStore~="ScreamSimulator_v1" then
            blockers.PUBLIC_SETTINGS_MISMATCH=true
        end
    elseif mode=="local-rehearsal" or mode=="isolated-test" or mode=="private-release"
        or mode=="isolated-test-tester-panel" or mode=="private-release-tester-panel" then
        blockers.NONPUBLIC_PACKAGE = true
        report.mode = mode
    else
        blockers.UNREVIEWED_PACKAGE_MODE = true
    end
    assert(type(manifest.sourceSha256)=="string" and #manifest.sourceSha256==64
        and manifest.sourceSha256:match("^%x+$"),"Invalid source fingerprint")
    report.declaredSourceSha256 = manifest.sourceSha256
    if manifest.universeId ~= universe or manifest.rootPlaceId ~= targets.Overworld or manifest.startRole ~= "Overworld" then
        blockers.WRONG_TARGET_OR_START = true
    end
    if manifest.persistentProfiles ~= true then blockers.NONPERSISTENT = true end
    assert(type(manifest.places)=="table" and #manifest.places==2, "Expected two places")
    for _, record in manifest.places do
        local role = record.role
        assert(targets[role] and not report.places[role], "Unknown or duplicate role")
        local function issue(code) blockers[role .. "." .. code] = true end
        if record.placeId ~= targets[role] or record.destinationPlaceId ~= targets[role=="Hall" and "Overworld" or "Hall"] then
            issue("MANIFEST_ROUTE")
        end
        -- Read only single build_world_pair basenames. Never display tester data or scripts.
        assert(record.file:match("^" .. titles[role] .. "%-[%w%-]+%.rbxl$"), "Invalid filename")
        local bytes = read(record.file)
        local digest = serde.hash("sha256", bytes)
        assert(record.sha256 == digest, role .. " digest mismatch")
        if public and record.file~=titles[role].."-PublicCandidate.rbxl" then issue("CANDIDATE_NAME") end
        local result = inspect(rb.deserializePlace(bytes), role, advertised, issue, public)
        result.sha256 = digest
        report.places[role] = result
    end
    assert(report.places.Overworld and report.places.Hall, "Missing role")
    if report.places.Overworld.writer ~= report.places.Hall.writer then blockers.WRITERS_DIFFER = true end
    return report
end

local function open(directory, advertised)
    local function read(name) return fs.readFile(directory .. "/" .. name) end
    return review(serde.decode("json",read("pair.json")), read, advertised)
end

return {open=open,review=review}
