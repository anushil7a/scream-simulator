"""Execute actual animation scripts with mocked events/rigs; no Animator/physics evidence."""
from pathlib import Path
import subprocess
import sys
import tempfile

root=Path(__file__).resolve().parents[1]
setup=r'''
local checks=0
local function check(ok,message)assert(ok,message);checks+=1 end
local events={}
local function event()
 local e={links={}}
 function e:Connect(fn)
  local c={Connected=true,fn=fn};function c:Disconnect()self.Connected=false end
  table.insert(self.links,c);return c
 end
 function e:Fire(...)
  for _,c in ipairs(table.clone(self.links)) do if c.Connected then c.fn(...) end end
 end
 function e:Count()local count=0;for _,c in ipairs(self.links)do if c.Connected then count+=1 end end;return count end
 table.insert(events,e);return e
end
local queue={}
local task={spawn=function(fn,...)table.insert(queue,{fn=fn,args=table.pack(...)})end}
local function drain()
 local pending=queue;queue={};for _,item in ipairs(pending)do item.fn(table.unpack(item.args,1,item.args.n))end
end
local function character()
 local c={Parent=true,DescendantAdded=event(),children={Humanoid={},HumanoidRootPart={}}}
 function c:WaitForChild(name)return self.children[name] end
 function c:GetDescendants()return {} end
 return c
end
local function player()
 return {CharacterAdded=event(),CharacterRemoving=event(),Character=character()}
end
local initial=player()
local players={PlayerAdded=event(),PlayerRemoving=event(),GetPlayers=function()return {initial}end}
local run={PreAnimation=event(),PreSimulation=event()}
local script={Destroying=event()}
local collection={added=event(),removed=event(),models={}}
function collection:GetInstanceAddedSignal()return self.added end
function collection:GetInstanceRemovedSignal()return self.removed end
function collection:GetTagged()return self.models end
local effect={OnClientEvent=event()}
local shared={WaitForChild=function(_,name)return name=="Effect" and effect or name end}
function players:GetPlayerByUserId(id)if id==7 then return initial end end
local services={Players=players,RunService=run,CollectionService=collection,ReplicatedStorage={WaitForChild=function()return shared end}}
local game={GetService=function(_,name)return services[name] end}
local require=function(name)
 if name=='TrainingRules' then return {Windup=1.1} end
 assert(name=='Config');return {}
end
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local CFrame={identity='identity'}
local workspace={GetServerTimeNow=function()return 100 end}
local Enum={Material={Air='Air'},HumanoidStateType={Running='Running',Freefall='Freefall'}}
'''
player_checks=r'''
drain()
check(rigs[initial]~=nil and initial.Character.DescendantAdded:Count()==1,'Initial rig not watched')
local current=rigs[initial]
local function direction(yaw)return {X=-math.sin(yaw),Y=0,Z=-math.cos(yaw)}end
local function face(rootYaw,time)
 current.root.CFrame={LookVector=direction(rootYaw)}
 return facingOffset(current,time or 100,1/60)
end
local function pulse(mode,yaw,id)
 effect.OnClientEvent:Fire(mode,nil,id or 7,nil,direction(yaw),30)
end
-- The new joint can arrive a frame before its endpoint. A cached old binding
-- must not block it after removal, or route offsets to the unconnected copy.
for _,kind in {'Motor6D','AnimationConstraint'} do
 for side=0,1 do
  local root=current.root
  local name=kind=='Motor6D' and 'RootJoint' or 'Root'
  local key=(kind=='Motor6D' and 'Part' or 'Attachment')..side
  local old={Name=name,Parent=true,IsA=function(_,class)return class==kind end,
   Part0=root,Part1={},Attachment0={Parent=root},Attachment1={Parent=true}}
  local endpoint=old[key]
  local replacement=table.clone(old)
  replacement[key]=nil
  initial.Character.DescendantAdded:Fire(old)
  initial.Character.DescendantAdded:Fire(replacement)
  check(rootForPose(current)==old,"Pending replacement displaced connected root")
  old[key]=nil
  check(not rootForPose(current),"Detached root accepted")
  old.Parent=nil
  replacement[key]=endpoint
  check(rootForPose(current)==replacement,"Late root endpoint ignored")
  replacement.Parent=nil
  check(not rootForPose(current),"Removed root retained")
 end
end
players.LocalPlayer=initial
function initial:GetAttribute()return nil end
local proxy={root={Position={Y=8}},humanoid={state='Running',GetState=function(self)return self.state end}}
local observer={GetAttribute=function(self)return self.flight end}
local function travel(t,who,speed,vy)
 return remoteStride(proxy,who or observer,speed or 16,vy or 0,t)
end
for _,state in {'Running','Freefall'} do
 proxy.humanoid.state=state
 resetTravel(proxy)
 check(not travel(0) and not travel(.05) and not travel(.1),"Single apex triggered remote stride")
 check(travel(.16),"Lost remote stride without floor")
 check(not travel(.18,initial),"Local floor bypass")
 check(not travel(.2) and not travel(.25) and not travel(.3) and travel(.36),"Local reset failed")
 check(not travel(.38,nil,16,8) and not travel(.39),"Vertical movement retained stride")
 check(not travel(.44) and not travel(.49) and travel(.55),"Level recovery failed")
 proxy.root.Position.Y+=.5
 check(not travel(.56),"Height change ignored")
 check(not travel(.61) and not travel(.66) and travel(.72),"Step recovery failed")
 check(not travel(.92),"Stale travel reused")
 observer.flight=true
 check(not travel(.96) and not proxy.travelSince,"Flight incorrectly grounded")
 observer.flight=false
 check(not travel(1,nil,0) and not proxy.travelSince,"Idle motion accepted")
end
for _,state in {"Jumping","Swimming","Climbing","Seated"} do
 proxy.humanoid.state=state
 check(not travel(2) and not proxy.travelSince,"Ineligible pose grounded")
end
for _,waist in {true,false} do
 for _,sign in {-1,1} do
  local yaw=sign*math.pi/2
  local pelvis,twist,hips=strideTurn(yaw,16,true,waist)
  check(math.abs(pelvis+twist-yaw)<.001,"Stride redirected the torso")
  check(math.abs(pelvis+hips)<.4,"Hip compensation missed travel")
  check(waist or twist==0,"R6 needs no waist")
  local _,half,partial=strideTurn(yaw,6,true,waist)
  check(math.abs(partial-hips/2)<.001 and math.abs(half-twist/2)<.001,"Walking blend lost")
  for _,args in {{0,true},{2,true},{25,false}} do
   local root,w,h=strideTurn(yaw,args[1],args[2],waist)
   check(root==yaw and w==0 and h==0,"Stationary or airborne hip twist")
  end
  local _,across,turn=strideTurn(sign*(math.pi-.0001),25,true,waist)
  check(math.abs(turn)+math.abs(across)<.001,"Backwards turn snapped")
 end
end
pulse("TestBeam",1,999)
check(not face(0),"Unknown player animated local rig")
effect.OnClientEvent:Fire("SustainedBeamEnd",nil,7)
for _,mode in {"TestBeam","SustainedBeam"} do
 pulse(mode,-math.pi+.02)
 check(math.abs(face(math.pi-.02))<.03,"Heading crossed the long arc")
 pulse(mode,0)
 for i=1,24 do face(math.pi/2)end
 check(math.abs(face(-math.pi/2)-math.pi/2)<.01,"Strafe reversal redirected the cast")
 effect.OnClientEvent:Fire(mode=="TestBeam" and "SustainedBeamEnd" or "TestBeamEnd",nil,7)
 check(current.beamUntil==100.5,"Unrelated end canceled pose")
 effect.OnClientEvent:Fire(mode.."End",nil,7)
 check(not current.beamUntil,"Matching end ignored")
 for i=1,24 do face(i*.35)end
 check(not current.beamYaw and not current.relativeYaw,"Turning retained released pose")
end
pulse("SustainedBeam",1)
face(0)
for i=1,24 do face(0,100.51)end
check(not current.beamYaw,"Missing end retained facing")
-- Server appends the sequence to pulses and sends it as argument four
-- of ends. Older events must never rotate or cancel a newer pose.
local function tracked(kind,id,yaw,length)
 effect.OnClientEvent:Fire(kind,nil,7,nil,direction(yaw),length or 30,1,nil,10,id)
end
local function stop(kind,id) effect.OnClientEvent:Fire(kind.."End",nil,7,id) end
for _,mode in {"TestBeam","SustainedBeam"} do
 tracked(mode,1,.15)
 check(current.beamMode==mode and current.beamUntil==100.5,"Independent mode sequence lost")
 tracked(mode,2,.9)
 effect.OnClientEvent:Fire(mode,nil,7,nil,direction(-.45),30,1,nil,10,99,{},true)
 effect.OnClientEvent:Fire(mode.."End",nil,7,99,nil,true)
 check(current.beamUntil==100.5 and math.abs(current.beamYaw-.9)<.001,"Rejoin inherited old pose packet")
 stop(mode,1)
 check(current.beamUntil==100.5,"Stale stop canceled current pose")
 tracked(mode,1,-.8)
 check(math.abs(current.beamYaw-.9)<.001,"Stale pulse redirected current pose")
 tracked(mode,1,0,0)
 check(current.beamUntil==100.5,"Stale short segment ended current pose")
 tracked(mode,2,.4)
 check(math.abs(current.beamYaw-.4)<.001,"Current steering ignored")
 stop(mode,2)
 tracked(mode,2,-.6)
 check(not current.beamUntil,"Stopped cast revived the pose")
 tracked(mode,3,.65)
 check(current.beamUntil==100.5,"Next cast blocked by stale stop")
 stop(mode,3)
 clearFacing(current)
end
local attrs={}
function initial.Character:SetAttribute(name,value)attrs[name]=value end
local knocked=0
function initial:GetAttribute(name)return name=='KnockdownEnds' and knocked or 0 end
for _,condition in ipairs({'PlatformStand','Sit','seatPart','dead','knocked','missingRoot','missingHumanoid'}) do
 current.root.Parent=true;current.humanoid.Parent=true
 current.humanoid.Health=100;current.humanoid.Sit=false;current.humanoid.SeatPart=nil;current.humanoid.PlatformStand=false;knocked=0
 if condition=='missingRoot' then current.root.Parent=nil
 elseif condition=='missingHumanoid' then current.humanoid.Parent=nil
 elseif condition=='seatPart' then current.humanoid.SeatPart={}
 elseif condition=='dead' then current.humanoid.Health=0
 elseif condition=='knocked' then knocked=101
 else current.humanoid[condition]=true end
 tracked("SustainedBeam",4,1)
 check(current.beamUntil==100.5,"Missing pre-interrupt pose")
 current.charge=1;current.blend=1;current.airborne=true;current.landing=99
 run.PreAnimation:Fire();run.PreSimulation:Fire(.016)
 check(not current.beamYaw,"Interrupted pose survived "..condition)
 check(current.charge==0 and current.blend==0,'Combat/locomotion pose survived '..condition)
 check(attrs.RollAnimationProgress==-1 and attrs.SprintAnimationBlend==0,'Stale visual indicators survived '..condition)
 check(not current.airborne and current.landing==0,'Stale landing survived '..condition)
end

local clock=workspace.GetServerTimeNow
local time=100
workspace.GetServerTimeNow=function()return time end
tracked("TestBeam",5,.6)
time=104.25
tracked("TestBeam",5,.8)
check(current.beamUntil==104.5,"Pulse extended the server pose lease")
clearFacing(current)
time=105
tracked("TestBeam",5,.9)
check(not current.beamUntil,"Expired pose restarted without a new sequence")
tracked("TestBeam",6,.3)
local first=initial.Character
initial.CharacterRemoving:Fire(first)
initial.Character=character()
initial.CharacterAdded:Fire(initial.Character)
current=rigs[initial]
tracked("TestBeam",6,.8)
check(not current.beamUntil,"Previous life animated the replacement body")
effect.OnClientEvent:Fire("TestBeam",nil,7,nil,direction(.9),30,1,nil,10,8,initial,true,first)
check(not current.beamUntil,"Late first packet animated the replacement body")
effect.OnClientEvent:Fire("TestBeam",nil,7,nil,direction(.4),30,1,nil,10,7,initial,true,initial.Character)
check(current.beamUntil==105.5,"Respawn blocked a fresh pose")
workspace.GetServerTimeNow=clock
players.PlayerAdded:Fire(initial)
check(initial.CharacterAdded:Count()==1,'Duplicate player observer')
local joint={Parent=true,Transform=3}
rigs[initial].offsets[joint]={Inverse=function()return 2 end}
players.PlayerRemoving:Fire(initial)
check(rigs[initial]==nil and watchers[initial]==nil,'Removed player retained rig/watcher')
check(initial.CharacterAdded:Count()==0 and initial.CharacterRemoving:Count()==0,'Removed player retained character listeners')
check(initial.Character.DescendantAdded:Count()==0 and joint.Transform==6,'Rig cleanup failed to disconnect/undo additive offset')
local late=player();players.PlayerAdded:Fire(late);players.PlayerRemoving:Fire(late);drain()
check(rigs[late]==nil,'Pending initial registration recreated departed player')
local live=player();players.PlayerAdded:Fire(live);drain()
local old=live.Character;live.Character=character();live.CharacterRemoving:Fire(old);live.CharacterAdded:Fire(live.Character)
check(rigs[live].character==live.Character and old.DescendantAdded:Count()==0,'Respawn retained old rig')
local delayed=player();players.PlayerAdded:Fire(delayed)
script.Destroying:Fire();drain()
check(next(rigs)==nil and next(watchers)==nil,'Script teardown retained rigs/watchers')
check(effect.OnClientEvent:Count()==0,'Effect subscriber survived teardown')
check(run.PreAnimation:Count()==0 and run.PreSimulation:Count()==0,'Script teardown retained frame hooks')
check(players.PlayerAdded:Count()==0 and players.PlayerRemoving:Count()==0,'Script teardown retained player hooks')
check(live.CharacterAdded:Count()==0 and live.Character.DescendantAdded:Count()==0,'Script teardown retained character hooks')
'''
resident_checks=r'''
local function resident()
 return {IsDescendantOf=function()return true end,GetAttribute=function(self,name)if name=='ResidentActive' then return self.active end;return name=='DisplayName' and 'Resident' or nil end}
end
local m=resident();collection.added:Fire(m)
check(rigs[m]~=nil,'Resident not registered')
local limb={Parent=true,Transform='pose'};local neck={Parent=true,Transform='pose'}
local piece={Transparency=0}
local ball={GetChildren=function()return {piece} end,Destroy=function(self)self.destroyed=true end}
rigs[m].joints={limb};rigs[m].neck=neck;rigs[m].practiceBall=ball
workspace.CurrentCamera={};m.active=false;rigs[m].blend=1
run.PreSimulation:Fire(.1)
check(rigs[m].suspended and rigs[m].blend==0,'Recovering resident animation was not suspended')
check(limb.Transform=='identity' and neck.Transform=='identity' and piece.Transparency==1,'Recovery retained pose or practice prop')
run.PreSimulation:Fire(.1)
check(not ball.destroyed and rigs[m]~=nil,'Suspension destroyed reusable resident visuals')


-- Actual frame callback, with partial/out-of-workspace mocked streaming states.
m.active=true
function m:FindFirstChild()return nil end
function m:FindFirstChildOfClass()return nil end
for _,inWorld in ipairs({true,false}) do
 function m:IsDescendantOf()return inWorld end
 rigs[m].suspended=false;rigs[m].blend=1;piece.Transparency=0;limb.Transform='pose'
 run.PreSimulation:Fire(.1)
 check(rigs[m].suspended and piece.Transparency==1 and limb.Transform=='identity','Unavailable rig retained detached animation/prop')
 check(not ball.destroyed and rigs[m]~=nil,'Streaming suspension discarded reusable rig')
end

collection.removed:Fire(m)
check(rigs[m]==nil and ball.destroyed,'Streamed-out resident retained visual')
check(limb.Transform=='identity' and neck.Transform=='identity','Resident cleanup retained pose')
-- Run the actual frame loop on complete rigs before the subscription teardown checks.
local clockReads=0
local serverTime=100
function workspace:GetServerTimeNow()clockReads+=1;return serverTime end
CFrame.Angles=function(x,y,z)return {x=x,y=y,z=z}end
local frameMT={__mul=function(_,b)return b end}
CFrame.new=function()return setmetatable({},frameMT)end
Vector3.new=function(x,y,z)return {X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)}end
local vectorMT={__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end}
local function joint()
 local function pose()
  return {writes=0,Lerp=function(self,target)
   local nextPose=pose();nextPose.writes=self.writes+1;nextPose.x=target.x;nextPose.y=target.y;nextPose.z=target.z
   return nextPose
  end}
 end
 return {Parent=true,Transform=pose()}
end
local function complete(distance,attributes)
 local m=resident();m.reads={}
 function m:GetAttribute(key)
  self.reads[key]=(self.reads[key] or 0)+1
  return attributes[key]
 end
 local position=setmetatable(Vector3.new(distance,0,0),vectorMT)
 local root={Position=position,AssemblyLinearVelocity=Vector3.new(0,0,0)}
 local torso={children={}}
 for _,name in ipairs({'RootJoint','Neck',table.unpack(jointNames)})do torso.children[name]=joint()end
 function torso:FindFirstChild(name)return self.children[name]end
 local human={Health=100,FloorMaterial='Solid'}
 function m:FindFirstChild(name)return name=='Torso' and torso or root end
 function m:FindFirstChildOfClass()return human end
 collection.added:Fire(m);m.reads={}
 return m,torso.children,human
end
workspace.CurrentCamera={CFrame={Position=Vector3.new(0,0,0)}}
local garden,gardenJoints=complete(10,{Role='Gardener',Working=true,WorkStarted=98})
local crowd,crowdJoints=complete(20,{Applauding=true})
local reader,readerJoints,readerHuman=complete(125,{Reading=true})
readerHuman.SeatPart={}
local distant,distantJoints=complete(190,{})
run.PreSimulation:Fire(.025)
check(gardenJoints['Right Shoulder'].Transform.x==1.54-math.sin(160)*.04,'Gardener lost work pose')
check(crowdJoints['Left Shoulder'].Transform.x==1.15 and crowdJoints['Right Shoulder'].Transform.z<0,
 'Applause changed')
check(readerJoints.Neck.Transform.writes==0 and distantJoints.Neck.Transform.writes==0,'Distance update ran too early')
check(garden.reads.Working==1 and crowd.reads.Applauding==1 and crowd.reads.Gesturing==1,
 'Pose flags read more than once per resident update')
check(clockReads==1,'Multiple clock samples in one frame')
run.PreSimulation:Fire(.025)
check(readerJoints.Neck.Transform.x==-.22 and readerJoints['Left Shoulder'].Transform.x==1.15,
 'Reading did not update at the middle distance cadence')
check(reader.reads.Reading==1 and distantJoints.Neck.Transform.writes==0,'Reading or distant cadence changed')
collection.removed:Fire(garden);collection.removed:Fire(crowd);collection.removed:Fire(reader)
local previousReads=clockReads
run.PreSimulation:Fire(.02)
check(clockReads==previousReads,'Idle frame sampled the clock')
run.PreSimulation:Fire(.14)
check(distantJoints.Neck.Transform.writes==1 and clockReads==previousReads+1,'Distant update missed its cadence')
collection.removed:Fire(distant)

local trainers={}
for _,tier in ipairs({'rookie','brawler','elite'}) do
 local attributes={Role='Fighter',TrainingTier=tier,ResidentActive=true}
 local model,joints,human=complete(13,attributes)
 trainers[tier]={attributes=attributes,model=model,joints=joints,human=human}
end
local function trainerPhase(time)
 serverTime=time
 run.PreSimulation:Fire(.05)
end
local function shoulder(tier,side)
 return trainers[tier].joints[side..' Shoulder'].Transform
end
trainerPhase(100)
local guard=shoulder('rookie','Right').x
for _,trainer in pairs(trainers) do trainer.attributes.TrainingWindupEnds=101.1 end
trainerPhase(100.35)
local early=shoulder('rookie','Right').x
trainerPhase(100.9)
check(early>guard and shoulder('rookie','Right').x>early,
 'Trainer body did not telegraph the committed strike')
check(shoulder('rookie','Right').x>shoulder('rookie','Left').x+.3
 and shoulder('elite','Right').x==shoulder('elite','Left').x and shoulder('elite','Right').x>1.6
 and shoulder('brawler','Right').z>0 and shoulder('rookie','Right').z<0, 'Trainer windups lost their tier silhouettes')
local loadedYaw=trainers.brawler.joints.RootJoint.Transform.y
for _,trainer in pairs(trainers) do
 trainer.attributes.TrainingWindupEnds=nil
 trainer.attributes.TrainingReleaseAt=101.1
end
trainerPhase(101.2)
check(shoulder('rookie','Right').x>1.35 and shoulder('elite','Right').x<1.2
 and loadedYaw<-.3 and trainers.brawler.joints.RootJoint.Transform.y>.2, 'Resolved release did not move all three trainers distinctly')
trainerPhase(101.55)
check(shoulder('rookie','Right').x==guard,'Old release did not settle back into guard')
trainers.rookie.attributes.TrainingWindupEnds=105.1
trainerPhase(104.9)
trainers.rookie.attributes.TrainingWindupEnds=nil
trainerPhase(105.2)
check(shoulder('rookie','Right').x==guard,'Cancelled windup played a late release')
trainers.elite.attributes.ResidentActive=false
trainerPhase(105.25)
check(trainers.elite.joints['Right Shoulder'].Transform=='identity','Inactive trainer retained an animation pose')
for _,trainer in pairs(trainers) do collection.removed:Fire(trainer.model) end

collection.added:Fire(m);local second=rigs[m]
collection.added:Fire(m);check(rigs[m]==second,'Duplicate tag replaced resident state')
script.Destroying:Fire()
check(next(rigs)==nil and collection.added:Count()==0 and collection.removed:Count()==0,'Resident teardown retained subscriptions')
check(run.PreSimulation:Count()==0,'Resident teardown retained frame hook')
register(resident());check(next(rigs)==nil,'Late registration revived destroyed animator')
'''
for name,checks in [('RunAnimation.client.luau',player_checks),('Residents.client.luau',resident_checks)]:
    source=(root/'src/StarterPlayer/StarterPlayerScripts'/name).read_text()
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.animation_',dir=root/'tests',delete=False) as file:
        path=Path(file.name)
        file.write(setup+source+checks+f'\nprint("PASS "..checks.." {name} mocked lifecycle checks")\n')
    try:
        subprocess.run(['luau',str(path)],cwd=root,check=True)
        if name=='RunAnimation.client.luau' and '--negative-controls' in sys.argv:
            for before,after,message in (
                ('if rootLink(item,root) then','if true then','Pending replacement displaced connected root'),
                ('if joint then return joint end','if cached then return cached end','Detached root accepted'),
                ('joint=rootLink(cached and joints[cached.Name],root)', 'if cached then return nil end; joint=rootLink(cached and joints[cached.Name],root)', 'Late root endpoint ignored'),
                ('player==Players.LocalPlayer or speed<3','speed<3','Local floor bypass'),
                ('now-rig.travelSince>=.14','now-rig.travelSince>=1','Lost remote stride without floor'),
                ('math.abs(vertical)>2','false','Vertical movement retained stride'),
                ('math.abs(y-rig.travelY)>.18','false','Height change ignored'),
                ('yaw-waist,waist','yaw,waist','Stride redirected the torso'),
                ('-side*math.rad','side*math.rad','Hip compensation missed travel'),
                ('grounded and math.sin(yaw)','math.sin(yaw)','Stationary or airborne hip twist'),
                ('rig.displayYaw-rootYaw','rig.displayYaw-math.abs(rootYaw)','Strafe reversal redirected'),
                ('now>=rig.beamUntil','false','Missing end retained facing'),
                ('(rig.relativeYaw or 0)*math.exp(-22*dt)','rig.relativeYaw or 0','Turning retained released pose'),
                ('if rig.beamMode and kind==rig.beamMode.."End" then','if rig.beamMode then','Unrelated end canceled'),
                ('sequence<cast.id or sequence==cast.id','false or sequence==cast.id','Stale stop canceled current pose'),
                ('if ended then cast.closed=true end','', 'Stopped cast revived the pose'),
                ('cast and cast.deadline or math.huge','math.huge','Pulse extended the server pose lease'),
                ('if now>=cast.deadline then return end','','Expired pose restarted without a new sequence'),
                ('if links.TestBeam then links.TestBeam.closed=true end','','Previous life animated the replacement body'),
                ('not castCharacter or castCharacter~=player.Character','not castCharacter','Late first packet animated the replacement body'),
            ):
                assert source.count(before)==1
                path.write_text(setup+source.replace(before,after)+checks,encoding='utf8')
                result=subprocess.run(['luau',str(path)],capture_output=True,text=True)
                assert result.returncode and message in result.stderr,result.stderr
                print('PASS negative control:',message)
        if name=='Residents.client.luau' and '--negative-controls' in sys.argv:
            for before, after, message in (
                ('if workRequested then', 'if model:GetAttribute("Working") then',
                 'Pose flags read more than once per resident update'),
                ('now=now or workspace:GetServerTimeNow()', 'now=workspace:GetServerTimeNow()',
                 'Multiple clock samples in one frame'),
                ('return poses.guard,poses.windup,ease(1-(windupEnds-now)/TrainingRules.Windup)',
                 'return poses.guard,poses.guard,0', 'Trainer body did not telegraph the committed strike'),
                ('if age<.38 then return poses.release,poses.guard,ease((age-.09)/.29) end',
                 'if age<.38 then return poses.guard,poses.guard,0 end', 'Resolved release did not move all three trainers distinctly'),
            ):
                assert source.count(before)==1, before
                path.write_text(setup+source.replace(before,after)+checks,encoding='utf-8')
                result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
                assert result.returncode and message in result.stderr, result.stderr
                print('PASS negative control:',message)

    finally:
        path.unlink()
