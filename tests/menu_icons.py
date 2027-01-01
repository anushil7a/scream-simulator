"""Actual static tab icons, registration and layout; synthetic metrics, not native font/input evidence."""
from pathlib import Path
import subprocess,tempfile,sys
R=Path(__file__).resolve().parents[1]
source=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
def build(c, hall=False, hall_travel=True):
 helpers=c[c.index('local academy={}'):c.index('local top=frame(')]
 a=c.index('academy.menuTabs=')
 register=c[a:c.index('local conversationNPC',a)]
 a=c.index(' local short=viewport.Y<550')
 scale_request=next(line for line in c.splitlines() if line.strip().startswith('academy.menuScaleRequest='))
 layout=scale_request+'\n'+c[a:c.index(' -- Keep desktop controls compact',a)]
 selection=next(x for x in c.splitlines() if 'for name,b in pairs(tabs) do b.BackgroundColor3=' in x)
 mode=f'\nConfig.ResonanceLayout={{}};Config.ResonanceTravel={str(hall_travel).lower()}\n' if hall else '\n'
 map_availability=next(line for line in c.splitlines() if line.startswith('academy.hideMap='))
 city_audio_start=c.index('\n  end)\n',c.index('  setting("GameplayAudio"'))+len('\n  end)\n')
 city_audio=c[city_audio_start:c.index('  setting("MenuClicks"',city_audio_start)]
 rules_start=c.index(' elseif selected=="Quests" and Config.ResonanceLayout then\n')+len(' elseif selected=="Quests" and Config.ResonanceLayout then\n')
 rules=c[rules_start:c.index(' elseif selected=="Quests" then',rules_start)]
 map_start=c.index(' elseif selected=="Map" then\n')+len(' elseif selected=="Map" then\n')
 map_travel=c[map_start:c.index('  local routeOnTop=',map_start)]
 travel_start=c.index('function academy.hallDuelCard(')
 travel_button=c[travel_start:c.index('ownClient(',travel_start)]
 focus_state=c[c.index('local renderedMenuKey,renderedTab'):c.index('button(modal,"Close","X"')]
 redraw_cleanup=c[c.index(' end,color)\n end\n',c.index('render=function()'))+len(' end,color)\n end\n'):c.index(' mapDot=nil',c.index('render=function()'))]
 focus_checks=RULES_RENDER+redraw_cleanup+rules+RULES_CHECKS if hall else MAP_RENDER+redraw_cleanup+map_travel+MAP_CHECKS
 return SETUP+mode+TRAVEL_SETUP+travel_button+TRAVEL_CHECKS+helpers+'\n'+map_availability+'\n'+register+'\nlocal function layout(w,shortLandscape,height) local viewport={X=w+24,Y=height or 650};local title,subtitle,menuScale={},{},{};modal.Close={};academy.menuWave={};local layoutChanged=true;\n'+layout+'\nend\nlocal function select(name) selected=name\n'+selection+'\nend\n'+(HALL_CHECKS if hall else CHECKS)+AUDIO_SETUP+city_audio+AUDIO_CHECKS+RULES_SETUP+focus_state+travel_button+focus_checks
