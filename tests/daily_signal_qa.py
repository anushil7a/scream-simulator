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
    overworld, bootstrap = fixture(work / "qa-overworld", 10787608691, 140676738075387, 113152333117169, isolated=True)
    hall, hall_bootstrap = fixture(work / "qa-hall", 10787608691, 113152333117169, 140676738075387, hall=True, isolated=True)
    rollback, production = fixture(work / "release", UNIVERSE_ID, 115277690549844, HALL_ID)
    release_hall, production_hall = fixture(work / "release-hall", UNIVERSE_ID, HALL_ID, 115277690549844, hall=True)
    local_profiles, local = fixture(work / "studio", 0, 0, 0)
    local_hall_profiles, local_hall = fixture(work / "studio-hall", 0, 0, 0, hall=True)
    assert f'GetDataStore("{QA_STORE}")' in overworld and f'GetDataStore("{QA_STORE}")' in hall
    assert all(QA_STORE not in profiles for profiles in (rollback, release_hall, local_profiles, local_hall_profiles))
    for role, source, persistent in (("QA Overworld", bootstrap, True), ("QA Hall", hall_bootstrap, True),
                                     ("Local Overworld", local, False), ("Local Hall", local_hall, False)):
        compact = "".join(source.split())
        assert f'require(script.Parent.DailySignalClaim)(sessions,function()returnclosingend,state,xp,{str(persistent).lower()})' in compact, f"{role} does not install a daily claim"
        assert f'SetAttribute("DailySignalMode","{"QA" if persistent else "local"}")' in compact, f"{role} does not advertise daily mode"
        assert 'elseifverb=="ClaimDailySignal"andarg==nilandclaimDailySignalthenclaimDailySignal(p,math.floor(workspace:GetServerTimeNow()/86400))' in compact, f"{role} does not accept the server-timed menu action"
        if persistent:
            assert 'SetAttribute("StagedDailySignalDay",data.dailySignalDay)' in compact
            assert 'SetAttribute("DailySignalStreak",data.dailySignalStreak)' in compact
    assert "Expedition)(stage, claimDailySignal," in bootstrap
    assert "function(player, message) state(player, message) end, true)" in bootstrap
    for directory, source in (("release", production), ("release-hall", production_hall)):
        assert "DailySignalClaim" not in source and 'SetAttribute("DailySignalMode"' not in source
        assert not list((work / directory / "src").rglob("DailySignalClaim.luau"))
    assert "local claimDailySignal = nil" in production
    for directory, source in (("qa-hall", hall_bootstrap), ("studio-hall", local_hall), ("release-hall", production_hall)):
        assert "script.Parent.Expedition" not in source
        assert not list((work / directory / "src").rglob("Expedition.luau"))

    def dispatch(source):
        return 'elseif verb=="ClaimDailySignal"' + source.split('elseif verb=="ClaimDailySignal"', 1)[1].split('elseif verb=="DevCommand"', 1)[0]

    menu_dispatch = dispatch(bootstrap)
    hall_dispatch = dispatch(hall_bootstrap)
    local_dispatch = dispatch(local)
    local_hall_dispatch = dispatch(local_hall)
    claim = (work / "qa-overworld/src/ServerScriptService/DailySignalClaim.luau").read_text(encoding="utf-8")
    xp_helper = bootstrap[bootstrap.index("local function xp("):bootstrap.index("local claimDailySignal")]
    amount = (work / "qa-overworld/src/ReplicatedStorage/Shared/DailySignalAmount.luau").read_text(encoding="utf-8")
    for directory in ("qa-overworld", "qa-hall", "studio", "studio-hall"):
        assert claim == (work / directory / "src/ServerScriptService/DailySignalClaim.luau").read_text(encoding="utf-8")
        assert amount == (work / directory / "src/ReplicatedStorage/Shared/DailySignalAmount.luau").read_text(encoding="utf-8")
        for name in ("Profiles.luau", "Bootstrap.server.luau", "DailySignalClaim.luau"):
            subprocess.run(["luau-compile", str(work / directory / "src/ServerScriptService" / name)],
                           check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["luau-compile", str(work / "qa-overworld/src/ServerScriptService/Expedition.luau")],
                   check=True, stdout=subprocess.DEVNULL)

