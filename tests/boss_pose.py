"""Actual renderer/motion/controller with numeric CFrame and Instance doubles.
No Studio, network timing or mobile GPU claim.
"""
import ast,re,subprocess,tempfile
from pathlib import Path
R=Path(__file__).resolve().parents[1]
tree=ast.parse((R/'tests/boss_visuals.py').read_text())
pre=next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='pre' for t in n.targets))
start=pre.index('local CF=');end=pre.index('Color3=',start)
cf=r'''
local CF={};CF.__index=CF
local function frame(p,r,u,b)return setmetatable({Position=p,r=r,u=u,b=b},CF)end
local function v(x,y,z)return Vector3.new(x,y,z)end
function CF:VectorToWorldSpace(x)return self.r*x.X+self.u*x.Y+self.b*x.Z end
CF.__mul=function(a,b)
 return frame(a.Position+a:VectorToWorldSpace(b.Position),a:VectorToWorldSpace(b.r),a:VectorToWorldSpace(b.u),a:VectorToWorldSpace(b.b))
end
CF.__eq=function(a,b)
 return (a.Position-b.Position).Magnitude==0 and (a.r-b.r).Magnitude==0
  and (a.u-b.u).Magnitude==0 and (a.b-b.b).Magnitude==0
end
function CF:Inverse()
 local r=v(self.r.X,self.u.X,self.b.X);local u=v(self.r.Y,self.u.Y,self.b.Y);local b=v(self.r.Z,self.u.Z,self.b.Z)
 local f=frame(v(0,0,0),r,u,b);f.Position=f:VectorToWorldSpace(-self.Position);return f
end
function CF:ToObjectSpace(other)return self:Inverse()*other end
local lerps=0
function CF:Lerp(other,t)lerps+=1;return frame(self.Position+(other.Position-self.Position)*t,self.r+(other.r-self.r)*t,self.u+(other.u-self.u)*t,self.b+(other.b-self.b)*t)end
CFrame={new=function(x,y,z,...)
 local p=type(x)=='table' and x or v(x or 0,y or 0,z or 0);local m={...}
 if #m==9 then return frame(p,v(m[1],m[4],m[7]),v(m[2],m[5],m[8]),v(m[3],m[6],m[9]))end
 return frame(p,v(1,0,0),v(0,1,0),v(0,0,1))
end,fromMatrix=frame}
CFrame.Angles=function(x,y,z)
 local sx,cx,sy,cy,sz,cz=math.sin(x),math.cos(x),math.sin(y),math.cos(y),math.sin(z),math.cos(z)
 return frame(v(0,0,0),v(1,0,0),v(0,cx,sx),v(0,-sx,cx))*frame(v(0,0,0),v(cy,0,-sy),v(0,1,0),v(sy,0,cy))*frame(v(0,0,0),v(cz,sz,0),v(-sz,cz,0),v(0,0,1))
end
CFrame.identity=CFrame.new()
'''
pre=pre[:start]+cf+pre[end:]
pre=pre.replace('local o={ClassName=class}','local o={ClassName=class,IsA=function(self,c)return c==self.ClassName or c=="BasePart" end}')
data=(R/'src/ReplicatedStorage/Shared/BossVisualData.luau').read_text()
render=(R/'src/StarterPlayer/StarterPlayerScripts/BossAppearance.luau').read_text().split('local Appearance=',1)[1]
motion=(R/'src/ReplicatedStorage/Shared/BossPose.luau').read_text()
controller=(R/'src/StarterPlayer/StarterPlayerScripts/BossVisualController.luau').read_text()
patterns=(R/'src/ReplicatedStorage/Shared/BossPatterns.luau').read_text()
service=(R/'src/ServerScriptService/BossService.luau').read_text()
nameplate_heights=re.search(r'local nameplateHeight=\{[^}]*\}',service).group()
checks=r'''
local function same(a,b)return (a.Position-b.Position).Magnitude<.00001 and (a.r-b.r).Magnitude<.00001 and (a.u-b.u).Magnitude<.00001 end
local function model(center)
 local m={Parent=true,WorldPivot=CFrame.new(center)}
 function m:SetAttribute(k,value)self[k]=value end
 function m:GetDescendants()local out={};for _,p in ipairs(created)do if p.Parent==self then table.insert(out,p)end end;return out end
 function m:PivotTo(target)local delta=target*self.WorldPivot:Inverse();for _,p in ipairs(self:GetDescendants())do p.CFrame=delta*p.CFrame end;self.WorldPivot=target end
 function m:Destroy()for _,p in ipairs(self:GetDescendants())do p.Parent=nil end;self.Parent=nil end
 return m
end
-- The stable level-70 key now contains the Seagull Captain, not the retired coil.
local names={};local nativeBudget=0
for _,e in ipairs(Data.leviathan)do
 names[e.name]=(names[e.name] or 0)+1
 nativeBudget+=e.kind=='Surface' and #e.triangles*2 or 1
end
for _,name in ipairs({'CaptainCoat','GullHead','HookedBeak','TricornFront','SirenHorn','CaptainHook','CaptainPeg','CutlassBlade'})do
 check(names[name]~=nil,'Seagull signature absent '..name)
end
check(names.SirenHorn==2 and names.SirenDriver==2,'paired sirens missing')
check(not names.LowerJaw and not names.DorsalFin,'retired sea creature leaked')
check(nativeBudget<=435,'Seagull exceeded old budget')
check(Motion.Group('leviathan','CutlassBlade',-1)=='armL','cutlass not attached to arm')
do
 local weapon={}
 for _,e in ipairs(Data.leviathan) do
  if e.name:sub(1,7)=='Cutlass' then
   check(Motion.Group('leviathan',e.name,-1)=='armL','weapon split across arm groups')
   weapon[e.name]=e
  elseif e.name=='CaptainHand' then weapon.palm=e end
 end
 local function center(e)return v(table.unpack(e.position))end
 local function axis(e)return v(e.rotation[1],e.rotation[4],e.rotation[7])end
 local palm=center(weapon.palm)
 local direction=axis(weapon.CutlassGrip)
 local function offset(point)
  local d=point-palm
  return d-direction*d:Dot(direction)
 end
 for _,piece in ipairs({'CutlassGrip','CutlassGuard','CutlassSocket','CutlassFerrule'}) do
  check(offset(center(weapon[piece])).Magnitude<.001,'Captain hilt off center')
 end
 check(math.abs(axis(weapon.CutlassGuard):Dot(direction))<.001,'Captain guard skewed')
 local verts=weapon.CutlassBlade.vertices
 check(#verts==9 and #weapon.CutlassBlade.triangles==14,'Captain blade lost its solid bevel')
 local function point(i)return v(table.unpack(verts[i]))end
 for _,i in {1,5} do
  for j=i,i+1 do
   check(offset((point(j)+point(j+2))*.5).Magnitude<.001,'Captain blade crooked')
   check((point(j)-point(j+2)).Magnitude>.15,'Captain blade went flat')
  end
 end
 check(offset(point(9)).Magnitude<.001 and (point(9)-palm):Dot(direction)>2.3,'Captain point missed grip axis')
end
local sickleParts,sickleNames=0,{}
for _,entry in ipairs(Data.metronome) do
 if entry.name=='CrescentBlade' or entry.name:sub(1,6)=='Sickle' then
  sickleNames[entry.name]=true
  check(Motion.Group('metronome',entry.name,.9)=='armL','sickle component split across arms: '..entry.name)
  sickleParts+=entry.kind=='Surface' and #entry.triangles*2 or 1
  if entry.name=='CrescentBlade' then
   local minZ,maxZ=math.huge,-math.huge
   for _,point in ipairs(entry.vertices) do
    check(point[1]<-3,'sickle blade crosses back over the shins')
    minZ,maxZ=math.min(minZ,point[3]),math.max(maxZ,point[3])
   end
   check(maxZ-minZ>1.2,'sickle blade has no depth in profile')
  end
 end
end
for _,name in ipairs({'SickleHandle','SickleGrip','SickleFerrule','CrescentBlade','SickleEdge'}) do
 check(sickleNames[name],'missing sickle component: '..name)
end
check(sickleParts<=65,'sickle exceeded its focused visual budget')
check(Motion.Group('leviathan','CaptainHook',2)=='armR','hook not attached to arm')
check(Motion.Group('leviathan','CaptainPeg',1)=='legR','peg gait not grouped')
check(Motion.Group('leviathan','SirenHorn',2)=='sirens','horn windup missing')
check(not same(Motion.Pose('leviathan','sirens',10,'Windup',1,1.4,false),CFrame.identity),'horn windup is static')
check(same(Motion.Pose('leviathan','sirens',10,'Windup',1,1.4,true),CFrame.identity),'reduced effects retained cosmetic pose (horn windup)')
local baton,glove={},nil
for _,entry in ipairs(Data.conductor) do
 if entry.name:sub(1,5)=='Baton' then baton[entry.name]=entry end
 if entry.name=='Glove' and entry.position[1]>0 then glove=entry end
end
local grip=baton.BatonGrip
check(grip~=nil and baton.BatonCollar~=nil and baton.BatonShaft~=nil and baton.BatonTip~=nil,'Conductor sweep has no complete baton')
local size=2.8
local hand=CFrame.new(v(table.unpack(glove.position))*size)
local gripCenter=CFrame.new(v(table.unpack(grip.position))*size)
check((gripCenter.Position-hand.Position).Magnitude<.16*size,'Baton grip is outside the glove')
local cast={style='BatonSweep',serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
for _,entry in pairs(baton) do
 local group=Motion.Group('conductor',entry.name,entry.position[1],entry.position[2])
 check(group=='armR','Baton part detached from the right arm')
 for _,sample in ipairs({{'Idle',0},{'Moving',.2},{'Windup',.4},{'Windup',1.7},{'Recovery',.12},{'Recovery',.5}}) do
  local phase,age=sample[1],sample[2]
  local now=(phase=='Recovery' and 102 or 100)+age
  local arm=Motion.Pose('conductor','armR',now,phase,age,size,false,cast)
  local held=Motion.Pose('conductor',group,now,phase,age,size,false,cast)
  check(same(arm,held),'Baton did not follow the glove')
  check(same(Motion.Pose('conductor',group,now,phase,age,size,true,cast),CFrame.identity),'Reduced Effects moved the baton')
 end
end

local function batonTip(age,attack,reduced)
 local pose=Motion.Pose('conductor','armR',102+age,'Recovery',age,size,reduced,attack)
 return (pose*CFrame.new(v(table.unpack(baton.BatonTip.position))*size)).Position
end
local contact=batonTip(.105,cast,false)
check(contact.Y>=2 and contact.Y<=6 and math.abs(contact.X)<=7.5
 and contact.Z>=-10.5 and contact.Z<=-3.5,'Conductor baton missed the sweep at avatar height')
for i=0,60 do
 check(batonTip(i/100,cast,false).Y>0,'Conductor baton penetrated the stage during recovery')
end
local moves={
 aurelia={'AnthemLanes','TridentThrust','armL','armL'},
 typhon={'TremorCross','TremorSlam','armR','armL'},
 metronome={'PendulumSweep','ResonanceKick','pendulum','legL'},
 golem={'FaultLine','WooferSlam','armR','armL'},
 ignis={'OrganFlames','Backdraft','armR','armL'},
 leviathan={'TwinSirens','CutlassBroadside','sirens','armL'},
 conductor={'BellCascade','BatonSweep','bell1','armR'},
}
-- Check the telescoping Golem speaker as an assembly. Its lower box must
-- overlap the fixed headband while avoiding the rolling shoulder grille.
do
 local band,ear,grille
 for _,part in Data.golem do
  if part.name=='HeadphoneBand' then band=part end
  if part.name=='EarSpeaker' and part.position[1]>0 and part.position[2]<8 then ear=part end
  if part.name=='ShoulderGrille' and part.position[1]>0 then grille=part end
 end
 assert(band and ear and grille)
 for _,side in {-1,1} do
  local group=side<0 and 'earL' or 'earR'
  for _,name in {'EarSpeaker','EarDriver','EarCone','EarPilot','SpeakerRail'} do
   check(Motion.Group('golem',name,side,7)==group,'Split speaker cabinet: '..name)
  end
  for _,style in {'FaultLine','WooferSlam','QuarryBreak'} do
   local cast={style=style,startAt=100,attackAt=102,serial=3,impactAt=102,impactSerial=3,recovery=.6}
   for frame=0,120 do
    local state=frame<60 and 'Windup' or 'Recovery'
    local t=frame<60 and frame/30 or (frame-60)/100
    local function pose(key)
     return Motion.Pose('golem',key,(frame<60 and 100 or 102)+t,state,t,1,false,cast)
    end
    local localEar=pose('body'):ToObjectSpace(pose(group))
    local x,y,z=table.unpack(ear.position)
    local center=(localEar*CFrame.new(side*x,y,z)).Position
    for i,k in {'X','Y','Z'} do
     check(math.abs(center[k]-band.position[i])<(ear.size[i]+band.size[i])*.5-.05,'Floating Golem speaker')
    end
    local arm=pose('body'):ToObjectSpace(pose(side<0 and 'armL' or 'armR'))
    local gx,gy,gz=table.unpack(grille.position)
    for _,dx in {-1,0,1} do for _,dy in {-1,0,1} do
     local p=(arm*CFrame.new(side*gx+dx*grille.size[1]/2,gy+dy*grille.size[2]/2,gz)).Position-center
     check(math.abs(p.X)>ear.size[1]/2 or math.abs(p.Y)>ear.size[2]/2 or math.abs(p.Z)>ear.size[3]/2,
      'Grille crossed Golem ear speaker')
    end end
   end
  end
 end
end
for _,pair in {{'ignis','skirt',{'SkirtArmor','SkirtTrim','SkirtLine'}},
 {'aurelia','cape',{'IvoryCape','CapePiping'}},{'aurelia','tabard',{'TabardBraid','TabardFlame','IvoryTabard'}},
 {'typhon','fringe',{'ArmoredFringe'}}} do
 local id,group,parts=table.unpack(pair)
 for _,name in parts do check(Motion.Group(id,name,0)==group,'Split cloth trim '..name) end
 local cast={style=moves[id][2],startAt=100,attackAt=102,serial=3,impactAt=102,impactSerial=3,recovery=.6}
 local function get(key,reduced) return Motion.Pose(id,key,102.105,'Recovery',.105,1,reduced,cast) end
 check(same(get(group,true),CFrame.identity),'Quiet costume moved')
 local localPose=get('body'):ToObjectSpace(get(group))
 check(localPose.u.Z*(group=='cape' and -1 or 1)>.18,'Cloth swung through the knees '..group)
end
-- The moving rigs face -Z and patrol at two studs per second. Check both
-- plants against that world travel, not just the local height of a boot.
local beats={metronome=.79,aurelia=.82,typhon=1.12,golem=1.06,ignis=.73,leviathan=.93,conductor=.84}
for id,period in pairs(beats) do
 local function motion(key,state,time)
  return Motion.Pose(id,key,100+time,state,time,2.8,false)
 end
 for _,side in {-1,1} do
  local arm=side<0 and 'armL' or 'armR'
  local leg=side<0 and 'legL' or 'legR'
  for _,name in {'BootTrim','GreaveTrim','ShinPlate'} do
   check(Motion.Group(id,name,side,1)==leg,name..' lost its leg')
  end
  for _,name in {'CuffTrim','DrumLug','ArmInlay','KnuckleTrim'} do
   check(Motion.Group(id,name,side,4)==arm,name..' lost its arm')
  end
  local function shoulder(state,t)
   return motion('body',state,t):ToObjectSpace(motion(arm,state,t))
  end
  check(not same(shoulder('Idle',.45),shoulder('Idle',1.12)),id..' has a frozen idle gesture')
  check(not same(shoulder('Moving',period),shoulder('Moving',period*2)),id..' dropped the gesture during patrol')
  check(same(motion(leg,'Idle',1),CFrame.identity),id..' shuffled while stationary')
  local plant=period*(side<0 and 1 or 1.5)
  local planted=motion(leg,'Moving',plant).Position
  for sample=1,10 do
   local dt=period*sample/20
   local foot=motion(leg,'Moving',plant+dt).Position
   check((foot-v(0,0,2*dt)-planted).Magnitude<.0001,id..' slid through a planted step')
  end
  local heel=motion(leg,'Moving',plant+.6*period).Position
  local toe=motion(leg,'Moving',plant+.9*period).Position
  check(heel.Y>0 and toe.Y>0 and heel.Z>toe.Z,id..' swing moved backward')
  check(same(motion(leg,'Moving',plant),motion(leg,'Moving',plant+period)),id..' stride loop jumped')
  local swing=motion(leg,'Moving',plant+.75*period)
  check(math.abs(swing.r.Z)>.02,id..' advancing foot never turned outward')
  check(math.abs(motion(leg,'Moving',plant+.25*period).r.Z)<.00001,id..' rotating foot during planted stance')
  local a,b=motion(arm,'Idle',.72),motion(arm,'Idle',1.17)
  check(math.abs(a.b.X)+math.abs(b.b.X)>.005,id..' idle guard missing a second axis')
 end
 for _,style in {moves[id][1],moves[id][2],Patterns.Build(id,5,0,10,38,4).style} do
  local cast={style=style,startAt=100,attackAt=102,serial=3,impactAt=102,impactSerial=3,recovery=.6}
  local base=Motion.Pose(id,'body',100.72,'Windup',.72,2.8,false,cast)
  local hip=({metronome=3.5,aurelia=3.1,typhon=3.1,golem=3.45,ignis=3.1,leviathan=2.7,conductor=3.3})[id]*2.8
  local height=(base*CFrame.new(0,hip,0)).Position.Y
  check(height<hip-.08,style..' lacks a weight shift before the tell')
  local upright=Motion.Pose(id,'body',102.5,'Recovery',.5,2.8,false,cast)
  check((upright*CFrame.new(0,hip,0)).Position.Y>hip,style..' lost the recovery recoil')
 end
end
-- Verify timing, canceled casts and distinct anticipation and contact silhouettes with actual source.
for id,move in pairs(moves) do
 for _,strideAge in {.5,.916667,1.43333,1.68333,1.716667,1.73333,2.6} do
  local cast={style=move[1],startAt=100,attackAt=102,approachAt=100-strideAge,serial=5,impactSerial=4,recovery=.6}
  for _,group in {"body","armL","armR","legL","legR",move[3],move[4]} do
   local arriving=Motion.Pose(id,group,100,"Moving",strideAge,2.8,false)
   local function tell(t)
    return Motion.Pose(id,group,100+t,"Windup",t,2.8,false,cast)
   end
   check(same(arriving,tell(0)),id.." snapped at patrol to windup "..group)
   check(same(tell(.07),Motion.Pose(id,group,100.07,"Recovery",0,2.8,false,cast)),id.." canceled into a different pose")
   check(same(Motion.Pose(id,group,100,"Windup",0,2.8,true,cast),CFrame.identity),"Reduced approach retained stride")
   local settled=tell(.32)
   cast.approachAt=nil
   check(same(settled,tell(.32)),id.." prior motion overran the warning")
   cast.approachAt=100-strideAge
  end
 end
 local function attack(style,serial)
  return {style=style,serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=serial,recovery=.66}
 end
 local range,melee=attack(move[1],3),attack(move[2],3)
 local function get(group,now,state,age,data)
  return Motion.Pose(id,group,now,state,age,1.4,false,data)
 end
 local variant=attack(Patterns.Build(id,5,0,10,38,4).style,3)
 for i,cast in ipairs({range,melee,variant}) do
  local key=i==3 and 'armR' or move[i+2]
  local ready=get(key,102,'Windup',2,cast)
  local drawn=get('armR',101.72,'Windup',1.72,cast)
  check(not same(drawn,get('armR',102,'Windup',2,cast)),id..' froze during the final anticipation beat')
  local canceled=attack(cast.style,2)
  check(same(drawn,get('armR',101.72,'Recovery',0,canceled)),id..' late cancel lost the gathered pose')
  check(same(drawn,get('armR',101.72,'Windup',1.72,cast)),id..' readiness relies on client frame history')
  check(same(Motion.Pose(id,'armR',101.72,'Windup',1.72,1.4,true,cast),CFrame.identity),'Quiet guard moved')
  check(not same(get(key,100,'Windup',0,cast),ready),id..' windup silhouette static '..cast.style)
  check(same(ready,get(key,102,'Recovery',0,cast)),id..' pose jumps at state seam')
  check(not same(ready,get(key,102.105,'Recovery',.105,cast)),id..' confirm delivered no follow-through')
  check(not same(get(key,102.105,'Recovery',.105,cast),get(key,102.105,'Recovery',.105,attack(cast.style,2))),id..' stale impact replayed')
  check(same(get('body',102.66,'Recovery',.66,cast),CFrame.identity),id..' recovery does not settle')
  check(same(get('body',100.65,'Recovery',.35,attack(cast.style,2)),CFrame.identity),id..' canceled cast does not settle')
 end
 check(not same(get('body',101.8,'Windup',1.8,range),get('body',101.8,'Windup',1.8,melee)),id..' both attacks use same body animation')
 for _,prior in {range,melee} do
  check(not same(get('body',101.8,'Windup',1.8,variant),get('body',101.8,'Windup',1.8,prior)),id..' variant reused a tell')
  check(not same(get('body',102.105,'Recovery',.105,variant),get('body',102.105,'Recovery',.105,prior)),id..' variant reused an impact')
 end
 local early=attack(move[2],2)
 check(same(get('body',100.3,'Windup',.3,early),get('body',100.3,'Recovery',0,early)),id..' early canceled cast jumps through full tell')
end
-- Align the two mouth centers and their forward projections with their own lanes.
local sirenScale=2.8
local sirenCast={style='TwinSirens',serial=3,startAt=100,attackAt=102.25,impactAt=102.25,impactSerial=3,recovery=.6}
local twin=Patterns.Build('leviathan',1,0,-6,38,4)
check(twin.style==sirenCast.style and #twin.shapes==2,'Twin Sirens fixture needs two committed lanes')
local function checkSirenPose(state,now,stateAt)
 local pose=Motion.Pose('leviathan','sirens',now,state,now-stateAt,sirenScale,false,sirenCast)
 local axis=pose:VectorToWorldSpace(v(0,0,-1))
 for _,side in ipairs({-1,1}) do
  local center,count=v(0,0,0),0
  for _,entry in ipairs(Data.leviathan) do
   if entry.name=='SirenLip' and entry.position[1]*side>0 then
    check(Motion.Group('leviathan',entry.name,entry.position[1])=='sirens','Siren lip detached from the horn')
    center+=v(table.unpack(entry.position));count+=1
   end
  end
  check(count==8,'Twin Sirens fixture needs a complete lip ring per horn')
  local mouth=(pose*CFrame.new(center*(sirenScale/count))).Position
  local lane=twin.shapes[side==-1 and 2 or 1]
  check(axis.Z<0,'Twin Sirens horn no longer points forward')
  -- Use the far end of this negative-Z lane with a small boundary-rounding inset.
  local farZ=lane.z-lane.length/2+1e-6
  for _,distance in ipairs({0,(farZ-mouth.Z)/axis.Z}) do
   local point=mouth+axis*distance
   check(Patterns.Contains(lane,point.X,point.Z),'Twin Sirens '..state..' projects outside its marked lane')
  end
 end
end
checkSirenPose('Windup',102,100)
checkSirenPose('Recovery',102.355,102.25)

-- The forward tip of the confirmed broadside should land in its marked strip.
local broadside={style='CutlassBroadside',serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
local function cutlassTip(age,timing,reduced)
 local scale=2.8
 local pose=Motion.Pose('leviathan','armL',102+age,'Recovery',age,scale,reduced,timing)
 local tip=v(0,0,math.huge)
 for _,entry in ipairs(Data.leviathan) do
  if entry.name=='CutlassBlade' then
   for _,vertex in ipairs(entry.vertices) do
    local p=(pose*CFrame.new(v(table.unpack(vertex))*scale)).Position
    if p.Z<tip.Z then tip=p end
   end
  end
 end
 return tip
end
local cutlassImpact=cutlassTip(.105,broadside,false)
check(cutlassImpact.Z>=-10.5,'Captain cutlass overshoots the broadside warning')
check(cutlassImpact.Z<=-9 and math.abs(cutlassImpact.X)<=12 and cutlassImpact.Y>0 and cutlassImpact.Y<6,
 'Captain cutlass does not strike through the marked strip at avatar height')
for i=0,math.round(broadside.recovery*100) do
 check(cutlassTip(i/100,broadside,false).Z>=-10.5,'Captain cutlass overshoots the broadside warning')
end
local abortedBroadside=table.clone(broadside);abortedBroadside.impactSerial=2
check((cutlassTip(.105,abortedBroadside,false)-cutlassImpact).Magnitude>2,'Canceled broadside played the confirmed strike')
check((cutlassTip(.105,broadside,true)-cutlassImpact).Magnitude>2,'Reduced Effects retained the broadside strike')

-- Keep the chest speaker seated while preserving its windup compression.
local function wooferOffset(style,state,now,stateAt,serial,reduced)
 local scale=2.8
 local attack={style=style,serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=serial,recovery=.6}
 local body=Motion.Pose('golem','body',now,state,now-stateAt,scale,reduced,attack)
 local speaker=Motion.Pose('golem','woofer',now,state,now-stateAt,scale,reduced,attack)
 return body:ToObjectSpace(speaker).Position.Z
end
for _,style in ipairs({'FaultLine','WooferSlam'}) do
 local tell=wooferOffset(style,'Windup',101.9,100,0,false)
 check(tell>.25,'Golem speaker windup lost its retraction')
 for i=0,60 do
  local z=wooferOffset(style,'Recovery',102+i/100,102,3,false)
  check(z>=-.0001 and z<=tell+.0001,'Golem speaker separated from the chest')
 end
 check(math.abs(wooferOffset(style,'Recovery',102.105,102,3,false))<.0001,
  'Golem speaker did not return to its mount on impact')
 check(wooferOffset(style,'Recovery',102.105,102,2,false)>0,
  'Canceled Golem attack snapped to the impact pose')
 check(math.abs(wooferOffset(style,'Recovery',102.105,102,3,true))<.0001,
  'Reduced Effects moved the Golem speaker')
end

do
 local cast={style='WooferSlam',serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
 local scale=2.8
 local parts={armL={},armR={}}
 for _,entry in ipairs(Data.golem) do
  if entry.name=='Fist' or entry.name=='Knuckle' then
   local x,y,z=table.unpack(entry.position)
   local group=Motion.Group('golem',entry.name,x,y)
   check(entry.kind=='Block' and parts[group],'Golem fist detached from its arm')
   local frame=CFrame.new(x*scale,y*scale,z*scale,table.unpack(entry.rotation))
   for _,dx in ipairs({-1,1}) do
    for _,dy in ipairs({-1,1}) do
     for _,dz in ipairs({-1,1}) do
      table.insert(parts[group],frame*CFrame.new(dx*entry.size[1]*scale/2,dy*entry.size[2]*scale/2,dz*entry.size[3]*scale/2))
     end
    end
   end
  end
 end
 local function lowestPoint(group,state,age,attack,reduced)
  local now=(state=='Windup' and 100 or 102)+age
  local pose=Motion.Pose('golem',group,now,state,age,scale,reduced,attack)
  local lowest
  for _,corner in ipairs(parts[group]) do
   local point=(pose*corner).Position
   if not lowest or point.Y<lowest.Y then lowest=point end
  end
  return lowest
 end
 for _,group in ipairs({'armL','armR'}) do
  local contact=lowestPoint(group,'Recovery',.105,cast,false)
  check(contact.Y<.35 and contact.Z<-4 and math.sqrt(contact.X^2+contact.Z^2)<12,
   'Golem slam fists missed the marked ground at confirmed impact')
  local canceled=table.clone(cast);canceled.impactSerial=2
  check(lowestPoint(group,'Windup',1.9,cast,false).Y>12
   and lowestPoint(group,'Recovery',.105,canceled,false).Y>5
   and lowestPoint(group,'Recovery',.105,cast,true).Y>5
   and lowestPoint(group,'Recovery',.6,cast,false).Y>5,'Golem slam showed false contact outside impact')
  for step=0,120 do
   local age=step/200
   check(lowestPoint(group,'Recovery',age,cast,false).Y>-.04,'Golem slam fist penetrated the floor')
   local leg=group=='armL' and 'legL' or 'legR'
   check(same(Motion.Pose('golem',leg,102+age,'Recovery',age,scale,false,cast),CFrame.identity),
    'Golem slam moved a planted foot')
   local shoulder=CFrame.new((group=='armL' and -2.1 or 2.1)*scale,6.05*scale,0)
   local body=Motion.Pose('golem','body',102+age,'Recovery',age,scale,false,cast)
   local arm=Motion.Pose('golem',group,102+age,'Recovery',age,scale,false,cast)
   check(((body*shoulder).Position-(arm*shoulder).Position).Magnitude<.00001,
    'Golem slam detached an arm from its shoulder')
  end
 end
end

local slam={style='TremorSlam',serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
local function maceTip(state,time,stateAt,timing,reduced)
 local scale=2.8
 local leftTip,rightTip=math.huge,math.huge
 for _,entry in ipairs(Data.typhon) do
  if entry.name=='MaceSpikes' then
   local x=entry.vertices[1][1]
   local group=Motion.Group('typhon',entry.name,x)
   local pose=Motion.Pose('typhon',group,time,state,time-stateAt,scale,reduced,timing)
   for _,vertex in ipairs(entry.vertices) do
    local tip=(pose*CFrame.new(v(table.unpack(vertex))*scale)).Position.Y
    if x<0 then leftTip=math.min(leftTip,tip) else rightTip=math.min(rightTip,tip) end
   end
  end
 end
 return leftTip,rightTip
end
local l,r=maceTip('Recovery',102.105,102,slam,false)
check(l<.35 and r<.35,'Typhon slam missed the stage at confirmed impact')
for i=0,60 do
 l,r=maceTip('Recovery',102+i/100,102,slam,false)
 check(l>-.15 and r>-.15,'Typhon slam penetrated the stage during recovery')
end
local canceled=table.clone(slam);canceled.impactSerial=2
local cases={{'Windup',101.9,100,slam,false},{'Recovery',102.105,102,canceled,false},
 {'Recovery',102.105,102,slam,true},{'Recovery',102.6,102,slam,false}}
for _,case in ipairs(cases) do
 l,r=maceTip(table.unpack(case))
 check(l>3 and r>3,'Typhon mace contacted the stage outside confirmed impact')
end

-- The weapon is held upright at rest while the arm extends down from its shoulder.
-- A forward swing of the arm alone drives the blade backward.
local scale=2.8
local thrust={style='TridentThrust',serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.66}
local function thrustPose(group,age,attack,reduced)
 return Motion.Pose('aurelia',group,102+age,'Recovery',age,scale,reduced,attack)
end
local grip=CFrame.new(-2.17*scale,4.13*scale,-.55*scale)
local arm=thrustPose('armL',.105,thrust)
local weapon=thrustPose('trident',.105,thrust)
local blade=weapon*CFrame.new(-2.17*scale,8.62*scale,-.65*scale)
local axis=(blade.Position-(weapon*grip).Position)
check(axis.Z/axis.Magnitude<-.75,'Aurelia thrust blade does not point toward the warning lane')
for _,tip in ipairs({v(-2.17,8.62,-.65),v(-2.69,8.2,-.65),v(-1.65,8.2,-.65)}) do
 check(math.abs((weapon*CFrame.new(tip*scale)).Position.X)<5.5,'Aurelia thrust tip misses the warning lane')
end
for _,name in ipairs({'TridentShaft','TridentBranch','TridentBlade'}) do
 check(Motion.Group('aurelia',name,-2.17)=='trident','Aurelia trident split across groups')
end
local joint=CFrame.new(-1.39*scale,5.8*scale,0)
local body=thrustPose('body',.105,thrust)
local shoulderTravel=body:ToObjectSpace(arm*joint).Position-joint.Position
check(math.abs(shoulderTravel.Z+.38*scale)<.00001,'Aurelia lost the authored forward drive')
for index=0,66 do
 local age=index*.01
 local movingArm=thrustPose('armL',age,thrust)
 local movingWeapon=thrustPose('trident',age,thrust)
 check(((movingArm*grip).Position-(movingWeapon*grip).Position).Magnitude<.00001,'Aurelia let go of the trident')
 local localBody=thrustPose('body',age,thrust)
 local pauldron=movingArm*CFrame.new(-1.39*scale,5.8*scale,.01*scale)
 local witness=pauldron:ToObjectSpace(localBody*CFrame.new(-1.04*scale,5.56*scale,-.2*scale)).Position/scale
 check((witness.X/.71)^2+(witness.Y/.475)^2+(witness.Z/.68)^2<1,'Aurelia shoulder armor separated from the cuirass')
end
local stale=table.clone(thrust);stale.impactSerial=2
check(same(thrustPose('trident',.105,stale),thrustPose('armL',.105,stale)),'Aurelia swung her weapon on a canceled cast')
check(same(thrustPose('trident',.105,thrust,true),CFrame.identity),'Aurelia ignored reduced motion')
check(same(thrustPose('trident',.66,thrust),CFrame.identity),'Aurelia did not return the trident to rest')

-- Anthem Lanes reads as a raised conductor's cue followed by a forward sweep.
local anthem={style='AnthemLanes',serial=4,startAt=100,attackAt=101.8,impactAt=101.8,impactSerial=4,recovery=.6}
local anthemTip=CFrame.new(-2.17*scale,8.62*scale,-.65*scale)
local function anthemDirection(state,now,age,cast,reduced)
 local weapon=Motion.Pose('aurelia','trident',now,state,age,scale,reduced,cast)
 local arm=Motion.Pose('aurelia','armL',now,state,age,scale,reduced,cast)
 local hold=(weapon*grip).Position
 check((hold-(arm*grip).Position).Magnitude<.00001,'Anthem trident separated from its grip')
 local axis=(weapon*anthemTip).Position-hold
 return axis/axis.Magnitude
end
do
 local raised=anthemDirection('Windup',101.6,1.6,anthem)
 check(raised.Y>.8 and raised.X<-.25 and raised.Z<-.1,'Anthem windup hid the tines behind Aurelia')
 local forward=anthemDirection('Recovery',101.905,.105,anthem)
 check(forward.Z<-.75 and forward.Y>.2,'Anthem strike did not sweep forward over the lanes')
 local interrupted=table.clone(anthem);interrupted.impactSerial=3
 for frame=0,60 do
  local age=frame*.01
  anthemDirection('Windup',100+age*3,age*3,anthem)
  anthemDirection('Recovery',101.8+age,age,anthem)
  local canceled=anthemDirection('Recovery',101.8+age,age,interrupted)
  check(canceled.Y>.7,'Canceled Anthem released the forward sweep')
 end
 check(same(Motion.Pose('aurelia','trident',101.6,'Windup',1.6,scale,true,anthem),CFrame.identity),'Anthem changed Reduced Effects pose')
 check(same(Motion.Pose('aurelia','trident',102.4,'Recovery',.6,scale,false,anthem),CFrame.identity),'Anthem did not settle to rest')
end
-- A committed kick pivots the same boot that draws back, with the other foot planted.
do
 local scale=2.8
 local boot
 for _,entry in ipairs(Data.metronome) do
  if entry.name=='Boot' and entry.position[1]<0 then boot=entry;break end
 end
 assert(boot)
 local kick={style='ResonanceKick',serial=4,startAt=100,attackAt=102,impactAt=102,impactSerial=4,recovery=.66}
 local function pose(state,age,attack,group,reduced)
  return Motion.Pose('metronome',group or 'legL',(state=='Windup' and 100 or 102)+age,state,age,scale,reduced,attack or kick)
 end
 local windup=pose('Windup',2)
 local strike=pose('Recovery',.105)
 check(windup.u.Z<-.15,'Metronome kick has no backward anticipation')
 check(strike.u.Z>.45,'Metronome kick slides without a forward hinge')
 local x,y,z=table.unpack(boot.position)
 local sx,sy,sz=table.unpack(boot.size)
 local toe=(strike*CFrame.new(x*scale,y*scale,(z-sz/2)*scale)).Position
 check(math.abs(toe.X)<=4 and toe.Z>=-9.5 and toe.Z<=-1.5 and toe.Y>2 and toe.Y<5,
  'Metronome kick missed the committed lane at avatar height')
 local canceled=table.clone(kick);canceled.impactSerial=3
 for i=0,66 do
  local age=i/100
  local after=pose('Recovery',age)
  local prepared=pose('Windup',age*3)
  for _,cf in ipairs({after,prepared}) do
   for _,tip in ipairs({z-sz/2,z+sz/2}) do
    check((cf*CFrame.new(x*scale,(y-sy/2)*scale,tip*scale)).Position.Y>=0,
     'Metronome kick boot sank through the floor')
   end
  end
  check(same(pose('Recovery',age,kick,'legR'),CFrame.identity),'Metronome kick shifted the planted foot')
  check(pose('Recovery',age,canceled).u.Z<=0,'Canceled Metronome kick released forward')
 end
 check(same(pose('Recovery',.66),CFrame.identity),'Metronome kick did not settle')
 check(same(pose('Recovery',.105,kick,'legL',true),CFrame.identity),'Metronome kick ignored Reduced Effects')
end

-- Backdraft coils its right boot, then plants it without skating over the floor.
do
 local boot
 for _,entry in ipairs(Data.ignis) do
  if entry.name=='Boot' and entry.position[1]>0 then boot=entry;break end
 end
 assert(boot)
 local scale=2.8
 local cast={style='Backdraft',serial=7,startAt=100,attackAt=102,impactAt=102,impactSerial=7,recovery=.6}
 local function pose(state,age,group,attack,reduced)
  return Motion.Pose('ignis',group,(state=='Windup' and 100 or 102)+age,state,age,scale,reduced,attack or cast)
 end
 local x,y,z=table.unpack(boot.position)
 local _,sy,sz=table.unpack(boot.size)
 local function sole(cf,at)
  return (cf*CFrame.new(x*scale,(y-sy/2)*scale,(z+at*sz/2)*scale)).Position
 end
 local tell=pose('Windup',2,'legR')
 check(tell.u.Z<-.3 and sole(tell,1).Y>sole(tell,-1).Y+1,
  'Ignis Backdraft lifts a flat boot instead of winding up a stomp')
 check(sole(tell,-1).Y>0.5,'Ignis Backdraft toe did not clear the stage')
 check(same(tell,pose('Recovery',0,'legR')),'Ignis Backdraft jumped across the impact seam')
 local impact=pose('Recovery',.105,'legR')
 check((sole(impact,-1)-sole(CFrame.identity,-1)).Magnitude<.01 and same(impact,CFrame.identity),
  'Ignis Backdraft foot did not plant at impact')
 local canceled=table.clone(cast);canceled.impactSerial=6
 check(sole(pose('Recovery',.105,'legR',canceled),-1).Y>sole(impact,-1).Y+.2,
  'Canceled Backdraft played the hard plant')
 for i=0,60 do
  local age=i/100
  for _,sample in ipairs({{'Windup',age*3},{'Recovery',age}}) do
   local state,elapsed=table.unpack(sample)
   local foot=pose(state,elapsed,'legR')
   check(sole(foot,-1).Y>=0 and sole(foot,1).Y>=0,'Ignis Backdraft boot clipped through the stage')
   check(same(pose(state,elapsed,'legL'),CFrame.identity),'Ignis Backdraft moved the supporting foot')
  end
 end
 check(same(pose('Recovery',.105,'legR',cast,true),CFrame.identity),'Ignis Backdraft ignored Reduced Effects')
end

-- The existing leg translations and body lean must keep a real joint seam.
for id,shape in pairs({
 metronome={waist='ClockworkWaist',torso='ClockCase',stride=.79},
 golem={waist='StoneWaist',torso='StoneChest',stride=1.06},
}) do
 local waist,torso
 local greaves={}
 for _,entry in ipairs(Data[id]) do
  if entry.name==shape.waist then waist=entry
  elseif entry.name==shape.torso then torso=entry
  elseif entry.name=='Greave' then table.insert(greaves,entry) end
 end
 check(waist and waist.kind=='Block' and torso and #greaves==2,'Missing one-part waist joint for '..id)
 local x,y,z=table.unpack(waist.position)
 local sx,sy,sz=table.unpack(waist.size)
 check(y+sy/2>torso.vertices[1][2] and Motion.Group(id,waist.name,x,y)=='body','Waist is detached from torso for '..id)
 local function checkSeam(now,state,age,cast)
  local body=Motion.Pose(id,'body',now,state,age,1,false,cast)
  for _,entry in ipairs(greaves) do
   local left=entry.vertices[9][1]<0
   local leg=Motion.Pose(id,left and 'legL' or 'legR',now,state,age,1,false,cast)
   local joined=false
   for row=9,12 do
    local vx,vy,vz=table.unpack(entry.vertices[row])
    local cap=body:ToObjectSpace(leg*CFrame.new(vx,vy,vz)).Position
    if math.abs(cap.X-x)<sx/2 and math.abs(cap.Y-y)<sy/2 and math.abs(cap.Z-z)<sz/2 then joined=true end
   end
   check(joined,'Animated leg cleared the waist: '..id..' '..state)
  end
 end
 checkSeam(0,'Idle',0)
 for frame=0,40 do local t=shape.stride*frame/40;checkSeam(t,'Moving',t) end
 for attackIndex=1,2 do
  local cast={style=moves[id][attackIndex],serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.66}
  for frame=0,20 do
   local age=frame*.1;checkSeam(100+age,'Windup',age,cast)
  end
  for frame=0,20 do
   local age=frame*.033;checkSeam(102+age,'Recovery',age,cast)
  end
 end
end
local shoulderItems={'ShoulderArmor','ShoulderInset','ShoulderMusicStaff','StaffLine','ShoulderNote','OrganPipe','PipeMouth','FlameCore'}
for _,name in ipairs(shoulderItems) do
 check(Motion.Group('ignis',name,-1.55)=='armL' and Motion.Group('ignis',name,1.55)=='armR',
  'Ignis shoulder detail is detached: '..name)
end
check(Motion.Group('ignis','AzureFlame',-1.9)=='armL' and Motion.Group('ignis','AzureFlame',1.9)=='armR'
 and Motion.Group('ignis','AzureFlame',.15)=='flame' and Motion.Group('ignis','HelmFlameCore',.1)=='flame',
 'Ignis pipe flames must track the shoulders independently of the helm')
do
 local socket,fan,flame
 local shoulderTop=-math.huge
 for _,entry in ipairs(Data.ignis) do
  if entry.name=="HelmCrestSocket" then socket=entry
  elseif entry.name=="HelmCrestBlade" then fan=entry
  elseif entry.name=="AzureFlame" then
   if math.abs(entry.vertices[1][1]) < 1 then flame=entry
   else for _,point in ipairs(entry.vertices) do shoulderTop=math.max(shoulderTop,point[2]) end end
  end
 end
 check(socket and fan and flame,"Ignis crest geometry incomplete")
 check(Motion.Group("ignis",socket.name,0)=="body" and Motion.Group("ignis",fan.name,0)=="body",
  "Ignis crest root must track the helmet")
 check(socket.position[2]-socket.size[1]/2<7.7 and socket.position[2]+socket.size[1]/2>7.65,
  "Ignis crown socket lost its overlap with the helmet and the fan")
 local function renderedVertices(entry)
  local points={}
  for _,triangle in ipairs(entry.triangles) do
   for _,index in ipairs(triangle) do points[index+1]=entry.vertices[index+1] end
  end
  return points
 end
 local crownTop,crownBottom=-math.huge,math.huge
 for _,point in pairs(renderedVertices(fan)) do
  crownTop,crownBottom=math.max(crownTop,point[2]),math.min(crownBottom,point[2])
 end
 local crownFloor=math.max(crownBottom+.04,socket.position[2]+socket.size[1]/2)
 local flamePoints=renderedVertices(flame)
 local flameTop,flameBase=-math.huge,math.huge
 for _,point in pairs(flamePoints) do
  flameTop,flameBase=math.max(flameTop,point[2]),math.min(flameBase,point[2])
 end
 check(flameTop-shoulderTop>.55,"Ignis central flame no longer rises above its shoulder plumes")
 local roots={}
 for _,point in pairs(flamePoints) do
  if point[2]==flameBase then table.insert(roots,point) end
 end
 local function seam(state,now,age,cast,reduced)
  local body=Motion.Pose("ignis","body",now,state,age,1,reduced,cast)
  local motion=Motion.Pose("ignis","flame",now,state,age,1,reduced,cast)
  local overlap=false
  for _,point in ipairs(roots) do
   local vertex=body:ToObjectSpace(motion*CFrame.new(table.unpack(point))).Position
   if math.abs(vertex.X)<.28 and vertex.Z>-.26 and vertex.Z<.04
    and vertex.Y>crownFloor and vertex.Y<crownTop-.04 then overlap=true;break end
  end
  check(overlap,"Ignis central flame root left the visible crown bounds during "..state)
 end
 seam("Idle",90,0,nil,true)
 for step=0,30 do seam("Moving",90+step*.1,step*.1) end
 for _,style in ipairs({"OrganFlames","Backdraft"}) do
  local cast={style=style,serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
  for step=0,20 do
   seam("Windup",100+step*.1,step*.1,cast)
   seam("Recovery",102+step*.03,step*.03,cast)
  end
 end
end
local visualScale=2.8 -- current production candidate, double the previous 1.4
local function poseTop(id,groups)
 local top=-math.huge
 local function sample(now,state,age,cast,reduced)
  for key,entries in pairs(groups) do
   local pose=Motion.Pose(id,key,now,state,age,visualScale,reduced,cast)
   for _,entry in ipairs(entries) do
    local frame=pose*entry.base
    local size=entry.part.Size
    local extent=(math.abs(frame.r.Y)*size.X+math.abs(frame.u.Y)*size.Y+math.abs(frame.b.Y)*size.Z)*.5
    top=math.max(top,(frame.Position.Y+extent)/visualScale)
   end
  end
 end
 sample(90,'Idle',0,nil,true)
 for i=0,30 do
  sample(90+i/10,'Idle',i/10)
  sample(90+i/10,'Moving',i/10)
 end
 for _,style in ipairs({moves[id][1],moves[id][2],Patterns.Build(id,5,0,10,38,4).style}) do
  local cast={style=style,serial=3,startAt=100,attackAt=102,impactAt=102,impactSerial=3,recovery=.6}
  for i=0,60 do
   sample(100+i/30,'Windup',i/30,cast)
   sample(102+i/100,'Recovery',i/100,cast)
  end
 end
 return top
end
for id in pairs(Data)do
 local center=v(20,64,-30);local m=model(center);created={}
 local ok,count=Appearance.Build(m,id,center,function()return true end,function()end,visualScale)
 local batches,lastBatch=0,0
 local animation=Motion.new(m,id,center,visualScale,function(parts,frames)
  check(#parts==#frames and #parts>0 and #parts<=#created,'invalid bulk frame')
  lastBatch=#parts
  local seen={}
  for slot,p in ipairs(parts) do check(not seen[p],'duplicate bulk write');seen[p]=true;p.CFrame=frames[slot] end
  batches+=1
 end);local initialCount=#created
 check(ok and count==initialCount and count<=450,'appearance budget')
 local grouped=0;for _,entries in pairs(animation.groups)do grouped+=#entries end
 check(grouped>0 and grouped<=count,'anatomy grouping empty/unbounded')
 if nameplateHeight then
  local top=poseTop(id,animation.groups)
  local clearance=nameplateHeight[id]-top
  check(clearance>=1 and clearance<=1.5,
   string.format('Nameplate clearance outside 1–1.5 rig units for %s: %.3f',id,clearance))
 end
 local idle=CFrame.new(center)
 animation:Step(idle,'Idle',90,1/30,false,90)
 check(lastBatch==count,'first pose did not initialize the full rig')
 local oldBatches=batches;lastBatch=0
 animation:Step(idle,'Idle',90.2,1/30,false,90)
 check(lastBatch>0 and lastBatch<count and batches==oldBatches+1,
  'idle pose rewrote unchanged boss parts or dropped a moving group')
 for key,entries in pairs(animation.groups)do
  local world=idle*Motion.Pose(id,key,90.2,'Idle',.2,visualScale,false)
  for _,entry in ipairs(entries)do
   check(same(entry.part.CFrame,world*entry.base),'deduplicated pose changed visible anatomy')
  end
 end
 batches=0
 local target=CFrame.new(v(24,64,-30))
 for i=1,100 do
  check(animation:Step(target,'Moving',100+i/30,1/30,false,100),'moving lifecycle')
  check(animation.frame.Position.X>=20 and animation.frame.Position.X<=24 and animation.frame.Position.Y==64,'root extrapolated/hovered')
  check(#created==initialCount,'per-frame instance allocation')
  for key,entries in pairs(animation.groups)do
   if key=='legL' or key=='legR' then for _,entry in ipairs(entries)do
    local localPose=animation.frame:ToObjectSpace(entry.part.CFrame)
    local rise=localPose.Position.Y-entry.base.Position.Y
    check(rise>=-.00001 and rise<=.27*visualScale+.00001,'walking foot sank or excessive lift')
   end end
  end
 end
 check(batches==100,'expected one native bulk call per pose')
 local cast=CFrame.new(v(22,64,-31))*CFrame.Angles(0,.6,0)
 animation:Step(cast,'Windup',104,.033,false,103)
 check(same(animation.frame,cast),'cast failed to snap authoritative root')
 local castFrames={};for i,p in ipairs(created)do castFrames[i]=p.CFrame end
 local posed={};for key,entries in pairs(animation.groups)do for _,entry in ipairs(entries)do posed[entry.part]=entry.part.CFrame end end
 animation:Step(cast,'Windup',104,.033,false,103)
 for p,pose in pairs(posed)do check(same(p.CFrame,pose),'late join/time-repeat pose drift')end
 for _,state in ipairs({'Moving','Windup','Recovery','Idle','Defeated'})do
  animation:Step(cast,state,105,.033,true,104)
  for key,entries in pairs(animation.groups)do for _,entry in ipairs(entries)do
   check(same(entry.part.CFrame,cast*entry.base),'reduced effects retained cosmetic pose')
  end end
 end
 animation:Step(cast,'Windup',104.1,.033,false,103)
 local quietStart=batches
 animation:Step(cast,'Windup',104.2,.033,true,103)
 local quietLerps=lerps
 for i=1,20 do animation:Step(cast,'Windup',104.2+i*.033,.033,true,103) end
 check(batches==quietStart+1,'stationary reduced rig rewrote its pose')
 check(lerps==quietLerps,'stationary reduced rig recomputed its root frame')
 local turned=CFrame.new(v(22,64,-31))*CFrame.Angles(0,1.1,0)
 animation:Step(turned,'Recovery',105,.033,true,104)
 check(batches==quietStart+2 and same(animation.frame,turned),'reduced rig ignored a new server facing')
 local moving=CFrame.new(v(22.3,64,-31))*CFrame.Angles(0,1.1,0)
 animation:Step(moving,'Moving',105.1,.033,true,105)
 check(batches==quietStart+3,'reduced movement was skipped')
 animation:Step(turned,'Windup',105.2,.033,false,105)
 check(batches==quietStart+4,'full animation did not resume')
 animation:Step(turned,'Windup',105.3,.033,true,105)
 check(batches==quietStart+5,'reducing effects after motion did not reset pose')
 animation:Step(cast,'Windup',105,.033,false,104)
 local finalPose={};for p in pairs(posed)do finalPose[p]=p.CFrame end
 local defeatBatches=batches
 animation:Step(cast,'Defeated',105,.033,false,105)
 for part,frame in pairs(finalPose)do check(same(part.CFrame,frame),'defeat reset the last pose') end
 local ok,finished=animation:Step(cast,'Defeated',105.225,.033,false,105)
 check(ok and not finished,'retired rig before its fade finished')
 local settled=0
 for part,frame in pairs(finalPose)do
  if not same(part.CFrame,frame) then settled+=1 end
  check(math.abs((part.LocalTransparencyModifier or 0)-.5)<.00001,'defeat did not fade through midpoint')
 end
 check(settled>count*.35,'defeat did not settle from the last pose')
 check(batches==defeatBatches+1,'defeat did not batch the visible settle')
 defeatBatches=batches
 ok,finished=animation:Step(cast,'Defeated',106,.033,false,105)
 check(ok and finished,'fully faded rig did not signal retirement')
 animation:Step(cast,'Defeated',107,.033,false,105)
 for part in pairs(finalPose)do check(part.LocalTransparencyModifier==1,'defeated model remained visible')end
 check(batches==defeatBatches,'defeated rig kept writing poses')
 animation:Step(cast,'Idle',108,.033,true,108)
 for _,entries in pairs(animation.groups)do for _,entry in ipairs(entries)do
  check(entry.part.LocalTransparencyModifier==0 and same(entry.part.CFrame,cast*entry.base),'respawn did not restore rig')
 end end
 animation:Step(cast,'Defeated',109,.033,true,109)
 for part in pairs(finalPose)do check(part.LocalTransparencyModifier==1,'reduced effects did not hide immediately')end
 animation:Destroy();check(not animation:Step(target,'Moving',107,.033,false),'destroyed motion resurrected')
 check(#created==initialCount,'final count changed');m:Destroy()
 -- Stream back in halfway through the SAME windup: comfort remains quiet,
 -- then restoring full motion joins the shared timestamp, not frame zero.
 created={};local rejoined=model(center)
 Appearance.Build(rejoined,id,center,function()return true end,function()end,visualScale)
 local resumed=Motion.new(rejoined,id,center,visualScale)
 resumed:Step(cast,'Windup',104,.033,true,103)
 for _,entries in pairs(resumed.groups)do for _,entry in ipairs(entries)do check(same(entry.part.CFrame,cast*entry.base),'stream-in ignored reduced setting')end end
 resumed:Step(cast,'Windup',104,.033,false,103)
 for i,p in ipairs(created)do check(same(p.CFrame,castFrames[i]),'stream-in restarted windup')end
 resumed:Destroy();rejoined:Destroy()
 print(id..': '..initialCount..' parts, '..grouped..' posed parts, root grounded')
end
do
 local center=v(20,64,-30);local rig=model(center);created={}
 Appearance.Build(rig,'leviathan',center,function()return true end,function()end,visualScale)
 local fail,writes=false,0
 local pose=Motion.new(rig,'leviathan',center,visualScale,function(parts,frames)
  writes+=1
  parts[1].CFrame=frames[1]
  if fail then error('interrupted bulk write') end
  for i=2,#parts do parts[i].CFrame=frames[i] end
 end)
 local start=CFrame.new(center)
 local target=CFrame.new(v(22,64,-31))
 pose:Step(start,'Idle',90,1/30,false,90)
 for _,reduced in ipairs({false,true}) do
  for _,resume in ipairs({start,target}) do
   -- Freeze the clock for this retry test. A moving arm would otherwise
   -- cause a new submission even if untouched groups were skipped.
   pose:Step(start,'Idle',93,1/30,reduced,90)
   fail=true
   local ok,err=pcall(pose.Step,pose,target,'Idle',93,1/30,reduced,90)
   check(not ok and string.find(err,'interrupted bulk write'),'interruption was not exercised')
   fail=false
   local before=writes
   pose:Step(resume,'Idle',93,1/30,reduced,90)
   check(writes==before+1,'boss pose did not retry after a partial bulk write')
   for key,entries in pairs(pose.groups) do
    local expected=resume*Motion.Pose('leviathan',key,93,'Idle',3,visualScale,reduced)
    for _,entry in ipairs(entries) do
     check(same(entry.part.CFrame,expected*entry.base),'retry left boss anatomy in a partial pose')
    end
   end
  end
 end
 pose:Destroy();rig:Destroy()
end
-- Execute actual controller with in-flight builds while Core position changes.
local builds,prepares,disposals,steps=0,0,0,0
local queue={};local models={}
local ctl=Controller.new({create=function()local m={Parent=true,Destroy=function(self)self.Parent=nil end};table.insert(models,m);return m end,
 spawn=function(fn)table.insert(queue,fn)end,pause=function()end,
 canBuild=function(source)return not source.defeated end,
 build=function(_,_,_,alive)builds+=1;check(alive(),'build unexpectedly canceled');return true end,
 prepare=function()prepares+=1;return {Destroy=function()disposals+=1 end}end,
 animate=function(current)steps+=1;check(current.candidate.center.X==3,'latest movement lost');return true,current.source.finished end})
local source={Parent=true};local home=v(0,0,0)
local function candidate(x)return {id='metronome',source=source,center=v(x,0,0),home=home,scale=1.4}end
source.defeated=true
ctl:Step(v(0,0,0),{candidate(0)})
check(#models==0,'built rig for an already defeated boss')
source.defeated=false
ctl:Step(v(0,0,0),{candidate(0)})
for i=1,100 do ctl:Step(v(0,0,0),{candidate(3)})end
check(#models==1 and #queue==1,'movement rebuilt pending appearance')
ctl:Animate(10,.03,false);check(steps==0,'animated unfinished appearance')
queue[1]();check(builds==1 and prepares==1,'model built more than once')
for i=1,100 do ctl:Step(v(0,0,0),{candidate(3)});ctl:Animate(10,.03,false)end
check(#models==1 and steps==100,'moving appearance churn')
-- Home, not roaming Core, owns LOD admission.
ctl:Step(v(179,0,0),{candidate(-4)});check(#models==1 and ctl.current~=nil,'LOD follows moving core instead of home')
source.defeated=true
ctl:Step(v(179,0,0),{candidate(-4)})
check(ctl.current~=nil and #models==1,'discarded ready rig before its defeat fade')
source.Parent=nil;ctl:Animate(11,.03,false)
check(ctl.current==nil and not models[1].Parent and disposals==1,'stream-out leaked animation/model')
source.Parent=true;source.defeated=false
ctl:Step(v(0,0,0),{candidate(0)})
source.defeated=true;queue[2]()
check(ctl.current==nil and builds==1 and not models[2].Parent,'pending build survived defeat')
source.defeated=false
ctl:Step(v(0,0,0),{candidate(3)});queue[3]()
source.defeated,source.finished=true,true
ctl:Animate(12,.03,false)
check(ctl.current==nil and not models[3].Parent,'fully faded rig held the only visual slot')
local other={id='aurelia',source={Parent=true},center=v(3,0,0),home=v(100,0,0),scale=1.4}
ctl:Step(v(0,0,0),{candidate(3),other})
check(ctl.current and ctl.current.id=='aurelia','defeated boss suppressed a nearby living rig')
ctl:Destroy();ctl:Animate(12,.03,false);check(steps==101,'destroyed animator updated')

-- Drive the real rig consumer with individually arriving phase, epoch and impact attributes.
do
 local cast={style='ResonanceKick',serial=9,startAt=100,attackAt=101.5,impactAt=97,impactSerial=9,recovery=.6}
 local function rig()
  local target=CFrame.identity
  local m=model(target.Position)
  local toe=Instance.new('Part');toe.Name='Boot';toe.CFrame=CFrame.new(-2.8,1.2,0);toe.Parent=m
  local base=toe.CFrame
  local motion=Motion.new(m,'metronome',target.Position,2.8)
  return function(state,now,stateAt,reduced)
   motion:Step(target,state,now,1/30,reduced,stateAt,cast)
   return toe.CFrame*base:Inverse()
  end
 end
 local boot=rig()
 check(same(boot('Windup',101.48,nil),CFrame.identity),'Missing epoch invented a full windup')
 check(same(boot('Windup',101.48,0/0),CFrame.identity),'Malformed epoch invented a full windup')
 local ready=boot('Windup',101.49,100)
 check(same(boot('Recovery',101.53,100),ready),'Split Recovery and StateAt snapped the held pose to idle')
 check(boot('Recovery',101.54,100).u.Z<0,'Previous impact timestamp replayed a kick')
 cast.impactAt=101.5;cast.impactSerial=8
 check(boot('Recovery',101.55,100).u.Z<0,'Previous impact serial replayed a kick')
 cast.impactSerial=9
 local contact=boot('Recovery',101.56,100)
 check(contact.u.Z>0 and same(boot('Recovery',101.56,101.5),contact),'Matching impact timestamp waited for Recovery epoch')
 check(same(boot('Recovery',101.57,101.5,true),CFrame.identity),'Split Recovery bypassed reduced motion')
 check(same(boot('Recovery',102.11,101.5),CFrame.identity),'An expired confirmation replayed a kick')

 cast.impactAt=97
 boot=rig()
 local early=boot('Windup',100.27,100)
 check(same(boot('Recovery',100.30,100),early),'Early split cancel did not preserve the observed tell')
 local partial=boot('Recovery',100.52,100)
 check(partial.u.Z<0 and partial.u.Z>early.u.Z,'Pending Recovery did not start bounded relaxation')
 check(same(boot('Recovery',100.71,100),CFrame.identity),'Pending Recovery prolonged a canceled kick')
 check(same(boot('Recovery',101.5,100),CFrame.identity),'Early canceled kick resurrected at the attack deadline')
 check(same(boot('Recovery',101.56,100.30),CFrame.identity),'Late arrival of an early cancel epoch restored the pose')

 boot=rig()
 boot('Windup',101.49,100)
 check(same(boot('Recovery',101.5,101.5),ready),'Late cancel changed established relaxation')
 local relaxing=boot('Recovery',101.53,101.5)
 cast.impactAt=101.62
 local future=boot('Recovery',101.56,101.5)
 check(future.u.Z<0 and future.u.Z>relaxing.u.Z,'Future impact interrupted normal relaxation')
 cast.impactAt=97
 check(same(boot('Recovery',101.83,101.5),CFrame.identity),'Late canceled kick did not settle on time')

 boot=rig()
 check(same(boot('Recovery',101.53,100),CFrame.identity),'Fresh rig invented an unobserved windup')
 check(same(boot('Recovery',102.30,100),CFrame.identity),'Streamed-in rig replayed an expired tell')
 boot=rig()
 cast.impactAt=101.5
 check(boot('Recovery',101.56,101.5).u.Z>0,'First observed Recovery lost a current matching impact')

 cast.impactAt=97
 boot=rig()
 boot('Windup',101.49,100)
 check(boot('Windup',101.53,101.5).u.Z<0,'Reverse replication dropped the old Windup pose')
 cast.impactAt=101.5
 check(boot('Windup',101.56,101.5).u.Z>0,'Matching impact waited for the Recovery state in reverse delivery')
 boot('Recovery',102.12,101.5)
 check(same(boot('Windup',104.52,104.5),CFrame.identity),'Next Windup borrowed stale previous-cast pose')
 cast.startAt=104.5;cast.attackAt=106;cast.serial=10;cast.impactSerial=10
 boot('Windup',105.99,104.5)
 check(boot('Recovery',106.03,104.5).u.Z<0,'Repeated cast reused the previous attack timestamp')
 cast.impactAt=106
 check(boot('Recovery',106.06,104.5).u.Z>0,'Repeated cast rejected its own confirmation')
end
print('PASS '..checks..' actual motion/controller assertions; numeric CFrame doubles, not native Studio')
'''
client=(R/'src/StarterPlayer/StarterPlayerScripts/BossVisuals.client.luau').read_text()
comfort=client[client.index('local function comfort()'):client.index('controller=Controller.new')]
state_client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
state_line=next(line for line in state_client.splitlines() if 'p:SetAttribute("BossReducedEffects"' in line)
checks+="""
local saved=nil;local p={SetAttribute=function(_,key,value)check(key=='BossReducedEffects','unexpected setting key');saved=value end}
local Players={LocalPlayer={GetAttribute=function(_,key)check(key=='BossReducedEffects','unexpected read key');return saved end}}
local Gui={ReducedMotionEnabled=false}
"""+comfort+"""
check(comfort(),'unknown initial setting must be quiet')
for _,value in ipairs({false,true})do
 local data={settings={reducedShake=value}}
"""+state_line+"""
 check(comfort()==value,'persisted setting not followed')
end
saved=false;Gui.ReducedMotionEnabled=true;check(comfort(),'OS reduced ignored')
Gui=setmetatable({},{__index=function()error('unavailable')end});check(comfort(),'OS failure not quiet')
print('PASS persisted game/OS comfort handoff')
"""
cadence_gate=client[client.index('local elapsed'):client.index('while not stopped do')]
cadence_checks=r'''
local function simulate(events)
 local handle,now,sinceSubmission,writes= nil,0,0,0
 local Run={Heartbeat={Connect=function(_,callback)handle=callback end}}
 local workspace={GetServerTimeNow=function()return now end}
 local comfort=function()return false end
 local controller={current={},Animate=function(_,at,step)
  assert(now==at and math.abs(step-math.min(sinceSubmission,.1))<1e-9,'Boss smoothing used carried cadence instead of elapsed time')
  writes+=1;sinceSubmission=0
 end}
 local heartbeat
 CADENCE_GATE
 local sends={}
 for i,dt in ipairs(events) do
  sinceSubmission+=dt;now+=dt
  local before=writes
  handle(dt)
  assert(writes-before<=1,'Boss replayed missed poses after a stall')
  sends[i]=writes-before
 end
 return writes,now,sends
end
for _,rate in ipairs({31,59,60,61,90,91,120,121,144}) do
 local count=simulate(table.create(rate*10,1/rate))
 assert(math.abs(count-300)<=1,('Boss animation undersampled steady %d Hz: %d updates'):format(rate,count))
end
local jitter={}
for index=1,480 do jitter[index]=index%2==0 and .012 or .019 end
local count,time=simulate(jitter)
assert(math.abs(count-time*30)<=1,'Boss animation undersampled uneven input')
local _,_,sends=simulate({1/30,.215,.019,.01})
assert(sends[1]==1 and sends[2]==1 and sends[3]==1 and sends[4]==0,'Boss cadence discarded the fractional stall remainder')
print('PASS nine steady rates, uneven intervals, stall and actual motion dt')
'''
def run_cadence(gate=cadence_gate,expected=None):
 with tempfile.TemporaryDirectory() as directory:
  fixture=Path(directory)/'boss-cadence.luau'
  fixture.write_text(cadence_checks.replace('CADENCE_GATE',gate))
  result=subprocess.run(['luau',str(fixture)],capture_output=True,text=True)
 if expected:
  assert result.returncode and expected in result.stderr,result.stdout+result.stderr
  print('PASS control:',expected)
 else:
  assert result.returncode==0,result.stdout+result.stderr
  print(result.stdout.strip())