SETUP=r'''
local made={};local Instance={new=function(class)local o={ClassName=class,PaddingLeft={Scale=0,Offset=0},PaddingRight={Scale=0,Offset=0}};table.insert(made,o);return o end}
local UDim={new=function(s,o)return {Scale=s,Offset=o}end}
local UDim2={new=function(a,b,c,d)return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}}end,fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}}end,fromScale=function(x,y)return {X={Scale=x,Offset=0},Y={Scale=y,Offset=0}}end}
local Vector2={new=function(x,y)return {X=x,Y=y}end}
local Color3={new=function(r,g,b)return tostring(r)..','..g..','..b end,fromRGB=function(r,g,b)return tostring(r)..','..g..','..b end}
local ColorSequence={new=function(a,b)return {a,b}end}
local Enum={ApplyStrokeMode={Border='Border'},TextXAlignment={Right='Right',Center='Center',Left='Left'}}
local metrics=1;local TextService={GetTextSize=function(_,text,size,font,bounds)return {X=#text*size*.55*metrics,Y=size}end}
local gold='gold';local muted='muted';local panel='panel';local white='white'
local Config={};local modal={Visible=true};local content={Size=UDim2.new(1,-40,1,-148)};
local ShopUI={FeatureLayout=function()return nil end};local lastLayoutWidth=0;local tabs={};local selected='Shop';local clientDestroyed=false;local renders=0
local function render()renders+=1 end
local function toggleTab(name)selected=name;render() end
local function button(parent,name,text,size,pos,callback)
 local b={Name=name,Text=text,Size=size,Position=pos,callback=callback,Font='font',TextSize=14,ZIndex=1,Parent=parent};return b
end
local n=0;local function check(v,m)assert(v,m);n+=1 end
'''
TRAVEL_SETUP=r'''
local academy={}
local remote,remoteCalls,closeCalls,lastButton=nil,0,0,nil
local duelRemote
local remotes={FindFirstChild=function(_,name) if name=="HallDuel" then return duelRemote end;assert(name=="PortalTravelRequest");return remote end}
local function closeMenu() closeCalls+=1 end
local function card() return {} end
local printed={}
local function label(_,text)table.insert(printed,text)end
function academy.surface(control) lastButton=control end
'''
TRAVEL_CHECKS=r'''
local travelTab={}
academy.worldTravelButton(button,travelTab)
check(lastButton==nil,"Ungated travel button appeared")
remote={Parent=remotes,FireServer=function(_,...) check(select("#",...)==0,"Client sent a travel destination");remoteCalls+=1 end}
academy.worldTravelButton(button,travelTab)
check(lastButton and lastButton.Text==(Config.ResonanceLayout and "TRAVEL TO OVERWORLD" or "TRAVEL TO PVP ARENA"),"Travel button names wrong world")
if Config.ResonanceLayout then
 local original=Config.ResonanceTravelLinked
 Config.ResonanceTravelLinked=false
 academy.worldTravelButton(button,travelTab)
 check(lastButton.Text=="PREVIEW OVERWORLD","Hall preview promises real travel")
 Config.ResonanceTravelLinked=true
 academy.worldTravelButton(button,travelTab)
 check(lastButton.Text=="TRAVEL TO OVERWORLD","Linked destination mislabeled")
 Config.ResonanceTravelLinked=original
end
check(lastButton.Size.Y.Offset>=44,"Travel tap target too short")
lastButton.callback()
check(remoteCalls==1 and closeCalls==1,"Button did not request travel and close menu")
remote.Parent=nil
lastButton.callback()
check(remoteCalls==1 and closeCalls==1,"Detached button requested travel")
academy.clearWorldTravelFocus()
'''
CHECKS=r'''
local names={'Style','Screams','Quests','Shop','Map','Settings'}
local signatures={};local totalFrames=0
for _,name in ipairs(names)do
 local b=tabs[name];check(b~=nil and b.Text==(name=='Style' and 'GEAR' or name=='Screams' and 'BEAMS' or name=='Shop' and 'STORE' or string.upper(name)),'Tab label changed')
 local icons={};for _,o in ipairs(made)do if o.Parent==b and o.ClassName=='Frame' then table.insert(icons,o)end end
 check(#icons==1,'Missing or duplicate tab icon');local icon=icons[1]
 check(icon.Size.X.Offset==20 and icon.Size.Y.Offset==20,'Icon bounds changed')
 check(icon.Active==false and icon.Selectable==false and icon.Interactable==false,'Icon intercepts input')
 local signature={};local count=0;icon.minX=0;icon.maxX=20;icon.minY=0;icon.maxY=20
 for _,o in ipairs(made)do if o.Parent==icon and o.ClassName=='Frame' then
  count+=1;totalFrames+=1
  check(o.Active==false and o.Selectable==false and o.Interactable==false,'Glyph intercepts input')
  local x,y,w,h=o.Position.X.Offset,o.Position.Y.Offset,o.Size.X.Offset,o.Size.Y.Offset
  local a=math.rad(o.Rotation or 0);local ex=(math.abs(math.cos(a))*w+math.abs(math.sin(a))*h)/2;local ey=(math.abs(math.sin(a))*w+math.abs(math.cos(a))*h)/2
  icon.minX=math.min(icon.minX,x+w/2-ex);icon.maxX=math.max(icon.maxX,x+w/2+ex);icon.minY=math.min(icon.minY,y+h/2-ey);icon.maxY=math.max(icon.maxY,y+h/2+ey)
  check(icon.minX>=-1e-9 and icon.maxX<=20+1e-9 and icon.minY>=-1e-9 and icon.maxY<=20+1e-9,'Rotated glyph outside slot '..name..' '..o.Name)
  table.insert(signature,table.concat({o.Position.X.Offset,o.Position.Y.Offset,o.Size.X.Offset,o.Size.Y.Offset,o.Rotation or 0},','))
 end end
 check(count>0 and count<=12,'Unbounded or empty glyph')
 table.sort(signature);local key=table.concat(signature,';');check(not signatures[key],'Duplicate semantic silhouette');signatures[key]=name
 local previous=renders;b.callback();check(selected==name and renders==previous+1,'Tab activation changed')
 modal.Visible=false;b.callback();check(renders==previous+1,'Hidden callback activated');modal.Visible=true
 clientDestroyed=true;b.callback();check(renders==previous+1,'Destroyed callback activated');clientDestroyed=false
end
local allocated=#made
for _,view in ipairs({{320,false},{390,false},{523,true},{524,true},{567,true},{640,false},{820,false},{1280,false}})do
 local viewport,shortLandscape=view[1],view[2]
 local width=math.min(720,viewport-24)
 local singleRow=viewport>=644 or shortLandscape and viewport>=524
 for _,case in ipairs({{1,0},{1,2},{1,4},{3,0}})do
  metrics=case[1]
  for _,tab in tabs do
   tab.TextScaled=case[2]>0
   function tab:FindFirstChild(name)
    if name=="ReadingSize" then return {MaxTextSize=self.TextSize+case[2]} end
   end
  end
 layout(width,shortLandscape)
 check((tabs.Settings.Position.Y.Offset==tabs.Style.Position.Y.Offset)==singleRow,'Wrong compact tab row count')
 check(tabs.Style.Position.X.Offset==20 and tabs.Style.Position.Y.Offset==(academy.compactMenu and 54 or width<620 and 102 or 88),'Gear not first in the navigation')
 for _,name in ipairs(names)do
  local b=tabs[name];local icon,padding
  for _,o in ipairs(made)do if o.Parent==b then if o.ClassName=='Frame'then icon=o elseif o.ClassName=='UIPadding'then padding=o end end end
  check(padding~=nil,'Missing text spacing')
  local textWidth=math.ceil(#b.Text*(b.TextSize+case[2])*.55*metrics)
  local expected=20+6+textWidth+16<=b.Size.X.Offset
  check(icon.Visible==expected,'Incorrect fit fallback')
  check(b.Size.Y.Offset==44 and b.Size.X.Offset>=44,'Navigation target smaller than 44 pixels')
  if expected then
   local x=icon.Position.X.Offset;local right=b.Size.X.Offset-padding.PaddingRight.Offset
   check(x>=8 and right<=b.Size.X.Offset-8,'Icon/text group outside padded bounds')
   check(right-textWidth+1e-9>=x+icon.maxX+6,'Rotated icon violates six-pixel gap')
   check(x+icon.minX>=0 and x+icon.maxX<=b.Size.X.Offset and icon.Position.Y.Scale*44+icon.Position.Y.Offset+icon.minY>=0 and icon.Position.Y.Scale*44+icon.Position.Y.Offset+icon.maxY<=44,'Rotated icon outside button')
  else check(b.TextXAlignment==Enum.TextXAlignment.Center and padding.PaddingLeft.Offset==0 and padding.PaddingRight.Offset==0,'Fallback text not centered')end
 end
 end
end
for _,sample in ipairs({{485,162},{456,150},{431,218},{424,150},{642,316},{320,640},{540,275},{490,144},{642,550}}) do
 local width,height=sample[1],sample[2]
 layout(width,width>height,height)
 check(academy.compactMenu and content.Position.X.Offset==14 and content.Size.X.Offset==-28,'Compact card width not restored')
 check(modal.Close.Position.Y.Offset+44<=content.Position.Y.Offset,'Close overlaps compact card')
 check(modal.Size.Y.Offset+content.Size.Y.Offset==height-(height<200 and 64 or 80),'Compact pane height')
 for _,b in pairs(tabs) do check(not b.Visible,'Tab competes with compact pane') end
end
for _,scale in {1,1.1,1.2} do
 academy.uiScale=scale
 for _,view in {{296,316},{642,316},{820,820},{1640,1100}} do
  layout(view[1],false,view[2])
  local actual=academy.appliedMenuScale
  check(actual>=1 and actual<=scale and modal.Size.X.Offset*actual<=view[1]+.01,'Enlarged menu spilled horizontally')
  check(modal.Position.Y.Offset+modal.Size.Y.Offset*actual<=view[2],'Enlarged menu spilled vertically')
  check(modal.Size.X.Offset+content.Size.X.Offset>=268,'Enlargement squeezed content')
 end
end
academy.uiScale=1
layout(1100,false,1060)
check(academy.menuWidth==840 and modal.Size.Y.Offset==760 and tabs.Settings.Visible,'Desktop panel underused viewport')
selected='Quests'
layout(642,true,316)
local layoutRenders=renders
layout(642,false,650)
check(renders==layoutRenders+1 and content.Size.X.Offset==-40,'Rotation did not reflow content')
layout(642,false,651)
check(renders==layoutRenders+1,'Unchanged menu width rerendered')
selected='Screams'
layout(720,false,350)
local before=renders
layout(720,false,480)
check(renders==before+1,'Height-only resize kept the compact Beam preview')
selected='Map'
before=renders
layout(720,false,350)
check(renders==before+1,'Height-only resize kept the compact map')
selected='Settings'
before=renders
layout(720,false,480)
check(renders==before+1,'Height-only resize kept the compact settings')
layout(543,false,630)
check(not academy.compactMenu and content.Position.X.Offset==20 and tabs.Settings.Visible,'Normal menu did not restore at usable height')
check(#made==allocated,'Layout allocated new icons')
for _,name in ipairs(names)do select(name);for other,b in pairs(tabs)do check(b.BackgroundColor3==(other==name and Color3.fromRGB(38,93,200) or Color3.fromRGB(30,48,80)),'Selection highlight changed')end end
print('PASS '..n..' actual icon/registration/layout assertions; synthetic text metrics only')
'''
HALL_CHECKS=r'''
check(not tabs.Map and #academy.menuTabs==5,'Hall registered a Map tab')
check(tabs.Quests.Text==(Config.ResonanceTravel and "DUELS & TRAVEL" or "RULES"),"Hall tab label did not match travel availability")
check(tabs.Style and tabs.Screams and tabs.Shop and tabs.Settings,"Hall lost its other menu tabs")
layout(543,true,241)
check(tabs.Settings.Position.Y.Offset==tabs.Style.Position.Y.Offset
 and tabs.Settings.Position.X.Offset+tabs.Settings.Size.X.Offset<=543-20.0+1e-6,'Hall desktop tabs did not reflow into five columns')
layout(431,true,218)
check(academy.compactMenu and content.Position.Y.Offset==54 and not tabs.Settings.Visible,'Hall short landscape tabs block its content')
print('PASS '..n..' Hall tab registration and reflow checks')
'''
AUDIO_SETUP=r'''
local p={GetAttribute=function()return nil end}
local data={settings={volume=.55}}
do
local time,queued,refreshed=0,{},0
local task={delay=function(seconds,f)table.insert(queued,{at=time+seconds,run=f})end}
local os={clock=function()return time end}
local selected,modal,render="Settings",{Visible=true},function()refreshed+=1 end
local volume, nextVolume, help
local action={FireServer=function(_,name,payload)
 check(name=="SetSettings","City audio action changed");nextVolume=payload.volume
end}
local function setting(name,caption,hint,read,callback)
 check(name=="Volume" and caption=="City audio","Unexpected control in City audio section")
 help=hint
 volume={text=read(),callback=callback,read=read}
end
'''
AUDIO_CHECKS=r'''
if Config.ResonanceLayout then
 check(not volume and not help,"Hall exposed City Audio")
else
 check(volume and volume.text=="55%" and help=="Breeze, pier and fountain","City lost its audio control")
 volume.callback()
 check(math.abs(nextVolume-.8)<.00001,"City volume did not update")
 time=.08;volume.callback()
 check(nextVolume==1 and volume.read()=="100%","Rapid second volume click used stale data")
 data.settings.volume=.8
 time=.12;volume.callback()
 check(nextVolume==0 and volume.read()=="0%","Earlier echo overwrote newer volume choice")
 check(#queued==1,"Volume click spawned an unbounded timer")
 time=queued[1].at;queued[1].run()
 check(#queued==2 and refreshed==0,"Volume expired before the final click settled")
 time=queued[2].at+.01;queued[2].run()
 check(refreshed==1 and volume.read()=="80%","Rejected volume did not recover")
end
print("PASS world-specific City Audio control")
end
'''
RULES_SETUP=r'''
local title,subtitle={},{}
local cards={}
local function clearShop()end
local live
local function button(_,name,_,_,_,callback)
 live={Name=name,callback=callback}
 return live
end
function academy.surface()end
local function info(text)table.insert(cards,text)end
'''
RULES_RENDER=r'''
local function renderRules()
 live=nil;table.clear(cards)
'''
RULES_CHECKS=r'''
end
remote.Parent=remotes
for _,rehearsal in ipairs({false,true})do
 Config.ResonanceTravel=rehearsal
 renderRules()
 local combat,portal=(cards[1] or ""):match("^(.-)\n\n(.*)$")
 if rehearsal then
  portal,combat=(cards[1] or ""):match("^(.*)\n([^\n]+)$")
  check(portal and portal:find("behind spawn",1,true) and portal:find("10s",1,true) and not portal:find("5s",1,true),"Missing combat gate or obsolete channel text")
 end
 check(title.Text==(rehearsal and "DUELS & TRAVEL" or "RESONANCE HALL"),"Hall menu title did not match travel availability")
 check(#cards==1 and combat and portal,"Hall Rules need a single combat and travel card")
 check(combat:find("past the cyan line",1,true) and combat:find("spawn shield",1,true),"Hall Rules lack combat guidance")
 if rehearsal then check(portal:find("Rookie Training",1,true),"Missing solo training landmark") end
 check(portal:lower():find("cyan",1,true),"Hall Rules lost portal guidance")
 check((live~=nil)==rehearsal,"Hall travel button in wrong mode")
 check(portal:find(rehearsal and "OVERWORLD" or "TRAINING LANDING",1,true),"Hall Rules misnamed the destination")
 check((portal:find("stays in the Hall",1,true)~=nil)==rehearsal,"Hall Rules describe the wrong travel mode")
 check((portal:find("return portal",1,true)~=nil)==not rehearsal,"Hall Rules give the wrong route back")
end
Config.ResonanceTravel=true
Config.ResonanceTravelLinked=true
renderRules()
local linked=(cards[1] or ""):match("^(.*)\n[^\n]+$")
check(linked and linked:find("OVERWORLD",1,true) and linked:find("Rookie Training",1,true) and not linked:find("stays in the Hall",1,true),
 "Linked Hall Rules still advertise a same-place preview")
local tab=tabs.Quests
check(live and tab.NextSelectionDown==live and live.NextSelectionUp==tab,"Rules direction misses travel")
local previous=live
renderRules()
check(live~=previous and not previous.NextSelectionUp and tab.NextSelectionDown==live,"Redraw retained old travel link")
previous=live
closeMenu()
check(not tab.NextSelectionDown and not previous.NextSelectionUp,"Close retained travel link")
modal.Visible=true
renderRules()
remote=nil
previous=live
renderRules()
check(not live and not tab.NextSelectionDown and not previous.NextSelectionUp,"Unavailable remote retained travel link")
print("PASS Hall rules, down/up directions, redraw, close, and missing remote")
Config.ResonanceLayout.Duel={level=30,duration=60}
local width=400
academy.compactMenu=false
academy.menuContentWidth=function()return width end
local commands={}
duelRemote={Parent=remotes,FireServer=function(_,command,token)table.insert(commands,{command,token})end}
remote={Parent=remotes}
renderRules()
local travel=tab.NextSelectionDown
check(travel.Name=="WorldTravel" and travel.NextSelectionDown==live and live.Name=="FindDuel","Duel stole the travel slot")
live.callback()
check(#commands==1 and commands[1][1]=="join" and not commands[1][2],"Initial match request")
data.hallCard={phase="offer",token=42,opponent="Partner"}
renderRules()
local offer=table.concat(cards," ")
local _,mentions=offer:gsub("Both players","")
check(mentions==1,"Show duel consent guidance once")
check(offer:find("Best of 3",1,true) and offer:find("60s rounds",1,true) and offer:find("No boosts or rewards",1,true),"Duel rules missing")
local ready=tab.NextSelectionDown.NextSelectionDown
check(ready.Name=="AcceptDuel" and ready.NextSelectionDown==live and live.Name=="LeaveDuel","Duel consent focus")
ready.callback()
check(#commands==2 and commands[2][1]=="ready" and commands[2][2]==42,"Duel consent token")
data.hallCard={phase="live",token=43,active=true,opponent="Partner",score=0,other=0}
ready.callback()
check(#commands==2,"Stale consent reached server")
renderRules()
check(tab.NextSelectionDown.NextSelectionDown==live and live.Name=="LeaveDuel","Active duel lacks exit")
check(not table.concat(cards," "):find("Both players",1,true),"Active duel kept pre-match instructions")
live.callback()
check(#commands==3 and commands[3][1]=="leave" and commands[3][2]==43,"Duel exit token")
data.hallCard=nil;academy.compactMenu=true;academy.homeButton={}
width=600
renderRules()
local join=academy.homeButton.NextSelectionDown
check(join.Name=="FindDuel" and join.NextSelectionRight.Name=="WorldTravel" and join.NextSelectionRight.NextSelectionLeft==join,"Horizontal dual action focus")
for _,blocker in {"Mic or Voice Mastery needed","Return to cyan spawn","Wait for combat to clear"} do
 data.hallDuelBlocker=blocker
 renderRules()
 check(live.Interactable==false and not live.Selectable and printed[#printed]==blocker,"Missing first duel blocker")
 live.callback()
 check(#commands==3 and academy.homeButton.NextSelectionDown.Name=="WorldTravel","Blocked duel interfered with travel")
end
print("PASS Hall duel menu, focus, consent, stale action and early exit")
'''
MAP_RENDER=r'''
local function renderMap()
 live=nil
'''
MAP_CHECKS=r'''
end
local tab=tabs.Map
local portal=remote
remote=nil
renderMap()
check(not live and not tab.NextSelectionDown,"Map without travel changed controller navigation")
remote=portal
remote.Parent=remotes
tab.NextSelectionLeft=tabs.Shop
tab.NextSelectionRight=tabs.Settings
for _,view in ipairs({{720,false,550},{380,false,650},{485,true,162},{440,true,200}}) do
 layout(table.unpack(view))
 for _,candidate in tabs do
  check(candidate.Position.Y.Offset<=tab.Position.Y.Offset,"Map Down would bypass a lower tab")
 end
 local previous=live
 renderMap()
 check(live and tab.NextSelectionDown==live and live.NextSelectionUp==tab,"Map direction misses travel")
 check(tab.NextSelectionLeft==tabs.Shop and tab.NextSelectionRight==tabs.Settings,"Map travel changed adjacent navigation")
 check(not previous or not previous.NextSelectionUp,"Map redraw retained old travel link")
end
local previous=live
closeMenu()
check(not tab.NextSelectionDown and not previous.NextSelectionUp,"Map close retained travel link")
modal.Visible=true
renderMap()
remote=nil
previous=live
renderMap()
check(not live and not tab.NextSelectionDown and not previous.NextSelectionUp,"Map remote removal retained travel link")
print("PASS mocked Map focus wiring across layouts, redraw, close, and missing remote")
'''
def run(c, hall=False, hall_travel=True):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:p=Path(f.name)
 try:
  p.write_text(build(c,hall,hall_travel),encoding='utf-8')
  return subprocess.run(['luau',str(p)],text=True,capture_output=True,timeout=15)
 finally:p.unlink()
