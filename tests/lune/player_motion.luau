-- Run from checkout: lune run tests/lune/player_motion.luau
-- Real CFrame and vector math, simulated joint bindings and ordered signals.
-- No Studio Animator, physics or microphone is involved.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local C,V=rb.CFrame,rb.Vector3
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/RunAnimation.client.luau")
local checks=0
local function check(ok,reason)
 checks+=1
 assert(ok,reason)
end
local function event()
 local signal={}
 function signal:Connect(fn)
  local link={fn=fn}
  function link.Disconnect()link.fn=nil end
  table.insert(self,link)
  return link
 end
 function signal:fire(...)
  for _,link in ipairs(self) do if link.fn then link.fn(...) end end
 end
 return signal
end
local function distance(a,b)
 local _,angle=a:ToObjectSpace(b):ToAxisAngle()
 return math.abs(angle)
end
local function exercise(r15,upgraded,fps,distanceCase)
 local now,dt=100,1/fps
 local attrs={BossReducedEffects=false}
 local human={Health=100,FloorMaterial=rb.Enum.Material.Concrete,Parent=true}
 local root={Parent=true,CFrame=C.identity,Position=V.zero,AssemblyLinearVelocity=V.zero}
 function root:GetAttribute(k)return self[k] end
 function human:GetState()return rb.Enum.HumanoidStateType.Freefall end
 local rig={Humanoid=human,HumanoidRootPart=root,DescendantAdded=event(),Parent=true}
 function rig:SetAttribute(k,v)self[k]=v end
 function rig:WaitForChild(k)return self[k] end
 function rig:FindFirstChild(k)return self[k] end
 local player={Character=rig,CharacterAdded=event(),CharacterRemoving=event()}
 function player:GetAttribute(k)return attrs[k] end
 local viewer=player
 if distanceCase=="remote" then
  viewer={CharacterAdded=event(),CharacterRemoving=event(),GetAttribute=function()return false end}
 end
 local players={LocalPlayer=viewer,PlayerAdded=event(),PlayerRemoving=event()}
 function players:GetPlayers()return viewer==player and {player} or {viewer,player} end
 function players:GetPlayerByUserId(id)return id==9 and player end
 local run={PreAnimation=event(),PreSimulation=event(),PostSimulation=event()}
 local effect=event()
 local replicated={}
 function replicated:WaitForChild(k)
  if k=="Effect" then return {OnClientEvent=effect} end
  if k=="Config" then return k end
  return self
 end
 local gui={ReducedMotionEnabled=false}
 local services={Players=players,RunService=run,ReplicatedStorage=replicated,GuiService=gui}
 local game={GetService=function(_,name)return services[name] end}
 local workspace={CurrentCamera={CFrame=C.identity},GetServerTimeNow=function()return now end}
 local sample
 function workspace:Raycast(origin,direction,params)
  check(params.RespectCanCollide and params.IgnoreWater and params.FilterDescendantsInstances[1]==rig,"Bad deck filter")
  check(origin.Y<0 and direction.Y<0,"Deck probe must point down under avatar")
  return sample
 end
 local boardModel,wake,panels=nil,{},{}
 local instance={new=function(class)
  local obj={ClassName=class}
  if class=="Model" then
   function obj:PivotTo(frame)self.frame=frame end
   function obj:Destroy()self.removed=true end
   boardModel=obj
  elseif class=="Trail" then
   function obj:Clear()self.cleared=true end
   table.insert(wake,obj)
  elseif class=="Part" then table.insert(panels,obj) end
  return obj
 end}
 local script={Destroying=event()}
 local joints,all={},{}
 local config={DodgeDuration=.3,EchoBoardSpeed=84}
 local jointWrites=0
 local function joint(name,basis)
  local j={Name=name,Parent=true,Transform=C.identity,C0=basis,Part0=root,Part1={},
   Attachment0={Parent=root,CFrame=basis},Attachment1={Parent=true}}
  function j:IsA(kind)return kind==(upgraded and "AnimationConstraint" or "Motor6D") end
  if distanceCase then
   local transform=j.Transform
   j.Transform=nil
   setmetatable(j,{
    __index=function(_,k)return if k=="Transform" then transform else nil end,
    __newindex=function(self,k,v)
     if k=="Transform" then transform=v;jointWrites+=1 else rawset(self,k,v) end
    end,
   })
  end
  if name~="RootJoint" and name~="Root" then j.Part0=rig;j.Attachment0.Parent=rig end
  joints[name]=j
  table.insert(all,j)
  return j
 end
 joint(r15 and "Root" or "RootJoint",C.identity)
 joint("Neck",C.identity)
 if r15 then joint("Waist",C.identity) end
 for _,side in {"Left","Right"} do
  local basis=if r15 then C.identity else C.Angles(0,side=="Left" and -math.pi/2 or math.pi/2,0)
  for _,name in {"Shoulder","Hip"} do joint(side..(r15 and "" or " ")..name,basis) end
  if r15 then for _,name in {"Elbow","Wrist","Knee","Ankle"} do joint(side..name,basis) end end
 end
 function rig:GetDescendants()return all end
 luau.load(source,{environment={CFrame=C,Vector3=V,Enum=rb.Enum,game=game,workspace=workspace,script=script,
  Instance=instance,Color3=rb.Color3,ColorSequence=rb.ColorSequence,NumberSequence=rb.NumberSequence,RaycastParams={new=function()return {} end},
  task={spawn=function(fn,...)return fn(...)end},require=function(key)assert(key=="Config","Expected player Config");return config end}})()
 local function offset(part)
  local j=joints[part]
  return j.C0*j.Transform*j.C0:Inverse()
 end
 local function arm(side)return offset(side..(r15 and "" or " ").."Shoulder") end
 local competitor,previousSwing,defaultLaunch
 local function tick(seconds)
  for _=1,math.max(1,math.round(seconds*fps)) do
   now+=dt
   run.PreAnimation:fire()
   for _,j in all do
    local hand=j.Name=="RightShoulder" or j.Name=="Right Shoulder"
    local expected=hand and previousSwing or C.identity
    check(distance(expected,j.Transform)<.003,"Pose leaked to Animator frame at "..j.Name)
    j.Transform=hand and competitor or C.identity
    if defaultLaunch and (j.Name=="Root" or j.Name=="RootJoint") then j.Transform=defaultLaunch end
   end
   previousSwing=competitor
   run.PreSimulation:fire(dt)
   run.PostSimulation:fire(dt)
  end
 end
 local function neutral()
  for _,j in all do check(distance(C.identity,j.Transform)<.004,"Stale pose "..j.Name) end
 end
 if distanceCase then
  root.Position=V.new(40,0,0)
  root.CFrame=C.new(root.Position)
  root.Size=V.new(2,2,1)
  human.HipHeight=2
  human.RigType=rb.Enum.HumanoidRigType.R15
  root.AssemblyLinearVelocity=V.new(0,0,-84)
  attrs.EchoBoardRiding=true
  workspace.CurrentCamera.CFrame=C.new(-140,0,0)
  tick(.4)
  local nearBoard=boardModel
  check(nearBoard and nearBoard.Parent==workspace and wake[1].Enabled,"Board did not animate at 180 studs")
  check(distance(arm("Left"),C.identity)>.1,"Rider pose missing at 180 studs")
  workspace.CurrentCamera.CFrame=C.new(-140.01,0,0)
  run.PreAnimation:fire()
  neutral()
  local previousWrites=jointWrites
  run.PreSimulation:fire(dt)
  run.PostSimulation:fire(dt)
  if distanceCase=="remote" then
   check(jointWrites==previousWrites,"Distant remote frame wrote procedural joint offsets")
   check(nearBoard.removed and not wake[1].Enabled and wake[1].cleared and not run.PostSimulation[1].fn,"Distant remote board did not stow")
   run.PreSimulation:fire(dt)
   check(jointWrites==previousWrites and boardModel==nearBoard,"Distant remote board or pose restarted")
   workspace.CurrentCamera.CFrame=C.new(-140,0,0)
   tick(.4)
   check(boardModel~=nearBoard and boardModel.Parent==workspace and wake[3].Enabled,"Remote board did not resume on reentry")
   check(distance(arm("Left"),C.identity)>.1,"Remote rider pose did not resume on reentry")
  else
   check(jointWrites>previousWrites and not nearBoard.removed,"Local board animation was distance-culled")
   attrs.EchoBoardRiding=false
   attrs.SustainedActive=true
   root.AssemblyLinearVelocity=V.zero
   workspace.CurrentCamera.CFrame=C.new(-400,0,0)
   tick(.4)
   check(distance(arm("Left"),C.identity)>.1,"Distant local attack pose was distance-culled")
  end
  script.Destroying:fire()
  neutral()
  return
 end
 tick(.1)
 neutral()
 tick(1.78)
 local relaxed=arm("Left")
 tick(.77)
 check(distance(arm("Left"),relaxed)>.014,"Idle breathing stayed frozen")
 attrs.BossReducedEffects=true;tick(.1)
 neutral()
 attrs.BossReducedEffects=false
 attrs.SustainedActive=true
 tick(.08)
 local wind=arm("Left")
 -- The launch clock starts on the first simulated frame, not on the
 -- attribute write. Sample the opening at the same age across rates.
 tick((math.round(.14*fps)+1-math.round(.08*fps))/fps)
 check(arm("Left").UpVector.X>.54 and arm("Right").UpVector.Z>.2,"Rear arm did not trail the opening sweep")
 tick(.13)
 local held=arm("Left")
 check(distance(wind,held)>.52,"No readable windup to extension")
 check(held.UpVector.Z>.1 and arm("Right").UpVector.Z<-.2,"Arms do not form opposing silhouettes")
 check(offset("Neck").LookVector.Z<-.95,"Cast turned head away from ray")
 if r15 then
  check(math.abs(offset("Waist").LookVector.X)>.08,"Launch has no chest rotation")
  check(distance(offset("Waist")*offset("Neck"),C.identity)<.004,"Chest turn steered the head")
 end
 tick(.23)
 check(distance(held,arm("Left"))>.02,"Frozen hold")
 attrs.SustainedActive=false
 tick(.1)
 check(distance(C.identity,arm("Left"))>.14,"Release snapped to idle")
 tick(.11)
 if r15 then check(distance(C.identity,offset("LeftWrist"))>.17,"No delayed wrist recovery") end
 tick(.54)
 neutral()
 attrs.BossReducedEffects=true
 effect:fire("TestBeam",nil,9,nil,V.new(0,0,-1),30)
 tick(.35)
 local quiet=arm("Left")
 effect:fire("TestBeam",nil,9,nil,V.new(0,0,-1),30)
 tick(.25)
 check(distance(quiet,arm("Left"))<.016,"Reduced hold is pulsing")
 effect:fire("TestBeamEnd",nil,9)
 tick(.8)
 neutral()
 -- A late stop for another cast must not drop the arms. A delayed pulse
 -- following the correct stop must not reintroduce a facing or brace.
 local function preview(id,dir)
  effect:fire("TestBeam",nil,9,nil,dir,30,1,nil,10,id)
 end
 preview(2,V.new(0,0,-1))
 tick(.25)
 effect:fire("TestBeamEnd",nil,9,1)
 tick(.16)
 check(distance(quiet,arm("Left"))<.02,"Old stop released live preview")
 effect:fire("TestBeamEnd",nil,9,2)
 tick(.8)
 preview(2,V.new(1,0,0))
 tick(.1)
 neutral()
 attrs.SustainedActive=true
 attrs.SustainedEndsAt=now+.3
 tick(.23)
 check(distance(quiet,arm("Left"))<.08,"Scheduled hold missing")
 tick(.88)
 neutral()
 attrs.SustainedActive=false
 attrs.SustainedEndsAt=nil
 attrs.BossReducedEffects=false
 gui.ReducedMotionEnabled=true
 attrs.SustainedActive=true
 tick(.6)
 check(distance(quiet,arm("Left"))<.02,"Device comfort ignored")
 gui.ReducedMotionEnabled=false
 rig.MicroSpeakerAccessory={}
 tick(.55)
 check(arm("Right").UpVector.Z>.46,"Gear arm lost its brace")
 local heldRight=arm("Right")
 check(distance(heldRight,C.Angles(r15 and .95 or .6,0,-.15))<.004,"Carry leaked into the firing pose")
 attrs.SustainedActive=false
 attrs.DodgeSide=1
 attrs.DodgeStarted=now
 attrs.DodgeEnds=now+.3
 local braced=arm("Left")
 tick(dt)
 check(distance(arm("Left"),braced)<.36 and distance(arm("Right"),heldRight)<.32,"Dodge snapped out of a fully braced cast")
 tick(.14-dt)
 check(rig.DodgeAnimationProgress>0 and distance(arm("Left"),arm("Right"))>.25,"Dodge lacks a leading arm")
 tick(.2)
 check(-arm("Right").UpVector.X>.15,"Dodge exit lost gear clearance")
 rig.MicroSpeakerAccessory=nil
 tick(.08)
 neutral()
 -- Also exercise the full production-length side step and both foot leads.
 config.DodgeDuration=.6
 for _,side in {-1,1} do
  attrs.DodgeSide=side;attrs.DodgeStarted=now;attrs.DodgeEnds=now+.6
  tick(.23)
  local left=offset(r15 and "LeftHip" or "Left Hip")
  local right=offset(r15 and "RightHip" or "Right Hip")
  check(side*(-left.UpVector.X-right.UpVector.X)>.29,"Wrong foot leads the dodge")
  tick(.43)
  neutral()
 end
 config.DodgeDuration=.3
 attrs.SustainedActive=true;tick(.5)
 local foot=r15 and "LeftHip" or "Left Hip"
 root.AssemblyLinearVelocity=V.new(0,0,-1.99);tick(.2)
 local planted=offset(foot)
 root.AssemblyLinearVelocity=V.new(0,0,-2.01);tick(dt)
 check(distance(offset(foot),planted)<.025,"Slow movement abruptly released the braced stance")
 attrs.SustainedActive=false;root.AssemblyLinearVelocity=V.zero;tick(.7)
 neutral()
 rig.ProgressionGear={GetAttribute=function(_,name)if name=="MountKind" then return "hand" end end}
 tick(.3)
 local carried=arm("Right")
 local function gearClear()
  -- Model the two limb segments separately. Check grip location as well
  -- as the rotation of the speaker, with a hostile stock arm swing.
  local upper=arm("Right")
  local lower=r15 and upper*offset("RightElbow") or upper
  local palm=r15 and lower*offset("RightWrist") or lower
  local hand=upper*V.new(0,-.84,0)+lower*V.new(0,-.86,0)
  check(hand.Z<-.56 and hand.X>.34,"Hand gear grazes thigh")
  check(-palm.LookVector.Z>.72 and math.abs(palm.LookVector.Y)<(r15 and .33 or .58),"Carry points out of control")
 end
 gearClear()
 check(-carried.UpVector.X>.15 and -carried.UpVector.X<.35,"Hand gear not carried clear of the hip")
 check(carried.LookVector.X>.16 and carried.LookVector.X<.3,"Carried housing points into the torso")
 attrs.BossReducedEffects=true
 tick(.3)
 check(distance(arm("Right"),carried)<.004,"Reduced motion dropped gear clearance")
 attrs.SustainedActive=true
 tick(.65)
 check(distance(arm("Right"),heldRight)<.004,"Carry changed the held pose")
 attrs.SustainedActive=false
 tick(.14)
 check(-arm("Right").UpVector.X>.1,"Release swings the gear back into the torso")
 tick(.65)
 check(distance(arm("Right"),carried)<.004,"Release did not recover the carry pose")
 attrs.BossReducedEffects=false
 attrs.Sprinting=true;root.AssemblyLinearVelocity=V.new(0,0,-35)
 for i=1,fps do
  competitor=C.Angles(math.sin(i*14*dt)*1.14,0,0)
  tick(dt);gearClear()
 end
 competitor=nil
 check(rig.SprintAnimationBlend>.95,"Run did not settle")
 attrs.Sprinting=false
 attrs.DodgeStarted=now;attrs.DodgeEnds=now+.3
 tick(.12);gearClear()
 check(offset(r15 and "Root" or "RootJoint").UpVector.Y>.82,"Dodge became a roll")
 tick(.20)
 attrs.Sprinting=true;tick(dt)
 check(rig.SprintAnimationBlend>.65,"Held sprint lost stride through dodge")
 attrs.Sprinting=false;root.AssemblyLinearVelocity=V.zero;tick(.7)
 check(distance(carried,arm("Right"))<.004,"Sprint recovery left gear arm swinging")
 rig.ProgressionGear={GetAttribute=function()return "back" end}
 tick(.08)
 neutral()
 rig.ProgressionGear=nil
 human.FloorMaterial=rb.Enum.Material.Air
 root.AssemblyLinearVelocity=V.new(0,30,0)
 tick(.17)
 local hip=r15 and "LeftHip" or "Left Hip"
 local upward=offset(hip)
 root.AssemblyLinearVelocity=V.new(0,-30,0)
 tick(.18)
 check(distance(upward,offset(hip))>.26,"Jump did not progress through apex")
 human.FloorMaterial=rb.Enum.Material.Concrete
 root.AssemblyLinearVelocity=V.zero
 tick(.09)
 check(distance(arm("Left"),C.identity)>.06,"No landing follow-through")
 tick(.7)
 neutral()
 -- Direction follows local *velocity*, including another player's rig;
 -- these cases do not have keyboard events or Humanoid.MoveDirection.
 do
  local core=r15 and "Waist" or "RootJoint"
  local pivot=r15 and "Root" or "RootJoint"
  local pelvis=r15 and "RightHip" or "Right Hip"
  local function travel(v,duration)
   root.AssemblyLinearVelocity=v
   tick(duration)
   return offset(core)
  end
  local forward,back=V.new(0,0,-16),V.new(0,0,16)
  local launch=travel(forward,.15)
  local steady=travel(forward,.62)
  check(launch.UpVector.Z<steady.UpVector.Z-.006,"Start lacked momentum")
  check(steady.UpVector.Z<-.028 and travel(back,.55).UpVector.Z>.028,"Backpedal used a forward run")
  local left=travel(V.new(-16,0,0),.53)
  local right=travel(V.new(16,0,0),.53)
  check(left.UpVector.X<-.035 and right.UpVector.X>.035,"Strafe lean did not mirror")
  local footStart=offset(pelvis)
  tick(.21)
  check(distance(footStart,offset(pelvis))>.026,"Side step stayed planted")
  travel(forward,.55)
  local bend=0
  for i=1,math.round(.20*fps) do
   root.CFrame=C.Angles(0,-i*dt*5,0)
   local turn=travel(root.CFrame.LookVector*16,dt)
   bend=math.max(bend,turn.UpVector.X)
  end
  check(bend>.037,"Turning at constant speed lost the bank")
  travel(root.CFrame.LookVector*16,.5)
  check(math.abs(offset(core).UpVector.X)<.026,"Turn did not settle")
  travel(V.zero,.083)
  check(distance(C.identity,arm("Left"))>.05,"Stop snapped to rest")
  root.CFrame=C.identity
  tick(.77);neutral()

  config.DodgeDuration=.6
  local burst={}
  for _,direction in {{0,1},{0,-1},{-1,0},{1,0}} do
   attrs.DodgeSide,attrs.DodgeForward=direction[1],direction[2]
   attrs.DodgeStarted=now;attrs.DodgeEnds=now+.6
   tick(.23)
   local shift=offset(pivot)
   check(shift.UpVector.Y>.82,"Burst became a roll")
   check(shift.Position.X*direction[1]-shift.Position.Z*direction[2]>.1,"Burst traveled against intent")
   table.insert(burst,arm("Left"))
   tick(.46);neutral()
  end
  check(distance(burst[1],burst[2])>1 and distance(burst[3],burst[4])>1,"Bursts share a silhouette")
  attrs.DodgeStarted,attrs.DodgeEnds,attrs.DodgeSide,attrs.DodgeForward=nil,nil,nil,nil

  human.FloorMaterial=rb.Enum.Material.Air
  travel(V.new(0,38,0),.09)
  local launchArm=arm("Left")
  travel(V.zero,.155)
  check(distance(launchArm,arm("Left"))>.15,"Takeoff and float have the same arms")
  local floating=offset(pelvis)
  attrs.ExtraJumpAt=now
  travel(V.zero,.09)
  check(distance(offset(pelvis),floating)<.2,"Rejected grant played a local kick")
  root.ExtraJumpAt=now
  travel(V.new(0,35,0),.10)
  local kicked=offset(pelvis)
  check(distance(kicked,floating)>.58,"Server extra jump did not switch leg lead")
  tick(.42)
  check(distance(offset(pelvis),kicked)>.70,"Extra jump persisted past its beat")
  travel(V.new(0,-42,0),.14)
  human.FloorMaterial=rb.Enum.Material.Concrete
  local catch=travel(V.zero,.09)
  check(catch.UpVector.Z<-.09,"Hard landing lacks weight")
  tick(.68);neutral()
  human.FloorMaterial=rb.Enum.Material.Air
  travel(V.new(0,35,0),.1)
  check(distance(offset(pelvis),kicked)>.54,"Old extra jump replayed")
  human.FloorMaterial=rb.Enum.Material.Concrete
  travel(V.zero,.72);neutral()
  -- Streamed-out ground on a remote rig must not freeze a runner at apex.
  players.LocalPlayer={GetAttribute=function()return false end}
  human.FloorMaterial=rb.Enum.Material.Air
  attrs.Sprinting=true
  travel(V.new(0,0,-35),.68)
  check(rig.SprintAnimationBlend>.94 and offset(core).UpVector.Z<-.055,"Observer never recovered stride")
  players.LocalPlayer=player
  attrs.Sprinting=false
  human.FloorMaterial=rb.Enum.Material.Concrete
  travel(V.zero,.84);neutral()
  attrs.SustainedActive=true;tick(.45);attrs.SustainedActive=false
  tick(2)
  local recovery=offset(core)
  tick(.35)
  check(distance(recovery,offset(core))>.012,"Post-cast breathing frozen")
  tick(3)
  check(math.abs(offset("Neck").LookVector.X)>.1,"Settled avatar never looks around")
  attrs.BossReducedEffects=true;tick(.1);neutral()
  attrs.BossReducedEffects=false
 end
 root.Size=V.new(2,2,1)
 human.HipHeight=r15 and 2 or 0
 human.RigType=r15 and rb.Enum.HumanoidRigType.R15 or rb.Enum.HumanoidRigType.R6
 root.AssemblyLinearVelocity=V.new(0,0,-84)
 attrs.EchoBoardRiding=true
 tick(.3)
 local function above(y)
  local clearance=boardModel.frame.Y-y
  check(clearance>=.659 and clearance<=1.06,"Deck hover escaped clearance envelope")
 end
 check(boardModel.Parent==workspace,"Board not visible")
 above(-3)
 check(#wake==2 and wake[1].Enabled and #panels==22,"Board reallocated or wake missing")
 for _,part in panels do
  check(part.Anchored and not part.CanTouch and not part.CanCollide and not part.CanQuery,"Ride collision proxy")
 end
 check(offset(r15 and "LeftHip" or "Left Hip").Position.Z<-.3,"Lost front stance")
 check(offset(r15 and "Root" or "RootJoint").Position.Y>.75,"Feet buried in deck")
 local low,high=math.huge,-math.huge
 for _=1,fps do
  tick(dt)
  above(-3)
  low=math.min(low,boardModel.frame.Y);high=math.max(high,boardModel.frame.Y)
  local lift=offset(r15 and "Root" or "RootJoint").Position.Y
  check(math.abs(lift-(3+boardModel.frame.Y+.145))<.002,"Deck bob detached the rider")
 end
 check(high-low>.053,"Straight travel lost the hover cycle")
 local straightArm=arm("Left")
 if r15 then check(distance(offset("LeftKnee"),C.identity)>.20,"Board stance has stiff knees") end
 local function turn(direction)
  local start=root.CFrame
  for i=1,math.round(fps*.4) do
   root.CFrame=start*C.Angles(0,direction*i*3/fps,0)
   root.AssemblyLinearVelocity=root.CFrame.LookVector*84
   tick(dt)
   above(-3)
  end
  local bank=root.CFrame:ToObjectSpace(boardModel.frame)
  check(bank.UpVector.X*direction<-.09 and math.abs(bank.UpVector.X)<.21,"Deck did not carve into turn")
  check(distance(arm("Left"),straightArm)>.14,"Rider did not counterbalance")
  check(math.abs(wake[1].Lifetime-wake[2].Lifetime)>.025,"Jet wash did not respond to the turn")
 end
 turn(1);turn(-1)
 root.CFrame=C.identity;root.AssemblyLinearVelocity=V.new(0,0,-84)
 tick(.65)
 check(boardModel.frame.UpVector:Dot(V.yAxis)>.999,"Straightening left a bank behind")
 root.AssemblyLinearVelocity=V.zero
 tick(.07)
 check(boardModel.frame.LookVector.Y<-.018,"No braking compression")
 check(distance(arm("Left"),straightArm)>.21,"Board stopped without rider follow-through")
 tick(.8)
 check(not wake[1].Enabled and math.abs(boardModel.frame.LookVector.Y)<.002,"Board never settled at rest")
 rig.MicroSpeakerAccessory={}
 root.AssemblyLinearVelocity=V.new(0,0,-84)
 tick(.07)
 check(boardModel.frame.LookVector.Y>.018,"No launch lift")
 check(distance(arm("Right"),carried)<.004,"Carving pose stole hand gear")
 rig.MicroSpeakerAccessory=nil
 tick(.8)
 local function clearGround(n)
  for _,part in panels do
   local world=boardModel.frame*part.CFrame
   local clearance=(world.Position-sample.Position):Dot(n)
   local half=part.Size*.5
   local support=half.X*math.abs(world.RightVector:Dot(n))+half.Y*math.abs(world.UpVector:Dot(n))+half.Z*math.abs(world.LookVector:Dot(n))
   check(clearance-support>.30,"Board panel below decorative paving: "..part.Name)
  end
 end
 for _,n in {V.new(0,1,0),V.new(0,1,.3).Unit,V.new(-.31,1,.12).Unit} do
  sample={Position=V.new(0,-2.8,0),Normal=n}
  tick(.05)
  above(-2.8)
  check(boardModel.frame.UpVector:Dot(n)>.999,"Deck not aligned with slope")
  clearGround(n)
 end
 check(offset(r15 and "LeftHip" or "Left Hip").Y<0 and offset(r15 and "RightHip" or "Right Hip").Y>0,"Boot heights ignored slope")
 -- Camera-relative strafe with a stationary facing, then brake mid-carve.
 root.AssemblyLinearVelocity=V.new(-84,0,0)
 tick(.2)
 check(boardModel.frame.UpVector.X<sample.Normal.X-.07,"Locked camera prevented a carve")
 clearGround(sample.Normal)
 root.AssemblyLinearVelocity=V.zero
 tick(.08)
 clearGround(sample.Normal)
 root.AssemblyLinearVelocity=V.new(0,0,-84)
 tick(.08)
 clearGround(sample.Normal)
 sample=nil
 gui.ReducedMotionEnabled=true
 tick(.1)
 check(not wake[1].Enabled and wake[2].cleared,"Reduced motion retained trail")
 local heldDeck=boardModel.frame
 local heldArm=arm("Left")
 tick(.42)
 check(distance(arm("Left"),heldArm)<.004 and boardModel.frame==heldDeck,"Reduced motion did not freeze the rider")
 check(math.abs(boardModel.frame.Y+2.34)<.001 and #panels==22 and #wake==2,"Quiet board changed clearance or released pool")
 attrs.EchoBoardRiding=false
 gui.ReducedMotionEnabled=false
 root.AssemblyLinearVelocity=V.zero
 tick(.1)
 check(boardModel.removed,"Dismount left board behind")
 neutral()
 -- The same mounted deck must survive both the trick and touchdown.
 attrs.EchoBoardRiding=true
 root.AssemblyLinearVelocity=V.new(0,0,-70)
 tick(dt)
 check(panels[23].LocalTransparencyModifier>.98 and not wake[3].Enabled,"Instant mount or early wake")
 tick(.105)
 check(boardModel.frame.LookVector.Y>.05 and panels[23].LocalTransparencyModifier<.75,"Mount did not lift and resolve")
 tick(.28)
 check(panels[23].LocalTransparencyModifier==0 and wake[3].Enabled,"Mount did not settle")
 local cruise=arm("Left")
 local hopBoard=boardModel
 rig.MicroSpeakerAccessory={}
 human.FloorMaterial=rb.Enum.Material.Air
 root.AssemblyLinearVelocity=V.new(0,46,-70)
 defaultLaunch=C.new(.07,-.83,.1)
 tick(.22)
 defaultLaunch=nil
 local pelvisAtLaunch=offset(r15 and "Root" or "RootJoint").Position
 check(math.abs(pelvisAtLaunch.Y-(3+boardModel.frame.Y+.145))<.002 and math.abs(pelvisAtLaunch.X)<.002,"Avatar jump drove boots through deck")
 check(boardModel==hopBoard and not hopBoard.removed and #panels==44,"Trick changed deck identity")
 check(math.abs(boardModel.frame.LookVector.X)>.40 and boardModel.frame.LookVector.Y>.09,"Missed airborne snap")
 local pre=root.CFrame
 local attached=pre:ToObjectSpace(boardModel.frame)
 root.CFrame=pre*C.new(.5,-.82,-1.4)*C.Angles(0,.16,0)
 run.PostSimulation:fire(dt)
 local after=root.CFrame:ToObjectSpace(boardModel.frame)
 check((after.Position-attached.Position).Magnitude<.001 and distance(after,attached)<.001,"Deck trailed the feet during physics")
 root.CFrame=pre
 run.PostSimulation:fire(dt)
 check(distance(arm("Left"),cruise)>.35 and distance(arm("Right"),carried)<.004,"Trick hand or gear conflict")
 root.AssemblyLinearVelocity=V.new(0,-28,-70)
 tick(.25)
 check(math.abs(boardModel.frame.LookVector.X)<.04,"Did not square deck before landing")
 tick(.49)
 check(boardModel==hopBoard and not hopBoard.removed and panels[23].LocalTransparencyModifier==0,"Long jump hid or replaced deck")
 human.FloorMaterial=rb.Enum.Material.Concrete
 root.AssemblyLinearVelocity=V.new(0,0,-70)
 tick(.10)
 check(not hopBoard.removed and boardModel.frame.LookVector.Y<-.022,"Touchdown lost weight")
 if r15 then check(distance(offset("LeftKnee"),C.identity)>.48,"Touchdown knee too stiff") end
 check(distance(arm("Right"),carried)<.004,"Landing displaced gear")
 rig.MicroSpeakerAccessory=nil
 root.AssemblyLinearVelocity=V.zero
 tick(.25)
 check(boardModel==hopBoard and not hopBoard.removed and panels[23].LocalTransparencyModifier==0,"Landing lost deck")
 gui.ReducedMotionEnabled=true
 human.FloorMaterial=rb.Enum.Material.Air
 tick(.8)
 check(boardModel==hopBoard and not hopBoard.removed and not wake[3].Enabled,"Quiet jump lost deck")
 human.FloorMaterial=rb.Enum.Material.Concrete
 gui.ReducedMotionEnabled=false
 tick(.25)
 attrs.EchoBoardRiding=false;tick(.25)
 check(hopBoard.removed and not wake[3].Enabled and wake[3].cleared,"Dismount left a wake or deck")
 attrs.EchoBoardRiding=true;tick(.3)
 attrs.EchoBoardRiding=false;tick(.10)
 check(not boardModel.removed and panels[45].LocalTransparencyModifier>.3,"Manual dismount snapped")
 tick(.14);check(boardModel.removed,"Manual dismount lingered")
 attrs.EchoBoardRiding=true;tick(.3)
 attrs.EchoBoardRiding=false
 attrs.SustainedActive=true
 tick(dt)
 check(boardModel.removed and wake[7].cleared,"Combat lost priority to board recovery")
 tick(.2)
 script.Destroying:fire()
 neutral()
 check(root.CFrame==C.identity and root.Position==V.zero,"Presentation moved physical root")
end
for _,fps in {30,60,120} do
 exercise(false,false,fps)
 exercise(true,false,fps)
 exercise(true,true,fps)
end
exercise(true,false,60,"remote")
exercise(true,false,60,"local")
print("PASS "..checks.." player pose checks at 30/60/120 Hz, simulated R6/R15 joint signals and real CFrame math")
