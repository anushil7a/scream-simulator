"""Actual manager/visual/style composition; mock Parts and vector arithmetic only.
CFrame orientation/rendering/physics, native scheduling, FPS and GPU costs are NOT tested.
No Roblox APIs or apps. Temporary Luau fixture removed even when a control fails.
"""
from pathlib import Path
import argparse, hashlib, subprocess, tempfile
R=Path(__file__).resolve().parents[1]
a=argparse.ArgumentParser();a.add_argument('--negative-controls',action='store_true');args=a.parse_args()
paths={k:R/'src'/v for k,v in {
 'visual':'StarterPlayer/StarterPlayerScripts/BeamVisuals.luau',
 'manager':'StarterPlayer/StarterPlayerScripts/SustainedBeams.luau',
 'style':'ReplicatedStorage/Shared/BeamStyle.luau'}.items()}
source={k:p.read_text(encoding='utf-8-sig') for k,p in paths.items()}
PRE=r'''local V={};local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end
V.__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
V.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)if type(a)=='number'then a,b=b,a end return vec(a.X*b,a.Y*b,a.Z*b)end
V.__div=function(a,b)return a*(1/b)end
function V:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
V.__index=function(a,k)if k=='Magnitude'then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)elseif k=='Unit'then return a/a.Magnitude end return V[k] end
local function typeof(v)return getmetatable(v)==V and 'Vector3' or type(v)end
local Vector3={new=vec,one=vec(1,1,1),zero=vec(0,0,0),yAxis=vec(0,1,0),zAxis=vec(0,0,1)}
-- Orientation is deliberately a stub; this is allocation/lifecycle, not geometry fidelity.
local C={};C.__mul=function(a,b)return a end
local function cf()return setmetatable({RightVector=vec(1,0,0),UpVector=vec(0,1,0)},C)end
local CFrame={new=cf,lookAt=cf,Angles=cf}
local color={};function color:Lerp()return self end
local Color3={fromRGB=function()return color end}
local Enum={Material={Neon=1},SurfaceType={Smooth=1},PartType={Cylinder=1,Ball=2}}
local workspace={};local made=0;local dead=0;local all={}
local Instance={new=function()made+=1;local p={};function p:Destroy()assert(not self.dead,'double destruction');self.dead=true;self.Parent=nil;dead+=1 end;table.insert(all,p);return p end}
'''
CHECKS=r'''
local b=B.new(Visuals.Create,Visuals.Update,Visuals.Destroy)
local now=0;local checks=0
local function check(x,m)assert(x,m);checks+=1 end
local function update(id)return b:Update(id,now,Vector3.zero,Vector3.yAxis,40,7,color,100,false)end
local function audit(reduced,viewer)
 local seen={};local n=0
 for _,entry in pairs(b.entries)do
  local r=entry.visual;Visuals.Animate(r,r.born+.6,viewer,reduced)
  check(#r.parts>=(viewer.Magnitude>180 and 0 or reduced and 4 or viewer.Magnitude>110 and 4 or 5),'core starved')
  if reduced or viewer.Magnitude>110 and viewer.Magnitude<=180 then check(#r.parts==4,'decoration retained')end
  if viewer.Magnitude>180 then check(#r.parts==0,'cull retained')end
  for _,p in ipairs(r.parts)do
   check(not seen[p] and not p.dead and p.Parent==workspace,'duplicate or stale part');seen[p]=true;n+=1
   check(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow,'cosmetic physics changed')
   check(p.Color==color and p.Transparency>=0 and p.Transparency<=1 and p.Size.X>0,'reuse properties not initialized')
  end
 end
 if not reduced and viewer.Magnitude<=110 and b.count==24 then check(n==496,'released detail budget not reusable')end
 local allocated,pooled=Visuals.Budget();check(allocated<=512 and allocated==made-dead,'cap/accounting');check(n+pooled==allocated,'pool leak or orphan')
end
for i=1,24 do check(update(i),'admit24')end
for _,entry in pairs(b.entries) do Visuals.Animate(entry.visual,now+.1,Vector3.zero,false,false) end
local localBeam=b.entries[1].visual
check(Visuals.Contact(localBeam,vec(0,20,0),now+.15,1),'Local contact rejected')
Visuals.Animate(localBeam,now+.18,Vector3.zero,false,true)
check(#localBeam.contact.parts==16,'Decorations starved confirmed hit')
check(Visuals.Budget()==512,'Confirmed hit exceeded or missed its reserved budget')
Visuals.Animate(localBeam,now+.45,Vector3.zero,false,true)
check(#localBeam.contact.parts==0,'Confirmed hit slots did not return after expiry')
check(not update(25),'manager overflow');audit(false,Vector3.zero)
local peak=Visuals.Budget();check(peak==512,'unexpected peak')
-- Direct extra rig exercises the visual module hard cap independently of manager admission.
-- This is defensive API coverage, not a claim that production admits a 25th attacker.
local extra=Visuals.Create();Visuals.Update(extra,Vector3.zero,Vector3.yAxis,40,7,color,100,false)
Visuals.Animate(extra,extra.born+.6,Vector3.zero,false)
check(Visuals.Budget()<=512 and #extra.parts==0,'hard cap exceeded');Visuals.Destroy(extra)
for cycle=1,50 do
 now+=.2;for id in pairs(b.entries)do update(id)end
 audit(true,Vector3.zero);audit(false,vec(0,0,111));audit(false,vec(0,0,181));audit(false,Vector3.zero)
 check(Visuals.Budget()==peak,'allocation grew after peak')
end
now+=.3;for id=1,12 do update(id)end
now+=.2;b:Expire(now);check(b.count==12,'expiry boundary');for id=25,36 do check(update(id),'replacement')end
audit(false,Vector3.zero);b:Clear();local x,y=Visuals.Budget();check(x==y,'clear leaked')
check(update(99),'reusable clear');audit(false,Vector3.zero);b:Destroy()
local before=made;check(not update(100) and made==before,'terminal manager recreated');b:Destroy()
Visuals.Clear();check(Visuals.Budget()==0 and dead==made,'final destruction');Visuals.Clear()
local own=1001
local crowded=B.new(Visuals.Create,Visuals.Update,Visuals.Destroy,own)
local function cast(id,t)
 return crowded:Update(id,t,Vector3.zero,Vector3.yAxis,40,7,color,100,false)
end
for id=1,24 do
 check(cast(id,id*.005),'Remote admission changed below cap')
 local rig=crowded.entries[id].visual
 Visuals.Animate(rig,rig.born+.2,Vector3.zero,false,false,true)
end
local oldest=crowded.entries[1].visual
check(not cast(31,.14),'Remote churned a full scene')
check(cast(own,.14),'Local beam was dropped at full visual capacity')
local rig=crowded.entries[own].visual
Visuals.Animate(rig,rig.born+.2,Vector3.zero,false,false)
check(#rig.parts>5 and #oldest.parts==0 and not crowded.entries[1],'Local priority did not release the last refreshed remote')
check(crowded.count==24 and Visuals.Budget()<=512,'Local priority exceeded a visual budget')
check(Visuals.Contact(rig,vec(0,20,0),rig.born+.25,21),'Local priority lost contact admission')
Visuals.Animate(rig,rig.born+.26,Vector3.zero,false,true)
check(#rig.contact.parts==16 and crowded.count==24 and Visuals.Budget()<=512,'Local priority lost its reserved hit feedback')
crowded:Destroy();Visuals.Clear()
check(Visuals.Budget()==0 and dead==made,'Priority cleanup leaked rigs')
local viewer=vec(0,20,0)
local contact=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local defended=B.new(Visuals.Create,Visuals.Update,Visuals.Destroy,1001,function()return viewer end,contact.InBeam)
local function path(id,t,x,length)
 return defended:Update(id,t,vec(x,0,0),Vector3.yAxis,length,4,color,10,false)
end
check(path(1001,.01,0,40) and path(1,.02,0,40),'Threat fixture could not set up local and incoming beams')
for id=2,23 do check(path(id,.02+id*.005,12,40),'Threat fixture missed a remote slot') end
check(not path(24,.16,0,18),'Ray continuation outside the finite beam displaced an existing visual')
check(not path("test:2001",.17,0,40),'Remote Test Beam displaced a live visual')
check(path(25,.18,0,40),'Incoming beam at capacity stayed invisible')
check(defended.count==24 and defended.entries[1001] and defended.entries[1] and not defended.entries[2],
 'Incoming beam evicted the owner, a live threat, or a fresher unrelated effect')
check(not path(26,.19,3.01,40),'Near miss displaced an existing visual')
check(path(26,.20,3,40),'Touching the beam width boundary did not admit the threat')
viewer=vec(12,20,0)
check(path(27,.21,12,40),'Threat admission used a stale defender position')
check(not defended.entries[1] and defended.entries[25] and defended.entries[4],'Victim selection did not use the latest defender position')
for id in pairs(defended.entries) do path(id,.22,12,40) end
check(not path(28,.23,12,40),'An incoming beam displaced another incoming beam with no spare slot')
check(defended.count==24,'Threat admission exceeded the cap')
-- At a full scene, protect thin shots crossing the head or feet. The
-- same cast beyond its exact taper must not win a slot over an active hit.
defended:Clear()
viewer=Vector3.zero
local function horizontal(id,t,x,y,depth,level)
 local stats=contact.Stats(level,1,false)
 return defended:Update(id,t,vec(x,y,-depth),Vector3.zAxis,stats.range,stats.width,color,level,false)
end
check(horizontal(1,.01,0,1.5,15,1),'Initial head shot missing')
for i=2,24 do check(horizontal(i,i*.01,12,0,15,1),'Crowd setup failed') end
check(not horizontal(25,.25,3,0,54,100),'Taper miss displaced another beam')
check(horizontal(25,.26,0,-1.5,15,1),'Starter shot at foot level stayed invisible')
check(defended.entries[1] and not defended.entries[2],'Starter head shot evicted ahead of a miss')
check(horizontal(26,.27,3,0,20,100),'Full-width shaft failed threat admission')
check(not horizontal(27,.28,0,2.8,15,1),'Shot above head displaced another beam')
defended:Destroy();Visuals.Clear()
check(Visuals.Budget()==0 and dead==made,'Incoming admission leaked effects')
print('PASS',checks,'composed assertions; peak',peak,'created',made,'destroyed',dead)
'''
def run(s,expected=None):
 v=s['visual'];old='require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BeamStyle"))';assert v.count(old)==1
 v=v.replace(old,'StyleSource')
 text=PRE+'\nlocal StyleSource=(function()\n'+s['style']+'\nend)()\nlocal Visuals=(function()\n'+v+'\nend)()\nlocal B=(function()\n'+s['manager']+'\nend)()\n'+CHECKS
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.beam_pool_',dir=R/'tests',encoding='utf8',delete=False)as f:f.write(text);p=Path(f.name)
 try:r=subprocess.run(['luau',str(p)],capture_output=True,text=True,timeout=30)
 finally:p.unlink()
 out=r.stdout+r.stderr
 if expected:assert r.returncode!=0 and expected in out,out;print('PASS control:',expected)
 else:assert r.returncode==0,out;print(out.strip())
