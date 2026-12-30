-- Real CFrame sampling for all procedural rigs. Synthetic parts, health and
-- server timestamps only. Actual mesh clearance runs in boss_pose.py.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local shared="src/ReplicatedStorage/Shared/"
local motion=luau.load(fs.readFile(shared.."BossPose.luau"),{environment=rb})()
local patterns=luau.load(fs.readFile(shared.."BossPatterns.luau"))()
local V,C=rb.Vector3.new,rb.CFrame
local frame=C.new(9,5,-4)*C.Angles(0,.4,0)
local function near(a,b)
 return (a.Position-b.Position).Magnitude<.0001
  and (a.RightVector-b.RightVector).Magnitude<.0001 and (a.UpVector-b.UpVector).Magnitude<.0001
end
local function rig(id)
 local parts={}
 for _,name in {"Body","Arm","StageLeft","StageRight","Boot"} do
  parts[name]={Name=name,CFrame=C.identity,IsA=function()return true end,Parent=true}
 end
 local model={Parent=true,GetDescendants=function()
  return {parts.Body,parts.Arm,parts.StageLeft,parts.StageRight,parts.Boot}
 end}
 local n=0
 local animator=motion.new(model,id,V(0,0,0),2.8,function(batch,frames)
  n+=1
  for i,part in batch do part.CFrame=frames[i] end
 end)
 return animator,parts,function()return n end
end
local exits,stances={},{}
local tells=0
for _,id in {"metronome","aurelia","golem","typhon","ignis","leviathan","conductor"} do
 local actor,p,writes=rig(id)
 local cues={}
 local function step(state,t,start,cast,reduced,condition)
  return actor:Step(frame,state,t,.033,reduced,start,cast,condition)
 end
 step("Idle",5.78,5)
 local arm,body,healthy=p.Arm.CFrame,p.Body.CFrame,p.StageLeft.CFrame
 for _,other in stances do assert(not near(body,other),"Indistinguishable guard "..id) end
 table.insert(stances,body)
 step("Idle",5.78,5,nil,false,{healthFraction=.1})
 local tired=p.StageLeft.CFrame
 assert(not near(healthy,tired) and not near(body,p.Body.CFrame),"Missing exertion "..id)
 local function hit(side,age)
  local direction=frame:VectorToWorldSpace(V(side,0,-1).Unit)
  step("Idle",5.78,5,nil,false,{healthFraction=.1,hitAt=5.78-age,direction=direction})
  local server={posture=motion.Posture(id,frame,5.78,"Idle",2.8,.1,5.78-age,direction)}
  assert(near(p.Body.CFrame,frame*motion.Pose(id,"body",5.78,"Idle",.78,2.8,false,server)),"Reaction lost contact alignment")
  assert(near(p.Boot.CFrame,frame),"Stagger lifted planted feet")
  return p.StageLeft.CFrame
 end
 assert(not near(hit(-8,.065),hit(8,.065)),"Symmetric response "..id)
 assert(near(tired,hit(8,.31)) and near(tired,hit(8,-.1)),"Stale or premature reply")
 for _,turn in {1,2,5} do
  local style=patterns.Build(id,turn,0,10,38,4).style
  local cast={style=style,startAt=10,attackAt=12,serial=5,impactSerial=4}
  step("Windup",10.2,10,cast,true)
  local l,r=p.StageLeft.CFrame,p.StageRight.CFrame
  assert(not near(l,frame) and not near(r,frame),"Missing quiet tell "..style)
  for _,old in cues do
   assert(not near(l,old[1]) or not near(r,old[2]),"Duplicate quiet tell "..style)
  end
  table.insert(cues,{l,r})
  local initial=writes()
  for i=1,30 do
   step("Windup",10.2+i*.05,10,cast,true,{healthFraction=.05})
  end
  assert(writes()==initial and near(p.Arm.CFrame,frame) and near(p.Body.CFrame,frame),"Quiet motion or extra writes")
  assert(near(l,frame*motion.Pose(id,"mantleL",11.4,"Windup",1.4,2.8,true,cast)),"Quiet late join")
  step("Recovery",11.73,11.73,cast,true)
  assert(near(frame,p.StageLeft.CFrame),"Cancelled tell survived")
  step("Windup",11.73,11,cast,true)
  assert(near(frame,p.StageLeft.CFrame),"Stale cast revived on stream-in")
  step("Windup",11.7,10,cast,false)
  local held=p.StageLeft.CFrame
  step("Windup",11.7,10,cast,false,{healthFraction=.1,hitAt=11.65,direction=V(7,0,3).Unit})
  assert(near(held,p.StageLeft.CFrame),"Hit stole warning")
  assert(near(held,frame*motion.Pose(id,"mantleL",11.7,"Windup",1.7,2.8,false,cast)),"Full tell drift")
  tells+=1
 end
 local standing=p.Body.CFrame
 step("Defeated",12,12)
 assert(near(p.Body.CFrame,standing),"Defeat snapped to rest")
 step("Defeated",12.12,12)
 local falling=p.Body.CFrame
 assert(not near(falling,standing),"Missing fall")
 step("Defeated",12.29,12)
 assert(not near(falling,p.Body.CFrame),"Fall only advanced once")
 assert(near(frame,p.Boot.CFrame),"Defeat lifted the planted foot")
 for _,other in exits do assert(not near(other,p.Body.CFrame),"Duplicate defeat") end
 table.insert(exits,p.Body.CFrame)
 local count=writes()
 step("Defeated",12.32,12)
 local _,finished=step("Defeated",12.48,12)
 assert(finished and writes()==count,"Hidden pose updates")
 step("Idle",13,13,nil,true)
 assert(near(frame,p.Body.CFrame) and p.Body.LocalTransparencyModifier==0,"Respawn retained defeat")
 actor:Destroy()
end
assert(tells==21 and #exits==7)
print("PASS 21 full and still tells, neutral hit anatomy, fatigue, side response, 7 guards and 7 distinct defeat settlements")
