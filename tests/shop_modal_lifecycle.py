"""Actual modal callbacks/render-cache gate and ShopUI with mock GUI/API; no native claims."""
from pathlib import Path
import argparse,ast,re,subprocess,tempfile
R=Path(__file__).resolve().parents[1];p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--deferred-baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');a=p.parse_args()
path='src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
client=subprocess.check_output(['git','show','0619103:'+path],cwd=R,text=True,encoding='utf-8') if a.baseline else (R/path).read_text()
if a.deferred_baseline:client=subprocess.check_output(['git','show','74c77638d3c859324d2a2213440b0899688551c1:'+path],cwd=R,text=True,encoding='utf-8')
shop=(R/'src/StarterPlayer/StarterPlayerScripts/ShopUI.luau').read_text();shop=shop[:shop.rindex('return Shop')]
def literal(name):
 tree=ast.parse((R/'tests/shop_price_requests.py').read_text(encoding='utf-8-sig'))
 return next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name)and t.id==name for t in n.targets))
setup=literal('setup')
setup=setup.replace('local services={',"local function signal()return {Connect=function(_,fn)local c={callback=fn,connected=true};function c:Disconnect()self.connected=false end;return c end}end\n local services={")
setup=setup.replace('UserInputService={}', 'UserInputService={InputChanged=signal(),InputEnded=signal()}')
setup=setup.replace('local Config={MovementPassId=104}',"local baseColor={ToHSV=function()return .5 end,ToHex=function()return 'FFFF00'end};local Config={MovementPassId=104,MaxLevel=100,Auras={Gold=baseColor}}")
setup=setup.replace('fromHSV=function()return {}end','fromHSV=function()return baseColor end').replace('fromRGB=function()return {}end','fromRGB=function()return baseColor end')
setup=setup.replace('local UDim2=', 'local Vector2={new=function(x,y)return {X=x,Y=y}end,zero={X=0,Y=0}};local UDim2=')
setup=setup.replace('ui.frame=function()return {}end','ui.frame=function()return {InputBegan=signal()}end')
# Actual callbacks are extracted by their source boundaries, not rewritten test behavior.
def callbacks(c):
 x=re.search(r'button\(modal,"Close","X".*?function\(\)(.*?)end\)',c).group(1)
 toggle=c[c.index('local function toggleTab('):c.index('\nlocal shop=button(top,')]
 dev=re.search(r'local testButton=button.*?function\(\)(.*?)end\);testButton',c).group(1)
 recal='' # Calibration panel and its close route were intentionally retired.
 convo=c[c.index('showConversation=function(info)'):].splitlines()[1]
 state=(c[c.index('local renderedMenuKey,renderedTab'):c.index('button(modal,"Close","X"')] if 'local function closeMenu()' in c else c[c.index('local renderedMenuKey,renderedTab'):c.index('local function menuKey()')])
 if 'local function ownClient(' in c: state+=re.search(r'ownClient\(function\(\) modal.Visible=false[^\n]*',c).group(0)+'\n'
 elif 'local function closeMenu()' in c: state+=re.search(r'script.Destroying:Connect\(function\(\)[^\n]*gui:Destroy\(\) end\)',c).group(0)+'\n'
 key=c[c.index('local function menuKey()'):c.index('render=function()')]
 head=c[c.index('render=function()'):];head=head[:head.index(' if selected=="Shop" then')]
 tail_start=next((line for line in (' -- Restore stable actions',' -- Settings and Store',' -- Settings button names') if line in c),' -- Restore only after AutomaticCanvasSize')
 tail=c[c.index(tail_start):registration_start(c)]
 return x,toggle,dev,recal,convo,state,key,head,tail

def registration_start(c):
 return c.index('\nacademy.menuTabs=') if '\nacademy.menuTabs=' in c else c.index('\nfor i,name in ipairs(')

