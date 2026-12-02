-- Local visual animation avoids replicating every resident's joints each frame.
local Collection=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local rigs={}
local connections={}
local destroyed=false
local jointNames={"Left Shoulder","Right Shoulder","Left Hip","Right Hip"}
-- Root, neck, left/right shoulder, left/right hip, in the custom R6 joint basis.
local trainerPoses={
 rookie={
  guard={{-.06,.08,0},{0,-.08,0},{.49,0,.22},{.61,0,-.23},{.07,0,-.11},{-.06,0,.11}},
  windup={{.08,.24,.06},{-.06,-.24,0},{.86,0,.28},{1.22,0,-.12},{.14,0,-.13},{-.10,0,.14}},
  release={{-.25,-.12,-.08},{.18,.12,0},{.63,0,.25},{1.43,0,-.16},{.10,0,-.14},{-.12,0,.11}},
 },
 brawler={
  guard={{-.10,-.18,-.06},{0,.18,0},{.50,0,-.11},{.72,0,.06},{.12,0,-.16},{-.10,0,.17}},
  windup={{.19,-.43,-.16},{-.12,.36,.05},{.32,0,-.39},{1.40,0,.34},{.22,0,-.19},{-.09,0,.24}},
  release={{-.31,.31,.13},{.22,-.24,-.05},{.83,0,.14},{.94,0,-.40},{.13,0,-.16},{-.14,0,.19}},
 },
 elite={
  guard={{-.02,0,0},{0,0,0},{.69,0,.25},{.69,0,-.25},{.03,0,-.15},{.03,0,.15}},
  windup={{.10,0,0},{-.16,0,0},{1.80,0,-.28},{1.80,0,.28},{.11,0,-.16},{.11,0,.16}},
  release={{-.23,0,0},{.17,0,0},{1.03,0,.08},{1.03,0,-.08},{-.06,0,-.19},{-.06,0,.19}},
 },
}
local function ease(progress)
 local t=math.clamp(progress,0,1)
 return t*t*(3-2*t)
end
local function trainerFrame(from,to,weight,index)
 local a,b=from[index],to[index]
 return CFrame.Angles(a[1]+(b[1]-a[1])*weight,a[2]+(b[2]-a[2])*weight,a[3]+(b[3]-a[3])*weight)
end
local function makePracticeBall()
 local model=Instance.new("Model");model.Name="NickPracticeVisual"
 local function piece(name,size,cf)
  local p=Instance.new("Part");p.Name=name;p.Shape=Enum.PartType.Ball;p.Size=size;p.CFrame=cf;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Transparency=1;p.Color=name=="Ball" and Color3.fromRGB(241,232,210) or Color3.fromRGB(43,54,60);p.Parent=model;return p
 end
 model.PrimaryPart=piece("Ball",Vector3.new(1.5,1.5,1.5),CFrame.identity)
 for _,axis in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.yAxis,-Vector3.yAxis,Vector3.zAxis,-Vector3.zAxis}) do
  piece("Panel",Vector3.new(.4,.035,.4),CFrame.lookAt(axis*.745,axis*2,math.abs(axis.Y)>.98 and Vector3.zAxis or Vector3.yAxis)*CFrame.Angles(math.pi/2,0,0))
 end
 model.Parent=workspace;return model
end
local function suspendRig(rig)
 rig.blend=0;rig.elapsed=0
 for _,joint in pairs(rig.joints) do if joint.Parent then joint.Transform=CFrame.identity end end
 for _,joint in pairs({rig.rootJoint,rig.neck}) do if joint.Parent then joint.Transform=CFrame.identity end end
 if rig.practiceBall then
  rig.ballVisible=false
  for _,piece in ipairs(rig.practiceBall:GetChildren()) do piece.Transparency=1 end
 end
end
local function clearRig(model)
 local rig=rigs[model];if not rig then return end
 if rig.practiceBall then rig.practiceBall:Destroy() end
 for _,joint in pairs(rig.joints) do if joint.Parent then joint.Transform=CFrame.identity end end
 for _,joint in pairs({rig.rootJoint,rig.neck}) do if joint.Parent then joint.Transform=CFrame.identity end end
 rigs[model]=nil
end
script.Destroying:Connect(function()
 destroyed=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for model in pairs(rigs) do clearRig(model) end
end)
-- Install teardown before yielding for dependencies; a stopped client must not resume subscriptions.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
if destroyed then return end
local configModule=shared:WaitForChild("Config")
if destroyed then return end
local Config=require(configModule)
if destroyed then return end
local trainingModule=shared:WaitForChild("TrainingRules")
if destroyed then return end
local TrainingRules=require(trainingModule)
if destroyed then return end
local function trainingPose(model,poses,now)
 local windupEnds=model:GetAttribute("TrainingWindupEnds")
 if type(windupEnds)=="number" and now>=windupEnds-TrainingRules.Windup and now<windupEnds+.25 then
  return poses.guard,poses.windup,ease(1-(windupEnds-now)/TrainingRules.Windup)
 end
 local releasedAt=model:GetAttribute("TrainingReleaseAt")
 if type(releasedAt)=="number" and now>=releasedAt then
  local age=now-releasedAt
  if age<.09 then return poses.windup,poses.release,ease(age/.09) end
  if age<.38 then return poses.release,poses.guard,ease((age-.09)/.29) end
 end
 return poses.guard,poses.guard,0