run_cadence()
run_cadence(cadence_gate.replace('cadence%=1/30','cadence=0'),
            'Boss animation undersampled steady')
run_cadence(cadence_gate.replace('math.min(elapsed,.1)','math.min(cadence,.1)'),
            'Boss smoothing used carried cadence instead of elapsed time')

def run(m=motion,c=controller,d=data,heights=None,expected=None):
 code=pre+'\nlocal Data=(function()\n'+d+'\nend)()\nlocal Appearance=(function()\nlocal Appearance='+render+'\nend)()\nlocal Motion=(function()\n'+m+'\nend)()\nlocal Controller=(function()\n'+c+'\nend)()\n'+'\nlocal Patterns=(function()\n'+patterns+'\nend)()\n'+(heights or 'local nameplateHeight=nil')+'\n'+checks
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False)as f:f.write(code);p=Path(f.name)
 try:result=subprocess.run(['luau',str(p)],capture_output=True,text=True)
 finally:p.unlink()
 out=result.stdout+result.stderr
 if expected:assert result.returncode and expected in out,out;print('PASS control:',expected)
 else:assert result.returncode==0,out;print(out.strip())
run(heights=nameplate_heights)
run(heights=nameplate_heights.replace('metronome=10.6,','metronome=8.2,'),
    expected='Nameplate clearance outside 1–1.5 rig units for metronome')
