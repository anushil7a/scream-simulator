"""Actual guide layout sizing and wiring. Not native UI or text-raster evidence."""
from pathlib import Path
import subprocess
import tempfile

root=Path(__file__).resolve().parents[1]
s=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
a=s.index('function academy.portraitRail(');b=s.index('local function menuKey()',a)
code='local academy={}\n'+s[a:b]+r'''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
for _,viewport in ipairs({{844,390},{667,375},{640,350},{1280,360}})do
 local x,y,w,h,compact=academy.guideLayout({X=viewport[1],Y=viewport[2]},true,160)
 check(compact and x and y and w and h,'short landscape hid navigation status')
 check(x>=264 and x+w<=viewport[1]-182,'landscape overlaps HUD or minimap reserve')
 check(y>=46 and y+h<=math.min(96,viewport[2]-249),'status overlaps top zone or touch TALK lane')
 check(w>=194 and h>=44,'status/clear tap area too small')
end
local x,y,w,h,compact=academy.guideLayout({X=390,Y=844},true,160)
check(x==16 and y==216 and w==290 and h==62 and compact==false,'portrait guide moved')
local a,b,c,d,e=academy.guideLayout({X=1280,Y=720},false,64)
check(a==16 and b==120 and c==290 and d==62 and e==false,'desktop guide moved')
check(not academy.guideLayout({X=320,Y=315},true,160),'cramped viewport should use clear in menu')
for _,view in ipairs({{529,242},{541,239},{567,241},{567,280},{600,314},{784,296},{567,315},{587,345}})do
 local width,height=view[1],view[2]
 local left,top,cardWidth,cardHeight,shared,center=academy.trackerLayout({X=width,Y=height},true,160)
 check(left>=math.ceil(width*.4)+8,'Tracker enters thumbstick lane')
 check(left+cardWidth<=width-103,'Tracker enters Jump lane')
 check(top>=height-91,'Tracker enters combat lane')
 check(top+cardHeight<=height-12,'Tracker crosses bottom safe margin')
 check(cardWidth>=196 and cardHeight==60,'Compact objective has no room for timer/Guide')
 check(shared,'Short touch route cannot use the idle objective lane')
 check(center,'Center tracker did not request its own meter layout')
end
for _,view in ipairs({{388,704,true,160},{567,346,true,160},{1024,768,false,64},{320,240,true,160}})do
 local left,top,w,h=academy.trackerLayout({X=view[1],Y=view[2]},view[3],view[4])
 check(left==16 and top==view[4] and w==290 and h==50,'Layout changed outside verified compact lane')
end
for _,width in ipairs({510,567,587,588})do
 local viewport={X=width,Y=241}
 local left,top,w,h,shared=academy.trackerLayout(viewport,false,160)
 check(shared and left==16 and top==160 and w==math.min(290,width-298) and h==60,'Short desktop tracker does not fit its rail')
 check(left+w<=width-274-8 and top+h<=viewport.Y-8,'Short desktop tracker crosses combat or screen bounds')
end
for _,viewport in ipairs({{X=750,Y=323},{X=588,Y=315}})do
 local left,top,w,h,shared=academy.trackerLayout(viewport,true,160)
 check(shared and left+w+8<=viewport.X-274 and top+h<=viewport.Y-102,'Landscape phone tracker cannot share its clear rail')
end
local _,_,_,_,_,tooNarrow=academy.trackerLayout({X=587,Y=315},true,160)
local _,phoneY=academy.trackerLayout({X=317,Y=510},true,214,212)
check(phoneY+50<=212-14 and 212+24+30+4<=315,'Phone objective must clear the reticle and target')
local _,normalY=academy.trackerLayout({X=398,Y=775},true,160,344)
check(normalY==160,'Clear portrait tracker moved unnecessarily')
for _,screen in ipairs({{310,500,219},{318,509,226},{346,550,242},{374,608,275},{387,720,331}}) do
 local w,h,cross=table.unpack(screen)
 for _,active in ipairs({true,false}) do
  local x,y,width,height,share=academy.trackerLayout({X=w,Y=h},true,234,cross,active)
  check(x==14 and y>=148 and y+height<=cross-14,'Portrait objective intrudes into the crosshair')
  check(x+width+8<=w-78 and width>=210,'Portrait objective covers Invite or Daily')
  check(height>=(active and 56 or 48) and share,'Portrait objective loses progress or the Clear button')
 end
end
local _,_,_,_,_,tooLow=academy.trackerLayout({X=750,Y=323},true,178)
check(tooNarrow and tooLow,'Landscape phone sharing ignores the combat and touch lanes')
local _,_,_,_,talkOverlaps=academy.trackerLayout({X=588,Y=400},true,160)
check(not talkOverlaps,'Landscape guide clear button overlaps Talk on taller narrow screens')
local meter={RecentAmplitude={}}
local function meterLayout(w,h,touch)
 local viewport={X=w,Y=h}
 local trackerY=160
 local trackerX,_,_,_,_,centerTracker=academy.trackerLayout(viewport,touch,trackerY)
 local UDim2={fromOffset=function(x,y)return {x=x,y=y} end,new=function(_,x,_,y)return {x=x,y=y} end}
 academy.VoiceReactor={Layout=function()return 230,84 end}
 __METER_LAYOUT__
 return trackerX
end
local centerX=meterLayout(567,315,true)
check(meter.Position.x==14 and meter.Position.y==164 and meter.Position.x+meter.Size.x+8<=centerX
 and meter.Size.y==56 and not meter.RecentAmplitude.Visible,'Slim meter overlaps the center tracker or cannot fit its history')
meterLayout(750,323,true)
check(meter.Position.x==-115 and meter.Position.y==-96 and meter.Size.y==84 and meter.RecentAmplitude.Visible,
 'Full meter did not restore after resize')
local function visibility(active,selected,paused,touch,view,selection,routeStatus,preview,fighterReady,progress,voice,marPosition,preferredInput,earlyReach,hideQuestHUD)
 academy.hideQuestHUD=hideQuestHUD
 local Config={ResonanceLayout=preview and {} or nil}
 local Enum={PreferredInput={Touch='touch',Gamepad='pad'}}
 local UIS={PreferredInput=preferredInput or (touch and 'touch' or 'keyboard')}
 local viewport=view or (touch and {X=750,Y=323} or {X=567,Y=241})
 local showQuest,gameplayVisible=true,not paused
 local data={activeQuest=type(active)=='string' and active or active and 'sprint' or nil,combatChallenges={fighters=progress}}
 local sustainedControl=voice and {armed=voice.armed,attack=voice.attack,
  gate={needsQuiet=voice.quiet,onset=voice.onset or 0},
  unconfirmedUntil=voice.retry and (os.clock()+10) or nil}
 local voiceCooldown=voice and voice.cooldown or 0
 data.micReady=voice and voice.ready
 data.voiceStatus=voice and voice.status
 data.availableQuests=voice and voice.unlocked
 local windowFocused=not voice or not voice.inactive
 local function beamBlocked()return voice and voice.blocked end
 local function voiceEligibilityHint()return nil,voice and voice.muted end
 academy.trainingNeedsCloser=function()return voice and voice.far end
 academy.trainingWarning=voice and voice.strike or false
 local protectionRemaining=voice and voice.protected and 1 or 0
 local p={Character={}}
 __ARRIVAL__
 local devPanel={Visible=false}
 local function offset(x,y)return {X={Offset=x},Y={Offset=y}}end
 local UDim2={fromOffset=offset}
 local left,top,w,h,shared=academy.trackerLayout(viewport,touch,160)
 local tracked={Text='Boardwalk Dash\nRun east\n0/1 · 90s left',Position=offset(left,top),Size=offset(w,h)}
 academy.guideMayUseTracker=shared
 academy.guidePanel={}
 academy.guideText={}
 academy.guideTarget=selected and {label=selection and selection.id=='hall_portal' and 'PvP Arena Portal' or 'Training courtyard',
  action=selection and selection.id=='sprint' and 'RaceStart' or nil} or nil
 academy.guideSelection=selection
 academy.residentPosition=marPosition
 academy.trainingGuideFighter=fighterReady~=nil and {Parent={},GetAttribute=function()return fighterReady end} or nil
 academy.trainingGuideTarget=academy.guideTarget
 academy.trainingGuideReadiness=earlyReach and true or nil
 academy.trainingReachSelection=earlyReach and selection or nil
 academy.trainingReachCharacter=earlyReach and p.Character or nil
 academy.guide={GetStatus=function()return routeStatus or 'Follow the markers',42,'N' end}
 academy.trainingGuideButton={}
 academy.canGuideTraining=function()return not active and not selected end
 -- The committed counter strip is exercised separately by damage_readout.
 academy.focusCounter=function()end
 local zone={}
 __SHARED_RAIL__
 return tracked.Visible,academy.guidePanel.Visible,academy.trainingGuideButton.Visible,academy.guideText.Text
end
local track,route,guide,text=visibility(false,true)
check(route and not track and not guide and text=='Training courtyard\nFollow markers · 42 studs N','Selected route does not replace idle progress')
track,route,guide=visibility(true,true)
check(track and not route and not guide,'Selected route covered an active quest timer')
track,route,guide=visibility(false,false)
check(track and not route and guide,'Clearing a route did not restore the idle Guide button')
track,route,guide=visibility(false,true,true)
check(not track and not route and not guide,'Selected route remained over a modal')
track,route,guide,text=visibility(false,true,false,true)
check(route and not track and not guide and text=='Training courtyard\nFollow markers · 42 studs N','Selected route hidden on landscape phone')
track,route,guide=visibility(true,true,false,true)
check(track and not route and not guide,'Landscape phone route covered active quest status')
track,route,guide,text=visibility(false,true,false,true,{X=529,Y=242})
check(route and not track and not guide and text=='Training courtyard\nFollow markers · 42 studs N','Short touch route disappeared after Guide')
track,route,guide=visibility(true,true,false,true,{X=529,Y=242})
check(track and not route and not guide,'Short touch route covered an active quest timer')
local training={kind='place',id='training'}
for _,size in {{X=1280,Y=720},{X=667,Y=375},{X=529,Y=242}} do
 local _,shown,_,warning=visibility(false,true,false,true,size,{kind='boss',id='conductor'},'Jump the chain')
 check(shown and warning=='Jump the chain\nWater kills','Chain warning lost to a misleading distance or cue')
end
local _,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Arrived',false,true)
check(arrival=='Hit the fighter to spar\nFighters 0/3','Training arrival does not teach the first action')
_,_,_,arrival=visibility(false,true,false,true,{X=667,Y=375},training,'Arrived',false,true)
check(arrival=='Hit the fighter to spar','Compact training arrival carries stale distance or heading')
_,_,_,arrival=visibility(false,true,false,true,{X=666,Y=316},training,'Arrived',false,false,1)
check(arrival=='Fighter recovering\nFighters 1/3','Recovery or progress is missing on the shared tracker')
_,_,_,arrival=visibility(false,true,false,true,{X=666,Y=316},training,'Arrived',false,nil,1)
check(arrival=='Sparring pad\nFighters 1/3','An unobserved fighter was reported alive or recovering')
_,_,_,arrival=visibility(false,true,false,true,{X=666,Y=316},training,'Arrived',false,true,1)
check(arrival=='Hit the fighter to spar\nFighters 1/3','A returned fighter did not restore the action')
_,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Follow the markers')
check(arrival=='Training courtyard\nFollow markers · 42 studs N','Unconfirmed fighter cut short the training route')
_,_,_,arrival=visibility(false,true,false,false,{X=1280,Y=720},training,'Follow the markers',false,true,0,nil,nil,nil,true)
check(arrival=='Training courtyard\nHit the fighter to spar','Regular guide kept directions for a reachable fighter')
_,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Finding a route',false,true,0,{ready=true},nil,nil,true)
check(arrival=='Training courtyard\nFinding a route · 42 studs N','Unresolved route reused a stale spar cue')
_,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},{kind='place',id='gardens'},'Arrived',false,true)
check(arrival=='Training courtyard\nArrived · 42 studs N','Another destination showed fight instructions')
_,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},{kind='quest',id='training'},'Arrived',false,true)
check(arrival=='Training courtyard\nArrived · 42 studs N','Another guide type showed fight instructions')
local portal={kind='place',id='hall_portal'}
local _,_,_,portalArrival=visibility(false,true,false,false,{X=1280,Y=720},portal,'Arrived')
check(portalArrival=='PvP Arena Portal\nHold F at the portal','Full portal guide omits the keyboard hold')
_,_,_,portalArrival=visibility(false,true,false,true,{X=667,Y=375},portal,'Arrived')
check(portalArrival=='Hold the portal prompt','Compact portal panel omits the touch hold')
_,_,_,portalArrival=visibility(false,true,false,true,{X=667,Y=375},portal,'Arrived',nil,nil,nil,nil,nil,'pad')
check(portalArrival=='Hold X/Square at the portal','Controller portal guide omits the hold on a touch-capable device')
_,_,_,portalArrival=visibility(false,true,false,true,{X=667,Y=375},portal,'Arrived',nil,nil,nil,nil,nil,'keyboard')
check(portalArrival=='Hold F at the portal','Preferred keyboard received the touch instruction')
_,_,_,portalArrival=visibility(false,true,false,false,{X=1280,Y=720},portal,'Follow the markers')
check(portalArrival=='PvP Arena Portal\nFollow markers · 42 studs N','Portal cue replaced active directions')
local mar={kind='mar',id='gardens'}
_,_,_,arrival=visibility(false,true,false,false,{X=1280,Y=720},mar,'Arrived')
check(arrival=='Training courtyard\nLook for Mar Soler','Garden fallback fails to identify the quest giver')
_,_,_,arrival=visibility(false,true,false,true,{X=667,Y=375},mar,'Arrived',nil,nil,nil,nil,{})
check(arrival=='Talk to Mar Soler','Live Mar arrival lacks the next action')
for _,case in ipairs({{'garden','Use the Water prompt'},{'beach','Use the Collect prompt'},{'delivery','Use the order prompt'},{'crowd','Hit 3 NPCs in one beam'},{'sprint','Use the Start 25s dash prompt'}}) do
 local id,expected=case[1],case[2]
 _,_,_,arrival=visibility(id,true,false,false,{X=1280,Y=720},{kind='quest',id=id},'Arrived')
 check(arrival=='Training courtyard\n'..expected,'Active '..id..' arrival lacks its interaction')
 _,_,_,arrival=visibility(false,true,false,false,{X=1280,Y=720},{kind='quest',id=id},'Arrived')
 check(arrival=='Training courtyard\nArrived · 42 studs N','Inactive '..id..' guide incorrectly prompted a quest action')
 _,_,_,arrival=visibility(id,true,false,false,{X=1280,Y=720},{kind='quest',id=id},'Follow the markers')
 check(arrival=='Training courtyard\nFollow markers · 42 studs N','Interaction guidance replaced '..id..' directions before arrival')
end
for _,case in ipairs({
 {{ready=false,armed=false},'Check the Beams button'},
 {{ready=false,armed=false,status='denied'},'No voice? Quests → Guide to Mar'},
 {{ready=false,armed=false,status='denied',unlocked={garden=true}},'Check the Beams button'},
 {{ready=false,armed=false,status='unavailable'},'Check the Beams button'},
 {{ready=false,armed=false,status='denied',strike=true},'Move or dodge'},
 {{ready=true,armed=false,blocked=true},'Check the Beams button'},
 {{ready=true,armed=false,blocked=true,protected=true},'Wait for spawn shield'},
 {{ready=true,armed=true,muted=true},'Check the Beams button'},
 {{ready=true,armed=true,inactive=true},'Check the Beams button'},
 {{ready=true,armed=false},'Tap Beams to turn attacks on'},
 {{ready=true,armed=true,quiet=true},'Go quiet, then speak'},
 {{ready=true,armed=true,quiet=true,cooldown=3},'Wait for cooldown'},
 {{ready=true,armed=true,retry=true},'Go quiet, then speak'},
 {{ready=true,armed=true,attack={}},'Starting beam…'},
 {{ready=true,armed=true,attack={acknowledged=true}},'Keep aiming. Go quiet to stop.'},
 {{ready=true,armed=true,onset=.1},'Keep speaking'},
 {{ready=true,armed=true,far=true},'Move closer to the fighter'},
 {{ready=true,armed=true,strike=true},'Move or dodge'},
 {{ready=true,armed=true,strike=true,attack={acknowledged=true}},'Move or dodge'},
 {{ready=true,armed=true,strike=true,protected=true},'Wait for spawn shield'},
 {{ready=true,armed=true},'Aim at the fighter and speak'},
})do
 _,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Arrived',false,true,1,case[1])
 check(arrival==case[2]..'\nFighters 1/3','Regular guide did not reflect automatic beam availability: '..case[2])
end
for _,case in ipairs({{'pad','Press RB/R1 to turn Beams on'},{'keyboard','Press E to turn Beams on'}}) do
 _,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Arrived',false,true,1,{ready=true,armed=false},nil,case[1])
 check(arrival==case[2]..'\nFighters 1/3','Touch capability replaced preferred '..case[1]..' beam control')
end
_,_,_,arrival=visibility(false,true,false,true,{X=529,Y=242},training,'Arrived',false,false,1,{ready=false})
check(arrival=='Fighter recovering\nFighters 1/3','Voice availability overrode fighter recovery')
track,route,guide=visibility(false,false,false,true,{X=666,Y=316},nil,nil,true)
check(not track and not guide,'Arena preview displayed the city training tracker')
track,route,guide=visibility(true,true,false,true,nil,{kind='quest',id='sprint'},nil,nil,nil,nil,nil,nil,nil,nil,true)
check(not track and not route and not guide,'Hidden quest HUD still displays progress or its route card')
track,route,guide=visibility(true,false)
check(track and not route and not guide,'Quest HUD did not restore')
print('PASS '..checks..' navigation layout checks; no native rendering claim')
'''
start=s.index(' local guideUsesTracker=false')
visibility_guard=s[s.index(' local guideVisible='):s.index(' academy.compactObjective.Visible=academy.shortObjective and')]
stop=s.index(' local now=workspace:GetServerTimeNow();local protected=',start)
code=code.replace('__SHARED_RAIL__',visibility_guard+s[start:stop])
start=s.index('function academy.trainingArrival(')
arrival_source=s[start:s.index('function academy.compactObjectiveText(',start)]
solo_labels=s[s.index('academy.soloTasks='):s.index('function academy.idleChoice(')]
resident_stops=s[s.index('academy.residentStops='):s.index('function academy.resolveGuide(')]
code=code.replace('__ARRIVAL__',solo_labels+resident_stops+arrival_source)
start=s.index(' local meterWidth,meterHeight=')
stop=s.index(' local testBottom=',start)
code=code.replace('__METER_LAYOUT__',s[start:stop])
start=s.index('academy.clearGuide=function(')
clear_guide=s[start:s.index('function academy.resolveGuide(',start)]
start=s.index('function academy.isPlayerQuest(')
player_quest=s[start:s.index('function academy.starterCoinAction(',start)]
start=s.index('academy.compactObjective=button(')
compact_ui=s[start:s.index('\nacademy.guideMenu=',start)]
reach_start=s.index('function academy.trainingCourtReadiness(')
reach_source=s[reach_start:s.index('function academy.trainingArrival(',reach_start)]
compact_ui=compact_ui.replace(reach_source,'')
start=s.index(' academy.compactObjective.Visible=academy.shortObjective and')
compact_render=visibility_guard+s[start:s.index('\n local guideUsesTracker=false',start)]
start=s.index(' local trainingTop=academy.trainingTopObjective(viewport,touch)')
layout_key=s[start:s.index(' if layoutChanged then conversationView.layout(viewport) end',start)]
start=s.index('function academy.tabletPvpTopbar()')
tablet_status_layout=s[start:s.index('function academy.layoutDamageBadge(',start)]
code+=r'''
do
local top,shop,questsToggle={},{},{}
academy.passesToggle={}
local data={training='Rookie',quests={},combatChallenges={fighters=1}}
data.level=1
local boss={GetAttribute=function(_,name)if name=="BossHealth" then return 350 end end}
local workspace={FindFirstChild=function(self,name)if name=='aurelia' then return boss end return self end}
academy.bossDisplayPhase=function(model)assert(model==boss);return 'Moving' end
local sustainedControl
local voiceCooldown=0
local protectionRemaining=0
local windowFocused=true
local function beamBlocked()return false end
local function voiceEligibilityHint()return nil,false end
local quests={sprint={id='sprint',goal=3},garden={id='garden',goal=3},beach={id='beach',goal=6},delivery={id='delivery',goal=1}}
local Config={CompactCity=true,GetQuest=function(id)return quests[id] end}
local Enum={PreferredInput={Touch='touch',Gamepad='pad'},ScreenInsets={TopbarSafeInsets='topbar'}}
local UIS={PreferredInput='touch'}
Config.VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local measuredDistance=10
local fighterRoot={Position=setmetatable({},{__sub=function()return {Magnitude=measuredDistance}end})}
local root={}
local p={Character={FindFirstChild=function()return root end}}
local function previewAttackOrigin()return {} end
local tabletInset
local aimGui={AbsolutePosition={X=0,Y=0},AbsoluteSize={X=900,Y=500}}
local GuiService={MenuIsOpen=false,GetInsetArea=function()return tabletInset end}
local modal,devPanel,conversationPanel={},{},{}
local gold={}
local showQuest=true
local tracked={Text='Only draw this once state arrives'}
local function toggleTab(tab,reset,focus)check(tab=='Quests' and reset and focus==data.activeQuest,'Compact quest opened the wrong task');modal.Visible=true end
local function button(_,_,_,size,pos,callback)return {Size=size,Position=pos,Activated=callback}end
local UDim2={fromOffset=function(x,y)return {x=x,y=y}end,new=function()return {}end}
academy.surface=function()end
academy.canGuideTraining=function()return not data.activeQuest and not academy.guideSelection end
academy.selectGuide=function(kind,id)check(kind=='place' and id=='training','Compact Guide picked the wrong route');academy.guideSelection={kind=kind,id=id}end
academy.useIdleOffer=function() academy.selectGuide('place','training') end
local status='Follow the markers'
local guideClears=0
academy.guidePanel={Visible=true}
local nextCue=nil
academy.guide={GetStatus=function(_,show)return status,nil,nil,show and nextCue end,Clear=function()guideClears+=1 end}
''' + clear_guide + player_quest + compact_ui + '\n' + tablet_status_layout + r'''
local function refresh(gameplayVisible)
''' + compact_render + r'''
 if academy.compactObjective.Visible then academy.refreshCompactObjective(false,voiceCooldown,nil,protectionRemaining>0) end
end
academy.layoutObjectiveNav({X=492,Y=150},true,true)
local b=academy.compactObjective
check(top.Position.y==0 and shop.Size.x>=45 and b.Size.x==104 and b.Size.y==44,'Compact navigation lacks a safe touch row')
local passes=academy.passesToggle
check(passes.Size.x>44 and passes.Size.y>44 and passes.Position.x==shop.Size.x+6,'Passes touch target or Menu clearance was lost')
check(b.Position.x>=passes.Position.x+passes.Size.x+6 and questsToggle.Position.x>=b.Position.x+52+6,'Compact objective overlaps a navigation sibling')
check(top.Position.x+questsToggle.Position.x+questsToggle.Size.x<492-246,'Compact navigation overlaps the action stack')
academy.layoutObjectiveNav({X=480,Y=150},true,true)
check(questsToggle.Size.x>=44 and questsToggle.Size.y>=44 and top.Position.x+questsToggle.Position.x+questsToggle.Size.x<480-246,
 'Narrow navigation overlaps the action stack or loses its touch target')
academy.layoutObjectiveNav({X=448,Y=150},true,true)
check(top.Position.x+questsToggle.Position.x+questsToggle.Size.x<=232
 and top.Position.x+b.Position.x+b.Size.x<=232,'Narrow touch navigation crosses the left rail')


refresh(true);check(b.Visible and b.Text=='ROOKIE GUIDE\n1/3 fighters','Compact idle objective lost the first-spar goal')
do
 local clicked
 local defaultAction=academy.useIdleOffer
 academy.useIdleOffer=function(source)check(source==b,'Wrong compact offer source');clicked=academy.idleOffer end
 academy.nickRetryText=function()return 'RETRY\n1/4 gates' end
 for _,offer in ipairs({'mar','garden','beach','pau','delivery','runner','sprint','setup','retry'}) do
  academy.idleOffer=offer
  for _,tight in ipairs({false,true}) do
   academy.refreshCompactObjective(tight)
   local expected=({mar='Mar',garden='Garden',beach='Beach',retry='RETRY',pau='Pau',delivery='Coffee',runner='Runner',sprint='Dash',setup='Solo'})[offer]
   check(b.Text:lower():find(expected:lower(),1,true) and not b.Text:find('Rookie'),'Compact helper missing '..offer)
   clicked=nil;b.Activated();check(clicked==offer,'Compact offer not clickable')
  end
 end
 academy.useIdleOffer=defaultAction
 academy.idleOffer=nil;academy.refreshCompactObjective(false)
 academy.walkupCue="AIM & SPEAK";academy.refreshCompactObjective(true)
 check(b.Text=="Aim\nSpeak\nGUIDE","Short pad cue lost aim, speak or Guide")
 academy.walkupCue="RB/R1 · BEAMS";academy.refreshCompactObjective(false)
 check(b.Text=="RB/R1 · BEAMS\nGUIDE","Walk-up cue lost controller input")
 academy.walkupCue=nil
end
for _,name in ipairs({'Rookie','Brawler','Elite'})do
 data.training=name;academy.refreshCompactObjective(true)
 check(b.Text==name..'\nGUIDE\n1/3' and b.Size.x==52 and b.Size.y==46,
  'Tight idle training guide lost the named destination')
end
data.training='Rookie'
academy.refreshCompactObjective(true)
b.Activated();refresh(true)
check(b.Text=='FOLLOW GUIDE\n1/3 · Clear','Compact training route missing progress or Clear')
academy.refreshCompactObjective(true);check(b.Text=='CLEAR\nEn route\n1/3','Tight row concealed the active route clear action')
nextCue='Ahead left'
refresh(true);check(b.Text=='Ahead left\n1/3 · Clear','Compact route lost direction')
academy.refreshCompactObjective(true);check(b.Text=='CLEAR\nFwd L\n1/3','Tight route lost direction')
nextCue=nil
academy.trainingGuideFighter={Parent={},GetAttribute=function()return true end}
academy.guideTarget={label='Rookie Training'}
academy.trainingGuideTarget=academy.guideTarget
academy.trainingGuideReadiness=true
academy.trainingReachSelection=academy.guideSelection
academy.trainingReachCharacter=p.Character
refresh(true);check(b.Text=='HIT TO SPAR\n1/3 · Clear','Short guide kept directions for a reachable fighter')
academy.guideSelection={kind='place',id='training'}
refresh(true);check(b.Text=='FOLLOW GUIDE\n1/3 · Clear','Replaced selection reused a stale spar cue')
academy.trainingReachSelection=academy.guideSelection
academy.trainingReachCharacter={}
refresh(true);check(b.Text=='FOLLOW GUIDE\n1/3 · Clear','Respawn reused a stale spar cue')
academy.trainingReachCharacter=p.Character
academy.trainingGuideFighter.Parent=nil
refresh(true);check(b.Text=='FOLLOW GUIDE\n1/3 · Clear','Unloaded fighter reused a stale spar cue')
academy.trainingGuideFighter.Parent={}
academy.guideTarget={label='Brawler Training'}
refresh(true);check(b.Text=='FOLLOW GUIDE\n1/3 · Clear','Changed tier reused a stale spar cue')
status='Arrived'
refresh(true);check(b.Text=='SPARRING PAD\n1/3 · Clear','Changed tier reused the old actor at arrival')
status='Follow the markers'
academy.guideTarget=nil
academy.trainingGuideTarget=nil
academy.trainingGuideReadiness=nil
academy.trainingReachSelection=nil
academy.trainingReachCharacter=nil
status='Jump the chain'
academy.guideSelection={kind='place',id='district_conductor'}
refresh(true);check(b.Text=='Jump the chain\nWater kills\nClear guide','Compact guide lost the chain warning')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nWater\nkills','Tight guide lost the water warning')
status='Arrived'
academy.guideSelection={kind='place',id='hall_portal'}
refresh(true);check(b.Text=='Clear guide\nHold prompt','Compact portal objective omits the touch hold')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nHold\nprompt','Tight portal objective omits the touch hold')
UIS.PreferredInput='pad';refresh(true)
check(b.Text=='Clear guide\nHold X/Square','Compact portal objective did not update for controller')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nHold\nprompt','Tight controller portal objective omitted the hold')
UIS.PreferredInput='keyboard';refresh(true)
check(b.Text=='Clear guide\nHold F','Compact portal objective did not update for keyboard')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nHold F','Tight keyboard portal objective omitted the binding')
UIS.PreferredInput='touch'
data.activeQuest='sprint';refresh(true)
check(b.Text=='VIEW QUEST\n0/3','Portal arrival covered an active quest')
data.activeQuest=nil
academy.guideSelection={kind='place',id='training'}
academy.trainingGuideFighter={Parent={},GetAttribute=function()return true end,FindFirstChild=function()return fighterRoot end}
refresh(true)
check(b.Text=='HIT TO SPAR\n1/3 · Clear','Compact arrival lost its instruction')
sustainedControl={armed=false,gate={needsQuiet=false,onset=0,OnPower=.33}}
refresh(true)
check(b.Text=='CHECK BEAMS\n1/3 · Clear','Connecting mic did not replace the spar instruction')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nBeams\n1/3','Tight route made the voice check look like a toggle')
data.micReady=true;refresh(true)
check(b.Text=='TAP BEAMS\n1/3 · Clear','Ready but disarmed still showed the spar instruction')
protectionRemaining=1
refresh(true)
check(b.Text=='SPAWN SHIELD\n1/3 · Clear','Compact route did not explain spawn protection')
academy.refreshCompactObjective(true,voiceCooldown,nil,true)
check(b.Text=='CLEAR\nShield\n1/3','Tight route lost its shield status or Clear')
protectionRemaining=0;refresh(true)
check(b.Text=='TAP BEAMS\n1/3 · Clear','Expired shield did not restore the next action')
academy.trainingMovement='FINISH DODGE';refresh(true)
check(b.Text=='FINISH DODGE\n1/3 · Clear','Compact route lost its dodge wait instruction')
academy.trainingMovement='KNOCKDOWN'
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nDown\n1/3','Tight route lost its knockdown cue or Clear')
academy.trainingMovement=nil
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nTap ON\n1/3','Tight route lost the disarmed status or Clear')
sustainedControl.armed=true;sustainedControl.gate.needsQuiet=true;refresh(true)
check(b.Text=='GO QUIET\n1/3 · Clear','Newly armed guide invites a shot while the voice gate needs quiet')
academy.refreshCompactObjective(true,voiceCooldown)
check(b.Text=='CLEAR\nQuiet\n1/3','Tight row lost the quiet instruction or Clear')
voiceCooldown=4;refresh(true)
check(b.Text=='COOLDOWN\n1/3 · Clear','Cooldown lost precedence over the quiet cue')
academy.refreshCompactObjective(true,voiceCooldown)
check(b.Text=='CLEAR\nWait\n1/3','Tight row lost cooldown or Clear')
voiceCooldown=0;sustainedControl.gate.needsQuiet=false;refresh(true)
check(b.Text=='AIM & SPEAK\n1/3 · Clear','Ready and armed did not show the aiming and voice handoff')
academy.refreshCompactObjective(true,voiceCooldown)
check(b.Text=='Clear 1/3\nAim\nSpeak' and b.Size.x==52 and b.Size.y==46,
 'Tight training guide drops the speak instruction or loses progress and Clear')
academy.trainingWarning=true;refresh(true)
check(b.Text=='MOVE OR DODGE\n1/3 · Clear','Compact guide invited an attack during an incoming strike')
academy.refreshCompactObjective(true,voiceCooldown)
check(b.Text=='CLEAR\nDodge\n1/3','Tight guide lost the incoming strike or Clear')
academy.trainingWarning=false;refresh(true)
check(b.Text=='AIM & SPEAK\n1/3 · Clear','Training guide kept a warning after leaving the strike')
measuredDistance=21.93
refresh(true)
check(b.Text=='MOVE CLOSER\n1/3 · Clear','Compact training guide invited an out-of-range beam')
academy.refreshCompactObjective(true,voiceCooldown)
check(b.Text=='CLEAR\nCloser\n1/3','Tight route lost the approach instruction or Clear')
status='Follow the markers'
check(not academy.trainingNeedsCloser(),'Range hint appeared before arriving at training')
status='Arrived'
academy.guideSelection={kind='mar',id='gardens'};academy.residentPosition=nil
refresh(true)
check(b.Text=='Clear guide\nLook for Mar Soler','Compact Mar guide lost the fallback action')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nFind Mar','Tight Mar guide hid the fallback action')
academy.residentPosition={};academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nTalk Mar','Tight Mar guide hid the conversation action')
academy.residentPosition=nil;academy.guideSelection={kind='place',id='training'}
local quietStats=Config.VoiceCombat.Stats(1,0)
local launchStats=Config.VoiceCombat.Stats(1,.33)
local loudStats=Config.VoiceCombat.Stats(1,.85)
local resolved=(academy.trainingPreviewStats or function(stats) return stats end)
check(resolved(quietStats,0,false,true).range==launchStats.range,
 'Idle training preview used silence instead of the start threshold')
check(resolved(loudStats,.85,false,true)==loudStats,'Idle training preview clamped audible input')
check(resolved(quietStats,0,false,false)==quietStats,'City resident used a training-only range floor')
check(resolved(quietStats,0,true,true)==quietStats,'Replicated active cast used the idle range floor')
sustainedControl.attack={}
check(resolved(quietStats,0,false,true)==quietStats,'Pending cast used the idle range floor')
sustainedControl.attack=nil
measuredDistance=launchStats.range
refresh(true);check(b.Text=='AIM & SPEAK\n1/3 · Clear','An in-range fighter kept the approach instruction')
sustainedControl=nil
academy.trainingGuideFighter.GetAttribute=function()return false end;refresh(true)
check(b.Text=='FIGHTER RESTING\n1/3 · Clear','Compact arrival masked recovery')
academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nRESTING\n1/3' and b.Size.x==52 and b.Size.y==46,
 'Tight Rookie guide hid earned fighter progress while a notice was available')
data.activeQuest='sprint';data.quests.sprint={progress=2};data.questTime=37
refresh(true);check(b.Text=='VIEW QUEST\n2/3 · 37s','Compact guide covered the active quest timer')
data.questTime=120;academy.refreshCompactObjective(true);check(b.Text=='2/3\n120s' and b.Size.x==52 and b.Size.y==46,'Tight row lost quest timing or its touch target')
b.Activated();check(modal.Visible and academy.guideSelection~=nil,'Quest click cleared the selected guide')
modal.Visible=false
data.activeQuest='garden';data.questTime=0;data.quests.garden={progress=1}
academy.guideSelection={kind='quest',id='garden'};academy.guideTarget={}
status='Arrived';refresh(true)
check(b.Text=='VIEW QUEST\nWater\n1/3','Compact Garden arrival hid the Water prompt cue')
academy.refreshCompactObjective(true)
check(b.Text=='QUEST\nWater\n1/3' and b.Size.x==52 and b.Size.y==46,'Tight Garden arrival lost the cue or progress')
b.Activated();check(modal.Visible and academy.guideSelection.id=='garden','Garden cue changed the quest button action')
modal.Visible=false
status='Follow the markers';refresh(true)
check(b.Text=='VIEW QUEST\n1/3','Garden cue appeared before arrival')
status='Arrived';academy.guideTarget=nil;refresh(true)
check(b.Text=='VIEW QUEST\n1/3','Garden cue appeared without a current route target')
academy.guideTarget={};academy.guideSelection={kind='mar',id='garden'};refresh(true)
check(b.Text=='VIEW QUEST\n1/3','Unrelated Mar route replaced the active Garden cue')
for _,entry in ipairs({{'arena_assist','ArenaAssist'},{'arena','Underdog'},{'dodge','Evade'}}) do
 local id,event=table.unpack(entry)
 quests[id]={id=id,goal=3,event=event}
 data.activeQuest=id;data.quests[id]={progress=1}
 academy.guideSelection={kind='mar',id='gardens'};academy.guideTarget={}
 academy.residentPosition={}
 status='Follow the markers';refresh(true);academy.refreshCompactObjective(true)
 check(b.Text=='CLEAR\nEn route','Active PvP quest hid the selected solo route')
 status='Arrived';refresh(true);academy.refreshCompactObjective(true)
 check(b.Text=='CLEAR\nTalk Mar','Active PvP quest hid the solo route arrival')
 data.questTime=30;refresh(true)
 check(b.Text=='VIEW QUEST\n1/3 · 30s','Solo route hid an active quest timer')
 b.Activated();check(modal.Visible and academy.guideSelection.kind=='mar','Timed quest press lost its existing action')
 modal.Visible=false;data.questTime=0
 local before=guideClears
 GuiService.SelectedObject=b
 b.Activated();refresh(true)
 check(guideClears==before+1 and GuiService.SelectedObject==nil and data.activeQuest==id
  and data.quests[id].progress==1 and not modal.Visible and b.Text=='VIEW QUEST\n1/3',
  'Clearing the solo route opened, changed, or hid the active PvP quest')
end
guideClears=0;academy.guideTarget={}
data.activeQuest='beach';academy.guideSelection={kind='quest',id='beach'};academy.refreshCompactObjective(true)
check(b.Text=='QUEST\nCollect\n0/6','Tight Beach arrival hid the Collect prompt cue')
quests.crowd={id='crowd',goal=1}
data.activeQuest='crowd';data.quests.crowd={progress=0};academy.guideSelection.id='crowd';refresh(true)
check(b.Text=='VIEW QUEST\n3 NPCs\n0/1','Compact Crowd arrival lacked the group cue')
academy.refreshCompactObjective(true)
check(b.Text=='QUEST\n3 NPCs\n0/1','Tight Crowd arrival lost the group cue')
local sprintGoal=quests.sprint.goal
quests.sprint.goal=1;data.activeQuest='sprint';data.quests.sprint={progress=0};academy.guideSelection.id='sprint'
academy.guideTarget.action='RaceStart';refresh(true)
check(b.Text=='VIEW QUEST\nStart\n0/1','Compact Dash arrival lost the start prompt cue')
academy.refreshCompactObjective(true)
check(b.Text=='QUEST\nStart\n0/1','Tight Dash arrival lost the start prompt cue')
data.questTime=25;academy.guideTarget.action='RaceFinish';status='Follow the markers';academy.refreshCompactObjective(true)
check(b.Text=='0/1\n25s','Running Dash lost the tight countdown before arrival')
status='Arrived';refresh(true)
check(b.Text=='VIEW QUEST\nFinish\n0/1 · 25s','Compact Dash finish lost the action or timer')
academy.refreshCompactObjective(true)
check(b.Text=='QUEST\nFinish\n0/1 · 25s','Tight Dash finish lost the action or timer')
check(academy.questGuideArrival(academy.guideSelection)=='Use the Finish dash prompt','Full Dash arrival lost finish instructions')
data.questTime=0;refresh(true)
check(b.Text=='VIEW QUEST\nExpired\n0/1','Expired Dash finish invited a new start or finish')
quests.sprint.goal=sprintGoal
data.activeQuest='delivery';academy.guideSelection.id='delivery';refresh(true)
check(b.Text=='VIEW QUEST\nPick up\n0/1','Compact delivery pickup omitted its prompt cue')
data.questTime=90;academy.refreshCompactObjective(true)
check(b.Text=='QUEST\nDeliver\n0/1 · 90s','Tight delivery drop-off hid the timer or retained the pickup cue')
check(academy.questGuideArrival(academy.guideSelection)=='Use the Deliver prompt','Full delivery arrival still told the courier to pick up')
data.questTime=0;academy.guideSelection={kind='place',id='training'};academy.guideTarget=nil
modal.Visible=false;data.activeQuest=nil
GuiService.SelectedObject=b
b.Activated();refresh(true);check(b.Text=='ROOKIE GUIDE\n1/3 fighters','Clearing the compact guide did not restore the goal')
check(GuiService.SelectedObject==nil,'Clearing the compact guide left controller movement in HUD navigation')
check(guideClears==1 and not academy.guidePanel.Visible,'Route clear left the guide visible')
local unrelated={}
GuiService.SelectedObject=unrelated
academy.guideSelection={kind='place',id='training'};b.Activated();refresh(true)
check(GuiService.SelectedObject==unrelated,'Compact guide cleared unrelated focus')
academy.guideSelection={kind='place',id='training'};academy.clearGuide()
check(GuiService.SelectedObject==unrelated,'Menu or automatic clear changed controller focus')
academy.guideSelection={kind='place',id='training'}
academy.guidePanel.Visible=true
GuiService.SelectedObject=academy.clearGuideButton
academy.clearGuideButton.Activated()
check(not academy.guideSelection and not academy.guidePanel.Visible and GuiService.SelectedObject==nil,
 'Clearing the full guide did not release gameplay HUD focus')
refresh(false);b.Activated();check(not b.Visible and not academy.guideSelection,'A hidden compact objective accepted a click')
refresh(true);modal.Visible=true;b.Activated();check(not academy.guideSelection,'A stale compact click bypassed the menu')
modal.Visible=false;devPanel.Visible=true;refresh(true);check(not b.Visible,'Compact objective covered the tester panel');devPanel.Visible=false
academy.layoutObjectiveNav({X=509,Y=220},true,true);refresh(true)
check(b.Visible,'The compact objective disappeared inside the stacked band')
showQuest=false
academy.guideSelection={kind='boss',id='aurelia'}
academy.guideTarget={minimumLevel=20}
status='Arrived';refresh(true)
check(b.Visible and b.Text=='Hit boss to join\nClear guide','Stadium hid an arrived, explicitly selected boss guide')
status='Follow the markers';refresh(true)
check(not b.Visible,'An approaching boss guide crossed the PvP HUD boundary')
status='Arrived';data.activeQuest='sprint';refresh(true)
check(not b.Visible,'The boss guide displaced an unrelated quest in PvP')
data.activeQuest=nil;academy.guideTarget=nil;academy.guideSelection=nil;showQuest=true
academy.layoutObjectiveNav({X=509,Y=241},true,false);refresh(true)
check(b.Visible and b.Size.y>=44,'Short touch viewport lost the Rookie action')
b.Activated();refresh(true)
check(b.Text=='FIGHTER RESTING\n1/3 · Clear','Short touch viewport lost the selected guide or Clear action')
b.Activated();refresh(true)
for _,v in ipairs({{509,346,true},{566,346,true},{500,312,false},{580,210,false}}) do
 academy.layoutObjectiveNav({X=v[1],Y=v[2]},v[3],false);refresh(true)
 check(b.Visible and b.Size.y>=44,'Guide vanished at the tracker transition')
 b.Activated();refresh(true)
 check(b.Text=='FIGHTER RESTING\n1/3 · Clear','Selected route lost status and Clear at the tracker transition')
 b.Activated();refresh(true)
 check(b.Text=='ROOKIE GUIDE\n1/3 fighters','Clearing a transition route failed')
end
data.activeQuest='sprint';data.questTime=37
academy.layoutObjectiveNav({X=600,Y=210},false,false);refresh(true)
check(not b.Visible and not academy.shortObjective,'Route fallback hid a fitted active desktop quest step')
academy.layoutObjectiveNav({X=566,Y=346},true,false);refresh(true);academy.refreshCompactObjective(false)
check(b.Visible and b.Text:find('37s',1,true),'Narrow touch fallback lost the active deadline')
data.activeQuest=nil
academy.layoutObjectiveNav({X=566,Y=244},true,false);refresh(true)
check(not b.Visible and top.Position.y==2 and shop.Size.x==74 and questsToggle.Size.x==78,'Standard navigation layout did not restore')
academy.starterGearReady=true
academy.layoutObjectiveNav({X=567,Y=241},false,false)
check(shop.Text=='MENU [B]\nGEAR READY' and shop.TextSize==11 and shop.Size.x==74,'Menu lost the visible gear cue')
academy.layoutObjectiveNav({X=509,Y=220},true,true)
check(shop.Text=='MENU\nGEAR' and shop.TextSize==11 and shop.Size.x==45,'Compact Menu gear cue displaced navigation')
academy.starterGearReady=false
academy.layoutObjectiveNav({X=567,Y=241},false,false)
check(shop.Text=='MENU [B]' and shop.TextSize==14,'Menu kept an obsolete gear cue')
for _,view in ipairs({{X=491,Y=150},{X=480,Y=168},{X=819,Y=209},{X=500,Y=210},{X=500,Y=241},{X=510,Y=227}}) do
 academy.layoutObjectiveNav(view,false,false);refresh(true);academy.refreshCompactObjective(false)
 check(b.Visible and b.Text=='ROOKIE GUIDE\n1/3 fighters','Short desktop loses the first Rookie Guide')
 check(top.Position.y+b.Position.y+b.Size.y<=48 and b.Size.y>=44,'Desktop objective crosses the combat row')
 check(top.Position.x+b.Position.x+b.Size.x<=251,'Desktop objective crosses the Talk lane')
 b.Activated();refresh(true)
 check(b.Text=='FIGHTER RESTING\n1/3 · Clear','Desktop guide lost the selected route')
 academy.refreshCompactObjective(true)
 check(top.Position.x+b.Position.x+b.Size.x+6<=top.Position.x+questsToggle.Position.x
  and top.Position.x+questsToggle.Position.x+questsToggle.Size.x<=251,'Desktop quest notice crosses the objective or Talk lane')
 b.Activated();refresh(true)
 check(b.Text=='ROOKIE GUIDE\n1/3 fighters','Desktop guide did not return to the starting action')
end
for _,view in ipairs({{X=491,Y=149},{X=479,Y=150},{X=510,Y=228},{X=820,Y=168}}) do
 academy.layoutObjectiveNav(view,false,false);refresh(true)
 check(not b.Visible,'Desktop objective escaped the fitted layout band')
end
do
 local saved,route=data.activeQuest,academy.guideTarget
 data.activeQuest=nil;academy.guideTarget=nil
 local x,_,w=academy.layoutObjectiveNav({X=667,Y=317},true,false)
 check(x+w<=200 and w-12-78>=77+16,'Training card crowding lane or Guide')
 for _,view in ipairs({{X=640,Y=320},{X=750,Y=375},{X=844,Y=390},{X=932,Y=430}}) do
  local left,_,width=academy.layoutObjectiveNav(view,true,false)
  check(left+width<=200 and width==184,'Idle landscape training width')
 end
 local _,_,tabletWidth=academy.layoutObjectiveNav({X=1024,Y=768},true,false)
 check(tabletWidth==290,'Tablet lost its wider tracker')
 local _,_,desktopWidth=academy.layoutObjectiveNav({X=750,Y=375},false,false)
 check(desktopWidth==290,'Desktop lost its wider tracker')
 academy.guideTarget={}
 local _,_,guideWidth=academy.layoutObjectiveNav({X=667,Y=317},true,false)
 check(guideWidth==290,'Shoulder spacing squeezed guide directions')
 academy.guideTarget=route
 data.activeQuest='arena'
 for _,view in ipairs({{X=640,Y=320},{X=667,Y=375},{X=844,Y=390},{X=932,Y=430}}) do
  local left,_,width=academy.layoutObjectiveNav(view,true,false)
  check(width-12>=243,'Phone clipped the dash start prompt')
  check(left+width<=view.X/2-42,'Active quest crowded the avatar')
 end
 local _,_,wide=academy.layoutObjectiveNav({X=1024,Y=768},true,false)
 check(wide==290,'Tablet quest lost its wider tracker')
 data.activeQuest=saved
end
academy.touchActionRail=232
local trackerX,trackerY,trackerWidth,_,shared=academy.layoutObjectiveNav({X=390,Y=305},true,false,false,160)
check(trackerX+trackerWidth<=232 and trackerY==160,'Landscape tracker overlaps combat')
check(shared and not academy.shortObjective,'Packed landscape Guide activation lost status and Clear')
local _,_,_,_,crowded=academy.layoutObjectiveNav({X=390,Y=305},true,false,false,214)
check(not crowded,'Packed route borrowed a lane reserved for stock controls')
academy.touchActionRail=nil
-- Galaxy's safe height formerly borrowed a lower center lane across the avatar.
local galaxy={X=685,Y=280}
local lastViewport,lastTouch,lastDevAccess
local refreshes=0
local cachedWidth
local function layoutFrame(viewport)
 local touch=true
''' + layout_key + r'''
 if layoutChanged then
  refreshes+=1
  cachedWidth=select(3,academy.layoutObjectiveNav(viewport,touch,false))
 end
 refresh(true)
end
academy.guideSelection=nil;academy.guideTarget=nil
local phone={X=667,Y=317}
layoutFrame(phone)
check(cachedWidth==184,'Idle phone did not reserve shoulder space')
academy.guideTarget={label='Resonance Hall'}
layoutFrame(phone)
check(cachedWidth==290,'Cached training width squeezed route')
data.activeQuest='sprint'
layoutFrame(phone)
check(cachedWidth==262,'Active quest kept the cached route width')
data.activeQuest=nil
layoutFrame(phone)
check(cachedWidth==290,'Route failed to reclaim the quest lane')
academy.guideTarget=nil
layoutFrame(phone)
check(cachedWidth==184,'Cached route width covered shoulder')
refreshes=0
layoutFrame(galaxy)
check(refreshes==1 and b.Visible and b.Text=='ROOKIE GUIDE\n1/3 fighters','Galaxy idle guide did not leave the action lane')
academy.guideSelection={kind='place',id='training'}
layoutFrame(galaxy)
check(refreshes==1 and b.Visible,'An unresolved selection invalidated the Galaxy layout')
academy.guideTarget={label='Rookie Training'}
layoutFrame(galaxy)
check(refreshes==2,'Galaxy layout did not invalidate for resolved training guide')
check(b.Visible,'Galaxy training guide did not leave the avatar lane')
for _=1,100 do layoutFrame(galaxy) end
check(refreshes==2,'Steady Galaxy guide relaid out the HUD')
b.Activated();layoutFrame(galaxy)
check(refreshes==3 and b.Visible and b.Text=='ROOKIE GUIDE\n1/3 fighters','Galaxy layout did not restore idle training after clearing')
for _=1,100 do layoutFrame(galaxy) end
check(refreshes==3,'Steady Galaxy idle relaid out the HUD')

-- Same-sized Hall viewports can change inset without a resize.
Config.ResonanceLayout={}
local tablet={X=900,Y=500}
local fullInset={Width=900,Height=500,Min={X=0,Y=0},Max={X=900,Y=500}}
layoutFrame(tablet)
check(refreshes==4 and not academy.shortTabletStatusLayout,'Short Hall layout did not initialize')
tabletInset=fullInset;layoutFrame(tablet)
check(refreshes==5 and academy.shortTabletStatusLayout,'Stacked Hall inset did not invalidate the layout')
for _=1,100 do layoutFrame(tablet) end
check(refreshes==5,'Steady Hall inset relaid out the HUD')
tabletInset=nil;layoutFrame(tablet)
check(refreshes==6 and not academy.shortTabletStatusLayout,'Returning from the stacked Hall inset did not invalidate the layout')
Config.ResonanceLayout=nil

academy.guideSelection={kind='place',id='training'}
academy.guideTarget={label='Rookie Training'}
academy.trainingGuideFighter={Parent={},GetAttribute=function()return true end,FindFirstChild=function()return fighterRoot end}
academy.trainingGuideTarget=academy.guideTarget
academy.trainingMovement=nil
sustainedControl={armed=false,gate={needsQuiet=false,onset=0,OnPower=.33}}
data.micReady=true;data.activeQuest=nil;data.questTime=0;status='Arrived'
academy.layoutObjectiveNav(galaxy,true,false);refresh(true)
check(b.Visible and b.Text=='TAP BEAMS\n1/3 · Clear' and b.Size.x==104 and b.Size.y==46,
 'Galaxy training guide did not leave the avatar lane with its status and Clear action')
for _,shortcut in ipairs({'NOTICE','REWARD'})do
 questsToggle.Text=shortcut
 academy.refreshCompactObjective(true)
 check(b.Visible and b.Text=='CLEAR\nTap ON\n1/3' and b.Size.x==52 and b.Size.y==46
  and b.Position.x+b.Size.x+6<=questsToggle.Position.x,
  'Galaxy training guide lost status, progress or usable Clear beside the shortcut')
end
academy.trainingWarning=true;academy.refreshCompactObjective(true)
check(b.Text=='CLEAR\nDodge\n1/3','Galaxy training guide lost the live attack warning')
academy.trainingWarning=false
data.activeQuest='sprint';data.questTime=25
academy.layoutObjectiveNav(galaxy,true,false);refresh(true)
check(not b.Visible,'Galaxy training handoff displaced a timed quest')
data.activeQuest=nil;data.questTime=0
academy.guideSelection.id='hall_portal'
academy.layoutObjectiveNav(galaxy,true,false);refresh(true)
check(not b.Visible,'Galaxy training handoff changed another route')
academy.guideSelection.id='training'
academy.layoutObjectiveNav({X=685,Y=315},true,false);refresh(true)
check(not b.Visible,'Galaxy training handoff leaked to the ordinary left tracker')
academy.layoutObjectiveNav(galaxy,true,false);refresh(true)
b.Activated();academy.layoutObjectiveNav(galaxy,true,false);refresh(true)
check(not academy.guideSelection and b.Visible and b.Text=='ROOKIE GUIDE\n1/3 fighters','Galaxy Clear left the route raised after clearing')
do
 local aimGui={AbsoluteSize={Y=388}}
 local viewport,touch,layoutChanged={X=749,Y=330},true,false
 local function bossFrame()
''' + s[s.index(' local bossRail='):s.index(' local beamFloorReady=',s.index(' local bossRail='))] + r'''
''' + s[s.index(' local topDamageLane='):s.index(' local showDamage=',s.index(' local topDamageLane='))] + r'''
  if layoutChanged then academy.layoutObjectiveNav(viewport,touch,false) end
  refresh(true)
  return topDamageLane
 end
 academy.inBossRing=true;academy.shortObjective=true;academy.routeRailFallback=false
 data.activeQuest='garden';data.questTime=35
 local lane=bossFrame()
 check(layoutChanged and academy.shortObjective and academy.compactObjective.Visible and academy.compactObjective.Text:find('35s'),'Boss rail lost the timed quest')
 check(not lane,'Compact quest forced the boss target over player HP')
 layoutChanged=false
 check(not bossFrame() and not layoutChanged,'Repeated boss frame rebuilt layout')
 academy.inBossRing=false;data.activeQuest=nil;data.questTime=nil
 bossFrame()
 check(layoutChanged and not academy.shortObjective and not academy.compactObjective.Visible,'Idle quest did not return on ring exit')
end
Config.ResonanceLayout={};academy.layoutObjectiveNav({X=509,Y=162},true,true);refresh(true)
check(not b.Visible,'PvP place exposed the Academy objective')
academy.layoutObjectiveNav({X=491,Y=150},false,false);refresh(true)
check(not b.Visible,'PvP place exposed the desktop Academy objective')
end
'''
refresh_start=s.index('function academy.refreshTrainingGuide(')
refresh_end=s.index('\nend',refresh_start)+len('\nend')
training_cue_source=arrival_source[:arrival_source.index('academy.bossArrivalVoiceText=')]
code+=r'''
do
local academy={TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')}
local Config={CompactCity=true}
local UIS={PreferredInput='pad'}
local Enum={PreferredInput={Touch='touch',Gamepad='pad'}}
local data={level=1,micReady=true}
local p={Character={}}
local sustainedControl={armed=true,gate={needsQuiet=false,onset=0}}
local windowFocused=true
local function voiceEligibilityHint()return nil,false end
local function beamBlocked()return false end
local function vector(x,y,z)
 return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b)
  return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)}
 end})
end
local function typeof(value)return type(value)=='table' and getmetatable(value)~=nil and 'Vector3' or type(value) end
local function previewAttackOrigin(root)return vector(root.Position.X,root.Position.Y+1.4,root.Position.Z) end
local blocked,rays=false,0
local function targetLineBlocked(origin,delta,model)
 check(origin.Y>0 and delta.Magnitude>0 and model.Parent,'Reach used the wrong sightline')
 rays+=1
 return blocked
end
function academy.trainingLaunchStats()return {range=22}end
local status='Follow the markers'
academy.guide={GetStatus=function()return status end}
function academy.trainingNeedsCloser()
 check(status=='Follow the markers','Recovery scenario left its early route')
 return false
end
''' + reach_source + s[refresh_start:refresh_end] + '\n' + training_cue_source + r'''

local root={Position=vector(10,1,9)}
local attributes={TrainingTier=academy.TrainingRules.Recommended(data.level).id,TrainingHome=vector(0,0,0),ResidentActive=true}
local actorRoot={Position=vector(0,0,0)}
local humanoid={Health=10}
local actor={Parent={},GetAttribute=function(_,name)return attributes[name]end,
 FindFirstChild=function()return actorRoot end,FindFirstChildOfClass=function()return humanoid end}
local other={Parent={},GetAttribute=function()return 'other-tier' end}
local selection={kind='place',id='training'}
academy.guideSelection=selection
academy.guideTarget={label='Rookie Training',position=vector(0,-.2,0)}
-- The pier apprentice also uses the rookie tier. Streaming order must
-- not let its position or recovery state override the Academy route.
local apprentice={Parent={},GetAttribute=function(_,name)
 if name=='TrainingHome' then return vector(114,3.2,493) end
 return attributes[name]
end}
academy.refreshTrainingGuide(root,{apprentice})
check(not academy.trainingGuideFighter and not academy.trainingGuideReadiness,'Pier apprentice took the Academy guide')
status='Arrived'
academy.refreshTrainingGuide(root,{actor,apprentice})
check(academy.trainingGuideFighter==actor,'Pier apprentice replaced Academy Rookie')
status='Follow the markers'
local function sample()
 academy.refreshTrainingGuide(root,{other,apprentice,actor})
 return academy.trainingReachSelection==selection and academy.trainingGuideReadiness==true
end
check(sample() and academy.trainingGuideFighter==actor and academy.trainingGuideTarget==academy.guideTarget
 and academy.trainingReachCharacter==p.Character and rays==1,
 'Reachable streamed fighter stayed in travel guidance beyond the arrival radius')
blocked=true
check(not sample() and academy.trainingReachCharacter==nil and rays==2,'Solid cover did not restore directions')
blocked=false
root.Position=vector(33,0,0);actorRoot.Position=vector(30,0,0)
check(not sample() and rays==2,'Reachable fighter outside the court replaced directions')
root.Position=vector(15,29,0);actorRoot.Position=vector(14,28,0)
check(not sample() and rays==2,'Court gate ignored elevation')
root.Position=vector(32,0,0);actorRoot.Position=vector(30,0,0)
check(sample() and rays==3,'Court boundary excluded the server radius')
actorRoot.Position=vector(8,0,0)
check(not sample() and rays==3,'Out-of-range fighter triggered the spar cue or a sightline ray')
root.Position=vector(10,1,9);actorRoot.Position=vector(0,0,0)
attributes.TrainingHome=nil
check(academy.trainingCourtReadiness(root,actor)==nil and not sample() and rays==3,'Missing TrainingHome triggered a spar cue')
attributes.TrainingHome=vector(0,0,0);attributes.ResidentActive=false
check(not sample() and rays==3,'Inactive fighter triggered a spar cue')
attributes.ResidentActive=true;humanoid.Health=0
check(not sample() and rays==3,'Dead fighter triggered a spar cue')
humanoid.Health=10
status='Arrived'
check(not sample() and academy.trainingGuideFighter==actor and rays==3,'Arrived guide needlessly resampled reach')
status='Follow the markers'
check(sample(),'Actor reset did not restore the early cue')
academy.refreshTrainingGuide(root,{other})
check(not academy.trainingReachSelection and not academy.trainingGuideFighter,'Missing selected fighter retained the early cue')
local function cue(short)return academy.trainingGuideCue(status,short,0,false)end
root.Position=vector(13.05,1,9)
check(sample() and cue()=='Aim at the fighter and speak','Active Rookie did not offer the early spar cue at 15.9 studs')
attributes.ResidentActive=false
actorRoot.Position=vector(0,-100,0)
check(not cue(),'Live sample reused a newly inactive fighter before refresh')
local previousRays=rays
sample()
check(cue()=='Fighter recovering' and cue(true)=='FIGHTER RESTING' and rays==previousRays,
 'Known recovery sent a player in the court back to the route')
attributes.ResidentActive=nil
check(not cue(),'Missing state retained the recovery cue')
sample()
check(not cue() and not academy.trainingReachSelection,'Unknown actor state offered recovery')
attributes.ResidentActive=false
sample()
check(cue()=='Fighter recovering','Joining during another spar recovery did not explain the wait')
root.Position=vector(15,29,0)
sample()
check(not cue(),'Recovery sent a visitor outside the 3D court to wait')
root.Position=vector(13.05,1,9)
sample()
status='Route unavailable'
check(not cue(),'Unavailable route reused the recovery cue')
status='Follow the markers'
attributes.ResidentActive=true
actorRoot.Position=vector(0,0,0)
check(not cue(),'Resting sample advertised a freshly restored fighter')
blocked=true;sample()
check(not cue(),'Newly restored fighter behind cover offered a spar cue')
blocked=false;actorRoot.Position=vector(-14,0,0);previousRays=rays;sample()
check(not cue() and rays==previousRays,'Newly restored fighter outside launch reach offered a spar cue')
actorRoot.Position=vector(0,0,0)
check(sample() and cue()=='Aim at the fighter and speak','Clear restored fighter did not regain the spar cue')
local pad=academy.guideTarget
academy.NavigationCatalog={Resolve=function(kind,id)assert(kind=='place' and id=='training');return pad end}
academy.guideSelection=nil;academy.guideTarget=nil
local function walk()
 academy.refreshTrainingGuide(root,{apprentice,actor})
 check(not academy.guideSelection and not academy.guideTarget,'Walking up enabled a route')
 return academy.walkupHint(0,false)
end
check(walk()=='AIM & SPEAK','Unguided fighter had no first shot hint')
sustainedControl.armed=false
check(walk()=='RB/R1 · BEAMS','Walk-up controller cue absent')
UIS.PreferredInput='touch';check(walk()=='TAP BEAMS','Walk-up touch cue absent')
UIS.PreferredInput='mouse';check(walk()=='E · BEAMS','Walk-up keyboard cue absent')
data.activeQuest='sprint';check(not walk(),'Walk-up displaced a timed quest');data.activeQuest=nil
academy.idleOffer='mar';check(not walk(),'Walk-up displaced a mic-free goal');academy.idleOffer=nil
blocked=true;check(not walk(),'Walk-up invited a shot through a wall');blocked=false
root.Position=vector(40,0,0);check(not walk(),'Walk-up cue outside training court')
root.Position=vector(10,1,9);check(walk(),'Walking back did not restore the cue')
attributes.ResidentActive=false;check(not academy.walkupHint(0,false),'Recovering fighter reused a stale walk-up cue')
end
print('PASS '..checks..' total navigation and compact objective assertions')
'''
def run(payload):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='tmp_layout_',dir=root/'tests',delete=False) as f:
        f.write(payload)
        temp=Path(f.name)
    try:return subprocess.run(['luau',str(temp)],cwd=root,capture_output=True,text=True)
    finally:temp.unlink()