run(source)
if args.negative_controls:
 for file,old,new,expected in [
  ('visual','if inUse[kind]>=limits[kind] then return end','if kind~="core" and inUse[kind]>=limits[kind] then return end','hard cap exceeded'),
  ('visual','local coreLimit,contactLimit=24*5,16','local coreLimit,contactLimit=24*5,0','Decorations starved confirmed hit'),
  ('visual','part.Parent=nil;table.insert(pool,part)','part.Parent=nil','pool leak or orphan'),
  ('visual','partKind[part]=nil;inUse[kind]-=1','partKind[part]=nil','core starved'),
  ('manager','if now>=entry.expires then','if now>entry.expires then','expiry boundary'),
  ('manager','if self.destroyed then return false end','if false then return false end','terminal manager recreated'),
  ('manager','local own=id==self.ownerId or id==self.ownerTestKey','local own=false','Local beam was dropped at full visual capacity'),
  ('manager','local own=id==self.ownerId or id==self.ownerTestKey','local own=self.ownerId~=nil','Remote churned a full scene'),
  ('manager',' and crosses(self,point,...)',' and false','Incoming beam at capacity stayed invisible'),
  ('manager','point,length,width,1,1.5)','point,length+100,width,1,1.5)','Ray continuation outside the finite beam displaced an existing visual'),
  ('manager','point,length,width,1,1.5)','point,length,width,1)','Starter shot at foot level stayed invisible'),
  ('manager','point,length,width,1,1.5)','point,length*1.1,width,1,1.5)','Taper miss displaced another beam'),
  ('manager','point and type(id)=="number" and crosses(self,point,...)','point and crosses(self,point,...)','Remote Test Beam displaced a live visual'),
  ('manager','local incoming=point~=nil and type(otherId)=="number" and crosses(self,point,rig.origin,rig.direction,rig.length,rig.width)',
   'local incoming=false','Incoming beam evicted the owner, a live threat, or a fresher unrelated effect'),
  ('manager','if (own or not incoming) and','if true and','An incoming beam displaced another incoming beam with no spare slot'),
  ('visual','for _,part in ipairs(pool) do part:Destroy() end','for _,part in ipairs(pool) do end','final destruction'),
 ]:
  assert source[file].count(old)==1,old
  s=dict(source);s[file]=s[file].replace(old,new);run(s,expected)
for k,p in paths.items():print('SHA256',k,hashlib.sha256(p.read_bytes()).hexdigest())
