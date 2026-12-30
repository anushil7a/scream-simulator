"""Stance geometry, server ticks and menu choices. No live actors, UI or voice."""
from pathlib import Path
import subprocess
import tempfile
import beam_silhouette

root = Path(__file__).resolve().parents[1]
server = (root / 'src/ServerScriptService/Bootstrap.server.luau').read_text()
client = root / 'src/StarterPlayer/StarterPlayerScripts'

def section(start, end):
    a = server.index(start)
    return server[a:server.index(end, a)]

# Use the existing unit-vector double. Keep the real server hit loop, per-cast
# snapshot, zone guard, dispatcher choice and attack protocol in this fixture.
code = beam_silhouette.fixture("").split("local StyleSource=")[0] + r'''
local VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local Gear=require('../src/ReplicatedStorage/Shared/GearCatalog')
local Attack=require('../src/ReplicatedStorage/Shared/SustainedAttack')
local sustained=require('../src/ServerScriptService/SustainedAttackAdapter').new(Attack,VoiceCombat,function(_,aim)return aim end)
local arena=false
local Config={Gear=Gear,InArena=function()return arena end}
local p={SetAttribute=function(self,k,v)self[k]=v end}
local s={data={},sustained=sustained.New()}
local sessions={[p]=s}
local Players={GetPlayers=function()return {}end}
local World={Bots={}}
local function state()end
local function choose(verb,arg)
 if false then
''' + section(' elseif verb=="PvEStance"', ' elseif verb=="Gear"') + r'''
 end
end
local wall
local function beamObstruction()return wall end
local center=vec(0,0,12)
local boss={spec={id="test"}}
local bosses={List=function()return {boss,boss}end,CanHit=function()return true end}
local function bossInBeam(_,_,o,d,l,w)
 if VoiceCombat.InBeam(o,d,center,l,w,0) then return center end
end
local function canDamageBots()return true end
local function actorHit(_,o,d,l,w,point)return VoiceCombat.InBeam(o,d,point,l,w,0)end
local TrainingRules={Radius=32}
local function sustainedContext(_,_,_,hold)
 return {player=p,character=p,position=Vector3.zero,origin=Vector3.zero,
  holdPvE=hold,level=s.data.level,gearMultiplier=Gear.Multiplier(s.data)}
end
''' + section('local function resolveSustained(', 'local function clearTrainingStrike') + r'''
local function begin(hold)
 local context=sustainedContext(p,s,0,hold)
 s.sustained=sustained.New()
 assert(sustained.Begin(s.sustained,0,{sequence=1,power=1,aim=Vector3.zAxis,pveStance="Sweep"},context))
 local intent=s.sustained.intent
''' + section('    if s.pveStance and not Config.ResonanceLayout', '\n    end\n') + r'''
    end
end
''' + section('local function stepSustained(', ' sustainedEnd(p,ended,now)') + r'''
 return hits,beam
end
local n=0
local function check(value,message)n+=1;assert(value,message)end
local function cast(mode,hold,actors)
 choose("PvEStance",mode)
 begin(hold)
 local tally={}
 local total=0
 for i=1,20 do
  local now=i*.2
  if i<20 then
   check(sustained.Pulse(s.sustained,now,{sequence=1,sample=i,aim=Vector3.zAxis,power=1},sustainedContext(p,s,now,hold)),"Pulse lost")
  end
  local hits,beam=stepSustained(p,s,now)
  check(beam and (VoiceCombat.ReadStance(s.data.level,beam.width) or "Standard")==mode,"Wrong observer core")
  for _,hit in hits do
   tally[hit.id]=(tally[hit.id] or 0)+hit.damage
   total+=hit.damage
  end
 end
 if actors then
  for _,id in ipairs(actors) do check((tally[id] or 0)>0,"Missing legal contact") end
 end
 return total
end
for tier=0,10 do
 s.data={level=math.max(tier*10,1)}
 local base=VoiceCombat.Stats(s.data.level,1)
 for _,hold in {true,false} do
  World.Bots={}
  local plain=cast("Standard",hold,{"boss:test"})
  local focus=cast("Focus",hold,{"boss:test"})
  local sweep=cast("Sweep",hold,{"boss:test"})
  check(plain==focus and plain==sweep,"Single target damage changed")
  World.Bots={{alive=true,id=1,training=true,start=Vector3.zero,root={Parent=true,Position=center}},
   {alive=true,id=2,training=true,start=Vector3.zero,root={Parent=true,Position=center}}}
  for _,mode in {"Focus","Sweep"} do
   local split=cast(mode,hold,{"boss:test","bot:1","bot:2"})
   check(split<=plain and split>=plain-2,"Multiplied or lost shared budget")
  end
  check(cast("Standard",hold)==3*plain,"Standard hit policy changed")
 end
 World.Bots={}
 center=vec(0,0,base.range*1.1)
 check(cast("Focus",false)>0 and cast("Sweep",false)==0,"No range tradeoff")
 center=vec(base.width*.6,0,12)
 check(cast("Focus",false)==0 and cast("Sweep",false)>0,"No width tradeoff")
 wall={Distance=7}
 check(cast("Sweep",false)==0 and cast("Focus",false)==0,"Extended through cover")
 wall=nil;center=vec(0,0,12)
end
s.data={level=1,megaphoneOwned=true,megaphoneEquipped=true}
choose("PvEStance","Focus");choose("PvEStance",{stance="Sweep"})
begin(false)
choose("PvEStance","Sweep")
local _,first=stepSustained(p,s,.2)
check(VoiceCombat.ReadStance(1,first.width)=="Focus","Changed a running cast")
arena=true
local _,second=stepSustained(p,s,.4)
check(second.width==.52 and second.length==30 and not p.SustainedStance,"PvP inherited stance")
arena=false
assert(sustained.Pulse(s.sustained,.41,{sequence=1,sample=1,power=1,aim=Vector3.zAxis},sustainedContext(p,s,.41,false)))
local _,third=stepSustained(p,s,.6)
check(third.width==.52,"Zone exit rearmed stance")
Config.ResonanceLayout={}
begin(false);check(not s.sustained.intent.pveStance,"Hall inherited stance")
Config.ResonanceLayout=nil
s.data={level=100,gearOwned={CelestialOrgan=true},gearEquipped="CelestialOrgan"}
begin(false);check(not s.sustained.intent.pveStance,"Stacked on high gear")
local UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end}
Enum.Font={GothamBold=1}
local Preview=(function()
''' + (client / 'GearPreview.luau').read_text() + r'''
end)()
local view=Preview.new(VoiceCombat,Attack)
for _,narrow in {false,true} do
 local buttons={}
 local function button(_,key,_,size,_,fn)buttons[key]=fn;check((size[4] or size[2])>=44,"Tiny button");return {} end
 local function frame()return {Parent=true}end
 local selected
 view:Begin(1,1,"Focus")
 view:Stances(frame,button,frame,{FireServer=function(_,verb,name)selected=verb..name end},narrow)
 local lines=view.demo.lines
 check(lines[1].caption.Text=="Balanced  ·  1 × 15 DPS" and lines[2].caption.Text=="Long & narrow  ·  1 × 15 DPS" and lines[3].caption.Text=="Short & wide  ·  3 × 5 DPS","Near group preview hid damage split")
 buttons.StanceTargets()
 check(not selected and lines[1].caption.Text:find("Miss") and lines[3].caption.Text:find("Miss") and lines[2].caption.Text:find("1 × 15 DPS",1,true),"Distant target lost Focus benefit or sent an action")
 buttons.StanceTargets()
 buttons.StanceFocus();check(not selected,"Repeated stance sent an action")
 buttons.StanceSweep();check(selected=="PvEStanceSweep","Selection mismatch")
 buttons.StanceStandard();check(selected=="PvEStanceStandard","Cannot restore standard")
 check(math.abs(view.current.range-26.04)<.001 and not view.current.stat:find("stud"),"Preview differs from server")
 view:Step(1,true,false,0,.3,false)
 local x=lines[1].current.Position[1]
 view:Step(1.2,true,false,0,.3,false)
 check(lines[1].current.Position[1]~=x,"Missing stance animation")
 view:Step(1.3,true,false,0,.3,true)
 local frozen=lines[1].current.Position
 view:Step(1.6,true,false,0,.3,true)
 check(lines[1].current.Position==frozen,"Motion despite reduced mode")
 view:Step(2,false,false,0,.3,false)
 check(not view.demo,"Stale preview references after close")
 for _,width in {244,320,540,800} do
  for tier=0,10 do
   local level=math.max(1,tier*10)
   view:Begin(level,1.06,"Standard")
   view:Stances(frame,button,frame,{},narrow,width)
   local sample=view.demo
   for _,line in ipairs(sample.lines) do
    local stats=VoiceCombat.WithStance(VoiceCombat.Stats(level,1),line.name)
    local plane=line.current.Parent
    check(plane.Size[1]==sample.scale*stats.range and line.current.Size[2]==stats.width*sample.scale*.72,"Core scale differs by row")
    check(plane.Size[1]<=width-130 and plane.Size[1]>0,"Range diagram escaped bounds")
    for _,trainer in ipairs(line.targets) do
     local position=trainer.Position
     check(position[2]>=0 and position[2]+trainer.Size[2]<=44 and position[1]+trainer.Size[1]<=width-130,"Trainer mark clipped")
    end
    check(line.caption.Text:find(line.name=="Sweep" and "3 ×" or "1 ×",1,true),"Group comparison lost a legal hit")
   end
   buttons.StanceTargets()
   for _,line in ipairs(sample.lines) do
    check(not line.targets[2].Visible and not line.targets[3].Visible,"Group markers left visible")
    check(line.caption.Text:find(line.name=="Focus" and "1 ×" or "Miss",1,true),"Reach comparison changed")
   end
   buttons.StanceTargets()
  end
 end
end
print("PASS",n,"stance checks with synthetic casts, mocked scene and UI")
'''

def run(source):
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".luau", dir=root / "tests", delete=False) as file:
        file.write(source)
        path = Path(file.name)
    try:
        return subprocess.run(["luau", str(path)], capture_output=True, text=True)
    finally:
        path.unlink()

result = run(code)
assert not result.returncode, result.stdout + result.stderr
print(result.stdout.strip())
for old, new, expected in [
    ("ids.sharedBudget=true", "ids.sharedBudget=false", "Multiplied or lost shared budget"),
    ("intent.pveStance=nil;", "", "Zone exit rearmed stance"),
    ("Config.Gear.Stance(s.data,s.pveStance)", "s.pveStance", "Stacked on high gear"),
    ("dps/=count", "dps/=1", "Near group preview hid damage split"),
    ("scale*stats.range,44", "scale*stats.range*.9,44", "Core scale differs by row"),
]:
    result = run(code.replace(old, new))
    assert result.returncode and expected in result.stderr, (old, result.stdout, result.stderr)
    print("PASS negative control:", expected)
