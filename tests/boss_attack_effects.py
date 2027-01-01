"""Execute cosmetic renderer with instance/frame doubles; no native rendering claim."""
from pathlib import Path
import subprocess,tempfile
R=Path(__file__).resolve().parents[1]
module=(R/'src/StarterPlayer/StarterPlayerScripts/BossAttackEffects.luau').read_text()
pre='''
local count=0
local function check(v)assert(v);count+=1 end
local mt={};mt.__index=mt
local function v(x,y,z)return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},mt)end
mt.__mul=function(a,b)return v(a.X*b,a.Y*b,a.Z*b)end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
local Vector3={new=v,zero=v()}
local fm={};fm.__index=fm
local function frame(a,b,c)return setmetatable({Position=type(a)=='table' and a or v(a,b,c)},fm)end
fm.__mul=function(a,b)local f=frame(a.Position+b.Position);f.yaw=b.yaw;return f end
fm.__add=function(a,b)return frame(a.Position+b)end
local CFrame={new=frame,Angles=function(_,yaw)local f=frame();f.yaw=yaw;return f end}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local Enum={Material={Neon='Neon',Slate='Slate',SmoothPlastic='SmoothPlastic'}}
local UDim2={fromScale=function(x,y)return {x,y} end}
local UDim={new=function(s,o)return {s,o} end}
local Vector2={new=function(x,y)return {x,y} end}
local poseWrites=0
local Instance={new=function(kind)
 local fields={kind=kind}
 function fields:Destroy()self.destroyed=true end
 return setmetatable({}, {__index=fields,__newindex=function(_,key,value)
  if key=='Transparency' or key=='CFrame' then poseWrites+=1 end
  if key=='Parent' and kind=='UICorner' then value.rounding=fields.CornerRadius end
  if key=='Parent' and kind=='UIStroke' then value.keyline=fields end
  fields[key]=value
 end})
end}
local Effects=(function()
'''
post='''
end)()
for _,id in ipairs({'metronome','golem','ignis','leviathan','conductor'})do
 for _,impact in ipairs({false,true})do
  local markers={};for i=1,16 do table.insert(markers,{position=v(i,32,0)})end
  local e=Effects.Build({},id,markers,impact)
  check(#e.pieces==24)
  for _,p in ipairs(e.pieces)do
   check(p.part.Anchored and not p.part.CanCollide and not p.part.CanTouch and not p.part.CanQuery and not p.part.CastShadow)
   check(p.part.Size.X>0 and p.part.Size.Y>0 and p.part.Size.Z>0)
  end
  local builtWrites=poseWrites
  e:Step(.2)
  if impact then
   check(poseWrites-builtWrites==48)
   for _,p in ipairs(e.pieces)do
    check(math.abs(p.part.Transparency-.5)<1e-6)
    check(math.abs(p.part.CFrame.Position.Y-p.frame.Position.Y-.4)<1e-6)
   end
   e:Step(Effects.Lifetime);check(e.pieces[1].part.Transparency==1)
  else
   check(poseWrites==builtWrites)
   for _,p in ipairs(e.pieces)do check(p.part.Transparency==.35 and p.part.CFrame==p.frame)end
  end
  local folder=e.folder;e:Destroy();check(folder.destroyed and #e.pieces==0)
 end
end
local lane={position=v(),frame=frame(),size=v(5,.12,50)}
lane.frame.Rotation=frame()
lane.frame.PointToObjectSpace=function(_,point)return point end
for _,depth in {-40,0,40} do
 local e=Effects.Build({},'metronome',{lane},false,v(0,0,depth))
 assert(#e.pieces==8,'Missing sweep exits')
 for _,entry in e.pieces do
  local pos=entry.frame.Position
  local center=math.clamp(depth,-20.5,20.5)
  local arm=pos.Z-center-math.sign(pos.Z-center)*3.2
  assert(pos.X*arm*entry.frame.yaw<0,'Inward sweep chevron')
  assert(math.abs(pos.X)+.75<2.5 and math.abs(pos.Z)+.8<25,'Sweep accent outside lane')
  check(entry.part.Material=='SmoothPlastic' and entry.part.Color[1]==22 and not entry.part.CanQuery)
 end
 local writes=poseWrites;e:Step(.2);check(writes==poseWrites);e:Destroy()
end
check(#Effects.Build({},'metronome',{lane},false).pieces==4)
check(#Effects.Build({},'metronome',{lane},true,v()).pieces==4)
local broad=Effects.Build({},'leviathan',{{position=v(),size=v(24,.12,5)}},false)
local siren=Effects.Build({},'leviathan',{{position=v(),size=v(4,.12,24)},{position=v(),size=v(4,.12,24)}},false)
check(#broad.pieces==4 and #siren.pieces==24)
check(broad.pieces[1].part.Size.X==1.5 and siren.pieces[1].part.Size.Y==1.1)
check(siren.pieces[1].part.Color[1]==100 and siren.pieces[1].part.Color[2]==225)
broad:Destroy();siren:Destroy()
local function gladiators()
 for _,impact in ipairs({false,true}) do
  local lane={position=v(),frame=frame(),size=v(3.5,.12,42)}
  lane.frame.Rotation=frame()
  local trident=Effects.Build({},'aurelia',{lane,lane,lane},impact)
  assert(#trident.pieces==18 and trident.pieces[1].part.Color[2]>trident.pieces[1].part.Color[3],
   'Aurelia lanes reuse the Captain streaks')
  for _,entry in ipairs(trident.pieces)do
   check(math.abs(entry.frame.Position.X)+entry.part.Size.X/2<1.75)
   check(math.abs(entry.frame.Position.Z)+entry.part.Size.Z/2<21)
  end
  local thrust=Effects.Build({},'aurelia',{{position=v(),size=v(11,.12,15)}},impact)
  check(#thrust.pieces==3 and thrust.pieces[2].part.Size.Z>thrust.pieces[1].part.Size.Z)
  local cross=Effects.Build({},'typhon',{{position=v(),size=v(7,.12,44)},{position=v(),size=v(7,.12,44)}},impact)
  assert(#cross.pieces==8 and cross.pieces[1].part.Color[3]>cross.pieces[1].part.Color[2],
   'Typhon cross reuses cyan blade streaks')
  for _,entry in ipairs(cross.pieces)do
   check(entry.part.Material==(impact and 'Neon' or 'Slate'))
   check(entry.part.Transparency==(impact and .25 or .08))
   check(math.abs(entry.frame.Position.X)+entry.part.Size.X/2<3.5)
  end
  local slam=Effects.Build({},'typhon',{{position=v(),disk=true,size=v(.12,26,26)}},impact)
  assert(#slam.pieces==4 and math.abs(slam.pieces[1].frame.Position.X-slam.pieces[3].frame.Position.X)>13,
   'Typhon slam clusters accents at the center')
  for _,entry in ipairs(slam.pieces)do
   local x,z=entry.frame.Position.X,entry.frame.Position.Z
   check(math.sqrt(x*x+z*z)+math.max(entry.part.Size.X,entry.part.Size.Z)<13)
  end
  trident:Destroy();thrust:Destroy();cross:Destroy();slam:Destroy()
 end
end
gladiators()

local timing=require('../src/ReplicatedStorage/Shared/BossAudioConfig')
local patterns=require('../src/ReplicatedStorage/Shared/BossPatterns')
local expected={WooferSlam=16,FaultLine=12,Backdraft=8,OrganFlames=24,TremorSlam=8,TremorCross=8,
 TridentThrust=3,AnthemLanes=18,PendulumSweep=8,ResonanceKick=4,CutlassBroadside=6,TwinSirens=24,
 BellCascade=24,BatonSweep=7,
 Syncopation=16,GoldenFan=18,QuarryBreak=18,DrumRoll=24,CinderTrail=20,Riptide=16,EclipseChord=24}
for id in timing.Themes do
 for _,turn in {1,2,5} do
  local pattern=patterns.Build(id,turn,4,7,38,4)
  local style=pattern.style
  local rhythm=timing.Rhythm(id,style)
  local markers={}
  for _,shape in pattern.shapes do
   local disk=shape.kind=='disk'
   local size=disk and v(.12,shape.radius*2,shape.radius*2) or v(shape.width,.12,shape.length)
   local pose=frame();pose.Rotation=frame();pose.PointToObjectSpace=function(_,p)return p end
   table.insert(markers,{position=v(shape.x,0,shape.z),size=size,disk=disk,frame=pose,surface=Instance.new("SurfaceGui")})
  end
  local effect=Effects.Build({},id,markers,false,style=='PendulumSweep' and v() or nil,style)
  assert(#effect.pieces==expected[style] and #effect.pieces<=24,style..' silhouette')
  local contrast=id=='typhon' or id=='conductor'
  local faces=effect.faces
  check(#faces==(contrast and #markers or 0))
  for k,face in faces do
   local marker=markers[k]
   check(face.Parent==marker.surface and face.ZIndex>1 and not face.Active and face.BorderSizePixel==0)
   check(face.AnchorPoint[1]==.5 and face.AnchorPoint[2]==.5 and face.Position[1]==.5 and face.Position[2]==.5)
   check(math.max(table.unpack(face.BackgroundColor3))<=40 and face.BackgroundTransparency<.15)
   check(face.keyline and math.min(table.unpack(face.keyline.Color))>=210)
   check(face.keyline.Thickness==(marker.disk and 2 or 4))
   check((face.rounding and face.rounding[1]==.5 or false)==marker.disk)
   local w=marker.disk and marker.size.Z or marker.size.X
   local insetX=(1-face.Size[1])*marker.size.Z*.5
   local insetY=(1-face.Size[2])*w*.5
   check(insetX>=.55 and insetX<=1 and math.abs(insetX-insetY)<.001)
  end
  local coverage={}
  for index,stroke in effect.pieces do
   local p=stroke.part
   check(not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Transparency<.25)
   if contrast then
    check(p.Material=='SmoothPlastic' and math.min(table.unpack(p.Color))>=185)
   end
   if turn==5 or style=='OrganFlames' or style=='BellCascade' then
    -- Check each rotated tip in its marker's own ground plane. Counts alone
    -- miss a clipped third lane or a corner crossing the clear side of a rim.
    local slot=style=='BellCascade' and math.ceil(index/4) or stroke.group
    local marker=markers[slot]
    coverage[slot]=(coverage[slot] or 0)+1
    local yaw=stroke.frame.yaw or 0
    for sx=-1,1,2 do for sz=-1,1,2 do
     local a,b=sx*p.Size.X/2,sz*p.Size.Z/2
     local x=stroke.frame.Position.X-marker.position.X+a*math.cos(yaw)+b*math.sin(yaw)
     local z=stroke.frame.Position.Z-marker.position.Z-a*math.sin(yaw)+b*math.cos(yaw)
     if contrast then
      local face=faces[slot]
      local halfZ=face.Size[1]*marker.size.Z/2
      if marker.disk then check(x*x+z*z<halfZ^2)
      else check(math.abs(x)<face.Size[2]*marker.size.X/2 and math.abs(z)<halfZ) end
     end
     if marker.disk then
      assert(x*x+z*z<(marker.size.Z/2)^2,style..' mark leaks into safe floor')
     else
      assert(math.abs(x)<marker.size.X/2 and math.abs(z)<marker.size.Z/2,style..' leaves committed lane')
     end
    end end
   end
  end
  if turn==5 then
   for slot=1,#markers do assert(coverage[slot]==expected[style]/#markers,style..' uneven warning coverage') end
  elseif style=='OrganFlames' then
   for lane=1,3 do assert(coverage[lane]==8,'Uneven organ flame lane '..lane) end
  end
  effect:Warn(0,2,rhythm)
  for i,lead in rhythm do
   if type(i)~='number' then continue end
   local before=poseWrites
   effect:Warn(i,lead,rhythm)
   assert(poseWrites>before,style..' lost beat '..i)
   if style=='OrganFlames' then
    for _,stroke in effect.pieces do
     assert((stroke.part.Transparency<.25)==(stroke.group<=i),'Flame lane pulse out of sync')
    end
   end
   before=poseWrites
   effect:Warn(i,lead,rhythm)
   assert(poseWrites==before,style..' repeated same-frame writes')
  end
  effect:Warn(#rhythm,0,rhythm)
  for _,stroke in effect.pieces do
   assert(stroke.part.CFrame==stroke.frame and stroke.part.Transparency<.1,style..' did not close')
  end
  expected[style]=nil
  local snapshots=table.clone(faces)
  effect:Destroy()
  for _,f in snapshots do check(f.destroyed) end
  local impact=Effects.Build({},id,markers,true,nil,style)
  check(#impact.faces==0)
  impact:Destroy()
 end
end
assert(not next(expected))
print('PASS all 21 committed warning silhouettes, synchronized accents and fixed poses')
print('PASS '..count..' actual VFX budget/physics/fade/cleanup assertions (doubles)')
'''
with tempfile.NamedTemporaryFile('w',dir=R/'tests',suffix='.luau',delete=False) as f:
 f.write(pre+module+post);p=Path(f.name)
