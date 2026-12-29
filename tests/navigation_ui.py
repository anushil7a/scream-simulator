"""Execute actual selection lifecycle; source-check explicit-only UI wiring. Not native UI proof."""
from pathlib import Path
import subprocess, sys, tempfile
R=Path(__file__).resolve().parents[1]
s=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
f=s[s.index('academy.clearGuide=function('):s.index('academy.compactObjective=button(')]
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local data={};local Config={CompactCity=true};local target=nil;local sets,clears=0,0
local mic={};local sustainedControl={}
local opened
local function toggleTab(tab,reset,id)opened={tab,reset,id}end
local throttled
local renderedMenuKey='old';local UDim2={fromOffset=function()end,new=function()end}
local GuiService={}
local click,guideTraining
local function button(_,name,_,_,_,callback)
 if name=='ClearGuide' then click=callback else guideTraining=callback end
 return {}
end
local academy={guidePanel={Visible=false},guide={
 Clear=function()clears+=1 end, SetTarget=function(_,v,keepThrottle)sets+=1;throttled=keepThrottle end},
 NavigationCatalog={Resolve=function(kind,id,state)check(state==data,'Wrong state');return target end}}
local retry=false;local retries=0
academy.canRetryNick=function()return retry end
academy.retryNick=function()retries+=1 end
local Enum={KeyCode={DPadRight='right'}}
local tracked,modal,devPanel,conversationPanel={Visible=true},{},{},{}
'''
pad_start=s.index('  if k==Enum.KeyCode.DPadRight and not data.echoBoardPass')
pad_action=s[pad_start:s.index('  if k==Enum.KeyCode.DPadUp',pad_start)]
f+='\nlocal function shortcut(k)\n'+pad_action+'\nend\n'
checks=r'''
check(academy.guideSelection==nil and sets==0,'Auto-selected at startup')
academy.refreshGuide();check(sets==0 and clears==0,'Sync selected a destination')
academy.selectGuide('quest','garden');check(academy.guideSelection==nil,'Unavailable destination selected')
target={position=1,label='Garden'}
academy.selectGuide('quest','garden');check(sets==1 and academy.guideSelection.id=='garden','Explicit selection failed')
academy.refreshGuide();check(sets==1,'Same target reset route')
target={position=2,label='Next garden marker'}
academy.refreshGuide();check(sets==2 and academy.guideSelection.id=='garden','Selected stage not updated')
academy.selectGuide('boss','ignis');check(academy.guideSelection.kind=='boss','Switch failed')
click();check(academy.guideSelection==nil and academy.guideTarget==nil and not academy.guidePanel.Visible,'Clear failed')
academy.refreshGuide();check(sets==2,'Clear followed by Sync reselected')
academy.selectGuide('place','coast');target=nil;academy.refreshGuide()
check(academy.guideSelection==nil,'Invalid/complete target not cleared')
target={position=3,label='Rookie Training'}
guideTraining();check(academy.guideSelection==nil,'Hidden training button selected a route')
academy.trainingGuideButton.Visible=true
data.activeQuest='garden';guideTraining();check(academy.guideSelection==nil,'Training replaced an active quest')
data.activeQuest=nil;Config.CompactCity=false;guideTraining();check(academy.guideSelection==nil,'Training guide exposed in legacy city')
Config.CompactCity=true;GuiService.SelectedObject=academy.trainingGuideButton;guideTraining()
check(academy.guideSelection.kind=='place' and academy.guideSelection.id=='training','HUD did not select training')
check(not GuiService.SelectedObject,'Guide left HUD selection active when movement should resume')
local selected=academy.guideSelection;guideTraining()
check(academy.guideSelection==selected,'Training button replaced existing route')
click();check(academy.canGuideTraining(),'Clear did not restore training eligibility')
GuiService.SelectedObject={};local outside=GuiService.SelectedObject
guideTraining();check(GuiService.SelectedObject==outside,'Guide cleared an unrelated selection')
click()
local validTarget=target;target=nil;GuiService.SelectedObject=academy.trainingGuideButton
guideTraining();check(GuiService.SelectedObject==academy.trainingGuideButton,'Unavailable Guide cleared focus')
target=validTarget
local function position(x)
 return setmetatable({X=x},{__sub=function(a,b)return {Magnitude=math.abs(a.X-b.X)} end})
