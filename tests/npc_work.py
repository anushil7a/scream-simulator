"""Actual NPC work wait/completion block with mocked clock and interruptions."""
from pathlib import Path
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
with tempfile.NamedTemporaryFile(mode='w', suffix='.luau', dir=root/'tests', delete=False) as f:
    path=Path(f.name)
    f.write(setup+source[start:end]+checks+'\ndo\n'+geometry+'\nend\n')
try:
    subprocess.run(['luau', str(path)], cwd=root, check=True)
finally:
    path.unlink()
