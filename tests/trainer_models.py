"""Actual makeBot/helpers differential against d05f431. Mock Instances, RNG and symbolic CFrames;
not native physics, rendering, animation or Roblox RNG-value evidence. Requires local baseline Git object.
"""
from pathlib import Path
import subprocess,tempfile,sys
R=Path(__file__).resolve().parents[1]
PATH='src/ServerScriptService/World.luau'
BASE='d05f431'
current=(R/PATH).read_text(encoding='utf8')
map10='MapId="Map10"' in (R/'src/ReplicatedStorage/Shared/CompactLayout.luau').read_text(encoding='utf8')
try:baseline=subprocess.check_output(['git','show',BASE+':'+PATH],cwd=R,text=True,encoding='utf8',stderr=subprocess.PIPE)
except subprocess.CalledProcessError as exc:raise SystemExit('Trainer differential requires local Git object d05f431; no network fetch attempted.') from exc
def extracted(s):
 return (s[s.index('local C = {'):s.index('local function vehicle(')]+
 s[s.index('local names = {'):s.index('local function faceToward(')]+
 s[s.index('local function makeBot('):s.index('local function atmosphere()')])
SETUP=r'''
local count=0;local function check(v,m)assert(v,m);count+=1 end
local function fixture(sourceFactory,index,role,tier,compact,jobMode,height)
 local nodes={};local rngLog={};local Enum=setmetatable({},{__index=function(t,k)local v=setmetatable({},{__index=function(_,n)return k..'.'..n end});rawset(t,k,v);return v end})
 local vector={}
 local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector)end}
 vector.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
 vector.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
 vector.__div=function(a,b)return Vector3.new(a.X/b,a.Y/b,a.Z/b)end
 vector.__index=function(a,k)if k=='Magnitude' then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end end
 local Vector2={new=function(x,y)return {X=x,Y=y}end}
 local CF={};CF.__mul=function(a,b)return setmetatable({op='multiply',a=a,b=b},CF)end
 CF.__index={ToObjectSpace=function(a,b)return setmetatable({op='objectSpace',a=a,b=b},CF)end}
 local CFrame={new=function(...)return setmetatable({op='new',values={...}},CF)end,
  Angles=function(...)return setmetatable({op='angles',values={...}},CF)end,
  lookAt=function(...)return setmetatable({op='lookAt',values={...}},CF)end}
 local Color3={fromRGB=function(r,g,b)return {R=r,G=g,B=b}end,new=function(r,g,b)return {R=r*255,G=g*255,B=b*255}end}
 local function tuple(...)return {...}end
 local UDim={new=tuple};local UDim2={fromOffset=tuple,fromScale=tuple,new=tuple};local NumberRange={new=tuple};local NumberSequence={new=tuple};local ColorSequence={new=tuple}
 local methods={}
 function methods:SetAttribute(k,v)self.attributes[k]=v end
 function methods:GetAttribute(k)return self.attributes[k] end
 function methods:SetStateEnabled(k,v)self.states[k]=v end
 function methods:FindFirstChild(name)for _,n in ipairs(nodes)do if n.Parent==self and n.Name==name then return n end end end
 function methods:SetNetworkOwner(v)self.networkOwnerWasSet=true end
 local Instance={new=function(kind)local o=setmetatable({ClassName=kind,Name=kind,attributes={},states={},Transparency=0,Anchored=false},{__index=methods});table.insert(nodes,o);return o end}
 local Random={new=function(seed)local state=seed;return {NextInteger=function(_,a,b)state=(state*48271)%2147483647;table.insert(rngLog,{'int',a,b,state});return a+state%(b-a+1)end,NextNumber=function(_,a,b)state=(state*48271)%2147483647;table.insert(rngLog,{'number',a,b,state});return (a or 0)+(state/2147483647)*((b or 1)-(a or 0))end}end}
 local Config={CompactCity=compact,BotMaxHealth=80};local TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')
 local World={Bots={}};local RunService={IsRunning=function()return false end}
 local Collection={AddTag=function(_,model,tag)model.tag=tag end}
 local task={spawn=function()error('Unexpected constructor worker')end,delay=function()error('Unexpected delay')end}
 local function typeof(v)return getmetatable(v)==CF and 'CFrame' or type(v)end
 local make=sourceFactory(Instance,Enum,Vector3,Vector2,CFrame,Color3,UDim,UDim2,NumberRange,NumberSequence,ColorSequence,Random,Config,TrainingRules,World,RunService,Collection,task,typeof)
 local parent=Instance.new('Folder');parent.Name='Residents'
 local training=tier and TrainingRules.Tiers[tier]
 if training and height then training=table.clone(training);training.y=height end
 local job=jobMode and {name=role=='Gardener' and 'Mar Soler' or 'Authored '..role,
  stations={{position=Vector3.new(1,3+(height or 0),2)}},quests={'garden'}} or nil
 local returned=make(parent,index,-245,-100,role,job,training,height)
 return {nodes=nodes,bot=World.Bots[1],rng=rngLog,returned=returned}
end
local function path(o)if not o then return 'nil'end;return (o.Parent and path(o.Parent)..'/' or '')..o.Name..':'..o.ClassName end
local function serial(v,seen)
 if type(v)~='table'then return tostring(v)end
 if v.ClassName then return '@'..path(v)end
 local keys={};for k in pairs(v)do table.insert(keys,k)end;table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
 local out={};for _,k in ipairs(keys)do table.insert(out,tostring(k)..'='..serial(v[k]))end;return '{'..table.concat(out,';')..'}'
end
local function added(o)return o.Name:sub(1,7)=='Academy' or (o.Parent and o.Parent.Name:sub(1,7)=='Academy')end
local gardenTools={GardenApron='Torso',GardenApronTie='Torso',GardenApronBackStrap='Torso',
 WateringCan='Right Arm',CanRim='Right Arm',CanFoot='Right Arm',CanSpout='Right Arm',
 CanRose='Right Arm',CanHandleTop='Right Arm',CanHandleBack='Right Arm',CanHandleBottom='Right Arm'}
local gardenHat={GardenHatBrim='Head',GardenHatCrown='Head',GardenHatBand='Head'}
local oldCan={WateringCan=true,CanSpout=true}
local oldHat={Beanie=true,BeanieBand=true}
local function inKit(node,kit,hat)
 while node and node.ClassName~='Model' do
  if node.ClassName=='Part' and (kit[node.Name] or hat and hat[node.Name]) then return true end
  node=node.Parent
 end
 return false
end
local function checkGardener(a,b,kit)
 local expected=table.clone(gardenTools)
 if b.bot.job then
  check(b.bot.model:GetAttribute('DisplayName')=='Mar Soler','Gardener identity changed')
  for name,target in pairs(gardenHat) do expected[name]=target end
 end
 local parts,welds,attachments,emitters={},{},0,0
 for _,node in ipairs(kit) do
  if node.ClassName=='Part' then
   check(expected[node.Name] and not parts[node.Name] and node.Parent==b.bot.model,'Gardener kit inventory changed')
   check(node.Massless and not node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch
    and node.CollisionGroup=='Residents' and next(node.attributes)==nil,'Unsafe Gardener cosmetic')
   parts[node.Name]=node
  elseif node.ClassName=='WeldConstraint' then
   local part=node.Part1
   check(part and node.Parent==part and expected[part.Name]==node.Part0.Name
    and node.Part0.Parent==b.bot.model and not welds[part.Name],'Gardener cosmetic attachment changed')
   welds[part.Name]=true
  elseif node.ClassName=='Attachment' then
   attachments+=1
   check(node.Parent==b.bot.jobTool and node.CFrame.op=='objectSpace' and node.CFrame.b.op=='lookAt',
    'Gardener outlet lost the tank-relative pour axis')
  elseif node.ClassName=='ParticleEmitter' then
   emitters+=1
   check(node==b.bot.water and node.Parent.Parent==b.bot.jobTool,'Gardener emitter left the can')
   check(serial(node)==serial(a.bot.water),'Gardener emitter identity changed')
   local oldProperties,newProperties=table.clone(a.bot.water),table.clone(node)
   oldProperties.ClassName=nil;newProperties.ClassName=nil
   check(serial(oldProperties)==serial(newProperties),'Gardener emitter controls changed')
  else error('Unexpected Gardener cosmetic object') end
 end
 for name in pairs(expected) do check(parts[name] and welds[name],'Missing Gardener cosmetic or weld') end
 check(attachments==1 and emitters==1 and b.bot.jobTool==parts.WateringCan,'Gardener can or emitter inventory changed')
end
local function compare(a,b,trainer)
 check(b.returned==b.bot,"makeBot must return registered bot for every role")
 check(serial(a.rng)==serial(b.rng),'RNG draw sequence changed')
 -- Only sanitation workers retain the old maintenance lists.
 if b.bot.role~='Sanitation' then
  for _,key in ipairs({'cleaningParts','repairParts'}) do
   check(next(a.bot[key])==nil and b.bot[key]==nil,'Unexpected maintenance inventory for '..b.bot.role)
   a.bot[key]=nil
  end
 end
 check(serial(a.bot)==serial(b.bot),'Bot gameplay/state fields changed')
 local originals={};local extra={};local workers={};local garden={};local yokes={}
 local gardener=b.bot.role=='Gardener'
 for _,n in ipairs(b.nodes)do
  if n.Name=='HeadphoneYoke' or (n.Parent and n.Parent.Name=='HeadphoneYoke') then table.insert(yokes,n)
  elseif n.Name:sub(1,12)=='WorkerFinish' or (n.Parent and n.Parent.Name:sub(1,12)=='WorkerFinish')then table.insert(workers,n)
  elseif added(n)then table.insert(extra,n)
  elseif gardener and inKit(n,gardenTools,b.bot.job and gardenHat) then table.insert(garden,n)
  else table.insert(originals,n)end
 end
 local band=b.bot.model:FindFirstChild('HeadphoneBand')
 check(#yokes==(band and 4 or 0),'Headphone band is detached from its ear pads')
 local sides={}
 for _,n in ipairs(yokes) do
  if n.ClassName=='Part' then
   check(not n.CanCollide and not n.CanQuery and not n.CanTouch and n.Massless and not n.Anchored,'Unsafe headphone yoke')
   local pose=n.CFrame.b
   local x,y,z=table.unpack(pose.a.values)
   local angle=pose.b.values[3]
   local side=math.sign(x);check(side~=0 and not sides[side],'Duplicate headphone yoke');sides[side]=true
   -- Both ends of the sloping yoke must enter the actual band and matching ear pad.
   for _,sign in {-1,1} do
    local part=band
    if sign<0 then
     for _,pad in ipairs(b.nodes) do
      if pad.Name=='HeadphoneEar' and math.sign(pad.CFrame.b.values[1])==side then part=pad;break end
     end
    end
    local px,py,pz=table.unpack(part.CFrame.b.values)
    check(math.abs(x-sign*math.sin(angle)*n.Size.Y/2-px)<part.Size.X/2
     and math.abs(y+sign*math.cos(angle)*n.Size.Y/2-py)<part.Size.Y/2
     and math.abs(z-pz)<part.Size.Z/2,'Headphone yoke misses its fitting')
   end
  else check(n.ClassName=='WeldConstraint' and n.Part0==b.bot.model:FindFirstChild('Head') and n.Part1==n.Parent,'Headphone yoke left the head') end
 end
 local supported={CafeWorker=true,Sanitation=true,BeachWorker=true,Busker=true,Gardener=true,Artist=true,Soccer=true,Vendor=true,Commuter=true,Fighter=true}
 local dressed=b.bot.job and not trainer and supported[b.bot.role]
 check(#workers==(dressed and 4 or 0),'Worker details escaped authored job or count')
 for _,n in ipairs(workers)do
  if n.ClassName=='Part' then
   check(n.CanCollide==false and n.CanQuery==false and n.CanTouch==false and n.Massless and not n.Anchored,'Unsafe worker cosmetic')
   check(n.Size.X>0 and n.Size.X<=1.65 and n.Size.Y>0 and n.Size.Y<=1.35 and n.Size.Z>0 and n.Size.Z<=.2,'Worker cosmetic bounds')
   check(n.Material=='Material.SmoothPlastic' and n.CollisionGroup=='Residents','Worker material or collision group')
  else check(n.ClassName=='WeldConstraint' and n.Part0.Name=='Torso' and n.Part1==n.Parent,'Worker attachment is not safe torso weld')end
 end
 if not trainer then check(#extra==0,'Trainer kit leaked into resident')end
 local originalBaseline=a.nodes
 if gardener then
  checkGardener(a,b,garden)
  originalBaseline={}
  for _,node in ipairs(a.nodes) do
   if not inKit(node,oldCan,b.bot.job and oldHat) then table.insert(originalBaseline,node) end
  end
 end
 check(#originals==#originalBaseline,'Original hierarchy count changed')
 for i,old in ipairs(originalBaseline)do
  local new=originals[i];check(path(old)==path(new),'Original hierarchy changed')
  local keys={};for k in pairs(old)do keys[k]=true end;for k in pairs(new)do keys[k]=true end
  for k in pairs(keys)do
   local recolor=trainer and k=='Color' and (old.Name=='Torso' or old.Name=='Left Leg' or old.Name=='Right Leg' or old.Name=='LeftSleeve' or old.Name=='RightSleeve')
   local hidden=trainer and k=='Transparency' and (old.Name=='Jacket' or old.Name=='FighterArmband')
   local lens=old.Name=='GlassesLens'
   if k=='CFrame' and (lens or old.Name=='GlassesBridge') then
    local expected=table.clone(old[k])
    expected.b=table.clone(old[k].b)
    expected.b.values=lens and {math.sign(old[k].b.values[1])*.27,.15,-.58} or {0,.16,-.62}
    check(serial(new[k])==serial(expected),'Eyewear missed the face')
   elseif k=='Size' and (lens or old.Name=='GlassesBridge') then
    check(serial(new[k])==serial(lens and {X=.46,Y=.29,Z=.1} or {X=.12,Y=.08,Z=.14}),'Eyewear size changed')
   elseif k=='CFrame' and old.Name=='GuitarNeck' then
    local expected=table.clone(old[k])
    expected.b=table.clone(old[k].b)
    expected.b.b=table.clone(old[k].b.b)
    expected.b.b.values={0,0,math.atan2(.5,1.65)}
    check(serial(new[k])==serial(expected),'Guitar neck missed bridge axis')
   elseif recolor then
    if old.Name=='LeftSleeve' or old.Name=='RightSleeve' then check(old.CanCollide==false and old.CanQuery==false and old.CanTouch==false,'Recolored sleeve is not safe costume')end
    check(serial(new[k])==serial({R=31,G=48,B=67}),'Unexpected body palette')
   elseif hidden then check(new[k]==1 and old.CanCollide==false and old.CanQuery==false and old.CanTouch==false,'Hidden part is not safe costume')
   elseif trainer and k=='tag' and new.Name=='Head' then
    check(old[k]==nil and new[k]=='TrainingAimHead','Trainer head tag incorrect')
   elseif trainer and k=='StudsOffsetWorldSpace' and new.Name=='Nameplate' and new.ClassName=='BillboardGui' then
    check(serial(old[k])==serial({X=0,Y=2.5,Z=0}) and serial(new[k])==serial({X=0,Y=3.7,Z=0}),
     'Trainer nameplate height changed')
   elseif trainer and k=='attributes' and new==b.bot.model then
    check(serial(new[k].TrainingHome)==serial(b.bot.start),'Replicated training home differs from server center')
    local originalAttributes=table.clone(new[k]);originalAttributes.TrainingHome=nil
    check(serial(old[k])==serial(originalAttributes),'Unrelated trainer attribute changed')
   else check(serial(old[k])==serial(new[k]),'Original property changed '..old.Name..'.'..k)end
  end
 end
 if not trainer then check(#extra==0,'Trainer kit leaked into resident');return end
 local tier=b.bot.training.id
 check(#extra==(tier=='elite' and 36 or 32),'Wrong trainer costume inventory')
 local expected={AcademyChestLeft='Torso',AcademyChestRight='Torso',AcademyCenter='Torso',AcademyBack='Torso',AcademyBelt='Torso',AcademyWristLeft='Left Arm',AcademyWristRight='Right Arm',AcademyCollar='Torso',AcademySeamLeft='Torso',AcademySeamRight='Torso',AcademyKneeLeft='Left Leg',AcademyKneeRight='Right Leg',AcademyBootLeft='Left Leg',AcademyBootRight='Right Leg',AcademyRank='Torso',AcademyBuckle='Torso'}
 if tier=='elite' then expected.AcademyGuardLeft='Left Arm';expected.AcademyGuardRight='Right Arm' end
 local seen={}
 for _,n in ipairs(extra)do
  if n.ClassName=='Part'then
   check(expected[n.Name] and not seen[n.Name],'Unexpected/duplicate cosmetic');seen[n.Name]=true
   check(n.CanCollide==false and n.CanQuery==false and n.CanTouch==false and n.Massless==true and n.Anchored==false,'Cosmetic gameplay flags changed')
   check(n.Material=='Material.SmoothPlastic','Cosmetic material changed')
   local accents={rookie={R=111,G=196,B=180},brawler={R=219,G=120,B=94},elite={R=240,G=192,B=89}}
   local wrist=n.Name=='AcademyWristLeft' or n.Name=='AcademyWristRight'
   local guard=n.Name=='AcademyGuardLeft' or n.Name=='AcademyGuardRight'
   local chest=n.Name=='AcademyChestLeft' or n.Name=='AcademyChestRight'
   local accented=n.Name=='AcademyRank' or n.Name=='AcademyCenter' or n.Name=='AcademyBelt' or wrist or guard
   local dark=n.Name=='AcademySeamLeft' or n.Name=='AcademySeamRight' or n.Name=='AcademyBuckle'
   local chestColor=tier=='elite' and {R=72,G=97,B=118} or tier=='brawler' and {R=160,G=79,B=63}
   local expectedColor=dark and {R=31,G=48,B=67} or accented and accents[tier] or chest and chestColor or {R=238,G=230,B=207}
   check(serial(n.Color)==serial(expectedColor),'Tier palette incorrect')
   check(n.CollisionGroup=='Residents' and next(n.attributes)==nil,'Cosmetic authority changed')
   check(n.Size.X>0 and n.Size.X<=2.04 and n.Size.Y>0 and n.Size.Y<=1.3 and n.Size.Z>0 and n.Size.Z<=1.19,'Cosmetic unbounded dimensions')
   if n.Name=='AcademyBootLeft' or n.Name=='AcademyBootRight' then
    local shoe=b.bot.model:FindFirstChild(n.Name=='AcademyBootLeft' and 'LeftShoe' or 'RightShoe')
    local top=shoe.CFrame.b.values[2]+shoe.Size.Y/2
    local y=n.CFrame.b.values[2]
    check(y+n.Size.Y/2>=top+.14 and y-n.Size.Y/2<top,'Academy ankle binding buried or floating')
   end
   if wrist then
    local expectedHeight=tier=='brawler' and .98 or .58
    check(n.Size.Y==expectedHeight,'Trainer forearm silhouette lost')
   elseif guard then
    check(n.Shape=='PartType.Ball' and n.Size.X==1.30 and n.Size.Y==.26,'Elite shoulder silhouette lost')
   end
   local welds=0;for _,w in ipairs(extra)do if w.Parent==n then check(w.ClassName=='WeldConstraint' and w.Part1==n and w.Part0.Name==expected[n.Name] and w.Part0.Parent==n.Parent,'Cosmetic attachment changed');welds+=1 end end
   check(welds==1,'Missing cosmetic weld')
  else check(n.ClassName=='WeldConstraint','Unexpected cosmetic object')end
 end
end
'''
ARGS='Instance,Enum,Vector3,Vector2,CFrame,Color3,UDim,UDim2,NumberRange,NumberSequence,ColorSequence,Random,Config,TrainingRules,World,RunService,Collection,task,typeof'
def build(source):
 return SETUP+'\nlocal old=function('+ARGS+')\n'+extracted(baseline)+'\nreturn makeBot end\nlocal new=function('+ARGS+')\n'+extracted(source)+r'''
return makeBot end
local roles={'Local','Tourist','Fighter','Commuter','Vendor','CafeWorker','Sanitation','BeachWorker','Gardener','Artist','Busker','Soccer'}
for _,compact in ipairs({false,true})do
 for index=1,20 do
  for _,role in ipairs(roles)do for _,job in ipairs({false,true})do compare(fixture(old,index,role,nil,compact,job),fixture(new,index,role,nil,compact,job),false)end end
  for tier=1,3 do compare(fixture(old,index,'Fighter',tier,compact,false),fixture(new,index,'Fighter',tier,compact,false),true)end
 end
end
-- Seed 38 selects headphone outfit 4 in this deterministic RNG double.
for _,tier in {false,2} do
 local oldRig=fixture(old,38,'Fighter',tier or nil,true,false)
 local newRig=fixture(new,38,'Fighter',tier or nil,true,false)
 check(newRig.bot.model:FindFirstChild('HeadphoneBand')~=nil,'Fixture missed the headphone outfit')
 compare(oldRig,newRig,tier~=false)
end
print('PASS '..count..' actual constructor differential/safety assertions; synthetic engine/RNG')
''' + (r'''
local raisedTrainer=fixture(new,12,'Fighter',1,true,false,32)
local raisedWorker=fixture(new,13,'Vendor',nil,true,true,16)
local raisedSeed=fixture(new,14,'Local',nil,true,false,64)
check(raisedTrainer.bot.start.Y==35.2,'Trainer does not start on the elevated terrace')
check(raisedWorker.bot.start.Y==19,'Worker does not start on the elevated terrace')
check(raisedSeed.bot.start.Y==67,'Seeded resident does not start on the elevated terrace')
print('PASS raised trainer, worker and seed constructor anchors')
''' if map10 else '')
def run(source):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:f.write(build(source));p=Path(f.name)
 try:return subprocess.run(['luau',str(p)],text=True,capture_output=True,timeout=30)
 finally:p.unlink()