end
local r={Position=position(-492)}
local h={Health=100}
local mar={Parent={},GetAttribute=function(_,key)if key=="DisplayName" then return "Mar Soler" end end,
 FindFirstChild=function()return r end,FindFirstChildOfClass=function()return h end}
local center={Position=position(-460)}
target={position=center.Position,label="Gardens"}
academy.selectGuide("mar","gardens")
check(academy.guideTarget.label=="Mar's work area" and not throttled,'Missing honest initial work-area destination')
academy.refreshResidentGuide(center,{mar})
check(academy.guideTarget.label=="Mar Soler" and academy.guideTarget.position==r.Position and throttled,'Nearby Mar did not replace work-area waypoint')
local saved=academy.guideTarget;local before=sets
r.Position=position(-491);academy.refreshResidentGuide(center,{mar})
check(academy.guideTarget==saved and sets==before,'Small resident movement rebuilt the route')
r.Position=position(-428);academy.refreshResidentGuide(center,{mar})
check(academy.guideTarget.position==r.Position and sets==before+1,'Route stayed at the old flowerbed')
h.Health=0;academy.refreshResidentGuide(center,{mar})
check(academy.guideTarget.label=="Mar's work area" and academy.guideTarget.position==center.Position,'Unavailable resident retained stale destination')
h.Health=100;academy.refreshResidentGuide({Position=position(-200)},{mar})
check(academy.guideTarget.label=="Mar's work area",'Distant motion replaced stable work-area destination')
click();academy.refreshResidentGuide(center,{mar})
check(not academy.guideSelection and not academy.guideTarget,'Refresh restarted a cleared guide')
data.voiceEligible=true;mic.eligible=true
check(not academy.idleChoice(),'Loading mic should not divert training')
mic.missingInput=true
check(academy.idleChoice()=='mar' and not academy.guideSelection,'Missing microphone must offer an optional path')
academy.check={near=true};local oldLevel=data.level;data.level=1
check(academy.idleChoice()=='speaker','Plaza sent a novice away from sound check')
data.activeQuest='sprint'
check(not academy.idleChoice(),'Speaker displaced an active quest')
data.activeQuest=nil;academy.idleOffer='speaker';guideTraining()
check(academy.check.skipped and academy.idleChoice()=='mar' and not academy.guideSelection,'Skip forced a route')
academy.check.skipped=nil;academy.soundCheckPassed=true;sustainedControl.holdSelected=true
check(not academy.idleChoice(),'Completion sent hold player to Mar instead of training')
academy.soundCheckPassed=nil;sustainedControl.holdSelected=nil;academy.check=nil;data.level=oldLevel
academy.idleOffer='mar';guideTraining()
check(academy.guideSelection.kind=='mar' and not academy.idleChoice(),'Mar route not respected')
click()
data.availableQuests={garden=true}
check(academy.idleChoice()=='garden','Met Mar but did not offer garden')
guideTraining();check(not opened and not academy.guideSelection,'Stale button performed a new intent')
academy.idleOffer='garden';guideTraining()
check(opened and opened[1]=='Quests' and opened[2] and opened[3]=='garden','Wrong quest focus')
data.quests={garden={claimed=true}};data.availableQuests.beach=true
check(academy.idleChoice()=='beach','Second quest not offered')
data.quests.beach={claimed=true}
for _,case in ipairs({{"delivery","pau","Pau Vidal","Market · find Pau"},{"sprint","runner","Boardwalk runner","Coast · find runner"}})do
 local id,kind,name,area=table.unpack(case)
 academy.idleOffer=academy.idleChoice()
 check(academy.idleOffer==kind and not academy.guideSelection,'Missing optional resident after Mar')
 guideTraining()
 check(academy.guideTarget.label==area,'Wrong landmark before the resident streamed in')
 local npc=table.clone(mar)
 npc.GetAttribute=function(_,key)if key=="DisplayName" then return name end end
 academy.refreshResidentGuide(center,{mar,npc})
 check(academy.guideTarget.label==name and academy.guideTarget.position==r.Position,'Did not track '..name)
 academy.refreshResidentGuide(center,{mar})
 check(academy.guideTarget.label==area,'Lost resident kept a stale waypoint')
 click()
 data.availableQuests[id]=true
 academy.idleOffer=academy.idleChoice()
 guideTraining()
 check(opened[3]==id and not academy.guideSelection,'Wrong unlocked solo task')
 data.quests[id]={claimed=true}