def assemble(c):
 x,toggle,dev,recal,convo,state,key,head,tail=callbacks(c)
 open_helper=c[c.index('openMicSetup=function()'):c.index('local talkTarget')] if 'openMicSetup=function()' in c else ''
 tailSetup=literal('endsetup').split('return f\nend')[0]
 tailSetup=tailSetup.replace('records=prices','records=prices,connections=connections')
 context=r'''
local ShopUI=m.shop;local selected='Shop';local render;local closeMenu;local clientDestroyed=false;local clientConnections={};local button=ui.button
local modal={Visible=false};local gui={AbsoluteSize={X=720,Y=720},Destroy=function()f.destroyed=true end}
local p={GetAttribute=function(_,key)assert(key=="WorldMusicReady");return nil end}
-- These cases exercise the shop itself with no pass preview overlay.
function gui:FindFirstChild(name)assert(name=="PassPreview");return nil end
local GuiService={}
local buttonFeedback={play=function()end}
local textFocus;local UIS={PreferredInput={Name="KeyboardAndMouse"},InputBegan={},GetFocusedTextBox=function()return textFocus end}
local content={Size={X={Offset=-40}},CanvasPosition={X=0,Y=40},AbsoluteCanvasSize={Y=600},AbsoluteWindowSize={Y=200},GetChildren=function()return {}end}

-- Passive tab decoration is exercised by menu_icons.py; retain real tab callbacks here.
local academy={tabIcons={},tabIcon=function()return {},{} end,refreshTestLauncher=function()end,canShowTestLauncher=function()return not clientDestroyed and not modal.Visible end,gearUpgrade=function()return nil end}
academy.starterCoinAction=function()end
-- The deck has its own Lune coverage. Keep the real Home visibility and
-- teardown paths here, with a passive deck shell and no product requests.
academy.deck={root={Visible=false},first={},cards={},Progress=function()end}
academy.homeButton={}
local tabs={};local panel={};local title={};local subtitle={};local mapDot;local narrow=false
local devPanel={Visible=false};local data={level=1,xp=0,xpNext=100,savingAvailable=true,settings={},quests={},aura='Gold',shop={ready=true,inventory={},ends={},serverNow=100}}
local destroyed={};local script={Destroying={Connect=function(_,fn)table.insert(destroyed,fn);return {Disconnect=function()end}end}}
local Run={Heartbeat={Wait=function()coroutine.yield()end}}
local oldGet=game.GetService;function game:GetService(name)if name=='HttpService'then return {JSONEncode=function(_,fields)
 return tostring(fields.mastery)..':'..tostring(fields.canBuyMastery)..':'..tostring(fields.masteryLevel)
end}end;return oldGet(self,name)end
local function cancelCapture()end;local function setSprint()end;local mic={Calibrate=function()end};local sustainedControl=nil
local function closeConversation()end
local openMicSetup;local micSetupOpen=false;local micPanel={Visible=false}
'''
 initial=re.search(r'\blocal selected\s*=\s*"([^"]+)"',c).group(1)
 context=context.replace("local selected='Shop'",f"local selected={initial!r}")
 input_setup="local keyCallback;Enum.KeyCode={B='B'};local function connectClient(_,fn)keyCallback=fn end\n"
 if 'local function clearShop()' in c:
  owner=c[c.index('local clientConnections={}'):c.index('local function loadClientDependency(')]
  owner+='\n'+c[c.index('local shopUsed=false'):c.index('local ScreamEffects=')]
  owner+='\nownClient(function() gui:Destroy() end)\n'
 else:
  owner=re.search(r'script.Destroying:Connect\(function\(\) ShopUI.Clear\(\) end\)',c).group(0)+'\n'+c[c.index('script.Destroying:Connect(function()'):c.index('local originalTouchControls=')]
 renderbody=" if selected=='Shop' then ShopUI.Render(data,ui,action) elseif selected=='Style' then ShopUI.ColorMixer(data,ui,action) end\n"
 if 'local function clearShop()' in c:
  for verb in ('Render','ColorMixer'):
   line=next(line for line in c.splitlines() if 'ShopUI.'+verb+'(' in line)
   prefix=line.split('ShopUI.'+verb+'(')[0].strip()
   renderbody=renderbody.replace('ShopUI.'+verb+'(',prefix+'ShopUI.'+verb+'(')
 if 'local function jump(to' in c:
  jump=c[c.index('  local function jump(to'):c.index('  shopUsed=true;ShopUI.Render',c.index('  local function jump(to'))]
  renderbody=renderbody.replace("then shopUsed","then\n"+jump+"f.runJump=jump;shopUsed",1)
 finish=r'''
f.closeX=function() XCLOSE end
f.closeDev=function() DEVCLOSE end
f.closeRecalibrate=function() RECALCLOSE end
f.closeConversation=function() CONVOCLOSE end
f.keyB=function()keyCallback({KeyCode='B'},false)end
f.blockedKeys=function()keyCallback({KeyCode='B'},true);GuiService.MenuIsOpen=true;keyCallback({KeyCode='B'},false);GuiService.MenuIsOpen=false;textFocus={};keyCallback({KeyCode='B'},false);textFocus=nil end
f.toggle=toggle;f.tab=toggleTab;f.content=content;f.modal=modal
f.destroy=function()for _,fn in ipairs(destroyed)do fn()end end
f.activateTab=function(name)tabs[name].callback()end
f.selected=function()return selected end
f.home=function()
 return modal.Visible and selected=='Home' and academy.deck.root.Visible and not content.Visible and not academy.homeButton.Visible
end
f.ready=function(value)academy.starterGearReady=value end
f.card=function(name)
 check(f.home(),'Card launch requested outside Home')
 toggleTab(name,true)
end
f.redrawFocus=function(mode)
 local card={Name="RemovedAction",IsA=function()return true end,IsDescendantOf=function(_,ancestor)return ancestor==content end}
 function tabs.Settings:IsDescendantOf()return false end
 function card:Destroy()
  if GuiService.SelectedObject==self then GuiService.SelectedObject=tabs.Settings end
 end
 content.GetChildren=function()return {card}end
 content.FindFirstChild=function()return nil end
 academy.gamepad=mode~='mouse'
 GuiService.MenuIsOpen=mode=='system'
 GuiService.SelectedObject=mode=='other tab' and tabs.Settings or card
 renderedMenuKey=nil
 render()
 return GuiService.SelectedObject==tabs[selected]
end
f.redrawShopAction=function(mode)
 local buttons=mode=="unavailable boost" and f.buttons or f.links
 local name=mode=="unavailable boost" and "ActivateXP" or "BrowseTimedBoosts"
 local old
 for _,button in ipairs(buttons)do if button.Name==name then old=button end end
 assert(old)
 function old:IsA(name)return name=="GuiButton" or name=="GuiObject"end
 function old:IsDescendantOf(root)return root==content end
 function old:Destroy()if GuiService.SelectedObject==self then GuiService.SelectedObject=tabs.Settings end end
 local originalCount=#buttons
 content.GetChildren=function()return {old}end
 content.FindFirstChild=function(_,name,recursive)
  assert(recursive)
  if mode=="missing" then return nil end
  for i=originalCount+1,#buttons do
   local link=buttons[i]
   if link.Name==name then
    link.IsA=old.IsA;link.Visible=true
    if link.Interactable==nil then link.Interactable=mode~="disabled" end
    if link.Selectable==nil then link.Selectable=true end
    return link
   end
  end
 end
 if mode=="unavailable boost" then data.shop.ready=false end
 academy.gamepad=true;GuiService.MenuIsOpen=false;GuiService.SelectedObject=old
 renderedMenuKey=nil
 render()
 local focused=GuiService.SelectedObject
 if focused==tabs.Shop then return "tab" end
 if focused~=old and focused.Name==old.Name then
  focused.callback()
  return f.destination
 end
 return "other"
end
f.redrawGearAction=function(enabled)
 local function gearControl()
  return {Name="Megaphone",Visible=true,Selectable=true,Interactable=enabled,
   IsA=function(_,class)return class=="GuiObject" or class=="GuiButton" end,
   IsDescendantOf=function(_,root)return root==content end,
   Destroy=function()end}
 end
 local old,replacement=gearControl(),gearControl()
 content.GetChildren=function()return {old}end
 content.FindFirstChild=function(_,name,recursive)assert(recursive);return name==replacement.Name and replacement or nil end
 academy.gamepad=true;GuiService.MenuIsOpen=false;GuiService.SelectedObject=old
 renderedMenuKey=nil;render()
 if GuiService.SelectedObject==replacement then return "action" end
 if GuiService.SelectedObject==tabs.Style then return "tab" end
 return "other"
end
f.redrawAction=function(mode,actionName)
 local originalName=actionName or (mode=="claim" and "ActiveQuestAction" or "Guide_garden")
 local travel=actionName=="WorldTravel"
 local resized=mode=="resize"
 local old={Name=originalName,IsA=function(_,class)return class=="GuiObject" or class==(actionName=="BoostCoins" and "Frame" or "GuiButton") end,IsDescendantOf=function(_,root)return root==content end,Destroy=function()end}
 local replacement={Parent=content,Name=mode=="other quest" and "Guide_beach" or originalName,
  Visible=true,Selectable=true,Interactable=mode~="disabled",IsA=old.IsA,
  AbsolutePosition={Y=travel and 19 or mode=="same" and 60 or 107},AbsoluteSize={Y=44}}
 if mode=="quoted" then replacement.Selectable=false end
 local target=replacement
 if mode=="owned" then
  target.Name="MovementFeature"
  target.IsA=function(_,class)return class=="Frame"end
  replacement={Name=originalName,Selectable=false,Parent=target,IsA=old.IsA}
 end
 content.AbsolutePosition={Y=10}
 content.CanvasPosition=Vector2.new(0,travel and 0 or 400)
 content.AbsoluteWindowSize={Y=resized and 47 or 98}
 content.GetChildren=function()return {old}end
 content.FindFirstChild=function(_,name)return replacement.Name==name and replacement or nil end
 academy.gamepad=mode~="pointer"
 GuiService.MenuIsOpen=mode=="system"
 GuiService.SelectedObject=old
 if resized then
  gui.AbsoluteSize={X=415,Y=225}
 else
  renderedMenuKey=nil
 end
 render()
 if mode=="change focus" then GuiService.SelectedObject=tabs.Map end
 f.flushScroll()
 local focus=GuiService.SelectedObject
 return focus==target and "action" or focus==tabs[selected] and "tab" or focus==tabs.Map and "map" or "other",content.CanvasPosition.Y
end
f.startResize=function()
 gui.AbsoluteSize={X=416,Y=240}
 content.AbsoluteWindowSize={Y=62}
end
f.jumpBetweenSections=function(mode)
 local down,up
 for _,link in ipairs(f.links)do
  if link.Name=="BrowseTimedBoosts" then down=link end
  if link.Name=="BrowseSpectrumFeature" then up=link end
  link.Selectable=true;link.Interactable=true;link.Visible=true;link.AbsoluteSize={Y=44}
 end
 local spectrum={AbsolutePosition={Y=60},FindFirstChild=function(_,name)return name==down.Name and down or nil end}
 local boosts={AbsolutePosition={Y=475},FindFirstChild=function(_,name)return name==up.Name and up or nil end}
 content.AbsolutePosition={Y=100}
 content.FindFirstChild=function(_,name)if name=="BoostsSection" then return boosts elseif name=="SpectrumFeature" then return spectrum end end
 up.AbsolutePosition={Y=485}
 down.AbsolutePosition={Y=298}
 academy.gamepad=mode~="pointer"
 if mode=="disabled" then up.Interactable=false end
 GuiService.MenuIsOpen=mode=="system"
 local focused=mode=="unrelated" and tabs.Shop or down
 setmetatable(GuiService,{
  __index=function(_,name)if name=="SelectedObject" then return focused end end,
  __newindex=function(self,name,value)
   if name=="SelectedObject" then focused=value;content.CanvasPosition=Vector2.zero
   else rawset(self,name,value)end
  end,
 })
 ui.jump=assert(f.runJump)
 down.callback()
 local after=GuiService.SelectedObject
 local scroll=content.CanvasPosition.Y
 if mode=="gamepad" or mode=="short gamepad" then
  spectrum.AbsolutePosition.Y=content.AbsolutePosition.Y-scroll
  down.AbsolutePosition.Y=spectrum.AbsolutePosition.Y+(mode=="short gamepad" and 238 or 30)
  up.callback()
  return scroll,after==up,content.CanvasPosition.Y,GuiService.SelectedObject==down
 end
 return scroll,after==(mode=="unrelated" and tabs.Shop or down)
end
f.addSavedBoost=function()data.shop.inventory.xp=1 end
f.masteryKey=function(level,owns,canBuy)
 data.level=level;data.shop.voiceMasteryPass=owns;data.shop.canBuyVoiceMastery=canBuy
 return menuKey()
end
f.tick=function()ShopUI.Tick()end
f.flushScroll=function()for _,job in ipairs(f.jobs)do if #job.args==0 and coroutine.status(job.co)=='suspended'then assert(coroutine.resume(job.co))end end end
f.priceJobs=function()local out={};for _,job in ipairs(f.jobs)do if #job.args>0 then table.insert(out,job)end end;return out end
f.reply=function(index,result)local job=f.priceJobs()[index];assert(coroutine.resume(job.co,result));ShopUI.Tick()end
return f
end
'''.replace('XCLOSE',x).replace('DEVCLOSE',dev).replace('RECALCLOSE',recal).replace('CONVOCLOSE',convo)
 register=registration_start(c)
 return setup+shop+tailSetup+context+owner+'\n'+state+'\n'+open_helper+'\nmodal.Visible=true;(function() '+x+' end)();check(not modal.Visible,"Early X close failed")\n'+key+toggle+'\n'+head+renderbody+tail+'\n'+input_setup+c[c.index('connectClient(UIS.InputBegan,function(input,processed)'):c.index('connectClient(UIS.InputEnded,function(input)')]+'\n'+c[register:c.index('\nlocal conversationNPC',register)]+'\n'+finish
