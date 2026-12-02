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
local aimInfo={Text="",Visible=true}
local academy={BossRules=require('../src/ReplicatedStorage/Shared/BossRules')}
local sourceBossId="typhon"
local targetSerial=7
local playerAttributes={}
local root={Position=v(0,3,12)}
local state="Running"
local humanoid={Health=100,GetState=function()return state end}
local p={Character={
 GetAttribute=function(_,key)if key=="BossTarget_"..sourceBossId then return targetSerial end end,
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
local boss={Name="typhon",IsA=function(_,class)return class=="Model"end,FindFirstChild=function()return warning end,GetAttribute=function(_,key)return attributes[key]end}
local streamed=true
local encounters={FindFirstChild=function(_,name)if streamed and name==boss.Name then return boss end end}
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
assert(not academy.refreshZone() and casts==before,"Stale source retained another boss's cue")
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
-- Six circles from the real Bell Cascade pattern, with rotated-cylinder world→local axes.
sourceBossId="conductor";boss.Name="conductor";arena=false
attributes.BossStadium=nil;attributes.BossAttackStyle="BellCascade";attributes.BossAttackAt=14;clock=12
metadata.BossMarkerCount=6;metadata.BossHintRange=25;metadata.BossHintHeight=12
metadata.BossAttackHint="Step off the circles"
table.clear(markers)
local pattern=require('../src/ReplicatedStorage/Shared/BossPatterns').Build("conductor",1,0,20,25,4)
for _,shape in ipairs(pattern.shapes) do
 table.insert(markers,{Name="Hazard",Shape={Name="Cylinder"}, Size={Y=2*shape.radius},
  IsA=function(_,class)return class=="Part"end,CFrame={PointToObjectSpace=function(_,position)
   return v(position.Y,-(position.X-shape.x),position.Z-shape.z)
  end}})
end
playerAttributes.BossCombatHint=metadata.BossAttackHint
playerAttributes.BossCombatHintSource="conductor"
local atCircle=v(pattern.shapes[1].x,3,pattern.shapes[1].z)
local function assertBoth(expected,message)
 local current=academy.refreshZone()
 assert(current==expected and current==academy.committedBossHint(boss,clock,root.Position),message)
end
root.Position=atCircle
assertBoth("Step off the circles","Moving Bell Cascade did not start at a current circle")
local card={model=boss,serial=7,hint=academy.zoneBossCue,label="Eclipse Conductor",hpSuffix=" · 1500/1570"}
academy.aimedBossWarning=card
aimInfo.Text="Eclipse Conductor\\nSTEP OFF THE CIRCLES · 1500/1570"
assert(not sampleNow(true,true),"Steady boss cue bypassed the regular aim budget")
root.Position=v(0,3,0)
assertBoth("Stay in the clear","Moving Bell Cascade retained stale inside cue")
assert(not sampleNow(true,true),"Crossing a Bell Cascade edge resampled the aim ray")
assert(aimInfo.Text=="Eclipse Conductor\\nSTAY IN THE CLEAR · 1500/1570" and card.hint=="Stay in the clear",
 "Entering clear space did not patch the visible card and preserve HP")
playerAttributes.BossCombatHint="Stay in the clear"
root.Position=atCircle
assertBoth("Step off the circles","Moving Bell Cascade retained stale outside cue")
assert(not sampleNow(false,true) and not sampleNow(true,false),"Hidden card bypassed the regular aim budget")
assert(card.hint=="Stay in the clear","Hidden card received a live cue")
assert(not sampleNow(true,true,0.016,1),"Protected player bypassed the regular aim budget")
assert(card.hint=="Stay in the clear","Protected player received a live cue")
card.serial=6
assert(not sampleNow(true,true) and card.hint=="Stay in the clear","Different serial patched the card")
card.serial=7;card.model={}
assert(not sampleNow(true,true) and card.hint=="Stay in the clear","Different boss patched the card")
card.model=boss
assert(not sampleNow(true,true),"Re-entering a circle resampled the aim ray")
assert(aimInfo.Text=="Eclipse Conductor\\nSTEP OFF THE CIRCLES · 1500/1570" and card.hint=="Step off the circles",
 "Re-entering a circle did not patch the visible card and preserve HP")
assert(sampleNow(true,true,.15),"Regular aim sampling stopped")
targetSerial=0
assert(not academy.refreshZone(),"Bystander retained the cached Bell Cascade")
targetSerial=7
root.Position=v(0,13,0)
assert(not academy.refreshZone(),"Cached Bell Cascade ignored the arena height")
root.Position=v(0,3,26)
assert(not academy.refreshZone(),"Cached Bell Cascade ignored the arena radius")
root.Position=atCircle
metadata.BossAttackSerial=6
assert(not academy.refreshZone(),"Outdated warning serial reused the cached Bell Cascade")
metadata.BossAttackSerial=7
streamed=false
assert(not academy.refreshZone(),"Streamed-out source retained the cached Bell Cascade")
streamed=true
clock=14.25
assert(not academy.refreshZone(),"Expired Bell Cascade retained its cached cue")
assert(not sampleNow(true,true) and card.hint=="Step off the circles","Expired warning patched or resampled the aim card")
playerAttributes.BossCombatHintSource=nil
assert(academy.refreshZone()=="Stay in the clear","Absent source lost the cached fallback")
print("PASS "..count.." Typhon cue states plus shared scan bound and moved Bell Cascade tests")
do
 sourceBossId="metronome";boss.Name=sourceBossId;targetSerial=7
 attributes.BossAttackSerial=7;attributes.BossAttackStyle="PendulumSweep";attributes.BossAttackAt=13
 attributes.BossAttackImpactSerial=nil;attributes.BossState="Windup"
 metadata.BossAttackSerial=7;metadata.BossMarkerCount=1;metadata.BossAttackHint="Leave the sweep lane"
 metadata.BossHintCenter=v(0,0,0);metadata.BossHintRange=35;metadata.BossHintHeight=10
 local lane=bar(false)
 lane.CFrame.RightVector=v(1,0,0);lane.CFrame.UpVector=v(0,1,0)
 local surface=true
 function lane:FindFirstChild(name) return surface and name=="PendulumSweepTop" and {} or nil end
 markers={lane}
 workspace.CurrentCamera={CFrame={LookVector=v(0,0,-1)}}
 local before=casts
 cue("Step left or right",10,0,0,"Original lane did not cue its lateral exit")
 workspace.CurrentCamera.CFrame.LookVector=v(1,0,0)
 cue("Step forward or back",10,0,0,"Rotated camera did not show the longitudinal escape")
 workspace.CurrentCamera.CFrame.LookVector=v(1,0,-1).Unit
 cue("Leave the sweep lane",10,0,0,"Diagonal near-tie received overconfident guidance")
 workspace.CurrentCamera.CFrame.LookVector=v(.02,.9998,0)
 cue("Leave the sweep lane",10,0,0,"Near-vertical camera received directional guidance")
 workspace.CurrentCamera=nil
 cue("Leave the sweep lane",10,0,0,"Missing camera lost the original cue")
 workspace.CurrentCamera={CFrame={LookVector=v(0,0,-1)}}
 lane.CFrame.RightVector=v(0,0,1)
 cue("Step forward or back",10,0,0,"Rotated warning did not use its actual width axis")
 lane.CFrame.RightVector=v(1,0,0)
 surface=false
 cue("Leave the sweep lane",10,0,0,"Uncertain marker received directional guidance")
 surface=true
 cue("Leave the sweep lane",10,4,0,"Near-edge buffer became an inside-lane direction")
 cue("Stay in the clear",10,8,0,"Safe ground still displayed an escape direction")
 targetSerial=0
 cue("Leave the sweep lane",10,0,0,"Unconfirmed participant received a direction")
 targetSerial=7;attributes.BossAttackImpactSerial=7
 cue(nil,10,0,0,"Confirmed impact kept the escape direction")
 attributes.BossAttackImpactSerial=nil
 cue(nil,13.25,0,0,"Expired marker kept the escape direction")
 assert(casts==before,"Metronome direction ran a spatial query")
 print("PASS Metronome short escape cue, actual and rotated width axis, fallback, outside-safe, and no spatial queries")
end
do
 sourceBossId="leviathan";boss.Name=sourceBossId;targetSerial=7
 attributes.BossAttackStyle="TwinSirens";attributes.BossAttackImpactSerial=nil
 metadata.BossMarkerCount=2;metadata.BossAttackHint="Find the center gap"
 local generic=metadata.BossAttackHint
 local yaw=.54
 local right=v(math.cos(yaw),0,-math.sin(yaw))
 local axial=v(math.sin(yaw),0,math.cos(yaw))
 local center=v(12,.5,-27)
 local function lane(offset)
  local part=bar(false)
  part.Size={X=4,Z=64};part.Position=center+right*offset
  part.CFrame.RightVector=right;part.CFrame.UpVector=Vector3.yAxis
  function part.CFrame:PointToObjectSpace(point)
   local d=point-part.Position
   return v(d:Dot(right),d.Y,d:Dot(axial))
  end
  function part:FindFirstChild(name)return name=="TwinSirensTop" and {} end
  return part
 end
 local left,rightLane=lane(-6),lane(6)
 markers={left,rightLane}
 local function at(expected,offset,depth,why,now)
  local point=center+right*offset+axial*depth
  cue(expected,now or 10,point.X,point.Z,why)
 end
 local before=casts
 workspace.CurrentCamera={CFrame={LookVector=(-axial+v(0,-.7,0)).Unit}}
 at("Gap left",6,25,"Aim along long lane pointed toward midpoint")
 markers={rightLane,left}
 at("Gap left",6,-25,"Reordered lanes reversed bearing")
 at("Gap right",-6,-25,"Moving to opposite lane did not reverse bearing")
 workspace.CurrentCamera.CFrame.LookVector=right
 at("Gap ahead",-6,23,"Rotated camera lost forward bearing")
 at("Gap behind",6,23,"Rotated camera lost rear bearing")
 for _,case in ipairs({
  {45,"Gap ahead-right"},{135,"Gap ahead-left"},{225,"Gap back-left"},{315,"Gap back-right"},
  {1,"Gap right"},{31,"Gap right"},{33,"Gap ahead-right"},{57,"Gap ahead-right"},{59,"Gap ahead"},{89,"Gap ahead"}
 }) do
  local angle=math.rad(case[1])
  workspace.CurrentCamera.CFrame.LookVector=(-axial*math.cos(angle)+right*math.sin(angle)+v(0,.55,0)).Unit
  markers={left,rightLane}
  at(case[2],-6,23,"Oblique camera lost a gap axis at "..case[1])
  markers={rightLane,left}
  at(case[2],-6,-25,"Oblique bearing changed with marker order or axial position")
 end
 workspace.CurrentCamera.CFrame.LookVector=v(.01,1,0).Unit
 at(generic,6,23,"Nearly vertical view claimed a bearing")
 workspace.CurrentCamera.CFrame.LookVector=-axial
 at(generic,6,31.5,"Lane end claimed a perpendicular bearing")
 at(generic,8.5,0,"Warning margin claimed an in-lane bearing")
 at("Stay in the clear",0,10,"Clear gap advertised movement")
 at(generic,6,0,"Late tell advertised a bearing",13.1)
 targetSerial=0;at(generic,6,0,"Untargeted captain cue got a bearing");targetSerial=7
 left.Position+=axial
 at(generic,6,0,"Misaligned lane centers got a bearing");left.Position-=axial
 left.CFrame.RightVector=axial
 at(generic,6,0,"Crossing lanes got a bearing");left.CFrame.RightVector=right
 attributes.BossAttackStyle="CutlassBroadside";at(generic,6,0,"Other attack received siren bearing")
 attributes.BossAttackStyle="TwinSirens";markers={rightLane}
 at(nil,6,0,"Partial pair supplied guidance")
 assert(casts==before,"Siren bearing queried the world")
 print("PASS Captain bearings from yawed lane transforms and rotated camera")
end
"""

pre_gate = client.index(' if academy.aimedBossWarning and aimVisible')
gate = client.index('elapsed+=dt;if elapsed<.15', pre_gate)
patch_and_gate = client[pre_gate:client.index('\n', gate)]
sample = """
local function sampleNow(aimVisible,visible,dt,protectionRemaining)
 local elapsed,data=0,{}
 dt=dt or .016
 protectionRemaining=protectionRemaining or 0
 aimInfo.Visible=visible
""" + patch_and_gate + """
 return true
end
"""

def run(code, zone_code=zone, sample_code=sample):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", dir=root / "tests", delete=False) as f:
        f.write(setup + code + zone_code + sample_code + checks)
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
    ("local axis=marker.CFrame.RightVector", "local axis=v(1,0,0)", "Rotated warning did not use its actual width axis"),
    ("if longitudinal-lateral>.25 then", "if false then", "Rotated camera did not show the longitudinal escape"),
    ("local normal=lane.CFrame.RightVector*side", "local normal=((a.Position+b.Position)*.5-position).Unit", "Aim along long lane pointed toward midpoint"),
    ("local other=markers[3-index]", "local other=markers[1]", "Reordered lanes reversed bearing"),
    ("math.abs(localPoint.Z)<lane.Size.Z/2-1", "math.abs(localPoint.Z)<=lane.Size.Z/2", "Lane end claimed"),
    ('(along>0 and "Gap ahead-" or "Gap back-")','"Gap ahead-"',"Oblique camera lost a gap axis at 225"),
]:
    assert source.count(fragment) == 1
    control = run(source.replace(fragment, replacement))
    assert control.returncode and expected in control.stderr, control.stdout + control.stderr
    print("PASS negative control " + expected)

for control, expected in [
    (run(source, zone.replace('if bossHint then bossHint=cue end', 'if bossHint then bossHint=cue or bossHint end')),
     "Stale source retained another boss"),
    (run(source, zone.replace('if bossHint then bossHint=cue end', 'if bossHint then bossHint=source=="conductor" and bossHint or cue end')),
     "Moving Bell Cascade retained stale inside cue"),
    (run(source, sample_code=sample.replace('then academy.refreshVisibleBossCue() end', 'then end')),
     "Entering clear space did not patch the visible card"),
    (run(source.replace(' or card.serial~=academy.zoneBossSerial','')),
     "Different serial patched the card"),
    (run(source, sample_code=sample.replace('if elapsed<.15 then return end','if elapsed<.15 and cardNeverChanged then return end')),
     "Steady boss cue bypassed the regular aim budget"),
]:
    assert control.returncode and expected in control.stderr, control.stdout + control.stderr
    print("PASS negative control " + expected)