run(m=motion.replace('body={9,0,-1.5},armL={17,-5,-22}', 'body={9,0,-4},armL={17,-5,-22}'),
    expected='Twin Sirens Windup projects outside its marked lane')
run(m=motion.replace('body={5,0,2,0,0,.07},armL={16,0,-12}', 'body={5,0,3,0,0,.07},armL={16,0,-12}'),
    expected='Twin Sirens Recovery projects outside its marked lane')
run(m=motion.replace('legL={-12,0,0,0,.22,0}', 'legL={0,0,0,0,.22,0}'),
    expected='Metronome kick has no backward anticipation')
run(m=motion.replace('legL={32,0,0}', 'legL={0,0,0,0,.63,-1.15}'),
    expected='Metronome kick slides without a forward hinge')
run(m=motion.replace('legL={32,0,0}', 'legL={70,0,0}'),
    expected='Metronome kick missed the committed lane at avatar height')
run(m=motion.replace('legL={-12,0,0,0,.22,0}', 'legL={-12,0,0}'),
    expected='Metronome kick boot sank through the floor')
run(d=data.replace('["name"]="BatonTip"','["name"]="MissingBatonTip"'),expected='Conductor sweep has no complete baton')
run(m=motion.replace('if id=="conductor" and string.sub(name,1,5)=="Baton" then return right end',''),
    expected='Baton part detached from the right arm')
