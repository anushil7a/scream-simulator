-- Trusted event simulations only. No live combat, network, or profile writes.
local Records=require("../../src/ServerScriptService/PlayerRecords")
local n=0
local function check(value,why)
    assert(value,why);n+=1
end
local function fresh(data)
    local s={data=data or {},canSave=false}
    s.records=Records.new(s)
    return s,s.records
end
local function empty(r)
    local v=r:Snapshot()
    check(v.revision==0 and not next(v.visit) and not next(v.career),"Unexpected guest or test progress")
end
local s,r=fresh()
empty(r)
check(not r:Hit({},100),"Unaccepted shot")
local miss={sequence=1}
check(r:Begin(miss) and not r:Begin(miss),"Duplicate begin")
local first={sequence=1}
check(r:Begin(first) and not r:Hit(miss,500),"Reused sequence or retired intent")
for _,value in {0,-9,0/0,math.huge,-math.huge,false,"5",{}} do
    check(not r:Hit(first,value),"Invalid damage")
    check(not r:Time("Boosted",value),"Invalid time")
    check(not r:Score("precision",value),"Invalid score")
end
check(r:Snapshot().revision==2 and not r:Snapshot().visit.connects,"Invalid input changed revision")
check(r:Hit(first,.25) and r:Hit(first,12.5),"Actual damage missing")
local second={}
check(r:Begin(second) and r:Hit(second,8),"New shot missing")
local snapshot=r:Snapshot()
for _,view in {snapshot.visit,snapshot.career} do
    check(view.casts==3 and view.connects==2,"One connection per damaging cast")
    check(view.damage==20.75 and view.best==12.75,"Best shot included other casts")
end
snapshot.career.best=500;snapshot.visit.casts=999
check(s.data.records.best==12.75 and r:Snapshot().visit.casts==3,"Snapshot aliases server state")
local _,other=fresh()
check(not other:Hit(second,10) and not other:Begin(second),"Cross-session cast")
empty(other)
for _,key in {"bossWins","trainerWins","pvpWins","assists","dodges"} do
    check(r:Add(key) and s.data.records[key]==1,"Missing event "..key)
end
for _,key in {"casts","connects","damage","best","duels","duelWins","dashStandard","tempo","unknown","UserId"} do
    check(not r:Add(key),"Unexpected increment "..key)
end
s.grouped=true
check(not r:Add("pvpWins") and r:Add("bossWins") and r:Add("assists"),"Party isolation")
s.grouped=nil;s.pveOnly=true
check(not r:Add("pvpWins") and r:Add("trainerWins"),"Party exit lock")
s.pveOnly=nil
for _,flag in {"testBaseline","testBeam","flight","portalTransfer","hallDuel"} do
    local blocked,records=fresh()
    blocked[flag]={}
    local intent={}
    check(not records:Begin(intent) and not records:Hit(intent,12),"Blocked cast "..flag)
    check(not records:Add("dodges") and not records:Time("Standard",1) and not records:Score("tempo",5),"Blocked outcome "..flag)
    empty(records)
    blocked[flag]=nil
    check(not records:Begin(intent) and not records:Hit(intent,10),"Blocked cast resumed")
    local valid={}
    records:Begin(valid)
    blocked[flag]={}
    check(not records:Hit(valid,5),"Mid-cast mode change "..flag)
    blocked[flag]=nil
    check(not records:Hit(valid,5) and not records:Snapshot().career.damage,"Interrupted cast restored")
end
local baseline=s.data
s.testBaseline=baseline
s.data={records={best=999,damage=999,duels=999}}
check(r:Snapshot().career.best==12.75 and not r:Add("bossWins"),"Sandbox leaked")
s.testBaseline=nil
s.data={records={casts=400,damage=600,best=180,dashStandard=7251,precision=900}}
local shot={}
r:Begin(shot);r:Hit(shot,15)
check(s.data.records.casts==401 and baseline.records.casts==3,"Replaced data not respected")
check(r:Snapshot().visit.best==15 and s.data.records.best==180,"Visit best replaced career")
check(r:Time("Standard",8.2224) and r:Snapshot().visit.dashStandard==8222 and s.data.records.dashStandard==7251,"Wrong visit time")
check(not r:Time("Standard",9) and not r:Time("Turbo",1),"Invalid category or inferior run")
check(r:Time("Boosted",5.2507) and r:Time("Standard",7.111),"Valid classes")
check(s.data.records.dashBoosted==5251 and s.data.records.dashStandard==7111,"Dash classes mixed")
for _,key in {"precision","chain","tempo"} do
    check(r:Score(key,120) and not r:Score(key,100) and r:Score(key,140),"Wrong score high")
    check(r:Snapshot().visit[key]==140,"Wrong personal best")
end
check(s.data.records.precision==900 and not r:Score("damage",5000),"Arcade corrupted other data")
check(not r:Duel("win"),"No match")
s.hallDuel={token=5}
check(not r:Duel("exit") and r:Duel("win") and not r:Duel("win") and not r:Duel("loss"),"Repeated result")
s.hallDuel.token=7
check(r:Duel("draw"),"Rematch counted as duplicate")
s.hallDuel={token=7}
check(r:Duel("loss"),"New match discarded")
check(s.data.records.duels==3 and s.data.records.duelWins==1 and s.data.records.duelDraws==1 and not s.data.records.pvpWins,"Friendly result leaked")
s.flight=true;s.hallDuel={token=42}
check(not r:Duel("win"),"Flight counted a match")
s.flight=nil;s.hallDuel=nil
local limit=1e12
local _,stats=fresh({records={name="test",level=20,private={UserId=7},best=math.huge,casts=-10,tempo=11.9,dodges=limit+1}})
local cleaned=stats:Snapshot().career
check(not cleaned.tempo and cleaned.dodges==limit and not cleaned.private and not cleaned.name and not cleaned.level and not cleaned.best and not cleaned.casts,"Private or corrupt fields leaked")
check(not stats:Score("tempo",17.5),"Fractional high score")
local saturated,duels=fresh({records={duels=limit,duelWins=limit}})
saturated.hallDuel={token=1}
check(duels:Duel("draw") and not saturated.data.records.duelDraws and duels:Snapshot().visit.duelDraws==1,"Saturated results became inconsistent")
local capped={}
check(stats:Begin(capped) and stats:Hit(capped,1e15),"Large event missing")
check(stats:Score("chain",1e15) and stats:Time("Boosted",1e15),"Large records rejected")
for _,key in {"best","damage","chain","dashBoosted"} do
    check(stats:Snapshot().career[key]==limit and stats:Snapshot().visit[key]==limit,"Overflow "..key)
end
for key,value in s.data.records do
    check(type(key)=="string" and type(value)=="number","Session object leaked into profile")
end
print("PASS",n,"server record checks: cast accounting, scoped wins, mode boundaries, duel rematches, category bests, snapshots and caps")
