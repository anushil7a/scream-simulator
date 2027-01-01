"""Execute actual Config/Profiles with real pure rules and mocked engine services.

No Roblox data is read/written. Covers the temporary level-cap reduction and
preservation of pre-cap progress through repeated sanitize/save snapshots.
"""
from config_fixture import inline_compact_layout
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
config = (root / "src/ReplicatedStorage/Shared/Config.luau").read_text()
config=inline_compact_layout(config,root)
profiles = (root / "src/ServerScriptService/Profiles.luau").read_text()
preamble = r'''
local Healing=require("../src/ReplicatedStorage/Shared/Healing")
local Combat=require("../src/ReplicatedStorage/Shared/VoiceCombat")
local Progression=require("../src/ReplicatedStorage/Shared/Progression")
local Lease=require("../src/ReplicatedStorage/Shared/ProfileLease")
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local script={Parent={WaitForChild=function(_,name)return name end}}
local config
local require=function(name)
 if name=="Healing" then return Healing elseif name=="VoiceCombat" then return Combat elseif name=="Progression" then return Progression
 elseif name=="Config" then return config elseif name=="Lease" then return Lease end
 error("Unexpected dependency "..tostring(name))
end
local function loadConfig()
'''
between = r'''
end
config=loadConfig()
local services={DataStoreService={GetDataStore=function()error("No real stores in migration tests")end},
 ReplicatedStorage={Shared={Config="Config",ProfileLease="Lease"}},
 RunService={IsStudio=function()return true end},HttpService={GenerateGUID=function()return "test-owner"end}}
local game={JobId="migration-test",GetService=function(_,name)return services[name]end}
local warn=function()end
local function loadProfiles()
'''
checks = r'''
end
local P=loadProfiles();local checks=0
local function check(v,msg) assert(v,msg);checks+=1 end
check(config.MaxLevel==100 and Progression.MaxLevel==100 and Combat.MaxLevel==100,"Inconsistent caps")
check(#config.Sounds==11,"Expected base plus ten unlocks")
for level=1,100 do
 local style=config.SoundForLevel(level)
 check(style.level==(level<10 and 1 or math.floor(level/10)*10),"Unlock cadence")
 check(config.GetSound(style.id)==style,"Canonical style lookup")
end
for oldLevel=30,300,5 do
 local style=config.GetSound("VoiceStyle"..oldLevel)
 check(style and style.level<=100,"Retired style not resolved")
end
check(config.GetSound("VoiceStyle301")==nil and config.GetSound("VoiceStyle31")==nil,"Invalid aliases accepted")
for _,level in ipairs({1,5,9,10,25,50,99,100,101,150,299,300}) do
 local raw={schemaVersion=3,level=level,xp=17,sound="VoiceStyle300",coins=243,
  amplifierOwned=true,amplifierEquipped=true,achievements={FoundNick=true},
  availableQuests={garden=true},quests={garden={progress=2,claimed=false}},settings={volume=.4}}
 local a=P.Sanitize(raw)
 check(a.schemaVersion==6 and a.level==math.min(100,level),"Migration cap")
 check(a.legacyProgress.level==level and a.legacyProgress.xp==17 and a.legacyProgress.sound==raw.sound,"Legacy progress lost")
 check(a.coins==243 and a.amplifierOwned and a.amplifierEquipped and a.achievements.FoundNick,"Unrelated ownership lost")
 check(a.quests.garden.progress==2 and a.availableQuests.garden and a.settings.volume==.4,"Unrelated task/settings lost")
 check(config.GetSound(a.sound).level<=a.level,"Equipped locked style")
 if level>=100 then check(a.xp==0,"Cap XP not cleared") else check(a.xp==17,"XP unexpectedly lost") end
 a.coins+=10
 local b=P.Sanitize(a);local c=P.Sanitize(b)
 check(c.legacyProgress.level==level and c.legacyProgress.xp==17 and c.legacyProgress.sound==raw.sound,"Repeated migration replaced archive")
 check(c.coins==253 and c.level==a.level and c.sound==a.sound,"Repeated sanitize changed live data")
 check(c.legacyProgress~=b.legacyProgress,"Archive retained mutable reference")
end
for version=0,5 do
 local raw={schemaVersion=version,level=32,xp=5,coins=241,records={casts=84}}
 local promoted=P.Sanitize(raw)
 check(promoted.schemaVersion==6 and promoted.level==32 and promoted.xp==5 and promoted.coins==241,"Schema promotion lost progress")
 check(next(promoted.records)==nil,"Pre-v6 field became personal records")
 check((promoted.legacyProgress~=nil)==(version<4),"Archive cutoff followed writer schema")
 raw.legacyProgress={level=249,xp=107,sound="VoiceStyle300"}
 local archive=P.Sanitize(P.Sanitize(raw)).legacyProgress
 check(archive.level==249 and archive.xp==107 and archive.sound=="VoiceStyle300","Pre-cap archive replaced")
end
local unstamped=P.Sanitize({level=290,xp=20,records={casts=3}})
check(unstamped.schemaVersion==6 and unstamped.legacyProgress.level==290 and not next(unstamped.records),"Unstamped migration failed")
local fresh=P.Default()
check(fresh.schemaVersion==6 and not next(fresh.records) and fresh.records~=P.Default().records,"New records shared or populated")
local totals={casts=12,connects=9,damage=640.25,best=90.75,dodges=1e12,bossWins=1,trainerWins=4,pvpWins=5,
 assists=7,duels=3,duelWins=2,duelDraws=1,dashStandard=12732,dashBoosted=8103,precision=2,chain=4,tempo=6}
fresh.records=totals
local saved=P.Sanitize(fresh)
local restoredRecords=P.Sanitize(saved).records
check(saved.records~=totals and restoredRecords~=saved.records,"Mutable record snapshot")
for key,value in pairs(totals) do
 check(restoredRecords[key]==value,"Record lost on migration: "..key)
 for _,bad in ipairs({0,-1,1e12+1,0/0,math.huge,-math.huge,false,"1",{}}) do
  local malformed=table.clone(totals);malformed[key]=bad
  check(P.Sanitize({schemaVersion=6,records=malformed}).records[key]==nil,"Invalid record accepted: "..key)
 end
 if key~="damage" and key~="best" then
  local fractional=table.clone(totals);fractional[key]=0.5
  check(P.Sanitize({schemaVersion=6,records=fractional}).records[key]==nil,"Fractional count or time: "..key)
 end
end
local function recordsOf(value) return P.Sanitize({schemaVersion=6,records=value}).records end
check(not next(recordsOf(false)) and not next(recordsOf({owner=1,connects=3,best=4,duelWins=1,duelDraws=1})),"Unsupported or orphaned records")
local invalid=recordsOf({casts=1,connects=2,damage=5,best=6,duels=2,duelWins=2,duelDraws=1,dashStandard=4012})
check(invalid.casts==1 and invalid.damage==5 and invalid.duels==2 and invalid.dashStandard==4012,"Conflict erased valid sibling records")
check(not invalid.connects and not invalid.best and (invalid.duelWins or 0)+(invalid.duelDraws or 0)<=2,"Impossible personal records survived")
local completed=P.Sanitize({schemaVersion=4,achievements={FirstBeam=true}})
local book=P.Sanitize({schemaVersion=4,bossMastery={medals={typhon=true,unknown=true},weekly={typhon=true,ignis=true},week=2960,crowns=3}})
local copy=P.Sanitize(book).bossMastery
book.bossMastery.medals.typhon=false
check(copy.medals.typhon==true and copy.weekly.typhon and copy.week==2960 and copy.crowns==3,"Medals lost on reload")
check(copy.medals.unknown==nil and copy.weekly.ignis==nil,"Invalid weekly progress retained")
local marks=P.Sanitize({schemaVersion=5,journey={route="Hold",entry=true,started=true,won=false,extra="pii",home="true"}})
local rejoined=P.Sanitize(marks).journey
marks.journey.entry=nil
check(rejoined.route=="Hold" and rejoined.entry and rejoined.started and not rejoined.won,"Journey lost on reload")
check(rejoined.extra==nil and rejoined.home==nil,"Unknown journey data retained")
local damaged=P.Sanitize({bossMastery={medals=1,weekly={},week=0/0,crowns=math.huge}}).bossMastery
check(not damaged.week and not next(damaged.medals) and damaged.crowns==0,"Malformed medal progress")
check(P.Sanitize(completed).achievements.FirstBeam==true,"First beam completion lost on reload")
check(P.Sanitize({achievements={FirstBeam="true"}}).achievements.FirstBeam==nil,"Invalid first beam flag accepted")
local objectives=P.Sanitize({schemaVersion=4,level=50,xp=12,combatChallenges={fighters=2,elite=99,cover=0/0,unknown=7}})
check(objectives.combatChallenges.fighters==2 and objectives.combatChallenges.elite==1 and objectives.combatChallenges.cover==0 and objectives.combatChallenges.unknown==nil,"Challenge sanitization failed")
local reload=P.Sanitize(objectives)
check(reload.combatChallenges.fighters==2 and reload.level==50 and reload.xp==12,"Challenge reload changed progress")
local new=P.Sanitize(P.Default());check(new.legacyProgress==nil,"New profile archived synthetic old data")
local legacy=P.Sanitize({schemaVersion=4,level=14,customColor="abcdEF",useCustomColor=true})
check(legacy.styleKit.style==0 and legacy.styleKit.vip and next(legacy.styleKit.slots)==nil,"Legacy profile did not receive default styles")
check(legacy.level==14 and legacy.legacyProgress==nil and legacy.customColor=="ABCDEF" and legacy.useCustomColor,"Style migration changed unrelated legacy data")
local restored=P.Sanitize({schemaVersion=4,styleKit={pattern=1,style=2,aura=2,dodge=1,finisher=1,vip=false,owned=true,slots={
 ["4"]={pattern=1,style=2,aura=2,dodge=1,finisher=1,vip=false,customColor="abcdEF",useCustomColor=true,passes={Loadouts=true}},
 ["3"]={pattern=-1,style={},customColor="red",useCustomColor=true},["5"]={}}}})
local again=P.Sanitize(restored)
local kit=again.styleKit
check(kit~=restored.styleKit and kit.slots["4"]~=restored.styleKit.slots["4"],"Style snapshot kept mutable references")
check(not kit.vip and kit.style==2 and kit.pattern==1 and kit.aura==2 and kit.dodge==1 and kit.finisher==1,"Style selections lost across save")
check(kit.slots["4"].customColor=="ABCDEF" and kit.slots["4"].useCustomColor and not kit.slots["4"].vip,"Preset color or VIP lost")
check(not kit.owned and not kit.slots["4"].passes and not kit.slots["5"],"Untrusted ownership or extra slots persisted")
check(kit.slots["3"].pattern==0 and kit.slots["3"].style==0 and not kit.slots["3"].useCustomColor and not kit.slots["3"].customColor,"Corrupt preset survived")
local bad=P.Sanitize({schemaVersion=4,level=math.huge,xp=0/0,legacyProgress={level=math.huge,xp="bad",sound={}}})
check(bad.level==1 and bad.xp==0 and bad.legacyProgress.level==1 and bad.legacyProgress.xp==0 and bad.legacyProgress.sound==nil,"Malformed archive not sanitized")
local old=P.Sanitize({level=5,xp=0,sound="IyoPop"})
check(old.sound=="TinyAah" and old.legacyProgress.sound=="IyoPop","Moved unlock not archived safely")
local unrelated=P.Sanitize({schemaVersion=4,level=20,xp=0,sound="not-a-style"})
check(unrelated.sound=="TinyAah","Invalid style became unlocked selection")
print("PASS "..checks.." actual Config/Profiles level-100 migration checks (mock engine)")
'''
with tempfile.NamedTemporaryFile(mode="w", suffix=".luau", prefix=".migration_", dir=root / "tests", delete=False) as f:
    path = Path(f.name)
    f.write(preamble + config + between + profiles + checks)
try:
    subprocess.run(["luau", str(path)], cwd=root, check=True)
finally:
    path.unlink()