run(m=motion.replace('if lastGroupFrames[key]~=world then','if true then'),
    expected='idle pose rewrote unchanged boss parts or dropped a moving group')
run(m=motion.replace('if lastGroupFrames[key]~=world then','if not lastGroupFrames[key] then'),
    expected='idle pose rewrote unchanged boss parts or dropped a moving group')
run(m=motion.replace('lastGroupFrames[key]=nil','lastGroupFrames[key]=world'),
    expected='boss pose did not retry after a partial bulk write')
run(m=motion.replace('    lastGroupFrames[key]=nil',''),
    expected='boss pose did not retry after a partial bulk write')
baton_contact='body={-46,21,-5},armL={-14,0,-19},armR={-14,34,8}'
assert motion.count(baton_contact)==1
run(m=motion.replace(baton_contact,'body={-9,21,-5},armL={-14,0,-19},armR={61,50,9}'),
    expected='Conductor baton missed the sweep at avatar height')
run(m=motion.replace('armL={34,49,-20}', 'armL={57,49,-10}'),
    expected='Captain cutlass overshoots the broadside warning')
run(m=motion.replace('armL={34,49,-20}', 'armL={0,49,-20}'),
    expected='Captain cutlass does not strike through the marked strip at avatar height')
run(m=motion.replace('armR={19,-5,30}}},', 'armR={19,-5,30},woofer={0,0,0,0,0,-.28}}},'),
    expected='Golem speaker separated from the chest')
