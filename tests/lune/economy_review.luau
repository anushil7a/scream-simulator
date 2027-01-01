-- Offline only. Real KO, XP, coin and gear code with fake players and a simulated clock.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local modules={}
local function shared(name)
 if not modules[name] then
  local parent=setmetatable({WaitForChild=function(_,key) return key end},{__index=function(_,key) return key end})
  local env=table.clone(rb)
  env.script={Parent=parent}
  env.require=shared
  modules[name]=luau.load(fs.readFile("src/ReplicatedStorage/Shared/"..name..".luau"),{environment=env})()
 end
 return modules[name]
end
local config,gear,shop=shared("Config"),shared("GearCatalog"),shared("ShopCatalog")
local attack,voice,training=shared("SustainedAttack"),shared("VoiceCombat"),shared("TrainingRules")
local ledger,credit=shared("BoostLedger"),shared("CombatCredit")
local daily,resident=shared("DailySignalAmount"),shared("SustainedRewards")
local roster=shared("BossCatalog").Entries
local sessions,players={},{}
local server=fs.readFile("src/ServerScriptService/Bootstrap.server.luau")
local first=assert(server:find("local function rewardAmount(",1,true))
local last=assert(server:find("local function stopQuest(",first,true))
local env={
 Config=config,VoiceCombat=voice,TrainingRules=training,Credit=credit,
 sessions=sessions,Players={GetPlayerByUserId=function(_,id) return players[id] end},
 parts=function() end,state=function() end,rewardHistory={pairs={}},
 Entitlements={HasEncore=function(p) return p.vip end,HasDoubleXP=function(p) return p.double end},
 Commerce={Multiplier=function(p,kind) return ledger.Multiplier(p.ledger,kind,p.time) end},
}
local pay,coins,xp,record,ko=luau.load(server:sub(first,last-1)
 .."\nreturn rewardAmount,coins,xp,recordCredit,awardCombatKO",{environment=env})()
