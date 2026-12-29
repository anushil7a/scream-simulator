"""Actual nameplate constructor, full UpdateBot and client selection; synthetic Instances/physics/camera only."""
from pathlib import Path
import subprocess,tempfile,sys,re
R=Path(__file__).resolve().parents[1]
w=(R/'src/ServerScriptService/World.luau').read_text();c=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
def build(world=w,client=c):
 helper=world[world.index('local function billboard('):world.index('local function vehicle(')]
 update=world[world.index('function World.UpdateBot('):world.index('return World',world.index('function World.UpdateBot('))]
 speech=world[world.index('    local nameLabel,nameplateHealth,'):world.index('    local bot = {id =',world.index('    local nameLabel,nameplateHealth,'))]
 select=client[client.index('local function refreshResidentLabels('):client.index('local function requestTalk()')]
 practice=client[client.index('academy.practiceBars=setmetatable'):client.index('local function refreshResidentLabels(')]
 return r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local V={};V.__index=function(v,k)if k=='Magnitude'then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)end end
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end};Vector3.zero=Vector3.new(0,0,0)
V.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
local function typeof(value) return getmetatable(value)==V and 'Vector3' or type(value) end
local academy={TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')}
local UDim2={fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}}end,fromScale=function(x,y)return {X={Scale=x,Offset=0},Y={Scale=y,Offset=0}}end}
local Vector2={new=function(x,y)return {X=x,Y=y}end};local C={dark={}}
local UDim={new=function(...)return {...}end};local Color3={fromRGB=function(...)return {...}end}
local Enum={Font={GothamBold='bold',GothamMedium='medium'},Material={Limestone='stone',Wood='wood',Metal='metal'},
 NormalId={Front='front',Back='back'},SurfaceGuiSizingMode={FixedSize='fixed'}}
local instances={};local Instance={new=function(kind)local v={ClassName=kind};table.insert(instances,v);return v end}
local Frame={};Frame.__index=Frame
function Frame.__mul(a,b)
 local point=b.Position
 local cos,sin=math.cos(a.yaw),math.sin(a.yaw)
 return setmetatable({Position=Vector3.new(a.Position.X+cos*point.X+sin*point.Z,a.Position.Y+point.Y,
  a.Position.Z-sin*point.X+cos*point.Z),yaw=a.yaw+b.yaw},Frame)
end
local CFrame={new=function(x,y,z)return setmetatable({Position=type(x)=='table' and x or Vector3.new(x,y,z),yaw=0},Frame)end}
CFrame.Angles=function(_,yaw,_)return setmetatable({Position=Vector3.zero,yaw=yaw},Frame)end
local Config={BotMaxHealth=80};local TrainingRules={RoamSpeed=7};local World={}
local function part(parent,name,size,position,color,material,solid)
 local p=Instance.new('Part')
 p.Name,p.Parent,p.Size,p.CFrame,p.CanCollide,p.CanQuery=name,parent,size,position,solid,solid
 return p