run(m=motion.replace('armR={47,-5,12}}},', 'armR={47,-5,12},woofer={0,0,0,0,0,-.22}}},'),
    expected='Golem speaker separated from the chest')
woofer_contact='body={-60,0,0,0,-1.10,.33},armL={47,5,-12},armR={47,-5,12}'
assert motion.count(woofer_contact)==1
for replacement,failure in (
    ('body={-21,0,0,0,-.29,-.13},armL={22,5,-16},armR={22,-5,16}',
     'Golem slam fists missed the marked ground at confirmed impact'),
    (woofer_contact.replace('-1.10','-1.25'), 'Golem slam fist penetrated the floor'),
    (woofer_contact+',legL={0,0,0,0,.25,0}', 'Golem slam moved a planted foot'),
    (woofer_contact.replace('armL={47,5,-12}', 'armL={47,5,-12,.08,0,0}'),
     'Golem slam detached an arm from its shoulder'),
):
    run(m=motion.replace(woofer_contact,replacement),expected=failure)
run(m=motion.replace('-.85,0},armL={10,0,11},armR={10,0,-11}', '-.27,0},armL={18,8,-15},armR={18,-8,15}'),
    expected='Typhon slam missed the stage at confirmed impact')
run(m=motion.replace('-.85,0},armL={10,0,11}', '-1.1,0},armL={10,0,11}'),
    expected='Typhon slam penetrated the stage during recovery')
