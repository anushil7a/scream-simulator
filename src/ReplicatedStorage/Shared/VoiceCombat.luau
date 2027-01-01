-- Pure rules: no client-selected damage, range, victim, or reward is authoritative.
local VoiceCombat = {}
VoiceCombat.MaxLevel = 100
VoiceCombat.Cooldown = 4
VoiceCombat.MinCapture = 0.25
VoiceCombat.MaxCapture = 1.25
VoiceCombat.CaptureExpiry = 8
VoiceCombat.MinimumPower = 0.08
-- Server-owned core diameters in studs. Lightning, fins and particles are
-- independent of the hit volume. Each unlock keeps its size until the next.
local diameters = {.52,.62,.82,1.10,1.40,1.82,2.23,2.75,3.32,4.15,5.10}
VoiceCombat.CoreEnd = .88

function VoiceCombat.CoreRadius(length,width,depth)
 if length<=0 or depth<0 or depth>=length then return 0 end
 return width*.5*math.min(1,(length-depth)/(length*(1-VoiceCombat.CoreEnd)))
end

-- Use the same finite, clipped segment in the aim preview and on the server.
-- Balls have one center. An avatar has a vertical segment through its torso
-- so a thin beam level with its head needn't pass through its root as well.
function VoiceCombat.InBeam(origin,direction,target,length,width,targetRadius,actorHalfSpan)
 local delta=target-origin
 local along=delta:Dot(direction)
 if not (length>0 and width>=0 and along>=0 and along<=length) then return false end
 local lateral=delta-direction*along
 local body=targetRadius or 0
 local radius=VoiceCombat.CoreRadius(length,width,along)+body
 local distance=lateral.Magnitude
 if distance<=radius then return true,0 end
 if not actorHalfSpan or distance>actorHalfSpan+body+width*.5 then return false end
 -- At a vertical offset y, the center projects to along+direction.Y*y.
 -- Minimize squared separation minus squared reach on the shaft and tip.
 -- Both are quadratics, with a possible minimum at their common boundary.
 local dy=direction.Y
 local lo,hi=-actorHalfSpan,actorHalfSpan
 if math.abs(dy)>1e-7 then
  local a,b=-along/dy,(length-along)/dy
  lo,hi=math.max(lo,math.min(a,b)),math.min(hi,math.max(a,b))
 end
 local function reaches(y)
  local d=along+dy*y
  if d<0 or d>length then return false end
  local r=VoiceCombat.CoreRadius(length,width,d)+body
  local x,z=lateral.X-direction.X*dy*y,lateral.Z-direction.Z*dy*y
  local h=lateral.Y+(1-dy*dy)*y
  return x*x+h*h+z*z<=r*r
 end
 local flat=1-dy*dy
 local best=math.clamp(-lateral.Y/math.max(flat,1e-8),lo,hi)
 if reaches(best) then return true,best end
 local start=length*VoiceCombat.CoreEnd
 if dy==0 or along+math.max(lo*dy,hi*dy)<=start then return false end
 local join=math.clamp((start-along)/dy,lo,hi)
 if reaches(join) then return true,join end
 local edge=if dy>0 then hi else lo
 if reaches(edge) then return true,edge end
 local slope=width*.5/(length-start)
 local rate=slope*dy
 local curvature=flat-rate*rate
 if curvature>0 then
  local y=-(lateral.Y+rate*(body+slope*(length-along)))/curvature
  if y>lo and y<hi and reaches(y) then return true,y end
 end
 return false
end

function VoiceCombat.IsFinite(value)
 return type(value) == "number" and value == value and math.abs(value) < math.huge
end
function VoiceCombat.Level(value)
 if not VoiceCombat.IsFinite(value) then return 1 end
 return math.clamp(math.floor(value), 1, VoiceCombat.MaxLevel)
