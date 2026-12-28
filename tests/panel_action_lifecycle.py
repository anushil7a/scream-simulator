"""Actual panel registrations/wrappers + server quest/style helpers, mocked UI/session.
No native queued-event, remote transport, persistence or full dispatcher claim.
"""
from pathlib import Path
import argparse,re,subprocess,tempfile
R=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');a=p.parse_args()
path='src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
assert 'Config.Gear=require(script.Parent:WaitForChild("GearCatalog"))' in (R/'src/ReplicatedStorage/Shared/Config.luau').read_text().replace(' ',''), 'Fixture must use production catalog'
c=(R/path).read_text();server=(R/'src/ServerScriptService/Bootstrap.server.luau').read_text()
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local function fixture()
local function copy(t)if type(t)~='table'then return t end;local out={};for k,v in pairs(t)do out[k]=copy(v)end;return out end
local function node()return {Parent=true,Visible=true,GetChildren=function()return {}end,Destroy=function(self)self.Parent=nil end}end
local Color3={fromRGB=function()return {}end};local Vector2={new=function(x,y)return {X=x,Y=y}end,zero={X=0,Y=0}}
local UDim2={new=function()return {}end,fromOffset=function()return {}end,fromScale=function()return {}end}
local Enum={Font={GothamMedium=1,GothamBold=2,GothamBlack=3},TextXAlignment={Center=1},AutomaticSize={Y=1},PreferredInput={Touch={Name="Touch"},Gamepad={Name="Gamepad"},KeyboardAndMouse={Name="KeyboardAndMouse"}}};local TextService={GetTextSize=function()return {Y=30}end}
local buttons={};local function button(parent,name,text,size,pos,callback,color)local b=node();b.Text=text;b.callback=callback;b.color=color;buttons[name]=b;return b end
local function card()return node()end;local function label(_,text)local n=node();n.Text=text;return n end;local function frame()return node()end;local function info()end
local Config={Gear=require("../src/ReplicatedStorage/Shared/GearCatalog"),VoiceCombat=require("../src/ReplicatedStorage/Shared/VoiceCombat"),MaxLevel=100,MicroSpeakerPrice=200,MovementPassId=0,Auras={Gold={}},Progression={Challenges={}},Quests={}}
for _,id in ipairs({'garden','practice_beams'})do table.insert(Config.Quests,{id=id,name=id,description='Task',goal=3,event='PracticeBeam',xp=60,coins=25,menuAvailable=id=='practice_beams'})end
function Config.GetQuest(id)for _,q in ipairs(Config.Quests)do if q.id==id then return q end end end
local p={};local s={activeQuest='garden',questAttempt=1,data={coins=2000,xp=0,aura='Blue',useCustomColor=false,amplifierOwned=false,amplifierEquipped=false,availableQuests={garden=true},quests={garden={progress=1,claimed=false},practice_beams={progress=2,claimed=false}},achievements={}}}
local attrs={}
function p:GetAttribute(key)return attrs[key]end
function p:SetAttribute(key,value)attrs[key]=value end
local sessions={[p]=s};local Soccer={Cancel=function()end};local Commerce={Multiplier=function()return 1 end}
local function parts()return nil,nil end
local function state()end;local function coins(_,v)s.data.coins+=v;return v end;local function xp(_,v)s.data.xp+=v;return v end
local QuestLifecycle=require('../src/ReplicatedStorage/Shared/QuestLifecycle')
'''
ui=r'''
local sent={};local action={FireServer=function(_,verb,arg)table.insert(sent,{verb,arg});dispatch(verb,arg)end}
local clientDestroyed=false;local modal=node();modal.Visible=false;local gui={AbsoluteSize={X=720,Y=520}}
local content=node();content.CanvasPosition={X=0,Y=40};content.AbsoluteCanvasSize={Y=600};content.AbsoluteWindowSize={Y=200}
local GuiService={MenuIsOpen=false}
function content:FindFirstChild(name,recursive)
 local target=buttons[name]
 return recursive and target and target.inContent and target.Visible and target or nil
end
function content:GetChildren()
 local children={}
 for _,b in pairs(buttons)do if b.inContent then table.insert(children,b) end end
 return children