run(m=motion.replace('-150*hit*radians,0,-54*hit*radians','0,0,0'),expected='Aurelia thrust blade does not point toward the warning lane')
run(m=motion.replace('-54*hit*radians','0'),expected='Aurelia thrust tip misses the warning lane')
run(m=motion.replace('then arm=CFrame.new(x,y,z)*arm end','then arm=arm end'),expected='Aurelia lost the authored forward drive')
run(m=motion.replace('4.13*scale,-.55*scale,-150','4.3*scale,-.55*scale,-150'),expected='Aurelia let go of the trident')
run(c=controller.replace('current.id==chosen.id then','current.id==chosen.id and current.center==chosen.center then'),expected='movement rebuilt pending appearance')
run(m=motion.replace('if reduced or state=="Defeated" or not actor then','if state=="Defeated" or not actor then'),expected='reduced effects retained cosmetic pose')
run(m=motion.replace('if defeated then self.quietTarget=nil;return true,fade==1 end','if false then return true end'),expected='defeat reset the last pose')
run(m=motion.replace('if defeated and fade<1 then curtain(self,actor,now,stateAt) end',''),expected='defeat did not settle from the last pose')
run(m=motion.replace('if quietTarget and self.quietTarget==quietTarget then return true end',''),expected='stationary reduced rig recomputed its root frame')
run(m=motion.replace('  self.quietTarget=nil','').replace('  self.quietTarget=quietTarget','  self.quietTarget=quietTarget or self.quietTarget'),expected='reducing effects after motion did not reset pose')
run(m=motion.replace('entry.part.LocalTransparencyModifier=fade','entry.part.LocalTransparencyModifier=0'),expected='defeat did not fade through midpoint')
run(c=controller.replace('canBuild(candidate.source)','true'),expected='built rig for an already defeated boss')
run(c=controller.replace(' or finished==true',''),expected='fully faded rig held the only visual slot')
run(c=controller.replace(' and canBuild(chosen.source) end',' end'),expected='pending build survived defeat')
run(m=motion.replace('math.max(0,step)*lift','step*lift'),expected='slid through a planted step')
run(m=motion.replace('actor.beat*.5','actor.beat*.46'),expected='slid through a planted step')
run(m=motion.replace('local weight=ease(age/.35)','local weight=0'),expected='frozen idle gesture')
run(m=motion.replace('(1-.4*gait)','(1-gait)'),expected='dropped the gesture during patrol')
run(m=motion.replace('y-=load*gesture.load*scale','y-=0'),expected='lacks a weight shift before the tell')
run(m=motion.replace('.24*scale*release*hit','0'),expected='lost the recovery recoil')
run(m=motion.replace('CuffTrim=true,',''),expected='CuffTrim lost its arm')
run(m=motion.replace('ShinPlate=true,',''),expected='ShinPlate lost its leg')
run(m=motion.replace('(.24+.31*raised)*scale','0'),expected='Grille crossed Golem ear speaker')
run(m=motion.replace('name=="SkirtLine"','false'),expected='Split cloth trim SkirtLine')
run(m=motion.replace('attack.serial==attack.impactSerial','true'),expected='stale impact replayed')
run(m=motion.replace('if not finite(stateAt) then return 0,0,0 end','')
    .replace('if math.abs(stateAt-attack.startAt)>.15','if finite(stateAt) and math.abs(stateAt-attack.startAt)>.15'),
    expected='Missing epoch invented a full windup')
