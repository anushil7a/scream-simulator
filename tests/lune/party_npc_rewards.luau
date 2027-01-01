-- Actual roster, cast budgets, and payout module. Player sessions, health,
-- combat permission and clock are simulated. No currency or saves touched.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local Roster=require("../../src/ServerScriptService/PartyRoster")
local Budget=require("../../src/ReplicatedStorage/Shared/SustainedRewards")
local Credit=require("../../src/ReplicatedStorage/Shared/CombatCredit")
local shared={SustainedRewards=Budget,CombatCredit=Credit}
local Rewards=luau.load(fs.readFile("src/ServerScriptService/PartyNpcRewards.luau"),{environment={
    game={GetService=function(_,name) assert(name=="ReplicatedStorage");return {Shared=shared} end},
    require=function(module) return assert(module) end,
}})()
local function player(id) return {UserId=id,Name="User"..id} end
local a,b,c,d,e=player(-1),player(-2),player(3),player(4),player(5)
local roster,sessions,now,bot
local n=0
local function check(ok,msg) assert(ok,msg);n+=1 end
local function life(id)
    return {id=id or 1,maxHealth=60,health=60,credit={}}
end
local function reset()
    roster,sessions,now,bot=Roster.new(),{},100,life()
    for _,p in {a,b,c,d,e} do
        assert(roster:Add(p))
        sessions[p]={rewardIdentity={},botRewards={}}
    end
end
local function free() return true end
local function join(leader,member)
    assert(roster:Act(leader,"invite",member.UserId,now,free))
    assert(roster:Act(member,"accept",roster:View(member,now).incoming[1].id,now,free))
    now+=2
end
local function hit(p,damage,cast,first)
    local actual=math.min(damage,bot.health)
    bot.health-=actual
    local ko=bot.health==0
    cast=cast or {}
    local coins,xp=Budget.Hit(cast,sessions[p].botRewards,bot.id,now,first~=false,ko)
    return Rewards.Hit(bot,p,roster,sessions,actual,now,ko,cast.rewardedBots[bot.id]~=nil,coins,xp)
end
local function amounts(rows)
    local totals,coins,xp={},0,0
    for _,row in rows do
        assert(not totals[row.player] and row.coins>=0 and row.xp>=0 and row.coins+row.xp>0)
        assert(row.coins%1==0 and row.xp%1==0 and sessions[row.player])
        totals[row.player]=row
        coins+=row.coins;xp+=row.xp
    end
    assert(coins<=5 and xp<=3,"Overpaid NPC")
    return totals,coins,xp
end
local function expect(rows,p,coins,xp)
    local totals=amounts(rows)
    local item=totals[p]
    check(item and item.coins==coins and item.xp==xp,"Wrong payout for "..p.Name)
end