end
local createButton=button
button=function(parent,name,text,size,pos,callback,color)
 local b=createButton(parent,name,text,size,pos,callback,color)
 b.Name=name;b.Selectable=true;b.Interactable=true
 b.inContent=parent~=modal
 b.IsA=function(_,class)return class=="GuiButton" or class=="GuiObject" end
 function b:Destroy()
  if buttons[name]==self then buttons[name]=nil end
  self.Parent=nil
 end
 b.IsDescendantOf=function(_,ancestor)return ancestor==content and b.inContent end
 return b
end

-- Passive tab decoration is exercised by menu_icons.py; retain real tab callbacks here.
local academy={menuContentWidth=function()return 684 end,damageReadout={available=false},refreshTestLauncher=function()end,guideMenu=function()end,NavigationCatalog={Resolve=function()return nil end},tabIcons={},tabIcon=function()return {},{} end,gearUpgrade=function()return nil end}
local title,subtitle={},{};local selected='Quests';local render;local tabs={};local devPanel=node();local narrow=false
local conversationPanel=node();conversationPanel.Visible=false;local showConversation,closeConversation;local conversationName=node();local conversationList=node()
local muted,gold,panel,white={},{},{},{};local version=0;local data
local function snapshot()data=copy(s.data);data.activeQuest=s.activeQuest;data.questAttempt=s.activeQuest and s.questAttempt or nil;data.level=1;data.settings={volume=.5,reducedShake=false};version+=1 end
snapshot()
local function menuKey()return selected..version end
local ShopUI={Clear=function()end,ColorMixer=function(_,ui)ui.button({},'Forward','Forward',{}, {},function(...)return ... end)end}
local pending;local task={spawn=function(fn)pending=fn end};local Run={Heartbeat={Wait=function()end}}
local openMicSetup;local micSetupOpen=false;local micPanel={Visible=false}
local effects={retry=0,calibrate=0,cancel=0,disarm=0,sprint=0}
local function cancelCapture()effects.cancel+=1 end
local function setSprint()effects.sprint+=1 end
local mic={status="unavailable",eligible=false,checkPending=false,Check=function()effects.retry+=1 end,Calibrate=function()effects.calibrate+=1 end}
local sustainedControl={SetArmed=function()effects.disarm+=1 end};local sustainedRules=require("../src/ReplicatedStorage/Shared/SustainedAttack")
academy.gearPreview=require("../src/StarterPlayer/StarterPlayerScripts/GearPreview").new(Config.VoiceCombat,sustainedRules)
local UIS={TouchEnabled=false,PreferredInput=Enum.PreferredInput.KeyboardAndMouse};Config.DodgeCooldown=3;Config.SprintDuration=4;Config.SprintRecovery=3;Config.SprintRegenDelay=1
local attackAudio={level='NORMAL'};local gameplayAudio={enabled=true};local gameplayAudioSettings={Ready=function()return false end}
local buttonFeedback={menu={enabled=true,SetEnabled=function(self,on)self.enabled=on end,Clear=function()end}}
'''
def assemble(client,server):
 shop_lifecycle=client[client.index('local shopUsed=false'):client.index('ownClient(clearShop)')] if 'local shopUsed=false' in client else ''
 open_helper=client[client.index('openMicSetup=function()'):client.index('local talkTarget')] if 'openMicSetup=function()' in client else ''
 close=client[client.index('local renderedMenuKey,renderedTab'):client.index('button(modal,"Close","X"')]
 toggle=client[client.index('local function toggleTab('):client.index('\nlocal shop=button(top,')]
 reward=client[client.index('function academy.questReward('):client.index('function academy.starterCoinAction(')] if 'function academy.questReward(' in client else ''
 render=client[client.index('render=function()'):client.index('\nlocal conversationNPC,conversationUntil')]
 convdecl=client[client.index('local conversationNPC,conversationUntil'):].split('conversationPanel=frame',1)[0]
 orderconv=client[client.index('function conversationView.orderOptions()'):client.index('closeConversation=function()')] if 'function conversationView.orderOptions()' in client else ''
 closeconv=client[client.index('closeConversation=function()'):client.index('local function refreshConversation()')]
 show=client[client.index('showConversation=function(info)'):client.index('\nlocal function refreshQuestObjects()')]
 stop=server[server.index('local function stopQuest(p)'):server.index('local function protect(p,s)')]
 micro=server[server.index('local function gearAction(p,s,id,intent)'):server.index('local function vendorPurchase(p,s,arg)')]
 branches=server[server.index(' elseif verb=="SetAura" and'):server.index(' elseif verb=="SetSettings" and')]
 gear=server[server.index(' elseif verb=="Gear" then'):server.index(' elseif verb=="Megaphone" then')]
 dispatch='local function dispatch(verb,arg) if false then return'+gear+branches+' end end\n'
 return '\n'.join([setup,stop,micro,dispatch,ui,shop_lifecycle,close,toggle,reward,render,convdecl,orderconv,closeconv,show,open_helper])+r'''
