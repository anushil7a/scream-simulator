"""Run production finisher + compact geometry, with simulated Roblox instances."""
import ast
from pathlib import Path
import subprocess
import tempfile
import beam_silhouette as support

root = Path(__file__).resolve().parents[1]
client = root / "src/StarterPlayer/StarterPlayerScripts"
finisher = (client / "BeamFinisher.luau").read_text()
visual = (client / "BeamVisuals.luau").read_text()
fixture = ast.parse((root / "tests/beam_milestone_native.py").read_text())
env = next(ast.literal_eval(n.value) for n in fixture.body if isinstance(n, ast.Assign)
           and any(isinstance(t, ast.Name) and t.id == "ENV" for t in n.targets))
env += """
local nativeType=typeof
local function typeof(v)return getmetatable(v)==Colors and "Color3" or nativeType(v)end
workspace.CurrentCamera={CFrame=cf(vec(30,0,0))}
"""
tests = r"""
local checks=0
local function check(value,message) checks+=1;assert(value,message) end
local function unique(shapes,points)
 for _,shape in ipairs(shapes) do
  if #shape==#points then
   local diff=0
   for i,p in ipairs(shape) do diff=math.max(diff,(p-points[i]).Magnitude) end
   check(diff>.08,'Tier lost its distinct silhouette')
  end
 end
 table.insert(shapes,points)
end
local blue=Color3.fromRGB(85,122,231)
local f=Finisher.new()
local origin=Vector3.zero
local shapes={}
local counts={2,2,4,8,4,10,6,12,8,10,12}
check(not f:Play(vec(30,1,0),10,color,0,false) and not f:Play(vec(400,0,0),10,color,0,false),'Clearance failed')
for tier=0,10 do
 local level=math.max(1,tier*10)
 local tint=tier%2==0 and color or blue
 for _,quiet in {false,true} do
  check(f:Play(origin,level,tint,0,quiet),'Missing victory')
  local slot=f.slots[1]
  local p=slot.root
  check(p.Parent==workspace and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,'Anchor obstructed combat')
  local count=0
  local points={}
  for _,e in ipairs(slot.edges) do
   if e.Enabled then
    count+=1
    check(e.Segments==1 and e.Width0>0 and e.Width1==0 and e.FaceCamera and e.LightEmission<.1,'Blunt or emissive shard')
    check(e.Attachment0.Parent==p and e.Attachment1.Parent==p,'Detached shard')
    check(e.Attachment0.Position.Magnitude<=slot.scale*1.6 and e.Attachment1.Position.Magnitude<=slot.scale*1.6,'Oversized victory')
    table.insert(points,e.Attachment0.Position/slot.scale)
    table.insert(points,e.Attachment1.Position/slot.scale)
   end
  end
  check(count==counts[tier+1] and #slot.edges<=12,'Stale or missing blades')
  check(slot.edges[2].Color.Keypoints[1].Value==tint,'Lost equipped tint')
  if quiet then unique(shapes,points) end
  local function first()return slot.edges[1].Attachment0.Position end
  local start=first()
  local owned=#objects
  f:Step(.18,quiet)
  check((start==first())==quiet,'Incorrect motion mode')
  if not quiet then
   local lit=slot.edges[1]
   check(math.abs(lit.Attachment1.Position.Z-lit.Attachment0.Position.Z)>.015,'Victory fold has no depth')
   local width=lit.Width0
   f:Step(.38,false)
   check(lit.Width0<width*.6 and lit.Width0>0,'Victory did not shed its outer folds')
  end
  f:Step(.40,true)
  local paused=first()
  f:Step(.44,false)
  check(first()==paused,'Comfort switch resumed motion')
  f:Step(.56,false)
  check(#objects==owned and p.Parent==nil,'Retained or allocated during effect')
 end
end
for _,priority in {false,true} do
 f:Play(origin,100,color,0,false,priority)
 local slot=f.slots[1]
 local before=slot.scale
 f:Step(.11,false,true)
 check(slot.subdued and slot.quiet and slot.scale==(priority and before or before*.62),'Warning left a full finisher')
 local stroke=slot.edges[1]
 local anchor=stroke.Attachment0.Position
 f:Step(.2,false,false)
 check(stroke.Attachment0.Position==anchor and stroke.Transparency.Keypoints==.68,'Finisher expanded over dodge')
 f:Clear()
end
for i=1,50 do f:Play(origin,100,color,i*.001,false)end
check(#f.slots==2 and #f.slots[2].edges==12,'Exceeded victory budget')
f:Clear()
for _,slot in f.slots do check(not slot.root.Parent,'Respawn leaked victory') end
local roots={f.slots[1].root,f.slots[2].root}
f:Destroy();f:Destroy()
check(roots[1].dead and roots[2].dead and not f:Play(origin,1,color,0,false),'Terminal cleanup failed')
local r=Visuals.Create()
for _,mode in {{121,false,false},{40,true,false},{40,false,true},{121,true,true}} do
 local profiles={}
 local function draw(age)
  Visuals.Animate(r,r.born+age,vec(mode[1],0,0),mode[2],false,false,mode[3])
 end
 for tier=0,10 do
  Visuals.Update(r,origin,Vector3.zAxis,40,6,blue,math.max(1,tier*10),false)
  draw(.36)
  local crowded=mode[1]==40 and mode[3]
  check(#r.parts==(crowded and 5 or 4),'Compact effect exceeded reserved budget')
  if tier>0 then
   local points={}
   for i,part in r.parts do
    check(part.LocalTransparencyModifier==0 and part.Color==blue,'Invisible or recolored glyph')
    if i==3 then
     check(part.CFrame.Target.Z==40,'Lost continuous spine')
    else
     check(part.Shape==Enum.PartType.Block and part.Material==Enum.Material.SmoothPlastic,'Bright or rounded glyph')
     for _,p in {part.CFrame.Target,part.CFrame.Position*2-part.CFrame.Target} do
      check(p.Z>=0 and p.Z<=40 and math.abs(p.Y)<2.16,'Glyph escaped its shot')
      table.insert(points,vec(0,p.Y/6,p.Z/40))
     end
    end
   end
   unique(profiles,points)
   local p=r.parts[1].CFrame.Target
   draw(.64)
   if not crowded then check(p==r.parts[1].CFrame.Target,'Distance or comfort glyph moved')end
  end
 end
end
-- A live warning and a crossing crowd strip only the bright, redundant
-- layers. Check each high tier with a remote silhouette and real shaft.
for tier=8,10 do
 Visuals.Update(r,origin,Vector3.zAxis,38,5.1,blue,tier*10,false)
 local function pressure(warning,avatar,own)
  r.lanePriority=warning
  Visuals.Animate(r,r.born+.42,vec(40,0,10),false,false,false,not own,true,avatar,own)
  check(r.shaft.body.Enabled and r.shaft.body.Width0==5.1 and r.shaft.tip.Width1==0,'Warning hid or narrowed the damage core')
 end
 pressure(false,nil,false)
 check(r.vfx.root.Parent==workspace and r.parts[1].LocalTransparencyModifier==0,'Ordinary cast lost detail')
 pressure(true,nil,false)
 check(r.vfx.root.Parent==nil and r.parts[1].LocalTransparencyModifier>=.6 and r.parts[3].LocalTransparencyModifier==0,'Warning left a bright remote column')
 pressure(false,vec(11,0,27),false)
 check(r.vfx.root.Parent==nil and r.parts[1].LocalTransparencyModifier>=.4,'Crowded lane left a bright remote column')
 pressure(false,vec(40,0,27),false)
 check(r.vfx.root.Parent==workspace and r.parts[1].LocalTransparencyModifier==0,'Stale suppression')
 pressure(true,nil,true)
 check(r.vfx.root.Parent==workspace and r.parts[1].LocalTransparencyModifier==0,'Warning hid local cast')
end
local combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
for tier=0,10 do
 local level=math.max(1,tier*10)
 local normalized={}
 for _,stance in {"Focus","Sweep"} do
  local stats=combat.WithStance(combat.Stats(level,1),stance)
  Visuals.Update(r,origin,Vector3.zAxis,stats.range,stats.width,blue,level,false)
  r.stance=combat.ReadStance(level,stats.width)
  local function draw(age,quiet)
   Visuals.Animate(r,r.born+age,vec(40,0,12),quiet,false,false,false,false,nil,true)
   local shaft=r.shaft
   check(shaft.body.Width0==stats.width and shaft.body.Width1==stats.width and shaft.tip.Width1==0,'Stance changed visible diameter')
   check(shaft.body.Attachment1.WorldPosition.Z==stats.range*combat.CoreEnd and shaft.tip.Attachment1.WorldPosition.Z==stats.range,'Incorrect stance taper')
   return shaft.flare.Attachment0.WorldPosition.Z/stats.range
  end
  normalized[stance]=draw(.001,false)
  check(math.abs(draw(.24,false)-normalized[stance])>.005,'Stance lost current motion')
  check(draw(.2,true)==draw(.6,true),'Quiet stance current moved')
 end
 check(normalized.Focus>normalized.Sweep+.20,'Current identity lost')
end
Visuals.Destroy(r);Visuals.Clear()
print('PASS '..checks..' victory and compact geometry checks with simulated Instances')
"""

