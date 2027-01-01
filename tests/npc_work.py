"""Actual NPC work, accessories and server heartbeat with mocked engine objects."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'src/ServerScriptService/World.luau').read_text()
start = source.index('                            local workVersion=')
end = source.index('                            bot.working=false;', start)
setup = '''
local now=0
local os={clock=function() return now end}
local bot,model,interrupt
local repairs=0
local task={wait=function(dt) now+=dt; if interrupt then interrupt() end end}
local World={FinishMaintenance=function() repairs+=1 end}
local station={maintenanceModel={}}
local rng={NextNumber=function() return 5 end}
local role='Sanitation'
local function work()
'''
checks = '''
end
local checks=0
local function check(value,message) assert(value,message);checks+=1 end
local function reset()
 now=0;repairs=0;interrupt=nil;model={Parent=true}
 bot={alive=true,working=true,pathVersion=1}
end
reset();work()
check(repairs==1 and now>=5,'Uninterrupted repair must complete')
for _,case in ipairs({'stopped','new route','removed','KO','conversation','reaction'}) do
 reset()
 interrupt=function()
  if case=='stopped' then bot.working=false
  elseif case=='new route' then bot.pathVersion+=1
  elseif case=='removed' then model.Parent=nil
  elseif case=='KO' then bot.alive=false
  elseif case=='conversation' then bot.socialUntil=10
  else bot.reactionUntil=10 end
 end
 work()
 check(now<.3,'Interrupted routine kept waiting: '..case)
 check(repairs==0,'Interrupted routine repaired: '..case)
end
-- Cancellation on the final wake must not receive completion credit.
for _,case in ipairs({'stopped','new route','removed','conversation','reaction'}) do
 reset()
 interrupt=function()
  if now>=5 then
   if case=='stopped' then bot.working=false
   elseif case=='new route' then bot.pathVersion+=1
   elseif case=='removed' then model.Parent=nil
   elseif case=='conversation' then bot.socialUntil=10
   else bot.reactionUntil=10 end
  end
 end
 work();check(repairs==0,'Final-wake cancellation repaired: '..case)
end
print('PASS '..checks..' actual NPC work checks with mocked time/activity')
'''
# Run the actual Gardener accessory branches through the shared weld constructor.
hat_start = source.index('    if role=="Gardener" and job then')
hat_end = source.index('    elseif outfit == 1 then', hat_start)
can_start = source.index('    elseif role=="Gardener" then', hat_end)
can_end = source.index('    elseif role=="Artist" then', can_start)
rig_start = source.index('local function rigPart(')
rig_end = source.index('-- Authored workers only:', rig_start)
tools_start = source.index('    local jobTool,water')
tools_end = source.index('    if role=="Soccer"', tools_start)
sanitation_start = source.index('    elseif role=="Sanitation" then', tools_end)
sanitation_end = source.index('    elseif role=="BeachWorker" then', sanitation_start)
geometry = r'''
local vector={}
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector) end}
function vector:__add(b)return Vector3.new(self.X+b.X,self.Y+b.Y,self.Z+b.Z)end
function vector:__sub(b)return Vector3.new(self.X-b.X,self.Y-b.Y,self.Z-b.Z)end
function vector:__div(k)return Vector3.new(self.X/k,self.Y/k,self.Z/k)end
function vector:__index(key)
 if key=="Magnitude" then return math.sqrt(self.X^2+self.Y^2+self.Z^2) end
end
local frame={__mul=function(a,b)return a end}
frame.__index={ToObjectSpace=function(_,b)return b end}
local function cf(...)return setmetatable({...},frame)end
local CFrame={new=cf,Angles=cf,lookAt=cf}
local Color3={fromRGB=function(...)return {...}end}
local seq={new=function(...)return {...}end}
local NumberRange,NumberSequence,ColorSequence=seq,seq,seq
local enum=setmetatable({},{__index=function(_,key)return key end})
local Enum={Material=enum,PartType=enum,NormalId=enum}
local nodes={}
local Instance={new=function(class)
 local node={ClassName=class}
 table.insert(nodes,node)
 return node
end}
local model,job,role={},{},"Gardener"
local head,torso,ra={CFrame=cf()},{CFrame=cf()},{CFrame=cf()}
local jobTool,water
'''
geometry += source[rig_start:rig_end]
geometry += source[hat_start:hat_end] + '\nend\n'
geometry += source[can_start:can_end].replace('elseif','if',1) + '\nend\n'
geometry += r'''
local parts,welds={},{}
for _,node in ipairs(nodes) do
 if node.ClassName=="Part" then
  assert(node.Parent==model and node.Massless and node.CollisionGroup=="Residents"
   and not node.CanCollide and not node.CanTouch and not node.CanQuery,"Gardener accessory affects gameplay physics")
  parts[node.Name]=node
 elseif node.ClassName=="WeldConstraint" then
  assert(node.Part1==node.Parent)
  welds[node.Part1.Name]=node.Part0
 end
end
assert(parts.GardenHatBrim.Size.Y>parts.GardenHatCrown.Size.Y and parts.GardenHatBrim.Shape=="Cylinder")
for _,name in ipairs({"GardenHatBrim","GardenHatCrown","GardenHatBand"}) do assert(welds[name]==head) end
for _,name in ipairs({"GardenApron","GardenApronTie","GardenApronBackStrap"}) do assert(welds[name]==torso) end
for _,name in ipairs({"WateringCan","CanRim","CanFoot","CanSpout","CanRose","CanHandleTop","CanHandleBack","CanHandleBottom"}) do
 assert(welds[name]==ra,"Can geometry does not move with the right hand")
end
assert(parts.CanRose.Size.Y>parts.CanSpout.Size.Y and parts.CanSpout.Size.X>.6,"Can no longer has a distinguishable spout")
assert(water.Name=="WaterDrops" and not water.Enabled and water.Rate==12 and water.EmissionDirection=="Front"
 and water.Parent.Parent==jobTool and jobTool==parts.WateringCan,"Gardener emitter changed")
local outletFrame=water.Parent.CFrame
assert(outletFrame[1].Z==-1.37 and outletFrame[2].Y<outletFrame[1].Y
 and outletFrame[2].Z<outletFrame[1].Z,"Gardener nozzle does not bend down from the spout")
print("PASS actual Gardener hat, apron, can welds and nonphysical visual geometry")
'''
geometry += '\nlocal function tools(role)\n' + source[tools_start:tools_end]
geometry += source[sanitation_start:sanitation_end].replace('elseif', 'if', 1) + r'''
 end
 return cleaningParts,repairParts
end
local cleaning,repair=tools("Gardener")
assert(cleaning==nil and repair==nil,"Ordinary workers allocated maintenance tables")
cleaning,repair=tools("Sanitation")
assert(#cleaning==2 and #repair==2 and repair[1].Transparency==1 and repair[2].Transparency==1,
 "Sanitation bot lost its tool lists or initialized a visible hammer")
print("PASS NPC role-specific tool initialization")
'''

# Run the real server heartbeat for both kinds of resident. Property proxies
# count attempted writes, including writes that leave a value unchanged.
loop_start = source.rindex('    if RunService:IsRunning() then')
loop_end = source.index('    return parent', loop_start)
stop_start = source.index('local function stopWalking(bot)')
stop_end = source.index('function World.Talk(', stop_start)
update_start = source.index('function World.UpdateBot(bot)')
update_end = source.index('return World', update_start)
heartbeat = r'''
local function noop() end
local now=0
local os={clock=function() return now end}
local parent={Parent=true}
local World={Bots={},Cars={},StepTrainingRoam=noop}
local Config={BotMaxHealth=60}
local Players={GetPlayers=function() return {} end}
local game={Players=Players}
local RaycastParams={new=function() return {} end}
local Enum={RaycastFilterType={Exclude=1}}
local workspace={Raycast=function() return {Position={Y=0}} end}
local vector=setmetatable({Y=3},{__add=function(v) return v end,__sub=function(v) return v end})
local Vector3={new=function() return vector end,zero=vector}
local CFrame={new=noop}
local worker
local task={spawn=function(fn) worker=coroutine.create(fn);assert(coroutine.resume(worker)) end}
local RunService={IsRunning=function() return true end,Heartbeat={Wait=coroutine.yield}}
local function releaseSeat() end
'''
heartbeat += source[stop_start:stop_end] + source[update_start:update_end]
heartbeat += source[loop_start:loop_end] + r'''
local function part(initial)
 local props={Transparency=initial,writes=0}
 return setmetatable({}, {__index=props,__newindex=function(_,key,value)
  props[key]=value;props.writes+=1
 end})
end
local function resident(maintenance)
 local attributes,reads,writes={},{},{}
 local model={PivotTo=noop}
 function model:GetAttribute(key) reads[key]=(reads[key] or 0)+1;return attributes[key] end
 function model:SetAttribute(key,value) writes[key]=(writes[key] or 0)+1;attributes[key]=value end
 local bot={model=model,alive=true,health=60,root={Parent=true,Position=vector,SetNetworkOwner=noop},
  humanoid={MoveTo=noop},speech={},label={},start=vector}
 if maintenance then bot.cleaningParts={part(0)};bot.repairParts={part(1)} end
 table.insert(World.Bots,bot)
 return bot,attributes,reads,writes
end
local function step(count)
 for _=1,count or 1 do
  now+=1/60
  local ok,err=coroutine.resume(worker,1/60)
  assert(ok,err)
 end
end
local ordinary,a,ar,aw=resident(false)
local maintenance,m,mr,mw=resident(true)
local broom,hammer=maintenance.cleaningParts[1],maintenance.repairParts[1]
step()
assert(a.Gesturing==false and a.Working==false and m.Gesturing==false and m.Working==false,
 "A fresh bot must replicate both inactive flags")
assert(broom.Transparency==0 and hammer.Transparency==1,"Idle maintenance tools are wrong")
ordinary.working=true;ordinary.gestureUntil=now+2
maintenance.working=true;maintenance.gestureUntil=now+2;m.Repairing=true
step()
assert(a.Gesturing and a.Working and m.Gesturing and m.Working,"Active work or gesture was lost")
assert(broom.Transparency==1 and hammer.Transparency==0,"Repair must show the hammer and hide the broom")
local function reads()
 return (ar.Repairing or 0)+(ar.Gesturing or 0)+(mr.Gesturing or 0)+(ar.Working or 0)+(mr.Working or 0)
end
local function poseWrites() return aw.Gesturing+mw.Gesturing+aw.Working+mw.Working end
local beforeReads,beforeParts,beforePose=reads(),broom.writes+hammer.writes,poseWrites()
step(60)
local steadyReads,steadyParts=reads()-beforeReads,broom.writes+hammer.writes-beforeParts
print(string.format('NPC heartbeat at 60 mock ticks: %d routine attribute reads, %d unchanged tool writes',steadyReads,steadyParts))
assert(steadyReads==0 and steadyParts==0 and poseWrites()==beforePose,"An unchanged heartbeat repeated NPC work")
ordinary.working=nil;ordinary.gestureUntil=now;m.Repairing=false
step()
assert(a.Gesturing==false and a.Working==false and m.Working==true,"Work and gesture must end independently")
assert(broom.Transparency==0 and hammer.Transparency==1,"Ending repair must show the broom even if work continues")
m.Repairing=true;step()
maintenance.alive=false;maintenance.health=0
World.UpdateBot(maintenance)
assert(m.Gesturing==false and m.Working==false,"KO reset left a stale gesture or work flag")
step()
assert(broom.Transparency==0 and hammer.Transparency==1,"KO left the repair tools visible")
maintenance.alive=true;maintenance.health=60
World.UpdateBot(maintenance)
beforePose=poseWrites();step()
assert(poseWrites()==beforePose,"Reset cache disagreed with the replicated flags")
maintenance.working=true;maintenance.gestureUntil=now+1;m.Repairing=true;step()
assert(m.Gesturing and m.Working and hammer.Transparency==0,"Recovered worker could not start work again")
print('PASS NPC heartbeat work, gestures, tools and recovery')
'''

with tempfile.NamedTemporaryFile(mode='w', suffix='.luau', dir=root/'tests', delete=False) as f:
    path=Path(f.name)
    f.write(setup+source[start:end]+checks+'\ndo\n'+heartbeat+'\nend\ndo\n'+geometry+'\nend\n')
try:
    subprocess.run(['luau', str(path)], cwd=root, check=True)
finally:
    path.unlink()

# Inspect fallback literals separately from the mocked runtime call counts.
loop = source[loop_start:loop_end]
assert not re.search(r'bot\.(cleaningParts|repairParts)\s+or\s*\{\s*\}', loop), 'Heartbeat allocates maintenance fallbacks'
assert 'game.Players' not in loop, 'Heartbeat must use the cached Players service'