result=run(code)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
cases = [
    ('local topDamageLane=not academy.phoneBossRail and','local topDamageLane=','Compact quest forced the boss target over player HP'),
    (' if selection.id=="sprint" then', ' if false then', 'Active sprint arrival lacks its interaction'),
    ('return "Use the Finish dash prompt","Finish"', 'return "Use the Start 25s dash prompt","Start"',
     'Compact Dash finish lost the action or timer'),

    (' if selection.id=="crowd" then return "Hit 3 NPCs in one beam","3 NPCs" end', '',
     'Active crowd arrival lacks its interaction'),
    (' if academy.trainingWarning then return academy.trainingDrill or (short and "MOVE OR DODGE" or "Move or dodge") end', '',
     'Regular guide did not reflect automatic beam availability: Move or dodge'),
    ('if cue then return progress,nil,cue end', 'if false then return progress,nil,cue end',
     'Compact Garden arrival hid the Water prompt cue'),
    ('and academy.guideTarget and academy.guide:GetStatus()=="Arrived"', 'and academy.guideTarget',
     'Garden cue appeared before arrival'),
    ('selection.kind=="quest" and academy.guideTarget and academy.guide:GetStatus()=="Arrived"',
     'selection.kind=="quest" and academy.guide:GetStatus()=="Arrived"', 'Garden cue appeared without a current route target'),
    ('then return "Use the Deliver prompt","Deliver" end', 'then return "Use the order prompt","Pick up" end',
     'Tight delivery drop-off hid the timer or retained the pickup cue'),
    ('return "Look for "..stop.name,"Find "..stop.short', 'return "Arrived","Arrived"', 'Garden fallback fails to identify the quest giver'),
    ('selection.kind~="quest" or selection.id~=data.activeQuest', 'selection.kind~="quest"', 'Inactive garden guide incorrectly prompted a quest action'),
    ('if quest and not academy.hideQuestHUD and not academy.compactMarGuide() then', 'if quest then', 'Active PvP quest hid the selected solo route'),
    ('if data.activeQuest and not academy.hideQuestHUD and not academy.compactMarGuide() then', 'if data.activeQuest then',
     'Clearing the solo route opened, changed, or hid the active PvP quest'),
    ('and (data.questTime or 0)<=0', '', 'Solo route hid an active quest timer'),
    ('"Talk to "..stop.name,"Talk "..stop.short', '"Talk to "..stop.name,"Arrived"', 'Tight Mar guide hid the conversation action'),
    ('status=academy.portalPromptHint()', 'status="Arrived"', 'Full portal guide omits the keyboard hold'),
    ('status="Water kills"', 'status="Follow markers"', 'Chain warning lost to a misleading distance or cue'),
    ('"Water\\nkills" end', '"Arrived" end', 'Tight guide lost the water warning'),
    ('return "Clear guide\\n"..hold,tight', 'return "ARRIVED\\nClear guide"', 'Compact portal objective omits the touch hold'),
    ('return "Clear guide\\n"..hold,tight', 'return "Clear guide\\n"..hold,"Arrived"', 'Tight portal objective omits the touch hold'),
    ('if input==Enum.PreferredInput.Gamepad then', 'if false then', 'Controller portal guide omits the hold on a touch-capable device'),
    ('compact or routeFallback or academy.trainingTopObjective(viewport,touch)','compact or routeFallback',
     'Galaxy training guide did not leave the avatar lane'),
    ('math.min(width,262)','290','Active quest crowded the avatar'),
    ('math.min(width,262)','240','Phone clipped the dash start prompt'),
    ('phoneTracker and data.activeQuest and h<540','phoneTracker and data.activeQuest','Tablet quest lost its wider tracker'),
    ('h<540 and 184 or width','width','Training card crowding lane or Guide'),
    ('h<540 and 184 or width','170','Training card crowding lane or Guide'),
    ('h<540 and 184 or width','184','Tablet lost its wider tracker'),
    (' or academy.routeWidthLayout~=routeWidth','','Cached training width squeezed route'),
    (' or academy.trainingTopLayout~=trainingTop','',
     'Galaxy layout did not invalidate for resolved training guide'),
    ('or academy.shortTabletStatusLayout~=shortTabletStatusRail','',
     'Stacked Hall inset did not invalidate the layout'),
    ('viewport.Y<315 and not data.activeQuest','viewport.Y<315',
     'Galaxy training handoff displaced a timed quest'),
    ('if academy.touchActionRail and w<448 and width>=196 and y+height<=h-95 then', 'if false then', 'Packed landscape Guide activation lost status and Clear'),
    ('width=math.min(width,academy.touchActionRail-x)', 'width=width', 'Landscape tracker overlaps combat'),
    ('text=destination..(shortTitle or "GUIDE")', 'text=(shortTitle or "GUIDE")',
     'Tight idle training guide lost the named destination'),
    ('math.ceil(w*.4)+8','16','Tracker enters thumbstick lane'),
    ('w-103','w-80','Tracker enters Jump lane'),
    ('if width>=196 then','if width>=212 then','Tracker enters thumbstick lane'),
    ('math.max(defaultY,h-91),width,60,true,true','math.max(defaultY,h-91),width,60,false,true','Short touch route cannot use the idle objective lane'),
    ('h<346 and w>h and not canShare','h<315 and w>h and not canShare','Tracker enters thumbstick lane'),
    ('local slimMeter=centerTracker and viewport.Y>=315','local slimMeter=false','Slim meter overlaps the center tracker or cannot fit its history'),
    ('math.max(defaultY,h-91)','defaultY','Tracker enters combat lane'),
    ('math.min(290,w-274-8-16)','290','Short desktop tracker does not fit its rail'),
    ('and not data.activeQuest and showQuest','and showQuest','Selected route covered an active quest timer'),
    ('and (showQuest or not data.activeQuest and academy.guideTarget and academy.guideTarget.minimumLevel and academy.guide:GetStatus()=="Arrived")',
     'and showQuest','Stadium hid an arrived, explicitly selected boss guide'),
    ('and not (guideUsesTracker and academy.guidePanel.Visible)','and true','Selected route does not replace idle progress'),
    ('w-274>=314 and defaultY+50<=h-102','true','Tracker enters thumbstick lane'),
    (' and h<346 and w-274>=314',' and w-274>=314','Landscape guide clear button overlaps Talk on taller narrow screens'),
    ('if not selection or selection.kind~="place" or selection.id~="training" then return nil end',
     'if not selection or selection.kind~="place" then return nil end', 'Another destination showed fight instructions'),
    ('status=="Follow the markers" and ready~=nil', 'ready~=nil', 'Unresolved route reused a stale spar cue'),
    ('academy.trainingReachSelection==selection and academy.trainingReachCharacter==p.Character',
     'academy.trainingReachCharacter==p.Character', 'Replaced selection reused a stale spar cue'),
    ('academy.trainingGuideTarget==academy.guideTarget and academy.trainingGuideFighter',
     'academy.trainingGuideFighter', 'Changed tier reused a stale spar cue'),
    (' and academy.trainingReachCharacter==p.Character) then return nil end', ') then return nil end',
     'Respawn reused a stale spar cue'),
    (' and ready~=nil and academy.trainingGuideReadiness==ready\n  and academy.trainingReachSelection', '\n  and academy.trainingReachSelection',
     'Unloaded fighter reused a stale spar cue'),
    ('  heading=academy.trainingGuideCue(status,true,voiceCooldown,shielded) or heading', '',
     'Short guide kept directions for a reachable fighter'),
    ('local trainingCue=academy.trainingGuideCue(status,false,voiceCooldown,protectionRemaining>0)',
     'local trainingCue=status=="Arrived" and academy.trainingGuideCue(status,false,voiceCooldown,protectionRemaining>0)',
     'Regular guide kept directions for a reachable fighter'),
    ('or (root.Position-home).Magnitude>academy.TrainingRules.Radius', '',
     'Reachable fighter outside the court replaced directions'),
    ('(root.Position-home).Magnitude>academy.TrainingRules.Radius',
     '(root.Position-home).Magnitude>=academy.TrainingRules.Radius', 'Court boundary excluded the server radius'),
    ('(root.Position-home).Magnitude', 'math.abs(root.Position.X-home.X)',
     'Court gate ignored elevation'),
    ('if typeof(home)~="Vector3" or (home-court).Magnitude>1 then continue end',
     'if false then continue end','Pier apprentice took the Academy guide'),
    ('typeof(home)~="Vector3" or (root.Position-home).Magnitude>academy.TrainingRules.Radius',
     'home and (root.Position-home).Magnitude>academy.TrainingRules.Radius', 'Missing TrainingHome triggered a spar cue'),
    ('delta.Magnitude<=academy.trainingLaunchStats().range and not targetLineBlocked(origin,delta,fighter)',
     'delta.Magnitude<=academy.trainingLaunchStats().range and not (targetLineBlocked(origin,delta,fighter) and false)',
     'Solid cover did not restore directions'),
    ('delta.Magnitude<=academy.trainingLaunchStats().range and ', '',
     'Out-of-range fighter triggered the spar cue or a sightline ray'),
    ('if active==false then return false end', 'if active==false then return nil end',
     'Known recovery sent a player in the court back to the route'),
    ('if active==false then return false end', 'if active~=true then return false end',
     'Unknown actor state offered recovery'),
    ('academy.trainingGuideReadiness==ready\n', '(ready==false or academy.trainingGuideReadiness==ready)\n',
     'Live sample reused a newly inactive fighter before refresh'),
    ('academy.trainingGuideReadiness==ready\n', '(ready==true or academy.trainingGuideReadiness==ready)\n',
     'Resting sample advertised a freshly restored fighter'),
    ('if ready==false then return short', 'if false then return short', 'Recovery or progress is missing on the shared tracker'),
    ('or "Sparring pad" end', 'or "Fighter recovering" end', 'An unobserved fighter was reported alive or recovering'),
    (' or data.micReady~=true or beamBlocked()', ' or beamBlocked()', 'Regular guide did not reflect automatic beam availability'),
    ('if not sustainedControl.armed then\n', 'if false then\n', 'Regular guide did not reflect automatic beam availability'),
    ('if data.voiceStatus=="denied" and not data.voiceEligible', 'if false and not data.voiceEligible', 'Regular guide did not reflect automatic beam availability'),
    ('if UIS.PreferredInput==Enum.PreferredInput.Gamepad then return short and "RB/R1 · BEAMS"', 'if false then return short and "RB/R1 · BEAMS"', 'Touch capability replaced preferred pad beam control'),
    ('if inputMuted or not windowFocused', 'if not windowFocused', 'Regular guide did not reflect automatic beam availability'),
    ('if voiceCooldown>0 then return short', 'if false then return short', 'automatic beam availability: Wait for cooldown'),
    ('if sustainedControl.gate.needsQuiet or os.clock()', 'if os.clock()', 'automatic beam availability: Go quiet, then speak'),
    ('local trainingCue=academy.trainingGuideCue(status,false,voiceCooldown,protectionRemaining>0)',
     'local trainingCue=academy.trainingGuideCue(status,false,0,protectionRemaining>0)', 'automatic beam availability: Wait for cooldown'),
    ('if shielded then return short', 'if false then return short', 'automatic beam availability: Wait for spawn shield'),
    ('["SPAWN SHIELD"]="Shield"', '["SPAWN SHIELD"]="Guide"', 'Tight route lost its shield status or Clear'),
    ('local movement=academy.trainingMovement','local movement=nil','Compact route lost its dodge wait instruction'),
    ('["KNOCKDOWN"]="Down"','["KNOCKDOWN"]="Guide"','Tight route lost its knockdown cue or Clear'),
    ('["GO QUIET"]="Quiet"', '["GO QUIET"]="Guide"', 'Tight row lost the quiet instruction or Clear'),
    ('text="Clear "..count.."\\nAim\\nSpeak"', 'text="CLEAR\\nAim\\n"..count',
     'Tight training guide drops the speak instruction or loses progress and Clear'),
    ('if academy.trainingNeedsCloser() then return short','if false then return short',
     'Regular guide did not reflect automatic beam availability: Move closer to the fighter'),
    ('Magnitude>launchRange','Magnitude>30','Compact training guide invited an out-of-range beam'),
    ('  return academy.trainingLaunchStats()\n','  return stats\n',
     'Idle training preview used silence instead of the start threshold'),
    ('if training and sustainedControl and not active and not sustainedControl.attack',
     'if sustainedControl and not active and not sustainedControl.attack',
     'City resident used a training-only range floor'),
    ('if training and sustainedControl and not active and not sustainedControl.attack',
     'if training and sustainedControl and not sustainedControl.attack',
     'Replicated active cast used the idle range floor'),
    ('not sustainedControl.attack and power<sustainedControl.gate.OnPower',
     'power<sustainedControl.gate.OnPower','Pending cast used the idle range floor'),
    ('if count then text..="\\n"..count end','if false then text..="\\n"..count end',
     'Tight row concealed the active route clear action'),
    ('compact and 58 or 0', 'compact and 44 or 0', 'Compact objective overlaps a navigation sibling'),
    ('timer>0 and string.format(" · %ds",timer)', 'false and string.format(" · %ds",timer)', 'Compact guide covered the active quest timer'),
    ('compact and 45 or narrowNav and 54 or 78','compact and 56 or narrowNav and 54 or 78','Narrow navigation overlaps the action stack'),
    ('if not academy.shortObjective or not academy.compactObjective.Visible', 'if not academy.shortObjective', 'A hidden compact objective accepted a click'),
    (' or idlePhone)', ')', 'Galaxy idle guide did not leave the action lane'),
    ('compact=city and (compact or routeFallback or academy.trainingTopObjective(viewport,touch) or idlePhone)', 'compact=city and (stacked or shortTouch or (routeFallback and not shortDesktop) or academy.trainingTopObjective(viewport,touch) or idlePhone)', 'Short desktop loses the first Rookie Guide'),
    ('and not academy.guideLayout(viewport,touch,y)', 'and false', 'Guide vanished at the tracker transition'),
    ('and not keepQuestTracker', '', 'Route fallback hid a fitted active desktop quest step'),
    ('elseif academy.guideSelection then academy.clearGuide(academy.compactObjective)',
     'elseif academy.guideSelection then academy.clearGuide()',
     'Clearing the solo route opened, changed, or hid the active PvP quest'),
    ('academy.clearGuide(academy.clearGuideButton)', 'academy.clearGuide()',
     'Clearing the full guide did not release gameplay HUD focus'),
    ('if sourceButton and GuiService.SelectedObject==sourceButton then GuiService.SelectedObject=nil end',
     'if sourceButton then GuiService.SelectedObject=nil end', 'Compact guide cleared unrelated focus'),
]
for old,new,reason in cases:
    expected=1+(old in arrival_source)+(old in training_cue_source)
    assert code.count(old)==expected,old
    result=run(code.replace(old,new))
    assert result.returncode and reason in result.stderr,(old,result.stderr)
print(f'PASS {len(cases)} tracker, guide, menu and timer negative controls')
assert 'or noticeView:Overlaps(passive,gui,talkButton)' in s and 'meter,academy.guidePanel}' in s
assert 'if academy.guideText.Text~=text' in s