try:subprocess.run(['luau',str(p)],check=True,cwd=R)
finally:p.unlink()
client=(R/'src/StarterPlayer/StarterPlayerScripts/BossAttackAccents.client.luau').read_text()
for contract in ['count<5','Effects.Distance','not reduced()','impact==serial','now-at<=Effects.Lifetime','elseif s.mode=="warning" and (not warning','s.serial~=serial','not seen[model]','connection:Disconnect()']:
 assert contract in client,contract
service=(R/'src/ServerScriptService/BossService.luau').read_text()
impact=service.index('SetAttribute("BossAttackImpactSerial"')
assert service.rfind('if now>=b.strike.at then',0,impact)>service.rfind('if #targets==0',0,impact)
assert service.count('SetAttribute("BossAttackImpactSerial"')==1
assert service.index('warning:SetAttribute("BossMarkerCount",#strike.shapes)')<service.index('marker.CFrame=')<service.index('warning.Parent=b.model')
print('PASS visibility/reduced/cancel/stale/teardown and server-only impact source contracts')
pre2='''
local n=0;local function check(v)assert(v);n+=1 end
local now=0;local callback;local destroy;local built=0;local cleared=0;local lastMarkerCount
local delta={Magnitude=10,X=10,Y=3,Z=0}
local center={}
local coreOffset={X=0,Y=14,Z=0}
local pos=setmetatable({},{__sub=function(_,anchor)
 if anchor==center then return delta end
 return {Magnitude=delta.Magnitude,X=delta.X-coreOffset.X,Y=delta.Y-coreOffset.Y,Z=delta.Z-coreOffset.Z}
end})
local typeof=function(value)return value==center and 'Vector3' or type(value)end
local origin
local updates=0
local latestMarkers
local FX={Distance=140,Lifetime=.45,Build=function(_,id,markers,impact,sweepOrigin)
 latestMarkers=markers
 origin=sweepOrigin
 built+=1;lastMarkerCount=#markers;return {Destroy=function()cleared+=1 end,Step=function()end,Warn=function()updates+=1 end}
end}
local attrs={BossReducedEffects=false}
local targetAttrs={}
local function character()
 return {FindFirstChild=function()return {Position=pos}end,GetAttribute=function(_,k)return targetAttrs[k] end}
end
local player={Character={FindFirstChild=function()return {Position=pos}end},GetAttribute=function(_,k)return attrs[k]end,
 SetAttribute=function(_,k,v)attrs[k]=v end}
local Enum={PartType={Cylinder={Name='Cylinder'},Block={Name='Block'}}}
local localPoint={X=0,Y=0,Z=0}
local face="PendulumSweepTop"
local marker={Name='Hazard',Position=pos,Shape=Enum.PartType.Block,IsA=function(_,class)return class=='Part' end,
 FindFirstChild=function(_,key)return key==face and face end,
 CFrame={PointToObjectSpace=function()return localPoint end},Size={X=4,Y=8,Z=10}}
local a={BossAttackSerial=1,BossState='Windup',BossAttackAt=2}
local children={marker, marker}
local expected,warningSerial,hint=2,1,nil
local hintRange=30
local hintHeight=12
local order
local function newWarning()
 return {GetChildren=function()
  local result={}
  for i,child in children do
   local marker=table.clone(child)
   local index=order and order[i] or i
   marker.GetAttribute=function(_,key)if key=='BossMarkerIndex' then return index end end
   table.insert(result,marker)
  end
  return result
 end,GetAttribute=function(_,key)
  if key=='BossMarkerCount' then return expected end
  if key=='BossAttackSerial' then return warningSerial end
  if key=='BossAttackHint' then return hint end
  if key=='BossHintRange' then return hintRange end
  if key=='BossHintCenter' then return center end
  if key=='BossHintHeight' then return hintHeight end
 end}
end
local warning=newWarning()
local model={Name='metronome',GetAttribute=function(_,k)return a[k]end,FindFirstChild=function(_,k)if k=='Core'then return {Position=pos} elseif k=='DodgeWarning'then return warning end end}
local bosses={GetChildren=function()return {model}end,FindFirstChild=function(_,name)if model.Name==name then return model end end}
local world={FindFirstChild=function()return bosses end}
local workspace={GetServerTimeNow=function()return now end,FindFirstChild=function()return world end}
local disconnected=false
local Run={Heartbeat={Connect=function(_,fn)callback=fn;return {Disconnect=function()disconnected=true end}end}}
local Gui={ReducedMotionEnabled=false}
local rulesModule=require('../src/ReplicatedStorage/Shared/BossRules')
local timingModule=require('../src/ReplicatedStorage/Shared/BossAudioConfig')
local config={}
local pauseAt,lastStage
local function startup(stage)
 lastStage=stage
 if stage==pauseAt then coroutine.yield(stage) end
end
local shared={WaitForChild=function(_,name)startup(name);return name end}
local game={GetService=function(_,name)
 if name=='Players' then return {LocalPlayer=player}
 elseif name=='RunService' then return Run
 elseif name=='ReplicatedStorage' then return {WaitForChild=function(_,name)startup(name);return shared end}
 else return Gui end
end}
local script={Parent={WaitForChild=function(_,name)startup(name);return name end},Destroying={Connect=function(_,fn)destroy=fn end}}
local require=function(key)
 startup('require '..key)
 if key=='Config' then return config end
 if key=='BossRules' then return rulesModule end
 if key=='BossAudioConfig' then return timingModule end
 assert(key=='BossAttackEffects',key)
 return FX
end
'''
post2='''
a.BossState='Recovery';callback(.05);check(built==0)
a.BossState='Windup';a.BossAttackAt=-1;callback(.05);check(built==0)
a.BossAttackAt=2;a.BossAttackImpactSerial=1;callback(.05);check(built==0)
a.BossAttackImpactSerial=nil;children={marker};callback(.05);check(built==0 and cleared==0)
children={marker,marker};warningSerial=0;callback(.05);check(built==0)
warningSerial=1;children={marker,{Name='Other',IsA=function()return false end}}
callback(.05);check(built==0)
children={marker,marker};callback(.05);check(built==1 and cleared==0 and lastMarkerCount==2)
callback(.05);check(built==1)
warning=nil;callback(.05);check(cleared==1 and built==1)
warning=newWarning();warningSerial=2;a.BossAttackSerial=2;callback(.05);check(built==2)
a.BossAttackImpactSerial=2;a.BossAttackImpactAt=0;warning=nil;callback(.05);check(built==3 and cleared==2 and lastMarkerCount==2)
now=1;callback(.05);check(cleared==3)
warning=newWarning();warningSerial=3;a.BossAttackSerial=3;callback(.05);check(built==4)
attrs.BossReducedEffects=true;callback(.05);check(cleared==4)
attrs.BossReducedEffects=false;callback(.05);check(built==5)
player.Character=nil;callback(.05);check(cleared==5)
player.Character=character();callback(.05);check(built==6)
a.BossAttackAt=now;warning=nil;callback(.05);check(cleared==6 and built==6)
a.BossAttackImpactSerial=3;a.BossAttackImpactAt=now;callback(.05);check(built==7 and cleared==6)
now+=1;callback(.05);check(cleared==7)
warning=newWarning();warningSerial=4;a.BossAttackSerial=4;a.BossAttackAt=now+2;callback(.05);check(built==8)
local savedCharacter=player.Character
model.Name='conductor';attrs.BossReducedEffects=true;hint='Step off the circles'
expected=6;callback(.05);check(not attrs.BossCombatHint and cleared==8)
children={marker,marker,marker,marker,marker,marker};warningSerial=3
callback(.05);check(not attrs.BossCombatHint)
warningSerial=4;callback(.05)
assert(not attrs.BossCombatHint,'Bystander received a personal boss warning')
targetAttrs.BossTarget_conductor=3;callback(.05)
assert(not attrs.BossCombatHint,'Previous strike warned a bystander')
targetAttrs.BossTarget_conductor=4;callback(.05)
check(attrs.BossCombatHint==hint and built==8 and not attrs.ArenaBossCombatHint)
a.BossStadium=true;callback(.05);check(attrs.ArenaBossCombatHint==hint)
local previousHint=hint
hint='Step between lanes'
localPoint.X=2.5;callback(.05)
assert(attrs.ArenaBossCombatHint==hint,'Near the edge stopped showing the escape direction')
localPoint.X=4;callback(.05)
assert(attrs.ArenaBossCombatHint=='Stay in the clear','A player clear of a committed lane was told to leave their position')
localPoint.X=0;callback(.05)
assert(attrs.ArenaBossCombatHint==hint,'Returning to a marked lane did not restore the escape direction')
marker.Shape=Enum.PartType.Cylinder
localPoint.X=100;localPoint.Y=0;localPoint.Z=0;callback(.05)
assert(attrs.ArenaBossCombatHint==hint,'Disk warning used its local thickness as a ground coordinate')
localPoint.Y=6;callback(.05)
assert(attrs.ArenaBossCombatHint=='Stay in the clear','Disk warning did not recognize a clear position')
marker.Shape={Name='Ball'};callback(.05)
assert(attrs.ArenaBossCombatHint==hint,'Unexpected marker shape reported a clear position')
marker.Shape=Enum.PartType.Block;localPoint.X=0;localPoint.Y=0;hint=previousHint
a.BossStadium=nil;callback(.05);check(not attrs.ArenaBossCombatHint and attrs.BossCombatHint==hint)
delta.Y=-1;callback(.05)
assert(attrs.BossCombatHint==hint,'An admitted player below the arena center lost the windup warning')
delta.Y=12;callback(.05);check(attrs.BossCombatHint==hint)
delta.Y=12.01;callback(.05)
assert(not attrs.BossCombatHint,'A player above boss engagement received a dodge warning')
delta.Y=-12;callback(.05);check(attrs.BossCombatHint==hint)
delta.Y=-12.01;callback(.05);check(not attrs.BossCombatHint);delta.Y=3
coreOffset.X=4;delta.X=31;callback(.05)
assert(not attrs.BossCombatHint,'Core patrol extended the warning outside the combat ring')
coreOffset.X=-4;delta.X=30;callback(.05)
assert(attrs.BossCombatHint==hint,'Core patrol hid the warning at the combat ring edge')
coreOffset.X=0;delta.X=10
callback(.05);check(attrs.BossCombatHint==hint)
player.Character=nil;callback(.05);check(not attrs.BossCombatHint);player.Character=savedCharacter
callback(.05);check(attrs.BossCombatHint==hint)
now=a.BossAttackAt+.1;callback(.05)
assert(attrs.BossCombatHint==hint,'Live windup lost its HUD cue before impact')
now=a.BossAttackAt+.25;callback(.05);check(not attrs.BossCombatHint)
a.BossAttackAt=now+2;callback(.05);check(attrs.BossCombatHint==hint)
a.BossAttackImpactSerial=4;callback(.05);check(not attrs.BossCombatHint)
local active=warning
a.BossAttackImpactSerial=nil;warning=nil;callback(.05);check(not attrs.BossCombatHint)
warning=active;callback(.05);check(attrs.BossCombatHint==hint)
for _,case in ipairs({{'ignis','Step between lanes',3},{'leviathan','Find the center gap',2}}) do
 model.Name,hint,expected=table.unpack(case);hintRange=43
 targetAttrs['BossTarget_'..model.Name]=4
 children={marker,marker}
 if expected==3 then table.insert(children,marker) end
 delta.X=42;callback(.05);check(attrs.BossCombatHint==hint)
 delta.X=44;callback(.05);check(not attrs.BossCombatHint)
 delta.X=42;callback(.05);check(attrs.BossCombatHint==hint)
 table.remove(children);callback(.05);check(not attrs.BossCombatHint)
 table.insert(children,marker);callback(.05);check(attrs.BossCombatHint==hint)
end
-- A delayed folder removal cannot keep an expired or canceled accent visible.
attrs.BossReducedEffects=false;expected=2;children={marker,marker}
warning=newWarning();warningSerial=5;a.BossAttackSerial=5;a.BossAttackAt=now+1
callback(.05);check(built==9)
a.BossState='Recovery';callback(.05)
assert(cleared==9 and built==9,'Canceled windup retained its local accents while the folder lingered')
a.BossState='Windup';warningSerial=6;a.BossAttackSerial=6;a.BossAttackAt=now+1
callback(.05);check(built==10)
now=a.BossAttackAt+.1;callback(.05)
assert(cleared==9 and built==10,'Live windup lost its warning accent before impact')
a.BossAttackImpactSerial=6;callback(.05)
assert(built==10 and cleared==10 and not attrs.BossCombatHint,'Confirmed impact left a warning while its timestamp replicated')
a.BossState='Recovery';a.BossAttackImpactAt=now;callback(.05)
check(built==11 and cleared==10)
now+=1;callback(.05);check(cleared==11)
a.BossState='Windup';warningSerial=7;a.BossAttackSerial=7;a.BossAttackAt=now+1
callback(.05);check(built==12)
warning=nil
now=a.BossAttackAt;callback(.05);check(cleared==12)
now+=.3
a.BossAttackImpactSerial=7;a.BossAttackImpactAt=now;callback(.05)
check(built==12 and cleared==12)
a.BossState='Windup';warning=newWarning();warningSerial=8;a.BossAttackSerial=8;a.BossAttackAt=now+1
callback(.05);check(built==13)
now=a.BossAttackAt+.26;callback(.05)
assert(cleared==13 and built==13,'Expired windup retained its local accents while the folder lingered')
-- A complete current warning can arrive during the same grace window the HUD uses.
warningSerial=9;a.BossAttackSerial=9;a.BossAttackAt=now+1
targetAttrs['BossTarget_'..model.Name]=9
children={marker};now=a.BossAttackAt;callback(.05)
check(built==13 and not attrs.BossCombatHint)
children={marker,marker};now+=.1;callback(.05)
assert(built==14 and attrs.BossCombatHint==hint,'Late complete warning lost its initial accent')
now=a.BossAttackAt+.25;callback(.05)
check(built==14 and cleared==14 and not attrs.BossCombatHint)
warningSerial=10;a.BossAttackSerial=10;a.BossAttackAt=now-.26;callback(.05)
assert(built==14 and not attrs.BossCombatHint,'Expired late warning allocated a new accent')
warningSerial=11;a.BossAttackSerial=11;a.BossAttackAt=now-.1;a.BossAttackImpactSerial=11
callback(.05);check(built==14 and not attrs.BossCombatHint)
model.Name='metronome';a.BossAttackStyle='PendulumSweep'
warningSerial=12;a.BossAttackSerial=12;a.BossAttackAt=now+1
player.Character=character();targetAttrs.BossTarget_metronome=11
callback(.05);assert(built==15 and not origin,'Bystander received sweep exits')
targetAttrs.BossTarget_metronome=12
callback(.05);assert(built==16 and origin==pos,'Late assignment missed sweep exits')
callback(.05);check(built==16)
targetAttrs.BossTarget_metronome=nil;player.Character=character()
callback(.05);assert(built==17 and not origin,'Replacement avatar kept sweep exits')
targetAttrs.BossTarget_metronome=12;a.BossAttackImpactSerial=12;a.BossAttackImpactAt=now
callback(.05);assert(built==18 and cleared==17 and not origin,'Target change swallowed confirmed impact')
assert(updates>0,'Moving warning was not synchronized')
local previous=updates
Gui.ReducedMotionEnabled=true
warningSerial=13;a.BossAttackSerial=13;a.BossAttackAt=now+1;targetAttrs.BossTarget_metronome=13
face='ResonanceKickTop';callback(.05);assert(built==18,'Stale style stamped the wrong hazard')
face='PendulumSweepTop'
callback(.05);now+=.4;callback(.05)
assert(built==19 and cleared==18 and previous==updates,'Reduced motion must retain a static, silent-readable marker')
a.BossAttackImpactSerial=13;a.BossAttackImpactAt=now
callback(.05);assert(built==19 and cleared==19,'Reduced motion spawned a burst')
-- Replicated child order is not the authored pulse sequence. Partial and
-- malformed indices must not start the synchronized buildup.
Gui.ReducedMotionEnabled=false
model.Name='ignis';face='CinderTrailTop';a.BossAttackStyle='CinderTrail'
expected=5;warningSerial=14;a.BossAttackSerial=14;a.BossAttackAt=now+1.75
children={}
for i=1,5 do
 local m=table.clone(marker);m.Position={X=6-i};table.insert(children,m)
end
order={5,4,3,2,2};callback(.05);check(built==19)
order={5,4,3,2,0};callback(.05);check(built==19)
order={5,4,3,2,1};callback(.05);check(built==20)
for i=1,5 do check(latestMarkers[i].position.X==i and latestMarkers[i].surface==face) end
destroy();check(cleared==20 and disconnected and not attrs.BossCombatHint)
callback(.05);check(built==20)
print('PASS '..n..' actual client warning/impact/cancel/reduced/respawn/teardown checks')
'''
startup_checks='''
local function resume(thread)
 local ok,stage=coroutine.resume(thread)
 assert(ok,stage)
 return stage
end
config.ResonanceLayout={}
local hall=coroutine.create(startClient)
resume(hall)
assert(coroutine.status(hall)=='dead' and callback==nil and lastStage=='require Config',
 'Hall started boss attack accents')
config.ResonanceLayout=nil
for _,stage in {'Shared','Config','require Config','BossAttackEffects','require BossAttackEffects',
 'BossRules','require BossRules','BossAudioConfig','require BossAudioConfig'} do
 pauseAt=stage
 destroy=nil
 local thread=coroutine.create(startClient)
 assert(resume(thread)==stage and destroy,'Startup did not register destruction before yielding at '..stage)
 destroy()
 resume(thread)
 assert(coroutine.status(thread)=='dead' and callback==nil and lastStage==stage,
  'Destroyed script continued boss attack accent startup at '..stage)
end
print('PASS Hall skips boss attack modules and heartbeat; destruction stops each startup yield')
'''

