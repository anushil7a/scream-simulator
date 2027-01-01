"""Real NoticeView/Layout/Queue and Client notice block; synthetic text metrics and GUI."""
from pathlib import Path
import argparse,json,re,subprocess,tempfile
R=Path(__file__).resolve().parents[1];p=argparse.ArgumentParser();p.add_argument('--negative-controls',action='store_true');a=p.parse_args()
paths=['NoticeLayout','NoticeView','QuickSlots'];sources={n:(R/f'src/StarterPlayer/StarterPlayerScripts/{n}.luau').read_text(encoding='utf-8-sig') for n in paths}
client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text();city=(R/'src/StarterPlayer/StarterPlayerScripts/CityMap.luau').read_text();mini=city[city.index('function CityMap.MiniLayout('):city.index('function CityMap.MiniUpdate(')]
integration=client[client.index(' -- Pause queue time while covered,'):client.index(' beamScreenFeedback:Step(',client.index(' -- Pause queue time while covered,'))]
boost_start='do\n local pill=label(gui,"",UDim2.fromOffset('
assert boost_start in client, 'BoostPill constructor missing from the gameplay Client'
boost_begin=client.index(boost_start)
boost=client[boost_begin:client.index('\nend\n',boost_begin)+len('\nend\n')]
labels=client[client.index('local function label(parent,'):client.index('local buttonFeedback={}')]
boost_tracker=client[client.index('function academy.portraitRail('):client.index('academy.guideLayout=function(')]
gameplay_gate=next(line.strip().removeprefix('local ') for line in client.splitlines() if line.startswith(' local gameplayVisible='))
boss=(R/'src/ServerScriptService/BossService.luau').read_text()
boss_plate=re.search(r'board.Name="BossNameplate";board.Size=UDim2.fromOffset\((\d+),(\d+)\)',boss)
trainer_aim=client[client.index('function academy.shortAimInset('):client.index('function academy.updateAimedBossPlate(')]
badge_layout=client[client.index('function academy.layoutZone('):client.index('\nlocal tracked=',client.index('function academy.layoutZone('))]
assert 'local arenaActive,hallApron=academy.refreshZone()' in client[client.index('connectClient(Run.RenderStepped,function(dt)'):client.index(integration)]
travel_callback=client[client.index(' local function travelNotice()'):client.index(' connectClient(p:GetAttributeChangedSignal("TravelStatus")')]
texts=[]
for f in (R/'src').rglob('*.luau'):
 for t in re.findall(r'"([^"\n]+)"',f.read_text(encoding='utf-8-sig')):
  if len(t) in (93,85,142,114) and ('sav' in t.lower() or 'progress' in t.lower()) and t not in texts:texts.append(t)
profile=(R/'src/ServerScriptService/Profiles.luau').read_text()
recovery=re.search(r'local RECOVERY_NOTICE="([^"]+)"',profile).group(1)
for suffix in (' Another session owns this profile; progress here is temporary. Rejoin shortly.',' Saving is unavailable; progress here is temporary.'):
 assert suffix.strip() in profile
 texts.append(recovery+suffix)
