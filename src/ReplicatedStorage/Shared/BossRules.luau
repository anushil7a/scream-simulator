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
function Rules.ValidLevel(level)
 return type(level)=="number" and level>=1 and level<=100 and level%1==0
end
function Rules.CanHit(b,spec,level,distance,now)
 return b.health>0 and now>=b.readyAt and Rules.ValidLevel(level) and distance>=0 and distance<=spec.radius
end
function Rules.Reset(b,spec,now)
 b.health=spec.health;b.credit={};b.lastHit=now;b.strike=nil;b.nextAttack=now+2
 b.rangedAttacks=0
end
function Rules.Hit(b,spec,id,identity,damage,now,level)
 if not Rules.ValidLevel(level) or b.health<=0 or type(damage)~="number" or damage~=damage or damage<=0 or damage==math.huge then return 0 end
 local actual=math.min(damage,b.health)
 local entry=b.credit[id]
 if not entry or entry.identity~=identity or now-entry.at>20 then entry={identity=identity,damage=0};b.credit[id]=entry end
 -- All tiers draw aggro. Only damage dealt at the reward level counts toward payout.
 if level>=spec.level then entry.damage+=actual end
 entry.at=now;b.lastHit=now;b.health-=actual
 return actual
end
function Rules.Eligible(entry,identity,spec,now)
 return entry and entry.identity==identity and now-entry.at<=20 and entry.damage>=spec.health*.05
end
-- Load visual data only in a world with a boss. No client hit claims or physics parts.
local body,visuals,pose,specs
function Rules.BodyHit(model,origin,direction,length,width)
 if not specs then
  local shared=script.Parent
  body=require(script.Parent.BossBody)
  visuals=require(script.Parent.BossVisualData)
  pose=require(script.Parent.BossPose)
  local catalog=require(script.Parent.BossCatalog)
  specs={}
  for _,spec in ipairs(catalog.Entries) do specs[spec.id]=spec end
 end
 local spec=specs[model.Name]
 local core=spec and model:FindFirstChild("Core")
 if not core or not core:IsA("BasePart") then return nil end
 local state=model:GetAttribute("BossState") or "Idle"
 local now=workspace:GetServerTimeNow()
 local age=math.max(0,now-(model:GetAttribute("BossStateAt") or now))
 local attack
 if state=="Windup" or state=="Recovery" then
  attack={style=model:GetAttribute("BossAttackStyle"),serial=model:GetAttribute("BossAttackSerial"),
   startAt=model:GetAttribute("BossAttackStartAt"),attackAt=model:GetAttribute("BossAttackAt"),
   approachAt=model:GetAttribute("BossApproachAt"),
   impactSerial=model:GetAttribute("BossAttackImpactSerial"),impactAt=model:GetAttribute("BossAttackImpactAt"),
   recovery=spec.recovery}
 elseif state=="Idle" or state=="Moving" then
  local hp=model:GetAttribute("BossHealth")
  local at=model:GetAttribute("BossHitAt")
  if (hp and hp<spec.health*.38) or (at and now-at<.29) then
   attack={posture=pose.Posture(spec.id,core.CFrame,now,state,spec.scale,hp and hp/spec.health,at,model:GetAttribute("BossHitDirection"))}
  end
 end
 return body.Hit(spec,visuals[spec.id],pose,core.CFrame,state,now,age,attack,origin,direction,length,width)
end
return Rules