payload = 'local progression=require("../src/ReplicatedStorage/Shared/Progression")\n' + setup.replace("__LEASE__", lease).replace("local now=1000", "local now=86400*20").replace("Progression={Challenges={},Normalize=function(l,x)return l or 1,x or 0 end}","Progression=progression") + overworld + "\nend\n"
payload += "local function loadHall(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += hall + "\nend\n"
payload += "local function loadPrivate(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += rollback + "\nend\n"
# Published start v27 matches 5111a87. Recreate its omit-unknown-field behavior
# by removing the single new persistence assignment so this also works in shallow checkouts.
rollback_assignment = rollback[rollback.index("    local day=raw.dailySignalDay"):rollback.index("    data.level,data.xp=")]
assert rollback.count(rollback_assignment) == 1
old = rollback.replace(rollback_assignment, "")
payload += "local function loadOld(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += old + "\nend\n"
date_only = rollback.replace(rollback_assignment, "    local day=raw.dailySignalDay\n    if type(day)==\"number\" and day>=0 and day<=100000 and day%1==0 then data.dailySignalDay=day end\n")
payload += "local function loadDateOnly(job)\n local game={JobId=job,GetService=function(_,name)return services[name]end}\n"
payload += date_only + "\nend\n"
payload += """
local world, hall, private, old, dateOnly = loadModule("Overworld"), loadHall("Hall"), loadPrivate("Private"), loadOld("Old"),loadDateOnly("DateOnly")
local p={SetAttribute=function(self, key, value) self[key]=value end}
local sessions={}
local closing=false
local notice
local function state(_, message) notice=message end
local dailyAmount=(function()
""" + amount + """
end)()
local totalCoins,totalXP=0,0
for index=1,7 do
 local coins,xp=dailyAmount.Reward(1,index,false)
 totalCoins+=coins;totalXP+=xp
end
assert(totalCoins==240 and totalXP==620,"Incorrect first-tier reward budget")
for tier=1,4 do
 local chestCoins,chestXP=dailyAmount.Reward(tier,7,false)
 assert(chestCoins==120+(tier-1)*24 and chestXP==280+(tier-1)*56,"Chest scaling differs from the tier")
end
local coins,xp=dailyAmount.Reward(4,7,true)
assert(coins==304 and xp==0,"Max level chest conversion incorrect")
local Config={MaxLevel=100,XPToNext=progression.XPToNext,Sounds={}}
local VoiceCombat={Stats=function()return {health=100,maxDps=1}end}
local TrainingRules={Recommended=function()return {name="Training"}end}
local function rewardAmount() error("Daily reward unexpectedly allowed a multiplier") end
local function syncHealth()end
""" + xp_helper + """
local claimFactory=(function()
local game={GetService=function()return {Shared={DailySignalAmount="DailySignalAmount"}}end}
local function require(name)assert(name=="DailySignalAmount");return dailyAmount end
""" + claim + """
end)()
local claimDailySignal=claimFactory(sessions,function() return closing end,state,xp,true)
local localClaim=claimFactory(sessions,function() return closing end,state,xp,false)
local workspace={GetServerTimeNow=function()return now end}
local function menuClaim(p,verb,arg)
 if false then return
 """ + menu_dispatch + """
 end
end
local function hallMenuClaim(p,verb,arg)
 if false then return
 """ + hall_dispatch + """
 end
end
local function localHallMenuClaim(p,verb,arg)
 local claimDailySignal=localClaim
 if false then return
 """ + local_hall_dispatch + """
 end
end
local function localWorldMenuClaim(p,verb,arg)
 local claimDailySignal=localClaim
 if false then return
 """ + local_dispatch + """
 end
end
local function enter(data, writable)
 sessions[p]={data=data,canSave=writable,nextAutosaveAt=now+30}
 return sessions[p]
end

claimDailySignal(p, 20)
local data, writable = hall.Load(41)
assert(writable)
local session=enter(data,writable)
for _,unavailable in ipairs({"testBaseline","flight","portalTransfer","saveDelayed","autosaveInFlight"}) do
 session[unavailable]=true
 claimDailySignal(p,20)
 assert(data.coins==0 and data.dailySignalDay==nil, "Blocked QA session earned coins: "..unavailable)
 session[unavailable]=nil
end
closing=true
claimDailySignal(p,20)
assert(data.coins==0)
closing=false
hallMenuClaim(p,"ClaimDailySignal",{day=99,amount=50000})
assert(data.coins==0 and data.dailySignalDay==nil,"Hall menu accepted a client-authored reward")
hallMenuClaim(p,"ClaimDailySignal",nil)
assert(data.coins==30 and data.dailySignalDay==20 and data.dailySignalStreak==1 and p.StagedDailySignalDay==20 and p.DailySignalStreak==1 and session.nextAutosaveAt==0)
assert(notice:find("Saves with your progress",1,true))
claimDailySignal(p,20)
claimDailySignal(p,19)
hallMenuClaim(p,"ClaimDailySignal",nil)
assert(data.coins==30,"Duplicate or backward clock paid again")

beforeFailures=3
assert(not hall.Save(41,data),"Pre-commit outage did not fail")
assert(records.Player_41.coins==0 and records.Player_41.dailySignalDay==nil,"Outage committed half of the reward")
claimDailySignal(p,20)
assert(data.coins==30,"Retry paid before existing progress could save")
afterFailures=1
assert(hall.Save(41,data,true),"Lost response did not reconcile")
assert(records.Player_41.coins==30 and records.Player_41.dailySignalDay==20 and records.Player_41.dailySignalStreak==1,"Save split wallet and claim")
data,writable=world.Load(41,true)
assert(writable and data.dailySignalDay==20 and data.coins==30 and data.dailySignalStreak==1,"QA Overworld dropped Hall claim")
enter(data,writable)
menuClaim(p,"ClaimDailySignal",nil)
assert(data.coins==30,"Same-day rejoin paid again")
now=86400*21
menuClaim(p,"ClaimDailySignal",{day=99,amount=50000})
assert(data.coins==30 and data.xp==0,"Menu accepted a client-authored reward")
menuClaim(p,"ClaimDailySignal",nil)
claimDailySignal(p,21)
assert(data.coins==30 and data.xp==60 and data.dailySignalDay==21 and data.dailySignalStreak==2,"UTC rollover did not pay streak XP")
assert(world.Save(41,data,true))
local inHall, hallCanSave=hall.Load(41,true)
assert(hallCanSave and inHall.dailySignalDay==21 and inHall.coins==30 and inHall.xp==60 and inHall.dailySignalStreak==2,"QA Hall dropped Overworld claim")
enter(inHall,hallCanSave)
hallMenuClaim(p,"ClaimDailySignal",nil)
assert(inHall.xp==60,"Return to Hall paid duplicate XP")
assert(hall.Save(41,inHall,true))
sessions[p]=nil
claimDailySignal(p,21)
assert(records.Player_41.coins==30 and records.Player_41.dailySignalDay==21 and records.Player_41.dailySignalStreak==2 and records.Player_41.xp==60,"Departed session modified its released profile")
now=86400*18
data,writable=world.Load(41,true)
assert(writable and data.dailySignalDay==21,"A backward clock stripped the claim upon rejoin")
enter(data,writable)
claimDailySignal(p,18)
assert(data.coins==30,"Backward clock paid again after reload")
assert(world.Save(41,data,true))

local compatible, compatibleCanSave=private.Load(41)
assert(compatibleCanSave and compatible.coins==30 and compatible.dailySignalDay==21 and compatible.dailySignalStreak==2,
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
capped.coins=0
claimDailySignal(p,23)
assert(capped.coins==0 and capped.xp==60 and capped.dailySignalDay==23 and capped.dailySignalStreak==2,"A missed day reset progress or paid backdated rewards")
for day=24,28 do claimDailySignal(p,day) end
assert(capped.dailySignalStreak==7 and capped.coins==210 and notice:find("+120 coins · +280 XP",1,true),"Day 7 chest lost a currency")
for day=30,50 do claimDailySignal(p,day) end
assert(capped.dailySignalStreak==28,"Tier 4 did not reach its chest")
now=86400*50
assert(world.Save(43,capped,true),"Tier 4 snapshot failed to save")
local tierHall,tierHallWritable=hall.Load(43,true)
assert(tierHallWritable and tierHall.dailySignalStreak==28 and hall.Save(43,tierHall,true),"Hall dropped Tier 4 snapshot")
capped,cappedWritable=world.Load(43,true)
assert(cappedWritable and capped.dailySignalStreak==28,"Tier 4 snapshot did not survive rejoin")
enter(capped,cappedWritable)
claimDailySignal(p,51)
assert(capped.dailySignalStreak==22 and p.DailySignalStreak==22,"Tier 4 did not repeat")
claimDailySignal(p,53)
assert(capped.dailySignalStreak==23,"Tier 4 missed day erased progress")
local legacy=world.Sanitize({dailySignalDay=53})
assert(legacy.dailySignalStreak==1,"Date-only record migration failed")
assert(world.Sanitize({dailySignalDay=53,dailySignalStreak=1000}).dailySignalStreak==1,"Invalid persisted streak promoted a tier")
assert(world.Sanitize({dailySignalStreak=28}).dailySignalStreak==nil,"Unanchored streak survived sanitization")
local tier,index,claimed=dailyAmount.Status(53,53,28)
assert(tier==4 and index==7 and claimed,"Claimed chest status advanced before midnight")
local overflow=world.Sanitize({level=99,xp=progression.XPToNext(99)-5,coins=0,dailySignalDay=54,dailySignalStreak=1,schemaVersion=4})
enter(overflow,true);claimDailySignal(p,55)
assert(overflow.level==100 and overflow.xp==0 and overflow.coins==13 and overflow.dailySignalStreak==2,"XP overflow did not exchange at the cap")
overflow.dailySignalDay,overflow.dailySignalStreak=55,6
claimDailySignal(p,56)
assert(overflow.coins==203 and overflow.xp==0,"Max level chest was not converted")
local fullXP=world.Sanitize({coins=1000000000,level=1,dailySignalDay=56,dailySignalStreak=1,schemaVersion=4})
enter(fullXP,true);claimDailySignal(p,57)
assert(fullXP.coins==1000000000 and fullXP.xp==60 and fullXP.dailySignalStreak==2,"Full coin wallet incorrectly blocked XP-only reward")
for _, localMenuClaim in ipairs({localHallMenuClaim,localWorldMenuClaim}) do
 local rehearsal=world.Sanitize({coins=0,level=1})
 local rehearsalSession=enter(rehearsal,false)
 local previousCalls=calls
 now=86400*60
 localMenuClaim(p,"ClaimDailySignal",nil);localMenuClaim(p,"ClaimDailySignal",nil)
 now=86400*61
 localMenuClaim(p,"ClaimDailySignal",nil)
 assert(rehearsal.coins==30 and rehearsal.xp==60 and rehearsal.dailySignalDay==nil and rehearsal.dailySignalStreak==nil and rehearsalSession.dailySignalStreak==2,"Local rehearsal did not use the same claim rules or escaped its session")
 rehearsalSession.testBaseline={}
 now=86400*62
 localMenuClaim(p,"ClaimDailySignal",nil)
 assert(rehearsalSession.dailySignalStreak==2 and calls==previousCalls,"Local test mode consumed a claim or accessed persistence")
 sessions[p]=nil
end

local oldProfile, oldCanSave=old.Load(41)
assert(oldCanSave and oldProfile.coins==30 and oldProfile.dailySignalDay==nil and oldProfile.dailySignalStreak==nil and old.Save(41,oldProfile,true),
 "Control did not reproduce how a pre-daily writer drops the claim")
data,writable=world.Load(41)
assert(writable and data.dailySignalDay==nil and data.dailySignalStreak==nil and data.coins==30,"Old writer incompatibility was not retained")
assert(world.Save(41,data,true))
local savedTier, savedTierWritable=world.Load(44)
assert(savedTierWritable)
savedTier.dailySignalDay,savedTier.dailySignalStreak=58,15
assert(world.Save(44,savedTier,true))
local dated,datedWritable=dateOnly.Load(44,true)
assert(datedWritable and dated.dailySignalDay==58 and dated.dailySignalStreak==nil and dateOnly.Save(44,dated,true),"Date-only writer control did not erase the streak")
local migrated,migratedWritable=world.Load(44,true)
assert(migratedWritable and migrated.dailySignalDay==58 and migrated.dailySignalStreak==1,"Date-only writer migration did not preserve duplicate gate")
enter(migrated,migratedWritable);claimDailySignal(p,58)
assert(migrated.coins==0 and migrated.dailySignalStreak==1,"Date-only writer rejoin paid duplicate reward")

beforeFailures=3
local temporary,canSave=world.Load(42)
assert(not canSave)
enter(temporary,canSave)
claimDailySignal(p,21)
assert(temporary.coins==0 and temporary.dailySignalDay==nil,"Unavailable acquisition gave temporary coins")
assert(world.Sanitize({dailySignalDay=21.5}).dailySignalDay==nil)
assert(world.Sanitize({dailySignalDay=math.huge}).dailySignalDay==nil)
assert(world.Sanitize({dailySignalDay=1000000}).dailySignalDay==nil)
print("PASS streak tiers, chest, cap/conversion, local/QA availability in Hall and Overworld, Hall-first claim, shared ledger and cross-place duplicates, backward clock, atomic outage/retry, rollover and two incompatible writer controls")
"""
run(payload)
