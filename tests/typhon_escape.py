"""Exercise the actual Typhon HUD cue with committed warning and geometry doubles."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
client = (root / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau").read_text()
source = client[client.index("function academy.typhonEscape("):client.index("local function bossTargetInfo(")]
zone = client[client.index("function academy.refreshZone()"):client.index(" local strikeAt=", client.index("function academy.refreshZone()"))]
zone += "\n return bossHint,arenaBossHint\nend\n"
setup = """
local vec={}
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},vec)end
function vec:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function vec:Cross(b)return v(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
function vec.__index(a,k)
 if k=='Magnitude' then return math.sqrt(a:Dot(a)) end
 if k=='Unit' then return a*(1/a.Magnitude) end
 return vec[k]
end
function vec.__add(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function vec.__sub(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
function vec.__unm(a)return a*(-1)end
function vec.__mul(a,n)return v(a.X*n,a.Y*n,a.Z*n)end
local vectorType=typeof
local function typeof(a)return getmetatable(a)==vec and "Vector3" or vectorType(a)end
local Vector3={new=v,yAxis=v(0,1,0)}
local CFrame={new=function(point)return {Position=point}end}
local RaycastParams={new=function()return {}end}
local OverlapParams=RaycastParams
local Enum={RaycastFilterType={Exclude="Exclude"},HumanoidStateType={Running="Running",Landed="Landed"}}
local academy={BossRules=require('../src/ReplicatedStorage/Shared/BossRules')}
local targetSerial=7
local playerAttributes={}
local root={Position=v(0,3,12)}
local state="Running"
local humanoid={Health=100,GetState=function()return state end}
local p={Character={
 GetAttribute=function(_,key)if key=="BossTarget_typhon" then return targetSerial end end,
 FindFirstChild=function()return root end,FindFirstChildOfClass=function()return humanoid end}}
function p:GetAttribute(key)return playerAttributes[key]end
local arena=false
local Config={InArena=function()return arena end}
local casts=0
local obstacle,ledge,overlap=false,false,false
local workspace={CurrentCamera={CFrame={LookVector=v(0,0,-1)}}}
function workspace:Raycast(start,direction,params)
 casts+=1
 assert(params.IgnoreWater and params.RespectCanCollide and direction.Y<0)
 if ledge and start.X>1 and start.X<4 then return end
 return {Position=v(start.X,0,start.Z),Normal=Vector3.yAxis}
end
function workspace:Blockcast(from,size,delta,params)
 casts+=1
 assert(params.RespectCanCollide and size.X==2 and size.Y>=2)
 if obstacle and from.Position.X+delta.X< -1 then return true end
end
function workspace:GetPartBoundsInBox(from,size,params)
 casts+=1
 assert(params.MaxParts==1 and params.RespectCanCollide)
 return overlap and {{}} or {}
end
local function bar(rotated)
 return {Name="Hazard",Shape={Name="Block"}, Size={X=7,Z=70},
  IsA=function(_,class)return class=="Part"end,CFrame={PointToObjectSpace=function(_,position)
   return rotated and v(position.Z,position.Y,-position.X) or position
  end}}
end
local markers={bar(false),bar(true)}
local metadata={BossMarkerCount=2,BossAttackSerial=7,BossAttackHint="Clear both lines",
 BossHintCenter=v(0,0,0),BossHintRange=35,BossHintHeight=10}
local warning={GetChildren=function()return markers end,GetAttribute=function(_,key)return metadata[key]end}
local attributes={BossAttackSerial=7,BossAttackStyle="TremorCross",BossAttackAt=13,BossState="Windup"}
local boss={Name="typhon",FindFirstChild=function()return warning end,GetAttribute=function(_,key)return attributes[key]end}
local encounters={FindFirstChild=function()return boss end}
local world={FindFirstChild=function()return encounters end}
local clock=10.01
function workspace:FindFirstChild()return world end
function workspace:GetServerTimeNow()return clock end
"""
checks = """
local count=0
local function cue(want,now,x,z,label)
 local before=casts
 local got=academy.committedBossHint(boss,now,v(x,3,z))
 assert(got==want,label..": "..tostring(got))
 assert(casts-before<=64,"A single cue exceeded the spatial query budget")
 count+=1
end
cue("Move left",10,0,12,"Lateral tie did not prefer left")
local before=casts
cue("Move left",10.01,0,12,"Second label failed to reuse scan")
assert(casts==before,"Same-frame guide and card repeated spatial work")
playerAttributes.BossCombatHint="Clear both lines"
playerAttributes.BossCombatHintSource="typhon"
assert(academy.refreshZone()=="Move left" and casts==before,"Zone cue did not share the targeted scan")
playerAttributes.BossCombatHintSource="golem"
assert(academy.refreshZone()=="Clear both lines" and casts==before,"Zone replaced another boss's cue")
playerAttributes.BossCombatHintSource="typhon"
playerAttributes.ArenaBossCombatHint="Clear both lines"
attributes.BossStadium=true;arena=true
local general,stadium=academy.refreshZone()
assert(not general and stadium=="Move left" and casts==before,"Stadium zone did not share the targeted scan")
arena=false
cue("Stay in the clear",10.02,8,12,"Crossed into the clear but retained movement cue")
workspace.CurrentCamera.CFrame.LookVector=v(1,0,0)
cue("Clear both lines",10.04,0,12,"Rotation retained stale screen direction")
cue("Move forward",10.13,0,12,"Rotated camera did not change screen-relative cue")
workspace.CurrentCamera.CFrame.LookVector=v(0,0,-1)
cue("Move left",10.26,0,12,"Rotating back did not restore lateral cue")
obstacle=true
cue("Move right",10.4,0,12,"Obstacle on the left did not redirect")
ledge=true
cue("Clear both lines",10.55,0,12,"Suggested a route through a lead blocker or ledge")
obstacle,ledge=false,false
cue("Move forward-left",10.69,0,0,"Marker intersection did not produce a diagonal")
metadata.BossHintRange=2
cue("Clear both lines",10.82,0,12,"Suggested an endpoint outside encounter")
metadata.BossHintRange=35
targetSerial=0
cue("Clear both lines",10.95,0,12,"Bystander received personal direction")
targetSerial=7
attributes.BossAttackImpactSerial=7
cue(nil,11.08,0,12,"Impact retained a movement cue")
attributes.BossAttackImpactSerial=nil
table.remove(markers)
cue(nil,11.21,0,12,"Partial marker replication supplied a route")
table.insert(markers,bar(true))
boss.Name="golem"
cue("Clear both lines",11.34,0,12,"Another boss received Typhon cue")
boss.Name="typhon"
overlap=true
cue("Clear both lines",11.50,0,12,"An overlapping player received an unchecked direction")
overlap=false
state="Swimming"
cue("Clear both lines",11.65,0,12,"Swimmer received a walking direction")
state="Climbing"
cue("Clear both lines",11.80,0,12,"Climber received a walking direction")
cue(nil,13.25,0,12,"Expired marker supplied a route")
print("PASS "..count.." Typhon cue states plus shared scan bound")
"""

def run(code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", dir=root / "tests", delete=False) as f:
        f.write(setup + code + zone + checks)
        path = Path(f.name)
    try:
        return subprocess.run(["luau", str(path)], cwd=root, capture_output=True, text=True)
    finally:
        path.unlink()

result = run(source)
assert result.returncode == 0, result.stdout + result.stderr
print(result.stdout.strip())
for fragment, replacement, expected in [
    ("if workspace:Blockcast", "if false and workspace:Blockcast", "Obstacle on the left did not redirect"),
    ("and hit.Position.Y or nil", "and hit.Position.Y or position.Y-3", "Suggested a route"),
    ("forward:Dot(cached.forward)>.985", "true", "Rotation retained stale screen direction"),
]:
    assert source.count(fragment) == 1
    control = run(source.replace(fragment, replacement))
    assert control.returncode and expected in control.stderr, control.stdout + control.stderr
    print("PASS negative control " + expected)
