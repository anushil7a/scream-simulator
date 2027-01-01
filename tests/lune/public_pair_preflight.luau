-- From the checkout, in the initialized kit environment:
-- lune run tests/lune/public_pair_preflight.luau build/publish-check/isolated-test-c00620abf812
-- Reads the real pair. All negative controls mutate only in-memory copies.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local rb = require("@lune/roblox")
local audit = require("../../tools/public_pair_audit")
local dir = assert(process.args[1],"Supply the Private Dec 14 isolated pair directory")
local plan = {daily=true,checkout=false}
local report = audit.open(dir,plan)
assert(report.status=="BLOCKED" and report.blockers.NONPUBLIC_PACKAGE)
assert(report.blockers.WRITER_FLEET_UNVERIFIED and report.blockers.TWO_PLACE_ROLLBACK_UNVERIFIED)
assert(not report.blockers.WRONG_TARGET_OR_START and not report.blockers.WRITERS_DIFFER)
for _,role in {"Overworld","Hall"} do
    local place = report.places[role]
    assert(place.guardFailures==0 and place.executables>0 and place.checkout=="disabled" and place.daily=="QA")
    assert(place.disabledExecutables==0 and not report.blockers[role..".DISABLED_EXECUTABLE"])
    for _,flag in {"OWNER_TEST_TOOLS_REVIEW","OWNER_PASS_TRIAL_REVIEW","QA_PROFILE_STORE",
        "NONPUBLIC_DAILY_MODE","DAILY_PUBLIC_CLAIM_UNVERIFIED"} do
        assert(report.blockers[role.."."..flag],role.." omitted "..flag)
    end
    for _,flag in {"MANIFEST_ROUTE","TRAVEL_BINDING","TESTER_CODE_PRESENT","TESTER_ACCESS_UNVERIFIED","CHECKOUT_LOCK_UNVERIFIED"} do
        assert(not report.blockers[role.."."..flag],role.." unexpected "..flag)
    end
end
local function manifest() return serde.decode("json",fs.readFile(dir.."/pair.json")) end
local m = manifest()
local hall, city = m.places[1],m.places[2]
assert(hall.role=="Hall" and city.role=="Overworld")
local bytes = {}
for _,p in m.places do bytes[p.file]=fs.readFile(dir.."/"..p.file) end
local function read(key) return assert(bytes[key]) end
local mismatch = audit.review(m,read,{daily=false,checkout=true}).blockers
assert(mismatch["Hall.CHECKOUT_ADVERTISED_DISABLED"] and mismatch["Overworld.DAILY_PRESENT_OUTSIDE_PLAN"])
m.places={city,hall}
local reordered = audit.review(m,read,plan)
assert(reordered.places.Hall.sha256==hall.sha256 and not reordered.blockers["Hall.MANIFEST_ROUTE"])
city.destinationPlaceId=city.placeId
m.startRole="Hall"
local routes = audit.review(m,read,plan).blockers
assert(routes.WRONG_TARGET_OR_START and routes["Overworld.MANIFEST_ROUTE"])
city.file="../outside.rbxl"
local consulted=false
assert(not pcall(audit.review,m,function() consulted=true end,plan) and not consulted)
m=manifest()
hall=m.places[1]
hall.sha256=string.rep("0",64)
assert(not pcall(audit.review,m,read,plan),"Digest drift accepted")

local world=rb.deserializePlace(read(hall.file))
local server=world:GetService("ServerScriptService")
local store=world:GetService("ServerStorage")
server.Bootstrap.Disabled=true
world:GetService("StarterPlayer").StarterPlayerScripts.Client.Disabled=true
bytes[hall.file]=rb.serializePlace(world)
hall.sha256=serde.hash("sha256",bytes[hall.file])
local disabled=audit.review(m,read,plan)
assert(disabled.places.Hall.guardFailures==0 and disabled.places.Hall.disabledExecutables==2)
assert(disabled.blockers["Hall.DISABLED_EXECUTABLE"] and not disabled.blockers["Overworld.DISABLED_EXECUTABLE"])
store:SetAttribute("EarlyTesterCode","synthetic-fixture")
server.Bootstrap.Source="-- guard removed"
server.DeveloperAccess.Source="-- unreviewed policy"
server.TravelSettings.Source="return {}"
server.Commerce.Source="-- allowed=function() return false end"
server.Profiles.Source='--[=[\nDataStoreService:GetDataStore(RunService:IsStudio() and "ScreamSimulator_Studio_v2" or "ScreamSimulator_v1")\n]=]'
server.Arena:Destroy()
world:GetService("ReplicatedStorage").Shared.Config.Source="--[[Config.ProfileQuestCatalog=Config.Quests\nConfig.Quests={}\nConfig.ResonanceTravelLinked=true]]"
bytes[hall.file]=rb.serializePlace(world)
hall.sha256=serde.hash("sha256",bytes[hall.file])
local damaged=audit.review(m,read,plan)
assert(damaged.blockers.WRITERS_DIFFER and damaged.places.Hall.guardFailures==1)
for _,flag in {"MISSING_OR_WRONG_Arena","WRONG_OR_MISSING_EXECUTABLE_GUARD","TRAVEL_BINDING","UNKNOWN_PROFILE_STORE",
    "TESTER_CODE_PRESENT","TESTER_ACCESS_UNVERIFIED","CHECKOUT_LOCK_UNVERIFIED","HALL_QUEST_RETENTION_UNVERIFIED","HALL_TRAVEL_UNLINKED"} do
    assert(damaged.blockers["Hall."..flag],"Undetected Hall change: "..flag)
end
assert(not serde.encode("json",damaged):find("synthetic-fixture",1,true),"Tester data leaked")
print("PASS public preflight rejected the isolated pair, detected in-memory changes and kept tester data private")
