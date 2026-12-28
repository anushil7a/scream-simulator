"""Execute actual upload-free boss surface renderer and streaming controller with vector/instance mocks."""
from pathlib import Path
import subprocess,tempfile
R=Path(__file__).resolve().parents[1]
data=(R/'src/ReplicatedStorage/Shared/BossVisualData.luau').read_text()
render=(R/'src/StarterPlayer/StarterPlayerScripts/BossAppearance.luau').read_text().split('local Appearance=',1)[1]
controller=(R/'src/StarterPlayer/StarterPlayerScripts/BossVisualController.luau').read_text()
pre=r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local V={};V.__index=function(t,k)if k=='Magnitude' then return math.sqrt(t:Dot(t)) elseif k=='Unit' then return t/t.Magnitude else return V[k] end end
function V:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V:Cross(b)return Vector3.new(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
V.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
V.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
V.__div=function(a,b)return Vector3.new(a.X/b,a.Y/b,a.Z/b)end
V.__unm=function(a)return a*-1 end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end}
local CF={};CF.__mul=function(a,b)return a end
CFrame={new=function(...)return setmetatable({values={...}},CF)end,fromMatrix=function(p,r,u,b)return {p=p,r=r,u=u,b=b}end}
Color3={fromRGB=function(...)return {...}end};Enum={Material={Neon=1,SmoothPlastic=2,Metal=3,Slate=4,Fabric=5},SurfaceType={Smooth=1},PartType={Block=1,Ball=2,Cylinder=3}}
local created={}
Instance={new=function(class)local o={ClassName=class};table.insert(created,o);return o end}
'''
post=r'''
local function model()return {SetAttribute=function(self,k,v)self[k]=v end}end
for id,entries in pairs(Data) do
 for _,entry in ipairs(entries) do
  if entry.kind=="Surface" then
   local used={}
   for _,triangle in ipairs(entry.triangles) do
    for _,index in ipairs(triangle) do used[index+1]=true end
   end
   for i=1,#entry.vertices do check(used[i],id.." unused collision vertex in "..entry.name) end
  end
 end
end
-- Check the unposed geometry too. Reduced motion can hold this rest pose.
do
 local spindle,pendulum,coat,vest,skirt=0,0,0,0,0
 for _,e in ipairs(Data.metronome) do
  if e.name=="ClockSpindle" then
   spindle+=1
   check(e.position[3]+e.size[1]/2>=-1.26 and e.position[3]-e.size[1]/2<=-1.49,"Clock spindle detached")
  elseif e.name=="Pendulum" or e.name=="PendulumTip" then
   pendulum+=1
   check(e.position[3]<-1.46,"Pendulum crosses cheek inlay")
  end
 end
 for _,e in ipairs(Data.conductor) do
  if e.name=="LongSplitCoat" then
   coat+=1
   for _,p in ipairs(e.vertices) do
    check(p[3]>.32+(4.7-p[2])*.24,"Coat hem intersects trousers")
   end
  elseif e.name=="VestTail" then
   vest+=1
   for _,p in ipairs(e.vertices) do check(p[2]>3.6 or p[3]<-.75,"Vest tucked into knee") end
  end
 end
 for _,e in ipairs(Data.ignis) do
  if e.name=="SkirtArmor" then
   skirt+=1
   for _,p in ipairs(e.vertices) do check(p[2]>3.5 or p[3]<-1.28,"Skirt intersects greave") end
  end
 end
 check(spindle==1 and pendulum==2 and coat==2 and vest==2 and skirt==2,"Missing fitted geometry")