end
academy.idleOffer=academy.idleChoice();guideTraining()
check(academy.idleOffer=='setup' and opened[1]=='Settings' and not academy.guideSelection,'Finished solo player sent back to combat')
data.quests={};data.activeQuest='sprint';check(not academy.idleChoice(),'Active quest displaced')
data.activeQuest=nil;data.testSession=true;check(not academy.idleChoice(),'Test tools displaced')
data.testSession=false;mic.missingInput=false;mic.ready=true;check(not academy.idleChoice(),'Recovered mic stuck')
mic.ready=false;mic.input={Parent={},Active=false};mic.inactiveSince=os.clock()
check(not academy.idleChoice(),'Rerouted during mic warm-up')
mic.inactiveSince-=3
check(academy.idleChoice()=='garden','Inactive input left the player on voice training')
mic.input.Active=true
check(not academy.idleChoice(),'Reconnected input retained the inactive route')
mic.ready=false;mic.signalUnavailable=true;mic.input={Parent={},Muted=true}
check(academy.idleChoice()=='garden' and not academy.guideSelection,'Muted player lost voluntary quest')
data.activeQuest='sprint';check(not academy.idleChoice(),'Muted input overrode a timed task')
data.activeQuest=nil;mic.ready=true
check(academy.idleChoice()=='garden','Ready but muted input hid solo tasks')
mic.ready=false
mic.input.Muted=false
check(academy.idleChoice()=='garden','Lost signal omitted alternative')
mic.ready=true;data.voiceStatus='denied';data.voiceEligible=false
check(academy.idleChoice()=='garden','Denied account given a combat prompt')
Config.ResonanceLayout=true;check(not academy.idleChoice(),'Garden in Hall')
Config.ResonanceLayout=nil;retry=true;academy.idleOffer=academy.idleChoice()
guideTraining();check(retries==1 and not academy.guideSelection,'Retry directed to Rookie')
retry=false;guideTraining();check(retries==1 and not academy.guideSelection,'Expired retry changed destination')
GuiService.SelectedObject=nil
academy.idleOffer=academy.idleChoice()
opened=nil
for _,guard in ipairs({{data,'echoBoardPass',true},{GuiService,'SelectedObject',{}},
 {tracked,'Visible',false},{academy.trainingGuideButton,'Visible',false},
 {devPanel,'Visible',true},{modal,'Visible',true},{conversationPanel,'Visible',true},
 {data,'activeQuest','sprint'}})do
 local object,key,value=table.unpack(guard)
 local prior=object[key];object[key]=value
 shortcut('right')
 check(not opened and not academy.guideSelection,'Tracker shortcut bypassed '..key)
 object[key]=prior
