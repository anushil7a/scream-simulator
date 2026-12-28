-- Shared constants. Only SoccerChallenge chooses velocity, scores and penalties.
local Shot={Drag=1.05,StopSpeed=1,ConeRadius=2}
local base,slope=12,34
function Shot.Speed(power)
 return base+slope*math.clamp(power,0,1)
end
function Shot.Radius(phase,stage)
 return phase=="Targets" and stage>=4 and 3.5 or 4.5
end
function Shot.SegmentDistance(a,step,point)
 local denominator=step:Dot(step)
 local alpha=denominator>.000001 and math.clamp((point-a):Dot(step)/denominator,0,1) or 0
 return (a+step*alpha-point).Magnitude
end
-- Time-integrated v0*exp(-drag*t), until the scoring threshold. The
-- discrete server step travels slightly farther. This is an aiming aid.
function Shot.Reach(power)
 return (Shot.Speed(power)-Shot.StopSpeed)/Shot.Drag
end
function Shot.SoftBand(onset,gain)
 -- Keep the upper edge under 28 playable studs, a short pass across
 -- roughly a quarter of the pitch. The band is in raw meter units.
 local high=(28*Shot.Drag+Shot.StopSpeed-base)/(slope*gain)
 local low=math.ceil(onset*100-.00001)/100
 return low,math.max(low,math.floor(high*100)/100)
end
-- Suggest one short shot. Never steer the ball, snap the player's camera
-- or advertise a route through an orange cone. No future-target prediction.
function Shot.Guide(layout,phase,stage,ball,goal,onset,gain)
 local low,high=Shot.SoftBand(onset,gain)
 local delta=Vector3.new(goal.X-ball.X,0,goal.Z-ball.Z)
 local distance=delta.Magnitude
 if distance<.1 then return low,high,nil end
 local heading=delta.Unit
 local obstacles=phase=="Dribble" and layout and layout.obstacles
 local function clear(start,step)
  if not obstacles then return true end
  for _,cone in obstacles do
   -- Allow a ball already near a cone to travel out of its safety margin.
   local closest=Shot.SegmentDistance(start,step,cone)
   if closest<Shot.ConeRadius or (closest<Shot.ConeRadius+.7 and (cone-start):Dot(step)>0) then return false end
  end
  return true
 end
 local radius=Shot.Radius(phase,stage)
 if clear(ball,heading*math.max(0,distance-radius+1)) then
  local arrival=math.max(0,distance-radius+1)
  local raw=(arrival*Shot.Drag+Shot.StopSpeed-base)/(slope*gain)
  local power=math.max(low,math.ceil(raw*100)/100)
  -- For a distant gate, make a first touch instead of promising a goal.
  if power>1 then power=high end
  return low,high,heading*math.min(distance,Shot.Reach(power*gain)),power,false
 end
 -- Search clockwise and counterclockwise for a cone-free setup shot.
 -- A candidate needs a safe stopping point, including coast below 1 stud/s.
 local best,cost
 local power=math.floor((low+high)*50+.5)/100
 local reach=Shot.Speed(power*gain)/Shot.Drag
 for i=1,12 do
  for side=-1,1,2 do
   local angle=side*i*math.pi/18
   local dx,dz=math.cos(angle),math.sin(angle)
   local step=Vector3.new(heading.X*dx-heading.Z*dz,0,heading.Z*dx+heading.X*dz)*reach
   local nextBall=ball+step
   if nextBall.X<layout.min.X+2 or nextBall.X>layout.max.X-2
    or nextBall.Z<layout.min.Z+2 or nextBall.Z>layout.max.Z-2 or not clear(ball,step) then continue end
   local remaining=goal-nextBall
   local score=remaining.Magnitude+(clear(nextBall,remaining) and 0 or 35)
   if not cost or score<cost then cost=score;best=step end
  end
 end
 return low,high,best,best and power or nil,true
end
return Shot