assert [len(t)for t in texts]==[93,85,142,114]
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local now=0;local os={clock=function()return now end};local measured=0
local V={};V.__index=V;function V.__sub(a,b)return setmetatable({X=a.X-b.X,Y=a.Y-b.Y},V)end
function V.__add(a,b)return setmetatable({X=a.X+b.X,Y=a.Y+b.Y},V)end
function V.__mul(a,b)return setmetatable({X=a.X*b,Y=a.Y*b},V)end
local Vector2={new=function(x,y)return setmetatable({X=x,Y=y},V)end};Vector2.zero=Vector2.new(0,0)
local UDim={new=function(s,o)return {Scale=s or 0,Offset=o or 0}end}
local Color3={fromRGB=function(r,g,b)return {R=r,G=g,B=b}end}
local dimensions={__eq=function(a,b)
 return a.X.Scale==b.X.Scale and a.X.Offset==b.X.Offset and a.Y.Scale==b.Y.Scale and a.Y.Offset==b.Y.Offset
end}
local UDim2={new=function(xs,x,ys,y)return setmetatable({X={Scale=xs or 0,Offset=x or 0},Y={Scale=ys or 0,Offset=y or 0}},dimensions)end}
function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end
local ColorSequence,ColorSequenceKeypoint={new=function(v)return v end},{new=function(t,c)return {t,c} end}
local Enum={Font={GothamBlack=1},ScrollingDirection={Y=1},TextYAlignment={Top=1},ApplyStrokeMode={Border=1,Contextual=2}}
local function signal()local s={};function s:Connect(fn)local c={fn=fn,on=true};function c:Disconnect()self.on=false end;table.insert(self,c);return c end;function s:Fire()for _,c in ipairs(self)do if c.on then c.fn()end end end;return s end
local instances=0;local Instance={new=function(kind)instances+=1;local x={ClassName=kind,Visible=true,CanvasPosition=Vector2.zero,AbsolutePosition=Vector2.zero,AbsoluteSize=Vector2.zero,MouseEnter=signal(),MouseLeave=signal(),InputBegan=signal(),changed=signal()};function x:GetPropertyChangedSignal()return self.changed end;function x:Destroy()self.dead=true;self.Parent=nil end;return x end}
local TextService={GetTextSize=function(_,text,size,font,bounds)measured+=1;return {Y=math.ceil(#text*size*.55/bounds.X)*18}end}
local game={GetService=function()return TextService end};local script={Parent={NoticeLayout='layout'}}
local function loadLayout()
'''
checks=r'''
local Queue=require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')
local function make()
 local text=Instance.new('TextLabel');text.Text='';text.Font='Gotham';local v=View.new({},text);return v
end
do
 local styled=make()
 check(styled.corner.ClassName=='UICorner' and styled.corner.Name=='NoticeCorner' and styled.corner.Parent==styled.root and styled.corner.CornerRadius.Scale==0 and styled.corner.CornerRadius.Offset==6,'NoticeCorner missing 6px radius')
 check(styled.stroke.ClassName=='UIStroke' and styled.stroke.Name=='NoticeStroke' and styled.stroke.Parent==styled.root and styled.stroke.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and styled.stroke.Thickness==1,'NoticeStroke not border-scoped')
 check(styled.stroke.Transparency==.55 and styled.stroke.Color.R==235 and styled.stroke.Color.G==190 and styled.stroke.Color.B==105,'NoticeStroke transparency or gold color wrong')
 check(styled.hint.BorderSizePixel==0 and styled.hint.BackgroundColor3.R==48 and styled.hint.BackgroundColor3.G==42 and styled.hint.BackgroundColor3.B==28 and styled.hint.BackgroundTransparency==.15,'Scroll hint background treatment missing')
 check(styled.hint.TextColor3 and styled.hint.TextColor3.R==255 and styled.hint.TextColor3.G==214 and styled.hint.TextColor3.B==128,'Scroll hint lost accent color')
 check(styled.hintCorner.ClassName=='UICorner' and styled.hintCorner.Name=='NoticeScrollHintCorner' and styled.hintCorner.Parent==styled.hint and styled.hintCorner.CornerRadius.Offset==4,'Scroll hint corner missing')
 check(styled.hintStroke.ClassName=='UIStroke' and styled.hintStroke.Name=='NoticeScrollHintStroke' and styled.hintStroke.Parent==styled.hint and styled.hintStroke.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and styled.hintStroke.Thickness==1 and styled.hintStroke.Transparency==.65,'Scroll hint stroke wrong')
 styled:Destroy()
end
do
 local controller=make()
 local message=string.rep("Read this important notice. ",8)
 local layout={available=true,x=0,y=0,width=154,height=48}
 local entry={}
 now=1
 controller:Update(message,layout,true,now,14,entry,true)
 check(controller.hint.Text=='RT / R2: scroll','Overflow did not explain its controller action')
 check(type(controller.PageDown)=='function','Controller cannot page the notice')
 check(not controller:CanAdvance(),'Controller overflow expired before paging')
 controller.scroll.MouseEnter:Fire()
 local position=0
 for _=1,40 do
  local advanced=controller:PageDown(now)
  local y=controller.scroll.CanvasPosition.Y
  check(y>=position and y-position<=controller.visibleHeight-16,'Controller skipped unseen lines')
  if not advanced then break end
  check(y>position,'Controller consumed a page without moving')
  position=y
 end
 check(position==controller.contentHeight-controller.visibleHeight,'Controller cannot reach the bottom')
 controller:Update(message,layout,true,now,14,entry,true)
 check(not controller:CanAdvance(),'Scrolling charges dwell')
 now=3
 controller:Update(message,layout,true,now,14,entry,true)
 check(controller:CanAdvance() and not controller:PageDown(now),'Controller cannot finish reading the bottom')
 controller:Update(message,layout,true,now,14,{},true)
 check(controller.scroll.CanvasPosition.Y==0 and not controller:CanAdvance(),'Same-text replacement keeps stale exposure')
 controller:Update(message,layout,false,now,14,entry,true)
 check(not controller:PageDown(now),'Controller scrolled a hidden notice')
 controller:Update(message,layout,true,now,14,entry,false)
 check(controller.hint.Text=='Scroll for full notice' and not controller:PageDown(now),'Pointer mode retained the controller action')
 controller:Destroy()
end
local CityMap={aspectRatio=1.2}
MINI
local samples=SAMPLES
do
 local pos,size=Vector2.new(14,64),Vector2.new(242,94)
 local status={x=14,y=64,width=242,height=94}
 local w,h=666,316
 local map=CityMap.MiniLayout(Vector2.new(w,h),true,true)
 local beside=Layout.Get(w,h,true,map,true,false,pos,size)
 check(beside.available and beside.x>=264 and not Layout.Overlaps(beside,status),'Landscape notice covers health and progress')
 local portrait=Layout.Get(390,844,true,{available=true,width=112},false,false,pos,size)
 check(portrait.available and portrait.y>=166 and not Layout.Overlaps(portrait,status),'Narrow tall notice cannot move below the status card')
 local questPortrait=Layout.Get(390,844,true,{available=true,width=112},false,false,pos,size,210)
 check(questPortrait.available and questPortrait.y>=218,'Notice below the status card hides the timed quest tracker')
 local small=Layout.Get(390,316,true,{available=true,width=112},false,false,pos,size)
 check(not small.available,'Short narrow notice should use the existing menu fallback')
end
for _,size in ipairs({{320,315},{640,360},{390,844},{1280,720}})do
 for _,dev in ipairs({false,true})do
  local w,h=size[1],size[2];local map=CityMap.MiniLayout(Vector2.new(w,h),true,dev);local l=Layout.Get(w,h,true,map,dev)
  check(l.available and l.height>=44 and l.width>=120,'Supported notice unavailable')
  local blockers={{x=14,y=14,width=w<380 and 176 or 229,height=44},{x=w-map.width-14,y=14,width=map.width,height=map.height},{x=w-274,y=h-195,width=108,height=44},{x=w-158,y=h-195,width=144,height=44},{x=w-178,y=h-143,width=164,height=44}}
  if dev then table.insert(blockers,{x=w-(w<432 and 100 or 126),y=14+map.height+8,width=w<432 and 86 or 112,height=44})end
  for _,b in ipairs(blockers)do check(not Layout.Overlaps(l,b),'Notice overlaps actionable target')end
  local withTalk=Layout.Get(w,h,true,map,dev,true)
  if withTalk.available then
   local talk={x=withTalk.moveTalk and withTalk.talkX or w/2-60,y=withTalk.moveTalk and withTalk.talkY or h-249,width=120,height=44}
   for _,b in ipairs(blockers)do check(not Layout.Overlaps(talk,b),'Moved TALK overlaps actionable target')end
   check(not Layout.Overlaps(talk,withTalk),'TALK overlaps notice')
   check(not withTalk.moveTalk or talk.y==14,'TALK moved into native thumbstick zone')
  else check(w==320 and h==315,'Unexpected nearby-NPC fallback')end
  for _,message in ipairs(samples)do
   local v=make();local entry={};now=1;v:Update(message,l,true,now,14,entry)
   check(v.text.Text==message and v.text.Size.Y.Offset+8==v.textHeight,'Full warning truncated')
   check(not v:CanAdvance(),'New message immediately charged dwell')
   check(v.scroll.Size.Y.Offset>=44,'Actual scrolling target below44px')
   check(v.hint.Active==false and v.hint.Selectable==false and v.hint.Interactable==false,'Cue intercepts scroll input')
   now=2;v:Update(message,l,true,now,14,entry)
   if v.overflow then
    check(not v:CanAdvance() and v.hint.Text=='Scroll for full notice','Unseen overflow expires')
    v.scroll.CanvasPosition=Vector2.new(0,v.contentHeight-v.visibleHeight);v.scroll.changed:Fire();v:Update(message,l,true,now,14,entry)
    check(not v:CanAdvance(),'Scrolling charges dwell')
    now=4;v:Update(message,l,true,now,14,entry);check(v:CanAdvance(),'Bottom exposure never enables dwell')
    check(v.text.Position.Y.Offset+v.text.Size.Y.Offset-v.scroll.CanvasPosition.Y<=v.visibleHeight,'Last text line remains under cue')
   else check(v:CanAdvance(),'Fitting notice never enables dwell')end
   local before=measured;for i=1,120 do v:Update(message,l,true,now,14,entry)end;check(measured==before,'Measured text every frame')
   v.scroll.MouseEnter:Fire();v:Update(message,l,true,now,14,entry);check(not v:CanAdvance(),'Hovered notice expires');v.scroll.MouseLeave:Fire();v:Update(message,l,true,now,14,entry)
   v:Update(message,l,false,now,14,entry);check(not v:CanAdvance() and not v.root.Visible,'Covered notice expires')
   v:Update(message,l,true,now,14,{});check(not v:CanAdvance() and v.scroll.CanvasPosition.Y==0,'Same-text replacement keeps stale exposure')
   local links=v.connections;v:Destroy();v:Destroy();check(v.root.dead and not v:CanAdvance(),'Destroyed view remains active');for _,c in ipairs(links)do check(not c.on,'View signal leaked')end
  end
 end
end
for _,size in ipairs({{320,280},{280,315},{640,168}})do
 local l=Layout.Get(size[1],size[2],true,{available=false},false);check(not l.available,'Tiny viewport claimed safe access')
 local v=make();v:Update(samples[1],l,true,1,14,{});check(not v:CanAdvance() and not v.root.Visible and v.text.Text==samples[1],'Tiny fallback lost notice or charged time');v:Destroy()
end
local compact=Layout.Get(320,315,true,{available=true,width=90},false)
local v=make();v:Update('Short',compact,true,1,14,{});check(v.panelHeight==44,'Short notice wastes max-height lane')
local identity={};v:Update('Larger native text bounds',compact,true,1,14,identity);local initial=v.textHeight
v.text.TextBounds=Vector2.new(180,300);v:Update('Larger native text bounds',compact,true,2,14,identity)
check(v.textHeight==308 and v.overflow and not v:CanAdvance(),'Larger actual TextBounds clipped or charged time');v:Destroy()
-- Enlarged rendered cue is content, not a fixed overlay. Actual engine metrics are mocked.
local v=make();local id={};local message=string.rep('Critical warning ',30)
v:Update(message,compact,true,1,14,id)
check(v.hint.Parent==v.scroll and v.hint.TextWrapped,'Cue remains outside scroll content')
check(v.hint.Size.Y.Offset>=18,'Cue measurement omitted')
v.scroll.CanvasPosition=Vector2.new(0,v.contentHeight-v.visibleHeight);v:Update(message,compact,true,2,14,id)
check(v:CanAdvance(),'Initial bottom never exposed')
v.hint.TextBounds=Vector2.new(100,80)
v:Update(message,compact,true,3,14,id)
check(v.measuredHintHeight==80 and v.hint.Size.Y.Offset==80,'Enlarged cue clipped')
check(v.text.Position.Y.Offset>=v.hint.Position.Y.Offset+v.hint.Size.Y.Offset,'Cue overlaps body')
v.text.TextBounds=Vector2.new(100,900);v:Update(message,compact,true,3.1,14,id)
check(v.text.Size.Y.Offset==900 and v.scroll.Size.Y.Offset>=44,'Enlarged body or scroll target clipped')
check(not v:CanAdvance() and not v.atBottom,'Remeasure kept stale bottom exposure')
v.scroll.CanvasPosition=Vector2.new(0,v.contentHeight-v.visibleHeight);v:Update(message,compact,true,4,14,id)
check(v:CanAdvance() and v.text.Position.Y.Offset+v.text.Size.Y.Offset-v.scroll.CanvasPosition.Y<=v.visibleHeight,'Enlarged last line inaccessible')
local calls=measured;v:Update(message,compact,true,5,14,id);check(measured==calls,'Enlarged metrics repeatedly measured')
local wider={x=14,y=66,width=300,height=80,available=true};v:Update(message,wider,true,6,14,id)
check(not v:CanAdvance() and v.hint.Size.X.Offset==284,'Resize did not remeasure cue')
v.hint.TextBounds=nil;v.text.TextBounds=nil;v:Update('Short',compact,true,7,14,{})
check(v.headerHeight==0 and not v.hint.Visible and v.text.Position.Y.Offset==4 and v.scroll.CanvasPosition.Y==0,'Replacement retained header offsets')
v:Destroy()
-- Execute the actual per-frame Client queue/layout block with real helper/queue.
local NoticeLayout=Layout;local noticeView=make();local notifications=Queue.new();local viewport=Vector2.new(320,315);local touch=true;local data={devAccess=true}
local modal={Visible=false};local title={Visible=true};local talkTarget
local academy
local selected='Shop';local function closeMenu()modal.Visible=false;academy.menuNoticeRequested=nil end;local function render()end
local controls={Position=UDim2.fromOffset(390,172)};local devPanel={Visible=false};local closeConversation;local shopRefreshes=0
local action={FireServer=function(_,verb)if verb=='ShopRefresh' then shopRefreshes+=1 end end}
local GuiService={MenuIsOpen=false}
academy={DailyRewards={Position=function()end},surface=function()end,compactObjective={},damageReadout={},gearUpgrade=function()return nil end,presentTalk=function()end} -- The extracted tab handler shares the Client UI namespace.
local renderedTab,renderedMenuKey
HALL_NOTICE_POLICY
local travelStatus,travelArrival,lastStatusUpdate
local p={GetAttribute=function(_,key)
 if key=="TravelStatus" then return travelStatus end
 assert(key=="TravelArrivalStatus");return travelArrival
end}
local function notify(text,urgent,key)notifications:Push(text,urgent,key)end
TRAVEL_NOTICE
TOGGLE
local top={};local dark,gold={},{};local function button(_,_,text,_,_,fn)return {Visible=true,callback=fn,Text=text}end
local storeSignal={}
local function frame(_,name)check(name=='StoreSignal','Unexpected store launcher decoration');return storeSignal end
MENU_BUTTON
QUEST_BUTTON
local shortcutWrites=0
local shortcutProperties={Text=questsToggle.Text,Visible=questsToggle.Visible}
questsToggle.Text=nil;questsToggle.Visible=nil
setmetatable(questsToggle,{
 __index=shortcutProperties,
 __newindex=function(self,key,value)
  if key=='Text' or key=='Visible' then
   shortcutWrites+=1;shortcutProperties[key]=value
  else rawset(self,key,value) end
 end,
})
PASS_BUTTON
check(storeSignal.Interactable==false and storeSignal.Active==false and storeSignal.Selectable==false,'Store signal intercepted activation')
local Config={Quests={{id='a',goal=3},{id='b',goal=2}}};data.quests={}
local gold,white={},{}
QUEST_LABEL
local function receiveQuests(quests)
 data.quests=quests
RECEIVER_COUNT
end
local gameplayVisible=true;local windowFocused=true;local gui={AbsolutePosition=Vector2.zero};local dt=.05;local arenaActive=false;local hallApron=false
local function rect(x,y,w,h)return {Visible=true,AbsolutePosition=Vector2.new(x,y),AbsoluteSize=Vector2.new(w,h),Position={}}end
academy.guidePanel=rect(16,270,290,62);local meter=rect(490,612,300,96)
local talkButton=rect(100,66,120,44);local hud=rect(14,118,240,88);local tracked=rect(16,214,290,50);local zone=rect(40,12,240,28);local saveNotice=rect(35,40,250,28)
local residentTalkTarget={GetAttribute=function()return nil end}
local hitText={Visible=false};local aimInfo={Visible=false}
local aimVisible=false
local alive,screenAttack,platformReducedMotion=true,nil,false
TRAINER_AIM
local trainerTalkTarget={GetAttribute=function(_,name)if name=="TrainingTier" then return "rookie" end end}
do
 -- Roblox computes the pill's absolute rectangle from its authored UDim2.
 local noticeInstance=Instance
 local Instance={new=function(class)
  local item=noticeInstance.new(class)
  item.AbsolutePosition=nil;item.AbsoluteSize=nil
  function item:IsA(kind)return kind=="GuiObject" and self.ClassName=="TextLabel" end
  return setmetatable(item,{__index=function(self,key)
   local u=key=="AbsolutePosition" and self.Position or key=="AbsoluteSize" and self.Size
   if u then return Vector2.new(viewport.X*u.X.Scale+u.X.Offset,viewport.Y*u.Y.Scale+u.Y.Offset) end
  end})
 end}
 local Enum={Font={GothamMedium=1},TextXAlignment={Left=1,Center=2}}
 LABEL_HELPER
 BOOST_CONSTRUCTOR
end
function gui:GetChildren()return self.children or {} end
local function frame()
 local notice=notifications:Step(0,false)
 local shortLandscape=viewport.Y<300 and viewport.X>viewport.Y
 INTEGRATION
end
notifications:Push(samples[1],true,'save');local saved=notifications.active.remaining
for i=1,400 do now=i*.05;frame()end
check(notifications.active and notifications.active.remaining==saved,'Unseen Client overflow expired')
notifications:Push('More important temporary warning',true,'save');frame();check(noticeView.message=='More important temporary warning' and noticeView.scroll.CanvasPosition.Y==0,'Save replacement did not reset view')
notifications:Remove('save');frame();check(not noticeView.root.Visible and noticeView.message=='','Recovered save left stale scroll state')
notifications:Push('Short',false);now=50;frame();local old=notifications.active.remaining
windowFocused=false;for i=1,300 do now+=.05;frame()end;check(notifications.active.remaining==old,'Unfocused Client charged queue')
windowFocused=true;gameplayVisible=false;for i=1,300 do now+=.05;frame()end;check(notifications.active.remaining==old,'Covered Client charged queue')
gameplayVisible=true;for i=1,300 do now+=.05;frame()end;check(not notifications.active,'Readable Client notice never expires')
notifications:Push(string.rep('Long ordinary notice ',30),false);frame();local ordinary=notifications.active
notifications:Push(samples[1],true,'save');frame();check(notifications.active~=ordinary and noticeView.message==samples[1],'Urgent save did not preempt unread ordinary notice')
notifications:Remove('save');frame();check(notifications.active==ordinary and noticeView.message==ordinary.text and not noticeView:CanAdvance(),'Preempted message resumed with stale exposure')
notifications=Queue.new()
notifications:Push('Purchase unavailable. Nothing was charged.',true);modal.Visible=true;gameplayVisible=false;frame()
check(noticeView.root.Visible and noticeView.layout.y+noticeView.layout.height<=56 and not shop.Visible and not questsToggle.Visible,'Shop error hidden or covers modal navigation')
modal.Visible=false;gameplayVisible=true;frame();check(shop.Visible and not questsToggle.Visible,'Modal exit failed to restore grouped navigation')
notifications=Queue.new();selected="Style";frame()
check(shop.Text=="MENU [B]" and shop.Visible and not questsToggle.Visible,'Ordinary HUD retained separate menu buttons')
renderedTab,renderedMenuKey="Style","previous position"
shop.callback();check(modal.Visible and selected=="Home",'Menu toggle did not open Home')
check(renderedTab==nil and renderedMenuKey==nil,'Home kept the last tab scroll')
shop.callback();check(not modal.Visible,'Menu toggle did not close its group')
selected="Quests";academy.starterGearReady=true
shop.callback();check(modal.Visible and selected=="Style",'Gear-ready Menu reopened Quests instead of Gear')
shop.callback();check(not modal.Visible,'Gear-ready Menu did not close its group')
renderedTab,renderedMenuKey="Style","below the gear upgrade"
shop.callback();check(modal.Visible and selected=="Style" and renderedTab==nil,
 'Gear-ready Menu preserved scroll below the upgrade')
closeMenu();academy.starterGearReady=false
selected="Settings";shop.callback()
check(modal.Visible and selected=="Home",'Ordinary Menu got stuck on Settings')
closeMenu();selected="Style"

local beforePassRefresh=shopRefreshes
renderedTab,renderedMenuKey="Style","previous position"
academy.passesToggle.callback()
check(modal.Visible and selected=='Shop' and shopRefreshes==beforePassRefresh+1 and renderedTab==nil,'Passes did not open and refresh the Shop immediately')
academy.passesToggle.callback();check(modal.Visible and shopRefreshes==beforePassRefresh+1,'Covered Passes toggle reactivated')
shop.callback()
renderedTab,renderedMenuKey="Quests","below ready reward"
selected="Quests";data.quests={a={progress=3}};frame()
questsToggle.callback()
check(modal.Visible and renderedTab==nil and renderedMenuKey==nil,'Ready reward shortcut preserved stale scroll')
shop.callback();data.quests={}
notifications=Queue.new();notifications:Push(samples[3],true,'save');talkTarget=residentTalkTarget;modal.Visible=false;gameplayVisible=true;frame()
check(not noticeView.root.Visible and questsToggle.Text=='NOTICE' and questsToggle.Visible,'Unavailable notice has no reachable disclosure')
windowFocused=false;frame();check(questsToggle.Text=='QUESTS','Unfocused fallback launcher not restored');windowFocused=true;frame()
questsToggle.callback();frame();check(modal.Visible and noticeView.root.Visible and noticeView.text.Text==samples[3],'Actual NOTICE launcher does not expose full retained warning')
check(noticeView.scroll.Size.Y.Offset>=44,'Modal scroll target below44px')
noticeView.scroll.CanvasPosition=Vector2.new(0,noticeView.contentHeight-noticeView.visibleHeight);frame();check(noticeView.text.Position.Y.Offset+noticeView.text.Size.Y.Offset-noticeView.scroll.CanvasPosition.Y<=noticeView.visibleHeight,'Modal last line remains beneath cue')
modal.Visible=false;viewport=Vector2.new(640,360);frame();check(questsToggle.Text=='QUESTS' and noticeView.root.Visible,'Fitting resize retained fallback disclosure')
notifications:Remove('save');frame();check(questsToggle.Text=='QUESTS' and not questsToggle.Visible,'Recovered notice retained disclosure launcher')
viewport=Vector2.new(455,218);talkTarget=nil
notifications=Queue.new()
notifications:Push('Speech can fire.',false,'voice')
local sparAward='Rookie defeated · +48 XP · +5 coins'
notifications:Push(sparAward,false,'trainingReceipt');frame()
check(questsToggle.Visible and questsToggle.Text=='REWARD' and not noticeView.root.Visible,'Hidden training reward did not offer its reward shortcut')
questsToggle.callback();frame()
check(modal.Visible and noticeView.root.Visible and noticeView.text.Text==sparAward,'Reward shortcut did not show the actual win first')
closeMenu();notifications=Queue.new()
notifications:Push('Speech can fire.',false,'voice')
local assistAward='Rookie assist · +24 XP · +2 coins'
notifications:Push(assistAward,false,'trainingReceipt');frame()
check(questsToggle.Visible and questsToggle.Text=='REWARD' and not noticeView.root.Visible,
 'Hidden training assist did not offer its reward shortcut')
questsToggle.callback();frame()
check(modal.Visible and noticeView.root.Visible and noticeView.text.Text==assistAward,
 'Reward shortcut did not show the actual assist first')
closeMenu();notifications=Queue.new()
local purchase='Academy Megaphone equipped\n100 coins spent'
notifications:Push(purchase,false,'gearReceipt');frame()
check(questsToggle.Visible and questsToggle.Text=='GEAR' and not noticeView.root.Visible,
 'Hidden gear receipt did not offer the Gear shortcut')
questsToggle.callback();frame()
check(selected=='Style' and modal.Visible and noticeView.root.Visible and noticeView.text.Text==purchase,
 'Gear receipt shortcut did not open Gear with the receipt')
closeMenu();frame()
check(questsToggle.Text=='GEAR','Closed Gear lost its pending receipt shortcut')
notifications:Push(samples[3],true,'save')
questsToggle.callback();frame()
check(selected=='Quests' and modal.Visible and noticeView.text.Text==samples[3],'New urgent notice used the stale Gear route')
closeMenu();frame()
check(questsToggle.Text=='NOTICE','Urgent notice was mislabeled as Gear')
questsToggle.callback();frame()
check(selected=='Quests' and modal.Visible and noticeView.text.Text==samples[3],'Urgent notice routed to Gear')
closeMenu();notifications=Queue.new()
viewport=Vector2.new(455,218);talkTarget=nil
notifications:Push('Follow the route to the Rookie court.')
local knockout='Rookie knocked you out · back at Academy Plaza'
notifications:Push(knockout,true,'knockout');frame()
check(not noticeView.root.Visible and questsToggle.Visible and questsToggle.Text=='KNOCK\nOUT',
 'Hidden knockout did not label its disclosure')
questsToggle.callback();frame()
check(modal.Visible and selected=='Quests' and noticeView.root.Visible and noticeView.text.Text==knockout,
 'Knockout shortcut did not expose its cause and destination')
closeMenu()
notifications:Push(samples[3],true,'save');frame()
check(questsToggle.Visible and questsToggle.Text=='NOTICE','Knockout mislabeled the higher-priority save warning')
notifications:Remove('save');frame()
check(questsToggle.Visible and questsToggle.Text=='KNOCK\nOUT','Knockout did not return after save warning cleared')
notifications:Remove('knockout');frame()
check(questsToggle.Text=='NOTICE','Knockout caption stuck to routine guidance')
notifications=Queue.new()
-- Only a linked or rehearsal Hall needs a shortcut from its safe spawn.
local savedViewport=viewport
viewport=Vector2.new(705,280);hallApron=true;academy.hideMap=true
frame();check(not questsToggle.Visible,"Standalone Hall promised a world transfer")
Config.ResonanceTravel=true
frame();check(questsToggle.Visible and questsToggle.Text=="DUELS\n& TRAVEL","Hall spawn has no route to solo training")
questsToggle.callback()
check(selected=="Quests" and modal.Visible and not academy.menuNoticeRequested,"Teleport shortcut missed the travel page")
closeMenu()
viewport=Vector2.new(455,218);notifications:Push("Saving unavailable",true,"save")
frame();check(questsToggle.Visible and questsToggle.Text=="NOTICE","Teleport hid a pending warning")
notifications:Remove("save");frame()
check(questsToggle.Visible and questsToggle.Text=="DUELS\n& TRAVEL","Teleport did not return after the notice")
hallApron=false;arenaActive=true;frame()
check(not questsToggle.Visible,"Teleport shortcut followed the player onto the PvP floor")
arenaActive=false;Config.ResonanceTravel=nil;viewport=savedViewport
-- The narrow Hall header shares a strip with notices. Defer only ambient traffic.
do
 local previous=notifications
 notifications=Queue.new()
 notifications:Push("Overworld arrival",false,"travelArrival")
 academy.hideMap=false;academy.compactMenu=true;modal.Visible=true
 check(academy.deferArrivalNotice(false,false),"Portrait arrival replaced the menu title")
 notifications:Push("Hold to fire in PvP\nSettings → Input → Hold",false,"voiceMastery")
 check(academy.deferArrivalNotice(false,false),"Pending discovery released an ambient welcome over the menu")
 academy.menuNoticeRequested=true
 check(not academy.deferArrivalNotice(false,false),"Explicit arrival was hidden in the city")
 academy.menuNoticeRequested=nil;academy.compactMenu=nil;modal.Visible=false
 notifications=previous
end
academy.hideMap=true;local viewportBefore=viewport
for _,size in ipairs({Vector2.new(455,218),Vector2.new(567,241)})do
 viewport=size;notifications=Queue.new();modal.Visible=false;gameplayVisible=true
 notifications:Push("Fresh Hall welcome",false,"welcome")
 travelStatus=nil;travelArrival="Arrival rehearsal. Safe arrival.";travelNotice()
 local welcome=notifications.active
 shop.callback();gameplayVisible=false
 for i=1,100 do frame() end
 check(modal.Visible and title.Visible and not noticeView.root.Visible and welcome.remaining==4,
  "Routine Hall welcome displaced the menu title or consumed dwell")
 notifications:Push("Shop update",false,"shopResult")
 frame();check(noticeView.root.Visible,"Queued action feedback was trapped behind a hidden welcome")
 -- Urgent warnings still take over immediately, and removing them re-evaluates ambient visibility.
 notifications:Push("Saving unavailable",true,"save")
 frame();check(noticeView.root.Visible and noticeView.message=="Saving unavailable","Hall title suppressed urgent saves")
 notifications:Remove("save");notifications:Remove("welcome");notifications:Remove("shopResult");modal.Visible=false;gameplayVisible=true
 -- The viewport is short enough that the preserved arrival uses the existing shortcut.
 frame()
 check(questsToggle.Visible and questsToggle.Text=="NOTICE","Deferred Hall guidance lost its HUD shortcut")
 questsToggle.callback();gameplayVisible=false;frame()
 check(noticeView.root.Visible and noticeView.message=="Arrival rehearsal. Safe arrival.","NOTICE failed to expose deferred Hall guidance")
 shop.callback()
 check(not academy.menuNoticeRequested,"Closing menu retained explicit notice disclosure")
 gameplayVisible=true;shop.callback();gameplayVisible=false
 travelStatus="Portal reached. This local rehearsal stays in the same place.";travelNotice()
 frame();check(noticeView.root.Visible and noticeView.message==travelStatus,
  "Explicit portal result was deferred like passive arrival")
 travelStatus,travelArrival=nil,nil;travelNotice();frame()
 check(noticeView.message=="","Clearing travel status left an obsolete notice")
 shop.callback()
end
viewport=Vector2.new(567,299);notifications=Queue.new();modal.Visible=false;gameplayVisible=true;touch=false
travelStatus=nil;travelArrival="Arrival rehearsal. Safe arrival.";travelNotice()
frame();check(noticeView.root.Visible,"Safe Hall arrival was hidden")
local arrival=notifications.active;local dwell=arrival.remaining
arenaActive=true
for i=1,20 do frame() end
check(not noticeView.root.Visible and arrival.remaining==dwell,"Passive Hall arrival obscured live combat or consumed unread dwell")
check(questsToggle.Visible and questsToggle.Text=="NOTICE","Hall combat lost its deferred notice shortcut")
questsToggle.callback();gameplayVisible=false;frame()
check(modal.Visible and noticeView.root.Visible and noticeView.message==travelArrival,"Explicit Hall combat notice reveal failed")
shop.callback();gameplayVisible=true;frame()
check(not noticeView.root.Visible,"Closing the notice reopened it over Hall combat")
arenaActive=false;frame();check(noticeView.root.Visible,"Leaving Hall combat did not restore arrival guidance")
arenaActive=true;notifications:Push("Saving unavailable",true,"save");frame()
check(noticeView.root.Visible and noticeView.message=="Saving unavailable","Hall combat suppressed an urgent save notice")
notifications:Remove("save");travelStatus="Portal reached. This local rehearsal stays in the same place.";travelNotice();frame()
check(noticeView.root.Visible and noticeView.message==travelStatus,"Hall combat suppressed portal confirmation")
notifications=Queue.new()
travelStatus=nil;travelArrival="Safe arrival. The blue line marks the arena.";travelNotice()
frame()
check(not noticeView.root.Visible and questsToggle.Text=="NOTICE","Linked arrival obscured active Hall combat")
travelStatus="Travel failed. You can try the portal again.";travelNotice()
frame()
check(noticeView.root.Visible and noticeView.message==travelStatus,"Linked portal failure was deferred or overwritten")
local failureText=travelStatus
notifications:Remove("travel")
travelStatus="41|"..failureText;travelNotice();frame()
check(noticeView.message==failureText,"Portal result exposed the update prefix")
notifications:Remove("travel")
travelNotice();frame()
check(notifications.active==nil,"Unchanged portal result replayed after an arrival update")
travelStatus="42|"..failureText;travelNotice();frame()
check(noticeView.message==failureText,"New portal attempt did not show its repeated result")
travelStatus="43|Travel stalled. Leave and rejoin the game.";travelNotice();frame()
check(noticeView.root.Visible and noticeView.message=="Travel stalled. Leave and rejoin the game."
 and notifications.active.key=="travel","Rejoin guidance was hidden or clipped by portal status handling")

do
 notifications=Queue.new()
 travelStatus,travelArrival=nil,nil;travelNotice()
 local receipt="Rookie Fighter defeated · +10 XP · +15 coins"
 notifications:Push(receipt,false,"trainingReceipt")
 frame()
 local preserved=notifications.active
 travelStatus="43|Opening Resonance Hall…";travelNotice();frame()
 check(noticeView.message=="Opening Resonance Hall…" and noticeView.root.Visible,
  "Actionable portal result waited behind a training receipt")
 check(notifications.pending[1]==preserved,"Portal result lost the suspended receipt")
 notifications:Push("Knocked out · return to the arena when ready",true,"knockout")
 notifications:Push("Saving unavailable",true,"save")
 travelStatus="44|Still connecting to Resonance Hall…";travelNotice()
 travelStatus="45|"..failureText;travelNotice();frame()
 check(noticeView.message=="Saving unavailable","Portal result displaced the save warning")
 check(#notifications.pending==3,"Portal progress left an obsolete response queued")
 notifications:Remove("save");frame()
 check(notifications.active.key=="knockout","Portal result displaced a pending urgent knockout")
 notifications:Remove("knockout");frame()
 check(noticeView.message==failureText and noticeView.root.Visible,"Latest portal retry did not surface")
 for _=1,180 do
  if notifications.active.key~="travel" then break end
  now+=dt;frame()
 end
 check(notifications.active==preserved and noticeView.message==receipt,"Portal result did not return to the training receipt")
 travelStatus=nil;travelArrival="Safe arrival. The blue line marks the arena.";travelNotice();frame()
 check(notifications.active==preserved,"Passive arrival displaced a training receipt")
end

arenaActive=false;touch=true
academy.hideMap=false;viewport=viewportBefore;modal.Visible=false;gameplayVisible=true
-- The baseline safe HUD measured 567 × 242 even though the camera was taller.
viewport=Vector2.new(567,242);talkTarget=residentTalkTarget;notifications=Queue.new()
local function checkShortTalk()
 frame()
 local position=talkButton.Position
 local x=position.X.Scale*viewport.X+position.X.Offset
 local y=position.Y.Scale*viewport.Y+position.Y.Offset
 local target={x=x,y=y,width=120,height=44}
 check(talkButton.Visible and y>=0 and y+44<=viewport.Y,'Short phone TALK extends outside the safe HUD')
 local blockers={{x=14,y=12,width=229,height=44},{x=441,y=14,width=112,height=44},
  {x=293,y=viewport.Y-195,width=260,height=96},{x=14,y=64,width=242,height=94}}
 for _,b in ipairs(blockers)do check(not Layout.Overlaps(target,b),'Short phone TALK overlaps an existing HUD control')end
 return x,y
end
-- This section runs across render frames without any layout-pass-only locals.
academy.stackedTouchActions=true
for _,sample in ipairs({{150,44,0},{204,44,0},{205,84,50},{238,84,50}}) do
 local height,width,y=table.unpack(sample)
 viewport=Vector2.new(491,height);frame()
 check(talkButton.Size.X.Offset==width and talkButton.Size.Y.Offset==44 and talkButton.Position.Y.Offset==y,
  'Compact touch TALK did not keep its allocated width across frames')
end
academy.stackedTouchActions=false
viewport=Vector2.new(567,242)
local firstX,firstY=checkShortTalk()
notifications:Push(samples[1],true,'save')
local noticeX,noticeY=checkShortTalk()
check(firstX==noticeX and firstY==noticeY and not noticeView.root.Visible,'Hidden notice moved or covered short phone TALK')
viewport=Vector2.new(567,241);checkShortTalk()
-- Reachable residents must stay clear of health and PvP state without a notice.
for _,sample in ipairs({{567,315,false,120},{480,315,false,117},{480,292,true,95},{480,241,true,95}}) do
 local w,h,tester,expectedWidth=table.unpack(sample)
 data.devAccess=tester;viewport=Vector2.new(w,h);notifications=Queue.new()
 hud=rect(14,64,242,94);zone=rect(14,49,190,14)
 local function assertTalkLane()
  frame()
  local p,s=talkButton.Position,talkButton.Size
  local target={x=p.X.Scale*w+p.X.Offset,y=p.Y.Scale*h+p.Y.Offset,width=s.X.Offset,height=s.Y.Offset}
  check(not Layout.Overlaps(target,{x=14,y=64,width=242,height=94}), 'Touch TALK covered health and progress without a notice')
  check(target.x==251 and target.y==math.min(14,h-239) and target.width==expectedWidth and target.height==44,
   'Touch TALK lost its fallback side lane or target size')
  check(not Layout.Overlaps(target,{x=14,y=49,width=190,height=14}) and target.y+target.height<=h-195,
   'Touch TALK covered PvP status or the Beams control')
 end
 assertTalkLane()
 notifications:Push(samples[1],true,'save');assertTalkLane()
end
-- Nearby NPCs can compete with boss warnings on narrow viewports.
for _,sample in ipairs({{454,305,true,251,69},{340,305,false,212,114}}) do
 local w,h,tester,expectedX,expectedWidth=table.unpack(sample)
 data.devAccess=tester;viewport=Vector2.new(w,h);notifications=Queue.new()
 hud=rect(14,64,242,94);zone=rect(14,49,190,14)
 local function checkTalkAndWarning()
  frame()
  local p,s=talkButton.Position,talkButton.Size
  local talk={x=p.X.Scale*w+p.X.Offset,y=p.Y.Scale*h+p.Y.Offset,width=s.X.Offset,height=s.Y.Offset}
  check(not Layout.Overlaps(talk,{x=14,y=49,width=190,height=14}),'Nearby TALK covered the narrow combat warning')
  check(not Layout.Overlaps(talk,{x=14,y=64,width=242,height=94}),'Nearby TALK covered the narrow health card')
  check(talk.x==expectedX and talk.y==14 and talk.width==expectedWidth and talk.height==44,
   'Nearby TALK did not fit the reserved top rail')
 end
 checkTalkAndWarning()
 notifications:Push(samples[1],true,'save');checkTalkAndWarning()
end
data.devAccess=true;hud=rect(14,118,240,88);zone=rect(40,12,240,28)
notifications=Queue.new();viewport=Vector2.new(390,844);frame()
local portrait=talkButton.Position
check(portrait.X.Scale*390+portrait.X.Offset==135 and portrait.Y.Scale*844+portrait.Y.Offset==595,'Portrait TALK moved out of its existing lane')
notifications=Queue.new()
touch=false
viewport=Vector2.new(491,150)
for _,tester in ipairs({true,false})do
 data.devAccess=tester
 frame()
 local position=talkButton.Position
 local size=talkButton.Size
 local target={x=position.X.Scale*491+position.X.Offset,y=position.Y.Scale*150+position.Y.Offset,width=size.X.Offset,height=size.Y.Offset}
 check(not Layout.Overlaps(target,{x=94,y=2,width=64,height=46}),'491 × 150 desktop TALK overlaps Passes')
 check(target.x==251 and target.y==12 and target.width==84 and target.height==34,'Short desktop TALK lost its compact target')
 for _,blocker in ipairs({{x=164,y=2,width=78,height=36},{x=217,y=48,width=260,height=44},{x=365,y=14,width=112,height=44}})do
  check(not Layout.Overlaps(target,blocker),'Short desktop TALK overlaps adjacent controls')
 end
end
data.devAccess=true
for _,width in ipairs({480,491,567}) do
 for _,height in ipairs({168,180,219,220}) do
  local map={available=true,width=90,height=44}
  local layout=Layout.Get(width,height,false,map,true,true)
  local beside=height<220
  local test=beside and {x=width-156,y=14,width=44,height=44}
   or {x=width-126,y=66,width=112,height=44}
  local talk={x=layout.baseTalkX or width/2-60,y=layout.baseTalkY or height-108,width=layout.baseTalkWidth or 120,height=34}
  check(not Layout.Overlaps(talk,test),'Desktop TALK overlaps Test next to MAP')
  check(not Layout.Overlaps(talk,{x=width-104,y=14,width=90,height=44}),'Desktop TALK overlaps MAP')
  check(not Layout.Overlaps(talk,{x=164,y=2,width=78,height=36}),'Desktop TALK overlaps navigation after MAP appears')
  if beside then
   check(talk.y==12 and talk.width>=64,'Short desktop TALK fell onto the status card when MAP appeared')
  end
 end
end
do
 local layout=Layout.Get(390,305,true,nil,true,true,Vector2.new(14,64),Vector2.new(218,78),210,204)
 local talk={x=layout.baseTalkX or 135,y=layout.baseTalkY or 56,width=layout.baseTalkWidth or 120,height=44}
 check(talk.width>=44 and talk.y>=60 and talk.y+44<=110
  and not Layout.Overlaps(talk,{x=14,y=64,width=218,height=78}),'Narrow Talk falls onto the status card when Test Tools uses the top lane')
end
for _,width in ipairs({356,384,385,386}) do
 local map={available=true,width=90,height=44,expanded=false}
 local layout=Layout.Get(width,315,true,map,true,true,Vector2.new(14,64),Vector2.new(218,78),210,204)
 check(layout.baseTalkWidth and layout.baseTalkWidth>=44 and layout.baseTalkX>=240 and layout.baseTalkY==60,
  'Talk fell back across health at the compact Test Tools breakpoint')
end
for _,tester in ipairs({false,true}) do
 local map={available=true,width=90,height=44,expanded=false}
 local layout=Layout.Get(391,315,true,map,tester,true,Vector2.new(14,64),Vector2.new(218,78),210,204)
 local talk={x=layout.baseTalkX or 135.5,y=layout.baseTalkY or 66,width=layout.baseTalkWidth or 120,height=44}
 check(talk.width>=44 and talk.y>=60 and talk.y+44<=120 and talk.x>=240,
  'Collapsed minimap sends nearby Talk across health')
 check(not tester or not Layout.Overlaps(talk,{x=291,y=66,width=86,height=44}),
  'Talk covers Test Tools with a collapsed minimap')
end
do
 local previousTalk,previousTouch=talkTarget,touch
 touch=true;data.devAccess=true
 do
  local priorTracked,priorGuide=tracked.Visible,academy.guidePanel.Visible
  tracked.Visible=false;academy.guidePanel.Visible=false
  for _,size in {{705,280},{666,316},{749,330},{831,369}} do
   viewport=Vector2.new(size[1],size[2]);talkTarget=nil
   hud=rect(14,64,242,size[2]<300 and 78 or 94)
   notifications=Queue.new()
   notifications:Push("Recent combat. Retry in 4s",false,"travel");frame()
   local card=noticeView.layout
   check(noticeView.visible and card.x==14 and card.x+card.width<=256
    and card.y>=64+hud.AbsoluteSize.Y+4 and card.y+card.height<=size[2]-98
    and card.height>=36,"Travel countdown left the clear status rail")
  end
  tracked.Visible=priorTracked;academy.guidePanel.Visible=priorGuide
  viewport=Vector2.new(749,330);hud=rect(14,64,242,94);zone=rect(14,48,242,15)
  for _,size in {{666,316},{749,330},{801,355}} do
   viewport=Vector2.new(size[1],size[2]);talkTarget=nil
   for _,hall in {false,true} do
    academy.hideMap=hall
    notifications=Queue.new()
    notifications:Push("Recent combat. Retry in 4s",false,"travel");frame()
    local card=noticeView.layout
    check(noticeView.visible and card.x>=272 and card.x+card.width<=size[1]-134 and card.y+card.height<=46,
     "Travel card covers portal hold target")
    notifications:Push("Travel cancelled. Try again from a safe spot.",false,"travel");frame()
    check(noticeView.visible and noticeView.layout.y+noticeView.layout.height<=46,"Cancellation covered retry")
    notifications:Push("Save warning",true,"save");frame()
    check(noticeView.visible and noticeView.message=="Save warning" and noticeView.layout.y>=66,"Travel slot displaced priority warning")
   end
  end
  academy.hideMap=false
  viewport=Vector2.new(705,280)
  notifications=Queue.new()
  notifications:Push("Boss defeated",false,"bossReceipt")
  notifications:Push("Coastal Tempest unlocked!",false,"beamUnlock");frame()
  check(noticeView.visible and noticeView.message=="Coastal Tempest unlocked!" and noticeView.layout.x>=272
   and noticeView.layout.y+noticeView.layout.height<=46,"Phone hid unlocked beam behind shortcut")
  check(noticeView.banner.Visible and noticeView.wash.Enabled,"Unlock lost its celebration")
  modal.Visible=true;frame()
  check(noticeView.banner.Visible and math.abs(noticeView.layout.x+noticeView.layout.width/2-352.5)<1,"Menu hid the unlock celebration")
  modal.Visible=false
  viewport=Vector2.new(1440,800);frame()
  check(noticeView.layout.x+noticeView.layout.width/2==720 and noticeView.layout.y<=12,"Unlock is not top center")
  notifications:Push("Saving unavailable",true,"save");frame()
  check(not noticeView.banner.Visible and not noticeView.wash.Enabled and noticeView.scroll.Visible,"Banner hid save warning")
  do
   -- Exercise the actual placement/queue block. These GUI doubles measure
   -- containment and dwell, not Roblox font rasterization or TV overscan.
   local cases={
    {"voiceMastery","Hold to fire in PvP","Settings → Input → Hold"},
    {"hallUnlock","Resonance Hall · PvP","Map → Travel → Hall portal"},
    {"gearReady","Megaphone","250 coins · Menu → Gear"},
    {"trainingTier","Train with Brawler","Map → Training"},
   }
   local function activeBanner()
    return noticeView.visible and noticeView.root.Visible and noticeView.banner.Visible
   end
   local function bounds(item)
    local w,h=noticeView.root.Size.X.Offset,noticeView.root.Size.Y.Offset
    local pos,size=item.Position or UDim2.fromOffset(0,0),item.Size
    local x,y=pos.X.Scale*w+pos.X.Offset,pos.Y.Scale*h+pos.Y.Offset
    local right=x+size.X.Scale*w+size.X.Offset
    local bottom=y+size.Y.Scale*h+size.Y.Offset
    check(x>=0 and x<right and right<=w and y>=0 and y<bottom and bottom<=h,"Discovery row escaped banner")
    return y,bottom
   end
   for _,shape in {{705,280,true},{1440,800,false}} do
    local w,h,phone=table.unpack(shape)
    touch=phone;viewport=Vector2.new(w,h)
    for i,case in cases do
     local id,name,hint=table.unpack(case)
     notifications=Queue.new()
     notifications:Push(name.."\n"..hint,false,id)
     local entry=notifications.active
     platformReducedMotion=i%2==0
     frame()
     check(entry.discovery and activeBanner() and noticeView.layout.unlock,"Missing discovery banner: "..id)
     check(not noticeView:CanAdvance(),"First discovery frame charged dwell")
     local first=noticeView.root.Size.X.Offset
     now+=.3;frame()
     local card=noticeView.layout
     check(noticeView:CanAdvance() and not noticeView.overflow,"Settled discovery cannot advance")
     check(noticeView.root.Size.X.Offset==card.width and (platformReducedMotion and first==card.width
      or not platformReducedMotion and first<card.width),"Discovery reveal or motion preference ignored")
     if phone then
      check(card.x>=272 and card.x+card.width<=w-134 and card.y>=0 and card.y+card.height<=46,
       "Discovery covers phone navigation or test controls")
     else
      check(math.abs(card.x+card.width/2-w/2)<1 and card.y>=0 and card.y<=12,"Desktop discovery left center")
     end
     local title,step=noticeView.banner,noticeView.action
     check(step.Visible and step.Text==hint and not noticeView.scroll.Visible,"Discovery lost its next action")
     check(noticeView.subtitle.Visible and noticeView.subtitle.Text~="B E A M   U P G R A D E","Discovery used beam art")
     check(title.Text==name,"Discovery title changed")
     local _,kickBottom=bounds(noticeView.subtitle)
     local titleTop,titleBottom=bounds(title)
     local stepTop=bounds(step)
     check(kickBottom<=titleTop and titleBottom<=stepTop,"Discovery rows overlap")
    end
   end
   platformReducedMotion=false
   do
    local oldHud,oldTracked,oldGuide=hud,tracked,academy.guidePanel
    touch=true;viewport=Vector2.new(374,608)
    hud=rect(14,66,242,80);tracked=rect(14,154,234,50)
    academy.guidePanel=rect(14,154,234,50)
    notifications=Queue.new()
    notifications:Push("Academy Megaphone\n100 coins · Menu → Gear",false,"gearReady")
    frame()
    check(activeBanner() and noticeView.layout.y>=212 and hud.Visible and tracked.Visible,
     "Portrait gear banner hid health or objective")
    hud,tracked,academy.guidePanel=oldHud,oldTracked,oldGuide
    touch=false;viewport=Vector2.new(1440,800)
   end
   local originalDev=devPanel
   devPanel=rect(1080,18,290,650);devPanel.Visible=false
   for _,busy in {"trainer","boss","dead","menu","tools","impact","attack","duel"} do
    notifications=Queue.new()
    notifications:Push("Voice Mastery\nSettings → Input",false,"voiceMastery")
    local entry=notifications.active
    local remaining=entry.remaining
    academy.trainingWarning=busy=="trainer";academy.combatFocus=busy=="boss"
    alive=busy~="dead";modal.Visible=busy=="menu";gameplayVisible=not modal.Visible
    devPanel.Visible=busy=="tools";hitText.Visible=busy=="impact";screenAttack=busy=="attack" and {} or nil
    data.hallCard=busy=="duel" and {active=true} or nil
    for i=1,8 do now+=dt;frame() end
    check(not activeBanner() and entry.remaining==remaining and notifications.active==entry,"Busy discovery slipped through: "..busy)
    academy.trainingWarning=nil;academy.combatFocus=nil;alive=true
    modal.Visible=false;gameplayVisible=true;devPanel.Visible=false;hitText.Visible=false;screenAttack=nil;data.hallCard=nil
    frame()
    check(activeBanner() and noticeView.message==entry.text,"Deferred discovery lost: "..busy)
   end
   devPanel=originalDev
   for _,event in {{"trainingReceipt",false},{"knockout",true},{"save",true}} do
    notifications=Queue.new()
    notifications:Push("Resonance Hall\nEnter the portal",false,"hallUnlock")
    frame()
    local entry=notifications.active
    academy.trainingWarning=true;frame()
    notifications:Push("Critical result",event[2],event[1]);frame()
    check(notifications.active.key==event[1] and noticeView.message=="Critical result"
     and noticeView.visible and not activeBanner() and noticeView.scroll.Visible and not noticeView.action.Visible,
     "Discovery obscured priority notice: "..event[1])
    notifications:Remove(event[1]);academy.trainingWarning=nil;frame()
    check(notifications.active==entry and activeBanner(),"Preempted discovery failed to resume")
   end
   touch=true;viewport=Vector2.new(280,315)
   notifications=Queue.new()
   notifications:Push("Brawler training\nFollow Guide",false,"trainingTier");frame()
   check(not activeBanner() and noticeView.message==notifications.active.text
    and (noticeView.visible and noticeView.scroll.Visible or not noticeView:CanAdvance()),
    "Narrow discovery lost fallback or covered controls")
   viewport=Vector2.new(705,280);frame()
   check(activeBanner() and noticeView.action.Text=="Follow Guide","Discovery did not recover after rotation")
   notifications:Push("Coastal Tempest unlocked!",false,"beamUnlock");frame()
   check(activeBanner() and not noticeView.action.Visible and noticeView.banner.Text=="Coastal Tempest unlocked!",
    "Discovery broke subsequent beam celebration")
   -- A beam and a queued discovery share the same box after the reveal.
   -- Do not reuse the prior art when the promotion frame had to defer.
   for i=1,110 do
    now+=dt;frame()
    if notifications.active and notifications.active.key=="trainingTier" and activeBanner() then break end
   end
   check(activeBanner() and noticeView.banner.Text=="Brawler training" and noticeView.action.Visible
    and noticeView.action.Text=="Follow Guide","Promotion retained the previous banner")
  end
  academy.phoneBossRail=true
  for _,size in {{705,280},{685,300},{666,316},{749,330},{801,355},{831,369}} do
   viewport=Vector2.new(size[1],size[2]);hud=rect(14,size[2]>=304 and 76 or 64,242,78)
   for _,dev in {false,true} do
    data.devAccess=dev
    notifications=Queue.new()
    notifications:Push("Test damage only. No saves.",false)
    frame()
    local card=noticeView.layout
    check(noticeView.visible and card.x==14 and card.x+card.width<=256 and card.y>=hud.AbsolutePosition.Y+hud.AbsoluteSize.Y+4
     and card.y+card.height<=size[2]-98,"Boss notice obstructed fight or movement")
    notifications:Push(samples[1],true,"save");frame()
    check(noticeView.visible and noticeView.message==samples[1] and noticeView.layout.x==14,"Lost urgent boss notice")
    academy.phoneBossRail=false;frame()
    check((size[2]<313 and not noticeView.visible) or (noticeView.visible and noticeView.layout.x>=264),"Boss slot persisted after exit")
    academy.phoneBossRail=true
   end
  end
  academy.phoneBossRail=false;hud=rect(14,64,242,94)
  viewport=Vector2.new(831,369);notifications=Queue.new()
  saveNotice=rect(290.5,40,250,28)
  notifications:Push("Recent combat. Retry in 4s",false,"travel");frame()
  check(saveNotice.Visible and noticeView.visible and noticeView.layout.y+noticeView.layout.height<=38,"Travel obscured temporary save warning")
  saveNotice=rect(35,40,250,28)
  viewport=Vector2.new(749,330)
  devPanel=rect(397,7,218,120);talkTarget=nil;notifications=Queue.new()
  notifications:Push("Test damage only. No saves.",false);frame()
  local n=noticeView.layout
  check(noticeView.visible and n.width>=120 and n.x>=264 and n.x+n.width<=389,"Notice blocked test commands")
  devPanel.Visible=false;frame()
  check(noticeView.layout.width>n.width,"Test panel reserved space after closing")
  for _,size in {{666,316,4,109},{685,338,14,121}} do
   viewport=Vector2.new(size[1],size[2]);devPanel=rect(size[1]-352,size[3],218,size[4])
   notifications=Queue.new();notifications:Push(samples[1],true,"save")
   local remaining=notifications.active.remaining
   for i=1,150 do frame() end
   check(not noticeView.visible and academy.noticeShortcut and questsToggle.Visible and notifications.active and notifications.active.remaining==remaining,"Narrow tools lost the queued warning")
   devPanel.Visible=false;frame()
   check(noticeView.visible and noticeView.message==samples[1],"Closing tools lost the save warning")
  end
  viewport=Vector2.new(749,330)
  academy.testAimPoint=Vector2.new(374.5,194)
  devPanel=rect(461,7,218,120)
  notifications=Queue.new();notifications:Push(samples[1],true,"save")
  local left=notifications.active.remaining
  frame()
  check(not noticeView.visible and academy.noticeShortcut and notifications.active.remaining==left,"Notched test panel notice covered the target")
  devPanel.Visible=false;academy.testAimPoint=nil;frame()
  check(noticeView.visible and noticeView.message==samples[1],"Test aim dropped queued save warning")
 end
 for _,size in ipairs({{685,280},{666,316},{750,323},{685,338},{750,381}}) do
  local w,h=table.unpack(size)
  viewport=Vector2.new(w,h)
  hud=rect(14,64,242,94);tracked=rect(16,160,290,50);zone=rect(14,48,242,15)
  academy.guidePanel=rect(16,216,290,62)
  for _,withNotice in ipairs({false,true}) do
   notifications=Queue.new()
   if withNotice then notifications:Push("An active notice",true,"save") end
   talkTarget=trainerTalkTarget;frame()
   local target={x=talkButton.Position.X.Offset,y=talkButton.Position.Y.Offset,
    width=talkButton.Size.X.Offset,height=talkButton.Size.Y.Offset}
   check(target.width>=44 and target.height==44 and target.x>=w/2+163 and target.y==14,
    "Trainer TALK obstructed the centered nameplate or lost its touch hitbox")
   for _,reserved in ipairs({{x=14,y=2,width=243,height=46},{x=14,y=48,width=242,height=15},
    {x=w-104,y=14,width=90,height=44},{x=w-126,y=h<315 and 14 or 66,width=112,height=44},
    {x=w-270,y=h-189,width=256,height=102}}) do
    check(not Layout.Overlaps(target,reserved),"Trainer TALK covers navigation or combat controls")
   end
   if withNotice and h==280 then
    check(not noticeView.visible and questsToggle.Visible and questsToggle.Text=="NOTICE",
     "Short safe area trapped the active notice instead of showing the shortcut")
   elseif withNotice then
    check(noticeView.visible and not Layout.Overlaps(target,noticeView.layout),"Trainer TALK covers or hides the notice")
   end
  end
  notifications=Queue.new();talkTarget=residentTalkTarget;frame()
  check(talkButton.Position.X.Scale==.5 and talkButton.Position.Y.Offset==-249,
   "Trainer-only lane changed ordinary resident Talk")
 end
 local map={available=true,width=90,height=44}
 local cramped=Layout.Get(637,338,true,map,true,true,Vector2.new(14,64),Vector2.new(242,94),210,256,nil,true)
 check(not cramped.baseTalkWidth,"Trainer TALK forced a smaller-than-44 target into the top rail")
 local limit=Layout.Get(638,338,true,map,true,true,Vector2.new(14,64),Vector2.new(242,94),210,256,nil,true)
 check(limit.baseTalkWidth==44 and limit.baseTalkX==482,"Trainer TALK lost the minimum target beside MAP")
 talkTarget,touch=previousTalk,previousTouch
end
for _,desktop in ipairs({{416,416,14,308},{567,416,165,308},{567,241,251,12},{683,416,281,308},{684,416,282,308},{1280,720,580,612}})do
 local w,h,x,y=table.unpack(desktop)
 hud=rect(14,w<820 and 64 or h-108,242,94)
 tracked=rect(16,w<820 and 160 or 64,290,50)
 academy.guidePanel.Visible=false
 viewport=Vector2.new(w,h);notifications=Queue.new();frame()
 local pos=talkButton.Position
 check(pos.X.Scale*w+pos.X.Offset==x and pos.Y.Scale*h+pos.Y.Offset==y,'Desktop TALK left its clear lane')
 local target={x=x,y=y,width=120,height=34}
 check(not Layout.Overlaps(target,{x=w-274,y=h-102,width=260,height=88}),'Desktop TALK covers combat')
 notifications:Push(samples[1],true,'save');frame()
 check(noticeView.root.Visible,'Desktop TALK hides the save warning')
 check(not Layout.Overlaps(target,noticeView.layout),'Desktop save warning covers TALK')
end
touch=true;notifications=Queue.new()
for _,size in ipairs({{900,640},{1280,720},{1920,1080},{1024,768}}) do
 local w,h=size[1],size[2]
 local lane=Layout.Get(w,h,false,nil,true,false,Vector2.new(14,h-108),Vector2.new(242,94),180,nil,{x=16,y=188,width=250,height=56})
 check(lane.available and lane.x<=16 and lane.y>=252 and lane.x+lane.width<=w/2-163,"Left notices conflict with HUD or aim")
 check(Layout.Modal(w,h,false).x<=16,"Menu notice not on left")
end
local landscape=Layout.Get(844,390,true,nil,false,false,Vector2.new(14,64),Vector2.new(242,94))
check(landscape.available and landscape.x>=264 and landscape.x+landscape.width<=410,"Phone notice covers aim")
local compact=Layout.Modal(567,241,true)
check(compact.available and compact.x==20 and compact.x+compact.width<=499 and compact.y+compact.height<=52,
 'Short modal notice overlaps Close or the tab row')
viewport=Vector2.new(567,241);modal.Visible=true;notifications:Push(samples[1],true,'save');frame()
check(not title.Visible and not shop.Visible and noticeView.root.Visible,
 'Short modal hides the warning or leaves header and launch buttons over it')
notifications:Remove('save');frame()
check(title.Visible and not shop.Visible,'Short modal title did not return when the notice cleared')
do
 local previous=selected
 selected="Rewards"
 for _,size in {{317,510,8},{529,221,8},{390,665,25},{530,520,64},{1280,720,64}} do
  local w,h,top=table.unpack(size)
  viewport=Vector2.new(w,h);modal.Position=UDim2.fromOffset(0,top)
  local receipt='Tier 1 · Day 1 claimed · +30 coins · local session.'
  notifications:Push(receipt,false,'daily');frame()
  local card=noticeView.layout
  local right=(w+math.min(720,w-24))*.5
  check(noticeView.visible and noticeView.message==receipt,'Lost Daily receipt')
  check(card.y+card.height<=top or card.x+card.width<=right-64 and card.y+card.height<=top+46,'Daily receipt covers Close or claim')
  check(title.Visible==(top>=64),'Daily receipt overlaps title or hid unused heading')
  notifications:Remove('daily');frame()
  check(title.Visible and not noticeView.visible,'Daily title did not return on dismiss')
 end
 selected=previous
end
local v=make();local id={};v:Update('Short',Layout.Modal(1024,720),true,1,16,id);local before=measured
local shifted=Layout.Modal(1280,720);shifted.x+=6
v:Update('Short',shifted,true,2,16,id);check(v.root.Position.X.Offset==shifted.x and measured==before,'Same-size reposition used stale drawn bounds');v:Destroy()
modal.Visible=false;talkTarget=nil;viewport=Vector2.new(640,360);notifications=Queue.new()
receiveQuests({a={progress=3,claimed=false},b={progress=2,claimed=false}});frame();check(questsToggle.Text=='QUESTS 2' and questsToggle.Visible,'Frame erased actual receiver reward count')
notifications:Push('Ordinary notice',false);frame();check(questsToggle.Text=='QUESTS 2','Ordinary notice erased reward count')
viewport=Vector2.new(320,315);talkTarget=residentTalkTarget;frame();check(questsToggle.Text=='NOTICE','Reward count prevented fallback disclosure')
receiveQuests({a={progress=3,claimed=true},b={progress=2,claimed=false}})
check(questsToggle.Text=='NOTICE','State update displaced active disclosure before render')
local shortcutBefore=shortcutWrites
for _=1,60 do frame() end
check(shortcutWrites==shortcutBefore,'Unchanged shortcut wrote GUI properties across 60 frames')
check(questsToggle.Text=='NOTICE','Receiver displaced active disclosure')
notifications:Remove(nil);notifications=Queue.new();frame();check(questsToggle.Text=='QUESTS 1','Recovery restored stale reward count')
notifications:Push(samples[1],true,'save');frame();viewport=Vector2.new(640,360);frame();check(questsToggle.Text=='QUESTS 1','Resize restored stale reward count')
receiveQuests({a={progress=3,claimed=true},b={progress=2,claimed=true}});frame();check(questsToggle.Text=='QUESTS' and not questsToggle.Visible,'Claimed reward count persisted')
notifications=Queue.new();academy.shortObjective=true;viewport=Vector2.new(509,162);talkTarget=nil
receiveQuests({a={progress=3,claimed=false}});frame()
check(questsToggle.Text=='REWARD' and questsToggle.Visible,'Compact reward shortcut does not fit its role')
notifications:Push(samples[1],true,'save');frame()
check(questsToggle.Text=='NOTICE' and questsToggle.Visible,'Compact reward displaced the urgent notice')
notifications=Queue.new();academy.shortObjective=false;viewport=Vector2.new(640,360)
receiveQuests({a={progress=3,claimed=true}});frame()
-- Native fractional-height reproduction modeled at the actual allocation boundary.
local oldMeasure=TextService.GetTextSize
TextService.GetTextSize=function(_,text)measured+=1;return {Y=text=='Scroll for full notice' and 16.2000008 or 81.5999985}end
local f=make();local id={};local lane={available=true,x=14,y=66,width=194,height=46}
f:Update('Fractional recovery warning',lane,true,1,14,id)
check(math.floor(f.text.Size.Y.Offset)>=81.5999985,'Fractional body allocation truncates text')
check(math.floor(f.hint.Size.Y.Offset)>=16.2000008,'Fractional header allocation truncates text')
check(f.contentHeight==115 and f.scroll.CanvasSize.Y.Offset==115,'Fractional canvas not derived from rounded text')
f.scroll.CanvasPosition=Vector2.new(0,f.contentHeight-f.visibleHeight)
f:Update('Fractional recovery warning',lane,true,2,14,id)
check(f.text.Position.Y.Offset+82-f.scroll.CanvasPosition.Y<=46,'Fractional last line inaccessible at bottom')
f.text.TextBounds=Vector2.new(178,82.2);f.hint.TextBounds=Vector2.new(178,17.2)
f:Update('Fractional recovery warning',lane,true,3,14,id)
check(f.text.Size.Y.Offset==83 and f.hint.Size.Y.Offset==18,'Subpixel rendered growth ignored')
check(not f:CanAdvance(),'Fractional growth retained old exposure')
local count=measured;f:Update('Fractional recovery warning',lane,true,4,14,id)
check(measured==count,'Rounded measurement causes repeated invalidation')
f:Destroy();TextService.GetTextSize=oldMeasure
do
 STATUS_BADGES
 talkTarget=residentTalkTarget;data.devAccess=true
 for _,size in ipairs({{820,220,false,false},{820,359,false,false},{820,360,true,false},{1024,400,true,false},{1920,765,true,false},
  {820,540,true,true},{1179,765,true,true},{820,1110,true,true}}) do
  local w,h,guideVisible,touchLayout=table.unpack(size)
  touch=touchLayout
  viewport=Vector2.new(w,h)
  hud=rect(14,touch and 64 or h-108,242,94);tracked=rect(16,touch and 160 or 64,290,50)
  tracked.Visible=guideVisible
  academy.guidePanel=rect(16,touch and 216 or 120,290,62);academy.guidePanel.Visible=guideVisible
  zone=rect(0,0,240,24);zone.Size=UDim2.fromOffset(240,24)
  saveNotice=rect(0,0,250,28);saveNotice.Size=UDim2.fromOffset(250,28)
  academy.layoutZone(viewport,touch,saveNotice)
  for _,badge in ipairs({zone,saveNotice}) do
   badge.AbsolutePosition=Vector2.new(w*badge.Position.X.Scale+badge.Position.X.Offset,badge.Position.Y.Offset)
   badge.AbsoluteSize=Vector2.new(badge.Size.X.Offset,badge.Size.Y.Offset)
  end
  if touch then
   local map=CityMap.MiniLayout(viewport,touch,data.devAccess)
   local badge=academy.statusBadgeArea
   check(not Layout.Overlaps(badge,{x=w-map.width-14,y=14,width=map.width,height=map.height}),
    'Tablet save badge overlaps the map')
   check(not Layout.Overlaps(badge,{x=w-126,y=map.height+22,width=112,height=44}),
    'Tablet save badge overlaps Test Tools')
  end
  for _,urgent in ipairs({false,true}) do
   zone.Visible=true;saveNotice.Visible=true
   notifications=Queue.new()
   local message=urgent and samples[3] or 'Ordinary notice'
   if touch then message=string.rep(message..' ',urgent and 16 or 110) end
   notifications:Push(message,urgent,urgent and 'save' or 'ordinary')
   frame()
   check(noticeView.root.Visible,'Status badges suppressed a notice')
   if touch then
    local area=noticeView.layout
    check(area.x+area.width<=w/2-122 or area.x>=w/2+122,'Tablet notice overlaps centered boss health lane')
    check(area.height>=44 and noticeView.overflow and noticeView.scroll.CanvasSize.Y.Offset>area.height,
     'Long tablet notice lost usable scroll space')
    local left=area.x<w/2
    local map=CityMap.MiniLayout(viewport,touch,data.devAccess)
    check(left and area.y>=320 and area.y+area.height<=h*.6
     or not left and area.y>=map.height+74 and area.y+area.height<=h-203,
     'Tablet notice overlaps Guide, navigation or native controls')
    noticeView.scroll.CanvasPosition=Vector2.new(0,noticeView.contentHeight-noticeView.visibleHeight)
    frame()
    check(noticeView.atBottom and noticeView.text.Text==message,'Tablet notice scroll cannot reach the full message')
   end
   check(zone.Visible and saveNotice.Visible,touch and 'Tablet notice hid a status badge' or 'Desktop notice hid a status badge')
  end
 end
end
do
 local previousTalk,previousTouch,previousViewport,previousBadge=talkTarget,touch,viewport,academy.statusBadgeArea
 viewport=Vector2.new(959,541);touch=true
 hud=rect(14,64,242,94);tracked=rect(16,160,290,50);zone=rect(14,49,190,14)
 academy.guidePanel=rect(16,216,290,62)
 academy.statusBadgeArea={x=16,y=284,width=250,height=28}
 academy.trainerAimCard=true;aimInfo.Visible=true;aimVisible=true;talkTarget=trainerTalkTarget
 gui.AbsoluteSize=viewport;gui.Enabled=true
 aimInfo.Text="Rookie · Lv 1\nTURN ON BEAMS"
 local aimMoves=0
 local originalLayout=academy.layoutAimCard
 academy.layoutAimCard=function(...) aimMoves+=1;originalLayout(...) end
 local function finalAim()
  return {x=aimInfo.Position.X.Scale*viewport.X+aimInfo.Position.X.Offset,
   y=aimInfo.Position.Y.Scale*viewport.Y+aimInfo.Position.Y.Offset,width=aimInfo.Size.X.Offset,height=aimInfo.Size.Y.Offset}
 end
 notifications=Queue.new();data.devAccess=true;academy.hideMap=false;frame()
 local rail=academy.trainerAimRail
 check(rail and rail.x==605 and rail.y==66 and rail.width==220 and rail.height==40
  and talkButton.Position.X.Offset==705 and talkButton.Position.Y.Offset==14
  and talkButton.Size.X.Offset==120 and talkButton.Size.Y.Offset==44,
  "Tablet spar controls did not move to clear separate upper rails")
 check(not Layout.Overlaps(rail,{x=833,y=66,width=112,height=44}),"Tablet trainer aim covered Test Tools")
 notifications:Push("An active notice",true,"save");frame()
 check(noticeView.visible and academy.trainerAimRail and not Layout.Overlaps(academy.trainerAimRail,noticeView.layout)
  and aimMoves==1,"Tablet spar rail moved needlessly or covered the live notice")
 data.devAccess=false;academy.hideMap=true;frame()
 check(noticeView.visible and academy.trainerAimRail==nil and aimMoves==2 and aimInfo.Visible
  and not Layout.Overlaps(finalAim(),noticeView.layout),
  "Tablet trainer aim did not immediately yield to a notice on a free rail")
 notifications=Queue.new();frame()
 check(academy.trainerAimRail and academy.trainerAimRail.x==725 and aimMoves==3
  and talkButton.Position.X.Offset==825 and talkButton.Position.Y.Offset==14,
  "Tablet spar rail did not recover with no MAP or Test Tools")
 viewport=Vector2.new(959,599);gui.AbsoluteSize=viewport
 notifications:Push(string.rep("A long notice must stay readable. ",160),true,"save");frame()
 check(noticeView.visible and Layout.Overlaps(finalAim(),noticeView.layout) and not aimInfo.Visible,
  "Tablet trainer aim remained visible across a tall notice")
 notifications=Queue.new();frame()
 check(not noticeView.visible and aimInfo.Visible and finalAim().y==66,
  "Tablet trainer aim did not restore immediately after a tall notice cleared")
 talkTarget=residentTalkTarget;frame()
 check(talkButton.Position.X.Scale==.5,"Tablet trainer rail moved ordinary Talk")
 local narrow=Layout.Get(820,541,true,{available=true,width=160,height=100},true,true,nil,nil,278,204,
  academy.statusBadgeArea,true)
 check(not narrow.trainerAim and not narrow.baseTalkX,"Trainer rail escaped into centered tablet space")
 talkTarget,touch,viewport,academy.statusBadgeArea=previousTalk,previousTouch,previousViewport,previousBadge
 academy.trainerAimCard=nil;academy.trainerAimRail=nil;academy.layoutAimCard=originalLayout;aimInfo.Visible=false;aimVisible=false
 academy.hideMap=false;data.devAccess=true
end
do
 BOOST_TRACKER
 local pill=academy.boostPill
 check(pill.Name=="BoostPill" and pill.Parent==gui and not pill.Visible,"BoostPill did not start hidden on the gameplay ScreenGui")
 check(pill.Active==false and pill.Selectable==false and pill.Interactable==false,"BoostPill intercepts pointer or controller focus")
 local conversationPanel={Visible=false}
 local function stepBoost()
  GAMEPLAY_GATE
  hud.Visible=gameplayVisible
  frame()
 end
 local function area(object)
  return {x=object.AbsolutePosition.X,y=object.AbsolutePosition.Y,width=object.AbsoluteSize.X,height=object.AbsoluteSize.Y}
 end
 local function gameplayBox(x,y,w,h)
  local box=rect(x,y,w,h)
  function box:IsA(class)return class=="GuiObject" end
  return box
 end
 local function viewportCase(w,h,mobile,compact)
  viewport=Vector2.new(w,h);gui.AbsoluteSize=viewport;touch=mobile
  local y=mobile and 64 or h-(compact and 62 or 108)
  local width=mobile and w<388 and math.min(242,w-100) or 242
  local height=mobile and h<300 and w>h and 78 or 94
  hud=gameplayBox(14,y,compact and math.min(width,218) or width,compact and 48 or height)
  local tx,ty,tw,th=academy.trackerLayout(viewport,mobile,mobile and 160 or 64,nil,true)
  tracked=gameplayBox(tx,ty,tw,th)
  gui.children={hud,pill,tracked}
  academy.nativeRegions=mobile and (w>h or w==317) and {
   {x=0,y=h*.55,w=math.min(w*.5,math.max(128,w-234)),h=h*.45},{x=w-95,y=h-90,w=70,h=70}
  } or nil
 end
 function p:GetAttribute()return nil end
 notifications=Queue.new();talkTarget=nil;devPanel.Visible=false;windowFocused=true;modal.Visible=false;academy.partyOpen=false
 academy.statusBadgeArea=nil;academy.hideMap=false
 data.devAccess=false
 viewportCase(1280,720,false,false)
 local epoch=1700000000
 now=1000
 data.shop=nil;stepBoost()
 check(not pill.Visible,"Missing shop state exposed BoostPill")
 data.shop={serverNow=epoch,receivedAt=now,ready=true,ends={xp=epoch+754}}
 stepBoost()
 check(pill.Visible and pill.Text=="2× XP 12:34","Active XP timer did not use the server snapshot")
 data.shop.ready=false;stepBoost();check(not pill.Visible,"Unready shop left the boost active")
 data.shop.ready=true;data.shop.receivedAt=nil;stepBoost();check(not pill.Visible,"Missing receipt clock left the boost active")
 data.shop.receivedAt=now;stepBoost();check(pill.Visible,"A restored shop snapshot did not restore the active timer")
 now+=1;stepBoost()
 check(pill.Visible and pill.Text=="2× XP 12:33","XP countdown did not tick while the HUD was open")
 data.shop.ends={coins=epoch+491}
 stepBoost()
 check(pill.Visible and pill.Text=="2× COINS 08:10","Active Coins timer retained inactive XP")
 now+=1;stepBoost()
 check(pill.Visible and pill.Text=="2× COINS 08:09","Coins countdown did not tick while the HUD was open")
 data.shop.ends.xp=epoch+754
 stepBoost()
 check(pill.Visible and pill.Text:find("2× XP 12:32",1,true) and pill.Text:find("2× COINS 08:09",1,true),"Both active boosts did not show independent countdowns")
 Config.ResonanceLayout=true;stepBoost();check(not pill.Visible,"Resonance Hall showed overworld boosts")
 Config.ResonanceLayout=false;modal.Visible=true;stepBoost();check(not pill.Visible,"Menu showed gameplay boosts")
 modal.Visible=false;stepBoost();check(pill.Visible,"BoostPill did not resume after closing menu")
 GuiService.MenuIsOpen=true;stepBoost();check(not pill.Visible,"Roblox menu showed gameplay boosts")
 GuiService.MenuIsOpen=false
 now=1491;stepBoost()
 check(pill.Visible and pill.Text=="2× XP 04:23","Expired Coins timer persisted or cleared active XP")
 now=1754;stepBoost()
 check(not pill.Visible,"Expiry left a stale pill visible")

 local QuickSlots=(function()
  local Enum={Font={GothamBold=1},TextXAlignment={Center=1}}
  QUICK_SLOTS_MODULE
 end)()
 local aim={AbsolutePosition=Vector2.zero,AbsoluteSize=viewport}
 local gear=require('../src/ReplicatedStorage/Shared/GearCatalog')
 local function slotButton(_,_,_,size,position)return {Size=size,Position=position} end
 local slots=QuickSlots.new(gui,aim,p,gear,false,GuiService,action,function()return true end,slotButton,function()return {} end,function()end,gold)
 slots:Sync({level=1,echoBoardPass=true})
 academy.quickSlots=slots
 local function reserved(bounds)
  for _,box in slots.boxes do
   if box.x==bounds.x and box.y==bounds.y and box.w==bounds.width and box.h==bounds.height then return true end
  end
  return false
 end
 now+=1;stepBoost()
 local started=now
 for _,ends in {{xp=epoch+1800},{xp=epoch+1800,coins=epoch+1800}} do
  data.shop.ends=ends;now+=.01;stepBoost()
  check(pill.Visible and reserved(area(pill)) and slots.nextLayout>started+.12,"QuickSlots reused its stale reservation when the pill opened or widened")
 end
 for _,case in {{317,510,true},{390,786,true},{515,291,true},{667,316,true},{820,540,true},{1194,776,true},{820,150,false},{1000,640,false},{1100,640,false},{1280,720,false},{1920,1022,false}} do
  local w,h,mobile=table.unpack(case)
  local name=w.."x"..h
  for _,compact in {false,true} do
   viewportCase(w,h,mobile,compact)
   if w==1100 then
    -- Authored wide Voice Reactor layout is 300×96 with a 12px bottom inset.
    meter=gameplayBox(400,532,300,96)
    table.insert(gui.children,meter)
   end
   aim.AbsoluteSize=viewport
   now+=1
   stepBoost()
   check(pill.Visible,"Active boosts unavailable at "..name)
   local bounds=area(pill)
   if mobile and w==317 then
    check(pill.Text:match("^2× XP %d%d:%d%d\n2× COINS %d%d:%d%d$"),"Portrait BoostPill lost one stacked countdown")
   end
   check(bounds.x>=0 and bounds.y>=0 and bounds.x+bounds.width<=w and bounds.y+bounds.height<=h,"BoostPill clipped at "..name)
   check(not Layout.Overlaps(bounds,area(hud)) and not Layout.Overlaps(bounds,area(tracked)),"BoostPill overlapped the HUD or tracker at "..name)
   for _,native in academy.nativeRegions or {} do
    check(not Layout.Overlaps(bounds,{x=native.x,y=native.y,width=native.w,height=native.h}),"BoostPill covered stock controls at "..name)
   end
   local bossLane={x=(w-BOSS_WIDTH)/2,y=0,width=BOSS_WIDTH,height=BOSS_HEIGHT}
   check(not Layout.Overlaps(bounds,bossLane),"BoostPill obstructed the centered boss nameplate lane at "..name)
   if w==1100 then check(not Layout.Overlaps(bounds,area(meter)),"BoostPill covered the Voice Reactor") end
   if not mobile and w>=1000 and h>=640 then
    local bossCard={x=14,y=hud.AbsolutePosition.Y-48,width=310,height=40}
    check(not Layout.Overlaps(bounds,bossCard),"BoostPill occupied the pending desktop boss card at "..name)
   end
   check(reserved(bounds),"QuickSlots did not reserve the visible BoostPill at "..name)
   local slot=slots.buttons[1].button
   if w>=820 and h>150 then check(slot.Visible,"BoostPill displaced the Board shortcut at "..name) end
   if slot.Visible then
    local shortcut={x=slot.Position.X.Offset,y=slot.Position.Y.Offset,width=slot.Size.X.Offset,height=slot.Size.Y.Offset}
    check(not Layout.Overlaps(bounds,shortcut),"QuickSlots overlapped BoostPill at "..name)
   end
   notifications:Push("Practice notice with both boosts active",false,"ordinary")
   stepBoost()
   check(not (pill.Visible and noticeView.visible and Layout.Overlaps(area(pill),noticeView.layout)),"Notice overlapped BoostPill at "..name)
   notifications=Queue.new()
  end
 end

 viewportCase(1280,720,false,false);aim.AbsoluteSize=viewport
 now+=1;stepBoost()
 check(pill.Visible,"BoostPill did not recover after notices cleared")
 local collision=area(pill)
 local defaultGet=Layout.Get
 Layout.Get=function(...)
  local layout=defaultGet(...)
  layout.x=collision.x;layout.y=collision.y;layout.available=true
  return layout
 end
 notifications:Push("A warning takes priority over this boost",true,"save")
 now+=1;stepBoost()
 check(noticeView.visible and Layout.Overlaps(collision,noticeView.layout) and not pill.Visible,"Notice overlapped BoostPill in forced-priority case")
 local nextLayout=slots.nextLayout
 for _=1,3 do
  now+=.01;stepBoost()
  check(not pill.Visible and slots.nextLayout==nextLayout,"Hidden BoostPill repeatedly invalidated QuickSlots")
 end
 Layout.Get=defaultGet
 notifications=Queue.new();now+=1;stepBoost()
 check(pill.Visible,"BoostPill did not return after the overlapping notice cleared")
end
print('PASS',n,'notice module/Client assertions; mock text metrics/GUI, no native access claim')
'''.replace('STATUS_BADGES',badge_layout).replace('TRAINER_AIM',trainer_aim).replace('MINI',mini).replace('SAMPLES','{'+','.join(json.dumps(t) for t in texts)+'}').replace('INTEGRATION',integration).replace('HALL_NOTICE_POLICY',client[client.index('do\n local function ambient(entry)'):client.index('\nend',client.index(' function academy.deferArrivalNotice('))+len('\nend')]).replace('TRAVEL_NOTICE',travel_callback).replace('TOGGLE',client[client.index('local function toggleTab('):client.index('local shop=button(')]).replace('MENU_BUTTON',next(x for x in client.splitlines() if x.startswith('local shop=button('))).replace('QUEST_LABEL',client[client.index('local function questLauncherText()'):client.index('local hud=frame(gui,"CompactHUD"')]).replace('RECEIVER_COUNT',client[client.index(' local unclaimed=0'):client.index(' refreshQuestObjects();stats.Text=')]).replace('PASS_BUTTON',client[client.index('academy.passesToggle=button('):client.index('local function questLauncherText()')]).replace('QUEST_BUTTON',client[client.index('local questsToggle=button('):client.index('questsToggle.Visible=false')])
checks=(checks.replace('BOOST_CONSTRUCTOR',boost).replace('LABEL_HELPER',labels)
        .replace('BOOST_TRACKER',boost_tracker).replace('GAMEPLAY_GATE',gameplay_gate).replace('QUICK_SLOTS_MODULE',sources['QuickSlots'])
        .replace('BOSS_WIDTH',boss_plate[1]).replace('BOSS_HEIGHT',boss_plate[2]))
def run(layout,view,body=checks,error=None):
 code=setup+layout+'\nend\nlocal Layout=loadLayout();local function require(k)if k=="layout"then return Layout end;return _G.require(k)end\nlocal function loadView()\n'+view+'\nend\nlocal View=loadView()\n'+body
 # Preserve ordinary file require while mocking just the module dependency.
 code=code.replace('local function require(k)','local realRequire=require;local function require(k)').replace('_G.require(k)','realRequire(k)')
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.notice_',dir=R/'tests',encoding='utf-8',delete=False)as f:f.write(code);q=Path(f.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True,timeout=20)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS control:',error)
 else:assert r.returncode==0,out;print(out.strip())
run(sources['NoticeLayout'],sources['NoticeView'])
if a.negative_controls:
 for original,mutation,message in (
  ('then slots.nextLayout=0 end', 'then end', 'QuickSlots reused its stale reservation'),
  ('if slots and pill.Visible and (moved', 'if slots and (moved', 'Hidden BoostPill repeatedly invalidated QuickSlots'),
  ('if desktopBossLane then reserve(pos.X,pos.Y-48,310,40) end', '', 'BoostPill occupied the pending desktop boss card at 1100x640'),
  ('if beside then break end', 'if true then break end', 'Active boosts unavailable at 317x510'),
  ('then pill.Visible=false end', 'then end', 'Notice overlapped BoostPill'),
 ):
  assert checks.count(original)==1,original
  run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(original,mutation),error=message)
 run(sources['NoticeLayout'],sources['NoticeView'].replace('self.action.Text=action or ""','self.action.Text=""'),error='Discovery lost its next action')
 run(sources['NoticeLayout'],sources['NoticeView'].replace('self.action.Position=UDim2.fromOffset(5,layout.height-foot)','self.action.Position=UDim2.fromOffset(5,layout.height)'),error='Discovery row escaped banner')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('notifications.active.key=="beamUnlock"','false'),error='Phone hid unlocked beam behind shortcut')
 run(sources['NoticeLayout'].replace('if phoneBossRail and','if false and'),sources['NoticeView'],error='Boss notice obstructed fight or movement')
 run(sources['NoticeLayout'].replace('width>=820 and 36 or 44','44'),sources['NoticeView'],error='Travel obscured temporary save warning')
 run(sources['NoticeLayout'].replace('if statusPosition and width>=660','if false'),sources['NoticeView'],error='Travel countdown left the clear status rail')
 run(sources['NoticeLayout'].replace('x=272,y=2,width=math.min(360,right-272)','x=200,y=2,width=math.min(360,right-272)'),sources['NoticeView'],error='Travel card covers portal hold target')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('if touch and academy.testAimPoint and','if false and'),error='Notched test panel notice covered the target')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('noticeLayout.width=room else noticeLayout.available=false','noticeLayout.width=room'),error='Narrow tools lost the queued warning')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('if devPanel.Visible and noticeLayout.available then','if false then'),error='Notice blocked test commands')
 run(sources['NoticeLayout'].replace('width/2-155-8-result.x','width/2-122-result.x'),sources['NoticeView'],error='Left notices conflict with HUD or aim')
 run(sources['NoticeLayout'].replace('if room>=88 then','if false then'),sources['NoticeView'],error='Left notices conflict with HUD or aim')
 queue=(R/'src/StarterPlayer/StarterPlayerScripts/NotificationQueue.luau').read_text()
 dependency="require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')"
 for old,new,error in [
     (' or key=="travel" and .75','', 'Actionable portal result waited behind a training receipt'),
     ('urgent and 1 or key=="travel" and .75','key=="travel" and 1.5 or urgent and 1','Portal result displaced a pending urgent knockout'),
     ('key=="save" and 2 or urgent and 1 or key=="travel" and .75','key=="travel" and 3 or key=="save" and 2 or urgent and 1','Portal result displaced the save warning'),
     ('key=="travel" and .75','(key=="travel" or key=="travelArrival") and .75','Passive arrival displaced a training receipt'),
 ]:
  assert queue.count(old)==1
  run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(dependency,'(function()\n'+queue.replace(old,new)+'\nend)()'),error=error)
if a.negative_controls:
 for old,new,error in [
     ('position.Y+self.visibleHeight-16','position.Y+self.visibleHeight','Controller skipped unseen lines'),
     ('local nextY=math.min(position.Y+self.visibleHeight-16,self.contentHeight-self.visibleHeight)','local nextY=position.Y+self.visibleHeight-16','Controller cannot reach the bottom'),
     ('self.pauseUntil=now+1','self.pauseUntil=now','Scrolling charges dwell'),
     (' self.hover=false\n self.pauseUntil=now+1',' self.pauseUntil=now+1','Controller cannot finish reading the bottom'),
     ('not self.visible or not self.overflow or not self.gamepad','not self.overflow or not self.gamepad','Controller scrolled a hidden notice'),
 ]:
  assert sources['NoticeView'].count(old)==1
  run(sources['NoticeLayout'],sources['NoticeView'].replace(old,new),error=error)
if a.negative_controls:
 run(sources['NoticeLayout'].replace('width>=820 and 36 or 44','44'),sources['NoticeView'],error='Travel obscured temporary save warning')
 run(sources['NoticeLayout'].replace('if travel and touch','if false and touch'),sources['NoticeView'],error='Travel countdown left the clear status rail')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('noticeLayout.width=room else noticeLayout.available=false','noticeLayout.width=room'),error='Narrow tools lost the queued warning')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('if devPanel.Visible and noticeLayout.available then','if false then'),error='Notice blocked test commands')
 run(sources['NoticeLayout'].replace('if status and result.available and Layout.Overlaps(result,status) then','if false then',1),
     sources['NoticeView'],error='Landscape notice covers health and progress')
 run(sources['NoticeLayout'].replace('objectiveBottom or 0','0',1),sources['NoticeView'],error='Travel card covers portal hold target')
 run(sources['NoticeLayout'].replace('status.y+status.height,objectiveBottom or 0','status.y+status.height,0',1),
     sources['NoticeView'],error='Notice below the status card hides the timed quest tracker')
 run(sources['NoticeLayout'],sources['NoticeView'],
     checks.replace(',academy.statusBadgeArea,',',nil,'),
     'Desktop notice hid a status badge')
 run(sources['NoticeLayout'],sources['NoticeView'],
     checks.replace(',academy.statusBadgeArea,',',not touch and academy.statusBadgeArea,'),
     'Tablet notice overlaps centered boss health lane')
 for old,new,error in [('corner.CornerRadius=UDim.new(0,6)','corner.CornerRadius=UDim.new(0,0)','NoticeCorner missing 6px radius'),('stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border','stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual','NoticeStroke not border-scoped'),('stroke.Transparency=.55','stroke.Transparency=0','NoticeStroke transparency or gold color wrong'),('hint.TextColor3=Color3.fromRGB(255,214,128)','hint.TextColor3=text.TextColor3','Scroll hint lost accent color'),('math.ceil(math.max(measured,self.renderedHeight or 0))','math.max(measured,self.renderedHeight or 0)','Fractional body allocation truncates text'),('math.ceil(math.max(hintHeight,self.renderedHintHeight or 0))','math.max(hintHeight,self.renderedHintHeight or 0)','Fractional header allocation truncates text'),('rendered.Y>self.measuredHeight','rendered.Y>self.measuredHeight+1','Subpixel rendered growth ignored'),('hintBounds.Y>self.measuredHintHeight','hintBounds.Y>self.measuredHintHeight+1','Subpixel rendered growth ignored'),('hint.Parent=scroll','hint.Parent=root','Cue remains outside scroll content'),('self.measuredHintHeight=math.ceil(math.max(hintHeight,self.renderedHintHeight or 0))','self.measuredHintHeight=16','Cue measurement omitted'),('self.renderedHintHeight=hintBounds.Y;self.key=nil','self.renderedHintHeight=nil','Enlarged cue clipped'),('self.visibleHeight=self.panelHeight;','self.visibleHeight=self.panelHeight-16;','Actual scrolling target below44px'),('self.textHeight+self.headerHeight','self.textHeight','Last text line remains under cue'),('hint.Interactable=false','hint.Interactable=true','Cue intercepts scroll input'),('self.atBottom and not self.hover','true and not self.hover','Unseen overflow expires'),('and not self.hover','and true','Hovered notice expires'),('entry~=self.entry','false','Same-text replacement keeps stale exposure'),('and now>=self.pauseUntil','and true','Scrolling charges dwell'),('not fresh and self.atBottom','self.atBottom','New message immediately charged dwell'),('self.visible==true and','true and','Covered notice expires'),('self.root.Position=UDim2.fromOffset(layout.x,layout.y)\n local rendered','local rendered','Same-size reposition used stale drawn bounds')]:
  assert old in sources['NoticeView'];run(sources['NoticeLayout'],sources['NoticeView'].replace(old,new),error=error)
 bad=checks.replace('notifications:Step(dt,noticeView:CanAdvance())','notifications:Step(dt,true)');run(sources['NoticeLayout'],sources['NoticeView'],bad,'Unseen Client overflow expired')
if a.negative_controls:
 for old,new,error in [('h>=44','h>=1','Tiny viewport claimed safe access'),('width-map.width-22','width-14','Notice overlaps actionable target'),('result.talkY=14','result.talkY=height-143','TALK moved into native thumbstick zone')]:
  assert old in sources['NoticeLayout'];run(sources['NoticeLayout'].replace(old,new),sources['NoticeView'],error=error)
 for original,replacement,reason in [
     ('and hallApron and Config.ResonanceTravel','and Config.ResonanceTravel','Teleport shortcut followed the player onto the PvP floor'),
     ('questShortcut=="QUESTS" and hallApron','hallApron','Teleport hid a pending warning'),
 ]:
  assert original in checks;run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(original,replacement),reason)
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('or questLauncherText()', 'or "QUESTS"'),'Frame erased actual receiver reward count')
 run(sources['NoticeLayout'],sources['NoticeView'],
     checks.replace('local questColor=unclaimed', 'questsToggle.Text=questLauncherText();local questColor=unclaimed'),
     'State update displaced active disclosure before render')
 run(sources['NoticeLayout'],sources['NoticeView'],
     checks.replace('if questsToggle.Text~=shortcutText then questsToggle.Text=shortcutText end', 'questsToggle.Text=shortcutText'),
     'Unchanged shortcut wrote GUI properties across 60 frames')

 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(' and questShortcut~="QUESTS"',''),'Modal exit failed to restore grouped navigation')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('hiddenTrainingReward and "REWARD" or',''),
     'Hidden training reward did not offer its reward shortcut')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('),toggle,gold);shop.TextColor3', '),function()toggleTab("Shop")end,gold);shop.TextColor3'),'Menu toggle did not open Home')
 for old,new,error in [
     ('else toggleTab("Home",true) end','else toggleTab("Home") end','Home kept the last tab scroll'),
     ('elseif academy.starterGearReady then toggleTab("Style",true)', 'elseif academy.starterGearReady then toggleTab(selected)', 'Gear-ready Menu reopened Quests instead of Gear'),
     ('elseif academy.starterGearReady then toggleTab("Style",true)', 'elseif academy.starterGearReady then toggleTab("Style")', 'Gear-ready Menu preserved scroll below the upgrade'),
 ]:
  assert old in checks;run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(old,new),error)
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('toggleTab(gear and "Style" or "Quests",true)','toggleTab(gear and "Style" or "Quests")'),'Ready reward shortcut preserved stale scroll')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('hiddenKnockout and "KNOCK\\nOUT" or ', ''),
     'Hidden knockout did not label its disclosure')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('hiddenGearReceipt and "GEAR" or',''),
     'Hidden gear receipt did not offer the Gear shortcut')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('toggleTab(gear and "Style" or "Quests",true)','toggleTab("Quests",true)'),
     'Gear receipt shortcut did not open Gear with the receipt')
 run(sources['NoticeLayout'].replace('local statusOverlap=status and Layout.Overlaps(status,talk)','local statusOverlap=false'),
     sources['NoticeView'],error='Touch TALK covered health and progress without a notice')
 run(sources['NoticeLayout'].replace('sideWidth>=44','sideWidth>=120'),sources['NoticeView'],
     error='Touch TALK lost its fallback side lane or target size')
 run(sources['NoticeLayout'].replace('sideWidth>=44','sideWidth>=84'),sources['NoticeView'],
     error='Nearby TALK did not fit the reserved top rail')
 run(sources['NoticeLayout'].replace('elseif statusOverlap and height>=299', 'elseif false and height>=299'),
     sources['NoticeView'],error='Narrow Talk falls onto the status card when Test Tools uses the top lane')
 run(sources['NoticeLayout'].replace('touch and Layout.CompactTouchTestWidth(width,height,map)', 'nil'),
     sources['NoticeView'],error='Talk fell back across health at the compact Test Tools breakpoint')
 run(sources['NoticeLayout'].replace('or map.height==44','or false'),
     sources['NoticeView'],error='Talk fell back across health at the compact Test Tools breakpoint')
 run(sources['NoticeLayout'].replace('mapAvailable and testLeft and testLeft-2 or width-14','width-14'),
     sources['NoticeView'],error='Talk covers Test Tools with a collapsed minimap')
 run(sources['NoticeLayout'].replace('math.max(navRight,zoneRight or 0)+8','navRight+8'),
     sources['NoticeView'],error='Nearby TALK covered the narrow combat warning')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('elseif noticeLayout.baseTalkX then','elseif noticeView.visible and noticeLayout.baseTalkX then'),'Short phone TALK extends outside the safe HUD')
 run(sources['NoticeLayout'].replace('talk.x=x;talk.y=','talk.x=navRight-24;talk.y='),sources['NoticeView'],error='Short phone TALK overlaps an existing HUD control')
 for old,new,error in [
     ('noticeVisible and not noticeDeferred','noticeVisible and true','Routine Hall welcome displaced'),
     ('(modal.Visible or arenaActive)','modal.Visible','Passive Hall arrival obscured live combat'),
     ('(not noticeLayout.available or noticeDeferred)','not noticeLayout.available','Hall combat lost its deferred notice shortcut'),
     ('if not ambient(entry) then return false end','if false then return false end','Queued action feedback was trapped'),
     ('academy.menuNoticeRequested=academy.noticeShortcut','academy.menuNoticeRequested=false','NOTICE failed to expose deferred Hall guidance'),
     ('entry.key=="travelArrival"','(entry.key=="travelArrival" or entry.key=="travel")','Explicit portal result was deferred'),
     ('if update and update==lastStatusUpdate then return end','',
      'Unchanged portal result replayed after an arrival update'),
     ('type(update)=="string" and update:gsub("^%d+|","",1)','update',
      'Portal result exposed the update prefix'),
     ('local key=result and "travel" or "travelArrival"','local key=message:find("Arrival rehearsal. ",1,true)==1 and "travelArrival" or "travel"','Linked arrival obscured active Hall combat'),
     ('notifications:Remove(key=="travel" and "travelArrival" or "travel")','','Unchanged portal result replayed after an arrival update'),
 ]:
  assert old in checks
  run(sources['NoticeLayout'],sources['NoticeView'],checks.replace(old,new),error)
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('(gameplayVisible or modal.Visible)','gameplayVisible'),'Shop error hidden or covers modal navigation')
 run(sources['NoticeLayout'].replace('if height>=150 and height<318','if height>=156 and height<318'),sources['NoticeView'],error='491 × 150 desktop TALK overlaps Passes')
 run(sources['NoticeLayout'].replace('width-map.width-74','width-map.width-22'),sources['NoticeView'],error='Desktop TALK overlaps Test next to MAP')
 run(sources['NoticeLayout'].replace('topWidth>=(toolsBesideMap and 64 or 72)','topWidth>=72'),sources['NoticeView'],error='Short desktop TALK fell onto the status card when MAP appeared')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('academy.stackedTouchActions and (viewport.Y<205 and 44 or 84) or noticeLayout.baseTalkWidth or 120','splitTalkLane and 44 or stackedActions and 84 or noticeLayout.baseTalkWidth or 120'),'Compact touch TALK did not keep its allocated width across frames')
 run(sources['NoticeLayout'].replace('and right-220>=width/2+122','and false'),
     sources['NoticeView'],error='Tablet spar controls did not move to clear separate upper rails')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('if trainerRail and trainerNotice and NoticeLayout.Overlaps(trainerRail,trainerNotice)','if false'),
     'Tablet trainer aim did not immediately yield to a notice')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('and academy.trainerAimClear()', 'and true'),
     'Tablet trainer aim remained visible across a tall notice')
 run(sources['NoticeLayout'].replace('local trainerRight=mapAvailable and width-map.width-22 or right',
     'local trainerRight=right'),sources['NoticeView'],error='Trainer TALK obstructed the centered nameplate')
 run(sources['NoticeLayout'].replace('height>=280 and height<450','height>=315 and height<450'),
     sources['NoticeView'],error='Trainer TALK obstructed the centered nameplate')
 run(sources['NoticeLayout'].replace('if trainerTalk and width>=600','if false and width>=600'),
     sources['NoticeView'],error='Trainer TALK obstructed the centered nameplate')
 run(sources['NoticeLayout'],sources['NoticeView'],checks.replace('touch and talkTarget and talkTarget:GetAttribute("TrainingTier")~=nil','touch and talkTarget~=nil'),
     'Trainer-only lane changed ordinary resident Talk')
 run(sources['NoticeLayout'].replace('if not touch and talkVisible then','if false then'),sources['NoticeView'],error='Short desktop TALK lost its compact target')
print('Actual warning lengths:',[len(t)for t in texts])

assert client.index('local nextNotice=notifications:Step(dt,noticeView:CanAdvance())')<client.index('elapsed+=dt;if elapsed<.15'), 'Notice dwell behind throttled gate'
assert 'local notice=notifications:Step(0,false)' in client and 'noticeView:Destroy()' in client
print('PASS source contracts: neutral peek, render cadence, teardown')