end
local practiceGoal=Config.CompactCity and Config.CityLayout.Soccer.practiceGoal or Vector3.new(628,2.05,586)
local function register(model)
 if destroyed or rigs[model] then return end
 rigs[model]={model=model,joints={},phase=(model:GetAttribute("AnimationSeed") or 1)*.71,blend=0,elapsed=0}
 if model:GetAttribute("DisplayName")=="Nick Booty" then rigs[model].practiceBall=makePracticeBall() end
end
table.insert(connections,Collection:GetInstanceAddedSignal("CityResident"):Connect(register))
table.insert(connections,Collection:GetInstanceRemovedSignal("CityResident"):Connect(clearRig))
for _,model in ipairs(Collection:GetTagged("CityResident")) do register(model) end
table.insert(connections,Run.PreSimulation:Connect(function(dt)
 local camera=workspace.CurrentCamera;if not camera then return end
 local now
 for model,rig in pairs(rigs) do
  if not model:IsDescendantOf(workspace) or model:GetAttribute("ResidentActive")==false then
   if not rig.suspended then suspendRig(rig);rig.suspended=true end
   continue
  end
  local root=model:FindFirstChild("HumanoidRootPart");local torso=model:FindFirstChild("Torso")
  local humanoid=model:FindFirstChildOfClass("Humanoid")
  if not root or not torso or not humanoid then
   -- Partial streaming must not leave a detached local practice prop visible.
   if not rig.suspended then suspendRig(rig);rig.suspended=true end
   continue
  end
  rig.suspended=false
  local distance=(root.Position-camera.CFrame.Position).Magnitude
  rig.elapsed+=dt
  local interval=distance<70 and 0 or distance<160 and 1/20 or 1/5
  if rig.elapsed<interval then continue end
  local elapsed=math.min(rig.elapsed,.2);rig.elapsed=0
  local poseAlpha=1-math.exp(-elapsed*14)
  local velocity=root.AssemblyLinearVelocity
  local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
  local seated=humanoid.SeatPart~=nil
  local alive=humanoid.Health>0
  local moving=not seated and alive and speed>.4 and humanoid.FloorMaterial~=Enum.Material.Air
  rig.blend+=((moving and 1 or 0)-rig.blend)*math.min(elapsed*10,1)
  rig.phase+=elapsed*math.max(6,speed*1.2)
  local swing=math.sin(rig.phase)*.42*rig.blend
  now=now or workspace:GetServerTimeNow()
  local role=model:GetAttribute("Role")
  local workRequested=model:GetAttribute("Working")
  local working=workRequested and alive and not moving
  local closeIdle=distance<180 and not moving
  local gesturing=closeIdle and model:GetAttribute("Gesturing")
  local reading=seated and model:GetAttribute("Reading")
  local applauding=alive and not moving and not seated and model:GetAttribute("Applauding")
  local animationSeed=model:GetAttribute("AnimationSeed") or 1
  local workAge=(now-(model:GetAttribute("WorkStarted") or now))%(role=="Soccer" and 6.5 or 5)
  local routine=model:GetAttribute("PracticeRoutine") or "Miss"
  local from,to,weight
  if closeIdle and alive and not seated and role=="Fighter" then
   local poses=trainerPoses[model:GetAttribute("TrainingTier")]
   if poses then from,to,weight=trainingPose(model,poses,now) end
  end
  rig.rootJoint=rig.rootJoint and rig.rootJoint.Parent and rig.rootJoint or torso:FindFirstChild("RootJoint")
  if rig.rootJoint then
   local stumble=working and role=="Soccer" and routine=="Trip" and workAge>=1.3 and workAge<4.3 and math.sin((workAge-1.3)/3*math.pi) or 0
   local gaitBob=math.sin(rig.phase*2)*.035*rig.blend
   local breath=math.sin(now*1.7+animationSeed)*.012*(1-rig.blend)
   local workLean=working and (role=="Gardener" or role=="Sanitation") and .09 or 0
   local pose=CFrame.new(0,gaitBob+breath,0)*CFrame.Angles(-.65*stumble-workLean-.05*rig.blend,0,math.sin(workAge*8)*.12*stumble)
   if from then pose=trainerFrame(from,to,weight,1) end
   rig.rootJoint.Transform=rig.rootJoint.Transform:Lerp(pose,poseAlpha)
  end
  rig.neck=rig.neck and rig.neck.Parent and rig.neck or torso:FindFirstChild("Neck")
  if rig.neck then
   local idle=not moving and not working and not seated and not gesturing
   local glance=idle and distance<100 and math.sin(now*.55+animationSeed)* .13 or 0
   local pose=from and trainerFrame(from,to,weight,2) or CFrame.Angles(reading==true and -.22 or working and -.06 or 0,glance,0)
   rig.neck.Transform=rig.neck.Transform:Lerp(pose,poseAlpha)
  end
  if rig.practiceBall then
   local visible=working and distance<180
   if rig.ballVisible~=visible then
    rig.ballVisible=visible
    for _,piece in ipairs(rig.practiceBall:GetChildren()) do piece.Transparency=visible and 0 or 1 end
   end
   if visible then
    local forward=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if forward.Magnitude>.01 then forward=forward.Unit end
    local position=root.Position-Vector3.new(0,1.9,0)+forward*1.65
    local spin=0
    if routine=="OwnGoal" then
     local t=math.clamp((workAge-1.2)/2.5,0,1)
     -- This local prop rolls through the existing goal; it never scores quest progress.
     position=position:Lerp(practiceGoal,1-(1-t)^2);spin=t*math.pi*10
    elseif routine=="Trip" then
     local t=math.clamp((workAge-1.3)/1.5,0,1)
     position+=forward*t*2.2;spin=t*3
    end
    rig.practiceBall:PivotTo(CFrame.new(position)*CFrame.Angles(spin,0,0))
   end
  end
  for i,name in ipairs(jointNames) do
   local joint=rig.joints[i]
   if not joint or not joint.Parent then joint=torso:FindFirstChild(name);rig.joints[i]=joint end
   if not joint then continue end
   local angle=(i==1 or i==4) and swing or -swing
   if closeIdle then
    if gesturing and i==1 then angle=-.8+math.sin(now*5)*.15 end
    if workRequested then
     if role=="CafeWorker" and i<=2 then angle=-.8+(i==2 and math.sin(now*3)*.15 or 0)
     elseif role=="Sanitation" and i==2 then angle=model:GetAttribute("Repairing") and (-.9+math.sin(now*5)*.4) or (-.15+math.sin(now*2)*.3)
     elseif role=="BeachWorker" and i==2 then angle=-.7+math.sin(now*2.5)*.2
     elseif role=="Busker" and i<=2 then angle=-.6+(i==2 and math.sin(now*8)*.13 or 0)
     elseif role=="Soccer" then
      if workAge<1 and i==4 then angle=.6*math.sin(workAge*math.pi/2)
      elseif workAge<1.5 and i==4 then angle=-1.1*math.sin((workAge-1)*math.pi*2)
      elseif routine=="Trip" and workAge>=1.3 and workAge<4.3 then
       local flail=math.sin((workAge-1.3)/3*math.pi)
       if i<=2 then angle=(-1.7+math.sin(workAge*9+i)*.3)*flail
       else angle=(i==3 and .5 or -.8)*flail end
      elseif routine=="OwnGoal" and workAge>=3.7 and workAge<5.1 and i<=2 then angle=-2.5
      elseif routine=="OwnGoal" and workAge>=5.1 and i==2 then angle=-2.1
      elseif routine=="Miss" and workAge>=1.5 and workAge<3 and i<=2 then angle=-2.5
      elseif routine=="Miss" and workAge>=3 and workAge<4.8 and i==2 then angle=-2.1 end
     elseif role=="Gardener" and i==2 then angle=-1.54+math.sin(now*1.6)*.04
     elseif role=="Artist" and i==2 then angle=-1.2+math.sin(now*3)*.18
     elseif role=="Artist" and i==1 then angle=-.7
     elseif role=="Vendor" and i<=2 then angle=-.6+math.sin(now*2+i)*.3 end
    end
   end
   if role=="CafeWorker" and i==1 and model:GetAttribute("WorkStep")==2 then angle=-.8 end
   if seated then
    if i>=3 then angle=-math.pi/2 elseif reading and i==1 then angle=-1.15 else angle=-.15 end
   end
   -- These custom R6 joints have no rotated basis: positive X bends toward -Z.
   if from then
    joint.Transform=joint.Transform:Lerp(trainerFrame(from,to,weight,i+2),poseAlpha)
   elseif applauding and i<=2 then
    -- Bring both hands together in front of the chest; phase offsets keep
    -- several spectators from clapping in perfect synchronization.
    local inward=.55+math.sin(now*9+animationSeed)*.2
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(1.15,0,(i==1 and 1 or -1)*inward),poseAlpha)
   else
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(-angle,0,0),poseAlpha)
   end
  end
 end
end))
