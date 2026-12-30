-- Automatic voice server adapter. Context (including origin and character identity)
-- must come from the server; only aim, power and sequence fields come from remotes.
local Adapter={}
function Adapter.new(Attack, Combat, directionFor)
 local api={}
 local function validPower(power)
  return Combat.IsFinite(power) and power>=0 and power<=1
 end
 -- Only a server-qualified Hold can use mastery. Keep the selected input
 -- and its capability fixed for the entire cast, including between pulses.
 local function usesMastery(context)
  return context~=nil and context.holdPvE==true and context.voiceMastery==true
 end
 local function sameCast(context,intent)
  return context~=nil and context.character==intent.character
   and (context.holdPvE==true)==intent.holdPvE and usesMastery(context)==intent.voiceMastery
 end
 local function holdPower(mastered,elapsed)
  return mastered and 1 or Attack.HoldPower(elapsed)
 end
 local function sampleIndex(n)
  return Combat.IsFinite(n) and n%1==0 and n>=1 and n<=2^31
 end
 function api.New()
  return {protocol=Attack.New()}
 end
 local function clear(s)
  s.intent=nil
 end
 function api.Begin(s,now,request,context)
  if type(request)~="table" then return false,"request" end
  local direction=context and directionFor(context.origin,request.aim)
  local hold=context and context.holdPvE==true
  local mastery=usesMastery(context)
  local power=hold and holdPower(mastery,0) or validPower(request.power) and request.power or nil
  local level=context and Combat.Level(context.level) or 1
  local amplifier=context~=nil and context.amplifier==true
  local megaphone=context~=nil and context.megaphone==true
  local gearMultiplier=context and context.gearMultiplier
  local stats=power and Combat.Stats(level,power,amplifier,megaphone,gearMultiplier)
  local ok,reason,ended=Attack.Begin(s.protocol,now,request.sequence,
   Combat.Stats(level,1,false).maxDps,stats and stats.power,
   context~=nil and context.character~=nil and direction~=nil)
  if not s.protocol.active then clear(s) end
  if ok then
   s.intent={character=context.character,level=level,gearMultiplier=gearMultiplier,amplifier=amplifier,
    megaphone=megaphone,aim=request.aim,sample=0,holdPvE=hold,voiceMastery=mastery}
   s.protocol.active.holdPvE=hold
  end
  return ok,reason,ended
 end
 function api.Pulse(s,now,request,context)
  local intent=s.intent;local active=s.protocol.active
  if type(request)~="table" or not intent or not active or request.sequence~=active.sequence then return false,"sequence" end
  if not sampleIndex(request.sample) or request.sample<=intent.sample then return false,"sample" end
  -- Consume even rate-rejected samples so delayed/replayed packets cannot revive input.
  intent.sample=request.sample
  local allowed=sameCast(context,intent) and directionFor(context.origin,request.aim)~=nil
  local raw=intent.holdPvE and holdPower(intent.voiceMastery,now-active.started) or request.power
  local power=validPower(raw) and Combat.Stats(intent.level,raw,intent.amplifier,intent.megaphone,intent.gearMultiplier).power or nil
  local ok,reason,ended=Attack.Pulse(s.protocol,now,request.sequence,power,allowed)
  if ok then intent.aim=request.aim end
  if not s.protocol.active then clear(s) end
  return ok,reason,ended
 end
 function api.Stop(s,now,sequence)
  local ended,reason=Attack.Stop(s.protocol,now,sequence)
  if not s.protocol.active then clear(s) end
  return ended,reason
 end
 function api.Cancel(s,now)
  local ended,reason=Attack.Cancel(s.protocol,now)
  if not s.protocol.active then clear(s) end
  return ended,reason
 end
 function api.Step(s,now,context,resolve)
  local a=s.protocol.active;local intent=s.intent
  if not a then return {} end
  local allowed=intent~=nil and sameCast(context,intent)
  local direction=allowed and directionFor(context.origin,intent.aim)
  local ids,details,beam
  if direction and Attack.NeedsTargets(s.protocol,now) then
   if intent.holdPvE then
    a.power=Combat.Stats(intent.level,holdPower(intent.voiceMastery,math.min(now-a.started,Attack.MaxDuration)),
     intent.amplifier,intent.megaphone,intent.gearMultiplier).power
   end
   -- Power was already amplified when accepted; do not amplify a second time.
   local stats=Combat.Stats(intent.level,a.power,false)
   ids,details,beam=resolve(context,direction,stats,now)
  end
  local hits,ended,reason=Attack.Step(s.protocol,now,direction~=nil and direction~=false,ids)
  if not s.protocol.active then clear(s) end
  return hits,ended,details,beam,reason
 end
 return api
end
return Adapter
