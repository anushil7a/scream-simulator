"""Exercise the actual damage overlay and remote branch with mock GUI/camera objects."""
import argparse
import ast
from pathlib import Path
import subprocess
import tempfile

here = Path(__file__).resolve().parent
scripts = here.parent / 'src/StarterPlayer/StarterPlayerScripts'
tree = ast.parse((here / 'beam_screen_feedback.py').read_text())
setup = next(ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign)
             and any(isinstance(t, ast.Name) and t.id == 'setup' for t in n.targets))
setup = setup.replace('local function load()', '''
local Enum={Font={GothamBlack=1}}
local NumberSequence={new=function(x)return x end}
local NumberSequenceKeypoint=NumberSequence
local function load()
''')
module = (scripts / 'DamageNumbers.luau').read_text()
client = (scripts / 'Client.client.luau').read_text()
event = client[client.index(' if kind=="DamageNumber" then'):client.index(' if kind=="TestBeamEnd" then')]
checks = """
end
local gui={AbsolutePosition={X=-47,Y=-58}}
local camera={ViewportSize={X=705,Y=338}}
function camera:WorldToViewportPoint(v)return v,v.X>0 end
local at={X=353,Y=198,kind='Vector3'}
local root={Position=at}
local p={Character={}}
local academy={numbers=load().new(gui)}
local clock=1
local os={clock=function()return clock end}
local function hit(pos,id,direction,aura)
 local kind="DamageNumber"
 aura=aura or at
""" + event + """
end
local function step(time,reduced,hidden)
 clock=time
 academy.numbers:Step(time,camera,root,not hidden,reduced)
end
local function find(name)
 local out={}
 for _,o in ipairs(instances) do if o.Name==name then table.insert(out,o) end end
 return out
end
local me=p.Character
local self=find('DamageTaken')[1]
local edges=find('DamageEdge')
local layer=find('CombatNumbers')[1]
layer.Size=UDim2.fromOffset(0,0);layer.Position=layer.Size
local a,b={},{}
hit(me,8,{});hit(me,0,me);hit(me,0/0,me);hit(nil,4,me)
step(1)
check(not self.Visible and not edges[1].Visible and #find('DamageDealt')==0,'Stale or invalid hit')
hit(me,19,me);hit(a,5.25,me);hit(b,3,me);hit(a,4.25,me)
step(1.1)
check(#edges==4,'Missing border')
for _,e in ipairs(edges)do check(e.Visible and e.Parent==gui and not e.Interactable,'Border inset or interactive')end
check(self.Text=='-19' and self.Visible and self.Position.X.Offset>353 and layer.Position.X.Offset==47,'Phone HUD obscured total')
local labels=find('DamageDealt')
check(#labels==2 and labels[1].Text=='10' and labels[2].Text=='3','Totals merged or rounded early')
check(math.abs(labels[1].Position.Y.Offset-labels[2].Position.Y.Offset)>=23,'Crowded numbers overlap')
step(2)
check(not edges[1].Visible and self.Visible,'Edge timing')
step(3)
check(not self.Visible and not labels[1].Visible,'Numbers did not fade')
step(6.1)
hit(me,19,me);hit(a,7,me)
step(6.2,true)
check(self.Text=='-38' and labels[1].Text=='17','Consecutive attacks lost totals')
check(not edges[1].Visible and self.Visible,'Reduced motion flashed or lost numbers')
step(13)
hit(me,2,me);hit(a,1,me)
step(13.1)
check(self.Text=='-2' and ((labels[1].Visible and labels[1].Text=='1') or (labels[2].Visible and labels[2].Text=='1')),'Expired streak')
for i=1,64 do hit({},1,me) end
step(13.2)
check(#find('DamageDealt')==8 and self.Visible and self.Text=='-2','Unbounded labels or incoming displaced')
step(13.3,false,true)
check(not self.Visible and not edges[1].Visible,'Menu retained damage')
hit(me,3,me)
step(13.4)
check(self.Text=='-3','Prior character leaked into new streak')
academy.numbers:Clear()
local before=writes
step(14)
check(not self.Visible and not edges[1].Visible and before==writes,'Cleanup or idle writes')
print('PASS '..n..' damage feedback assertions')
"""

def run(source, failure=None):
    with tempfile.NamedTemporaryFile('w', suffix='.luau', dir=here, delete=False) as f:
        f.write(setup + source)
    try:
        result = subprocess.run(['luau', f.name], capture_output=True, text=True)
        if failure:
            assert result.returncode and failure in result.stderr, result.stderr
            print('PASS negative control:', failure)
        else:
            assert not result.returncode, result.stderr
            print(result.stdout.strip())
    finally:
        Path(f.name).unlink()

parser=argparse.ArgumentParser()
parser.add_argument('--negative-controls',action='store_true')
source=module+checks
run(source)
if parser.parse_args().negative_controls:
    for old,new,expected in [
        ('direction==p.Character','true','Stale or invalid hit'),
        ('makeEdges(gui)\n local expires','makeEdges(layer)\n local expires','Border inset or interactive'),
        ('slot.total+=amount','slot.total=amount','Totals merged or rounded early'),
        ('local STREAK=6.5','local STREAK=1.55','Consecutive attacks lost totals'),
        ('not reduced and .62','true and .62','Reduced motion flashed or lost numbers'),
        ('local MAX_TARGETS=8','local MAX_TARGETS=80','Unbounded labels'),
    ]:
        assert source.count(old)==1,old
        run(source.replace(old,new),expected)
