-- Pure lifecycle; contribution belongs to one session identity, never a last-hit bonus.
local Rules={}
-- The server resolves a committed attack on its next combat step.
function Rules.WarningTimeOpen(deadline,now)
 return type(deadline)=="number" and now<deadline+.25
end
function Rules.WarningTargetAttribute(bossId)
 return "BossTarget_"..bossId
end
function Rules.WarningTargets(character,bossId,serial)
 return character~=nil and type(serial)=="number" and serial>0
  and character:GetAttribute(Rules.WarningTargetAttribute(bossId))==serial
end
-- Use the actual warning parts and keep the escape cue near their edges.
function Rules.DodgeHint(hint,markers,position)
 if not position then return hint end
 local margin=1
 for _,marker in ipairs(markers) do
  if marker.Name~="Hazard" or not marker:IsA("Part") then return hint end
  local point=marker.CFrame:PointToObjectSpace(position)
  local size=marker.Size
  local shape=marker.Shape.Name
  if shape=="Cylinder" then
   -- The server lays cylinders flat, with their ground plane on local Y/Z.
   if point.Y^2+point.Z^2<=(size.Y/2+margin)^2 then return hint end
  elseif shape~="Block" or math.abs(point.X)<=size.X/2+margin and math.abs(point.Z)<=size.Z/2+margin then
   return hint
  end
 end
 return "Stay in the clear"
end
function Rules.New(spec) return {health=spec.health,credit={},lastHit=0,readyAt=0,nextAttack=0} end
function Rules.CanHit(b,spec,level,distance,now)
 return b.health>0 and now>=b.readyAt and level>=spec.level and distance<=spec.radius
end
function Rules.Reset(b,spec,now)
 b.health=spec.health;b.credit={};b.lastHit=now;b.strike=nil;b.nextAttack=now+2
end
function Rules.Hit(b,spec,id,identity,damage,now)
 if b.health<=0 or type(damage)~="number" or damage~=damage or damage<=0 or damage==math.huge then return 0 end
 local actual=math.min(damage,b.health)
 local entry=b.credit[id]
 if not entry or entry.identity~=identity or now-entry.at>20 then entry={identity=identity,damage=0};b.credit[id]=entry end
 entry.damage+=actual;entry.at=now;b.lastHit=now;b.health-=actual
 return actual
end
function Rules.Eligible(entry,identity,spec,now)
 return entry and entry.identity==identity and now-entry.at<=20 and entry.damage>=spec.health*.05
end
-- Return only samples that the beam can reach laterally. Range and cover
-- are checked by each caller using its current server or preview ray.
function Rules.BeamSample(origin,direction,center,scale,width,index)
 local sample=center+Vector3.new(0,index*2.5*scale,0)
 local delta=sample-origin
 local depth=delta:Dot(direction)
 if depth<0 or (delta-direction*depth).Magnitude>width/2+2*scale then return nil end
 return depth,sample
end
return Rules
