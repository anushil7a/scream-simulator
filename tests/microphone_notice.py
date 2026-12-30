"""Actual microphone setup/settings text and render mechanics with synthetic text metrics.
No policy enforcement, microphone capture or native text-fit claim.
"""
from pathlib import Path
import argparse,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');args=p.parse_args()
name='src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
src=subprocess.check_output(['git','show','899b0b8:'+name],cwd=ROOT,text=True,encoding='utf-8') if args.baseline else (ROOT/name).read_text(encoding='utf-8')
setup_line='' # Mandatory setup panel retired; disclosure remains in Settings.
info_start=src.index('local function info(' if args.baseline else 'function academy.menuContentWidth(')
info_end='\nscript.Destroying:Connect(' if args.baseline else '\nownClient('
info=src[info_start:src.index(info_end,info_start)]
a=src.index('  title.Text="SETTINGS & CONTROLS"');b=src.index('\n end\n -- Restore only after AutomaticCanvasSize',a);settings=src[a:b]
a=src.index(' local key=menuKey()',src.index('render=function()'));b=src.index(' if selected=="Shop" then',a);prefix=src[a:b]
a=src.index(' -- Restore only after AutomaticCanvasSize')
b=src.index('\nacademy.menuTabs=',a) if '\nacademy.menuTabs=' in src else src.index('\nfor i,name in ipairs',a)
tail=src[a:b]
a=b+1;b=src.index('\nlocal conversationNPC',a);tabs_source=src[a:b]
setup=r'''
local checks=0;local function check(ok,msg)assert(ok,msg);checks+=1 end
local UDim2={new=function(xs,xo,ys,yo)return {X={Scale=xs or 0,Offset=xo or 0},Y={Scale=ys or 0,Offset=yo or 0}}end,fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}}end}
local Vector2={new=function(x,y)return {X=x,Y=y}end,zero={X=0,Y=0}}
local Color3={fromRGB=function(...)return {...}end};local Enum={Font={GothamMedium=1,GothamBlack=2,GothamBold=3},TextXAlignment={Right=1},PreferredInput={Touch="touch",Gamepad="gamepad",KeyboardAndMouse="keyboard"}}
local gui={AbsoluteSize={X=390,Y=600}};local micPanel={};local muted={};local gold={};local panel={}
local content={Size={X={Offset=-40}},children={},CanvasPosition={X=0,Y=0},AbsoluteCanvasSize={Y=1500},AbsoluteWindowSize={Y=400}}
function content:GetChildren()return self.children end
local cards,labels,buttons={}, {}, {};local destructions=0
local function card(height)
 local c={height=height,labels={}};function c:IsA(kind)return kind=='GuiObject'end;function c:Destroy()self.destroyed=true;destructions+=1 end
 table.insert(cards,c);table.insert(content.children,c);return c
end
local function label(parent,text,size,pos,font,color)
 local t={Text=text,Size=size,Position=pos};table.insert(labels,t);if parent.labels then table.insert(parent.labels,t)end;return t
end
local function button(parent,name,text,size,pos,callback)local b={Text=text,call=callback,parent=parent,size=size,pos=pos};buttons[name]=b;return b end
local measured={}
local TextService={GetTextSize=function(_,text,size,font,dimensions)
 local height=math.ceil(#text*7.5/math.max(1,dimensions.X))*18;measured[text]=height;return {Y=height}
end}
local sustainedControl;local sustainedRules={MaxDuration=4,Cooldown=5};local UIS={TouchEnabled=false,PreferredInput=Enum.PreferredInput.KeyboardAndMouse}
local Config={DodgeCooldown=3,SprintDuration=5,SprintRecovery=4,SprintRegenDelay=2}
local mic={status='unavailable',eligible=false,Check=function(self)self.count=(self.count or 0)+1 end};local modal={Visible=true}
local cancellations,sprints=0,0;local function cancelCapture()cancellations+=1 end;local function setSprint()sprints+=1 end
local action={FireServer=function()error('Rendering safety notice must not send a server action')end}
local data={settings={volume=.5,reducedShake=false}}
local attackAudio={level='NORMAL',SetLevel=function(self,v)self.level=v end}
local p={GetAttribute=function(_,key)return key=="WorldMusicReady" and true or nil end}
local gameplayAudio={enabled=true,SetEnabled=function(self,v)self.enabled=v end};local gameplayAudioSettings={Ready=function()return true end}
local platformReducedMotion=false
local function cueContext()end
local buttonFeedback={menu={enabled=true,SetEnabled=function(self,v)self.enabled=v end,Clear=function()end}}

-- Passive tab decoration is exercised by menu_icons.py; retain real tab callbacks here.
local academy={damageReadout={available=false},tabIcons={},tabIcon=function()return {},{} end}
local GuiService={MenuIsOpen=false};local title,subtitle={},{};local tabs={};local ShopUI={Clear=function()end};local mapDot
local selected='Settings';local renderedMenuKey,renderedTab;local renderRevision=0;local narrow;local render
local function toggleTab(name)selected=name;render()end -- Modal navigation is covered by shop_modal_lifecycle.py.
local function menuKey()return selected..':'..gui.AbsoluteSize.X..':'..tostring(sustainedControl)..':'..tostring(UIS.TouchEnabled)end
local pending={};local task={spawn=function(fn)table.insert(pending,fn)end,delay=function()end};local Run={Heartbeat={Wait=function()end}}
local function flush()for _,fn in ipairs(pending)do fn()end;pending={}end
local function setupNotice()
 labels={}
'''
after_setup=r'''
 return labels[1]
end
'''
close_helper=src[src.index('local function closeMenu()'):src.index('button(modal,"Close","X"')] if 'local function closeMenu()' in src else ''
open_helper=src[src.index('openMicSetup=function()'):src.index('local talkTarget')] if 'openMicSetup=function()' in src else ''
shop_helper=src[src.index('local shopUsed=false'):src.index('ownClient(clearShop)')] if 'local shopUsed=false' in src else ''
before_render='\n'+shop_helper+close_helper+'\nlocal openMicSetup;local micSetupOpen=false\n'+open_helper+'\nrender=function()\n'
after_prefix='\n if selected=="Settings" then\n'
after_settings='\n end\n'
checks=r'''
for _,automatic in ipairs({false,true})do
 sustainedControl=automatic and {SetArmed=function(self,v)self.armed=v end} or nil
 for _,width in ipairs({317,320,390,529,844,1280})do
  for _,touch in ipairs({false,true})do
   gui.AbsoluteSize.X=width;UIS.TouchEnabled=touch;UIS.PreferredInput=touch and Enum.PreferredInput.Touch or Enum.PreferredInput.KeyboardAndMouse;selected='Settings';renderedMenuKey=nil;cards={};content.children={};labels={};buttons={};modal.Visible=true
   render();flush()
   local safety,found
   for i,c in ipairs(cards)do if c.labels[1] and string.find(c.labels[1].Text,'VOICE SAFETY',1,true) then check(not safety,'Duplicate safety card');safety=c;found=i end end
   check(safety~=nil,'VoiceSafety card missing');check(found>1 and cards[found-1].labels[1].Text:find(automatic and 'Beams start OFF' or 'Hold',1,true),'Voice safety not directly after attack help')
   check(cards[1].Name=='AudioSettings' and cards[2].Name=='DisplaySettings','Controls hidden behind help')
   check(buttons.AttackAudio.parent==cards[1] and buttons.GameplayAudio.parent==cards[1] and buttons.Volume.parent==cards[1] and buttons.MenuClicks.parent==cards[1],'Audio controls split up')
   local cues,clicks=buttons.GameplayAudio,buttons.MenuClicks
   cues.call()
   check(cues.Text=="OFF" and clicks.Text=="MUTED" and buttonFeedback.menu.enabled,"Menu clicks looked active during game mute")
   clicks.call();cues.call()
   check(clicks.Text=="OFF" and not buttonFeedback.menu.enabled,"Game unmute reset click preference")
   clicks.call();cues.call();cues.call()
   check(clicks.Text=="ON" and buttonFeedback.menu.enabled,"Menu clicks did not recover with game sounds")
   for name,b in pairs(buttons) do check(b.size.Y.Offset>=44,'Undersized setting '..name) end
   local fx=buttons.ReducedFX
   check(fx.parent==cards[2] and fx.Text=='OFF','Display state incorrect')
   GuiService.MenuIsOpen=true;fx.call();GuiService.MenuIsOpen=false
   check(fx.Text=='OFF','Settings changed behind Roblox menu')
   local text=safety.labels[1].Text
   for _,phrase in ipairs({'VOICE SAFETY','Avoid profanity.','rating and settings','harassment, threats or hate speech','may restrict voice or your account','Roblox may record voice for moderation','volume, not words','Stopping attacks does not mute voice','Report Abuse'})do check(string.find(text,phrase,1,true)~=nil,'Safety notice missing required distinction: '..phrase)end
   check(not string.find(text,'automatically banned',1,true) and not string.find(text,'we record',1,true),'Safety notice invents enforcement or recording')
   for _,route in ipairs({'mic icon','Roblox menu','speaker icon','People','Block','flag','Report Abuse'})do
    check(text:find(route,1,true),'Missing native voice safety route: '..route)
   end
   check(safety.height>=measured[text]+24,'Safety card fails measured height growth')
   check(safety.labels[1].Size.Y.Scale==1 and safety.labels[1].Size.Y.Offset==-20,'Safety label no longer fills dynamic card')
   local navigation=touch and 'Tap MENU to open the tabs or X to close them.' or 'B: toggle menu'
   local navigationShown=false
   local headsetShown=false
   for _,item in ipairs(labels) do if item.Text:find("HEADSET SETUP",1,true) and item.Text:find("Join Voice",1,true) then headsetShown=true end end
   check(headsetShown,'Missing headset help for keyboard or touch')
   for _,item in ipairs(labels) do if string.find(item.Text,navigation,1,true) then navigationShown=true;break end end
   check(navigationShown,'Settings control help disagrees with the menu launcher')
   for _,id in ipairs({'RetryVoiceAccess','Volume','AttackAudio','GameplayAudio','ReducedFX'})do check(buttons[id]~=nil,'Existing settings control removed')end
   local old=#cards;render();flush();check(#cards==old,'Unchanged menu duplicated safety notice')
   content.CanvasPosition={X=0,Y=220};renderedMenuKey=nil;render();flush();check(content.CanvasPosition.Y==220,'Same-tab rebuild lost scroll')
   selected='Map';render();flush();selected='Settings';render();flush();check(content.CanvasPosition.Y==0,'New tab retained stale scroll')
   for _,id in ipairs({'hideQuestHUD','hideSafeStatus','hideHUDMap'})do
    local control=buttons[id]
    check(control and control.Text:match('ON$'),'HUD preference missing or defaults off: '..id)
    control.call();check(academy[id] and control.Text:match('OFF$'),'HUD preference did not toggle off: '..id)
    control.call();check(not academy[id] and control.Text:match('ON$'),'HUD preference did not restore: '..id)
   end
   local before=mic.count or 0;buttons.RetryVoiceAccess.call();check(mic.count==before+1 and modal.Visible,'Access retry callback changed')
  end
 end
end
for _,width in ipairs({390,1280,1920})do
 gui.AbsoluteSize.X=width;UIS.TouchEnabled=false;UIS.PreferredInput=Enum.PreferredInput.Gamepad
 selected='Settings';renderedMenuKey=nil;cards={};content.children={};labels={};buttons={};modal.Visible=true
 render();flush()
 local headset
 for _,c in ipairs(cards) do
  if c.labels[1] and c.labels[1].Text:find('HEADSET SETUP',1,true) then headset=c;break end
 end
 check(headset~=nil,'Controller headset guidance missing')
 check(headset.Selectable and headset.Name=='SettingsHelp5','Headset card unreachable by controller')
 local text=headset.labels[1].Text
 for _,phrase in ipairs({'age-checked 13+','supported region','in-experience Settings','turn on Voice Chat','Join Voice','Unmute in Roblox and on your headset','then turn Beams on'})do
  check(text:find(phrase,1,true)~=nil,'Headset guidance missing: '..phrase)
 end
 check(headset.height>=measured[text]+24,'Headset instructions exceed the card')
 local back=false
 for _,item in ipairs(labels) do if item.Text:find("B/Circle: back",1,true) then back=true end end
 check(back,'Controller help must distinguish back from close')
end
for _,input in ipairs({Enum.PreferredInput.KeyboardAndMouse,Enum.PreferredInput.Touch,Enum.PreferredInput.Gamepad}) do
 local opened=0
 academy.partyWorld=true;academy.partyInvites=2;academy.openParty=function()opened+=1 end
 UIS.PreferredInput=input;gui.AbsoluteSize.X=320
 selected='Settings';renderedMenuKey=nil;cards={};content.children={};buttons={};modal.Visible=true
 render();flush()
 check(cards[1].Name=='BossParty' and cards[1].labels[2].Text=='2 invites waiting','Boss party not first in Settings')
 check(buttons.OpenParty.Text==(input==Enum.PreferredInput.KeyboardAndMouse and 'OPEN [P]' or 'OPEN'),'Party shortcut mismatched input')
 check(buttons.OpenParty.size.Y.Offset>=44,'Party button below touch minimum')
 buttons.OpenParty.call();check(opened==1,'Party launcher did not invoke local handler')
 academy.partyWorld=false;renderedMenuKey=nil;cards={};content.children={};buttons={}
 render();flush();check(not buttons.OpenParty,'Hall exposed the party launcher')
end
-- The menu retains a larger requested scale across rotation. The hint
-- must tell the user when the viewport cannot fit that requested size.
academy.access={page="HUD",Pages=function()end,PadKeys=function()end,text="Largest"}
academy.uiScale=1.2;academy.fold={}
for _,input in ipairs({Enum.PreferredInput.KeyboardAndMouse,Enum.PreferredInput.Touch,Enum.PreferredInput.Gamepad}) do
 UIS.PreferredInput=input
 for _,ratio in {1,1.2} do
  academy.appliedMenuScale=ratio;platformReducedMotion=ratio==1
  renderedMenuKey=nil;cards={};content.children={};buttons={};labels={}
  render();flush()
  local compact,limited,motion
  for _,item in ipairs(labels) do
   if item.Text:find("This visit") and item.Text:find("health") then compact=item.Text end
   if item.Text:find("Screen fits 100%",1,true) then limited=true end
   if item.Text:find("Roblox already reduces motion",1,true) then motion=true end
  end
  check(buttons.PanelScale.Text=="120%" and (limited==true)==(ratio==1),"Requested menu size hid actual limit")
  check((motion==true)==(ratio==1),"Platform motion hint stale")
  check(compact and compact:find(input=="gamepad" and "Condense health" or input=="touch" and "Tap health" or "press H",1,true),"Wrong HUD shortcut")
 end
end
-- Input opens with the warning visible, with setup and safety details one tap away.
academy.access.page="Controls"
renderedMenuKey=nil;cards={};content.children={};buttons={};labels={}
render();flush()
local function checkHelp(expanded)
 local setup,safety,warning=false,false,false
 for _,item in ipairs(labels) do
  if item.Text:find("HEADSET SETUP",1,true) then setup=true end
  if item.Text:find("Report Abuse",1,true) then safety=true end
  if item.Text:find("Stopping attacks does not mute voice",1,true) and item.Text:find("may record voice",1,true) then warning=true end
 end
 check(buttons.InputHelp and buttons.InputHelp.size.Y.Offset>=44,"Missing touch-sized help toggle")
 check(warning and setup==expanded and safety==expanded,"Wrong Input safety disclosure")
end
checkHelp(false)
for _,expanded in ipairs({true,false}) do
 local toggle=buttons.InputHelp.call
 cards={};content.children={};buttons={};labels={}
 toggle();flush();checkHelp(expanded)
end
academy.holdAvailable=function()return true end
academy.access.Mode=function()end
for _,held in {false,true} do
 for _,mastery in {false,true} do
  sustainedControl.holdSelected=held;sustainedControl.voiceMastery=mastery
  renderedMenuKey=nil;cards={};content.children={};buttons={};labels={}
  render();flush()
  local msgs={}
  for _,item in ipairs(labels) do table.insert(msgs,item.Text) end
  local copy=table.concat(msgs," ")
  check((copy:find("Hold RB/R1",1,true)~=nil)==held and (copy:find("RB/R1 to toggle",1,true)~=nil)~=held,"Mixed Hold and Mic bindings")
  check(copy:find("4s max, 5s cooldown",1,true),"Missing attack limits")
  check((copy:find("level 50",1,true)~=nil)==(held and not mastery),"Wrong Hold unlock hint")
 end
end
academy.holdAvailable=nil;sustainedControl.holdSelected=false;sustainedControl.voiceMastery=false
academy.access.page='HUD'
renderedMenuKey=nil;cards={};content.children={};buttons={};labels={}
render();flush()
academy.access=nil;academy.fold=nil;platformReducedMotion=false
-- With the menu visible, the preserved tab callback selects Settings. Hidden callbacks are tested in shop_modal_lifecycle.py.
local shakeWrites,settle={},0
action.FireServer=function(_,verb,packet)
 check(verb=="SetSettings" and type(packet.reducedShake)=="boolean" and packet.volume==nil,"Unexpected effect command")
 table.insert(shakeWrites,packet.reducedShake)
end
task.delay=function() settle+=1 end
buttons.ReducedFX.call();buttons.ReducedFX.call()
check(shakeWrites[1]==true and shakeWrites[2]==false and buttons.ReducedFX.Text=="OFF","Rapid effects toggle dropped input")
check(settle==1 and data.settings.reducedShake==false,"Effects queue mutated the server snapshot or grew")
buttons={}
__TABS__
modal.Visible=true;selected='Map';buttons.Settings.call();flush();check(selected=='Settings','Settings tab cannot open notice')
check(destructions>0,'Rerender did not dispose old cards')
print('PASS '..checks..' actual microphone notice/settings/render assertions; mocked text metrics only')
'''
def assemble(setup_text=setup_line,settings_text=settings,info_text=info):return setup+setup_text+after_setup+info_text+before_render+prefix+after_prefix+settings_text+after_settings+tail+checks.replace('__TABS__',tabs_source)
code=assemble()
def run(code,expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=ROOT/'tests',encoding='utf-8',delete=False)as f:f.write(code);path=Path(f.name)
 try:r=subprocess.run(['luau',str(path)],text=True,capture_output=True)
 finally:path.unlink()
 out=r.stdout+r.stderr
 if expected:assert r.returncode and expected in out,out;print('PASS negative control:',expected)
 else:assert r.returncode==0,out;print(out.strip())
