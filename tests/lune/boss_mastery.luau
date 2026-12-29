-- Real shapes, mastery and player credit. No network, voice or persistent writes.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local Mastery=require("../../src/ServerScriptService/BossMastery")
local Patterns=require("../../src/ReplicatedStorage/Shared/BossPatterns")
local Rules=require("../../src/ReplicatedStorage/Shared/BossRules")
local catalog=luau.load(fs.readFile("src/ReplicatedStorage/Shared/BossCatalog.luau"),{environment={
 script={Parent={CompactLayout={}}},require=function(m)return m end,
}})().Entries
local cases={
 -- turn, launch z, end x, end z, dodge
 metronome={1,10,6,10,false},
 aurelia={1,10,4,10,false},
 golem={2,8,0,14,false},
 typhon={1,11,5,10,true},
 ignis={1,10,-4,10,false},
 leviathan={1,10,-6,8,false},
 conductor={5,10,5,9,false},
}
local p={UserId=1,Character={}}
local s={data={level=100,xp=0,coins=0},rewardIdentity={},acceptedCasts=1}
local function strikeFor(spec)
 local t=cases[spec.id]
 local strike=Patterns.Build(spec.id,t[1],0,t[2],spec.radius,spec.moveLeash)
 strike.at=100;strike.x=0;strike.z=0
 assert(Patterns.Hits(strike,0,t[2]),spec.id.." not on warning")
 assert(not Patterns.Hits(strike,t[3],t[4]),spec.id.." bad exit")
 return strike,rb.Vector3.new(t[3],0,t[4]),t[5]
end
local function trial(spec,day,mode)
 local b=Rules.New(spec);b.spec=spec
 local opening=spec.health*.05
 Rules.Hit(b,spec,p.UserId,s.rewardIdentity,opening,99,100)
 local credit=b.credit[1]
 local strike,position,dodge=strikeFor(spec)
 s.lastDodge=dodge and 99.75 or 0;s.dodgingUntil=dodge and 100.1 or 0
 if mode=="noDodge" then s.lastDodge=0;s.dodgingUntil=0 end
 local armed=Mastery.Evade(s,p,b,strike,100,position,false)
 if mode=="practice" or mode=="noDodge" or mode=="underLevel" then assert(not armed);return end
 assert(armed,spec.id)
 assert(not Mastery.Hit(s,p,spec,credit,100,catalog,day),"Sustained tick counted")
 if mode=="death" then p.Character={} end
 if mode=="assist" then credit.damage=opening*.1 end
 if mode=="rejoin" then s.rewardIdentity={} end
 s.acceptedCasts+=mode=="miss" and 2 or 1
 return Mastery.Hit(s,p,spec,credit,mode=="slow" and 116 or 109.2,catalog,day)
end
local at=1800000000
local typhon=catalog[4]
assert(typhon.id=="typhon")
s.testBaseline={};trial(typhon,at,"practice");s.testBaseline=nil
s.data.level=39;trial(typhon,at,"underLevel");s.data.level=100
trial(typhon,at,"noDodge")
for _,mode in {"assist","miss","rejoin","death","slow"} do
 assert(not trial(typhon,at,mode) and not s.data.bossMastery,mode)
end
for _,spec in catalog do
 assert(trial(spec,at),spec.id.." failed")
 assert(not trial(spec,at),"Duplicate award")
end
local page=Mastery.View(s.data,catalog,at)
assert(page.earned==7 and page.completed==3 and page.crowns==1)
local nextWeek=Mastery.View(s.data,catalog,page.endsAt)
assert(nextWeek.earned==7 and nextWeek.completed==0 and nextWeek.crowns==1)
local changes=0
for _,spec in catalog do
 if page.slots[spec.id].weekly~=nextWeek.slots[spec.id].weekly then changes+=1 end
 trial(spec,page.endsAt)
end
assert(changes>0 and s.data.bossMastery.crowns==2)
for _,spec in catalog do assert(not trial(spec,at),"Older clock reissued crown") end
assert(s.data.xp==0 and s.data.coins==0)
print("PASS seven boss patterns, return-shot gates, weekly rollover, duplicate and rollback resistance")