local function player(vip,double,timed,level)
 local p={UserId=#players+1,vip=vip,double=double,time=0}
 players[p.UserId]=p
 if timed then p.ledger=assert(ledger.GrantActive(nil,"local-xp","xp",0)) end
 sessions[p]={rewardIdentity={},data={coins=0,xp=0,level=level or 1,combatChallenges={}}}
 return p,sessions[p].data
end
-- Check independent remainders across many tiny rewards, simultaneous boosts,
-- exact expiry, fixed grants and balance caps. No Marketplace calls.
for _,vip in {false,true} do
 for _,double in {false,true} do
  for _,timed in {false,true} do
   local p,d=player(vip,double,timed)
   p.ledger=assert(ledger.GrantActive(p.ledger,"local-coins","coins",0))
   local totalX,totalC=0,0
   for n=1,100 do
    totalX+=pay(p,sessions[p],"xp",1)
    totalC+=pay(p,sessions[p],"coins",1)
    local bonus=vip and math.floor(n/10) or 0
    assert(totalX==n*((double or timed) and 2 or 1)+bonus,"XP stacking or carry error")
    assert(totalC==2*n+bonus,"Coin stacking or carry error")
   end
   p.time=ledger.Duration
   assert(xp(p,10)==(double and 20 or 10)+(vip and 1 or 0),"Expiry changed XP")
   assert(coins(p,10)==10+(vip and 1 or 0),"Expiry changed coins")
   assert(xp(p,10,true)==10,"Boosted fixed grant")
   d.level=config.MaxLevel-1
   d.xp=config.XPToNext(d.level)-1
   d.coins=999999999
   assert(xp(p,10)==1 and xp(p,10)==0 and d.xp==0 and coins(p,10)==1,"Cap overflow")
  end
 end
end
local cost,totalXP,lateXP=0,0,0
for _,item in gear.Items do cost+=item.price end
for l=1,config.MaxLevel-1 do
 totalXP+=config.XPToNext(l)
 if l>=90 then lateXP+=config.XPToNext(l) end
end
print("XP to cap / last ten, full gear cost",totalXP,lateXP,cost)
for _,pass in {"Spectrum","Encore","Afterimage","AuraCollection","PremiumBeam","DoubleXP","Loadouts","Finishers"} do
 local item=assert(shop.Get(pass),pass)
 assert(item.kind=="pass")
 print("Planning value",pass,item.suggestedPrice)
end
local function pace(name,vip,double,timed)
 local p,d=player(vip,double,timed)
 local nextGear,kills,spent,mark=1,0,0,2
 local hour,late,firstBuy
 local times={}
 while d.level<config.MaxLevel do
  local tier=training.Recommended(d.level)
  local stats=voice.Stats(d.level,.8,false,false,gear.Multiplier(d))
  local damage=attack.ContactDps(stats.maxDps,stats.power)*attack.MaxDuration*.75
  local casts=math.ceil(tier.health/damage)
  local dt=casts*(attack.MaxDuration+attack.Cooldown)+8
  if not hour and p.time+dt>3600 then
   hour=string.format("L%d %dHP %.2fDPS %.2fcore %dgear",d.level,stats.health,stats.maxDps,stats.width,nextGear-1)
  end
  p.time+=dt
  local life={}
  record(life,p,tier.health,tier.health,p.time)
  ko(life,p,tier.level,tier.health,tier.xp,p.time,nil,tier)
  kills+=1
  assert(kills<10000 and next(life)==nil,"Training progression stalled")
  while gear.Items[nextGear] do
   local item=gear.Items[nextGear]
   if d.level<item.level or d.coins<item.price then break end
   assert(gear.Act(d,item.id,"buy"))
   firstBuy=firstBuy or p.time
   spent+=item.price
   nextGear+=1
  end
  while config.Sounds[mark] and d.level>=config.Sounds[mark].level do
   times[mark-1]=string.format("%.1f",p.time/60)
   if config.Sounds[mark].level==90 then late=p.time end
   mark+=1
  end
 end
 local base=kills*5
 assert(#times==10 and d.coins+spent==base+(vip and math.floor(base/10) or 0),"Coin conservation")
 print(name,table.concat(times," "),hour,string.format("first %.1fm late %.1fm KOs %d earned %d spent %d wallet %d",
  firstBuy/60,(p.time-late)/60,kills,spent+d.coins,spent,d.coins))
 return p.time,kills
end
local free=pace("Free",false,false,false)
local vip=pace("VIP",true,false,false)
local double=pace("Double",false,true,false)
local combo,kills=pace("Both",true,true,false)
local overlap,otherKills=pace("Both + timed",true,true,true)
local timed=pace("Timed only",false,false,true)
assert(combo==overlap and kills==otherKills and combo<double and double<vip and vip<free and timed<free and timed>double)
-- Isolated source baskets. Do not add them to the training route above.
local function basket(label,rows)
 local count,baseX,baseC=0,0,0
 local combined=player(true,true,false,95)
 local combinedX,combinedC=0,0
 for _,q in rows do
  if q.retired then continue end
  count+=1
  baseX+=q.xp
  baseC+=q.coins
  combinedX+=xp(combined,q.xp)
  combinedC+=coins(combined,q.coins)
 end
 assert(combinedX==2*baseX+math.floor(baseX/10) and combinedC==baseC+math.floor(baseC/10))
 print(label,count,"base",baseX,baseC,"both",combinedX,combinedC)
end
basket("Active quests",config.Quests)
basket("Boss roster",roster)
local x,c,cap=0,0,0
for day=1,28 do
 local tier,index=daily.Status(day,day>1 and day-1 or nil,day-1)
 local co,ex=daily.Reward(tier,index,false)
 x+=ex;c+=co;cap+=daily.Reward(tier,index,true)
end
assert(x==3224 and c==1248 and cap==2054 and cap==c+x/4,"28-claim daily budget drift")
print("Daily 28 claims XP/coins/capped coins",x,c,cap)
-- A returning player advances once per claim, never per day of absence.
-- Compare consecutive claims with four-day and monthly gaps past the cycle.
local function returns(gap)
 local previous,count,earned,coins,firstGear=nil,nil,0,0,nil
 for visit=1,35 do
  local day=100+visit*gap
  local tier,index,claimed=daily.Status(day,previous,count)
  assert(not claimed and tier==math.min(4,math.ceil(visit/7)) and index==(visit-1)%7+1)
  previous,count=day,(tier-1)*7+index
  local co,ex=daily.Reward(tier,index,false)
  local capped,extra=daily.Reward(tier,index,true)
  assert(extra==0 and capped==co+ex/4)
  coins+=co;earned+=ex
  if not firstGear and coins>=gear.Get("Megaphone").price then firstGear=visit end
  for _,early in {day-1,day} do
   local visibleTier,visibleIndex,locked=daily.Status(early,previous,count)
   assert(locked and tier==visibleTier and index==visibleIndex,"Retry allowed or paid ahead")
  end
 end
 assert(firstGear==5 and earned==4216 and coins==1632,"Daily progression pacing changed")
 print("Daily 35 claims, days apart, XP, coins, first starter gear claim",gap,earned,coins,firstGear)
end
returns(1);returns(4);returns(30)
local intent,cooldowns={},{}
local rC,rX=0,0
for id=1,resident.Limit+1 do
 for _,mode in {{true,false},{false,true},{false,true}} do
  local co,ex=resident.Hit(intent,cooldowns,id,0,mode[1],mode[2])
  rC+=co;rX+=ex
 end
end
assert(rC==resident.KOCoins*resident.Limit and rX==resident.KOXP*resident.Limit)
print("Resident capped cast XP/coins",rX,rC)
local fighter,profile=player(false,false,false,50)
local victim=player(false,false,false,50)
local hp=config.HealthForLevel(50)
for index=0,3 do
 local life={}
 local now=index*credit.RepeatCooldown
 record(life,fighter,hp,hp,now)
 ko(life,fighter,50,hp,config.PlayerKOXP(50),now,victim)
end
assert(profile.xp==682 and profile.coins==35,"Repeat KO taper changed")
-- Matched playtime, one return per UTC day. Supplied passes are hypothetical
-- ownership flags. No marketplace, real players, live claims or progress.
local claimFactory=luau.load(fs.readFile("staging/master-overworld/DailySignalClaim.luau"),{
 environment={game={GetService=function(_,name)
  assert(name=="ReplicatedStorage")
  return {Shared={DailySignalAmount=daily}}
 end},require=function(ref) assert(ref==daily);return ref end},
})()
local claim=claimFactory(sessions,function()return false end,function()end,xp,true)
-- Replay the same free account events from the first Overworld visit.
-- Keep purchase order fixed even when the second item becomes affordable early.
local function firstVisit(beach)
 local p,d=player(false,false,false)
 p.SetAttribute=function()end
 sessions[p].canSave=true
 claim(p,1)
 local rookie=training.Tiers[1]
 local function win(at)
  local life={}
  p.time=at
  record(life,p,rookie.health,rookie.health,at)
  ko(life,p,rookie.level,rookie.health,rookie.xp,at,nil,rookie)
 end
 local function reward(q) coins(p,q.coins);xp(p,q.xp) end
 win(191)
 assert(d.coins==35 and d.coins+beach.coins<gear.Get("Megaphone").price)
 reward(config.GetQuest("garden"))
 assert(d.coins==115 and gear.Act(d,"Megaphone","buy"))
 for _,at in {410,444,562} do win(at) end
 assert(d.level==5 and d.xp==23 and d.coins==30)
 reward(beach)
 local beachXP,beachCoins=d.xp,d.coins
 reward(config.GetQuest("sprint"))
 coins(p,50) -- Nick discovery only. The observed challenge timed out.
 local affordable,unlock
 for i,at in {1240,1352,1589,1670,1739,1816,1851,1924} do
  win(at)
  if d.coins>=gear.Get("MicroSpeaker").price then affordable=affordable or i+4 end
  if i==4 then assert(gear.Act(d,"MicroSpeaker","buy")) end
  if d.level>=10 then unlock=unlock or i+4 end
 end
 assert(d.level>=10,"Metronome reward unavailable")
 reward(roster[1])
 print("First visit beach XP and wallet, second item KO, L10 KO, final level/XP/coins",
  beachXP,beachCoins,affordable,unlock,d.level,d.xp,d.coins)
 return affordable,unlock,d
end
local oldBuy,oldTier,oldProfile=firstVisit({xp=100,coins=50})
assert(oldBuy==8 and oldTier==12 and oldProfile.level==10 and oldProfile.xp==163 and oldProfile.coins==55)
local buy,tier,firstProfile=firstVisit(config.GetQuest("beach"))
assert(buy==6 and tier==oldTier and firstProfile.coins==65,"First-run beach payout drift")
assert(firstProfile.level==11 and firstProfile.xp==1,"Changed unlock or downstream challenge payout")

-- Uninterrupted open ground with full charge at departure. Walk during
-- sprint recovery. Board only for land trips after a break from combat.
local function travel(studs,offer)
 if offer.board then
  local start,acceleration,limit=42,56,config.EchoBoardSpeed
  local ramp=(limit-start)/acceleration
  local rampDistance=(start+limit)*ramp/2
  assert(studs>=rampDistance)
  return .8+ramp+(studs-rampDistance)/limit
 end
 local scale=offer.speed and 2 or 1
 local function leg(left,speed,duration)
  local dt=math.min(duration,left/(scale*speed))
  return math.max(0,left-dt*scale*speed),dt
 end
 local elapsed=0
 while studs>.001 do
  local dt
  studs,dt=leg(studs,config.SprintSpeed,config.SprintDuration)
  elapsed+=dt
  studs,dt=leg(studs,config.WalkSpeed,config.SprintRecovery)
  elapsed+=dt
 end
 return elapsed
end
local offers={
 {name="Free"}, {name="Speed",speed=true}, {name="Board",board=true},
 {name="VIP",vip=true}, {name="DoubleXP",double=true},
 {name="TimedXP",timed=true}, {name="TimedCoins",timedCoins=true},
 {name="VIP+XP",vip=true,double=true}, {name="All",vip=true,double=true,speed=true,board=true},
 {name="All+timed",vip=true,double=true,speed=true,board=true,timed=true},
}
assert(travel(350,offers[1])==10 and travel(430,offers[1])==15 and travel(350,offers[2])==5)
assert(travel(480,offers[3])==travel(480,offers[9]),"Board stacked with double speed")
local routes={{"garden",480,65},{"beach",650,90},{"delivery",390,48}}
local function visits(offer,minutes,count,input,contact)
 local p,d=player(offer.vip,offer.double,offer.timed)
 p.SetAttribute=function()end
 if offer.timedCoins then p.ledger=assert(ledger.GrantActive(nil,"local-coins","coins",0)) end
 local spent,earned,kos,gearIndex,firstBuy,firstTier,capAt=0,0,0,1
 local capFunds,nextTier,times=nil,2,{}
 local function checkpoint(at)
  if d.level>=10 and not firstTier then firstTier=at end
  while config.Sounds[nextTier] and d.level>=config.Sounds[nextTier].level do
   table.insert(times,string.format("%.1f",at/60))
   nextTier+=1
  end
  if d.level==config.MaxLevel and not capAt then capAt=at;capFunds=earned end
  while gear.Items[gearIndex] do
   local item=gear.Items[gearIndex]
   if d.level<item.level or d.coins<item.price then break end
   assert(gear.Act(d,item.id,"buy"))
   spent+=item.price;gearIndex+=1;firstBuy=firstBuy or at
  end
  assert(earned==spent+d.coins,"Mixed-route currency drift")
 end
 for visit=1,count do
  local base=(visit-1)*86400
  local start=(visit-1)*minutes*60
  local elapsed=15
  p.time=base+elapsed
  -- Rejoin clears session fractions. Only owned gear, challenge and
  -- daily counters, currency and progression survive in the simulated profile.
  sessions[p]={rewardIdentity={},data=d,canSave=true}
  local before=d.coins
  claim(p,visit)
  assert(d.dailySignalDay==visit)
  local recorded,priorLevel,priorXP=d.coins,d.level,d.xp
  claim(p,visit)
  assert(d.coins==recorded and d.level==priorLevel and d.xp==priorXP,"Duplicate daily payout")
  earned+=d.coins-before
  checkpoint(start+elapsed)
  local leg=routes[visit]
  if leg then
   local quest=assert(config.GetQuest(leg[1]))
   assert(not quest.retired)
   elapsed+=leg[3]+travel(leg[2],offer)
   p.time=base+elapsed
   earned+=coins(p,quest.coins)
   xp(p,quest.xp)
   checkpoint(start+elapsed)
  end
  elapsed+=travel(360,offer)
  local sinceBreak=0
  repeat
   local tier=training.Recommended(d.level)
   local stats=voice.Stats(d.level,input,false,false,gear.Multiplier(d))
   local casts=math.ceil(tier.health/(attack.ContactDps(stats.maxDps,stats.power)*attack.MaxDuration*contact))
   local duration=casts*attack.MaxDuration+(casts-1)*attack.Cooldown
   if elapsed+duration>minutes*60 then break end
   elapsed+=duration
   p.time=base+elapsed
   local life={}
   before=d.coins
   record(life,p,tier.health,tier.health,p.time)
   ko(life,p,tier.level,tier.health,tier.xp,p.time,nil,tier)
   kos+=1;sinceBreak+=1;earned+=d.coins-before
   checkpoint(start+elapsed)
   -- A KO leaves the last cast and respawn timers running concurrently.
   elapsed+=math.max(attack.Cooldown,config.BotRespawnSeconds)+2
   if sinceBreak==8 then
    elapsed+=15+travel(240,offer);sinceBreak=0
   end
  until elapsed>=minutes*60
 end
 local final=voice.Stats(d.level,input,false,false,gear.Multiplier(d))
 print(string.format("Visits %dx%d %s %.2f/%.2f L%d+%d %dHP %.1fDPS %dKO +%d -%d =%d %dgear first %.1fm L10 %.1fm",
  count,minutes,offer.name,input,contact,d.level,d.xp,final.health,final.maxDps,kos,earned,spent,d.coins,gearIndex-1,
  assert(firstBuy)/60,assert(firstTier)/60))
 if capAt then
  assert(#times==10 and d.xp==0)
  print("Unlock minutes",offer.name,table.concat(times," "),"wallet vs all gear at cap",capFunds-cost)
 end
 return {level=d.level,xp=d.xp,kos=kos,coins=d.coins,health=final.health,dps=final.maxDps,cap=capAt}
end
for _,scenario in {{15,4,.8,.75},{60,1,.8,.75},{15,4,.65,.55},{15,4,1,.9},{30,28,.8,.75}} do
 local runs={}
 for _,offer in offers do runs[offer.name]=visits(offer,table.unpack(scenario)) end
 for field,value in runs.All do assert(runs["All+timed"][field]==value,"Timed XP stacked in mixed visits") end
 assert(runs.Free.kos<=runs.Speed.kos and runs.Free.kos<=runs.Board.kos,"Travel benefit regressed")
 if scenario[2]==28 then
  assert(runs.Free.cap and runs.All.cap and runs.Free.cap>runs.All.cap,"Free route failed to cap")
  assert(runs.Free.health==runs.All.health and runs.Free.dps==runs.All.dps,"Equal-level raw stats diverged")
 else
  assert(runs.All.health>runs.Free.health and runs.All.dps>runs.Free.dps,"Paid progression gap missed")
  print("Full-power contact seconds Free->All, All->Free",
   string.format("%.2f %.2f",runs.All.health/runs.Free.dps,runs.Free.health/runs.All.dps))
 end
end
print("PASS offline economy scenarios. Mock sessions only. No live purchases or playtime measurements.")
