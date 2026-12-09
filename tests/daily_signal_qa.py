"""Exercise generated daily claims and profile handoffs against the simulated store."""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from profile_recovery_policy import lease, run, setup

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from build_world_pair import HALL_ID, QA_STORE, UNIVERSE_ID, prepare_world


def fixture(directory, universe, place, peer, *, hall=False, isolated=False):
    shutil.copytree(ROOT / "src", directory / "src")
    prepare_world(directory, "DailySignalFixture", universe, place, peer, hall=hall, isolated=isolated)
    server = directory / "src/ServerScriptService"
    return tuple((server / name).read_text(encoding="utf-8") for name in ("Profiles.luau", "Bootstrap.server.luau"))


with tempfile.TemporaryDirectory() as directory:
    work = Path(directory)
    overworld, bootstrap = fixture(work / "qa-overworld", 123, 234, 345, isolated=True)
    hall, hall_bootstrap = fixture(work / "qa-hall", 123, 345, 234, hall=True, isolated=True)
    rollback, production = fixture(work / "release", UNIVERSE_ID, 115277690549844, HALL_ID)
    _, local = fixture(work / "studio", 0, 0, 0)
    assert QA_STORE in overworld and QA_STORE in hall and QA_STORE not in rollback
    assert "require(script.Parent.DailySignalQA)" in bootstrap, "QA Overworld does not install a persistent daily claim"
    assert "DailySignalQA" not in hall_bootstrap and not list((work / "qa-hall/src").rglob("DailySignalQA.luau"))
    assert "Expedition)(stage, claimDailySignal," in bootstrap
    assert "function(player, message) state(player, message) end, true)" in bootstrap
    assert 'SetAttribute("StagedDailySignalDay",data.dailySignalDay)' in bootstrap
    assert "Expedition)(stage, nil," in production and "DailySignalQA" not in production
    assert "stageRewardDay" in local and "DailySignalQA" not in local
    claim = (work / "qa-overworld/src/ServerScriptService/DailySignalQA.luau").read_text(encoding="utf-8")
    for name in ("Profiles.luau", "Bootstrap.server.luau", "Expedition.luau", "DailySignalQA.luau"):
        subprocess.run(["luau-compile", str(work / "qa-overworld/src/ServerScriptService" / name)],
                       check=True, stdout=subprocess.DEVNULL)

payload = setup.replace("__LEASE__", lease).replace("local now=1000", "local now=86400*20") + overworld + "\nend\n"
payload += "local function loadHall(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += hall + "\nend\n"
payload += "local function loadPrivate(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += rollback + "\nend\n"
# Published start v27 matches 5111a87. Recreate its omit-unknown-field behavior
# by removing the single new persistence assignment so this also works in shallow checkouts.
rollback_assignment = "then data.dailySignalDay=day end"
assert rollback.count(rollback_assignment) == 1
old = rollback.replace(rollback_assignment, "then end")
payload += "local function loadOld(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += old + "\nend\n"
payload += """
local world, hall, private, old = loadModule("Overworld"), loadHall("Hall"), loadPrivate("Private"), loadOld("Old")
local p={SetAttribute=function(self, key, value) self[key]=value end}
local sessions={}
local closing=false
local notice
local function state(_, message) notice=message end
local claimDailySignal=(function()
""" + claim + """
end)()(sessions,function() return closing end,state)
local function enter(data, writable)
 sessions[p]={data=data,canSave=writable,nextAutosaveAt=now+30}
 return sessions[p]
end

claimDailySignal(p, 20)
local data, writable = world.Load(41)
assert(writable)
local session=enter(data,writable)
for _,unavailable in ipairs({"testBaseline","portalTransfer","saveDelayed","autosaveInFlight"}) do
 session[unavailable]=true
 claimDailySignal(p,20)
 assert(data.coins==0 and data.dailySignalDay==nil, "Blocked QA session earned coins: "..unavailable)
 session[unavailable]=nil
end
closing=true
claimDailySignal(p,20)
assert(data.coins==0)
closing=false
claimDailySignal(p,20)
assert(data.coins==10 and data.dailySignalDay==20 and p.StagedDailySignalDay==20 and session.nextAutosaveAt==0)
assert(notice:find("Saves with your progress",1,true))
claimDailySignal(p,20)
claimDailySignal(p,19)
assert(data.coins==10,"Duplicate or backward clock paid again")

beforeFailures=3
assert(not world.Save(41,data),"Pre-commit outage did not fail")
assert(records.Player_41.coins==0 and records.Player_41.dailySignalDay==nil,"Outage committed half of the reward")
claimDailySignal(p,20)
assert(data.coins==10,"Retry paid before existing progress could save")
afterFailures=1
assert(world.Save(41,data,true),"Lost response did not reconcile")
assert(records.Player_41.coins==10 and records.Player_41.dailySignalDay==20,"Save split wallet and claim")
local inHall, hallCanSave=hall.Load(41,true)
assert(hallCanSave and inHall.dailySignalDay==20 and inHall.coins==10,"QA Hall dropped daily claim")
assert(hall.Save(41,inHall,true))
data,writable=world.Load(41,true)
assert(writable)
enter(data,writable)
claimDailySignal(p,20)
assert(data.coins==10,"Same-day rejoin paid again")
claimDailySignal(p,21)
assert(data.coins==20 and data.dailySignalDay==21,"UTC rollover did not pay")
assert(world.Save(41,data,true))
sessions[p]=nil
claimDailySignal(p,21)
assert(records.Player_41.coins==20 and records.Player_41.dailySignalDay==21,"Departed session modified its released profile")
now=86400*18
data,writable=world.Load(41,true)
assert(writable and data.dailySignalDay==21,"A backward clock stripped the claim upon rejoin")
enter(data,writable)
claimDailySignal(p,18)
assert(data.coins==20,"Backward clock paid again after reload")
assert(world.Save(41,data,true))

local compatible, compatibleCanSave=private.Load(41)
assert(compatibleCanSave and compatible.coins==20 and compatible.dailySignalDay==21,
 "Updated private reader is not compatible with a future claim marker")
assert(private.Save(41,compatible,true))

local capped,cappedWritable=world.Load(43)
assert(cappedWritable)
enter(capped,cappedWritable)
capped.coins=1000000000
claimDailySignal(p,20)
assert(capped.coins==1000000000 and capped.dailySignalDay==nil,"Cap consumed a claim without awarding coins")
capped.coins=999999996
claimDailySignal(p,20)
assert(capped.coins==1000000000 and capped.dailySignalDay==20,"Partial claim exceeded the wallet cap")

local oldProfile, oldCanSave=old.Load(41)
assert(oldCanSave and oldProfile.coins==20 and oldProfile.dailySignalDay==nil and old.Save(41,oldProfile,true),
 "Control did not reproduce how a pre-daily writer drops the claim")
data,writable=world.Load(41)
assert(writable and data.dailySignalDay==nil and data.coins==20,"Old writer incompatibility was not retained")

beforeFailures=3
local temporary,canSave=world.Load(42)
assert(not canSave)
enter(temporary,canSave)
claimDailySignal(p,21)
assert(temporary.coins==0 and temporary.dailySignalDay==nil,"Unavailable acquisition gave temporary coins")
assert(world.Sanitize({dailySignalDay=21.5}).dailySignalDay==nil)
assert(world.Sanitize({dailySignalDay=math.huge}).dailySignalDay==nil)
assert(world.Sanitize({dailySignalDay=1000000}).dailySignalDay==nil)
print("PASS QA daily availability, duplicate/backward clock, atomic outage and retry, cross-place rejoin, rollover, and incompatible writer control")
"""
run(payload)