run(m=motion.replace('local pending=pendingEpoch and recovery','local pending=nil'),
    expected='Split Recovery and StateAt snapped the held pose to idle')
run(m=motion.replace('and (pendingEpoch or math.abs(attack.impactAt-stateAt)<.15)',
                     'and math.abs(attack.impactAt-stateAt)<.15'),expected='Matching impact timestamp waited for Recovery epoch')
run(m=motion.replace(' and (not timed or attack.impactAt>=attack.attackAt-.05)',''),
    expected='Split Recovery and StateAt snapped the held pose to idle')
run(m=motion.replace('recovery.observedAt+.08','recovery.observedAt+1.5'),
    expected='Pending Recovery did not start bounded relaxation')
run(m=motion.replace('elseif self.windupStart==startAt and stateAt>startAt','elseif false and stateAt>startAt'),
    expected='Reverse replication dropped the old Windup pose')
run(m=motion.replace('self.windupAt or startAt or now','self.windupAt or now'),
    expected='Fresh rig invented an unobserved windup')
run(m=motion.replace(' and attack.impactAt<=now',''),expected='Future impact interrupted normal relaxation')
run(c=controller.replace('(candidate.home or candidate.center)','candidate.center'),expected='LOD follows moving core')

run(d=data.replace('["name"]="ClockworkWaist"','["name"]="MissingWaist"'),expected='Missing one-part waist joint for metronome')
run(d=data.replace('["size"]={2.56,1.06,1.66}','["size"]={2.56,0.3,1.66}'),expected='Waist is detached from torso for metronome')
run(m=motion.replace('string.sub(name,1,6)=="Sickle"', 'name=="SickleHandle"'),
    expected='sickle component split across arms: SickleGrip')
