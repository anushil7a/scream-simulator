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
    ("not slot.quiet and now>=", "now>=", "Comfort switch resumed motion"),
    ("edge.Width1=0", "edge.Width1=.2", "Blunt or emissive shard"),
    ("local profile=silhouettes[tier]", "local profile=silhouettes[1]", "Tier lost its distinct silhouette"),
    ("slot.root.Parent=nil;slot.born=nil", "slot.born=nil", "Retained or allocated during effect"),
]:
    result = run(visual.replace(old, new), finisher.replace(old, new))
    assert result.returncode and expected in result.stderr, (old, result.stdout + result.stderr)
    print("PASS negative control:", expected)
