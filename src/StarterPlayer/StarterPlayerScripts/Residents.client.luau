-- Local visual animation avoids replicating every resident's joints each frame.
local Collection=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local viewer=game:GetService("Players").LocalPlayer
local gui=game:GetService("GuiService")
local rigs={}
local connections={}
local destroyed=false
local jointNames={"Left Shoulder","Right Shoulder","Left Hip","Right Hip"}
-- Root, neck, left/right shoulder, left/right hip, in the custom R6 joint basis.
local trainerPoses={
 rookie={
  guard={{-.06,.08,0},{0,-.08,0},{.49,0,-.06},{.61,0,.16},{.07,0,-.11},{-.06,0,.11}},
  windup={{.08,.24,.06},{-.06,-.24,0},{.86,0,-.11},{1.30,0,-.02},{.14,0,-.13},{-.10,0,.14}},
  release={{-.25,-.12,-.08},{.18,.12,0},{.63,0,-.05},{1.43,0,.04},{.10,0,-.14},{-.12,0,.11}},
 },
 brawler={
  guard={{-.10,-.18,-.06},{0,.18,0},{.50,0,-.26},{.72,0,.26},{.12,0,-.16},{-.10,0,.17}},
  windup={{.19,-.43,-.16},{-.12,.36,.05},{.32,0,-.39},{1.40,0,.34},{.22,0,-.19},{-.09,0,.24}},
  release={{-.31,.31,.13},{.22,-.24,-.05},{.83,0,-.27},{.94,0,.26},{.13,0,-.16},{-.14,0,.19}},
 },
 elite={
  guard={{-.02,0,0},{0,0,0},{.69,0,-.07},{.69,0,.07},{.03,0,-.15},{.03,0,.15}},
  windup={{.10,0,0},{-.16,0,0},{1.80,0,-.28},{1.80,0,.28},{.11,0,-.16},{.11,0,.16}},
  release={{-.23,0,0},{.17,0,0},{1.03,0,-.05},{1.03,0,.05},{-.06,0,-.19},{-.06,0,.19}},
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
-- Close-up costume pass. All detail is made on this client, with the
-- original body and collision rig left intact. Hysteresis avoids churn
-- along the edge of the plaza. At most eight actors, 12 pieces apiece.
local costumes=0
local function undress(rig)
 if rig.costume then
  rig.costume:Destroy()
  rig.costume=nil
  costumes-=1
 end
end
local function dress(rig,torso,role,tier,concept,seed)
 local model=rig.model
 local left,right=model:FindFirstChild("Left Arm"),model:FindFirstChild("Right Arm")
 local leftLeg,rightLeg=model:FindFirstChild("Left Leg"),model:FindFirstChild("Right Leg")
 if not (left and right and leftLeg and rightLeg) then return end
 local pieces=Instance.new("Folder")
 pieces.Name="ResidentTailoring"
 local v,cf,turn=Vector3.new,CFrame.new,CFrame.Angles
 local fabric,metal=Enum.Material.Fabric,Enum.Material.Metal
 local function add(parent,name,size,frame,tint,material)
  local p=Instance.new("Part")
  p.Name=name;p.Size=size;p.CFrame=parent.CFrame*frame
  p.Material=material or fabric;p.Color=tint
  p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.CastShadow=false;p.Massless=true
  local weld=Instance.new("WeldConstraint")
  weld.Part0=parent;weld.Part1=p;weld.Parent=p
  p.Parent=pieces
 end
 local rgb=Color3.fromRGB
 local ink,linen,gold=rgb(31,48,67),rgb(241,231,202),rgb(224,163,64)
 local accent=if tier=="rookie" then rgb(71,180,168) elseif tier=="brawler" then rgb(224,89,64)
  elseif tier=="elite" then gold elseif seed%2==0 then linen else ink
 for _,side in {-1,1} do
  local arm=side<0 and left or right
  local leg=side<0 and leftLeg or rightLeg
  -- Above the outsole, leaving the lowest point of the shoe unchanged.
  add(leg,"Toe stripe",v(.82,.12,.08),cf(0,-.77,-.72),accent)
  if tier then
   -- Academy fighters share a badge language, but each has its own
   -- silhouette from the side and across the back as well as head-on.
   if tier=="rookie" then
    add(arm,"Hand tape",v(1.09,.11,1.09),cf(0,-.81,0),linen)
    add(arm,"Boxing cuff",v(1.09,.15,1.09),cf(0,-.38,0),ink)
    add(arm,"Club stripe",v(.085,.72,.24),cf(side*.52,.56,0),accent)
   elseif tier=="brawler" then
    add(arm,"Glove knuckles",v(1.14,.55,.29),cf(0,-.62,-.59),ink)
    add(arm,"Glove piping",v(1.25,.12,1.21),cf(0,-.13,0),linen)
    add(arm,"Shoulder pad",v(.29,.76,1.11),cf(side*.56,.58,0)*turn(0,0,-side*.14),accent)
   else
    add(arm,"Shoulder wing",v(.35,.73,1.10),cf(side*.53,.83,0)*turn(0,0,-side*.31),gold,metal)
    add(arm,"Bracer",v(.26,.82,.88),cf(side*.51,-.41,0),ink,metal)
    add(arm,"Bracer point",v(.09,.41,.41),cf(side*.64,-.38,0)*turn(math.pi/4,0,0),gold,metal)
   end
   add(leg,"Knee inlay",v(.48,.15,.07),cf(0,0,-.68)*turn(0,0,side*.25),accent)
  else
   add(arm,"Sleeve binding",v(1.05,.115,1.05),cf(0,.18,0),accent)
  end
 end
 if tier then
  add(torso,"Academy crest",v(.78,.78,.085),cf(0,.11,.68)*turn(0,0,math.pi/4),ink)
  add(torso,"Rank enamel",v(.42,.42,.075),cf(0,.11,.75)*turn(0,0,math.pi/4),accent,metal)
 elseif concept=="NPC-05" then
  for i=-2,2 do
   add(torso,"Level tick",v(.23,.08,.19),cf(i*.36,-.68,-1.65),i==2 and gold or linen,metal)
  end
 elseif concept=="NPC-07" then
  for _,side in {-1,1} do
   add(torso,"Speaker cage",v(.087,1.60,.08),cf(side*.66,0,1.23),gold,metal)
  end
 elseif concept=="NPC-08" then
  add(torso,"Rescue band",v(.83,.36,.53),cf(0,.55,.85),linen)
  add(torso,"Rescue band",v(.83,.36,.53),cf(0,-.55,.85),linen)
 elseif concept=="NPC-09" then
  add(left,"Book spine",v(.16,1.14,.36),cf(-.42,-.70,-.65),ink)
  add(left,"Page marker",v(.12,.43,.07),cf(.23,-1.16,-.72),rgb(202,71,70))
 elseif role=="Tourist" then
  add(torso,"Pack flap",v(1.48,.44,.21),cf(0,.39,1.08),rgb(166,94,69))
  add(torso,"Pack buckle",v(.25,.27,.13),cf(0,.21,1.22),gold,metal)
  for _,side in {-1,1} do
   add(torso,"Pack webbing",v(.22,1.78,.19),cf(side*.73,.08,-.54),rgb(101,66,61))
  end
 elseif role=="Commuter" then
  add(torso,"Courier strap",v(.20,1.64,.12),cf(-.38,.26,-.59)*turn(0,0,.58),rgb(86,61,47))
  add(torso,"Courier flap",v(1.22,.39,.1),cf(.4,-.23,-.91),rgb(151,96,58))
  add(torso,"Courier clasp",v(.22,.22,.08),cf(.4,-.4,-.99),gold,metal)
 elseif role=="Busker" then
  local neck,bridge=model:FindFirstChild("GuitarNeck"),model:FindFirstChild("WorkerFinishGuitarBridge")
  if neck and bridge then
   -- Use the neck's own frame so the tuning nut and both strings follow
   -- it exactly. The saddle ends seat just inside the bridge's front face.
   local saddle=neck.CFrame:PointToObjectSpace(bridge.CFrame.Position)
   local nut=neck.Size.Y/2-.06
   local z=saddle.Z-bridge.Size.Z*.375
   add(neck,"Guitar nut",v(.37,.095,.28),cf(0,nut,-.18),linen)
   for _,side in {-1,1} do
    add(neck,"Instrument string",v(.038,nut-saddle.Y,.043),cf(side*.085,(nut+saddle.Y)/2,z),linen,metal)
   end
  end
 elseif role=="Gardener" or role=="Vendor" or role=="CafeWorker" then
  for _,side in {-1,1} do
   add(torso,"Apron strap",v(.15,.62,.12),cf(side*.58,.74,-.56)*turn(0,0,side*.18),rgb(109,75,53))
   add(torso,"Apron stud",v(.14,.14,.085),cf(side*.60,.56,-.65),gold,metal)
  end
 elseif role=="Soccer" then
  add(torso,"Team band",v(1.81,.17,.08),cf(0,.51,.52),linen)
  add(left,"Captain band",v(1.06,.35,1.06),cf(0,.56,0),gold)
 else
  local trim=if seed%3==0 then rgb(206,87,59) elseif seed%3==1 then rgb(44,116,123) else rgb(119,76,114)
  add(torso,"Raised collar",v(1.31,.20,1.12),cf(0,.90,0),trim)
  add(torso,"Neck scarf",v(.34,.85,.14),cf(.36,.53,-.60)*turn(0,0,.28),trim)
  add(torso,"Enamel brooch",v(.19,.19,.09),cf(.28,.70,-.69)*turn(0,0,math.pi/4),gold,metal)
 end
 pieces.Parent=model
 rig.costume=pieces
 costumes+=1
end
local function suspendRig(rig)
 undress(rig)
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
 undress(rig)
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
local function reduced()
 if viewer and viewer:GetAttribute("BossReducedEffects")~=false then return true end
 if not gui then return false end
 local ok,value=pcall(function()return gui.ReducedMotionEnabled end)
 return not ok or value==true
end
-- The planted foot travels back at body speed. The returning leg lifts
-- through mid-stride. Account for the custom R6 ankle and shoe overhang
-- instead of translating the whole resident up through each step.
local function legPose(phase,blend)
 local u=phase%1
 local lift=0
 local reach
 if u<.5 then
  reach=1-4*u
 else
  local progress=(u-.5)*2
  lift=math.sin(progress*math.pi)^2
  reach=2*ease(progress)-1
 end
 local angle=math.asin(.46*blend*reach)
 local toe=if angle<0 then .71 else .51
 local rise=1.995*(math.cos(angle)-1)+toe*math.abs(math.sin(angle))
 return CFrame.new(0,rise+.24*blend*lift,0)*CFrame.Angles(angle,0,0)
end
-- Compensate for lean and stance using the lowest corner of the actual shoe.
-- Apply after easing so a quick transfer of weight cannot bury either sole.
local function plant(stance,hip,side)
 local shoe=stance*CFrame.new(side*.5,-1,0)*hip*CFrame.new(0,-1.78,-.1)
 local bottom=shoe.Position.Y-.525*math.abs(shoe.RightVector.Y)-.215*math.abs(shoe.UpVector.Y)-.61*math.abs(shoe.LookVector.Y)
 return hip+stance:VectorToObjectSpace(Vector3.new(0,-3-bottom,0))
end
local function supportArms(concept,time,side)
 if concept=="NPC-05" then
  -- Counterpoint on the two pads of Marina's synth deck.
  return 1.35+.075*math.sin(time*5+side*1.2),side*.30
 elseif concept=="NPC-07" then
  -- Sparks steadies a part and tightens it with the opposite hand.
  return side==1 and 1.30 or 1.38+.08*math.sin(time*7),side*.22
 elseif concept=="NPC-08" then
  -- Shade the eyes while surveying the horizon.
  return side==1 and .10 or 2.27+.06*math.sin(time*1.8),side==1 and -.15 or .14,.07
 elseif concept=="NPC-09" then
  -- Lyra raises the book, pauses, then marks a page.
  return side==1 and .93 or 1.30+.18*math.cos(time*2),side==1 and -.05 or -.08
 end
end
local practiceGoal=Config.CompactCity and Config.CityLayout.Soccer.practiceGoal or Vector3.new(628,2.05,586)
local function register(model)
 if destroyed or rigs[model] then return end
 rigs[model]={model=model,joints={},phase=((model:GetAttribute("AnimationSeed") or 1)*.17)%1,blend=0,elapsed=0}
 if model:GetAttribute("DisplayName")=="Nick Booty" then rigs[model].practiceBall=makePracticeBall() end
end
table.insert(connections,Collection:GetInstanceAddedSignal("CityResident"):Connect(register))
table.insert(connections,Collection:GetInstanceRemovedSignal("CityResident"):Connect(clearRig))
for _,model in ipairs(Collection:GetTagged("CityResident")) do register(model) end
table.insert(connections,Run.PreSimulation:Connect(function(dt)
 local camera=workspace.CurrentCamera;if not camera then return end
 local now,quiet
 local dressed=false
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
  if quiet==nil then quiet=reduced() end
  rig.blend+=((moving and 1 or 0)-rig.blend)*math.min(elapsed*10,1)
  if moving then rig.phase=(rig.phase+elapsed*math.min(speed,15)/3.68)%1 end
  local cycle=rig.phase*math.pi*2
  local swing=math.cos(cycle-.20)*.42*rig.blend
  now=now or workspace:GetServerTimeNow()
  local role=model:GetAttribute("Role")
  local tier=role=="Fighter" and model:GetAttribute("TrainingTier")
  local concept=model:GetAttribute("SupportConcept")
  local workRequested=model:GetAttribute("Working")
  local working=workRequested and alive and not moving
  local closeIdle=distance<180 and not moving
  local gesturing=closeIdle and model:GetAttribute("Gesturing")
  local reading=seated and model:GetAttribute("Reading")
  local applauding=alive and not moving and not seated and model:GetAttribute("Applauding")
  local animationSeed=model:GetAttribute("AnimationSeed") or 1
  if not alive or distance>110 or rig.costume and rig.costume.Parent~=model then
   undress(rig)
  elseif not rig.costume and not dressed and distance<88 and costumes<8 and torso.Parent then
   dress(rig,torso,role,tier,concept,animationSeed)
   dressed=true
  end
  local workAge=(now-(model:GetAttribute("WorkStarted") or now))%(role=="Soccer" and 6.5 or 5)
  local time=quiet and 0 or now
  local talking=gesturing and not seated and alive and not working
  local balance=quiet and 0 or math.sin(cycle)*rig.blend
  local gaitYaw=quiet and 0 or math.cos(cycle)*rig.blend*.085
  local carriage=not seated and role=="CafeWorker" and model:GetAttribute("WorkStep")==2
  local guardPulse=if quiet or not tier then 0 else math.sin(now*2.5+animationSeed)
  local routine=model:GetAttribute("PracticeRoutine") or "Miss"
  local from,to,weight
  if closeIdle and alive and not seated and role=="Fighter" then
   local poses=trainerPoses[tier]
   if poses then from,to,weight=trainingPose(model,poses,now) end
  end
  rig.rootJoint=rig.rootJoint and rig.rootJoint.Parent and rig.rootJoint or torso:FindFirstChild("RootJoint")
  if rig.rootJoint then
   local stumble=working and role=="Soccer" and routine=="Trip" and workAge>=1.3 and workAge<4.3 and math.sin((workAge-1.3)/3*math.pi) or 0
   local breath=quiet and 0 or math.sin(now*1.7+animationSeed)*.012*(1-rig.blend)
   local workLean=working and (role=="Gardener" or role=="Sanitation") and .09 or 0
   local turn=if carriage then 0 elseif working and role=="Busker" then .08*math.sin(time*3)
    elseif talking and not quiet then -.13 else gaitYaw
   local lean=if carriage then 0 else -.65*stumble-workLean-.045*rig.blend
   local pose=CFrame.new(-.058*balance,breath,0)*CFrame.Angles(lean,turn,quiet and 0 or math.sin(workAge*8)*.12*stumble)
   if from then
    -- Settle into a fighter's weight-bearing side between strikes only.
    pose=trainerFrame(from,to,weight,1)
    if from==to and guardPulse~=0 then
     local shift=guardPulse*(tier=="brawler" and .115 or .055)
     pose=CFrame.new(shift,breath,0)*pose
    end
   end
   rig.rootJoint.Transform=rig.rootJoint.Transform:Lerp(pose,poseAlpha)
  end
  rig.neck=rig.neck and rig.neck.Parent and rig.neck or torso:FindFirstChild("Neck")
  if rig.neck then
   local idle=not moving and not working and not seated and not gesturing
   local glance=idle and distance<100 and math.sin(now*.55+animationSeed)*.13 or 0
   local gaze=reading==true and -.22 or working and -.06 or 0
   if working and concept=="NPC-08" then glance=math.sin(time*1.25)*.48;gaze=.06
   elseif working and concept=="NPC-09" then gaze=-.26;glance=.16
   elseif talking and not quiet then gaze=-.08+.09*math.cos(now*4.2);glance=.10 end
   local pose=from and trainerFrame(from,to,weight,2) or CFrame.Angles(gaze,quiet and 0 or glance-gaitYaw,0)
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
    if workRequested then
     if role=="CafeWorker" and i<=2 then angle=-.8+(i==2 and math.sin(time*3)*.15 or 0)
     elseif role=="Sanitation" and i==2 then angle=model:GetAttribute("Repairing") and (-.9+math.sin(time*5)*.4) or (-.15+math.sin(time*2)*.3)
     elseif role=="BeachWorker" and i==2 then angle=-.7+math.sin(time*2.5)*.2
     elseif role=="Busker" and i<=2 then angle=-.6+(i==2 and math.sin(time*8)*.13 or 0)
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
     elseif role=="Gardener" and i==2 then angle=-1.54+math.sin(time*1.6)*.04
     elseif role=="Artist" and i==2 then angle=-1.2+math.sin(time*3)*.18
     elseif role=="Artist" and i==1 then angle=-.7
     elseif role=="Vendor" and i<=2 then angle=-.6+math.sin(time*2+i)*.3 end
    end
   end
   if carriage and i==1 then angle=-.8 end
   if seated then
    if i>=3 then angle=-math.pi/2 elseif reading and i==1 then angle=-1.15 else angle=-.15 end
   end
   -- These custom R6 joints have no rotated basis: positive X bends toward -Z.
   if from then
    local pose=joint.Transform:Lerp(trainerFrame(from,to,weight,i+2),poseAlpha)
    if i>=3 and rig.rootJoint and joint.Part1 then
     pose=plant(rig.rootJoint.Transform,pose,i==3 and -1 or 1)
    end
    joint.Transform=pose
   elseif i>=3 and not seated and (moving or rig.blend>.01 and not working) then
    -- The blend already eases in and out. A second filter would lag the
    -- planted leg and pull its toe through the floor on faster strides.
    joint.Transform=legPose(rig.phase+(i==4 and .5 or 0),rig.blend)
   elseif i<=2 and moving and trainerPoses[tier] then
    local guard=trainerPoses[tier].guard[i+2]
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(guard[1]-.45*angle,0,guard[3]),poseAlpha)
   elseif i<=2 and concept and not seated and alive then
    -- Props stay welded while their owner pauses. Start over the pads
    -- rather than sweeping an arm up through the deck on stream-in.
    local side=i==1 and 1 or -1
    local pitch,roll,offset=supportArms(concept,working and time or 0,side)
    local pose=CFrame.Angles(pitch or -angle,0,roll or 0)
    joint.Transform=if offset then CFrame.new(-side*offset,0,0)*pose else pose
   elseif applauding and i<=2 then
    -- Bring both hands together in front of the chest; phase offsets keep
    -- several spectators from clapping in perfect synchronization.
    local inward=.55+(quiet and 0 or math.sin(now*9+animationSeed)*.2)
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(1.15,0,(i==1 and 1 or -1)*inward),poseAlpha)
   elseif i<=2 and talking and not carriage then
    local lead=i==1
    local phrase=if quiet then .5 else .5+.5*math.sin(now*4.2+animationSeed)
    local pitch=lead and .78+.48*phrase or .25+.17*(1-phrase)
    local roll=lead and .09-.28*phrase or -.17
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(pitch,0,roll),poseAlpha)
   else
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(-angle,0,0),poseAlpha)
   end
  end
 end
end))