end
shortcut('right')
check(opened and opened[1]=='Quests' and opened[3]=='garden','Controller lost the visible quest shortcut')
print('PASS',n,'actual selection lifecycle checks')
'''
def run(fragment):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=R/'tests',delete=False) as t:
  t.write(setup+fragment+checks);p=Path(t.name)
 try:return subprocess.run(['luau',str(p)],capture_output=True,text=True)
 finally:p.unlink()

result=run(f)
assert result.returncode==0,result.stdout+result.stderr
print(result.stdout.strip())
if '--negative-controls' in sys.argv:
 control='if sourceButton and GuiService.SelectedObject==sourceButton then GuiService.SelectedObject=nil end'
 start=f.index('academy.selectGuide=function(')
 selection=f[start:]
 assert selection.count(control)==1
 result=run(f[:start]+selection.replace(control,''))
 assert result.returncode!=0 and 'Guide left HUD selection active' in result.stderr,result.stdout+result.stderr
 print('PASS guide focus release negative control')
 result=run(f.replace(' and not data.echoBoardPass and not GuiService.SelectedObject',' and not GuiService.SelectedObject'))
 assert result.returncode!=0 and 'Tracker shortcut bypassed echoBoardPass' in result.stderr,result.stdout+result.stderr
 print('PASS controller ownership guard negative control')
assert s.count('academy.guideSelection={')==1
assert 'data.activeQuest==q.id and "ACTIVE"' in s and '"TRACKING"' not in s
for marker in ['"Guide_"..q.id','"GuideBoss_"..boss.id','"GuidePlace_"..place.id','choice("Guide me: "..q.name','choice("Choose a boss or place to guide me to"','academy.guide:GetStatus()','academy.guide:Destroy()']:
 assert marker in s,marker
state=s[s.index('connectClient(remotes.State.OnClientEvent'):s.index('local BeamVisuals=')]
# This span includes input handlers. Only explicit Follow may select a new
# party route and only the still-owned selection can restore a prior guide.
rally=state[state.index(' function academy.partyGuide(medal,hint)'):state.index(' function academy.partySignal()')]
assert 'academy.guideSelection==academy.rallySelection' in rally
assert rally.count('selectGuide')==2 and 'academy.selectGuide("boss",boss)' in rally and 'academy.selectGuide(previous.kind,previous.id)' in rally
assert 'connectClient(playerGui:GetAttributeChangedSignal("PartyGuidePress"),academy.partyGuide)' in state
assert 'selectGuide' not in state.replace(rally,'') and 'academy.refreshGuide()' in state
assert 'academy.guide:Step' in s
print('PASS explicit-only wiring, stage refresh, ownership and HUD source contracts')

route_menu=s[s.index('academy.guideMenu=function('):s.index('-- On landscape phones')]
map_start=s.index('  title.Text="OVERWORLD"')
map_start_cards=s[map_start:s.index('  for _,id in ipairs({"training","hall_portal"}) do',map_start)]
map_end_start=s.index('  if Config.CompactCity~=false then',map_start)
map_end_cards=s[map_end_start:s.index('  info("OPTIONAL DESTINATIONS',map_end_start)]
travel_button=s[s.index('function academy.worldTravelButton('):s.index('ownClient(function() modal.Visible=false')]
map_toggle=s[s.index('local function toggleTab('):s.index('local function toggle()',s.index('local function toggleTab('))]
map_setup=r'''
local Config={CompactCity=true}
local tabs={Map={}}
local remotes={FindFirstChild=function(_,name)assert(name=="PortalTravelRequest");return nil end}
local title,subtitle,data={},{},{activeQuest='arena_assist'}
local academy={sidebarMenu=true,guideSelection={kind='mar',id='gardens'},guideTarget={label="Mar's work area"}}
local cards,labels,clear,redraws={},{},nil,0
local modal={Visible=true}
local selected,renderedTab,renderedMenuKey,renderRevision='Map','Map','old',0
local function card(height) table.insert(cards,height);return {} end
local function label(_,text)table.insert(labels,text);return {}end
local Enum={TextTruncate={AtEnd=true}}
local UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end}
local function button(_,_,text,size,position,click)clear={text=text,size=size,pos=position,click=click}end
academy.clearGuide=function()academy.guideSelection=nil;academy.guideTarget=nil end
local function render()redraws+=1;renderRevision+=1 end
local function closeMenu()modal.Visible=false end
'''
map_checks=r'''
local function draw()
 cards,labels,clear={},{},nil
 drawMap()