local f={s=s,sent=sent,modal=modal,conversation=conversationPanel,effects=effects,attrs=attrs}
function f.open(tab)snapshot();toggleTab(tab)end
function f.tab(tab)tabs[tab].callback()end
function f.rerender()snapshot();render()end
function f.button(name)return buttons[name].callback end
function f.close()closeMenu()end
function f.selectSetting(name)
 academy.gamepad=true;GuiService.SelectedObject=buttons[name]
 return buttons[name]
end
function f.focus() return GuiService.SelectedObject end
function f.checkScroll()
 content.AbsolutePosition={Y=0};content.CanvasPosition={X=0,Y=0};content.AbsoluteWindowSize={Y=133}
 local o=f.focus();o.AbsolutePosition={Y=247};o.AbsoluteSize={Y=44}
 pending()
 return content.CanvasPosition.Y
end
function f.finishMicCheck() mic.checkPending=true end
function f.questRequest(verb,arg)dispatch(verb,arg)end
function f.accept(id)dispatch("AcceptQuest",{id=id,fromAttempt=s.activeQuest and s.questAttempt or nil})end
function f.gearRequest(arg)dispatch("Gear",arg)end
function f.destroy()clientDestroyed=true end
function f.dialogue(id,complete)
 snapshot();showConversation({npc={},name='NPC',line='Hello',hint='Hint',quests={{id=id,name=id,description='Task',complete=complete==true,claimed=false}}})
end
function f.npcAction()return buttons.Choice.callback end
function f.closeNpc()closeConversation()end
function f.vendor(coins)
 s.data.coins=coins;snapshot()
 showConversation({npc={GetAttribute=function()return "academy-vendor" end},name='Vendor',line='Hello',hint='Hint',products=Config.Gear.Products(data)})
 return buttons.VendorMegaphone,buttons.VendorMosaic
end
function f.wallet(coins,refresh)
 s.data.coins=coins;snapshot()
 if refresh then __VENDOR_STATE_REFRESH__ end
end
function f.selectVendor(b)GuiService.SelectedObject=b end
return f
end
'''
# Choice buttons share names, so capture by visible quest text in the raw mock.
# This observes actual registrations, not a recreated production callback.
setup=setup.replace('buttons[name]=b;return b','buttons[name]=b;if name=="Choice" and (text:find("Accept: ",1,true) or text:find("Restart: ",1,true) or text:find("Claim: ",1,true) or text:find("Switch to: ",1,true))then buttons.QuestChoice=b end;return b')
setup=setup.replace('buttons.QuestChoice=b end;return b','buttons.QuestChoice=b end;if name=="Choice" and text:find("Academy Megaphone",1,true)then buttons.VendorMegaphone=b elseif name=="Choice" and text:find("Mosaic Studio Mic",1,true)then buttons.VendorMosaic=b end;return b')
def tail(case):
 return r'''