end
-- Ignis's shoulder banks need visible splay, three stepped bell mouths and seated staff lines.
for _,side in ipairs({-1,1}) do
 local pipes,brass,bores,staff,lines={},{},{},nil,0
 for _,entry in ipairs(Data.ignis) do
  if entry.position and entry.position[1]*side>0 then
   if entry.name=="OrganPipe" then table.insert(pipes,entry)
   elseif entry.name=="PipeMouth" and entry.color[1]>200 then table.insert(brass,entry)
   elseif entry.name=="PipeMouth" and entry.color[1]<40 then table.insert(bores,entry)
   elseif entry.name=="ShoulderMusicStaff" then staff=entry
   elseif entry.name=="StaffLine" and entry.rotation[4]*side>.16 and entry.size[2]>=.045 then lines+=1 end
  end
 end
 check(#pipes==3 and #brass==3 and #bores==3,"Ignis lost its three paired brass lips and dark bores")
 check(staff and staff.rotation[4]*side>.16 and staff.size[3]>=.18 and lines==3,
  "Ignis shoulder staff flattened or separated from its housing")
 for i,pipe in ipairs(pipes) do
  local lip,bore=brass[i],bores[i]
  local rise=(bore.position[2]-lip.position[2])
  check(pipe.kind=="Cylinder" and pipe.rotation[1]*side>.05 and (i==1 or pipe.size[2]>pipes[i-1].size[2]),
   "Ignis organ pipes lost their outward splay or width progression")
  check(rise>.06 and bore.size[2]<lip.size[2]*.8 and bore.size[2]>lip.size[2]*.6
   and (i==1 or lip.position[2]>brass[i-1].position[2]+.2),"Ignis mouth lost a graduated contrasting bore")
 end
end
-- Under Astral lighting the cloth, bell enamel and gold lip must retain distinct values.
local coatCount,sleeveCount,vestCount,bellCount,lipCount=0,0,0,0,0
for _,entry in ipairs(Data.conductor) do
 local color=entry.color
 if entry.name=="LongSplitCoat" then
  coatCount+=1
  check(entry.material=="SmoothPlastic" and entry.reflectance==0 and color[2]>=80 and color[3]>color[1]+45,"Conductor coat lost the readable violet cloth")
 elseif entry.name=="Sleeve" then
  sleeveCount+=1
  check(entry.material=="SmoothPlastic" and entry.reflectance==0 and color[2]>color[1] and color[3]>=165,"Conductor sleeves lost their tailored blue contrast")
 elseif entry.name=="Waistcoat" then
  vestCount+=1
  check(entry.material=="SmoothPlastic" and entry.reflectance==0 and color[2]>=60 and color[3]>=145,"Conductor waistcoat lost its midtone")
 elseif entry.name:match("^OrbitBell%d+$") then
  bellCount+=1
  check(entry.material=="SmoothPlastic" and entry.reflectance==0 and color[1]>=125
   and color[3]>color[1]+45,"Conductor bell shell lost saturated non-emissive enamel")
 elseif entry.name=="BellGoldLip" then
  lipCount+=1
  check(entry.material=="Metal" and color[1]>=225 and color[2]>=170 and color[2]>color[3]+70,
   "Conductor bell rim lost the bright metallic gold contrast")
 end
end
check(coatCount==2 and sleeveCount==2 and vestCount==1 and bellCount==6 and lipCount==6,
 "Conductor coat or bell assembly count changed")
local materials={}
-- Preserve the readable rear silhouette seen when circling a moving boss.
-- Catch detached emblems, lost costume layers and hidden generator overruns.
local signatures={
 metronome={"EnamelDoor","TimeDial","HourMark","TimeHand"},
 golem={"ReactorCase","ReactorLouvre","ReactorCoil","EarVent"},
 ignis={"Firebox","FurnaceFin","Vane","FinRidge"},
 leviathan={"AnchorRing","RearBraid","SirenBack"},
 conductor={"Corona","EclipseUmbra","NightSilk","EveningStar"},
 aurelia={"LyreField","LyreStrut","TridentSpine","HelmetWing"},
 typhon={"TremorTasset","TassetRim","HelmetFin","SpinalClasp"},
}
for id,entries in pairs(Data) do
 local names,budget={},0
 for _,e in ipairs(entries) do
  names[e.name]=true
  budget+=if e.kind=="Surface" then 2*#e.triangles else 1
  if e.name=="LyreField" then
   for _,point in ipairs(e.vertices) do
    local y=point[2]
    local back=y>=4.42 and .56+.13*(y-4.42)/1.14 or .68-.12*(y-3.12)/1.30
    local gap=point[3]-back
    check(gap>.01 and gap<.03,"Lyre plate separated from the cuirass")
   end
  end
 end
 for _,key in ipairs(signatures[id]) do check(names[key],"Missing fitted costume "..key) end
 check(budget<=(id=="leviathan" and 435 or 450),"Worst-case native part cap "..id)
 if id=="leviathan" then
  local cheeks={};local overlap=false
  for _,entry in ipairs(entries) do
   if entry.name=="CheekFeather" then
    local v=entry.vertices[1];local side=v[1]<0 and -1 or 1
    if cheeks[side] then
     check(math.abs(cheeks[side]-v[3])>.015,"Captain cheek feathers are coplanar")
    end
    cheeks[side]=v[3]
   elseif entry.name=="GullRuff" then
    overlap=entry.vertices[1][2]>6.86 and entry.vertices[#entry.vertices][2]>6.86
   end
  end
  check(cheeks[-1] and cheeks[1] and overlap,"Captain cheek seam opened")
 end
 created={};local pauses=0
 local parent=model()
 local ok,n=Appearance.Build(parent,id,Vector3.new(0,32,0),function()return true end,function()pauses+=1 end)
 check(ok and n==#created and n<=450,'part budget '..id)
 check(parent.GeometryReady==true and parent.GeometryPartCount==n,'native-ready marker missing')
 check(pauses>0,'construction not batched')
 local area=0;local wanted=0
 for _,p in ipairs(created) do
  materials[p.Material]=true
  check(type(p.Reflectance)=='number' and p.Reflectance>=0 and p.Reflectance<=.055,'excessive reflectance')
  check(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery,'visual mutated physics')
  check(p.TopSurface==Enum.SurfaceType.Smooth,'stud surfaces remain')
  check(p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0,'invalid part dimensions')
  if p.ClassName=='WedgePart' then
   area+=p.Size.Y*p.Size.Z/2
   check(math.abs(p.CFrame.r:Dot(p.CFrame.u))<.001 and math.abs(p.CFrame.r.Magnitude-1)<.001,'bad wedge basis')
  end
 end
 for _,e in ipairs(entries) do if e.kind=='Surface' then for _,f in ipairs(e.triangles) do
  local a=Vector3.new(table.unpack(e.vertices[f[1]+1]));local b=Vector3.new(table.unpack(e.vertices[f[2]+1]));local c=Vector3.new(table.unpack(e.vertices[f[3]+1]))
  wanted+=(b-a):Cross(c-a).Magnitude/2
 end end end
 check(math.abs(area-wanted)<.01,'wedge surface area changed '..id)
 print(id..': '..n..' native parts / '..pauses..' batches')
 created={};local canceled=false
 check(not Appearance.Build(model(),id,Vector3.new(0,0,0),function()return not canceled end,function()canceled=true end),'cancel ignored')
 check(#created<=34,'cancellation exceeded batch budget')
end
check(materials[Enum.Material.Metal] and materials[Enum.Material.Slate] and materials[Enum.Material.Fabric],'material hierarchy absent')
check(not Appearance.Build(model(),'missing',Vector3.new(0,0,0),function()return true end,function()end),'unknown id')
-- Exact production geometry expands around ground, not the raised aim core.
for _,groundY in ipairs({0,16,32,64})do
 local center,scale=Appearance.FromCore(Vector3.new(10,groundY+7,-20),{scale=1.4,aimHeight=7})
 check(center.Y==groundY and center.X==10 and center.Z==-20 and scale==1.4,'ground anchor scaled or hardcoded')
 for id in pairs(Data)do
  created={};local one=model();Appearance.Build(one,id,center,function()return true end,function()end)
  local baseline=created;created={};local larger=model()
  Appearance.Build(larger,id,center,function()return true end,function()end,scale)
  check(#created==#baseline and larger.VisualScale==1.4,'scaled count/marker changed')
  for i,p in ipairs(created)do
   local before=baseline[i]
   check(p.Name==before.Name and p.Material==before.Material and p.Reflectance==before.Reflectance,'boss identity/material changed')
   local wantSize=before.Size*scale
   if p.ClassName=='WedgePart' then wantSize=Vector3.new(.015,wantSize.Y,wantSize.Z) end
   check((p.Size-wantSize).Magnitude<.0001,'scaled dimensions wrong '..id..' '..i..' '..p.Name..' '..p.ClassName..' '..(p.Size-wantSize).Magnitude)
   local pos=p.CFrame.p or p.CFrame.values[1]
   local oldPos=before.CFrame.p or before.CFrame.values[1]
   check((pos-(center+(oldPos-center)*scale)).Magnitude<.0001,'scaled position moved ground')
   if p.ClassName=='WedgePart' then
    check((p.CFrame.r-before.CFrame.r).Magnitude<.0001 and (p.CFrame.u-before.CFrame.u).Magnitude<.0001,'scaled surface rotated')
   end
   check(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,'scale changed physics')
  end
 end
end
-- Compare the actual prior 1.4 render to the production 2.8 render;
-- doubling counts is not acceptable and thin wedges must double as well.
for _,groundY in ipairs({0,20,136})do
 local center,scale=Appearance.FromCore(Vector3.new(12,groundY+14,22),{scale=2.8,aimHeight=14})
 check(center.Y==groundY and scale==2.8,'double build lifted floor or clamped scale')
 for id in pairs(Data)do
  created={};local baseline=model()
  check(Appearance.Build(baseline,id,center,function()return true end,function()end,1.4),'old fixture missing')
  local old=created;created={};local new=model()
  check(Appearance.Build(new,id,center,function()return true end,function()end,scale),'double fixture missing')
  check(#old==#created and new.VisualScale==2.8,'double geometry part count changed')
  for i,p in ipairs(created)do
   local q=old[i];local a=p.CFrame.p or p.CFrame.values[1];local b=q.CFrame.p or q.CFrame.values[1]
   check(q.Name==p.Name and q.Material==p.Material and not p.CanCollide and not p.CanQuery and not p.CanTouch,'double build altered identity/physics')
   check((p.Size-q.Size*2).Magnitude<.0001 and (a-center-(b-center)*2).Magnitude<.0001,'not 2x in actual mesh coordinates')
  end
 end
end
for _,bad in ipairs({'bad',{},0/0,math.huge,-math.huge})do
 check(Appearance.Scale(bad)==1,'unsafe scale accepted')
 local ground,scale=Appearance.FromCore(Vector3.new(0,37,0),{scale=bad,aimHeight=bad})
 check(ground.Y==32 and scale==1,'unsafe anchor accepted')
end
check(Appearance.Scale(-3)==1 and Appearance.Scale(99)==2.8,'scale unbounded')
local fallback,s=Appearance.FromCore(Vector3.new(0,37,0),nil)
check(fallback.Y==32 and s==1,'old caller compatibility lost')
local pending={};local models={};local builds=0
local ctl=Controller.new({create=function(id)local m={Parent=true,id=id,Destroy=function(self)self.Parent=nil;self.destroyed=true end};table.insert(models,m);return m end,
 spawn=function(fn)table.insert(pending,fn)end,pause=function()end,
 build=function(model,id,center,alive,pause,scale)builds+=1;model.receivedScale=scale;check(alive(),'stale build not gated');return true end})
local a={id='metronome',source={Parent=true},center=Vector3.new(0,32,0),scale=1.4}
local b={id='golem',source={Parent=true},center=Vector3.new(300,0,0)}
ctl:Step(Vector3.new(0,35,0),{a,b});check(#models==1,'nearest selection')
pending[1]();check(models[1].receivedScale==1.4,'controller lost scale');ctl:Step(Vector3.new(1,35,0),{a,b});check(#models==1,'repeated activation')
ctl:Step(Vector3.new(300,3,0),{a,b});check(models[1].destroyed and #models==2,'switch cleanup')
pending[2]();ctl:Step(nil,{a,b});check(models[2].destroyed and ctl.current==nil,'respawn cleanup')
ctl:Step(Vector3.new(300,3,0),{b});b.source.Parent=nil;pending[3]();check(ctl.current==nil,'stream-out during build')
ctl:Destroy();ctl:Step(Vector3.new(0,35,0),{a});check(ctl.current==nil,'destroyed controller restarted')
local handoffs={}
local stable=Controller.new({
 create=function(id)
  table.insert(handoffs,id)
  return {Parent=true,Destroy=function(self)self.Parent=nil end}
 end,
 spawn=function(fn)fn()end,build=function()return true end,
})
local west={id='aurelia',source={Parent=true},center=Vector3.new(0,0,0)}
local east={id='golem',source={Parent=true},center=Vector3.new(250,0,0)}
local pair={west,east}
stable:Step(Vector3.new(120,0,0),pair)
for _,x in ipairs({130,120,130,120,130}) do stable:Step(Vector3.new(x,0,0),pair) end
check(#handoffs==1 and stable.current.id=='aurelia','Small midpoint crossings rebuilt nearby bosses')
stable:Step(Vector3.new(145,0,0),pair)
check(#handoffs==2 and stable.current.id=='golem','Boss failed to switch after a clear approach')
stable:Step(Vector3.new(120,0,0),pair)
check(#handoffs==2 and stable.current.id=='golem','Return crossing lost the current boss too early')
stable:Step(Vector3.new(120,0,0),{west})
check(#handoffs==3 and stable.current.id=='aurelia','Missing current source blocked a replacement')
stable:Step(Vector3.new(180,0,0),{west})
check(stable.current==nil,'Boss stayed resident at the hard distance limit')
stable:Destroy()
local queued={};local replacements={}
local changing=Controller.new({create=function()local m={Parent=true,Destroy=function(self)self.Parent=nil end};table.insert(replacements,m);return m end,
 spawn=function(fn)table.insert(queued,fn)end,pause=function()end,build=function(_,_,_,alive,_,scale)check(alive() and scale==1.6,'stale scale build');return true end})
local moving={id='metronome',source={Parent=true},center=Vector3.new(0,32,0),scale=1.4}
changing:Step(Vector3.new(0,32,0),{moving})
local updated={id=moving.id,source=moving.source,center=moving.center,scale=1.6}
changing:Step(Vector3.new(0,32,0),{updated});queued[1]();queued[2]()
check(#replacements==2 and not replacements[1].Parent,'scale change failed to replace/cancel')
changing:Destroy()
local presentation,poseCalls,published={},0,0
local defended={Parent=true}
local posed=Controller.new({
 create=function()
  local m={Parent="staging",Destroy=function(self)self.Parent=nil end};table.insert(presentation,m);return m
 end,
 spawn=function(fn)fn()end,pause=function()end,
 canBuild=function(source)return not source.defeated end,
 build=function(model)
  check(model.Parent=="staging","Unfinished boss entered Workspace")
  model.built=true;return true
 end,
 prepare=function(model)
  check(model.built and model.Parent=="staging","Boss exposed before motion preparation")
 end,
 animate=function(current)
  poseCalls+=1
  if not current.shown then check(current.visual.Parent=="staging","Boss exposed before its first pose") end
  if current.source.invalidPose then return false end
  current.visual.posed=true;return true
 end,
 show=function(model)
  check(model.built and model.posed,"Boss shown before its first successful pose")
  published+=1;model.Parent="workspace"
 end,
})
local staged={id='aurelia',source=defended,center=Vector3.new(0,32,0),scale=2.8}
posed:Step(Vector3.new(0,32,0),{staged})
check(presentation[1].Parent=="staging" and published==0,"Boss appeared before first animation")
posed:Animate(10,.03,false)
check(presentation[1].Parent=="workspace" and published==1,"First successful pose did not reveal boss")
posed:Animate(11,.03,false)
check(published==1 and poseCalls==2,"Visible boss was published again instead of animating")
posed:Clear()
posed:Step(Vector3.new(0,32,0),{staged});defended.defeated=true
posed:Animate(12,.03,false)
check(presentation[2].Parent==nil and published==1 and poseCalls==2,"Defeat before first pose revealed a stale rig")
defended.defeated=false;defended.invalidPose=true
posed:Step(Vector3.new(0,32,0),{staged});posed:Animate(13,.03,false)
check(presentation[3].Parent==nil and published==1,"Failed first pose exposed a broken rig")
posed:Destroy()
print('PASS '..checks..' boss visual geometry/lifecycle mock assertions; not native rendering')
'''
code=pre+'\nlocal Data=(function()\n'+data+'\nend)()\nlocal Appearance=(function()\nlocal Appearance='+render+'\nend)()\nlocal Controller=(function()\n'+controller+'\nend)()\n'+post
def run(body, expected=None):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False) as f:f.write(body);name=f.name
 try:result=subprocess.run(['luau',name],cwd=R,capture_output=True,text=True)
 finally:Path(name).unlink()
 if expected:
  assert result.returncode and expected in result.stdout+result.stderr,result.stdout+result.stderr
  print('PASS scaling negative control:',expected)
 else:
  assert result.returncode==0,result.stdout+result.stderr
  print(result.stdout.strip())
run(code)
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.aurelia) do
 if piece.name=="LyreField" then piece.vertices[1][3]+=.1 end
end
local Controller=(function()""",1),'Lyre plate separated from the cuirass')
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.leviathan) do
 if piece.name=="SirenBack" then piece.name="Detached" end
end
local Controller=(function()""",1),'Missing fitted costume SirenBack')
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.leviathan) do
 if piece.name=="CheekFeather" then piece.vertices[1][3]=-.7 end
end
local Controller=(function()""",1),'Captain cheek feathers are coplanar')
for old,new,message in [
 ('local SWITCH_ADVANTAGE=16','local SWITCH_ADVANTAGE=0','Small midpoint crossings rebuilt nearby bosses'),
 ('local SWITCH_ADVANTAGE=16','local SWITCH_ADVANTAGE=64','Boss failed to switch after a clear approach'),
 ('distance<VISUAL_RANGE and rank<best','rank<best','Boss stayed resident at the hard distance limit'),
 ('p.Size=Vector3.new(table.unpack(entry.size))*scale','p.Size=Vector3.new(table.unpack(entry.size))','scaled dimensions wrong'),
 ('center+v[1]*scale','center+v[1]','scaled position moved ground'),
 ('math.clamp(height,0,20)','5','ground anchor scaled or hardcoded'),
 ('chosen.center,alive,options.pause,chosen.scale','chosen.center,alive,options.pause','controller lost scale'),
 ('options.show(current.visual);current.shown=true','current.shown=true','First successful pose did not reveal boss'),
 ('   local ok,healthy,finished=pcall(options.animate,current,now,dt,reduced)',
  '   if options.show and not current.shown then options.show(current.visual) end\n   local ok,healthy,finished=pcall(options.animate,current,now,dt,reduced)',
  'Boss shown before its first successful pose'),
 ('if options.show and not current.shown and not canBuild(current.source) then self:Clear();return end','','Defeat before first pose revealed a stale rig'),
]:
 assert code.count(old)==1,old
 run(code.replace(old,new),message)
run(code.replace('local Controller=(function()',"""for _,pipe in ipairs(Data.ignis) do
 if pipe.name=="OrganPipe" then pipe.rotation[1]=0 end
end
local Controller=(function()""",1),'Ignis organ pipes lost their outward splay or width progression')
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.conductor) do
 if piece.name=="LongSplitCoat" then piece.color={89,40,137} end
end
local Controller=(function()""",1),'Conductor coat lost the readable violet cloth')
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.conductor) do
 if piece.name=="LongSplitCoat" or piece.name=="Sleeve" or piece.name=="Waistcoat" then piece.material="Fabric" end
end
local Controller=(function()""",1),'Conductor waistcoat lost its midtone')
run(code.replace('local Controller=(function()',"""for _,piece in ipairs(Data.conductor) do
 if piece.name:match("^OrbitBell%d+$") then piece.material="Fabric" end
end
local Controller=(function()""",1),'Conductor bell shell lost saturated non-emissive enamel')
# Wiring contracts complement executable anchor/controller/renderer tests.
client=(R/'src/StarterPlayer/StarterPlayerScripts/BossVisuals.client.luau').read_text()
assert 'Appearance.FromCore(core.Position,specs[model.Name])' in client
assert 'center=center,scale=scale' in client
assert 'model.Parent=script;return model end,' in client, 'Boss construction can render before assembly'
assert 'show=function(model)model.Parent=workspace end,' in client
assert 'local specs={};for _,spec in ipairs(Catalog.Entries)' in client
print('PASS normal streamed-client catalog wiring')