def run(source, finish):
    support.CHECKS = ""
    body = support.fixture(source)
    body = body.replace("local StyleSource=", env + "\nlocal StyleSource=")
    finish = finish.replace('require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BeamStyle"))', "StyleSource")
    body += "\nlocal Finisher=(function()\n" + finish + "\nend)()\n" + tests
    with tempfile.NamedTemporaryFile("w", suffix=".luau", dir=root / "tests", delete=False) as file:
        file.write(body)
        path = Path(file.name)
    try:
        return subprocess.run(["luau", str(path)], capture_output=True, text=True)
    finally:
        path.unlink()

result = run(visual, finisher)
assert result.returncode == 0, result.stdout + result.stderr
print(result.stdout.strip())
for old, new, expected in [
    ("slot.subdued=true;slot.quiet=true", "slot.subdued=false;slot.quiet=true", "Warning left a full finisher"),
    ("quiet or lane then", "quiet then", "Warning left a bright remote column"),
    ('if moving and rig.stance=="Focus" then','if false then', "Current identity lost"),
    ("not slot.quiet and now>=", "now>=", "Comfort switch resumed motion"),
    ("edge.Width1=0", "edge.Width1=.2", "Blunt or emissive shard"),
    ("local profile=silhouettes[tier]", "local profile=silhouettes[1]", "Tier lost its distinct silhouette"),
    ("slot.root.Parent=nil;slot.born=nil", "slot.born=nil", "Retained or allocated during effect"),
]:
    result = run(visual.replace(old, new), finisher.replace(old, new))
    assert result.returncode and expected in result.stderr, (old, result.stdout + result.stderr)
    print("PASS negative control:", expected)
