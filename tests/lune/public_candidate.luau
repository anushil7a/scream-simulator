-- Real offline build only. Deserialize, never run embedded code or contact Roblox.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local serde=require("@lune/serde")
local audit=require("../../tools/public_pair_audit")
local dir=assert(require("@lune/process").args[1],"Supply the Dec 14 candidate directory")
local plan={daily=true,checkout=false}
local function read(name) return fs.readFile(dir.."/"..name) end
local m=serde.decode("json",read("pair.json"))
local result=audit.open(dir,plan)
assert(result.mode=="public-candidate" and result.status=="BLOCKED")
local blockers=table.clone(result.blockers)
for _,key in {"WRITER_FLEET_UNVERIFIED","TWO_PLACE_ROLLBACK_UNVERIFIED"} do
    assert(blockers[key]);blockers[key]=nil
end
assert(next(blockers)==nil,serde.encode("json",blockers))
local function expected(role,flag,edit)
    local manifest=serde.decode("json",read("pair.json"))
    local item=manifest.places[role=="Hall" and 1 or 2]
    assert(item.role==role)
    local world=rb.deserializePlace(read(item.file))
    edit(world:GetService("ServerScriptService"),world)
    local changed=rb.serializePlace(world)
    item.sha256=serde.hash("sha256",changed)
    local report=audit.review(manifest,function(file)
        return file==item.file and changed or read(file)
    end,plan)
    assert(report.blockers[role.."."..flag],flag)
end
for _,role in {"Hall","Overworld"} do
    local summary=result.places[role]
    assert(summary.executables>0 and summary.guardFailures==0 and summary.daily=="Public")
    assert(summary.checkout=="disabled" and not summary.rehearsal)
    expected(role,"TESTER_ACCESS_UNVERIFIED",function(s)s.DeveloperAccess.Source="return {}" end)
    expected(role,"PASS_TRIAL_NOT_DISABLED",function(s)s.Entitlements.Source="return {}" end)
    expected(role,"QA_PROFILE_STORE",function(s)s.Profiles.Source="ScreamSimulator_IsolatedQA_v1" end)
    expected(role,"WRONG_OR_MISSING_EXECUTABLE_GUARD",function(s)s.Bootstrap.Source="" end)
    expected(role,"PUBLIC_DAILY_MISSING",function(s)s.Bootstrap.Source=s.Bootstrap.Source:gsub('"Public"','"QA"') end)
    expected(role,"TRAVEL_BINDING",function(s)s.TravelSettings.Source="return {}" end)
    expected(role,"CHECKOUT_LOCK_UNVERIFIED",function(s)s.Commerce.Source="" end)
    expected(role,"TESTER_CODE_PRESENT",function(_,world)world:GetService("ServerStorage"):SetAttribute("EarlyTesterCode","fixture") end)
end
m.testTools=true
assert(audit.review(m,read,plan).blockers.PUBLIC_SETTINGS_MISMATCH)
m.places[1].sha256=string.rep("0",64)
assert(not pcall(audit.review,m,read,plan))
print("PASS static public candidate, exact two operational holds, 18 negative controls. No fleet, deployment or save claim.")