end
-- Combat pacing anchors. Lift the middle tiers without changing the beginner
-- and max beam ceilings, silence gate, gear cap or attack envelope.
local tiers = {
 {level=1,health=100,dps=15}, {level=25,health=155,dps=24},
 {level=50,health=240,dps=40}, {level=75,health=350,dps=63},
 {level=100,health=480,dps=110},
}
local function progression(level)
 for i=2,#tiers do
  local lower,upper=tiers[i-1],tiers[i]
  if level<=upper.level then
   local t=(level-lower.level)/(upper.level-lower.level)
   return math.floor(lower.health+(upper.health-lower.health)*t+.5),
    lower.dps+(upper.dps-lower.dps)*t
  end
 end
 return tiers[#tiers].health,tiers[#tiers].dps
end
function VoiceCombat.Stats(level, power, amplifier, megaphone, gearMultiplier)
 local l = VoiceCombat.Level(level)
 local health,maxDps = progression(l)
 local p = VoiceCombat.IsFinite(power) and math.clamp(power, 0, 1) or 0
 if VoiceCombat.IsFinite(gearMultiplier) then
  p=math.min(1,p*math.clamp(gearMultiplier,1,1.32))
 else
  if amplifier then p = math.min(1, p * 1.12) end
  if megaphone then p = math.min(1, p * 1.06) end
 end
 local maximum = 30 + 0.25 * (l - 1)
 return {
  maxRange = maximum,
  range = math.min(110, maximum * (0.4 + 0.6 * p)),
  damage = math.min(48, math.floor((18 + 0.1 * (l - 1)) * (0.45 + 0.55 * p) + 0.5)),
  width = diameters[math.floor(l/10)+1],
  health = health,
  maxDps = maxDps, -- sustained full-power budget; legacy burst damage stays separate
  power = p,
  cooldown = VoiceCombat.Cooldown,
 }
end
-- PvE sidegrades reshape a fresh server/preview sample. Never change power,
-- contact DPS or the 88% terminal taper. Only the server elects a stance.
local function diameter(base,stance)
 if stance=="Focus" then return base*.68 end
 if stance=="Sweep" then return math.min(7,base*1.35+.85) end
 return base
end
function VoiceCombat.WithStance(stats,stance)
 if stance=="Focus" or stance=="Sweep" then
  local scale=stance=="Focus" and 1.24 or .76
  stats.range*=scale
  stats.maxRange*=scale
  stats.width=diameter(stats.width,stance)
 end
 return stats
end
-- Observers can derive the current treatment from the actual wire diameter,
-- including across a zone change. No second animation packet or local choice.
function VoiceCombat.ReadStance(level,width)
 if not VoiceCombat.IsFinite(width) then return nil end
 local base=diameters[math.floor(VoiceCombat.Level(level)/10)+1]
 if math.abs(diameter(base,"Focus")-width)<.0001 then return "Focus" end
 if math.abs(diameter(base,"Sweep")-width)<.0001 then return "Sweep" end
 return nil
end
function VoiceCombat.New()
 return {lastSequence = 0, nextCast = 0, capture = nil}
end
function VoiceCombat.Cancel(state)
 state.capture = nil
end
function VoiceCombat.Begin(state, now, sequence, allowed)
 if not VoiceCombat.IsFinite(sequence) or sequence % 1 ~= 0 or sequence < 1 or sequence > 2^31 then return false, "sequence" end
 if sequence <= state.lastSequence then return false, "replay" end
 state.lastSequence = sequence
 -- Every begin invalidates an older capture, including a rejected one.
 state.capture = nil
 if not allowed then return false, "state" end
 if now < state.nextCast then return false, "cooldown" end
 state.capture = {started = now, sequence = sequence}
 return true
end
function VoiceCombat.Release(state, now, sequence, power, allowed)
 local capture = state.capture
 state.capture = nil -- consume even invalid releases; never queue a shot
 if not capture or sequence ~= capture.sequence then return false, "capture" end
 if not allowed then return false, "state" end
 if now < state.nextCast then return false, "cooldown" end
 local elapsed = now - capture.started
 if elapsed < VoiceCombat.MinCapture or elapsed > VoiceCombat.CaptureExpiry then return false, "duration" end
 if not VoiceCombat.IsFinite(power) or power < VoiceCombat.MinimumPower or power > 1 then return false, "power" end
 state.nextCast = now + VoiceCombat.Cooldown
 return true
end
return VoiceCombat