def run_client(source, checks, expected_failure=None):
 with tempfile.NamedTemporaryFile('w',dir=R/'tests',suffix='.luau',delete=False) as f:
  f.write(pre2+'\nlocal function startClient()\n'+source+'\nend\n'+checks);p=Path(f.name)
 try:
  result=subprocess.run(['luau',str(p)],cwd=R,capture_output=True,text=True)
 finally:p.unlink()
 if expected_failure:
  assert result.returncode!=0 and expected_failure in result.stderr,result.stderr
  print('PASS negative control caught:',expected_failure)
 else:
  assert result.returncode==0,result.stderr
  print(result.stdout.strip())

run_client(client,'startClient()\n'+post2)
run_client(client,startup_checks)
hall_guard='if stopped or Config.ResonanceLayout then return end'
assert client.count(hall_guard)==1
run_client(client.replace(hall_guard,'if stopped then return end'),startup_checks,'Hall started boss attack accents')
run_client(client.replace(hall_guard,'if Config.ResonanceLayout then return end'),startup_checks,
 'Destroyed script continued boss attack accent startup at require Config')
for name,source in [
 ('reversed marker order',pre2+client.replace('markers[ordinal]=','markers[#markers+1]=')+post2),
 ('truncated third flame lane',pre+module.replace('for j=1,2 do\n     local z=(j-1.5)*length*.42','for j=1,3 do\n     local z=(j-2)*length*.31')+post),
 ('missing warning disk mask',pre+module.replace('corner.Parent=face','corner.Parent={} ')+post),
 ('warning keyline missing',pre+module.replace('keyline.Parent=face','keyline.Parent={} ')+post),
 ('unreadable violet warning',pre+module.replace('onInset and enamel or ink','ink')+post),
 ('inset leaks on teardown',pre+module.replace('face:Destroy()','do end')+post),
 ('bell corners outside warning',pre+module.replace('and .26 or .38','and .38 or .38')+post),
 ('inward chevrons',pre+module.replace('-arm*side*.69','arm*side*.69')+post),
 ('unbounded sweep accents',pre+module.replace(',-limit,limit)',',-100,100)')+post),
 ('lost late sweep assignment',pre2+client.replace('s.sweepTarget~=sweepTarget','false')+post2),
 ('bystander sweep exits',pre2+client.replace('and BossRules.WarningTargets(player.Character,model.Name,serial) and player.Character','and player.Character')+post2),
 ('personal warning for a bystander',pre2+client.replace('BossRules.WarningTargets(player.Character,model.Name,serial) and ','')+post2),
 ('canceled windup with lingering folder',pre2+client.replace('or model:GetAttribute("BossState")~="Windup" ', '')+post2),
 ('expired windup with lingering folder',pre2+client.replace('or not BossRules.WarningTimeOpen(deadline,now)) then', ') then')+post2),
 ('late live warning accent',pre2+client.replace('not BossRules.WarningTimeOpen(deadline,now)) then', 'deadline<=now) then')+post2),
 ('late live warning HUD',pre2+client.replace('and BossRules.WarningTimeOpen(deadline,now)\n', 'and deadline>now\n')+post2),
 ('late initial warning accent',pre2+client.replace('BossRules.WarningTimeOpen(deadline,now) and deadline-now<=4','deadline>now and deadline-now<=4')+post2),
 ('expired initial warning accent',pre2+client.replace('BossRules.WarningTimeOpen(deadline,now) and deadline-now<=4','deadline-now<=4')+post2),
 ('confirmed impact with delayed timestamp',pre2+client.replace(' or impact==serial or not BossRules.WarningTimeOpen', ' or not BossRules.WarningTimeOpen')+post2),
 ('confirmation accepted past the wait window',pre2+client.replace('s.mode=="awaiting" and now<=s.untilAt','s.mode=="awaiting"')+post2),
 ('partial warning admission',pre2+client.replace('if #children==expected then','if #children>0 then').replace('if received==expected then','if received>0 then')+post2),
 ('stale warning folder',pre2+client.replace('warning:GetAttribute("BossAttackSerial")==serial and ','')+post2),
 ('stale-warning admission',pre2+client.replace('and model:GetAttribute("BossState")=="Windup"','')+post2),
 ('always shows the escape action',pre2+client.replace('BossRules.DodgeHint(hint,children,root.Position)','hint')+post2),
 ('reduced effects hiding the hint',pre2+client.replace(' updateHint(player,root,models,now)',' if not reduced() then updateHint(player,root,models,now) end')+post2),
 ('fixed 30-stud hint radius',pre2+client.replace('distance<=range^2','distance<=30^2')+post2),
 ('boss core as hint anchor',pre2+client.replace('local delta=root.Position-center','local delta=root.Position-model:FindFirstChild("Core").Position')+post2),
 ('permissive warning height',pre2+client.replace('math.abs(delta.Y)<=height','math.abs(delta.Y)<=14')+post2),
 ('warning range padded for patrol',pre2+client.replace('distance<=range^2','distance<=(range+4)^2')+post2),
 ('Aurelia fallback would reuse captain streaks',pre+module.replace('  if id=="aurelia" then','  if false then')+post),
 ('Typhon fallback would reuse captain streaks',pre+module.replace('  elseif id=="typhon" then','  elseif false then')+post),
 ('Typhon warning loses contrast',pre+module.replace('local typhonWindup=id=="typhon" and not impact','local typhonWindup=false')+post),
 ('collapsed Typhon slam marks',pre+module.replace('local radius=length*.31','local radius=0')+post),
 ('Aurelia prongs leak into the gap',pre+module.replace('prong*width*.20','prong*width*.51')+post),
 ('captain siren motif',pre+module.replace('and width<length then','and false then')+post),
 ('repeated windup property writes',pre+module.replace('  if not impact then return end\n','')+post),
 ('wrong initial warning opacity',pre+module.replace('p.Transparency=impact and .25 or .35','p.Transparency=.25')+post),
 ('frozen impact lift',pre+module.replace('entry.frame+rise','entry.frame')+post),
]:
 with tempfile.NamedTemporaryFile('w',dir=R/'tests',suffix='.luau',delete=False) as f:
  f.write(source);p=Path(f.name)
 try:
  result=subprocess.run(['luau',str(p)],cwd=R,capture_output=True,text=True)
  assert result.returncode!=0,'Negative control survived: '+name
 finally:p.unlink()
 print('PASS negative control:',name)