run(m=motion.replace('ShoulderMusicStaff=true,',''),expected='Ignis shoulder detail is detached: ShoulderMusicStaff')
run(m=motion.replace('math.abs(x)>1','math.abs(x)>2'),expected='Ignis pipe flames must track the shoulders independently of the helm')
run(m=motion.replace('CFrame.new(x,y,z)*around(0,7.55*scale','CFrame.new(x,y+.6*scale,z)*around(0,7.55*scale'),
    expected='Ignis central flame root left the visible crown bounds')
run(m=motion.replace('CFrame.new(x,y,z)*around(0,7.55*scale','CFrame.new(x,y-.7*scale,z)*around(0,7.55*scale'),
    expected='Ignis central flame root left the visible crown bounds')

run(m=motion.replace('(-85*tell-130*hit)*radians,0,42*tell*radians','0,0,0'),
    expected='Anthem windup hid the tines behind Aurelia')
run(m=motion.replace('-85*tell-130*hit','-85*tell'),
    expected='Anthem strike did not sweep forward over the lanes')

run(m=motion.replace('legR={-22,0,0,0,.42,0}', 'legR={0,0,0,0,.42,0}'),
    expected='Ignis Backdraft lifts a flat boot instead of winding up a stomp')
run(m=motion.replace('armR={-20,-11,17},flame', 'armR={-20,-11,17},legR={0,0,0,0,.34,0},flame'),
    expected='Ignis Backdraft foot did not plant at impact')
run(m=motion.replace('legR={-22,0,0,0,.42,0}', 'legL={-22,0,0,0,.42,0},legR={-22,0,0,0,.42,0}'),
    expected='Ignis Backdraft moved the supporting foot')
