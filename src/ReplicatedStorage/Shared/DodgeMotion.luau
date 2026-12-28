-- Shared sweep geometry. Only the server chooses direction, limits and deadlines.
local M={}
function M.Direction(frame,move,intent)
 local right=Vector3.new(frame.RightVector.X,0,frame.RightVector.Z)
 right=right.Magnitude>.01 and right.Unit or Vector3.new(1,0,0)
 local forward=Vector3.new(right.Z,0,-right.X)
 local side,front=0,0
 if intent=="Left" or intent==-1 then side=-1
 elseif intent=="Right" or intent==1 then side=1
 elseif intent=="Forward" then front=1
 elseif intent=="Back" then front=-1
 else
  -- Unknown/malformed payload cannot supply movement magnitude or world vectors.
  local x,z=move:Dot(right),move:Dot(forward)
  if math.abs(z)>.1 and math.abs(z)>=math.abs(x) then front=z<0 and -1 or 1
  elseif math.abs(x)>.1 then side=x<0 and -1 or 1
  else side=1 end
 end
 return right*side+forward*front,side,front
end
function M.Step(world,frame,direction,distance,params,humanoid)
 -- Small substeps prevent skipping a narrow edge during a long server heartbeat.
 local position=frame.Position
 if distance<=.00001 then return position end
 local count=math.max(1,math.ceil(distance/.5))
 for i=1,count do
  local clear=(i-1)*distance/count
  local delta=direction*(distance/count)
  local ground=world:Raycast(position+Vector3.new(0,1,0),Vector3.new(0,-8,0),params)
  if not ground then return nil,clear end
  local nextPoint=position+delta
  local ahead=world:Raycast(nextPoint+Vector3.new(0,1,0),Vector3.new(0,-8,0),params)
  local minNormal=math.cos(math.rad(math.min(humanoid.MaxSlopeAngle,45)))
  if not ahead or ahead.Normal.Y<minNormal then return nil,clear end
  local rise=ahead.Position.Y-ground.Position.Y
  if math.abs(rise)>.65 then return nil,clear end
  nextPoint+=Vector3.new(0,rise,0)
  if world:Blockcast(CFrame.new(position)*frame.Rotation,Vector3.new(2,2.5,2),nextPoint-position,params) then return nil,clear end
  position=nextPoint
 end
 return position
end

-- Integrate a cubic over the upcoming physics frame. Carry forward velocity
-- into and out of the move, capped at 1.5 times average speed. At rest this
-- is smoothstep. Elapsed time and distance are independent of render rate.
function M.Advance(distance,duration,carry,elapsed,dt,travelled)
 if distance<=0 or dt<=0 or elapsed>=duration or travelled>=distance then return 0 end
 local t=math.min(1,(elapsed+dt)/duration)
 local coast=math.clamp(carry*duration,0,distance*1.5)
 local desired=coast*t+(distance-coast)*t*t*(3-2*t)
 -- A stalled or externally displaced body must never catch up in one jump.
 return math.clamp(desired-travelled,0,math.min(distance-travelled,1.6*distance*dt/duration))
end

-- Inspect the replicated path using the server's starting point and budget.
-- Bound travel before doing any distance-dependent raycasts.
function M.Safe(world,origin,previous,current,limit,params,humanoid)
 local offset=current-origin
 if Vector3.new(offset.X,0,offset.Z).Magnitude>limit+2 or math.abs(offset.Y)>limit+2 then return false end
 local delta=current-previous.Position
 local flat=Vector3.new(delta.X,0,delta.Z)
 if flat.Magnitude<.001 then return math.abs(delta.Y)<2 end
 if flat.Magnitude>limit+2 then return false end
 local result=M.Step(world,previous,flat.Unit,flat.Magnitude,params,humanoid)
 return result~=nil and math.abs(result.Y-current.Y)<2
end

-- Carry the already-authorized component of movement along the dodge axis.
-- A sprint and a dash never add their distances. Reserve only a bounded
-- replication lead for motion that happened before the approval arrived.
function M.Budget(direction,velocity,granted,distance,duration)
 -- The replicated speed can briefly drop between physics packets. Use
 -- it to establish heading, never as a substitute for the server speed.
 local flat=Vector3.new(velocity.X,0,velocity.Z)
 local along=flat:Dot(direction)
 local carry=along>1.5 and granted*math.clamp(along/flat.Magnitude,0,1) or 0
 local travel=math.max(distance,carry*duration)
 return travel,travel+carry*.25,carry
end

function M.Remaining(path,travel,drift,direction,duration,age)
 local left=duration-math.max(0,age)
 if left<=.05 or drift.Magnitude>path+2 then return 0,0 end
 return math.max(0,math.min(path-math.max(0,drift:Dot(direction)),travel*left/duration)),left
end

-- Solve horizontal motion in physics rather than repeatedly teleporting the
-- character and clearing velocity. Vertical velocity remains with the solver.
function M.Drive(run,world,root,humanoid,direction,distance,duration,params,active)
 if distance<=0 or not active() then return end
 local start=root.Position
 local carry=root.AssemblyLinearVelocity:Dot(direction)
 local anchor=Instance.new("Attachment")
 anchor.Name="DodgeDrive"
 local velocity=Instance.new("LinearVelocity")
 velocity.Attachment0=anchor
 velocity.RelativeTo=Enum.ActuatorRelativeTo.World
 velocity.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
 velocity.PrimaryTangentAxis=Vector3.xAxis
 velocity.SecondaryTangentAxis=Vector3.zAxis
 velocity.ForceLimitsEnabled=true
 velocity.MaxForce=root.AssemblyMass*2400
 velocity.Enabled=false
 velocity.Parent=anchor
 anchor.Parent=root
 local elapsed=0
 while true do
  local dt=run.PreSimulation:Wait()
  if not active() or elapsed>=duration-.00001 or not anchor.Parent then break end
  if dt<=0 then continue end
  local advanced=math.max(0,(root.Position-start):Dot(direction))
  if advanced>=distance-.0001 then break end
  local step=M.Advance(distance,duration,carry,elapsed,dt,advanced)
  if not M.Step(world,root.CFrame,direction,step,params,humanoid) then
   -- Do not coast over an edge after a failed floor or obstruction check.
   root.AssemblyLinearVelocity=Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
   break
  end
  velocity.PlaneVelocity=Vector2.new(direction.X,direction.Z)*(step/dt)
  velocity.Enabled=true
  elapsed+=dt
 end
 anchor:Destroy()
end
return M
