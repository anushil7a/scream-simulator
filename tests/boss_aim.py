"""Client and server aim routing with synthetic hit volumes. Lune checks real boss geometry."""
from pathlib import Path
import subprocess, sys, tempfile
R=Path(__file__).resolve().parents[1]
bootstrap=(R/'src/ServerScriptService/Bootstrap.server.luau').read_text()
a=bootstrap.index('local function bossInBeam(')
b=bootstrap.index('local function canCapture(',a)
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
-- Explicit boxes permit deterministic overlap, limb-only and partial-cover cases.
-- The mock returns the actual surface point even for a glancing hit by a wide beam.
local bossRules={}
function bossRules.BodyHit(model,origin,direction,length,width)
 assert(math.abs(direction.Magnitude-1)<.00001 and length>=0 and width>=0)
 local enter,point,leave
 for _,part in ipairs(model.volumes) do
  local start=origin-part.Position
  local h=part.Size/2
  local first,last=0,length
  for _,axis in ipairs({"X","Y","Z"}) do
   local d=direction[axis]
   local radius=h[axis]+(axis=="Z" and 0 or width/2)
   if math.abs(d)<.000001 then
    if math.abs(start[axis])>radius then first=math.huge;break end
   else
    local near,far=(-radius-start[axis])/d,(radius-start[axis])/d
    first=math.max(first,math.min(near,far));last=math.min(last,math.max(near,far))
   end
  end
  if first<=last and (not enter or first<enter) then
   enter,leave=first,last
   local rel=start+direction*enter
   point=part.Position+V(math.clamp(rel.X,-h.X,h.X),math.clamp(rel.Y,-h.Y,h.Y),math.clamp(rel.Z,-h.Z,h.Z))
  end
 end
 return enter,point,leave
end
local torso={Position=V(0,7,12),Size=V(7,9.8,5.6)}
local model={Name="edge",volumes={torso}}
local cover=false
local rays=0
local function audible(_,origin,target,boss)
 assert(boss==model,'Wrong LOS exclusions')
 rays+=1
 return not cover
end
'''+bootstrap[a:b]+'''
local boss={root=torso,model=model,spec={scale=1.4}}
local function aim(y,length,x)return bossInBeam(boss,{},V(x or 0,y,0),V(0,0,1),length,1)end
assert(aim(7,24),'Center hit lost')
assert(aim(11.9,24),'New upper-body surface should register')
assert(aim(2.8,24),'Lower-body surface should register')
assert(not aim(15.5,24) and not aim(7,24,8),'Aim volume is too broad')
assert(not aim(7,9.1) and aim(7,9.3),'Beam length did not stop at the first surface')
local before=rays
cover=true;assert(not aim(7,24) and rays>before,'Cover should block each candidate ray')
cover=false;boss.spec.scale=nil;torso.Size=V(5,7,4)
assert(aim(7,24) and not aim(12.7,24),'Unscaled body should stay smaller')
boss.root.Position=V(0,14,24);boss.spec.scale=2.8;torso.Size=V(14,19.6,11.2)
assert(aim(14,32) and aim(23.8,32) and aim(5.6,32),'Double scale lost proportional body hits')
assert(not aim(31,32) and not aim(14,32,16),'Double scale extended off-body')
assert(not aim(14,18.3) and aim(14,18.5),'Double scale extended beam length')
cover=true;assert(not aim(14,32),'Double scale bypassed cover')
print('PASS boss body, upper/lower aim, off-body miss, clipped beam and cover')
local academy={BossRules=bossRules}
local p={Character={}}
local Players={GetPlayers=function()return {p} end}
local game={GetService=function()return {GetTagged=function()return {} end} end}
local RaycastParams={new=function()return {}end}
local Enum={RaycastFilterType={Exclude="Exclude"}}
local wallTop=11;local beamOnly=false;local surfaceOnly=false
local world={}
function world:Raycast(origin,delta,params)
 assert(params.RespectCanCollide==true and table.find(params.FilterDescendantsInstances,p.Character),"Wrong preview raycast exclusions")
 local isSurface=params.FilterDescendantsInstances[1]==p.Character
 if (beamOnly and isSurface) or (surfaceOnly and not isSurface) or delta.Z<=0 then return nil end
 local t=(10-origin.Z)/delta.Z
 if t>=0 and t<=1 and (origin+delta*t).Y<=wallTop then return {Distance=delta.Magnitude*t} end