if __name__=='__main__':
 out=run(source);print(out.stdout,end='');assert out.returncode==0,out.stderr
 for hall_travel in (False,True):
  out=run(source,hall=True,hall_travel=hall_travel);print(out.stdout,end='');assert out.returncode==0,out.stderr

 if '--negative-controls' in sys.argv:
  cases=[('shape("EmitterInk",2,5,6,11,ink,-18,2)','shape("EmitterInk",1,5,6,11,ink,-18,2)','Rotated glyph outside slot'),('icon.Visible=fits','icon.Visible=false','Incorrect fit fallback'),('padding.PaddingRight=UDim.new(0,fits and (width-total)/2 or 0)','padding.PaddingRight=UDim.new(0,0)','Icon/text group outside padded bounds'),('name=="Screams" and "BEAMS"','name=="Screams" and "WRONG"','Tab label changed'),('academy.tabIcon(tabs[name],name)','academy.tabIcon(tabs[name],"Shop")','Duplicate semantic silhouette'),('icon.Interactable=false','icon.Interactable=true','Icon intercepts input'),(' local fits=width>=total+16',' local fits=width>=total+16;Instance.new("Frame")','Layout allocated new icons'),('shortLandscape and width>=500','shortLandscape and width>=620','Wrong compact tab row count')]
  cases.extend([
   ('viewport.Y/scale<=550','viewport.Y/scale<550','Compact card width not restored'),
   ('micro and -54 or -64','micro and -54 or -90','Compact pane height'),
   ('micro and 48 or 54','micro and 44 or 54','Close overlaps compact card'),
   ('not academy.dailyLayout and not compact end','not academy.dailyLayout end','Tab competes with compact pane'),
   ('math.floor((viewport.X-24)/scale)','math.floor(viewport.X-24)','Enlarged menu spilled horizontally'),
   (' or selected=="Settings" or selected=="Screams" or selected=="Map"',' or selected=="Screams" or selected=="Map"',
    'Height-only resize kept the compact settings'),
   (' or selected=="Map" or (selected=="Shop" and ShopUI.FeatureLayout',' or (selected=="Shop" and ShopUI.FeatureLayout',
    'Height-only resize kept the compact map'),
   (' or selected=="Screams" or selected=="Map" or (selected=="Shop" and ShopUI.FeatureLayout',' or selected=="Map" or (selected=="Shop" and ShopUI.FeatureLayout',
    'Height-only resize kept the compact Beam preview'),
   ('if width~=lastLayoutWidth or sidebarChanged or content.Size.X.Offset~=previousContentOffset','if width~=lastLayoutWidth',
    'Rotation did not reflow content'),
  ])
  for old,new,message in cases:
   assert old in source,old
   out=run(source.replace(old,new));assert out.returncode and message in out.stderr,(message,out.stdout,out.stderr)
  out=run(source.replace('if academy.hideMap then table.remove','if false then table.remove'),hall=True)
  assert out.returncode and 'Hall registered a Map tab' in out.stderr,out.stderr
  audio_guard='if not Config.ResonanceLayout then\n   setting("Volume"'
  assert audio_guard in source
  out=run(source.replace(audio_guard,audio_guard.replace('not Config.ResonanceLayout','true')),hall=True)
  assert out.returncode and 'Hall exposed City Audio' in out.stderr,out.stderr
  rules_mutations=[
   ('and (Config.ResonanceTravel and "DUELS & TRAVEL" or "RULES")','and "RULES"','Hall tab label did not match travel availability'),
   ('behind spawn','nearby','Missing combat gate or obsolete channel text'),
   ('unlock 10s after combat','unlock 5s after combat','Missing combat gate or obsolete channel text'),
   ('Rookie Training sign','marker','Missing solo training landmark'),
   ('PvP past the cyan line once your spawn shield ends.','Fight on the floor.','Hall Rules lack combat guidance'),
   ('or " Preview stays in the Hall."','or "Go now."','Hall Rules describe the wrong travel mode'),
   ('academy.worldTravelButton(button,tabs.Quests)', 'nil', 'Hall travel button in wrong mode'),
   ('tab.NextSelectionDown=control','tab.NextSelectionDown=nil','Rules direction misses travel'),
   ('control.NextSelectionUp=tab','control.NextSelectionUp=nil','Rules direction misses travel'),
   ('if academy.clearWorldTravelFocus then academy.clearWorldTravelFocus() end\n mapDot=nil','mapDot=nil','Redraw retained old travel link'),
   ('if academy.clearWorldTravelFocus then academy.clearWorldTravelFocus() end\n academy.beamIllustration=nil','academy.beamIllustration=nil', 'Close retained travel link'),
  ]
  for old,new,message in rules_mutations:
   assert old in source,old
   out=run(source.replace(old,new,1),hall=True)
   assert out.returncode and message in out.stderr,out.stderr
  map_mutations=[
   ('academy.worldTravelButton(button,tabs.Map)','academy.worldTravelButton(button,tabs.Shop)','Map direction misses travel'),
   ('control.NextSelectionUp=tab','control.NextSelectionUp=nil','Map direction misses travel'),
   ('if academy.clearWorldTravelFocus then academy.clearWorldTravelFocus() end\n mapDot=nil','mapDot=nil','Map redraw retained old travel link'),
  ]
  for old,new,message in map_mutations:
   assert old in source,old
   out=run(source.replace(old,new))
   assert out.returncode and message in out.stderr,out.stderr
  print(f'PASS {len(cases)+2+len(rules_mutations)+len(map_mutations)} menu icon negative controls')
