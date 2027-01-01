-- Production aim, protocol and adapter with scripted server contexts.
-- Synthetic timing and a single confirmed target, no live voice or purchases.
local Attack=require("../../src/ReplicatedStorage/Shared/SustainedAttack")
local Combat=require("../../src/ReplicatedStorage/Shared/VoiceCombat")
local Adapter=require("../../src/ServerScriptService/SustainedAttackAdapter")
local aim=require("../../src/ServerScriptService/SustainedAim")
local V=require("@lune/roblox").Vector3.new
local api=Adapter.new(Attack,Combat,aim)
local avatar={}
local function context(hold,mastery,level,gear)
 return {origin=V(0,0,0),character=avatar,level=level or 1,gearMultiplier=gear or 1,
  holdPvE=hold,voiceMastery=mastery}
end
local function request(seq,sample,power)
 return {aim=V(0,0,25),sequence=seq,sample=sample,power=power,voiceMastery=true,
  holdPvE=true,maxDps=999,damage=999,level=100,gearMultiplier=1.32,targets={"forged"}}
end
local function same(a,b) return math.abs(a-b)<1e-6 end
local function cast(ctx,full)
 local s=api.New()
 local function expected(t)
  local raw=full and 1 or ctx.holdPvE and Attack.HoldPower(t) or .31
  return Combat.Stats(ctx.level,raw,false,false,ctx.gearMultiplier)
 end
 local packet=request(1,0,ctx.holdPvE and 0 or .31)
 assert(api.Begin(s,0,packet,ctx))
 assert(s.intent.voiceMastery==full and s.intent.holdPvE==ctx.holdPvE)
 assert(s.protocol.active.holdPvE==ctx.holdPvE and s.intent.level==ctx.level)
 assert(same(s.protocol.active.power,expected(0).power))
 local damage,count=0,0
 for index=1,160 do
  local t=index/40
  if index%5==0 and t<4 then
   local pulse=request(1,index,ctx.holdPvE and 0/0 or .31)
   pulse.voiceMastery=not full
   assert(api.Pulse(s,t,pulse,ctx))
   assert(same(s.protocol.active.power,expected(t).power))
  end
  local hits,ended=api.Step(s,t,ctx,function(_,direction,stats)
   count+=1
   local want=expected(t)
   assert(direction.Z==1 and same(stats.power,want.power) and same(stats.range,want.range))
   assert(stats.maxDps==want.maxDps and stats.width==want.width)
   return {"trainer"}
  end)
  for _,hit in hits do assert(hit.id=="trainer");damage+=hit.damage end
  if t==4 then assert(ended.reason=="duration" and ended.nextStart==9 and not s.intent) end
 end
 assert(count==20 and damage<=Combat.Stats(ctx.level,1).maxDps*Attack.MaxDuration)
 return damage
end
assert(cast(context(true,true),true)==60)
assert(cast(context(true,true,100,1.32),true)==440)
assert(cast(context(true,false),false)==48)
assert(cast(context(true,"true"),false)==48)
assert(cast(context(true,nil,1,1.12),false)<60)
assert(cast(context(false,true),false)==cast(context(false,nil),false))

for _,wasMastered in {false,true} do
 for _,channel in {"pulse","step"} do
  local s=api.New()
  local ctx=context(true,wasMastered)
  assert(api.Begin(s,0,request(1,0,1),ctx))
  ctx.voiceMastery=not wasMastered
  local ended
  if channel=="pulse" then
   local ok,why,stop=api.Pulse(s,.2,request(1,1,1),ctx)
   assert(not ok and why=="state")
   ended=stop
  else
   local hits,stop=api.Step(s,.2,ctx,function()error("Mismatched capability resolved targets")end)
   assert(#hits==0)
   ended=stop
  end
  assert(ended.reason=="state" and ended.holdPvE and not s.intent and not s.protocol.active)
  assert(same(ended.nextStart,.2+Attack.Cooldown))
  assert(not api.Pulse(s,.3,request(1,2,1),ctx))
  local ok,why=api.Begin(s,5.19,request(2,0,1),context(false,false))
  assert(not ok and why=="cooldown")
  assert(api.Begin(s,5.2,request(3,0,1),ctx) and s.intent.voiceMastery==not wasMastered)
 end
end
local state=api.New()
assert(not api.Begin(state,0,request(1,0,1),nil))
assert(not api.Begin(state,0,request(2,0,nil),context(false,true)))
assert(api.Begin(state,0,request(3,0,1),context(true,true)))
assert(not api.Pulse(state,.2,request(3,1,1),context(false,true)) and not state.intent)
print("PASS mastery adapter: 60 vs 48 level-one damage, 440 level-100 cap, gear and mic isolation, forged fields, capability changes, shared cooldown")