end
draw()
assert(cards[1]==60 and labels[1]:find("Mar's work area",1,true),'Selected route was below the first short Map view')
assert(clear.size[2]==44 and clear.pos[4]+44<=cards[1],'Short route Clear was clipped')
assert(#cards==2,'Active route card was duplicated')
local firstClear=clear.click
modal.Visible=false;firstClear()
assert(academy.guideSelection and redraws==0,'Hidden Map Clear removed the route')
toggleTab('Map')
assert(modal.Visible and not renderedTab and not renderedMenuKey,'Short Map reopened at the old scroll with an active route')
redraws=0
firstClear()
assert(academy.guideSelection and redraws==0,'Reopened Map accepted a stale Clear action')
draw()
firstClear=clear.click
academy.guideSelection={kind='boss',id='aurelia'}
firstClear()
assert(academy.guideSelection and academy.guideSelection.id=='aurelia' and redraws==0,'Stale Map Clear removed a newer route')
draw();clear.click()
assert(not academy.guideSelection and data.activeQuest=='arena_assist' and redraws==1,'Map Clear changed the active quest or failed to clear the route')
draw()
assert(cards[1]==300,'Idle Map no longer puts its normal destinations first')
modal.Visible=false;renderedTab='Map';renderedMenuKey='idle';toggleTab('Map')
assert(renderedTab=='Map' and renderedMenuKey=='idle','Idle Map lost its remembered scroll')
print('PASS active short Map route, clear ownership and idle ordering')
'''
def check_map(position=map_start_cards, menu=route_menu, toggle=map_toggle, failure=None):
 fragment=map_setup+menu+toggle+travel_button+'\nlocal function drawMap()\n'+position+'\ncard(300)\n'+map_end_cards+'\nend\nend\n'+map_checks
 with tempfile.TemporaryDirectory() as directory:
  path=Path(directory)/'map-guide.luau'
  path.write_text(fragment,encoding='utf-8')
  result=subprocess.run(['luau',str(path)],capture_output=True,text=True)
 if failure:
  assert result.returncode and failure in result.stderr,result.stdout+result.stderr
  print('PASS negative control:',failure)
 else:
  assert not result.returncode,result.stderr
  print(result.stdout,end='')

check_map()
if '--negative-controls' in sys.argv:
 check_map(map_start_cards.replace('if routeOnTop then','if false then'),failure='Selected route was below the first short Map view')
 check_map(menu=route_menu.replace(' or academy.guideSelection~=selection',''),failure='Stale Map Clear removed a newer route')
 check_map(menu=route_menu.replace(' or revision~=renderRevision',''),failure='Reopened Map accepted a stale Clear action')
 check_map(toggle=map_toggle.replace('and academy.guideTarget then resetScroll=true','and false then resetScroll=true'),failure='Short Map reopened at the old scroll with an active route')

# Render the actual HUD block with a selected guide and staged routing/level state.
visibility_guard=s[s.index(' local guideVisible='):s.index(' academy.compactObjective.Visible=academy.shortObjective and')]
render=visibility_guard+s[s.index(' local guideUsesTracker=false'):s.index('\n tracked.Visible=')]
arrival=r'''
local n=0
local UDim2={fromOffset=function(...)return {...} end}
local viewport,touch,tracked,devPanel={X=844,Y=390},true,{Position={Y={Offset=0}}},{Visible=false}
local showQuest,gameplayVisible=true,true
local data={level=9}
local reminders=0
local function notify(text,urgent,key)
 assert(not urgent and key=="masteryCounter" and text:find("Pendulum"))
 reminders+=1
end
local localFlightTools=false
local Config={GetQuest=function()return nil end}
local mode,compact,distance='Arrived',true,8
local health,state=265,'Moving'
local serverNow,deadline=10000,nil
local attackAttrs={}
local targetSerial
local root={Position={X=0,Y=0,Z=0}}
local p={Character={FindFirstChild=function()return root end,GetAttribute=function(_,key)
 if key=='BossTarget_metronome' then return targetSerial end
end}}
local markers={}
local warningAttrs={BossAttackSerial=9,BossMarkerCount=1,BossAttackHint='Leave the sweep lane'}
local warning={GetAttribute=function(_,key)return warningAttrs[key]end,GetChildren=function()return markers end}
local voiceCooldown,protectionRemaining=0,0
local sustainedControl,voiceActive
local windowFocused,inputMuted,blocked=true,false,false
local function voiceEligibilityHint()return nil,inputMuted end
local function beamBlocked()return blocked end
local boss={GetAttribute=function(_,key)
 if key=='BossHealth' then return health end
 if key=='BossState' then return state end
 if key=='BossRespawnAt' then return deadline end
 return attackAttrs[key]
end,FindFirstChild=function(_,name)if name=='DodgeWarning' then return warning end end}
local encounter=boss
local bosses={FindFirstChild=function(_,id)
 assert(id=='metronome','Wrong boss queried for arrival')
 return encounter
end}
local world={FindFirstChild=function(_,name) if name=='BossEncounters' then return bosses end end}
local workspace={FindFirstChild=function(_,name) if name=='ScreamSimulatorWorld' then return world end end}
local academy={
 guideLayout=function()return 0,0,245,44,compact end,
 guidePanel={},guideText={},
 compactObjective={},
 guideTarget={label="Whispering Metronome · Lv 10",minimumLevel=10},
 guideSelection={kind="boss",id="metronome"},
 guide={GetStatus=function(_,show) return mode,distance,(distance==8 or stepCue) and 'NW' or nil,show and stepCue or nil end},
}
local function render()
'''
expected=r'''
end
local function check(text)
 render()
 assert(academy.guideText.Text==text, 'Guide showed '..academy.guideText.Text..' instead of '..text)
 n+=1
end
check("Hit boss to join")
academy.masteryReminder={selection=academy.guideSelection,hint="Pendulum"}
check("Hit boss to join")
assert(reminders==0,"Under-level mastery reminder")
academy.refreshCompactObjective(false,0,serverNow)
assert(academy.compactObjective.Text=="Hit boss to join\nClear guide","Compact boss guide blocked an early fight")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nHit boss","Tight boss guide blocked an early fight")
data.testSession=true
check("Rejoin to fight")
data.testBeamDamageAvailable=true
check("Hit boss to join")
data.testBeamDamageAvailable=nil
localFlightTools=true
check("Hit boss to join")
data.testSession=false
localFlightTools=false
data.level=10
academy.masteryReminder={selection=academy.guideSelection,hint="Pendulum"}
check("Hit boss to join")
check("Hit boss to join")
assert(reminders==1 and not academy.masteryReminder,"Arrival reminder not consumed exactly once")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nHit boss","Tight boss guide lost the action to join")
compact=false
check("Whispering Metronome · Lv 10\nHit boss to join")
sustainedControl={armed=false,gate={needsQuiet=false}}
data.micReady=false
check("Whispering Metronome · Lv 10\nCheck the Beams button")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nBeams","Tight boss guide lost the microphone cue")
data.micReady=true
check("Whispering Metronome · Lv 10\nTurn Beams on")
academy.refreshCompactObjective(false,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="Turn Beams on\nClear guide","Compact boss guide lost the arming cue")
sustainedControl.armed=true
check("Whispering Metronome · Lv 10\nAim at boss and speak")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nAim\nSpeak","Tight boss guide lost how to attack")
state='Windup'
attackAttrs={BossAttackSerial=9,BossAttackAt=10001,BossStateAt=9999}
targetSerial=9
data.bossRewardDeadlines={metronome=10209}
check("Whispering Metronome · Lv 10\nIncoming attack")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nAttack","Tight guide hid the incoming targeted strike")
markers={{Name='Hazard',IsA=function(_,class)return class=='Part' end,
 CFrame={PointToObjectSpace=function(_,pos)return pos end},Shape={Name='Block'},Size={X=8,Z=24}}}
data.level=1
check("Whispering Metronome · Lv 10\nLeave the sweep lane")
academy.refreshCompactObjective(false,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="Move clear\nClear guide","Compact guide hid how to react")
data.level=10
-- Feed the bearing from the encounter classifier through both actual compact guide layouts.
local committedHint=academy.committedBossHint
for _,bearing in ipairs({"left","right","ahead","behind","ahead-left","ahead-right","back-left","back-right"}) do
 academy.committedBossHint=function()return "Gap "..bearing end
 academy.refreshCompactObjective(false,voiceCooldown,serverNow,false,voiceActive)
 assert(academy.compactObjective.Text=="Gap "..bearing.."\nClear guide","Compact guide lost the gap bearing")
 academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
 local depth,side=string.match(bearing,"^(%a+)%-(%a+)$")
 local expected=depth and ((depth=="ahead" and "Ahead" or "Back").."\n"..side) or "Gap\n"..bearing
 assert(academy.compactObjective.Text=="CLEAR\n"..expected,"Tight guide lost the gap bearing")
end
academy.committedBossHint=committedHint
root.Position={X=7,Y=0,Z=0}
check("Whispering Metronome · Lv 10\nStay in the clear")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nStay\nclear","Tight guide told a safe player to move")
root.Position={X=0,Y=0,Z=0}
academy.trainingMovement="KNOCKDOWN"
check("Whispering Metronome · Lv 10\nIncoming attack")
academy.trainingMovement=nil
protectionRemaining=2
check("Whispering Metronome · Lv 10\nReward cooldown 209s")
protectionRemaining=0
targetSerial=8
check("Whispering Metronome · Lv 10\nReward cooldown 209s")
targetSerial=9
attackAttrs.BossAttackImpactSerial=9;attackAttrs.BossAttackImpactAt=10001;serverNow=10001.1
check("Whispering Metronome · Lv 10\nReward cooldown 208s")
attackAttrs.BossAttackImpactSerial=nil;serverNow=10001.26
check("Whispering Metronome · Lv 10\nReward cooldown 208s")
data.bossRewardDeadlines=nil
check("Whispering Metronome · Lv 10\nWatch the boss")
academy.refreshCompactObjective(false,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="Watch the boss\nClear guide","Compact guide lost the expired-windup cue")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nWatch","Tight guide lost the expired-windup cue")
protectionRemaining=2
check("Whispering Metronome · Lv 10\nWait for spawn shield")
protectionRemaining=0;academy.trainingMovement="FINISH DODGE"
check("Whispering Metronome · Lv 10\nFinish your dodge")
academy.trainingMovement=nil
attackAttrs.BossAttackImpactSerial=9;attackAttrs.BossAttackImpactAt=10001.29;serverNow=10001.30
check("Whispering Metronome · Lv 10\nAim at boss and speak")
attackAttrs.BossAttackImpactSerial=nil;attackAttrs.BossAttackImpactAt=nil
attackAttrs.BossStateAt=10002;serverNow=10002.01
check("Whispering Metronome · Lv 10\nAim at boss and speak")
attackAttrs.BossAttackAt=10004
check("Whispering Metronome · Lv 10\nLeave the sweep lane")
state,serverNow='Moving',10000
data.bossRewardDeadlines=nil
voiceCooldown=3
check("Whispering Metronome · Lv 10\nWait for beam cooldown")
academy.refreshCompactObjective(true,voiceCooldown,serverNow,false,voiceActive)
assert(academy.compactObjective.Text=="CLEAR\nWait","Tight boss guide lost the cooldown")
voiceCooldown=0; sustainedControl.gate.needsQuiet=true
check("Whispering Metronome · Lv 10\nGo quiet, then speak")
sustainedControl.gate.needsQuiet=false; sustainedControl.attack={}
check("Whispering Metronome · Lv 10\nStarting beam…")
sustainedControl.attack.acknowledged=true; voiceActive=true
check("Whispering Metronome · Lv 10\nKeep aiming")
sustainedControl.attack=nil
check("Whispering Metronome · Lv 10\nBeam ending")
voiceActive=false;protectionRemaining=2
check("Whispering Metronome · Lv 10\nWait for spawn shield")
protectionRemaining=0;academy.trainingMovement="FINISH DODGE"
check("Whispering Metronome · Lv 10\nFinish your dodge")
academy.trainingMovement="KNOCKDOWN"
check("Whispering Metronome · Lv 10\nRecovering from knockdown")
academy.trainingMovement=nil
inputMuted=true
check("Whispering Metronome · Lv 10\nCheck the Beams button")
inputMuted=false;blocked=true
check("Whispering Metronome · Lv 10\nCheck the Beams button")
blocked=false;windowFocused=false
check("Whispering Metronome · Lv 10\nCheck the Beams button")
windowFocused=true;sustainedControl=nil
data.bossRewardDeadlines={metronome=10209.25}
check("Whispering Metronome · Lv 10\nReward cooldown 210s")
academy.refreshCompactObjective(false,0,serverNow)
assert(academy.compactObjective.Text=="Loot wait 210s\nClear guide","Compact boss cooldown needs a shorter label")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nLoot wait","Tight boss guide hides the reward cooldown")
compact=true
check("Reward cooldown 210s")
serverNow=10209.25
check("Hit boss to join")
serverNow=10000
health=0
check("Boss defeated")
deadline=10090
check("Returns in 90s")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nBack 90s","Tight boss guide lost the return countdown")
serverNow=10087.01
check("Returns in 3s")
health,state=265,"Defeated"
check("Returns in 3s")
serverNow=10089.99
check("Returns in 1s")
serverNow=10090
check("Boss defeated")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nDefeated","Tight boss guide lost the defeated state")
serverNow=10089.99
state="Idle"
check("Reward cooldown 120s")
encounter=nil
check("Boss unavailable")
academy.refreshCompactObjective(true,0,serverNow)
assert(academy.compactObjective.Text=="CLEAR\nNo boss","Tight boss guide reported an unavailable boss as ready")
encounter=boss
health,state=265,nil
check("Boss unavailable")
health,state=nil,"Moving"
check("Boss unavailable")
health,state=0,"Defeated"
data.level=9
check("Returns in 1s")
mode,compact,distance="Follow the markers",true,42
check("Follow markers · 42 studs")
stepCue="Ahead left"
check("Ahead left · 42 studs")
stepCue=nil
mode,distance="Arrived",nil
local formerTraining={kind="place",id="training"}
academy.trainingGuideTarget={label="Rookie Training"}
academy.trainingGuideFighter={Parent={},GetAttribute=function()return true end}
academy.trainingReachSelection=formerTraining
academy.trainingReachCharacter=p.Character
academy.guideSelection={kind="place",id="coast"}
academy.guideTarget={label="Coast"}
check("Arrived")
print("PASS",n,"actual guide HUD state checks")
'''
compact_start=s.index('academy.bossArrivalVoiceText=')
compact_end=s.index('function academy.refreshMenuCaption(',compact_start)
compact_source=(s[s.index('academy.residentStops='):s.index('function academy.resolveGuide(')]
 +s[s.index('function academy.portraitRail('):s.index('function academy.trackerLayout(')]
 +s[compact_start:compact_end])
training_source=s[s.index('function academy.trainingArrival('):compact_start]
opening_start=s.index('function academy.bossOpeningStatus(')
opening_source=s[opening_start:s.index('local function bossTargetInfo(',opening_start)]
boss_rules=(R/'src/ReplicatedStorage/Shared/BossRules.luau').read_text()

def check_arrival(source, failure=None, compact=compact_source):
 with tempfile.TemporaryDirectory() as directory:
  p=Path(directory)/'guide-arrival.luau'
  p.write_text(arrival.removesuffix('local function render()\n')+
   'academy.BossRules=(function()\n'+boss_rules+'\nend)()\n'+opening_source+training_source+compact+
   'local function render()\n'+source+expected,encoding='utf-8')
  result=subprocess.run(['luau',str(p)],capture_output=True,text=True)
 if failure:
  assert result.returncode and failure in result.stderr,result.stdout+result.stderr
  print('PASS negative control:', failure)
 else:
  assert not result.returncode,result.stderr
  print(result.stdout,end='')

check_arrival(render)
if '--negative-controls' in sys.argv:
 check_arrival(render,'Watch the boss',
  compact_source.replace('if phase=="WindupExpired" and not shielded and not academy.trainingMovement then','if false then'))
 check_arrival(render,'Wait for spawn shield',
  compact_source.replace('phase=="WindupExpired" and not shielded and not academy.trainingMovement','phase=="WindupExpired"'))
 check_arrival(render,'Finish your dodge',
  compact_source.replace('phase=="WindupExpired" and not shielded and not academy.trainingMovement','phase=="WindupExpired" and not shielded'))
 check_arrival(render,'Check the Beams button',
  compact_source.replace('if not sustainedControl then return "Hit boss to join","Hit boss" end',
                         'if true then return "Hit boss to join","Hit boss" end'))
 check_arrival(render,'Tight boss guide lost how to attack',
  compact_source.replace('"Aim\\nSpeak"','"Hit boss"'))
 check_arrival(render,'Wait for beam cooldown',
  compact_source.replace('bossOpeningStatus((voiceCooldown or 0)>0,','bossOpeningStatus(false,'))
 check_arrival(render,'Reward cooldown 209s',compact_source.replace('rewardDeadline>serverNow','rewardDeadline<serverNow'))
 check_arrival(render,'Guide showed Returns in 0s instead of Boss defeated',compact_source.replace('deadline>serverNow','deadline>=serverNow'))
 check_arrival(render,'Guide showed Returns in 2s instead of Returns in 3s',compact_source.replace('math.ceil(deadline-serverNow)','math.floor(deadline-serverNow)'))
 check_arrival(render,'Compact boss guide blocked an early fight',
  compact_source.replace('and selection.kind=="boss" and target','and false and target'))
 check_arrival(render,'instead of Rejoin to fight',
  compact_source.replace('if data.testSession and not localFlightTools and data.testBeamDamageAvailable~=true then', 'if false then'))
 check_arrival(render,'Incoming attack',
  compact_source.replace('if not shielded and phase=="Windup"','if false and phase=="Windup"'))
 check_arrival(render,'Reward cooldown 209s',
  compact_source.replace('and academy.BossRules.WarningTargets(character,id,boss:GetAttribute("BossAttackSerial")) then','then'))
 check_arrival(render,'Reward cooldown 208s',
  compact_source.replace('academy.bossDisplayPhase(boss,serverNow)','boss:GetAttribute("BossState")'))
 check_arrival(render,'instead of Whispering Metronome · Lv 10\nAim at boss and speak',
  compact_source.replace('and academy.BossRules.WarningTimeOpen(boss:GetAttribute("BossAttackAt"),serverNow)',''))
 check_arrival(render,'Incoming attack',
  compact_source.replace('root and not academy.trainingMovement and academy.committedBossHint','root and academy.committedBossHint'))