end
local workspace=world
'''+preview+'''
local origin=V(0,5,0);local center=V(0,14,20)
local core=torso;core.Position=center
local upper=V(0,21,20)
local stats={range=32,maxRange=35,width=4.6}
assert(targetCovered(origin,core,model,upper),"Repro requires old center-based check to report cover")
assert(academy.bossBeamStatus(origin,upper,model,stats)==nil,"Exposed upper hit was labeled blocked")
wallTop=17;beamOnly=true
assert(academy.bossBeamStatus(origin,upper,model,stats)=="BEHIND COVER","Solid wall allowed the boss readout")
beamOnly=false;surfaceOnly=true
assert(academy.bossBeamStatus(origin,upper,model,stats)=="BEHIND COVER","Obscured surface looked attackable")
surfaceOnly=false;wallTop=-math.huge
assert(academy.bossBeamStatus(origin,V(20,14,20),model,stats)=="LINE UP THE BEAM","Off-beam line looked attackable")
assert(academy.bossBeamStatus(origin,upper,model,{range=15,maxRange=35,width=4.6})=="BEYOND CURRENT RANGE","Current range ignored")
assert(academy.bossBeamStatus(origin,upper,model,{range=15,maxRange=16,width=4.6})=="OUT OF MAX RANGE","Maximum range ignored")
print('PASS boss HUD partial cover, full cover, beam alignment, and exact range')
local pv=false
local Config={InArena=function()return pv end}
local function previewAttackOrigin(root)return root.Position end
local health,phase=100,"Idle"
function core:IsA(k)return k=="BasePart"end
function model:GetAttribute(k)if k=="BossHealth" then return health elseif k=="BossState" then return phase end end
function model:FindFirstChild(k)if k=="Core" then return core end end
local encounters={models={model}}
function encounters:GetChildren()return self.models end
function encounters:FindFirstChild(k)for _,boss in ipairs(self.models)do if k==boss.Name then return boss end end end
function world:FindFirstChild(k)
 if k=="ScreamSimulatorWorld" then return {FindFirstChild=function()return encounters end} end
end
local spec={id="edge",x=0,y=0,z=20,scale=2.8,radius=33,engageHeight=12,level=20}
academy.BossCatalog={Entries={spec}}
'''+client[client.index('function academy.bossInsideRing('):client.index('academy.NavigationGuide=',client.index('function academy.bossAt('))]+'''
local edgeRay={Origin=V(7.8,14,0),Direction=V(0,0,1)}
local root={Position=V(7.8,9,0)}
local edgePoint=V(7.8,9,100)
local reach={range=32,maxRange=35,width=4.6}
local function edgePick(stats)
 return academy.bossAt(academy.bossIntersection(edgeRay,100),root,edgePoint,stats)
end
local picked,reachable=edgePick(reach)
assert(picked==model and reachable,"Reachable edge hit did not show a target")
local direct={Origin=V(0,14,0),Direction=V(0,0,1)}
local directBoss,depth=academy.bossIntersection(direct,100)
assert(directBoss==model and depth==20,"Direct torso used incorrect depth")
assert(not academy.bossIntersection(direct,14.3),"Boss behind cover won camera selection")
local clippedBoss,clippedDepth=academy.bossIntersection(direct,16)
assert(clippedBoss==model and clippedDepth>14.4 and clippedDepth<16,"Torso convergence crossed cover inside the box")
local fartherCore={Position=V(0,14,24),Size=core.Size,IsA=core.IsA}
local farther={Name="later",volumes={fartherCore},GetAttribute=model.GetAttribute,FindFirstChild=function(_,id)if id=="Core" then return fartherCore end end}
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
picked,reachable=academy.bossAt(directBoss,root,edgePoint,{range=3,maxRange=3,width=1})
assert(picked==model and not reachable,"Direct target lost priority")
assert(not edgePick({range=32,maxRange=35,width=1}),"Narrow beam claimed an edge hit")
assert(not edgePick({range=14,maxRange=35,width=4.6}),"Short beam claimed an edge hit")
spec.level=95
picked,reachable=edgePick(reach)
assert(picked==model and reachable,"Reward level suppressed a reachable edge hit")
pv=true;assert(not edgePick(reach),"PvP-only exclusion was ignored");pv=false
phase="Defeated";assert(not edgePick(reach) and not academy.bossIntersection(direct,100),"Defeated boss appeared for aim");phase="Idle"
wallTop=30;assert(not edgePick(reach),"Cover admitted an edge hit");wallTop=-math.huge
spec.radius=18;assert(not edgePick(reach),"Boss outside the ring appeared for edge aim")
print("PASS reachable edge, direct priority, weak/range miss, cover and eligibility")
local eye=V(15,14,-1)
local muzzle=V(0,5,0)
local torsoRay={Origin=eye,Direction=(core.Position-eye).Unit}
local legacyPoint=eye+torsoRay.Direction*1000
assert(academy.bossBeamStatus(muzzle,legacyPoint,model,reach)=="LINE UP THE BEAM",
 "Offset camera repro did not miss with the old sky fallback")