checks=r'''
do
 local f=fixture();f.tab("Shop")
 local locked=f.masteryKey(49,false,true)
 check(locked~=f.masteryKey(49,true,true),"Mastery purchase did not invalidate the shop")
 check(locked~=f.masteryKey(49,false,false),"Mastery eligibility did not invalidate the shop")
 check(locked~=f.masteryKey(50,false,true),"Level 50 did not invalidate the shop")
end
for _,route in ipairs({'closeX','toggle','keyB','sameTab','closeConversation','destroy'})do
 local f=fixture();f.tab('Shop');check(#f.stats().views==4,'Opening did not render Shop')
 f.blockedKeys();check(f.modal.Visible,'Processed/menu/typing B closed modal')
 local jobs=f.priceJobs();check(#jobs==4,'Opening price call count wrong')
 local oldY=f.content.CanvasPosition.Y
 if route=='sameTab'then f.tab('Shop')else f[route]()end
 check((route=='destroy' and f.destroyed or not f.modal.Visible) and #f.stats().views==0,'Close wiring retained views: '..route)
 f.content.CanvasPosition={X=0,Y=77};f.flushScroll();check(f.content.CanvasPosition.Y==77,'Pending scroll survived close: '..route)
 f.now=1;for i=1,4 do f.reply(i,'error')end
 f.now=30;for i=1,120 do f.tick()end;check(#f.priceJobs()==4,'Hidden modal retried price: '..route)
 if route~='destroy'then
  f.tab('Shop');check(f.modal.Visible and #f.stats().views==4,'Unchanged key reopen lost subscriptions: '..route)
  check(#f.priceJobs()==8,'Open modal did not recover retry: '..route)
  f.flushScroll();check(f.content.CanvasPosition.Y==77,'Same-tab reopen lost scroll: '..route)
 end
end
local blocked=fixture();blocked.tab('Shop');blocked.closeDev();check(blocked.modal.Visible and #blocked.stats().views==4,'Obscured Test Tools callback closed Shop');blocked.closeX();blocked.destroy()
local f=fixture();f.tab('Shop');f.closeX();f.now=1;for i=1,4 do f.reply(i,{IsForSale=true,PriceInRobux=20})end
check(#f.stats().views==0,'Late completion reinstated closed views')
f.tab('Shop');check(#f.priceJobs()==4 and #f.stats().views==4,'Fresh cache reopen lost price views')
f.activateTab('Style');local old={};for _,c in ipairs(f.stats().connections)do table.insert(old,c)end
check(#old==3,'Actual Style subscriptions missing')
f.closeX();for _,c in ipairs(old)do check(not c.connected,'Close retained Style connection')end
f.tab('Style');check(#f.stats().connections==3,'Unchanged Style reopen did not reconnect')
f.destroy();check(#f.stats().connections==0 and #f.stats().views==0,'Destroy retained subscriptions')
for _,result in ipairs({'error','success'})do
 local f=fixture();f.tab('Shop');f.closeX()
 for _,name in ipairs({'Shop','Screams','Quests','Style','Map','Settings'})do
  f.activateTab(name)
  check(#f.stats().views==0 and #f.stats().connections==0 and f.selected()=='Shop','Hidden tab callback rebuilt subscriptions or changed selection: '..name)
 end
 f.now=1;for i=1,4 do f.reply(i,result=='error' and 'error' or {IsForSale=true,PriceInRobux=20})end
 f.now=30
 for _,name in ipairs({'Shop','Screams','Quests','Style','Map','Settings'})do f.activateTab(name);f.tick()end
 check(#f.priceJobs()==4 and #f.stats().views==0,'Deferred hidden tabs retried completed prices')
 f.tab('Shop');check(#f.stats().views==4,'Deferred callback broke unchanged reopen')
 for _,name in ipairs({'Screams','Quests','Style','Map','Settings','Shop'})do
  f.activateTab(name);check(f.selected()==name and f.modal.Visible,'Visible tab switch failed: '..name)
  f.activateTab(name);check(f.selected()==name and not f.modal.Visible,'Visible selected tab did not close: '..name)
  local priorRequests=f.sent
  f.toggle();check(f.home(),'Menu did not reopen Home after '..name)
  check(#f.stats().views==0 and #f.stats().connections==0 and f.sent==priorRequests,'Home retained shop or gear work: '..name)
  f.card(name);check(f.selected()==name and f.modal.Visible,'Home card did not restore page: '..name)
 end
 check(#f.stats().views==4,'Visible Shop switch missing views')
 f.closeX();f.destroy();f.modal.Visible=true;f.activateTab('Style')
 check(#f.stats().connections==0 and f.selected()=='Shop','Destroyed tab callback rebuilt subscriptions')
end
local fresh=fixture();fresh.toggle()
check(fresh.home() and #fresh.priceJobs()==0 and fresh.sent==0,'Fresh menu did not open Home without a shop request')
local ready=fixture()
ready.tab("Shop");ready.closeX()
ready.ready(true);ready.toggle()
check(ready.modal.Visible and ready.selected()=="Style" and #ready.stats().connections==3 and #ready.stats().views==0 and ready.sent==1,
 "Gear Ready lost priority over Home or restored Store")
ready.closeX();ready.ready(false);ready.toggle();ready.flushScroll()
check(ready.home() and #ready.stats().connections==0 and ready.sent==1,"Expired Gear Ready kept the old page active")
ready.destroy()
fresh.card('Shop')
check(fresh.modal.Visible and fresh.sent==1 and #fresh.priceJobs()==4,'Moving to Shop missed its refresh')
fresh.activateTab('Shop')
check(not fresh.modal.Visible and fresh.sent==1 and #fresh.stats().views==0,'Tapping selected Shop failed to close and clear views')
fresh.toggle()
check(fresh.home() and fresh.sent==1 and #fresh.stats().views==0,'Menu reopened Store and issued a hidden refresh')
fresh.card('Shop')
check(fresh.modal.Visible and fresh.selected()=='Shop' and fresh.sent==2 and #fresh.stats().views==4,'Explicit Store entry lost refresh or views')
check(fresh.redrawFocus('gamepad'),'Redrawing a focused card jumped to a different tab')
check(not fresh.redrawFocus('other tab'),'Redraw stole intentional focus on another tab')
check(not fresh.redrawFocus('mouse'),'Redraw forced controller focus in mouse mode')
check(not fresh.redrawFocus('system'),'Redraw stole focus during a Roblox menu')
for _,mode in ipairs({"same","missing","disabled","unavailable boost"})do
 local store=fixture();store.addSavedBoost();store.tab("Shop")
 local focus=store.redrawShopAction(mode)
 if mode=="same" then check(focus=="BoostsSection","Store redraw lost the selected Boosts action")
 else check(focus=="tab","Store restored focus to a missing or disabled action: "..mode)end
end
do
 local gear=fixture();gear.tab("Style")
 check(gear.redrawGearAction(true)=="action","Gear purchase redraw lost the selected item")
 check(gear.redrawGearAction(false)=="tab","Gear redraw selected a disabled item")
end
for _,case in ipairs({
 {"same","action",400},{"reward inserted","action",444},{"claim","tab",400},
 {"other quest","tab",400},{"disabled","tab",400},{"pointer","other",400},
 {"system","other",400},{"change focus","map",400},
}) do
 local quest=fixture();quest.tab("Quests");quest.flushScroll()
 local focus,offset=quest.redrawAction(case[1])
 check(focus==case[2],"Quest guide focus: "..case[1].." -> "..focus)
 check(offset==case[3],"Quest guide scroll: "..case[1].." -> "..offset)
end
for _,case in ipairs({{"reward inserted","BoostCoins"},{"owned","BuyMovement"},{"quoted","BoostCoins"}})do
 local store=fixture();store.tab("Shop");store.flushScroll()
 local focus,y=store.redrawAction(case[1],case[2])
 check(focus=="action" and y==444,"Store redraw lost or clipped the reading focus: "..case[2].." "..case[1])
end
do
 local beams=fixture();beams.startResize();beams.tab("Screams");beams.flushScroll()
 local focus,offset=beams.redrawAction("resize","IyoPop")
 check(focus=="action" and offset==495,"Beam resize lost the visible sound action: "..focus.." / "..offset)
end
if HAS_TRAVEL then
 for _,tab in ipairs({"Quests","Map"})do
  for _,mode in ipairs({"same","disabled","pointer","system"})do
   local menu=fixture();menu.tab(tab);menu.flushScroll()
   local focus,offset=menu.redrawAction(mode,"WorldTravel")
   local expected=mode=="same" and "action" or mode=="disabled" and "tab" or "other"
   check(focus==expected,"World travel focus: "..tab.." / "..mode.." -> "..focus)
   check(offset==0,"World travel perturbed visible scroll: "..tab.." / "..mode)
  end
 end
 local map=fixture();map.startResize();map.tab("Map");map.flushScroll()
 local focus,offset=map.redrawAction("resize","WorldTravel")
 check(focus=="action","Nexus Map resize lost travel focus")
 check(offset==7,"Nexus Map resize clipped the focused travel button")
 map=fixture();map.startResize();map.tab("Map");map.flushScroll()
 focus,offset=map.redrawAction("resize","GuidePlace_training")
 check(focus=="action" and offset==400,"Nexus Map resize changed ordinary map scroll")
end
for _,mode in ipairs({"gamepad","short gamepad","pointer","disabled","unrelated","system"})do
 local store=fixture();store.tab("Shop")
 local scroll,focus,returnScroll,returnFocus=store.jumpBetweenSections(mode)
 if mode=="gamepad" or mode=="short gamepad" then
  check(focus,"Boosts shortcut left focus in the offscreen source section")
  check(scroll==400,"Boosts shortcut lost the clamped scroll: "..mode)
  check(returnFocus,"Passes shortcut left focus in the boosts section")
  check(returnScroll==(mode=="short gamepad" and 82 or 0),"Passes shortcut did not scroll the focused action into view")
 else
  check(focus,"Boosts shortcut stole unrelated or unavailable selection: "..mode)
  check(scroll==400,"Boosts shortcut lost the clamped scroll: "..mode)
 end
end
print('PASS',n,'actual modal callback/cache + Shop price/style lifecycle assertions; mocked UI/API')
'''
def run(c,error=None):
 has_travel='true' if 'function academy.worldTravelButton(' in c else 'false'
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',encoding='utf-8',delete=False)as t:t.write(assemble(c)+checks.replace('HAS_TRAVEL',has_travel));q=Path(t.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS expected failure:',error)
 else:print(out,end='');assert r.returncode==0
