-- Pure geometry and timing for the two optional coastal activities.
local Rules={Splits=4,Samples=20,GateRadius=10,Duration=25}
local V=Vector3.new
function Rules.Course(layout)
 local start,finish
 for _,m in layout.QuestMarkers do
  if m.action=="RaceStart" then start=m.position end
  if m.action=="RaceFinish" then finish=m.position end
 end
 assert(start and finish and finish.X>start.X and finish.Z==start.Z,"Dash needs two eastbound markers")
 return start,finish
end
function Rules.Run(start,finish,at,boost,sprintSpeed)
 return {start=start,finish=finish,at=at,boost=boost,speed=sprintSpeed*(boost and 2 or 1),previous=start,
  last=at,slack=6,times={},line={}}
end

-- Validate against server time and an accumulated movement allowance. A slow
-- frame never buys enough distance to warp directly to the next split.
function Rules.Sample(run,position,now,boost,walkSpeed)
 if run.finished then return "stop","Already finished" end
 local x,y,z=position.X,position.Y,position.Z
 local start,finish=run.start,run.finish
 if boost~=run.boost then return "stop","Speed mode changed" end
 if not (x>=start.X-10 and x<=finish.X+18 and math.abs(y-start.Y)<=10 and math.abs(z-start.Z)<=16) then
  return "stop","Left the boardwalk"
 end
 if now<run.at then
  if (position-start).Magnitude>8 or x>start.X+.25 then return "stop","False start" end
  run.previous=position
  return "wait"
 end
 local dt=now-run.last
 if dt<0 or dt>.65 or now-run.at>Rules.Duration+.65 then return "stop","Run expired" end
 local prev=run.previous
 local dx,dz=x-prev.X,z-prev.Z
 local travel=math.sqrt(dx*dx+dz*dz)
 -- Server WalkSpeed already reflects exhausted sprint and speed entitlement.
 local budget=run.slack+dt*math.clamp(walkSpeed,0,run.speed)*1.04
 if travel>budget or travel>run.speed*.35+6 then return "stop","Movement interrupted" end
 run.slack=math.min(6,budget-travel)
 local length=finish.X-start.X
 local previousTime=run.last
 run.previous=position;run.last=now
 local function cross(n,count)
  local gate=start.X+length*n/count
  if x<gate or dx<=0 then return end
  local f=(gate-prev.X)/dx
  return prev.Z+dz*f,previousTime+dt*f-run.at
 end
 local nextSplit=#run.times+1
 local lateral,elapsed=cross(nextSplit,Rules.Splits)
 while #run.line<Rules.Samples do
  local trace=cross(#run.line+1,Rules.Samples)
  if not trace then break end
  table.insert(run.line,math.round((trace-start.Z)*10))
 end
 if lateral then
  if math.abs(lateral-start.Z)>Rules.GateRadius then return "stop","Missed gate "..nextSplit end
  if elapsed>Rules.Duration then return "stop","Time up" end
  table.insert(run.times,elapsed)
  if nextSplit==Rules.Splits then
   run.finished=true
   return "finish",elapsed
  end
  return "split",elapsed
 end
 if now-run.at>Rules.Duration then return "stop","Time up" end
 return "run"
end

-- Use the same acceleration for the predicted and actual path. Free play
-- retains the original ball. Duo adds hang time to allow a full voice cast
-- and cooldown between turns. No attack state is touched here.
function Rules.Shot(from,flat,power,net,floor,duo)
 power=math.clamp(power,0,1)
 local gravity=duo and 4.5 or 12
 local velocity
 if duo then
  local t=5.75-.60*power
  local distance=math.abs(from.Z-net)+10+12*power
  velocity=flat.Unit*(distance/t)+V(0,gravity*t*.5+(floor-from.Y)/t,0)
 else
  velocity=flat.Unit*(9+power*6)+V(0,22,0)
 end
 local t=(velocity.Y+math.sqrt(velocity.Y^2+2*gravity*math.max(0,from.Y-floor)))/gravity
 return velocity,gravity,from+velocity*t-V(0,.5*gravity*t*t,0)
end

function Rules.CanReturn(state,id,z,aimZ,netZ)
 if not state.duo then return true end
 local originSide=z-netZ
 if originSide*aimZ>=0 or (state.position.Z-netZ)*originSide<=0 then return false end
 if not state.first then return id==state.duo end
 if not state.crossed or id==state.last then return false end
 return not state.second or id==state.first or id==state.second
end
return Rules