end
local function stopWalking(bot)bot.stops=(bot.stops or 0)+1 end
'''+helper+update+r'''
for _,name in ipairs({'Cameron Rivera','Brawler · Lv 25','Elite · Lv 60','Boardwalk runner','Julia Ferrer'})do
 local head={};local label,health,track,fill,panel=nameplate(head,name);local gui=label.Parent
 check(gui.Parent==head and gui.Name=='Nameplate','Nameplate attachment lost')
 check(gui.AlwaysOnTop==false and gui.MaxDistance==18,'Visibility property changed')
 check(label.Text==name and label.TextWrapped and label.TextSize==15,'Identity lost or scaled')
 check(health.Parent==gui and track.Parent==gui and fill.Parent==track,'Separate health structure missing')
 check(not health.Visible and not track.Visible,'Full-health row initially visible')
 check(gui.Size.Y.Offset==60 and health.TextSize==14 and health.Size.Y.Offset==18 and track.Position.Y.Offset==54,'Readable health lane geometry changed')
 local bot={name=name,label=label,nameplateHealth=health,nameplateTrack=track,nameplateFill=fill,nameplatePanel=panel,alive=true,health=80,maxHealth=80,speech={Visible=true},start=Vector3.zero,training={level=25}}
 bot.model={attrs={},pivots=0,SetAttribute=function(self,k,v)self.attrs[k]=v end,PivotTo=function(self)self.pivots+=1 end}
 bot.root={Position=Vector3.zero,SetNetworkOwner=function(self)self.ownerCalls=(self.ownerCalls or 0)+1 end}
 bot.humanoid={MoveTo=function(self)self.moves=(self.moves or 0)+1 end}
 World.UpdateBot(bot);check(label.Text==name and not health.Visible and not track.Visible and panel.Size.Y.Offset==36,'Full health identity wrong')
 local allocated=#instances;local pivots=bot.model.pivots;local stops=bot.stops
 bot.health=20;World.UpdateBot(bot)
 check(label.Text==name and health.Text=='20 / 80 HP' and health.Visible and track.Visible,'Damaged health/identity incorrect')
 check(fill.Size.X.Scale==.25 and panel.Size.Y.Offset==60,'Damaged fill incorrect')
 check(bot.model.pivots==pivots and bot.stops==stops and bot.humanoid.Health==20,'Normal hit changed movement/reset')
 for _,amount in ipairs({-2,0,40,80,100})do
  bot.health=amount;World.UpdateBot(bot);check(fill.Size.X.Scale==math.clamp(amount/80,0,1),'Health ratio unclamped')
 end
 bot.maxHealth=0;bot.health=0;World.UpdateBot(bot);check(fill.Size.X.Scale==0,'Zero maximum invalid fill')
 bot.maxHealth=80;bot.health=0;bot.alive=false;World.UpdateBot(bot)
 check(label.Text=='RECOVERING' and not health.Visible and not track.Visible,'Defeated health visible or identity wrong')
 check(bot.root.Anchored and not bot.speech.Visible and bot.model.attrs.ResidentActive==false,'Defeat lifecycle changed')
 bot.health=80;bot.alive=true;World.UpdateBot(bot)
 check(label.Text==name and not health.Visible and not bot.root.Anchored and bot.humanoid.WalkSpeed==7,'Restoration changed')
 check(#instances==allocated,'Update allocated duplicate GUI')
 local count=0;for _,v in ipairs(instances)do if v.ClassName=='BillboardGui' and v.Parent==head then count+=1 end end
 check(count==1,'Duplicate nameplate')
 check(label.Position.Y.Offset+label.Size.Y.Offset<=health.Position.Y.Offset,'Identity/health rows overlap')
 check(health.Position.Y.Offset+health.Size.Y.Offset<=track.Position.Y.Offset and track.Position.Y.Offset+track.Size.Y.Offset<=gui.Size.Y.Offset,'Health row out of bounds')
end
local head={};local displayName='Boardwalk runner'
'''+speech+r'''
check(speech.Parent.StudsOffsetWorldSpace.Y==nameLabel.Parent.StudsOffsetWorldSpace.Y and speech.Parent.StudsOffsetWorldSpace.X==0 and speech.Parent.StudsOffsetWorldSpace.Z==0,'Speech/name anchor mismatch')
check(speech.Parent.SizeOffset and speech.Parent.SizeOffset.Y==1.25 and speech.Parent.SizeOffset.X==0,'Speech size offset lost')
local speechBottom=-speech.Parent.Size.Y.Offset*speech.Parent.SizeOffset.Y+speech.Parent.Size.Y.Offset/2
local plateTop=-nameLabel.Parent.Size.Y.Offset/2
check(plateTop-speechBottom==6,'Fixed speech gap changed')
check(speech.Text=='' and not speech.Visible and speech.TextSize==12 and speech.Parent.MaxDistance==24 and speech.Parent.AlwaysOnTop==false,'Speech semantics changed')
for _,tier in ipairs(academy.TrainingRules.Tiers) do
 local first=#instances+1
 trainingBillboard({},tier)
 local words=instances[first+2]
 check(words.ClassName=='TextLabel' and not words.Text:find('[E]',1,true),'Training sign gives keyboard-only instructions')
 local drill={rookie='Leave the ring, then track the strafe',brawler='Sidestep the red lane',elite='Slip between the three rays'}
 check(words.Text:find('Hit with a beam to start sparring',1,true) and words.Text:find(drill[tier.id],1,true),'Training sign omits how to start or avoid a strike')
 if tier.id=='rookie' then continue end
 local placed=table.clone(tier);placed.x=tier.id=='brawler' and -300 or -180;placed.y=32;placed.z=-400
 first=#instances+1
 trainingCourtSign({},placed)
 local labels,panels,board,posts,feet=0,{},nil,{},0
 for i=first,#instances do
  local item=instances[i]
  if item.ClassName=='Part' then
   local solid=item.Name=='Training board post' or item.Name=='TrainingSign_'..tier.id
   check(solid==item.CanCollide and solid==item.CanQuery and not item.CanTouch,'Wrong training board collision')
   if item.Name=='Training board post' then table.insert(posts,item) end
   if item.Name=='Training board footing' then feet+=1 end
   local dx,dz=math.huge,math.huge
   for _,sx in {-1,1} do for _,sz in {-1,1} do
    local corner=(item.CFrame*CFrame.new(sx*item.Size.X/2,0,sz*item.Size.Z/2)).Position
    dx=math.min(dx,placed.x-corner.X)
    dz=math.min(dz,corner.Z-placed.z)
   end end
   check(dx>=10 and dz>0 and math.sqrt(dx*dx+dz*dz)>academy.TrainingRules.Radius,
    'Training board intrudes on approach or court')
   if item.Name=='TrainingSign_'..tier.id then board=item end
  elseif item.ClassName=='SurfaceGui' then
   check(item.Parent==board and not item.AlwaysOnTop and not item.Active and item.MaxDistance==85,'Training board is not world-occluded')
   panels[item.Face]=true
  elseif item.ClassName=='TextLabel' then
   local valid={
    [tier.name:upper()..'  ·  RECOMMENDED LV '..tier.level]=true,
    [tier.health..' HP  ·  '..tier.xp..' base XP']=true,
    ['Hit with a beam to start sparring']=true,
    [drill[tier.id]]=true,
   }
   check(valid[item.Text],'Training board has stale or missing instruction copy')
   labels+=1
  else
   check(item.ClassName~='BillboardGui','Mounted training board created a billboard')
  end
 end
 check(board and board.CFrame.Position.X==placed.x-15 and board.CFrame.Position.Z==placed.z+34,'Training board left the court shoulder')
 check(#posts==2 and feet==2,'Training board support changed')
 local panelBottom=board.CFrame.Position.Y-board.Size.Y/2
 check(math.abs(panelBottom-placed.y-5.49)<.01,'Training board dropped into avatar eye line')
 for _,post in ipairs(posts) do
  check(post.CFrame.Position.Y+post.Size.Y/2>panelBottom,'Training board detached from its posts')
 end
 check(labels==8 and panels.front and panels.back,'Training board is unreadable from one direction')
end
local InteractionRules={CanReachNpc=function(_,bot)return bot.reachable~=false end}
local cleanup,removed,retire
local workspace={}
local p={CharacterRemoving={}}
local residents={GetInstanceRemovedSignal=function(_,name)assert(name=="CityResident");return "streamOut" end}
local game={GetService=function(_,name)assert(name=="CollectionService");return residents end}
local function ownClient(f)cleanup=f end
local function connectClient(event,f)if event==p.CharacterRemoving then removed=f elseif event=="streamOut" then retire=f end end
Config.BotRespawnSeconds=6
'''+practice+select+r'''
local root={Position=Vector3.zero,Parent={}};local camera={WorldToViewportPoint=function(_,p)return {},p.Z==0 end}
local function resident(distance,hp)
 local plate={Enabled=true};local words={Visible=false};local speech={Enabled=true,FindFirstChildOfClass=function()return words end}
 local head={Position=Vector3.new(distance,0,0),FindFirstChild=function(_,key)return key=='Nameplate' and plate or speech end}
 local bot={r={Position=head.Position},h={Health=hp or 80,MaxHealth=80},active=true,plate=plate,speech=speech,words=words,head=head}
 function bot:FindFirstChild(k)return k=='Head' and self.head or self.r end
 function bot:FindFirstChildOfClass()return self.h end
 function bot:GetAttribute(name)
  if name=='TrainingHome' then return self.home end
  return self.active
 end
 return bot
end
do
 local npc=resident(29)
 function npc:IsDescendantOf(parent)return parent==workspace and not self.detached end
 function npc:HasTag(tag)return tag=="CityResident" and not self.untagged end
 local function find(o,k)return o[k] end
 local function make()
  return {Plate={},Health={},HealthTrack={HealthFill={},FindFirstChild=find},FindFirstChild=find,
   Destroy=function(o)o.Parent=nil;o.dead=true end,Clone=make}
 end
 local plate=npc.plate
 for k,v in pairs(make()) do plate[k]=v end
 academy.practiceHealth(npc,40,80)
 local record=academy.practiceBars[npc]
 local private=record.plate
 refreshResidentLabels(root,camera,{npc})
 check(private.Enabled and not plate.Enabled and not plate.Health.Visible and npc.h.Health==80,'Practice plate mutated shared HUD')
 check(private.HealthTrack.HealthFill.Size.X.Scale==.5 and private.Health.Text=='Test · 40 / 80 HP','Practice health mismatch')
 academy.practiceHealth(npc,0,80)
 check(record==academy.practiceBars[npc] and private.Health.Text=='Practice KO' and record.readyAt~=nil,'Practice KO should reuse plate')
 record.readyAt=-1
 refreshResidentLabels(root,camera,{npc})
 check(private.dead and not academy.practiceBars[npc],'Practice plate retained after recovery')
 academy.practiceHealth(npc,11,80)
 local old=academy.practiceBars[npc].plate
 npc.head=table.clone(npc.head)
 academy.practiceHealth(npc,10,80)
 check(old.dead and academy.practiceBars[npc].plate.Parent==npc.head,'Head swap leaked old practice plate')
 old=academy.practiceBars[npc].plate
 retire(npc);retire(npc)
 check(old.dead and not academy.practiceBars[npc],'Streamed-out NPC leaked its private plate')
 npc.detached=true;academy.practiceHealth(npc,8,80);npc.detached=false
 npc.untagged=true;academy.practiceHealth(npc,8,80);npc.untagged=false
 check(not next(academy.practiceBars),'Late hit rebuilt a retired practice plate')
 for _,amount in {0/0,math.huge,-1,81,"10"} do academy.practiceHealth(npc,amount,80) end
 academy.practiceHealth(npc,0,0)
 check(not next(academy.practiceBars),'Invalid HP allocated an overlay')
 academy.practiceHealth(npc,7,80);removed()
 check(not next(academy.practiceBars),'Practice bar survived respawn')
 academy.practiceHealth(npc,7,80);cleanup()
 check(not next(academy.practiceBars),'Practice bar survived shutdown')
end
for _,distance in ipairs({12.999,13,13.001,17.999,18,18.001})do
 local b=resident(distance,40);local nearest=refreshResidentLabels(root,camera,{b})
 check((nearest==b)==(distance<13),'Interaction boundary changed')
 check(b.plate.Enabled==(distance<18),'Damaged visibility boundary changed')
end
local rookie=resident(19.8,40);rookie.home=Vector3.new(15,0,0)
check(refreshResidentLabels(root,camera,{rookie})==nil and rookie.plate.Enabled,'First spar lost HP at valid beam range')
rookie.home=Vector3.new(32,0,0)
refreshResidentLabels(root,camera,{rookie});check(rookie.plate.Enabled,'Exact training boundary lost HP')
rookie.home=Vector3.new(32.01,0,0)
refreshResidentLabels(root,camera,{rookie});check(not rookie.plate.Enabled,'Off-pad avatar gained extended training HP')
rookie.home=Vector3.new(15,0,0);rookie.h.Health=80
refreshResidentLabels(root,camera,{rookie});check(not rookie.plate.Enabled,'Healthy distant trainer showed a damage plate')
rookie.h.Health=40
local closer=resident(18.5,40);closer.home=rookie.home
refreshResidentLabels(root,camera,{rookie,closer})
check(closer.plate.Enabled and not rookie.plate.Enabled,'Two damaged trainer nameplates shown')
closer.head.Position=Vector3.new(18.5,0,1)
refreshResidentLabels(root,camera,{rookie,closer})
check(rookie.plate.Enabled and not closer.plate.Enabled,'Off-screen trainer displaced visible damage plate')
local bots={};for i=1,30 do bots[i]=resident(1+i*.4,i==30 and 40 or 80)end
refreshResidentLabels(root,camera,bots);local shown=0;for _,b in ipairs(bots)do if b.plate.Enabled then shown+=1 end end
check(shown==2 and bots[1].plate.Enabled and bots[30].plate.Enabled,'Crowd nameplate limit changed')
local b=resident(5);b.reachable=false;check(refreshResidentLabels(root,camera,{b})==nil and not b.plate.Enabled,'Blocked interaction selected')
b.reachable=true;b.head.Position=Vector3.new(5,0,1);refreshResidentLabels(root,camera,{b});check(not b.plate.Enabled,'Offscreen nameplate visible')
b.head.Position=Vector3.new(5,0,0);b.active=false;refreshResidentLabels(root,camera,{b});check(not b.plate.Enabled,'Inactive visible')
b.active=true;b.h.Health=0;refreshResidentLabels(root,camera,{b});check(not b.plate.Enabled,'Dead visible')
b.h.Health=80;refreshResidentLabels(root,nil,{b});check(not b.plate.Enabled,'Missing camera visible')
print('PASS '..n..' actual constructor/update/selection checks; mocked geometry, no native readability or occlusion proof')
'''
def run(world=w,client=c):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:f.write(build(world,client));p=Path(f.name)
 try:return subprocess.run(['luau',str(p)],capture_output=True,text=True,timeout=15)
 finally:p.unlink()
out=run();print(out.stdout,end='');assert out.returncode==0,out.stderr
assert 'nameplate(head, displayName)' in w and 'nameplateHealth=nameplateHealth' in w and 'nameplateFill=nameplateFill' in w
assert 'humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None' in w
assert 'name="Boardwalk runner"' in (R/'src/ServerScriptService/CompactCity.luau').read_text()
assert 'nameLabel.Parent.MaxDistance=65' in w.replace(' ', '')
print('PASS 4 constructor-wiring/authored-name source contracts')
if '--negative-controls' in sys.argv:
 cases=[(w.replace('gui.AlwaysOnTop=false;gui.MaxDistance=18','gui.AlwaysOnTop=true;gui.MaxDistance=18'),c,'Visibility property changed'),(w.replace('bot.nameplateHealth.Visible=showHealth','bot.nameplateHealth.Visible=false'),c,'Damaged health/identity incorrect'),(w.replace('bot.label.Text=bot.alive and bot.name or "RECOVERING"','bot.label.Text="UNKNOWN"'),c,'Full health identity wrong'),(w.replace('math.clamp(bot.health/nameplateMaximum,0,1)','bot.health/nameplateMaximum'),c,'Health ratio unclamped'),(w,c.replace('if distance<18 or typeof(home)','if distance<19 or typeof(home)'),'Damaged visibility boundary changed'),(w,c.replace('local nearest,best=nil,13','local nearest,best=nil,14'),'Interaction boundary changed')]
 cases.extend([(w.replace('speech.Parent.SizeOffset=Vector2.new(0,1.25)','speech.Parent.SizeOffset=Vector2.new(0,0)'),c,'Speech size offset lost'),(w.replace('health.TextSize=14','health.TextSize=11'),c,'Readable health lane geometry changed')])
 cases.extend([
  (w.replace('Hit with a beam to start sparring','[E] Beams'),c,'Training sign gives keyboard-only instructions'),
  (w.replace('Vector3.new(0,postHeight+1.6,0),copper,Enum.Material.Metal,true','Vector3.new(0,postHeight+1.6,0),copper,Enum.Material.Metal,false'),c,'Wrong training board collision'),
  (w.replace('Vector3.new(side*3.6,postHeight/2,0),timber,Enum.Material.Wood,true','Vector3.new(side*3.6,postHeight/2,0),timber,Enum.Material.Wood,false'),c,'Wrong training board collision'),
  (w.replace('local postHeight = 6.12','local postHeight = 4.52'),c,'Training board dropped into avatar eye line'),
  (w.replace('Vector3.new(side*3.6,.14,0),ivory,Enum.Material.Limestone)','Vector3.new(side*3.6,.14,0),ivory,Enum.Material.Limestone,true)'),c,'Wrong training board collision'),
  (w.replace('tier.x-15,tier.y,tier.z+34','tier.x-15,tier.y,tier.z+22'),c,'Training board intrudes on approach or court'),
  (w,c.replace(' or typeof(home)=="Vector3" and (root.Position-home).Magnitude<=academy.TrainingRules.Radius','',1),'First spar lost HP at valid beam range'),
  (w,c.replace(' and (root.Position-home).Magnitude<=academy.TrainingRules.Radius','',1),'Off-pad avatar gained extended training HP'),
 ])
 for world,client,message in cases:
  out=run(world,client);assert out.returncode and message in out.stderr,(message,out.stdout,out.stderr)
 print(f'PASS {len(cases)} nameplate negative controls')
