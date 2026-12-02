"""Actual shared server targeting and boss body samples under vector/cover doubles."""
from pathlib import Path
import subprocess, sys, tempfile
R=Path(__file__).resolve().parents[1]
bootstrap=(R/'src/ServerScriptService/Bootstrap.server.luau').read_text()
a=bootstrap.index('local function bossInBeam(')
b=bootstrap.index('local function canCapture(',a)
rules=(R/'src/ReplicatedStorage/Shared/BossRules.luau').read_text()
client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
preview=client[client.index('function academy.previewObstruction('):client.index('local function playerTargetInfo(')]
preview+=client[client.index('function academy.bossBeamStatus('):client.index('local function bossTargetInfo(')]
body='''
local Vector3={};local mt={}
function Vector3.new(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
function mt.__add(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function mt.__sub(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
function mt.__mul(a,k)return Vector3.new(a.X*k,a.Y*k,a.Z*k)end
function mt.__index(a,k)
 if k=='Magnitude'then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)end
 if k=='Unit'then return a*(1/a.Magnitude)end
 if k=='Dot'then return function(b,c)return b.X*c.X+b.Y*c.Y+b.Z*c.Z end end
end
function mt.__div(a,k)return a*(1/k)end
local V=Vector3.new
local bossRules=(function()
'''+rules+'''
end)()
local model={Name="edge"}
local cover=false
local rays=0
local function audible(_,origin,target,boss)
 assert(boss==model,'Wrong LOS exclusions')
 rays+=1
 return not cover
end
'''+bootstrap[a:b]+'''
local boss={root={Position=V(0,7,12)},model=model,spec={scale=1.4}}
local function aim(y,length,x)return bossInBeam(boss,{},V(x or 0,y,0),V(0,0,1),length,1)end
assert(aim(7,24),'Center hit lost')
assert(aim(11.9,24),'New upper-body surface should register')
assert(aim(2.8,24),'Lower-body surface should register')
assert(not aim(15.5,24) and not aim(7,24,8),'Aim volume is too broad')
assert(not aim(7,11.9),'Raised samples bypass the clipped beam length')
local before=rays
cover=true;assert(not aim(7,24) and rays>before,'Cover should block each candidate ray')
cover=false;boss.spec.scale=nil
assert(aim(7,24) and not aim(12.7,24),'Unscaled fallback should stay smaller')
boss.root.Position=V(0,14,24);boss.spec.scale=2.8
assert(aim(14,32) and aim(23.8,32) and aim(5.6,32),'Double scale lost proportional body hits')
assert(not aim(31,32) and not aim(14,32,16),'Double scale extended off-body')
assert(not aim(14,23.9),'Double scale extended beam length')
cover=true;assert(not aim(14,32),'Double scale bypassed cover')
print('PASS boss body, upper/lower aim, off-body miss, clipped beam and cover')
local academy={BossRules=bossRules}
local p={Character={}}
local Players={GetPlayers=function()return {p} end}
local game={GetService=function()return {GetTagged=function()return {} end} end}
local RaycastParams={new=function()return {}end}
local Enum={RaycastFilterType={Exclude="Exclude"}}
local wallTop=11;local beamOnly=false
local world={}
function world:Raycast(origin,delta,params)
 assert(params.RespectCanCollide==true and table.find(params.FilterDescendantsInstances,p.Character),"Wrong preview raycast exclusions")
 if (beamOnly and params.FilterDescendantsInstances[1]==p.Character) or delta.Z<=0 then return nil end
 local t=(10-origin.Z)/delta.Z
 if t>=0 and t<=1 and (origin+delta*t).Y<=wallTop then return {Distance=delta.Magnitude*t} end
end
local workspace=world
'''+preview+'''
local origin=V(0,5,0);local center=V(0,14,20)
local core={Position=center}
local upper=V(0,21,20)
local stats={range=32,maxRange=35,width=4.6}
assert(targetCovered(origin,core,model,upper),"Repro requires old center-based check to report cover")
assert(academy.bossBeamStatus(origin,upper,model,center,2.8,stats)==nil,"Exposed upper hit was labeled blocked")
wallTop=17;beamOnly=true
assert(academy.bossBeamStatus(origin,upper,model,center,2.8,stats)=="BEHIND COVER","Solid wall allowed the boss readout")
wallTop=-math.huge
assert(academy.bossBeamStatus(origin,V(20,14,20),model,center,2.8,stats)=="LINE UP THE BEAM","Off-beam line looked attackable")
assert(academy.bossBeamStatus(origin,upper,model,center,2.8,{range=15,maxRange=35,width=4.6})=="BEYOND CURRENT RANGE","Current range ignored")
assert(academy.bossBeamStatus(origin,upper,model,center,2.8,{range=15,maxRange=16,width=4.6})=="OUT OF MAX RANGE","Maximum range ignored")
print('PASS boss HUD partial cover, full cover, beam alignment, and exact range')
local pv=false
local Config={InArena=function()return pv end}
local function previewAttackOrigin(root)return root.Position end
local health,phase=100,"Idle"
core.Size=V(14,19.6,11.2);core.CFrame={
 PointToObjectSpace=function(_,p)return p-core.Position end,
 VectorToObjectSpace=function(_,v)return v end,
}
function core:IsA(k)return k=="BasePart"end
function model:GetAttribute(k)if k=="BossHealth" then return health elseif k=="BossState" then return phase end end
function model:FindFirstChild(k)if k=="Core" then return core end end
local encounters={models={model}}
function encounters:GetChildren()return self.models end
function encounters:FindFirstChild(k)if k=="edge" then return model end end
function world:FindFirstChild(k)
 if k=="ScreamSimulatorWorld" then return {FindFirstChild=function()return encounters end} end
end
local spec={id="edge",x=0,y=0,z=20,scale=2.8,radius=33,engageHeight=12,level=20}
academy.BossCatalog={Entries={spec}}
'''+client[client.index('function academy.bossInsideRing('):client.index('academy.NavigationGuide=',client.index('function academy.bossAt('))]+'''
local edgeRay={Origin=V(7.5,14,0),Direction=V(0,0,1)}
local root={Position=V(7.5,9,0)}
local edgePoint=V(7.5,9,100)
local reach={range=32,maxRange=35,width=4.6}
local function edgePick(stats,level)
 return academy.bossAt(academy.bossIntersection(edgeRay,100),root,edgePoint,stats,level)
end
local picked,reachable=edgePick(reach,20)
assert(picked==model and reachable,"Reachable edge hit did not show a target")
local direct={Origin=V(0,14,0),Direction=V(0,0,1)}
local directBoss,depth=academy.bossIntersection(direct,100)
assert(directBoss==model and depth==20,"Direct torso used incorrect depth")
assert(not academy.bossIntersection(direct,14.3),"Boss behind cover won camera selection")
local clippedBoss,clippedDepth=academy.bossIntersection(direct,16)
assert(clippedBoss==model and clippedDepth>14.4 and clippedDepth<16,"Torso convergence crossed cover inside the box")
local fartherCore={Position=V(0,14,24),Size=core.Size,IsA=core.IsA}
fartherCore.CFrame={
 PointToObjectSpace=function(_,point)return point-fartherCore.Position end,
 VectorToObjectSpace=function(_,direction)return direction end,
}
local farther={Name="later",GetAttribute=model.GetAttribute,FindFirstChild=function(_,id)if id=="Core" then return fartherCore end end}
for _,order in ipairs({{farther,model},{model,farther}}) do
 encounters.models=order
 local nearest,nearestDepth=academy.bossIntersection(direct,100)
 assert(nearest==model and nearestDepth==20,"Farther boss changed the nearest torso depth depending on child order")
end
fartherCore.Position=core.Position
for _,order in ipairs({{farther,model},{model,farther}}) do
 encounters.models=order
 assert(academy.bossIntersection(direct,100)==model,"Exact entry tie depended on child order")
end
encounters.models={model}
local inside={Origin=V(0,14,21),Direction=V(0,0,1)}
local insideBoss,insideDepth=academy.bossIntersection(inside,100)
assert(insideBoss==model and insideDepth>0 and insideDepth<4.6,"Camera inside a torso lost its positive forward aim")
local beforeSolid,beforeSolidDepth=academy.bossIntersection(inside,.015)
assert(beforeSolid==model and beforeSolidDepth>0 and beforeSolidDepth<.015,"Camera inside a torso pointed through nearby cover")
picked,reachable=academy.bossAt(directBoss,root,edgePoint,{range=3,maxRange=3,width=1},1)
assert(picked==model and not reachable,"Direct target lost priority")
assert(not edgePick({range=32,maxRange=35,width=1},20),"Narrow beam claimed an edge hit")
assert(not edgePick({range=15,maxRange=35,width=4.6},20),"Short beam claimed an edge hit")
assert(not edgePick(reach,19),"Locked boss appeared for edge aim")
pv=true;assert(not edgePick(reach,20),"PvP-only exclusion was ignored");pv=false
phase="Defeated";assert(not edgePick(reach,20) and not academy.bossIntersection(direct,100),"Defeated boss appeared for aim");phase="Idle"
wallTop=30;assert(not edgePick(reach,20),"Cover admitted an edge hit");wallTop=-math.huge
spec.radius=18;assert(not edgePick(reach,20),"Boss outside the ring appeared for edge aim")
print("PASS reachable edge, direct priority, weak/range miss, cover and eligibility")
local eye=V(15,14,-1)
local muzzle=V(0,5,0)
local torsoRay={Origin=eye,Direction=(core.Position-eye).Unit}
local legacyPoint=eye+torsoRay.Direction*1000
assert(academy.bossBeamStatus(muzzle,legacyPoint,model,core.Position,spec.scale,reach)=="LINE UP THE BEAM",
 "Offset camera repro did not miss with the old sky fallback")
local torsoBoss,torsoDepth=academy.bossIntersection(torsoRay,1000)
local torsoPoint=eye+torsoRay.Direction*torsoDepth
assert(torsoBoss==model and academy.bossBeamStatus(muzzle,torsoPoint,model,core.Position,spec.scale,reach)==nil,
 "Camera ray through torso did not converge from the muzzle")
boss.root.Position=core.Position
cover=false
assert(not bossInBeam(boss,{},muzzle,(legacyPoint-muzzle).Unit,reach.range,reach.width)
 and bossInBeam(boss,{},muzzle,(torsoPoint-muzzle).Unit,reach.range,reach.width),
 "Torso depth did not fix the original server beam miss")
local offDirection=(core.Position+V(4,0,0)-eye).Unit
local _,offDepth=academy.bossIntersection({Origin=eye,Direction=offDirection},1000)
assert(offDepth and (eye+offDirection*offDepth-core.Position).Magnitude>1,"Off-center aim snapped to torso center")
assert(not academy.bossIntersection(edgeRay,1000),"Camera ray outside torso acquired an aim point")
print("PASS torso depth fixes offset muzzle aim without widening the ray or bypassing cover")

'''
assert 'bosses:CanHit(boss,ctx.player,now) and bossInBeam(' in bootstrap
assert 'bosses:CanHit(boss,p,now) and bossInBeam(' in bootstrap
def run(source, failure=None):
 with tempfile.NamedTemporaryFile(mode='w',dir=R/'tests',prefix='tmp_boss_aim_',suffix='.luau',delete=False) as f:
  f.write(source);path=Path(f.name)
 try:result=subprocess.run(['luau',str(path)],cwd=R,capture_output=True,text=True)
 finally:path.unlink()
 output=result.stdout+result.stderr
 if failure:
  assert result.returncode and failure in output,output
  print('PASS negative control:',failure)
 else:
  assert result.returncode==0,output
  print(output.strip())