if __name__=='__main__':
 stripped=current[:current.index('-- Authored workers only:')]+current[current.index('local function faceToward('):]
 stripped=stripped.replace('    if job and not training and not job.supporting then workerFinish(model,torso,role) end\n','')
 stripped=stripped.replace('    if training then model:SetAttribute("TrainingHome",home) end\n','')
 stripped=stripped.replace('    if training then trainerOutfit(model,torso,la,ra,ll,rl,training) end\n','')
 stripped=stripped.replace('        nameLabel.Parent.StudsOffsetWorldSpace=Vector3.new(0,3.7,0)\n','',1)
 # Supporting residents are additive; independently executed by supporting_npcs.py.
 stripped=stripped.replace('local SupportingNPCs=require(script.Parent.SupportingNPCs)\n','')
 stripped=stripped.replace('(bot.job and bot.job.lines) or roleLines[bot.role] or lines','roleLines[bot.role] or lines')
 hook='    if Config.CompactCity then\n        for _,spec in ipairs(SupportingNPCs.Roster) do\n            local bot=makeBot(parent,spec.index,spec.x,spec.z,spec.role,SupportingNPCs.Job(spec))\n            SupportingNPCs.Dress(bot,spec,accessory)\n        end\n    end\n'
 if not map10:
  assert stripped.count(hook)==1,'Supporting spawn hook changed; re-audit integration'
  stripped=stripped.replace(hook,'')
  stripped=stripped.replace('    return bot\nend\n\nlocal function atmosphere()', 'end\n\nlocal function atmosphere()',1)
  assert stripped==baseline,'Source outside bounded cosmetic/supporting insertion changed'
  print('PASS source contract: all other World behavior exactly baseline')
 out=run(current);print(out.stdout,end='');assert out.returncode==0,out.stderr
 if '--negative-controls' in sys.argv:
  call='if training then trainerOutfit(model,torso,la,ra,ll,rl,training) end'
  chest=next(line for line in current.splitlines() if 'accessory(model,torso,"AcademyChestLeft"' in line)
  cases=[
   ('{-0.27, 0.27}', '{-0.47, 0.47}', 'Eyewear missed the face'),
   ('Vector3.new(0.46, 0.29, 0.1)', 'Vector3.new(0.68, 0.32, 0.1)', 'Eyewear size changed'),
   ('Vector3.new(.16,.64,.32)', 'Vector3.new(.16,.14,.32)', 'Headphone yoke misses its fitting'),
   ('Vector3.new(1.10,.24,1.16),CFrame.new(0,-.48,-.05)', 'Vector3.new(1.02,.22,1.04),CFrame.new(0,-.84,0)', 'Academy ankle binding buried or floating'),
   ('nameLabel.Parent.StudsOffsetWorldSpace=Vector3.new(0,3.7,0)',
    'nameLabel.Parent.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)','Trainer nameplate height changed'),
   ('gui.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)',
    'gui.StudsOffsetWorldSpace=Vector3.new(0,3.7,0)','Original property changed Nameplate.StudsOffsetWorldSpace'),
   ("    return bot\nend\n\nlocal function atmosphere()", "end\n\nlocal function atmosphere()", "makeBot must return registered bot for every role"),
   ('p.CanQuery = false','p.CanQuery = true','Original property changed'),
   ('Vector3.new(2, 2, 1), cf, shirt, true','Vector3.new(3, 2, 1), cf, shirt, true','Original property changed'),
   (call,'trainerOutfit(model,torso,la,ra,ll,rl,training or TrainingRules.Tiers[1])','Trainer kit leaked into resident'),
   (chest,chest.replace('accessory(', 'local unsafe=accessory(',1)+';unsafe.CanQuery=true','Cosmetic gameplay flags changed'),
   (chest,chest.replace('Enum.Material.SmoothPlastic','Enum.Material.Fabric'),'Cosmetic material changed'),
   ('Color3.fromRGB(111,196,180)','Color3.fromRGB(240,192,89)','Tier palette incorrect'),
   ('Vector3.new(1.23,.98,1.19)','Vector3.new(1.06,.58,1.06)','Trainer forearm silhouette lost'),
   ('local guard=Vector3.new(1.30,.26,1.17)','local guard=Vector3.new(1,.26,1.17)','Elite shoulder silhouette lost'),
   ('local outfit = avatarRng:NextInteger(1, 5)','local outfit = avatarRng:NextInteger(1, 4)','RNG draw sequence changed'),
   ('accessory(model,torso,"GardenApron",','accessory(model,head,"GardenApron",','Gardener cosmetic attachment changed'),
   ('outlet.CFrame=tankAxis:ToObjectSpace(CFrame.lookAt(tip,tip+(tip-rose)))',
    'outlet.CFrame=CFrame.lookAt(tip,tip+(tip-rose))','Gardener outlet lost the tank-relative pour axis'),
   ('water.Rate=12;','water.Rate=13;','Gardener emitter controls changed'),
  ]
  for old,new,message in cases:
   assert old in current,old;out=run(current.replace(old,new));assert out.returncode and message in out.stderr,(message,out.stdout,out.stderr)
  print(f'PASS {len(cases)} trainer and resident negative controls')