if args.baseline:run(code,'VoiceSafety card missing')
else:
 run(code)
 if args.negative_controls:
  run(assemble(settings_text=settings.replace('and "ON" or "MUTED"','and "ON" or "ON"')), 'Menu clicks looked active during game mute')
  cases=[(assemble(settings_text=settings.replace('c.Selectable=true','c.Selectable=false')),'Headset card unreachable by controller'),
         (assemble(settings_text=settings.replace('UDim2.fromOffset(chip,44)','UDim2.fromOffset(chip,38)')),'Undersized setting'),
         (assemble(settings_text=settings.replace('if GuiService.MenuIsOpen then return end','')),'Rendering safety notice must not send a server action'),
         (assemble(settings_text=settings.replace('VOICE SAFETY','OTHER NOTICE')),'VoiceSafety card missing'),(assemble(settings_text=settings.replace('Stopping attacks does not mute voice','Stopping attacks mutes voice')),'Safety notice missing required distinction: Stopping attacks does not mute voice'),(assemble(info_text=info.replace('math.max(height or 70,fit)','height or 70')),'Safety card fails measured height growth'),(assemble(settings_text=settings.replace('Tap MENU to open the tabs or X to close them.','SHOP opens and closes the menu.')),'Settings control help disagrees with the menu launcher')]
  cases.append((assemble(settings_text=settings.replace('age-checked 13+ Roblox account','Roblox account')),'Headset guidance missing: age-checked 13+'))
  for changed,message in cases:
   assert changed!=code,'Mutation missing: '+message
   run(changed,message)

if not args.baseline:
 content_line=next(line for line in src.splitlines() if line.startswith('local content=Instance.new("ScrollingFrame")'))
 assert 'content.AutomaticCanvasSize=Enum.AutomaticSize.Y' in content_line and 'content.CanvasSize=UDim2.new()' in content_line,'Settings no longer auto-scrolls'
 label_source=src[src.index('local function label('):src.index('local function button(')]
 assert 'l.TextWrapped=true' in label_source,'Setup label no longer wraps'
 assert 'No recordings are saved by this game' not in setup_line and 'This game saves no recordings' not in setup_line,'Unqualified recording guarantee returned'
 print('PASS 3 source contracts: wrapping, scrolling and no game-wide recording guarantee')
