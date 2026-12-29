"""Execute actual Equipment with a tiny tree/transform mock, not Roblox physics."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/ServerScriptService/Equipment.luau').read_text()
code=r'''
-- Local Z translation only. Studio verifies the rotated cylinders and poses.
local mt={};mt.__mul=function(a,b)return setmetatable({Z=a.Z+b.Z},mt)end
local function cf(_,_,z)return setmetatable({Z=z or 0},mt)end
local CFrame={new=cf,Angles=function()return cf()end}
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local Color3={fromRGB=function(...)return {...}end}
local Enum={Material={SmoothPlastic=1,Neon=2,Metal=3},PartType={Ball=1,Cylinder=2}}
local methods={}
local function node(class,name)
 return setmetatable({ClassName=class,Name=name or class,children={},attrs={},Size={Y=1,Z=1},CFrame=cf()},{__index=function(n,k)if k=='Parent' then return rawget(n,'_parent') end;return methods[k]end,__newindex=function(n,k,v)
  if k=='Parent' then local old=rawget(n,'_parent');if old then for i,x in ipairs(old.children)do if x==n then table.remove(old.children,i);break end end end
   if v then table.insert(v.children,n)end end
  rawset(n,k=='Parent' and '_parent' or k,v)
 end})
end
function methods:IsA(c)return self.ClassName==c or c=='BasePart' and self.ClassName=='MeshPart' or c=='BasePart' and self.ClassName=='Part'end
function methods:FindFirstChild(name)for _,c in ipairs(self.children)do if c.Name==name then return c end end end
function methods:GetDescendants()local all={};for _,c in ipairs(self.children)do table.insert(all,c);for _,d in ipairs(c:GetDescendants())do table.insert(all,d)end end;return all end
function methods:FindFirstChildWhichIsA(c)for _,d in ipairs(self:GetDescendants())do if d:IsA(c)then return d end end end
function methods:SetAttribute(k,v)self.attrs[k]=v end
function methods:GetAttribute(k)return self.attrs[k]end
function methods:PivotTo(v)self.pivot=v end
function methods:Destroy()self.Parent=nil;self.destroyed=true end
function methods:Clone()local n=node(self.ClassName,self.Name);for _,c in ipairs(self.children)do c:Clone().Parent=n end;return n end
local Instance={new=node};local storage=node('ServerStorage');local templates=node('Folder','GearTemplates');templates.Parent=storage
local game={GetService=function(_,name)assert(name=='ServerStorage');return storage end}
local Equipment=(function()
'''+source+r'''
end)()
local G=require('../src/ReplicatedStorage/Shared/GearCatalog')
for _,product in ipairs(G.Products({}))do
 assert(product.description==G.BonusLabel(G.Get(product.id)),'Vendor and Gear descriptions disagree')
end
local character=node('Model');local hand=node('Part','RightHand');hand.Parent=character;local torso=node('Part','UpperTorso');torso.Parent=character
local player={Character=character}
for _,item in ipairs(G.Items)do
 local template=node('Model',item.template)
 local internal=node('WeldConstraint');internal.Parent=template
 local mesh=node('MeshPart','Authored');mesh.Parent=template;template.Parent=templates
 Equipment.SyncGear(player,item)
 local model=character:FindFirstChild('ProgressionGear');assert(model and model:GetAttribute('GearId')==item.id and not model:GetAttribute('FallbackVisual'))
 assert(model:GetAttribute('MountKind')==(item.mount=='back' and 'back' or 'hand'))
 local part=model:FindFirstChild('Authored');assert(not part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch and part.Massless)
 local weld=part:FindFirstChild('WeldConstraint');assert(weld.Part0==(item.mount=='back' and torso or hand) and weld.Part1==part)
 Equipment.SyncGear(player,item);assert(character:FindFirstChild('ProgressionGear')==model,'Repeated sync duplicated model or followed an authored internal weld')
 Equipment.SyncGear(player,nil);assert(not character:FindFirstChild('ProgressionGear'))
 template:Destroy()
end
local megaphone=G.Get('Megaphone')
local prepared=node('Model',megaphone.template)
local enamel=node('MeshPart','Warm enamel');enamel.Parent=prepared;prepared.Parent=templates
prepared:SetAttribute('PalmSurfaceGrip',true)
for _,size in ipairs({.6275,1,1.5}) do
 hand.Size.Z=size
 Equipment.SyncGear(player,megaphone)
 local fitted=character:FindFirstChild('ProgressionGear')
 assert(math.abs(fitted.pivot.Z+size/2-.06)<.0001,'Prepared palm grip does not follow hand depth')
 Equipment.SyncGear(player,nil)
end
prepared:SetAttribute('PalmSurfaceGrip',false)
Equipment.SyncGear(player,megaphone)
assert(character:FindFirstChild('ProgressionGear').pivot.Z==-.25,'Untagged gear lost its legacy grip')
Equipment.SyncGear(player,nil)
prepared:Destroy()
local organ=G.Get('CelestialOrgan')
local motifs={Megaphone={"BellRib",6},MicroSpeaker={"ReedGuard",2},MosaicMic={"TuningFork",2},
 StreetBoombox={"WooferBezel",2},SonicCannon={"DishPetal",8},CelestialOrgan={"PipeThroat",5}}
local function checkKit(model,id,mount)
 local signature,matches,parts,metal=motifs[id],0,0,0
 for _,part in ipairs(model.children) do
  if not part:IsA("BasePart") then continue end
  parts+=1
  if part.Name==signature[1] then matches+=1 end
  if part.Material==Enum.Material.Metal then metal+=1 end
  local weld=part:FindFirstChild("WeldConstraint")
  assert(weld and weld.Part0==mount and weld.Part1==part,"Native kit lost mount")
  assert(not part.CanCollide and not part.CanTouch and not part.CanQuery and part.Massless,"Native kit entered gameplay physics")
 end
 assert(matches==signature[2],"Missing signature: "..id)
 assert(metal>0 and parts<=30,"Native metal trim or part budget: "..id)
end
for _,torsoName in ipairs({'UpperTorso','Torso'}) do
 local rig=node('Model')
 local palm=node('Part','RightHand');palm.Parent=rig
 player.Character=rig
 Equipment.SyncGear(player,organ)
 assert(not rig:FindFirstChild('ProgressionGear'),'Organ mounted before the torso was ready')
 local back=node('Part',torsoName);back.Parent=rig
 Equipment.SyncGear(player,organ)
 local fallback=rig:FindFirstChild('ProgressionGear')
 assert(fallback and fallback:GetAttribute('GearId')==organ.id and fallback:GetAttribute('FallbackVisual')
  and fallback:GetAttribute('MountKind')=='back','Organ fallback lost its back mount')
 assert(fallback:FindFirstChild('OrganPipe3'),'Organ fallback lost its pipe silhouette')
 checkKit(fallback,organ.id,back)
 local pack=fallback:FindFirstChild('OrganCase')
 assert(pack and pack.Size.X<=1.10 and pack.Size.X>=1,'Organ case entered the arm sweep')
 for _,part in ipairs(fallback.children) do
  if not part:IsA('BasePart') then continue end
  local weld=part:FindFirstChild('WeldConstraint')
  assert(weld and weld.Part0==back and weld.Part1==part,'Organ part is not welded to the torso')
  assert(part.CFrame.Z>back.Size.Z/2,'Organ part center is inside the torso')
  assert(not part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch and part.Massless)
 end
 Equipment.SyncGear(player,organ);assert(rig:FindFirstChild('ProgressionGear')==fallback)
 Equipment.SyncGear(player,nil);assert(fallback.destroyed)
end
for _,case in ipairs({{'RightHand',.6275},{'Right Arm',1},{'RightHand',1.5}})do
 local rig=node('Model');local palm=node('Part',case[1]);palm.Size.Z=case[2];palm.Parent=rig;player.Character=rig
 Equipment.SyncGear(player,G.Get('Megaphone'))
 local gear=rig:FindFirstChild('ProgressionGear')
 checkKit(gear,'Megaphone',palm)
 local rear=gear:FindFirstChild('MouthpieceCollar');local grip=gear:FindFirstChild('Grip')
 local bracket=gear:FindFirstChild('MountBracket')
 assert(rear.CFrame.Z+rear.Size.X/2<=-palm.Size.Z/2-.039,'Megaphone mouthpiece crosses the palm')
 assert(grip.CFrame.Z==-.25,'Megaphone grip lost its palm anchor')
 assert(bracket.CFrame.Z-bracket.Size.Z/2<=rear.CFrame.Z+rear.Size.X/2
  and bracket.CFrame.Z+bracket.Size.Z/2>=grip.CFrame.Z,'Megaphone bracket no longer spans mouthpiece and grip')
 for _,id in ipairs({'MicroSpeaker','MosaicMic','StreetBoombox','SonicCannon'}) do
  Equipment.SyncGear(player,G.Get(id))
  local speaker=rig:FindFirstChild('ProgressionGear')
  checkKit(speaker,id,palm)
  local handle=speaker:FindFirstChild('Grip')
  local collar=speaker:FindFirstChild('GuardCollar')
  local enclosure=speaker:FindFirstChild('Enclosure')
  assert(handle.CFrame.Z==-.25 and speaker:FindFirstChild('PommelCap').CFrame.Z==handle.CFrame.Z,
   'Speaker grip left its palm anchor')
  for _,part in ipairs(speaker.children) do
   if part:IsA('BasePart') and part~=handle and part~=collar and part.Name~='PommelCap' then
    assert(part.CFrame.Z+part.Size.Z/2<=-palm.Size.Z/2-.0399,'Speaker body crosses the palm: '..id..'/'..part.Name)
   end
  end
  assert(collar.CFrame.Z-collar.Size.Z/2<=enclosure.CFrame.Z+enclosure.Size.Z/2
   and collar.CFrame.Z+collar.Size.Z/2>=handle.CFrame.Z,'Speaker collar disconnected')
 end
end
for _,case in ipairs({{megaphone,'RightHand','Right Arm'}, {organ,'UpperTorso','Torso'}}) do
 local item,firstName,nextName=table.unpack(case)
 local rig=node('Model');local first=node('Part',firstName);first.Parent=rig;player.Character=rig
 Equipment.SyncGear(player,item)
 local initial=assert(rig:FindFirstChild('ProgressionGear'))
 first:Destroy()
 Equipment.SyncGear(player,item)
 assert(initial.destroyed and not rig:FindFirstChild('ProgressionGear'),'Equipment survived after its mount disappeared')
 local replacement=node('Part',nextName);replacement.Parent=rig
 Equipment.SyncGear(player,item)
 local remounted=assert(rig:FindFirstChild('ProgressionGear'),'Equipment did not return after replacement mount arrived')
 local weld=assert(remounted:FindFirstChildWhichIsA('WeldConstraint',true))
 assert(weld.Part0==replacement and remounted:GetAttribute('GearId')==item.id,'Equipment did not use the new mount')
 local sameNameReplacement=node('Part',nextName)
 replacement:Destroy();sameNameReplacement.Parent=rig
 Equipment.SyncGear(player,item)
 local updated=assert(rig:FindFirstChild('ProgressionGear'))
 assert(remounted.destroyed and updated:FindFirstChildWhichIsA('WeldConstraint',true).Part0==sameNameReplacement,
  'Replacement arriving in the same frame retained the old weld')
 Equipment.SyncGear(player,item)
 assert(rig:FindFirstChild('ProgressionGear')==updated,'Healthy remount was unnecessarily rebuilt')
end
local respawn=node('Model');local arm=node('Part','Right Arm');arm.Parent=respawn;player.Character=respawn
Equipment.SyncGear(player,G.Get('MosaicMic'));assert(respawn:FindFirstChild('ProgressionGear'))
print('PASS actual equipment lifecycle, replaced mounts, Organ torso readiness, R15/R6 welds and three grip depths across all five hand items; synthetic transforms')
'''
def run_equipment(payload, expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
  path=Path(f.name);f.write(payload)
 try: result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
 finally:path.unlink()
 if expected:
  assert result.returncode and expected in result.stderr,result.stderr
  print('PASS control: '+expected)
 else:
  assert result.returncode==0,result.stderr
  print(result.stdout,end='')

run_equipment(code)
if '--negative-controls' in sys.argv:
 for old,new,reason in [
  ('if mount and current:GetAttribute("GearId")==id and fitted and fitted:IsA("ObjectValue") and fitted.Value==mount then return end',
   'if item and current:GetAttribute("GearId")==id then return end','Equipment survived after its mount disappeared'),
  ('and fitted.Value==mount then return end','then return end','Replacement arriving in the same frame retained the old weld'),
  ('local fitted=current:FindFirstChild("EquippedMount")\n  if mount and current:GetAttribute("GearId")==id and fitted and fitted:IsA("ObjectValue") and fitted.Value==mount then return end',
   'local weld=current:FindFirstChildWhichIsA("WeldConstraint",true)\n  if mount and current:GetAttribute("GearId")==id and weld and weld.Part0==mount then return end',
   'Repeated sync duplicated model or followed an authored internal weld'),
  ('math.max(0,hand.Size.Z/2-.02)','0','Megaphone mouthpiece crosses the palm'),
  ('math.max(0,hand.Size.Z/2-.20)','0','Speaker body crosses the palm'),
  ('Vector3.new(.34,.08,.32+forward)','Vector3.new(.34,.08,.32)','Speaker collar disconnected'),
  ('Vector3.new(.16,.18,.24+forward)','Vector3.new(.16,.18,.24)','Megaphone bracket no longer spans mouthpiece and grip'),
  ('template:GetAttribute("PalmSurfaceGrip")==true and (-mount.Size.Z/2+.06) or -.25','-.25','Prepared palm grip does not follow hand depth'),
  ('elseif back then\n  model=Instance.new("Model");model.Name="ProgressionGear"','elseif false then\n  model=Instance.new("Model");model.Name="ProgressionGear"','Organ fallback lost its back mount'),
  ('"OrganCase",Vector3.new(1.10,','"OrganCase",Vector3.new(1.38,','Organ case entered the arm sweep'),
  ('id=="StreetBoombox" or id=="SonicCannon"','id=="SonicCannon"','Missing signature: StreetBoombox'),
  ('for i=0,7 do','for i=0,6 do','Missing signature: SonicCannon'),
  ('housing(.318,1.127,-.133)','housing(.318,1.127,.1)','Speaker body crosses the palm: MicroSpeaker/TunerTip'),
  ('character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))','character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("RightHand"))','Organ mounted before the torso was ready'),
 ]:
  assert code.count(old)==1,old
  run_equipment(code.replace(old,new),reason)

client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
start=client.index(' elseif selected=="Style" then',client.index('render=function()'))
style=client[start:client.index('\n elseif selected==',start)].split('\n',1)[1]
coin_action=client[client.index('function academy.questReward('):client.index('local function menuKey()')]
gear_upgrade=client[client.index('function academy.gearUpgrade('):client.index('local function toggleTab(')]
toggle=client[client.index('local function toggleTab('):client.index('local function toggle()')]
assert toggle.count('academy.nextGearUpgrade=nextUpgrade')==1
assert client.count('academy.nextGearUpgrade=nextUpgrade')==1,'Card priority changed away from tab-open'
short_landscape=next(line for line in client.splitlines() if 'local shortLandscape=' in line)
layout=client[client.index(' local short=viewport.Y<550'):client.index(' if width~=lastLayoutWidth')]
menu_tabs=next(line for line in client.splitlines() if line.startswith('academy.menuTabs='))
code=r'''
local Gear=require('../src/ReplicatedStorage/Shared/GearCatalog')
local function renderStyle(data,narrow,width,window)
 local catalog={{id='garden',goal=3,coins=80},{id='beach',goal=6,coins=60},{id='delivery',goal=1,coins=60},{id='practice_beams',goal=3,coins=25,retired=true},{id='arena_assist',goal=1,coins=25,event='ArenaAssist',menuAvailable=true},{id='no_reward',goal=1,coins=0}}
 table.insert(catalog,{id='arena',goal=1,coins=80,event='Underdog'})
 table.insert(catalog,{id='dodge',goal=3,coins=70,event='Evade'})
 local quests={}
 for _,q in ipairs(catalog) do quests[q.id]=q end
 local Config={Gear=Gear,Quests=catalog,MovementPassId=0,ResonanceLayout=data.hall and {},Auras={Gold='gold'},GetQuest=function(id)return quests[id]end}
 local gui={AbsoluteSize={X=width or (narrow and 390 or 1280)}}
 local title,subtitle={},{}
 local gold,muted='gold','muted'
 local Color3={fromRGB=function()return {} end}
 local cards,buttons,sent,links={},{},{},{}
 local academy={NavigationCatalog={Resolve=function(kind,id)
  if data.noCity then return end
  if kind=='quest' then return (data.questNavigation or {})[id] end
  return true
 end}}
 academy.selectGuide=function(kind,id)table.insert(links,kind..':'..id) end
 local tabs={Quests={Name='Quests'}}
 local GuiService={}
 local claims={}
 for _,name in ipairs({'ReadyQuestAction','ActiveQuestAction'}) do
  claims[name]={Name=name,Text='CLAIM',Visible=true,Selectable=true,Interactable=true,IsA=function(_,kind)return kind=='GuiButton' end}
 end
 claims.beach={Name='beach',Text=data.focusedQuestText or (data.activeQuest and 'SWITCH' or 'ACCEPT'),
  Visible=true,Selectable=true,Interactable=data.focusedQuestDisabled~=true,IsA=function(_,kind)return kind=='GuiButton' end}
 local content={FindFirstChild=function(_,name)return claims[name] end}
 local function toggleTab(tab,reset,questId)
  table.insert(links,tab..':'..tostring(reset)..(questId and ':'..questId or ''))
  if tab=='Quests' then GuiService.SelectedObject=tabs.Quests end
 end
 local function closeMenu()table.insert(links,'close') end
 local UDim2={new=function(_,x,_,y)return {x=x,y=y}end,fromOffset=function(w,h)return {w=w,h=h}end}
 local function card()local c={};table.insert(cards,c);return c end
 local function label(c,text,size,pos)
  if c.text then c.detail=text;c.detailBottom=pos.h+size.y else c.text=text end
 end
 local function info(text)table.insert(cards,{text=text})end
 local function button(c,name,text,size,position,callback)
  local b={text=text,size=size,position=position,press=callback}
  buttons[name]=b
  return b
 end
 local ShopUI={ColorMixer=function()table.insert(cards,{text='Color Mixer'})end}
 local action={FireServer=function(_,verb,id)table.insert(sent,{verb,id})end}
 local shopUsed
'''+coin_action+gear_upgrade+r'''
 local modal={Visible=window~=nil};local selected=window and "Style" or "Quests"
 local function render()end
 if window then
  academy.nextGearUpgrade=window.nextGearUpgrade
  academy.sidebarMenu=window.sidebar
 else
'''+toggle+r'''
  toggleTab("Style")
 end
'''+style+r'''
 return cards,buttons,sent,links,subtitle.Text,academy,GuiService,claims
end
local hallCards,hallButtons,hallSent,hallLinks,hallSubtitle=renderStyle({hall=true,level=1,coins=0,aura='Gold'},true,666)
assert(hallSubtitle=='Earn gear with coins from PvP.' and hallCards[1].detail:find('Earn coins from PvP KOs',1,true),'Arena gear points to unavailable training or quests')
assert(not hallButtons.Megaphone.Interactable and hallButtons.Megaphone.text=='NEED 100 COINS','Arena exposes a city quest shortcut')
hallButtons.Megaphone.press()
assert(#hallLinks==0 and #hallSent==0,'Unaffordable arena gear action attempted navigation or purchase')
print('PASS guarded Hall gear directions and disabled unaffordable action')
for _,narrow in ipairs({false,true}) do
 local cards,buttons,sent=renderStyle({level=1,coins=80,aura='Gold',activeQuest='sprint'},narrow)
 assert(cards[1].text=='ACADEMY MEGAPHONE' and cards[2].text=='Color Mixer','Starter gear below color controls')
 assert(cards[1].detail:find('Lv 1 · +6% beam power · 100% cap',1,true),'Starter gear described microphone gain instead of capped beam power')
 assert(cards[3].text:find('once your voice triggers an attack',1,true),'Gear explanation omitted the activation order')
 local starter=buttons.Megaphone
 assert(starter.size.h>=44 and starter.text=='NEED 20 COINS' and not starter.Interactable,'Starter shortcut displaced an active quest')
 assert(cards[1].detail:find('100 coins · 80 coins in wallet',1,true),'Unaffordable gear obscures the price or balance')
 if narrow then assert(starter.position.y+starter.size.h<=72,'Starter CTA clipped at 568 × 320') end
 starter.press();assert(#sent==0,'Unaffordable gear sent a request')
 buttons.MosaicMic.press();assert(not buttons.MosaicMic.Interactable and #sent==0,'Locked gear sent a request')
 cards,buttons,sent=renderStyle({level=1,coins=1000,aura='Gold'},narrow)
 assert(buttons.Megaphone.text=='BUY & EQUIP\n100 COINS' and buttons.Megaphone.Interactable,'Buy action missing the actual price')
 assert(cards[1].detail:find('1000 coins in wallet',1,true),'Displayed balance differs before purchase')
 buttons.Megaphone.press();assert(#sent==1 and sent[1][1]=='Gear' and sent[1][2].id=='Megaphone' and sent[1][2].intent=='buy')
 cards,buttons=renderStyle({level=1,coins=900,aura='Gold',megaphoneOwned=true,megaphoneEquipped=true},narrow)
 assert(cards[1].text=='MICRO-SPEAKER' and cards[2].text=='ACADEMY MEGAPHONE' and cards[3].text=='Color Mixer','Next gear upgrade buried below first purchase')
 assert(buttons.Megaphone.text=='UNEQUIP' and buttons.Megaphone.Interactable)
 assert(cards[2].detail:find('Equipped · 900 coins in wallet',1,true) and not cards[2].detail:find('100 coins',1,true),'Equipped gear shows stale price or balance')
 cards,buttons=renderStyle({level=1,coins=900,aura='Gold',megaphoneOwned=true},narrow)
 assert(buttons.Megaphone.text=='EQUIP' and buttons.Megaphone.Interactable)
 assert(cards[2].detail:find('Owned · 900 coins in wallet',1,true),'Unequipped gear obscures ownership or balance')
 cards,buttons=renderStyle({level=35,coins=580,aura='Gold',gearOwned={MosaicMic=true}},narrow)
 assert(cards[1].text=='STREET BOOMBOX' and buttons.StreetBoombox.text=='NEED 20 COINS','Next upgrade ignored a stronger owned item')
 local found=0
 for _,c in ipairs(cards) do if c.text=='STREET BOOMBOX' then found+=1 end end
 assert(found==1,'Next upgrade was duplicated')
 cards=renderStyle({level=100,coins=0,aura='Gold',gearOwned={CelestialOrgan=true}},narrow)
 assert(cards[1].text=='ACADEMY MEGAPHONE' and cards[2].text=='Color Mixer','Max gear promoted a weaker item')
end
local _,beforeButtons,beforeSent,_,_,openGear=renderStyle({level=1,coins=300,aura='Gold'},true,567)
beforeButtons.Megaphone.press()
assert(beforeSent[1][2].id=='Megaphone','Fixture did not buy the first item')
local afterFirst={level=1,coins=200,aura='Gold',megaphoneOwned=true,megaphoneEquipped=true}
local stayed=renderStyle(afterFirst,true,567,openGear)
assert(stayed[1].text=='ACADEMY MEGAPHONE','An open Gear panel moved a different buy button into the last tapped slot')
local reopened=renderStyle(afterFirst,true,567)
assert(reopened[1].text=='MICRO-SPEAKER','Reopening Gear did not promote the next upgrade')
print('PASS starter gear placement, eligibility and action on narrow and wide layouts; mocked UI')
local cards,buttons,sent,links=renderStyle({level=1,coins=0,aura='Gold'},true,567)
assert(buttons.Megaphone.TextColor3~='muted' and buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE TO MAR\nNEED 100 COINS','Fresh player has no route or exact shortfall')
assert(cards[1].detail:find('100 coins · 0 coins in wallet',1,true),'Guide replaced the price or wallet balance')
buttons.Megaphone.press()
assert(#sent==0 and links[1]=='mar:gardens' and links[2]=='close','Guide spent coins or did not route to Mar')
cards,buttons,sent,links=renderStyle({level=2,coins=5,aura='Gold',activeQuest='garden',availableQuests={garden=true},quests={garden={progress=3}}},true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='VIEW REWARDS\nNEED 95 COINS','A ready reward lost priority over Mar')
buttons.Megaphone.press()
assert(#sent==0 and #links==1 and links[1]=='Quests:true','Reward shortcut did not open Quests without claiming')
_,buttons=renderStyle({level=2,coins=5,aura='Gold',activeQuest='beach',availableQuests={garden=true},quests={garden={progress=3}}},true,567)
assert(buttons.Megaphone.text=='VIEW REWARDS\nNEED 95 COINS','An earned reward vanished while another quest was active')
for _,state in ipairs({{current='garden',action='ActiveQuestAction'},{current='beach',action='ReadyQuestAction'}}) do
 for _,activation in ipairs({'Gamepad1','MouseButton1','UnselectedGamepad','RobloxMenu'}) do
  local _,controls,requests,nav,_,_,guiService,claimButtons=renderStyle({
   level=2,coins=5,aura='Gold',activeQuest=state.current,availableQuests={garden=true},quests={garden={progress=3}}
  },true,567)
  guiService.SelectedObject=activation~='UnselectedGamepad' and controls.Megaphone or {}
  guiService.MenuIsOpen=activation=='RobloxMenu'
  controls.Megaphone.press({UserInputType={Name=activation=='MouseButton1' and activation or 'Gamepad1'}})
  assert(#requests==0 and #nav==1 and nav[1]=='Quests:true','Reward focus sent a claim or skipped the quest screen')
  if activation=='Gamepad1' then
   assert(guiService.SelectedObject==claimButtons[state.action],'Controller reward shortcut left focus on the Quests tab')
  else
   assert(guiService.SelectedObject.Name=='Quests','Reward shortcut stole focus without the selected controller button')
  end
 end
end
local delivery={level=1,coins=40,aura='Gold',activeQuest='delivery',availableQuests={delivery=true},quests={delivery={progress=1}}}
for _,activeQuest in ipairs({'delivery',false}) do
 delivery.activeQuest=activeQuest or nil
 cards,buttons,sent,links=renderStyle(delivery,true,567)
 assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='VIEW REWARDS\nNEED 60 COINS','Earned Coffee on the Coast reward was hidden')
 buttons.Megaphone.press()
 assert(#sent==0 and #links==1 and links[1]=='Quests:true','Delivery shortcut claimed or spent automatically')
end
delivery.quests.delivery.claimed=true
buttons.Megaphone.press()
assert(#links==1 and #sent==0,'Stale earned reward shortcut triggered an action')
for _,variant in ipairs({
 {activeQuest='delivery',availableQuests={delivery=true},quests={delivery={progress=0}}},
 {activeQuest='delivery',availableQuests={delivery=true},quests={delivery={progress=1,claimed=true}}},
 {activeQuest='delivery',quests={arena_assist={progress=0}}},
 {quests={delivery={progress=1}}},
}) do
 variant.level=1;variant.coins=40;variant.aura='Gold'
 _,buttons=renderStyle(variant,true,567)
 assert(not buttons.Megaphone.text:find('VIEW REWARDS',1,true),'Incomplete, claimed or unavailable reward was offered')
end
for _,variant in ipairs({
 {noCity=true,availableQuests={delivery=true},quests={delivery={progress=1}}},
 {quests={practice_beams={progress=3}}},
 {quests={arena_assist={progress=1}}},
}) do
 variant.level=1;variant.coins=40;variant.aura='Gold'
 _,buttons=renderStyle(variant,true,567)
 assert(buttons.Megaphone.text:find('VIEW REWARDS',1,true),'Ready reward depended on available city directions')
end
local between={level=1,coins=80,aura='Gold',availableQuests={garden=true,beach=true},quests={garden={progress=3,claimed=true}}}
cards,buttons,sent,links=renderStyle(between,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='VIEW QUEST\nNEED 20 COINS','Unlocked Beach still points back to Mar')
buttons.Megaphone.press()
assert(#sent==0 and #links==1 and links[1]=='Quests:true:beach','Gear shortcut did not open exactly the unlocked Beach quest')
between.availableQuests.beach=false
buttons.Megaphone.press()
assert(#sent==0 and #links==1,'Stale quest shortcut opened a locked objective')
local team={level=1,coins=80,aura='Gold',activeQuest='arena_assist',availableQuests={garden=true,beach=true},quests={garden={progress=3,claimed=true},arena_assist={progress=0}},questNavigation={arena_assist=true}}
cards,buttons,sent,links=renderStyle(team,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='SOLO QUEST\nNEED 20 COINS','A team-only route displaced the unlocked solo upgrade quest')
buttons.Megaphone.press()
assert(#sent==0 and #links==1 and links[1]=='Quests:true:beach' and team.activeQuest=='arena_assist','Solo suggestion changed the active quest or failed to focus Beach')
team.availableQuests.beach=false
buttons.Megaphone.press()
assert(#sent==0 and #links==1,'A stale solo suggestion changed the quest or navigated')
_,buttons=renderStyle(team,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE TO MAR\nNEED 20 COINS','An undiscovered solo task lost its guide to Mar')
local newChallenger={level=1,coins=0,aura='Gold',activeQuest='arena_assist',quests={arena_assist={progress=0}},questNavigation={arena_assist=true}}
_,buttons,sent,links=renderStyle(newChallenger,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE TO MAR\nNEED 100 COINS','Fresh Team Effort player was sent to the arena for starter coins')
buttons.Megaphone.press()
assert(#sent==0 and links[1]=='mar:gardens' and links[2]=='close' and newChallenger.activeQuest=='arena_assist','Mar guide changed the active team task')
newChallenger.quests.garden={claimed=true};newChallenger.quests.beach={claimed=true}
_,buttons=renderStyle(newChallenger,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE QUEST\nNEED 100 COINS','Team quest lost its route after solo tasks were claimed')
team.availableQuests.beach=true;team.quests.arena_assist.progress=1
_,buttons=renderStyle(team,true,567)
assert(buttons.Megaphone.text=='VIEW REWARDS\nNEED 20 COINS','Solo suggestion displaced an earned team reward')
for _,quest in ipairs({{id='arena',goal=1},{id='dodge',goal=3}}) do
 local pvp={level=1,coins=80,aura='Gold',activeQuest=quest.id,availableQuests={beach=true,[quest.id]=true},
  quests={garden={claimed=true},[quest.id]={progress=0}},questNavigation={[quest.id]=true}}
 cards,buttons,sent,links=renderStyle(pvp,true,567)
 assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='SOLO QUEST\nNEED 20 COINS',
  'Player-dependent '..quest.id..' displaced a solo upgrade quest')
 buttons.Megaphone.press()
 assert(#sent==0 and #links==1 and links[1]=='Quests:true:beach' and pvp.activeQuest==quest.id,
  'PvP shortcut automatically switched the quest or failed to focus Beach')
 pvp.quests[quest.id].progress=quest.goal
 _,buttons=renderStyle(pvp,true,567)
 assert(buttons.Megaphone.text=='VIEW REWARDS\nNEED 20 COINS','Earned PvP reward lost priority over the solo option')
end
local active={level=1,coins=80,aura='Gold',activeQuest='garden',quests={garden={progress=1}},questNavigation={garden=true,beach=true}}
cards,buttons,sent,links=renderStyle(active,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE QUEST\nNEED 20 COINS','Active starter quest has no gear shortcut')
assert(cards[1].detail:find('100 coins · 80 coins in wallet',1,true),'Active shortcut obscures price or balance')
active.activeQuest='beach'
buttons.Megaphone.press()
assert(#sent==0 and links[1]=='quest:beach' and links[2]=='close','Shortcut did not route to the current quest')
active.questNavigation={}
buttons.Megaphone.press()
assert(#links==2 and #sent==0,'Stale shortcut navigated or sent an action')
_,buttons=renderStyle(active,true,567)
assert(not buttons.Megaphone.Interactable,'Missing objective still shows a guide')
for _,data in ipairs({{noCity=true},{quests={garden={claimed=true},beach={claimed=true}}},{activeQuest='sprint'}}) do
 data.level=1;data.coins=5;data.aura='Gold'
 cards,buttons,sent,links=renderStyle(data,true,567)
 buttons.Megaphone.press()
 assert(not buttons.Megaphone.Interactable and buttons.Megaphone.text=='NEED 95 COINS' and #sent==0 and #links==0,'Starter shortcut replaced an active quest or offered unavailable rewards')
end
local deliveryInProgress={level=1,coins=40,aura='Gold',activeQuest='delivery',quests={delivery={progress=0}},
 questNavigation={delivery={label='Collect café order'}}}
cards,buttons,sent,links=renderStyle(deliveryInProgress,true,567)
assert(buttons.Megaphone.Interactable and buttons.Megaphone.text=='GUIDE QUEST\nNEED 60 COINS','Active delivery has no Gear navigation shortcut')
deliveryInProgress.questNavigation.delivery={label='Deliver to the waterfront'}
buttons.Megaphone.press()
assert(#sent==0 and #links==2 and links[1]=='quest:delivery' and links[2]=='close','Delivery shortcut did not guide the current objective without a purchase')
deliveryInProgress.questNavigation.delivery=nil
buttons.Megaphone.press()
assert(#sent==0 and #links==2,'Missing delivery objective still triggered navigation')
for _,id in ipairs({'no_reward','practice_beams','unknown'})do
 deliveryInProgress.activeQuest=id;deliveryInProgress.questNavigation[id]={label='Unavailable'}
 _,buttons=renderStyle(deliveryInProgress,true,567)
 assert(not buttons.Megaphone.Interactable,'Gear suggested an inactive or unpaid quest')
end
for _,owner in ipairs({
 {level=1,coins=80,aura='Gold',amplifierOwned=true},
 {level=15,coins=80,aura='Gold',gearOwned={MosaicMic=true}},
}) do
 cards,buttons,sent,links=renderStyle(owner,true,567)
 assert(buttons.Megaphone.text=='NEED 20 COINS' and not buttons.Megaphone.Interactable,
  'Optional weaker gear still sent the player farming')
 local starterCard
 for _,card in ipairs(cards) do if card.text=='ACADEMY MEGAPHONE' then starterCard=card end end
 assert(starterCard and not starterCard.detail:find('Earn coins',1,true),'Weaker gear still advertised a progression objective')
 buttons.Megaphone.press()
 assert(#sent==0 and #links==0,'Unaffordable weaker gear started a route')
 owner.coins=100
 _,buttons,sent=renderStyle(owner,true,567)
 assert(buttons.Megaphone.Interactable,'Optional weaker gear could no longer be bought')
 buttons.Megaphone.press()
 assert(#sent==1 and sent[1][2].id=='Megaphone' and sent[1][2].intent=='buy','Optional purchase changed its action')
end
for _,case in ipairs({
 {input='Gamepad1',expected='beach'},
 {input='Gamepad1',active='arena_assist',expected='beach'},
 {input='Gamepad1',text='RESTART',expected='beach'},
 {input='MouseButton1',expected='Quests'},
 {input='Gamepad1',unselected=true,expected='Quests'},
 {input='Gamepad1',coreMenu=true,expected='Quests'},
 {input='Gamepad1',text='CLAIM',expected='Quests'},
 {input='Gamepad1',disabled=true,expected='Quests'},
}) do
 local _,controls,requests,nav,_,_,guiService=renderStyle({
  level=1,coins=80,aura='Gold',activeQuest=case.active,availableQuests={beach=true},
  quests={garden={claimed=true}},focusedQuestText=case.text,focusedQuestDisabled=case.disabled
 },true,567)
 guiService.SelectedObject=case.unselected and {} or controls.Megaphone
 guiService.MenuIsOpen=case.coreMenu==true
 controls.Megaphone.press({UserInputType={Name=case.input}})
 assert(#requests==0 and #nav==1 and nav[1]=='Quests:true:beach','Quest shortcut changed quest state without confirmation')
 local message=case.expected=='beach' and 'Controller quest shortcut left focus on the Quests tab'
  or 'Quest shortcut focused an unavailable confirmation or stole focus'
 assert(guiService.SelectedObject.Name==case.expected,message)
end
print('PASS starter coin route, claim priority and no implicit spend or claim; mocked UI')
local function view(w,h)
 local viewport={X=w,Y=h}
 local UDim2={new=function(_,x,_,y)return {x=x,y=y}end,fromOffset=function(x,y)return {x=x,y=y}end}
 local modal,title,subtitle,menuScale,content,tabs={},{},{},{},{Size={X={Offset=-40}}},{}
 modal.Close={}
 local academy={menuScaleRequest=1,menuWave={},tabIcons={},layoutTab=function()end}
'''+menu_tabs+r'''
 for _,name in ipairs(academy.menuTabs) do tabs[name]={};academy.tabIcons[name]={} end
'''+short_landscape+'\n'+layout+r'''
 return modal.Size.y+content.Size.y,modal.Position.y,modal.Close.Position.y,tabs.Style.Position.y
end
local minimum=view(509,162)
local sidebarCards,sidebarButtons,sidebarRequests=renderStyle({level=1,coins=100,aura='Gold'},true,509,{sidebar=true})
assert(minimum>=sidebarCards[1].detailBottom and sidebarButtons.Megaphone.position.y+sidebarButtons.Megaphone.size.h<=minimum and sidebarButtons.Megaphone.size.h==44,'Short gear drawer clips price or Buy & Equip')
sidebarButtons.Megaphone.press()
assert(#sidebarRequests==1 and sidebarRequests[1][2].id=='Megaphone' and sidebarRequests[1][2].intent=='buy','Short gear drawer changed the purchase request')
local wideShort,wideShortButtons=renderStyle({level=1,coins=100,aura='Gold'},false,700,{sidebar=true})
assert(wideShortButtons.Megaphone.position.y+wideShortButtons.Megaphone.size.h<=50,'Wide short gear drawer overlaps CTA and detail')
local available,menuY,closeY,firstTabY=view(567,241)
assert(available>=60 and menuY==8 and closeY+44<=firstTabY,'Short landscape clips the gear CTA or overlaps close/tab controls')
local smallerWindow=view(567,321)
local cards,buttons=renderStyle({level=1,coins=900,aura='Gold',megaphoneOwned=true,megaphoneEquipped=true},true,567)
assert(cards[1].detailBottom<=smallerWindow and buttons.MicroSpeaker.position.y+buttons.MicroSpeaker.size.h<=smallerWindow,'Short two-row menu clips first upgrade balance or action')
local _,desktopY=view(1280,720)
assert(desktopY==64,'Desktop menu moved for compact landscape change')
print('PASS short landscape content clearance and desktop layout')
'''
def run_style(source, expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
  path=Path(f.name);f.write(source)
 try: result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
 finally: path.unlink()
 if expected:
  assert result.returncode and expected in result.stderr,result.stderr
  print('PASS control: '+expected)
 else:
  assert result.returncode==0,result.stderr
  print(result.stdout,end='')

run_style(code)
if '--negative-controls' in sys.argv:
 for old,new,reason in [
  ('GuiService.SelectedObject=claim', 'GuiService.SelectedObject=tabs.Quests', 'Controller reward shortcut left focus on the Quests tab'),
  ('local focusClaim=input and input.UserInputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control',
   'local focusClaim=input and GuiService.SelectedObject==control', 'Reward shortcut stole focus without the selected controller button'),
  ('local focusClaim=input and input.UserInputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control',
   'local focusClaim=input and input.UserInputType.Name:match("^Gamepad%d+$")', 'Reward shortcut stole focus without the selected controller button'),
  ('focusClaim and not GuiService.MenuIsOpen and GuiService.SelectedObject==tabs.Quests',
   'focusClaim and GuiService.SelectedObject==tabs.Quests', 'Reward shortcut stole focus without the selected controller button'),
  ('active and "ActiveQuestAction" or "ReadyQuestAction"', '"ReadyQuestAction"', 'Controller reward shortcut left focus on the Quests tab'),
  ('local coinAction=starterGuidance and', 'local coinAction=starter and', 'Optional weaker gear still sent the player farming'),
  ('if starterGuidance then', 'if starter and not canAct then', 'Weaker gear still advertised a progression objective'),
  ('Config.Gear.BonusLabel(item)','"+6% mic power"','Starter gear described microphone gain instead of capped beam power'),
  ('The bonus applies once your voice triggers an attack. ','','Gear explanation omitted the activation order'),
  ('if nextUpgrade then gearCard(nextUpgrade,false) end','if false then gearCard(nextUpgrade,false) end','Next gear upgrade buried below first purchase'),
  ('local nextUpgrade=academy.nextGearUpgrade','local nextUpgrade=academy.gearUpgrade(data)','An open Gear panel moved a different buy button into the last tapped slot'),
  ('if item~=starter and item~=nextUpgrade then','if item~=starter then','Next upgrade was duplicated'),
  ('if Config.ResonanceLayout then return end','if false then return end','Arena exposes a city quest shortcut'),
  ('Earn coins from PvP KOs" or coinAction','Earn coins from training or quests" or coinAction','Arena gear points to unavailable training or quests'),
  ('if canGuide and (not active or pvpQuest) then','if canGuide then','Starter shortcut displaced an active quest'),
  ('if canGuide and (not active or pvpQuest) then','if canGuide and not active then','An undiscovered solo task lost its guide to Mar'),
  ('if unlocked and (not active or pvpQuest) then','if false then','Unlocked Beach still points back to Mar'),
  ('if objective and not pvpQuest then','if objective then','A team-only route displaced the unlocked solo upgrade quest'),
  (' or quest.event=="Underdog"','', 'Player-dependent arena displaced a solo upgrade quest'),
  (' or quest.event=="Evade"','', 'Player-dependent dodge displaced a solo upgrade quest'),
  ('toggleTab("Quests",true,questId)','toggleTab("Quests",true,"garden")','Gear shortcut did not open exactly the unlocked Beach quest'),
  ('GuiService.SelectedObject=decision','GuiService.SelectedObject=tabs.Quests','Controller quest shortcut left focus on the Quests tab'),
  ('if focusQuest and not GuiService.MenuIsOpen','if true and not GuiService.MenuIsOpen',
   'Quest shortcut focused an unavailable confirmation or stole focus'),
  ('(decision.Text=="ACCEPT" or decision.Text=="SWITCH" or decision.Text=="RESTART")',
   'true','Quest shortcut focused an unavailable confirmation or stole focus'),
  ('then return "claim" end','then return "guide" end','A ready reward lost priority over Mar'),
  ('local objective=openQuest and', 'local objective=active~="garden" and openQuest and','Active starter quest has no gear shortcut'),
  ('local objective=openQuest and', 'local objective=active~="delivery" and openQuest and','Active delivery has no Gear navigation shortcut'),
  ('local openQuest=quest and not quest.retired and quest.coins>0', 'local openQuest=quest and not quest.retired', 'Gear suggested an inactive or unpaid quest'),
  ('local objective=openQuest and academy.NavigationCatalog.Resolve("quest",active,data)', 'local objective=openQuest', 'Stale shortcut navigated or sent an action'),
  ('academy.selectGuide("quest",data.activeQuest);closeMenu()', 'academy.selectGuide("quest","garden");closeMenu()', 'Shortcut did not route to the current quest'),
  ('if readyToClaim(quest) then return quest end','if not data.activeQuest and readyToClaim(quest) then return quest end','An earned reward vanished while another quest was active'),
  ('if readyToClaim(quest) then return quest end','if (quest.id=="garden" or quest.id=="beach") and readyToClaim(quest) then return quest end','Earned Coffee on the Coast reward was hidden'),
  ('academy.selectGuide("mar","gardens");closeMenu()','action:FireServer("Gear",item.id)','Guide spent coins or did not route to Mar'),
 ]:
  assert code.count(old)==1,old
  run_style(code.replace(old,new),reason)