local f=fixture();f.open('Quests');local old=f.button('ActiveQuestAction');f.close();f.s.activeQuest='practice_beams';old()
check(f.s.activeQuest=='practice_beams' and f.s.data.quests.practice_beams.progress==2,'Stale menu abandon erased newer attempt')
f=fixture();f.s.activeQuest=nil;f.dialogue('garden');old=f.npcAction();f.closeNpc();f.s.activeQuest='practice_beams';old()
check(f.s.activeQuest=='practice_beams' and f.s.data.quests.practice_beams.progress==2,'Stale NPC accept erased newer attempt')
''' if case=='baseline' else checks
checks=r'''
do
 local f=fixture();local offer,locked=f.vendor(80)
 check(offer.Text=='Academy Megaphone\n100 coins · Need 20 more' and not offer.Interactable and not offer.Selectable,
  'Vendor advertised an unaffordable purchase')
 offer.callback()
 check(f.conversation.Visible and #f.sent==0,'Unavailable vendor tap closed dialogue or sent a request')
 check(locked.Text=='Mosaic Studio Mic\nUnlocks at level 15' and not locked.Interactable,
  'Vendor did not explain the level lock')
 f.wallet(100,true)
 check(offer.Text=='Buy Academy Megaphone\n100 coins' and offer.Interactable and offer.Selectable,
  'Open vendor did not refresh after earning enough coins')
 f.selectVendor(offer);f.wallet(80,true)
 check(not offer.Interactable and f.focus()~=offer,'Unavailable vendor offer retained controller focus')
 f.wallet(100,true);f.wallet(80,false)
 offer.callback()
 check(f.conversation.Visible and #f.sent==0,'A stale affordable offer sent a rejected purchase')
 f.wallet(100,true);offer.callback();offer.callback()
 check(not f.conversation.Visible and #f.sent==2 and f.sent[1][1]=='VendorPurchase'
  and f.sent[1][2].npc=='academy-vendor' and f.sent[1][2].product=='Megaphone' and f.sent[2][1]=='EndConversation',
  'Affordable vendor action did not send one purchase before closing')
 f=fixture();offer=f.vendor(100);f.s.data.megaphoneOwned=true;f.wallet(100,true)
 check(offer.Text=='Academy Megaphone\nOwned · See Gear' and not offer.Interactable,
  'Open vendor did not reflect a confirmed ownership update')
end
for _,mode in ipairs({'hidden','close','reopen','replace','sameReplace','destroy'})do
 local f=fixture();f.open('Quests');local old=f.button('ActiveQuestAction');f.s.activeQuest='practice_beams'
 if mode=='hidden'then f.modal.Visible=false elseif mode=='close'then f.close()elseif mode=='reopen'then f.close();f.open('Quests')elseif mode=='replace' or mode=='sameReplace'then f.rerender()else f.destroy()end
 old();check(#f.sent==0 and f.s.activeQuest=='practice_beams' and f.s.data.quests.practice_beams.progress==2,'Menu stale abandon: '..mode)
end
for _,mode in ipairs({'hidden','close','reopen','replace','sameReplace','destroy'})do
 local f=fixture();f.s.activeQuest=nil;f.dialogue('garden');local old=f.npcAction();f.s.activeQuest='practice_beams'
 if mode=='hidden'then f.conversation.Visible=false elseif mode=='close'then f.closeNpc()elseif mode=='reopen'then f.closeNpc();f.dialogue('practice_beams')elseif mode=='replace'then f.dialogue('practice_beams')elseif mode=='sameReplace'then f.dialogue('garden')else f.destroy()end
 local before=#f.sent;old();check(#f.sent==before and f.s.activeQuest=='practice_beams' and f.s.data.quests.practice_beams.progress==2,'NPC stale accept: '..mode)
end
for _,name in ipairs({'MicroSpeaker','BaseColor'})do
 for _,mode in ipairs({'close','reopen','replace','destroy'})do
  local f=fixture();f.open('Quests');f.tab('Style');local old=f.button(name)
  if mode=='close'then f.close()elseif mode=='reopen'then f.close();f.open('Style')elseif mode=='replace' or mode=='sameReplace'then f.rerender()else f.destroy()end
  old();check(f.s.data.coins==2000 and not f.s.data.amplifierOwned and f.s.data.aura=='Blue','Stale Style changed economy/color: '..mode..name)
 end
end
for _,surface in ipairs({'menu','NPC'})do
 local f=fixture()
 local stale
 if surface=='menu' then f.open('Quests');stale=f.button('practice_beams')
 else f.dialogue('practice_beams');stale=f.npcAction() end
 f.accept("practice_beams");f.accept("garden");f.s.data.quests.garden.progress=2
 stale()
 check(f.s.activeQuest=='garden' and f.s.data.quests.garden.progress==2,'Stale visible Switch reset newer progress: '..surface)
end
do
 local f=fixture();f.s.activeQuest=nil;f.open('Quests');local accept=f.button('practice_beams')
 f.accept('garden');f.s.data.quests.garden.progress=1;accept()
 check(f.s.activeQuest=='garden' and f.s.data.quests.garden.progress==1,'Old menu with no active task reset a new quest')
 f.rerender();f.button('practice_beams')()
 check(f.s.activeQuest=='practice_beams' and f.s.data.quests.garden.progress==0,'Current Switch did not follow disclosed reset')
end
for _,replacement in ipairs({'practice_beams','garden'})do
 local f=fixture();f.open('Quests');local abandon=f.button('ActiveQuestAction')
 f.accept("practice_beams")
 if replacement=="garden" then f.accept("garden") end
 f.s.data.quests[replacement].progress=1
 local progress=f.s.data.quests[replacement].progress
 abandon()
 check(f.s.activeQuest==replacement and f.s.data.quests[replacement].progress==progress,'Stale visible Abandon cleared active attempt: '..replacement)
 f.rerender();f.button('ActiveQuestAction')()
 check(f.s.activeQuest==nil,'Current Abandon after state refresh was rejected: '..replacement)
end
for _,arg in ipairs({{}, {id='garden'}, {id='garden',attempt='1'}, {id='practice_beams',attempt=1}, 'garden'})do
 local f=fixture();f.questRequest('AbandonQuest',arg)
 check(f.s.activeQuest=='garden' and f.s.data.quests.garden.progress==1,'Malformed Abandon reset progress')
end
local f=fixture();f.open('Quests');f.button('ActiveQuestAction')();check(f.s.activeQuest==nil and f.s.data.quests.garden.progress==0,'Current abandon blocked')
f.rerender();f.button('practice_beams')();check(f.s.activeQuest=='practice_beams' and f.s.data.quests.practice_beams.progress==0,'Current accept blocked')
f.s.data.quests.practice_beams.progress=3;f.rerender();local claim=f.button('practice_beams');claim();claim();check(f.s.data.coins==2025 and f.s.data.xp==60 and f.s.data.quests.practice_beams.claimed,'Claim duplicate/authority changed')
f.tab('Style');f.button('MicroSpeaker')();check(f.s.data.coins==2025-require("../src/ReplicatedStorage/Shared/GearCatalog").Get("MicroSpeaker").price and f.s.data.amplifierOwned,'Current Style purchase blocked')
f.button('BaseColor')();check(f.s.data.aura=='Gold','Current legacy-color action blocked')

f=fixture();f.s.data.coins=130;f.open('Style')
local buy=f.button('Megaphone')
buy();buy()
check(f.s.data.coins==30 and f.s.data.megaphoneOwned and f.s.data.gearEquipped=='Megaphone','Repeated Buy & Equip removed the purchased gear')
f.rerender()
local unequip=f.button('Megaphone')
unequip();unequip()
check(f.s.data.coins==30 and f.s.data.gearEquipped==nil and not f.s.data.megaphoneEquipped,'Repeated Unequip reversed the gear selection')
f.gearRequest({id='Megaphone',intent='buy'})
check(f.s.data.gearEquipped==nil,'Old Buy equipped already owned gear')
f.rerender()
local equip=f.button('Megaphone')
equip();equip()
check(f.s.data.gearEquipped=='Megaphone' and f.s.data.megaphoneEquipped and f.s.data.coins==30,'Repeated Equip did not leave gear selected')
f.gearRequest({id='MicroSpeaker',intent='unequip'})
check(f.s.data.gearEquipped=='Megaphone','Unequip cleared a different equipped item')
f=fixture();f.s.data.coins=130
f.gearRequest({id='Megaphone',intent='unknown'})
check(f.s.data.coins==130 and not f.s.data.megaphoneOwned,'Malformed Gear request mutated ownership')
f.gearRequest({id='Megaphone',intent='equip'})
check(f.s.data.coins==130 and not f.s.data.megaphoneOwned,'Equip bought unowned gear')
f.gearRequest({id='MicroSpeaker',intent='buy'})
check(f.s.data.coins==130 and not f.s.data.amplifierOwned,'Unaffordable Buy charged or unlocked gear')
f.gearRequest('Megaphone');f.gearRequest('Megaphone')
check(f.s.data.coins==30 and f.s.data.megaphoneOwned and not f.s.data.gearEquipped,'Legacy Gear string lost toggle semantics')

f=fixture();f.dialogue('practice_beams');f.npcAction()();check(f.s.activeQuest=='practice_beams' and not f.conversation.Visible,'Current NPC accept blocked')
f.s.data.quests.practice_beams.progress=3;f.dialogue('practice_beams',true);local claim=f.npcAction();claim();claim();check(f.s.data.coins==2025 and f.s.data.xp==60,'NPC claim duplicate/authority changed')
f=fixture();f.s.activeQuest=nil;f.s.data.availableQuests.garden=false;f.dialogue('garden');f.npcAction()();check(f.s.activeQuest==nil and f.s.data.quests.garden.progress==1,'Server discovery gate changed')
f=fixture();local a,b=f.forwardNpc(23,'npc');check(a==23 and b=='npc','NPC callback arguments/return not forwarded');f.open('Style');local one,two=f.button('Forward')(17,'sentinel');check(one==17 and two=='sentinel','Menu callback arguments/return not forwarded')
for _,panel in ipairs({'menu','npc'})do
 f=fixture();f.s.data.quests.practice_beams.progress=3
 local old
 if panel=='menu'then f.open('Quests');old=f.button('practice_beams');f.close()else f.dialogue('practice_beams',true);old=f.npcAction();f.closeNpc()end
 old();check(f.s.data.coins==2000 and not f.s.data.quests.practice_beams.claimed,'Stale claim paid reward: '..panel)
end
f=fixture();f.dialogue('practice_beams',true);f.npcAction()();check(f.s.data.coins==2000 and not f.s.data.quests.practice_beams.claimed,'Incomplete server claim gate changed')
f=fixture();f.open('Quests');local accept=f.button('practice_beams');f.close();f.open('Quests');accept();check(f.s.activeQuest=='garden' and f.s.data.quests.garden.progress==1,'Old menu accept reset current attempt')
for _,mode in ipairs({'close','replace','destroy'})do
 f=fixture();f.open('Settings');local old=f.button('RetryVoiceAccess')
 if mode=='close'then f.close()elseif mode=='replace'then f.rerender()else f.destroy()end
 old();check(f.effects.retry==0,'Stale access retry reached controller: '..mode)
end
f=fixture();f.open('Settings');f.button('RetryVoiceAccess')();check(f.effects.retry==1 and f.modal.Visible,'Current access retry blocked')
f=fixture();f.open('Settings');local oldVolume=f.selectSetting('Volume');f.rerender()
check(f.focus()~=oldVolume and f.focus().Name=='Volume','Settings refresh discarded controller focus')
check(f.checkScroll()==159,'Settings refresh left selection offscreen')
f=fixture();f.open('Settings');f.selectSetting('RetryVoiceAccess');f.finishMicCheck();f.rerender()
check(f.focus().Name=='Settings','Removed setting did not fall back to its tab')
f=fixture();f.open('Settings');f.selectSetting('Volume');f.open('Style')
check(f.focus().Name=='Style','Settings focus leaked to another tab')
-- A music control only exists while the local world track is available.
f=fixture();f.open('Settings')
check(not f.selectSetting('WorldMusic'),'Music button shown before a track is ready')
f.attrs.WorldMusicReady=true;f.rerender()
local track=f.selectSetting('WorldMusic')
check(track and track.Text=='LOW','Ready track lost its default level')
track.callback()
check(track.Text=='NORMAL' and f.attrs.WorldMusicLevel=='NORMAL' and #f.sent==0,'Music setting did not stay local')
f.attrs.WorldMusicReady=nil;f.rerender();track.callback()
check(f.focus().Name=='Settings' and not f.selectSetting('WorldMusic'),'Retired music control kept focus')
check(f.attrs.WorldMusicLevel=='NORMAL' and #f.sent==0,'Retired music callback changed the mix')
print('PASS',n,'registered panel callbacks with actual quest/style server helpers; mocked GUI/session')
'''
def run(client,error=None,case=None,server=server):
 code=assemble(client,server).replace('return buttons.Choice.callback','return buttons.QuestChoice.callback')
 refresh=client[client.index(' if data.conversation then showConversation(data.conversation)'):client.index(' if modal.Visible then render() end\nend)',client.index(' if data.conversation then showConversation(data.conversation)'))] if ' if data.conversation then showConversation(data.conversation)' in client else ''
 code=code.replace('__VENDOR_STATE_REFRESH__',refresh)
 if not a.baseline:
  choice_start=client.index(' local function choice(text,callback)')
  choice_end=client.index('\n', client.index('\n end', choice_start)+1)
  choice=client[choice_start:choice_end]
  probe='function f.forwardNpc(...) local order=0;local revision=conversationRevision;conversationPanel.Visible=true;'+choice+' local b=choice("probe",function(...)return ... end);return b.callback(...) end\n'
  code=code.replace('return f\nend',probe+'return f\nend')
 code+=tail(case)
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.panel_',dir=R/'tests',encoding='utf-8',delete=False)as t:t.write(code);q=Path(t.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True,timeout=20)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS expected failure:',error)
 else:print(out,end='');assert r.returncode==0
if a.baseline:
 historical_server=subprocess.check_output(['git','show','edc9442:src/ServerScriptService/Bootstrap.server.luau'],cwd=R,text=True,encoding='utf-8')
 old_abandon=re.search(r' elseif verb=="AbandonQuest" then[^\n]*',historical_server).group(0)
 current_abandon=server[server.index(' elseif verb=="AbandonQuest" then'):server.index('\n elseif verb=="ClaimQuest" then')]
 def historical(client,error,case=None):
  run(client,error,case,server=server.replace(current_abandon,old_abandon))
 old=subprocess.check_output(['git','show','edc9442:'+path],cwd=R,text=True,encoding='utf-8');historical(old,'Stale menu abandon erased newer attempt','baseline')
 # Isolate the historical lifecycle regressions. edc9442 also predates the
 # current vendor affordability UI, which would mask the stale menu event.
 saved=checks
 checks=saved[saved.index("for _,mode in ipairs"):]
 historical(old,'Menu stale abandon: hidden')
 checks=checks[checks.index("for _,mode in ipairs",checks.index("for _,mode in ipairs")+1):];historical(old,'NPC stale accept: hidden')
 checks=saved[saved.index("for _,name in ipairs({'MicroSpeaker','BaseColor'})"):];historical(old,'Stale Style changed economy/color: closeMicroSpeaker')
 checks=checks.replace("{'MicroSpeaker','BaseColor'}","{'BaseColor','MicroSpeaker'}");historical(old,'Stale Style changed economy/color: closeBaseColor')
else:
 run(c)
 if a.negative_controls:
  switch_guard='if arg.fromAttempt~=(s.activeQuest and s.questAttempt or nil) then'
  assert server.count(switch_guard)==1
  run(c,'Stale visible Switch reset newer progress: menu',server=server.replace(switch_guard,'if false then'))
  attempt_guard='s.activeQuest~=arg.id or s.questAttempt~=arg.attempt'
  assert server.count(attempt_guard)==1
  run(c,'Stale visible Abandon cleared active attempt: garden',server=server.replace(attempt_guard,'s.activeQuest~=arg.id'))
  run(c,'Malformed Abandon reset progress',server=server.replace(attempt_guard,'s.questAttempt~=arg.attempt'))
  restore='GuiService.SelectedObject=replacement'
  assert c.count(restore)==1
  run(c.replace(restore,'GuiService.SelectedObject=tabs.Settings'),'Settings refresh discarded controller focus')
  reveal='if allowReading or selected=="Screams" or selected=="Quests" or (selected=="Map"'
  assert c.count(reveal)==1
  run(c.replace(reveal,reveal.replace('allowReading or ','')),'Settings refresh left selection offscreen')
  gear_intent='action:FireServer("Gear",{id=item.id,intent=canBuy and "buy" or equipped and "unequip" or "equip"})'
  assert c.count(gear_intent)==1
  run(c.replace(gear_intent,'action:FireServer("Gear",item.id)'),'Repeated Buy & Equip removed the purchased gear')
  run(c.replace('if not canBuy then conversationView.refreshProducts();return end','if false then return end'),
      'Unavailable vendor tap closed dialogue or sent a request')
  run(c.replace(' elseif conversationPanel.Visible then conversationView.refreshProducts() end',' end'),
      'Open vendor did not refresh after earning enough coins')
  run(c.replace('if not canBuy and GuiService.SelectedObject==control then GuiService.SelectedObject=conversationView.close end',''),
      'Unavailable vendor offer retained controller focus')
  for scope,word,error in [('modal','clientDestroyed or ','Menu stale abandon: destroy'),('modal','not modal.Visible or ','Menu stale abandon: hidden'),('modal',' or revision~=renderRevision','Menu stale abandon: reopen'),('conversation','clientDestroyed or ','NPC stale accept: destroy'),('conversation','not conversationPanel.Visible or ','NPC stale accept: hidden'),('conversation',' or revision~=conversationRevision','NPC stale accept: reopen')]:
   guard='if clientDestroyed or not '+('modal.Visible or revision~=renderRevision' if scope=='modal' else 'conversationPanel.Visible or revision~=conversationRevision')+' then return end'
   assert c.count(guard)==1;run(c.replace(guard,guard.replace(word,'')),error)