run(body)
if '--negative-controls' in sys.argv:
 for old,new,failure in [
   ('if picked or not root then return picked end','if true then return picked end', 'Reachable edge hit did not show a target'),
   ('and (not inPvp or spec.stadium) and academy.bossInsideRing(position,spec)','and academy.bossInsideRing(position,spec)','PvP-only exclusion was ignored'),
   ('workspace:Raycast(origin,sample-origin,params)','workspace:Raycast(origin,corePosition-origin,params)','Exposed upper hit was labeled blocked'),
   ('clip=obstruction and obstruction.Distance or stats.range','clip=stats.range','Solid wall allowed the boss readout'),
   ('pickedDepth=math.clamp(torso,forward,math.max(forward,leave-.01))','pickedDepth=torso','Torso convergence crossed cover inside the box'),
   ('local enter,leave=0,distance','local enter,leave=0,bestEnter','Farther boss changed the nearest torso depth depending on child order'),
   ('local winsTie=picked and enter==bestEnter and boss.Name<picked.Name','local winsTie=false','Exact entry tie depended on child order'),
   ('local forward=math.max(enter,math.min(.02,leave*.5))','local forward=enter','Camera inside a torso lost its positive forward aim'),
 ]:
  assert body.count(old)==1
  run(body.replace(old,new),failure)