local torsoBoss,torsoDepth=academy.bossIntersection(torsoRay,1000)
local torsoPoint=eye+torsoRay.Direction*torsoDepth
assert(torsoBoss==model and academy.bossBeamStatus(muzzle,torsoPoint,model,reach)==nil,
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

-- The hand lies outside the Core both laterally and vertically. Aim at it
-- with a narrow beam, then move it away to catch stale cached silhouettes.
local hand={Position=V(13,27,19),Size=V(2,2,4)}
model.volumes={core,hand}
local handRay={Origin=V(13,27,-5),Direction=V(0,0,1)}
local limb,aimDepth=academy.bossIntersection(handRay,100)
assert(limb==model and aimDepth==24,"Hand outside torso did not acquire exact camera depth")
local aimPoint=handRay.Origin+handRay.Direction*aimDepth
local from=V(10,18,0)
local narrow={range=32,maxRange=35,width=1}
local handContact=bossInBeam(boss,{},handRay.Origin,handRay.Direction,narrow.range,narrow.width)
assert(type(handContact)=='table' and (handContact-V(13,27,17)).Magnitude<.0001,"Hand contact lost its front surface")
local graze=bossInBeam(boss,{},V(14.25,27,-5),handRay.Direction,narrow.range,narrow.width)
assert(graze and (graze-V(14,27,17)).Magnitude<.0001,"Graze spark left the hand surface")
cover=true
assert(not bossInBeam(boss,{},handRay.Origin,handRay.Direction,narrow.range,narrow.width),"Covered hand emitted a spark")
cover=false
assert(not academy.bossBeamStatus(from,aimPoint,model,narrow)
 and bossInBeam(boss,{},from,(aimPoint-from).Unit,narrow.range,narrow.width),
 "Hand did not converge from an offset muzzle")
assert(not academy.bossIntersection(handRay,22),"Hand at the plane of cover won selection")
local _,partial=academy.bossIntersection(handRay,22.1)
assert(partial>22 and partial<22.1,"Partially exposed hand aimed beyond cover")
hand.Position=V(-13,27,19)
assert(not academy.bossIntersection(handRay,100),"Animated hand left an invisible aim volume")
print("PASS hand outside torso, offset muzzle, clipped contact and moving silhouette")

-- In overlapping reach, the first eligible contact wins, not catalog order.
spec.radius=33
local later={id="later",x=0,y=0,z=24,scale=2.8,radius=34,engageHeight=12,level=20}
encounters.models={model,farther}
for _,order in ipairs({{later,spec},{spec,later}}) do
 academy.BossCatalog.Entries=order
 fartherCore.Position=V(0,14,24)
 assert(edgePick(reach)==model,"Farther edge won in overlapping rings")
 fartherCore.Position=V(0,14,16)
 assert(edgePick(reach)==farther,"Closer edge lost in overlapping rings")
 later.radius=10
 assert(edgePick(reach)==model,"Ineligible edge stole a reachable hit")
 later.radius=34;fartherCore.Position=core.Position
 assert(edgePick(reach)==model,"Edge tie depended on catalog order")
end
print("PASS nearest eligible body edge and deterministic ties")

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
   ('if (not inPvp or spec.stadium) and academy.bossInsideRing(position,spec)','if academy.bossInsideRing(position,spec)','PvP-only exclusion was ignored'),
   ('if (not inPvp or spec.stadium) and academy.bossInsideRing(position,spec)','if 20>=spec.level and (not inPvp or spec.stadium) and academy.bossInsideRing(position,spec)','Reward level suppressed a reachable edge hit'),
   ('targetLineBlocked(origin,sample-origin,bossModel)','targetLineBlocked(origin,bossModel.volumes[1].Position-origin,bossModel)','Exposed upper hit was labeled blocked'),
   ('targetLineBlocked(origin,sample-origin,bossModel)','false','Obscured surface looked attackable'),
   ('clip=obstruction and obstruction.Distance or stats.range','clip=stats.range','Solid wall allowed the boss readout'),
   ('ray.Direction,distance,0)','ray.Direction,1000,0)','Torso convergence crossed cover inside the box'),
   ('ray.Direction,distance,0)','ray.Direction,bestEnter,0)','Farther boss changed the nearest torso depth depending on child order'),
   ('picked and enter==bestEnter and boss.Name<picked.Name','false','Exact entry tie depended on child order'),
   ('pickedDepth=(enter+leave)*.5','pickedDepth=enter==0 and 0 or (enter+leave)*.5','Camera inside a torso lost its positive forward aim'),
   ('pickedDepth=(enter+leave)*.5','pickedDepth=leave','Direct torso used incorrect depth'),
   ('depth<bestDepth or','false or','Farther edge won in overlapping rings'),
   ('depth==bestDepth and boss.Name<nearest.Name','false','Edge tie depended on catalog order'),
   ('math.max(1000,stats.maxRange),stats.width','stats.range,stats.width','Current range ignored'),
   ('direction,clip,stats.width','direction,clip,0','Reachable edge hit did not show a target'),
 ]:
  assert body.count(old)==1
  run(body.replace(old,new),failure)