if a.deferred_baseline:run(client,'Hidden tab callback rebuilt subscriptions or changed selection: Shop')
elif a.baseline:run(client,'Close wiring retained views: closeX')
else:
 assert client.index('local function closeMenu()')<client.index('button(modal,"Close","X"'), 'Close registered before helper initialization'
 run(client)
 if a.negative_controls:
  callback_guard='if clientDestroyed or not modal.Visible then return end\n  toggleTab(name)'
  mutants=[(callback_guard, 'toggleTab(name)', 'Hidden tab callback rebuilt subscriptions or changed selection: Shop'),(callback_guard, 'if not modal.Visible then return end; toggleTab(name)', 'Destroyed tab callback rebuilt subscriptions'),('elseif k==Enum.KeyCode.B then buttonFeedback.play();toggle()','elseif k==Enum.KeyCode.B then do end','Close wiring retained views: keyB'),(next(line for line in client.splitlines() if line.startswith('button(modal,"Close","X"')),next(line for line in client.splitlines() if line.startswith('button(modal,"Close","X"')).replace('closeMenu()','modal.Visible=false'),'Close wiring retained views: closeX'),('if modal.Visible then closeMenu()\n elseif academy.starterGearReady','if modal.Visible then modal.Visible=false\n elseif academy.starterGearReady','Close wiring retained views: toggle'),('if not opening then closeMenu();return end','if not opening then modal.Visible=false;return end','Close wiring retained views: sameTab'),('cancelCapture();closeMenu();if devPanel','cancelCapture();modal.Visible=false;if devPanel','Close wiring retained views: closeConversation'),('renderedMenuKey=nil;renderRevision+=1','renderRevision+=1','Unchanged key reopen lost subscriptions'),('renderedMenuKey=nil;renderRevision+=1','renderedMenuKey=nil','Pending scroll survived close'),('ownClient(function() modal.Visible=false;renderedMenuKey=nil;renderRevision+=1 end)','ownClient(function() modal.Visible=false;renderedMenuKey=nil end)','Pending scroll survived close: destroy'),
   ('else toggleTab("Home",true) end','else toggleTab(selected,true) end','Menu did not reopen Home after Screams'),
   ('elseif academy.starterGearReady then toggleTab("Style",true)','elseif academy.starterGearReady then toggleTab("Home",true)','Gear Ready lost priority over Home or restored Store'),
   (callback_guard, 'if clientDestroyed or not modal.Visible then return end; selected=name;render()', 'Visible selected tab did not close: Screams'),
   (callback_guard, 'if clientDestroyed or not modal.Visible then return end; if selected~=name then toggleTab(name) end','Visible selected tab did not close: Screams'),
   ('   GuiService.SelectedObject=academy.compactMenu and selected~="Rewards" and academy.homeButton or tabs[selected]\n','',
    'Redrawing a focused card jumped to a different tab'),
   ('or selected=="Map" or selected=="Style"','or selected=="Map"','Gear purchase redraw lost the selected item'),
   ('selected=="Settings" or selected=="Shop" or selected=="Map"','selected=="Settings" or selected=="Map"','Store redraw lost the selected Boosts action'),
   ('local allowReading=selected=="Settings" or selected=="Shop"', 'local allowReading=selected=="Settings"', 'Store redraw lost or clipped the reading focus'),
   ('replacement.Selectable=true','do end','Store redraw lost or clipped the reading focus: BoostCoins quoted'),
   ('replacement=replacement.Parent','do end','Store redraw lost or clipped the reading focus: BuyMovement'),
   (' or sameQuestGuide','', 'Quest guide focus: same -> tab'),
   ('(string.sub(focused.Name,1,6)=="Guide_" or focused.Name=="WorldTravel"\n    or focused.Name=="CreditHelp" or string.sub(focused.Name,-4)=="Duel")','true', 'Quest guide focus: claim -> action'),
   (' or focused.Name=="WorldTravel"','', 'World travel focus: Quests / same -> tab'),
   ('or selected=="Map" or selected=="Style"','or selected=="Style"','World travel focus: Map / same -> tab'),
   ('or selected=="Screams" or selected=="Quests" or (selected=="Map"', 'or selected=="Quests" or (selected=="Map"', 'Beam resize lost the visible sound action'),
   ('or (selected=="Map" and actionFocus=="WorldTravel")','', 'Nexus Map resize clipped the focused travel button'),
   ('y=math.clamp(y,math.min(top,bottom-content.AbsoluteWindowSize.Y),top)','do end','Quest guide scroll: reward inserted -> 400'),
   ('GuiService.SelectedObject==actionToReveal and academy.gamepad','academy.gamepad','Quest guide scroll: change focus -> 444'),
   ('GuiService.SelectedObject=destination','do end','Boosts shortcut left focus in the offscreen source section'),
   ('candidate.Selectable and candidate.Interactable','candidate.Selectable','Boosts shortcut stole unrelated or unavailable selection: disabled'),
   ('if destination then GuiService.SelectedObject=destination end\n   content.CanvasPosition=scroll','content.CanvasPosition=scroll\n   if destination then GuiService.SelectedObject=destination end','Boosts shortcut lost the clamped scroll: gamepad'),
   ('offset=math.clamp(offset,minimum,top)','do end','Passes shortcut did not scroll the focused action into view'),
   ('replacement.Selectable and replacement.Interactable','replacement.Selectable','Store restored focus to a missing or disabled action: disabled'),
  ]
  for old,new,error in mutants:
   assert client.count(old)==(2 if old=="renderedMenuKey=nil;renderRevision+=1" else 1),old;run(client.replace(old,new,1),error)
