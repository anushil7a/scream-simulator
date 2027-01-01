local Training={Radius=32,StrikeRadius=4,StrikeHeight=6,Windup=1.1,AttackInterval=4,ResetAfter=25,RoamRadius=18,RoamSpeed=7,RoamLeash=22}
Training.Tiers={
 {id="rookie",name="Rookie",level=1,maxLevel=24,health=80,damage=8,xp=48,x=-440,z=545},
 {id="brawler",name="Brawler",level=25,maxLevel=59,health=220,damage=18,xp=180,x=-320,z=545},
 {id="elite",name="Elite",level=60,maxLevel=100,health=420,damage=32,xp=420,x=-200,z=545},
}
-- One move per court. The guide already explains how to start sparring.
local counters={
 rookie="Step out of the ring",
 brawler="Sidestep the red lane",
 elite="Slip between the three rays",
}
function Training.Board(tier)
 return {tier.name:upper().."  ·  LV "..tier.level,
  tier.health.." HP  ·  "..tier.xp.." base XP",(assert(counters[tier.id], "Missing counter hint for tier: " .. tostring(tier.id)))}
end
function Training.RewardLevel(tier,level)
 return math.clamp(level,tier.level,tier.maxLevel)
end
function Training.Recommended(level)
 local tier=Training.Tiers[1]
 for _,candidate in ipairs(Training.Tiers) do if level>=candidate.level then tier=candidate end end
 return tier
end
-- A ground strike spans the painted circle and the volume just above it.
function Training.ContainsStrike(center,position)
 local x,y,z=position.X-center.X,position.Y-center.Y,position.Z-center.Z
 return y>=0 and y<=Training.StrikeHeight and x*x+z*z<=Training.StrikeRadius^2
end
-- A committed strike resolves on the next server training step.
function Training.WarningTimeOpen(deadline,now)
 return type(deadline)=="number" and deadline<math.huge and now<deadline+.25
end
function Training.Hits(center,position,protected,dodging)
 return not protected and not dodging and Training.ContainsStrike(center,position)
end
-- At commitment, freeze the same four-stud cut as Syncopation or a scaled
-- Golden Fan. Leave enough room between the prongs for an ordinary sidestep,
-- even when the trainer and the target are standing on top of one another.
function Training.Lanes(tier,center,origin,home)
 if tier~="brawler" and tier~="elite" then return nil end
 local dx,dz=center.X-home.X,center.Z-home.Z
 local distance=math.sqrt(dx*dx+dz*dz)
 local angle=math.atan2(center.X-origin.X,center.Z-origin.Z)
 -- Near the rim, cast outward. Shorten the last tile instead of painting
 -- across the walkways. At the very edge keep the target on the end cap.
 if distance>16 then
  if math.abs(dx)>distance*.98 then angle=math.atan2(dx,0)
  elseif math.abs(dz)>distance*.98 then angle=math.atan2(0,dz)
  else angle=math.atan2(dx,dz) end
 end
 local depth=14
 local length=math.min(23,depth+Training.Radius-distance)
 local x,z=center.X-math.sin(angle)*depth,center.Z-math.cos(angle)*depth
 local fan=tier=="elite"
 local lanes={}
 for i=fan and -1 or 0,fan and 1 or 0 do
  local heading=angle+i*.55
  local s,c=math.sin(heading),math.cos(heading)
  table.insert(lanes,{angle=heading,s=s,c=c,width=fan and 3.5 or 4,length=length,
   x=x+s*length*.5,z=z+c*length*.5})
 end
 return lanes
end
function Training.InLanes(lanes,center,position)
 local y=position.Y-center.Y
 if y<0 or y>Training.StrikeHeight then return false end
 for _,lane in ipairs(lanes) do
  local dx,dz=position.X-lane.x,position.Z-lane.z
  if math.abs(lane.c*dx-lane.s*dz)<=lane.width*.5 and math.abs(lane.s*dx+lane.c*dz)<=lane.length*.5+1e-6 then
   return true
  end
 end
 return false
end
return Training