reset()
local cast={}
expect(hit(a,10,cast),a,2,1)
check(#hit(a,10,cast,false)==0,"Repeated solo hit paid")
expect(hit(a,40,cast,false),a,3,2)
expect(Rewards.Hit(life(),a,nil,sessions,60,now,true,true,5,3),a,5,3)
check(#Rewards.Hit(life(),a,nil,sessions,60,now,true,false,5,3)==0,"Solo cooldown bypass")
reset()
join(a,b)
join(a,c)
cast={}
check(#hit(b,14,cast)==0 and #hit(b,28,cast,false)==0,"Party hit paid before KO")
local payout=hit(a,100)
expect(payout,b,4,2)
expect(payout,a,1,1)
check(#payout==2,"Idle member rewarded")
check(#Rewards.Hit(bot,a,roster,sessions,18,now,true,true,5,3)==0,"Repeated KO paid")
bot.credit={};bot.health=60
check(#hit(a,60)==0,"Reset bypassed cooldown")
now+=Budget.Cooldown
bot.credit={};bot.health=60
expect(hit(a,60),a,5,3)
reset()
join(a,b)
join(c,d)
check(#hit(a,36)==0,"Early party reward")
payout=hit(c,24)
expect(payout,a,3,2)
expect(payout,c,2,1)
check(#payout==2,"Unrelated party members rewarded")
reset()
join(a,b)
expect(hit(c,36),c,2,1)
payout=hit(a,24)
expect(payout,c,1,1)
expect(payout,a,2,1)
reset()
join(a,b)
expect(hit(c,1),c,2,1)
payout=hit(b,59)
expect(payout,b,3,2)
check(#payout==1,"Solo hit paid twice")
-- A party can arrive after several unrelated solo players already tagged
-- this resident. Count every grant across the life, not just the KO array.
reset()
join(a,b)
local initial=hit(c,1)
expect(initial,c,2,1)
local second=hit(d,1)
local third=hit(e,1)
check(#second==0 and #third==0,"Distinct solo tags spent the KO pool before the party arrived")
payout=hit(a,57)
expect(payout,a,3,2)
local _,mixedCoins,mixedXP=amounts(payout)
check(#payout==1 and initial[1].coins+mixedCoins==5 and initial[1].xp+mixedXP==3,"Mixed life overpaid or withheld the pool")
check(#Rewards.Hit(bot,a,roster,sessions,57,now,true,true,5,3)==0,"Mixed life paid a duplicate KO")
-- Even if no party arrives, subsequent eligible attackers settle once.
reset()
cast={}
expect(hit(a,20,cast),a,2,1)
check(#hit(b,24)==0,"Second solo player got an up-front grant")
payout=hit(a,16,cast,false)
expect(payout,a,1,1)
expect(payout,b,2,1)
-- A denied cast and nonpositive or non-finite contacts cannot reserve
-- the first solo slot. Excluded damage still reduces the eligible pool.
reset()
for _,invalid in {0,-1,math.huge,0/0} do
    check(#Rewards.Hit(bot,b,roster,sessions,invalid,now,false,true,2,1)==0 and not next(bot.credit),"Invalid damage reserved credit")
end
sessions[b].botRewards[bot.id]=now+1
check(#hit(b,12)==0,"Denied hit received credit")
expect(hit(a,24),a,2,1)
payout=hit(c,24)
local _,partialCoins,partialXP=amounts(payout)
check(partialCoins==2 and partialXP==1,"Ineligible damage reassigned to solo hitters")
-- A stale first session's payment still counts against the knockout.
reset()
expect(hit(a,1),a,2,1)
now+=Credit.Window+1
check(#hit(b,30)==0,"Credit timeout reopened the first-hit grant")
payout=hit(c,29)
local _,remainingCoins,remainingXP=amounts(payout)
check(remainingCoins==3 and remainingXP==2,"Prior spend lost on timeout")
reset()
join(a,b)
hit(b,42)
payout=hit(c,18)
expect(payout,b,4,2)
expect(payout,c,1,1)
reset()
join(a,b)
cast={}
for id=1,10 do
    bot=life(id)
    payout=hit(a,60,cast)
    if id<=5 then expect(payout,a,5,3) else check(#payout==0,"Cast limit bypass") end
end
check(cast.paid==5 and not sessions[a].botRewards[6],"Unpaid hit consumed a cooldown")
reset()
join(a,b)
hit(a,36)
sessions[b].botRewards[1]=now+10
payout=hit(b,24)
expect(payout,a,3,1)
check(#payout==1,"Cooldown-limited finisher gained rewards")
-- A leader cannot confiscate another player's credit by kicking at the last HP.
reset()
join(a,b)
hit(b,59)
local priorRoom=roster:Group(b)
check(roster:Act(a,"kick",b.UserId,now,free),"Kick rejected")
check(roster:Group(b)~=priorRoom,"Kicked player still in shared boss room")
payout=hit(a,1)
expect(payout,b,5,3)
check(#payout==1,"Last hit stole the removed member's damage")
reset()
join(a,b)
hit(b,36)
assert(roster:Act(a,"kick",b.UserId,now,free))
join(c,b)
payout=hit(a,24)
expect(payout,a,2,1)
check(#payout==1,"Voluntary rejoin inherited prior credit")
-- Cooldown expiry is not a new resident life. One early hit plus one
-- settlement is the entire budget even when there are several solo casts.
for _,finisher in {a,b} do
    reset()
    join(b,c)
    expect(hit(a,3),a,2,1)
    for i=1,3 do
        now+=Budget.Cooldown
        check(#hit(a,3)==0,"Solo re-tag spent the KO pool")
    end
    now+=Budget.Cooldown
    payout=hit(finisher,48)
    expect(payout,finisher,3,2)
    check(#payout==1,"Payout escaped its life budget")
end
reset()
sessions[a].botRewards[1]=now+Budget.Cooldown
check(#hit(a,57)==0 and #hit(b,3)==0,"Denied damage became a full solo KO award")
reset()
expect(hit(a,3),a,2,1)
now+=Budget.Cooldown
expect(hit(a,57),a,3,2)
for _,fault in {"new session","departed","changed group","test","flight","expired","denied"} do
    reset()
    join(a,b)
    if fault=="denied" then sessions[a].botRewards[1]=now+4 end
    hit(a,36)
    if fault=="new session" then sessions[a].rewardIdentity={}
    elseif fault=="departed" then roster:Remove(a);sessions[a]=nil
    elseif fault=="changed group" then assert(roster:Act(a,"leave",nil,now,free))
    elseif fault=="test" then sessions[a].testBaseline={}
    elseif fault=="flight" then sessions[a].flight=true
    elseif fault=="expired" then now+=Credit.Window+.01 end
    payout=hit(b,24)
    check(#payout==1 and payout[1].player==b and payout[1].coins==2 and payout[1].xp==1,
        "Invalid damage reassigned or inherited: "..fault)
end
reset()
join(a,b)
hit(a,30)
bot.credit={};bot.health=60
expect(hit(b,60),b,5,3)
bot=life(2);bot.training={}
check(#hit(b,60)==0 and not next(bot.credit),"Trainer credit polluted")
-- Exhaust every whole-point two-player split in both hit orders.
for x=1,59 do
    local prior
    for _,reverse in {false,true} do
        reset()
        join(a,b)
        local first=reverse and b or a
        local last=reverse and a or b
        hit(first,reverse and 60-x or x)
        local totals,coins,xp=amounts(hit(last,1000))
        local ac=totals[a] and totals[a].coins or 0
        local ax=totals[a] and totals[a].xp or 0
        check(coins==5 and xp==3,"Incomplete fully eligible pool")
        check(x==30 or x>30 and ac>=3 and ax>=2 or x<30 and ac<=2 and ax<=1,"Last hit beat higher damage")
        check(not prior or (prior.coins==ac and prior.xp==ax),"Last hitter changed rounding")
        prior={coins=ac,xp=ax}
    end
end
reset()
join(a,b);join(a,c);join(a,d)
hit(a,24);hit(b,18);hit(c,12)
local totals,coins,xp=amounts(hit(d,6))
check(coins==5 and xp==3 and totals[a].coins>=totals[b].coins and totals[b].coins>=totals[c].coins,"Four-way rounding")
print("PASS",n,"offline ordinary NPC party payout, cap, cooldown and session checks")
