"""Actual hue mixer and server color branches with synthetic inputs; no native UI/purchase claim."""
from config_fixture import inline_compact_layout
from pathlib import Path
import argparse,subprocess,tempfile
root=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');args=p.parse_args()
def read(path):
 return subprocess.check_output(['git','show','d4cf668:'+path],cwd=root,text=True,encoding='utf-8') if args.baseline else (root/path).read_text(encoding='utf-8')
shop=read('src/StarterPlayer/StarterPlayerScripts/ShopUI.luau')
server=read('src/ServerScriptService/Bootstrap.server.luau')
helpers=shop[shop.index('function Shop.Clear()'):shop.index('function Shop.Tick()')]
mixer=shop[shop.index('function Shop.ColorMixer('):shop.rindex('return Shop')]
a=server.index(' elseif verb=="SetCustomColor" then');branches=' if'+server[a+7:server.index(' elseif verb=="AcceptQuest" then',a)]+' end\n'
setup=r'''
local checks=0;local function check(ok,msg)assert(ok,msg);checks+=1 end
local C={};C.__index=C;local Color3={}
Color3.new=function(r,g,b)return setmetatable({R=r,G=g,B=b},C)end
Color3.fromRGB=function(r,g,b)return Color3.new(r/255,g/255,b/255)end
Color3.fromHex=function(s)s=s:gsub("#","");return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16))end
function C:ToHex()return string.format("%02X%02X%02X",math.floor(self.R*255+.5),math.floor(self.G*255+.5),math.floor(self.B*255+.5))end
function C:ToHSV()
 local mx=math.max(self.R,self.G,self.B);local mn=math.min(self.R,self.G,self.B);local d=mx-mn;local h=0
 if d>0 then if mx==self.R then h=((self.G-self.B)/d)%6 elseif mx==self.G then h=(self.B-self.R)/d+2 else h=(self.R-self.G)/d+4 end;h/=6 end
 return h,mx==0 and 0 or d/mx,mx
end
Color3.fromHSV=function(h,s,v)
 h=(h%1)*6;local i=math.floor(h);local f=h-i;local p=v*(1-s);local q=v*(1-f*s);local t=v*(1-(1-f)*s)
 if i==0 then return Color3.new(v,t,p) elseif i==1 then return Color3.new(q,v,p) elseif i==2 then return Color3.new(p,v,t) elseif i==3 then return Color3.new(p,q,v) elseif i==4 then return Color3.new(t,p,v) else return Color3.new(v,p,q) end
end
local function signal()
 local s={items={}};function s:Connect(fn)local c={Connected=true,fn=fn};function c:Disconnect()self.Connected=false end;table.insert(self.items,c);return c end
 function s:Fire(...)for _,c in ipairs(self.items)do if c.Connected then c.fn(...)end end end;return s
end
local UIS={InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
local Enum={UserInputType={MouseButton1=1,Touch=2,MouseMovement=3,Keyboard=4},Font={GothamBold=1,GothamMedium=2,GothamBlack=3},TextXAlignment={Center=1}}
local UDim2={new=function(sx,ox,sy,oy)return {X={Scale=sx or 0,Offset=ox or 0},Y={Scale=sy or 0,Offset=oy or 0}}end,fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}}end}
local ColorSequence={new=function(...)return {...}end};local ColorSequenceKeypoint={new=function(...)return {...}end}
local nodes,frames,buttons,actions,labels={},{},{},{},{}
local function node(class)local n={ClassName=class,InputBegan=signal(),FocusLost=signal(),AbsolutePosition={X=10},AbsoluteSize={X=100}};table.insert(nodes,n);return n end
local Instance={new=node};local ui={}
ui.card=function(h)local n=node('Frame');n.height=h;return n end
ui.frame=function(parent,name,size,pos,color)local n=node('Frame');n.Name=name;n.Size=size;n.Position=pos;n.Parent=parent;n.BackgroundColor3=color;frames[name]=n;return n end
ui.label=function(parent,text,size,pos)local n=node('TextLabel');n.Text=text;n.Size=size;n.Position=pos;n.Parent=parent;table.insert(labels,n);return n end
ui.button=function(parent,name,text,size,pos,fn)local n=node('TextButton');n.Parent=parent;n.call=fn;n.Text=text;buttons[name]=n;return n end
local action={FireServer=function(_,verb,arg)table.insert(actions,{verb,arg})end}
local Shop={};local connections,timers={},{};local priceViews={};local generation=0
local accent=Color3.fromRGB(79,225,255);local violet,ink,soft=accent,accent,accent
local Config={Auras={Gold=Color3.fromHex('FFD16F'),Blue=Color3.fromHex('0000FF')}}
local Catalog=require('../src/ReplicatedStorage/Shared/ShopCatalog')
'''
tests=r'''
local function draw(pass,hex)
 Shop.Clear();nodes={};frames={};buttons={};actions={};labels={}
 local data={spectrumPass=pass,customColor=hex};Shop.ColorMixer(data,ui,action)
 check(data.customColor==hex,'Mixer mutated saved color');return data
end
local function input(kind,x)return {UserInputType=kind,Position={X=x}}end
local function equip()buttons.EquipCustom.call();return actions[#actions] and actions[#actions][2]end
local function full(hex)local _,s,v=Color3.fromHex(hex):ToHSV();return math.abs(s-1)<.00001 and math.abs(v-1)<.00001 end
for _,hex in ipairs({'123456','808080','000000','FFFFFF','a1b2c3'})do
 draw(true,hex)
 check(frames.HUE and not frames.SATURATION and not frames.BRIGHTNESS,'Extra color sliders remain')
 check(not frames.Preview and not frames.Core,'Color preview strip remains')
 check(frames.HUE.Size.Y.Offset==44,'Hue touch target is not 44px')
 check(frames.ColorSwatch and frames.ColorSwatch.Size.X.Offset==24 and frames.ColorSwatch.Size.Y.Offset==24,'Color swatch size incorrect')
 check(frames.ColorSwatch.Position.X.Offset==16 and frames.ColorSwatch.Position.Y.Offset==186,'Color swatch position incorrect')
 check(frames.ColorSwatch.Active==false and frames.ColorSwatch.Selectable==false and frames.ColorSwatch.Interactable==false,'Passive color swatch captured input')
 check(frames.ColorSwatch.BackgroundColor3:ToHex():upper()==hex:upper(),'Color swatch lost saved shade')
 local swatchStroke;for _,n in ipairs(nodes)do if n.ClassName=='UIStroke' and n.Parent==frames.ColorSwatch then swatchStroke=n;break end end
 check(swatchStroke~=nil,'Color swatch missing border stroke')
 local code;for _,l in ipairs(labels)do if l.Name=='SelectedColor'then code=l;break end end
 check(code and code.Text=='Selected color #'..hex:upper(),'SelectedColor label lost saved hex')
 check(code.Position.X.Offset>=frames.ColorSwatch.Position.X.Offset+frames.ColorSwatch.Size.X.Offset+8 and code.Position.Y.Offset==frames.ColorSwatch.Position.Y.Offset,'SelectedColor overlaps ColorSwatch')
 for _,n in ipairs(nodes)do check(n.ClassName~='TextBox','Editable hex remains')end
 check(#actions==0,'Opening mixer submitted color')
 check(equip()==hex:upper(),'Opening mixer changed saved shade')
 draw(true,hex);check(equip()==hex:upper(),'Reopening mixer changed saved shade')
 local m=input(Enum.UserInputType.MouseButton1,35);frames.HUE.InputBegan:Fire(m)
 check(full(equip()),'Hue edit retained saturation or brightness')
 UIS.InputChanged:Fire(input(Enum.UserInputType.MouseMovement,60));check(equip()=='00FFFF','Mouse drag incorrect')
 check(frames.ColorSwatch.BackgroundColor3:ToHex():upper()=='00FFFF','Color swatch did not track hue drag')
 UIS.InputEnded:Fire(m);UIS.InputChanged:Fire(input(Enum.UserInputType.MouseMovement,80));check(equip()=='00FFFF','Mouse drag continued after release')
 local t=input(Enum.UserInputType.Touch,10);frames.HUE.InputBegan:Fire(t)
 check(equip()=='FF0000','Touch start incorrect')
 check(frames.ColorSwatch.BackgroundColor3:ToHex():upper()=='FF0000','Color swatch did not track touch start')
 frames.HUE.InputBegan:Fire(input(Enum.UserInputType.Touch,90));check(equip()=='FF0000','Second pointer hijacked drag')
 UIS.InputChanged:Fire(input(Enum.UserInputType.Touch,60));check(equip()=='FF0000','Unrelated touch hijacked drag')
 t.Position.X=60;UIS.InputChanged:Fire(t);check(equip()=='00FFFF','Touch drag incorrect')
 UIS.InputEnded:Fire(t);t.Position.X=80;UIS.InputChanged:Fire(t);check(equip()=='00FFFF','Touch continued after release')
 local x=input(Enum.UserInputType.MouseButton1,-90);frames.HUE.InputBegan:Fire(x);check(equip()=='FF0000','Lower hue clamp incorrect')
 UIS.InputChanged:Fire(input(Enum.UserInputType.MouseMovement,900));check(equip()=='FF0000','Upper hue clamp incorrect')
 local oldCount=#actions;local oldBar=frames.HUE;local staleEquip=buttons.EquipCustom.call
 Shop.Clear();staleEquip();check(#actions==oldCount,'Stale equip survived Clear')
 oldBar.InputBegan:Fire(input(Enum.UserInputType.MouseButton1,60));check(#actions==oldCount,'Stale input submitted color')
 for _,c in ipairs(oldBar.InputBegan.items)do check(not c.Connected,'Clear left bar connection')end
 for _,sig in ipairs({UIS.InputChanged,UIS.InputEnded,UIS.WindowFocusReleased})do for _,c in ipairs(sig.items)do check(not c.Connected,'Clear left global input connection')end end
 UIS.InputChanged:Fire(input(Enum.UserInputType.MouseMovement,60));check(equip()=='FF0000','Cleared mixer still handles drag')
end
draw(false,'123456');check(buttons.EquipCustom.Text=='PASS REQUIRED','Locked equip wording changed');buttons.EquipCustom.call();check(#actions==0,'Locked mixer submitted equip')
frames.HUE.InputBegan:Fire(input(Enum.UserInputType.Touch,60));check(frames.ColorSwatch.BackgroundColor3:ToHex():upper()=='00FFFF','Locked preview swatch did not update');buttons.EquipCustom.call();check(#actions==0,'Locked preview submitted equip')
draw(true,'123456');local stale=buttons.EquipCustom.call;local old=frames.HUE;local down=input(Enum.UserInputType.Touch,30);old.InputBegan:Fire(down)
draw(true,'654321');stale();down.Position.X=90;UIS.InputChanged:Fire(down);check(#actions==0 and equip()=='654321','Reopened mixer inherited stale drag')
draw(true,'123456');frames.HUE.InputBegan:Fire(input(Enum.UserInputType.Keyboard,60));check(equip()=='123456','Keyboard input edited hue')
if CONTROLLER_CHECKS then
 draw(true,'FF0000')
 local previous,nextHue=buttons.HuePrevious,buttons.HueNext
 check(previous and nextHue,'Hue has no controller-selectable step controls')
 local swatch=frames.ColorSwatch
 previous.call();check(swatch.BackgroundColor3:ToHex():upper()=='FF0040' and #actions==0,'Previous hue did not wrap locally')
 nextHue.call();check(swatch.BackgroundColor3:ToHex():upper()=='FF0000' and #actions==0,'Next hue did not wrap locally')
 nextHue.call();check(swatch.BackgroundColor3:ToHex():upper()=='FF4000' and #actions==0,'Next hue did not adjust the preview')
 check(equip()=='FF4000','Equip did not use the previewed hue')
 draw(false,'FF0000')
 buttons.HueNext.call();buttons.EquipCustom.call()
 check(frames.ColorSwatch.BackgroundColor3:ToHex():upper()=='FF4000' and #actions==0,'Locked preview stepped or equipped incorrectly')
 local staleHue=buttons.HueNext.call;local staleSwatch=frames.ColorSwatch;Shop.Clear();staleHue()
 check(staleSwatch.BackgroundColor3:ToHex():upper()=='FF4000','Cleared step control edited hue')
end
'''
server_setup=r'''
local ShopCatalog=Catalog;local entitled=false
local Entitlements={HasSpectrum=function()return entitled end}
local Config={Auras={Gold=true,Blue=true,Red=true}};local p={};local s={data={aura='Blue',customColor='123456',useCustomColor=true}};local states=0
local function state()states+=1 end
local function apply(verb,arg)
'''
beam_color=server[server.index('local function beamColor('):server.index('local function state(')]
server_tests=r'''
end
for _,arg in ipairs({'Blue','Red','Unknown','',{},42})do
 apply('SetAura',arg);check(s.data.aura=='Blue' and s.data.useCustomColor==true and states==0,'Forged free aura accepted')
end
apply('SetAura','Gold');check(s.data.aura=='Gold' and not s.data.useCustomColor and s.data.customColor=='123456' and states==1,'Yellow base changed legacy custom data')
for _,pass in ipairs({false,true})do
 entitled=pass
 for _,arg in ipairs({'abcdef','#123456','bad','12345G',{},123})do
  local old=s.data.customColor;local n=states;local hex=Catalog.Hex(arg);apply('SetCustomColor',arg)
  if pass and hex then check(s.data.customColor==hex and s.data.useCustomColor and states==n+1,'Valid entitled color rejected')
  else check(s.data.customColor==old and states==n,'Invalid or unentitled custom color accepted')end
 end
end
s.data.aura='Blue';s.data.customColor='123456';s.data.useCustomColor=true
entitled=true;check(beamColor(p,s):ToHex()=='123456','Custom beam shade changed')
entitled=false;check(beamColor(p,s)=='Gold','Non-entitled beam left yellow base')
entitled=true;s.data.useCustomColor=false;check(beamColor(p,s)=='Gold' and s.data.aura=='Blue','Yellow fallback or legacy profile preservation failed')
print('PASS '..checks..' actual mixer/server branch checks; synthetic input only')
'''
def run(code,expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',encoding='utf-8',delete=False)as f:f.write(code);path=Path(f.name)
 try:r=subprocess.run(['luau',str(path)],text=True,capture_output=True)
 finally:path.unlink()
 out=r.stdout+r.stderr
 if expected:assert r.returncode and expected in out,out;print('PASS negative control:',expected)
 else:assert r.returncode==0,out;print(out.strip())
controller='local CONTROLLER_CHECKS='+('false' if args.baseline else 'true')+'\n'
code=controller+setup+helpers+mixer+tests+server_setup+branches+server_tests.replace('s.data.aura=\'Blue\';s.data.customColor',beam_color+'s.data.aura=\'Blue\';s.data.customColor')
if args.baseline:run(code,'Extra color sliders remain')
else:
 run(code)
 if args.negative_controls:
  run(code.replace('revision==generation and data.spectrumPass then action:FireServer','revision==generation then action:FireServer'),'Locked mixer submitted equip')
  run(code.replace('hex and Entitlements.HasSpectrum(p)','hex'),'Invalid or unentitled custom color accepted')
  run(code.replace('arg=="Gold"','Config.Auras[arg]'),'Forged free aura accepted')
  run(code.replace('connection:Disconnect()','-- connection:Disconnect()\n'),'Clear left bar connection')
  run(code.replace('Color3.fromHSV(hue,1,1)','Color3.fromHSV(hue,.5,.5)'),'Hue edit retained saturation or brightness')
  run(code.replace('if revision==generation and data.spectrumPass then','if data.spectrumPass then'),'Stale equip survived Clear')
  run(code.replace('or dragInput then return end','then return end'),'Second pointer hijacked drag')
  run(code.replace('swatch.BackgroundColor3=color','-- swatch.BackgroundColor3=color\n'),'Color swatch did not track hue drag')
  run(code.replace('swatch.Interactable=false','swatch.Interactable=true'),'Passive color swatch captured input')
  run(code.replace('UDim2.fromOffset(48,186)','UDim2.fromOffset(16,186)'),'SelectedColor overlaps ColorSwatch')
  run(code.replace('setHue((hue+1/24)%1)','setHue(hue)'),'Next hue did not wrap locally')
  run(code.replace('if revision==generation then setHue((hue+1/24)%1) end','setHue((hue+1/24)%1)'),'Cleared step control edited hue')

# Isolated real Profiles module, fake atomic store only.
profile_preamble="\nlocal Healing=require('../src/ReplicatedStorage/Shared/Healing')\nlocal Combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')\nlocal Lease=require('../src/ReplicatedStorage/Shared/ProfileLease')\nlocal Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}\nlocal Color3={fromRGB=function(r,g,b)return {r,g,b}end}\nlocal Progression=(function()\n"
profile_after_progression="\nend)()\n-- MUTATION_INSERT\nlocal script={Parent={WaitForChild=function(_,name)return name end}}\nlocal config\nlocal require=function(name)\n if name=='Healing' then return Healing elseif name=='VoiceCombat' then return Combat elseif name=='Progression' then return Progression\n elseif name=='Config' then return config elseif name=='Lease' then return Lease end\n error('Unexpected dependency '..tostring(name))\nend\nlocal function loadConfig()\n"
profile_after_config="\nend\nconfig=loadConfig()\nlocal now,clock,guid=1000,100,0\nlocal os={time=function()return now end,clock=function()return clock end}\nlocal task={wait=function(t)now+=t;clock+=t end}\nlocal durable;local writes=0\nlocal store={UpdateAsync=function(_,key,transform)\n assert(key=='Player_7','Unexpected test key');writes+=1\n local result=transform(durable)\n if result~=nil then durable=result end\n return result\nend}\nlocal services={DataStoreService={GetDataStore=function(_,name)assert(name=='ScreamSimulator_v1','Wrong fake store');return store end},\n ReplicatedStorage={Shared={Config='Config',ProfileLease='Lease'}},RunService={IsStudio=function()return false end},\n HttpService={GenerateGUID=function()guid+=1;return 'retirement-'..guid end}}\nlocal game={JobId='retirement-fixture',GetService=function(_,name)return services[name]end}\nlocal warn=function()end\nlocal function loadProfiles()\n"
profile_checks=r"""
end
local P=loadProfiles();local count=0
local function ck(ok,msg)assert(ok,msg);count+=1 end
local function preserved(d)
 ck(d.aura=='Mint','Legacy aura discarded');ck(d.customColor=='123456' and d.useCustomColor==true,'Legacy custom shade discarded')
 ck(d.level==50 and d.xp==12 and d.coins==321 and d.sound=='TinyAah','Unrelated progression changed')
end
local seed={schemaVersion=4,level=50,xp=12,coins=321,sound='TinyAah',aura='Mint',customColor='123456',useCustomColor=true}
ck(config.Auras.Mint~=nil,'Legacy aura removed from catalog')
for i=1,4 do seed=P.Sanitize(seed);preserved(seed)end
durable=seed
local d,ok=P.Load(7);ck(ok,'Fake load failed');preserved(d)
ck(P.Save(7,d,false)==true,'Fake autosave failed');preserved(durable)
ck(P.Save(7,d,true)==true,'Fake release failed');preserved(durable)
local d2,ok2=P.Load(7);ck(ok2,'Fake rejoin failed');preserved(d2)
ck(P.Save(7,d2,true)==true,'Fake second release failed')
local restarted=loadProfiles();local d3,ok3=restarted.Load(7);ck(ok3,'Fake restart load failed');preserved(d3)
ck(restarted.Save(7,d3,true)==true,'Fake restart release failed')
print('PASS '..count..' actual Profiles legacy style checks with fake atomic persistence')
"""
if not args.baseline:
 profile_source=read('src/ServerScriptService/Profiles.luau')
 profile_code=profile_preamble+read('src/ReplicatedStorage/Shared/Progression.luau')+profile_after_progression+inline_compact_layout(read('src/ReplicatedStorage/Shared/Config.luau'),root)+profile_after_config+profile_source+profile_checks
 run(profile_code)
 if args.negative_controls:
  run(profile_code.replace('data.aura=raw.aura','data.aura="Gold"'),'Legacy aura discarded')
  run(profile_code.replace('data.customColor=raw.customColor:upper()','data.customColor="FFFFFF"'),'Legacy custom shade discarded')

if not args.baseline:
 client=read('src/StarterPlayer/StarterPlayerScripts/Client.client.luau')
 a=client.index(' elseif selected=="Style" then\n',client.index('render=function()'))
 style=client[client.index('\n',a)+1:client.index(' elseif selected=="Map" then',a)]
 stronger_gear=client[client.index('function academy.gearUpgrade('):client.index('local function toggleTab(')]
 style_setup=r"""
local title,subtitle={},{};local gold=accent;local infoTexts={};local narrow=false
local gui={AbsoluteSize={X=390}}
local card,frame,label,button=ui.card,ui.frame,ui.label,ui.button
local function info(text)table.insert(infoTexts,text)end
local ShopUI={ColorMixer=function(data,ui,action)end}
local academy={starterCoinAction=function()end,menuContentWidth=function()return gui.AbsoluteSize.X-64 end}
Config.Gear=require("../src/ReplicatedStorage/Shared/GearCatalog");Config.MegaphonePrice=100;Config.MicroSpeakerPrice=200;Config.MovementPassId=0
Config.VoiceCombat=require("../src/ReplicatedStorage/Shared/VoiceCombat")
local sustainedRules=require("../src/ReplicatedStorage/Shared/SustainedAttack")
local Preview=require("../src/StarterPlayer/StarterPlayerScripts/GearPreview")
academy.gearPreview=Preview.new(Config.VoiceCombat,sustainedRules)
"""+stronger_gear+r"""
local function renderStyle(data)
 buttons={};actions={};labels={};infoTexts={};academy.nextGearUpgrade=academy.gearUpgrade(data)
"""
 style_checks=r"""
end
for _,small in ipairs({false,true})do
 narrow=small
 for _,aura in ipairs({'Gold','Blue'})do
  for _,custom in ipairs({false,true})do
   local d={level=1,coins=0,aura=aura,useCustomColor=custom,customColor='123456'};renderStyle(d)
   local count=0;for _ in pairs(buttons)do count+=1 end
   check(count==#Config.Gear.Items+1 and buttons.BaseColor and buttons.Megaphone and buttons.MicroSpeaker,'Free palette cards remain')
   check(buttons.BaseColor.Text==((aura=='Gold' and not custom) and 'EQUIPPED' or 'USE YELLOW'),'Base selection status incorrect')
   check(d.aura==aura and d.customColor=='123456' and d.useCustomColor==custom,'Style render mutated saved selection')
   local legacy=false;for _,text in ipairs(infoTexts)do if string.find(text,'Your saved',1,true)then legacy=true end end
   check(legacy==(aura~='Gold' and not custom),'Legacy current selection notice incorrect')
   buttons.BaseColor.call();check(#actions==1 and actions[1][1]=='SetAura' and actions[1][2]=='Gold','Base card selects wrong aura')
  end
 end
end
local function preview(id)
 local result={}
 for _,l in ipairs(labels) do
  if l.Parent and l.Parent.Parent==buttons[id].Parent then table.insert(result,l.Text) end
 end
 return table.concat(result,'\n')
end
for _,width in ipairs({390,705,1280}) do
 academy.gearPreview=Preview.new(Config.VoiceCombat,sustainedRules)
 gui.AbsoluteSize.X=width;narrow=width<644
 renderStyle({level=1,coins=100,aura='Gold'})
 local first=preview('Megaphone')
 if not narrow then
  check(first:find('+6%',1,true) and first:find('BEAM POWER',1,true) and preview('MicroSpeaker'):find('+12%',1,true),'Bonus badge did not match item')
  check(buttons.Megaphone.Parent.height<=118,'First upgrade comparison clipped on iPhone 7')
 end
 local join=narrow and '\n' or ' · '
 check(first:find('50% DEMO',1,true) and first:find('+1 dmg / 4s',1,true)
  and first:find('NOW'..join..'50%\n10.9 DPS · 21.00 studs\nWITH'..join..'53%\n11.1 DPS · 21.54 studs',1,true),'Starter gear preview did not reflect actual range and damage')
 check(table.concat(infoTexts,'\n'):find('after your voice starts the attack',1,true),'Preview implies that gear can start the beam')
 check(not preview('MosaicMic'):find('DPS',1,true),'Locked gear previewed unreachable stats')
 renderStyle({level=1,coins=80,aura='Gold',megaphoneOwned=true,megaphoneEquipped=true})
 local nextItem=preview('MicroSpeaker')
 check(nextItem:find('NOW'..join..'53%\n11.1 DPS · 21.54 studs\nWITH'..join..'56%\n11.4 DPS · 22.08 studs',1,true)
  and not nextItem:find('10.9 DPS',1,true),'Upgrade did not compare equipped gear to the new item')
 local remove=preview('Megaphone')
 check(remove:find('NOW'..join..'53%\n11.1 DPS · 21.54 studs\nWITHOUT'..join..'50%\n10.9 DPS · 21.00 studs',1,true)
  and remove:find('-1 dmg / 4s',1,true),'Removal did not preview unmodified stats')
 renderStyle({level=15,coins=0,aura='Gold',gearOwned={MosaicMic=true},gearEquipped='MosaicMic',amplifierOwned=true})
 local weaker=preview('MicroSpeaker')
 check(weaker:find('NOW'..join..'59%\n15.7 DPS · 25.26 studs\nLOWER'..join..'56%\n15.3 DPS · 24.66 studs',1,true),'Weaker item hid a reduction')
 renderStyle({level=1,coins=100,aura='Gold'})
 local view=academy.gearPreview
 local old=buttons.Megaphone
 view:Step(.25,true,true,.943,.33)
 check(not preview('Megaphone'):find('100% CAP',1,true),'Rounded almost-capped voice granted full power')
 view:Step(.5,true,true,.944,.33)
 check(preview('Megaphone'):find('WITH'..join..'100% CAP',1,true),'Displayed voice percent hid a real gear cap')
 view:Step(.75,true,true,.999,.33)
 check(preview('Megaphone'):find('NOW'..join..'99%',1,true) and not preview('Megaphone'):find('AT CAP',1,true),'Rounded pre-gear voice consumed the remaining gain')
 view:Step(1,true,true,.95,.33)
 check(preview('Megaphone'):find('95% MIC',1,true) and preview('Megaphone'):find('WITH'..join..'100% CAP',1,true)
  and not preview('Megaphone'):find('AT CAP',1,true),'Partial cap misreported')
 view:Step(1.5,true,true,1,.33)
 check(preview('Megaphone'):find('AT CAP',1,true) and preview('Megaphone'):find('NOW'..join..'100% CAP',1,true),'Maximum voice promised extra power')
 view:Step(2,true,true,0,.33)
 check(preview('Megaphone'):find('100% LAST',1,true),'Quiet menu lost recent input')
 view:Step(12,true,true,0,.33)
 check(preview('Megaphone'):find('50% DEMO',1,true),'Old input failed to expire')
 view:Step(13,true,true,.7,.33);view:Step(13.01,true,false,.7,.33)
 check(preview('Megaphone'):find('50% DEMO',1,true) and old==buttons.Megaphone,'Mute leaked input or rebuilt controls')
 view:Step(13.5,false,true,0,.33)
 check(#view.rows==0,'Closed menu held destroyed cards')
 check(#actions==0,'Preview sent an action')
end
sustainedRules=nil
renderStyle({level=1,coins=0,aura='Gold'})
check(not preview('Megaphone'):find('DPS',1,true) and not table.concat(infoTexts,'\n'):find(' DPS',1,true),'Legacy gear advertised sustained DPS')
print('PASS '..checks..' actual Style renderer assertions; narrow/wide mocks only')
"""
 style_code=setup+style_setup+style+style_checks
 run(style_code)
 if args.negative_controls:
  run(style_code.replace('Config.Gear.PowerLabel(item)','"+6%"'),'Bonus badge did not match item')
  run(style_code.replace('wide and 64 or','wide and 96 or'),'First upgrade comparison clipped on iPhone 7')
  run(style_code.replace('1+item.bonus','1'),'Starter gear preview did not reflect actual range and damage')
  swapped=style_code.replace('stats=stats,result=result,estimate=estimate','stats=estimate,result=result,estimate=stats')
  run(swapped,'Starter gear preview did not reflect actual range and damage')
  run(style_code.replace('Config.Gear.Multiplier(data)','1'),'Upgrade did not compare equipped gear to the new item')
  run(style_code.replace('equipped and 1 or 1+item.bonus','1+item.bonus'),'Removal did not preview unmodified stats')
  run(style_code.replace('"LOWER"','"EQUIP"'),'Weaker item hid a reduction')
  run(style_code.replace('sustainedRules and not locked','sustainedRules'),'Locked gear previewed unreachable stats')
  run(style_code.replace('action:FireServer("SetAura","Gold")','action:FireServer("SetAura","Blue")'),'Base card selects wrong aura')
  run(style_code.replace('data.aura~="Gold" and not data.useCustomColor','false'),'Legacy current selection notice incorrect')
