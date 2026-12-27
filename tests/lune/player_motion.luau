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
  function link:Disconnect()self.fn=nil end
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
local function exercise(r15,upgraded,fps)
 local now,dt=100,1/fps
 local attrs={BossReducedEffects=false}
 local human={Health=100,FloorMaterial=rb.Enum.Material.Concrete,Parent=true}
 local root={Parent=true,CFrame=C.identity,Position=V.zero,AssemblyLinearVelocity=V.zero}
 function human:GetState()return rb.Enum.HumanoidStateType.Freefall end
 local rig={Humanoid=human,HumanoidRootPart=root,DescendantAdded=event(),Parent=true}
 function rig:SetAttribute(k,v)self[k]=v end
 function rig:WaitForChild(k)return self[k] end
 function rig:FindFirstChild(k)return self[k] end
 local player={Character=rig,CharacterAdded=event(),CharacterRemoving=event()}
 function player:GetAttribute(k)return attrs[k] end
 local players={LocalPlayer=player,PlayerAdded=event(),PlayerRemoving=event()}
 function players:GetPlayers()return {player} end
 function players:GetPlayerByUserId(id)return id==9 and player end
 local run={PreAnimation=event(),PreSimulation=event()}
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
 local function joint(name,basis)
  local j={Name=name,Parent=true,Transform=C.identity,C0=basis,Part0=root,Part1={},
   Attachment0={Parent=root,CFrame=basis},Attachment1={Parent=true}}
  function j:IsA(kind)return kind==(upgraded and "AnimationConstraint" or "Motor6D") end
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
  if r15 then for _,name in {"Elbow","Wrist","Knee"} do joint(side..name,basis) end end
 end
 function rig:GetDescendants()return all end
 luau.load(source,{environment={CFrame=C,Vector3=V,Enum=rb.Enum,game=game,workspace=workspace,script=script,
  Instance=instance,Color3=rb.Color3,ColorSequence=rb.ColorSequence,NumberSequence=rb.NumberSequence,RaycastParams={new=function()return {} end},
  task={spawn=function(fn,...)return fn(...)end},require=function(key)assert(key=="Config");return {DodgeDuration=.3,EchoBoardSpeed=84} end}})()
 local function offset(part)
  local j=joints[part]
  return j.C0*j.Transform*j.C0:Inverse()
 end
 local function arm(side)return offset(side..(r15 and "" or " ").."Shoulder") end
 local function tick(seconds)
  for _=1,math.max(1,math.round(seconds*fps)) do
   now+=dt
   run.PreAnimation:fire()
   for _,j in all do
    check(distance(C.identity,j.Transform)<.003,"Pose leaked to Animator frame at "..j.Name)
    j.Transform=C.identity
   end
   run.PreSimulation:fire(dt)
  end
 end
 local function neutral()
  for _,j in all do check(distance(C.identity,j.Transform)<.004,"Stale pose "..j.Name) end
 end
 tick(.1)
 neutral()
 attrs.SustainedActive=true
 tick(.08)
 local wind=arm("Left")
 tick(.21)
 local held=arm("Left")
 check(distance(wind,held)>.52,"No readable windup to extension")
 check(held.UpVector.Z>.1 and arm("Right").UpVector.Z<-.2,"Arms do not form opposing silhouettes")
 check(offset("Neck").LookVector.Z<-.95,"Cast turned head away from ray")
 tick(.23)
 check(distance(held,arm("Left"))>.02,"Frozen hold")
 attrs.SustainedActive=false
 tick(.1)
 check(distance(C.identity,arm("Left"))>.14,"Release snapped to idle")
 tick(.65)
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
 local held=arm("Right")
 check(distance(held,C.Angles(r15 and .95 or .6,0,-.15))<.004,"Carry leaked into the firing pose")
 attrs.SustainedActive=false
 attrs.DodgeSide=1
 attrs.DodgeStarted=now
 attrs.DodgeEnds=now+.3
 tick(.14)
 check(rig.DodgeAnimationProgress>0 and distance(arm("Left"),arm("Right"))>.25,"Dodge lacks a leading arm")
 tick(.2)
 check(-arm("Right").UpVector.X>.15,"Dodge exit lost gear clearance")
 rig.MicroSpeakerAccessory=nil
 tick(.08)
 neutral()
 rig.ProgressionGear={GetAttribute=function(_,name)if name=="MountKind" then return "hand" end end}
 tick(.3)
 local carried=arm("Right")
 check(-carried.UpVector.X>.15 and -carried.UpVector.X<.35,"Hand gear not carried clear of the hip")
 check(carried.LookVector.X>.16 and carried.LookVector.X<.3,"Carried housing points into the torso")
 attrs.BossReducedEffects=true
 tick(.3)
 check(distance(arm("Right"),carried)<.004,"Reduced motion dropped gear clearance")
 attrs.SustainedActive=true
 tick(.65)
 check(distance(arm("Right"),held)<.004,"Carry changed the held pose")
 attrs.SustainedActive=false
 tick(.14)
 check(-arm("Right").UpVector.X>.1,"Release swings the gear back into the torso")
 tick(.65)
 check(distance(arm("Right"),carried)<.004,"Release did not recover the carry pose")
 attrs.BossReducedEffects=false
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
 root.Size=V.new(2,2,1)
 human.HipHeight=r15 and 2 or 0
 human.RigType=r15 and rb.Enum.HumanoidRigType.R15 or rb.Enum.HumanoidRigType.R6
 root.AssemblyLinearVelocity=V.new(0,0,-84)
 attrs.EchoBoardRiding=true
 tick(.3)
 check(boardModel.Parent==workspace and math.abs(boardModel.frame.Y+2.34)<.001,"Deck alignment")
 check(#wake==2 and wake[1].Enabled and #panels==22,"Board reallocated or wake missing")
 for _,part in panels do
  check(part.Anchored and not part.CanTouch and not part.CanCollide and not part.CanQuery,"Ride collision proxy")
 end
 check(offset(r15 and "LeftHip" or "Left Hip").Position.Z<-.3,"Lost front stance")
 check(offset(r15 and "Root" or "RootJoint").Position.Y>.75,"Feet buried in deck")
 for _,n in {V.new(0,1,0),V.new(0,1,.3).Unit,V.new(-.31,1,.12).Unit} do
  sample={Position=V.new(0,-2.8,0),Normal=n}
  tick(.05)
  check(math.abs(boardModel.frame.Y+2.14)<.001,"Ground sample ignored")
  check(boardModel.frame.UpVector:Dot(n)>.999,"Deck not aligned with slope")
  for _,part in panels do
   local world=boardModel.frame*part.CFrame
   local clearance=(world.Position-sample.Position):Dot(n)
   local half=part.Size*.5
   local support=half.X*math.abs(world.RightVector:Dot(n))+half.Y*math.abs(world.UpVector:Dot(n))+half.Z*math.abs(world.LookVector:Dot(n))
   check(clearance-support>.30,"Board panel below decorative paving: "..part.Name)
  end
 end
 check(offset(r15 and "LeftHip" or "Left Hip").Y<0 and offset(r15 and "RightHip" or "Right Hip").Y>0,"Boot heights ignored slope")
 sample=nil
 gui.ReducedMotionEnabled=true
 tick(.1)
 check(not wake[1].Enabled and wake[2].cleared,"Reduced motion retained trail")
 attrs.EchoBoardRiding=false
 gui.ReducedMotionEnabled=false
 root.AssemblyLinearVelocity=V.zero
 tick(.1)
 check(boardModel.removed,"Dismount left board behind")
 neutral()
 attrs.SustainedActive=true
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
print("PASS "..checks.." player pose checks at 30/60/120 Hz, simulated R6/R15 joint signals and real CFrame math")
