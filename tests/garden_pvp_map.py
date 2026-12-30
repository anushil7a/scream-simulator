"""Actual Map10 shape/projection and local zone cue with GUI doubles; no native/device claim."""
from pathlib import Path
import subprocess,tempfile,argparse
R=Path(__file__).resolve().parents[1]
layout=(R/'src/ReplicatedStorage/Shared/CompactLayout.luau').read_text()
config=(R/'src/ReplicatedStorage/Shared/Config.luau').read_text()
config='\n'.join(line for line in config.splitlines() if line.startswith(('function Config.HasGardenPvp(', 'function Config.InGardenPvp(', 'function Config.InArena(')))
source=(R/'src/StarterPlayer/StarterPlayerScripts/CityMap.luau').read_text()
client=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
zone=client[client.index('function academy.updateStrikeClock('):client.index('\nlocal ',client.index('function academy.layoutZone('))]
# End on the next top-level block after both exact helper bodies.
zone=zone[:zone.index('\nend',zone.index('function academy.layoutZone('))+4]
zone=client[client.index('function academy.bossInsideRing('):client.index('function academy.bossEncounters(')]+zone
guide_start=client.index('academy.guide=academy.NavigationGuide.new(gui,function(ground)')
guide=client[guide_start:client.index('\nownClient(',guide_start)]
PRE=r'''
local hallLayout=require('../prototypes/resonance-arena/Layout')
local n=0;local function check(v,m)assert(v,m);n+=1 end
local function near(a,b)return math.abs(a-b)<1e-8 end
local Vector3={}
local vector={__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end}
function Vector3.new(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector)end
local Vector2={new=function(x,y)return {X=x,Y=y}end}
local UDim2={new=function(x,ox,y,oy)return {X={Scale=x,Offset=ox},Y={Scale=y,Offset=oy}}end,fromScale=function(x,y)return {X={Scale=x,Offset=0},Y={Scale=y,Offset=0}}end,fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}}end}
local UDim={new=function(s,o)return {Scale=s,Offset=o}end}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local Enum={Font={GothamBold=1,GothamMedium=2},AspectType={FitWithinMaxSize=1}}
local objects={};local Instance={new=function(c)local o={ClassName=c};table.insert(objects,o);return o end}
local Layout=(function()
'''
BRIDGE=r'''
end)()
local Config={CompactCity=true,MapMin=Layout.BoundsMin,MapMax=Layout.BoundsMax,ZoneMin=Layout.ZoneMin,ZoneMax=Layout.ZoneMax}
local CompactLayout=Layout
'''
bosses=(R/'src/ReplicatedStorage/Shared/BossCatalog.luau').read_text(encoding='utf-8')
CATALOG='\nlocal actualCatalog=(function()\n'+bosses.replace('local Layout=require(script.Parent.CompactLayout)','')+r'''
end)()
'''
# check_arena.py reads this literal in isolation for its territory-only harness.
BRIDGE2=r'''
local BossCatalog=actualCatalog or {Entries={}}
local node={};function node:WaitForChild(name)return name=='Shared' and self or name end
local game={GetService=function()return node end}
local TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')
local function require(name)if name=='Config'then return Config elseif name=='CompactLayout'then return Layout elseif name=='BossCatalog'then return BossCatalog else error(name)end end
local CityMap=(function()
'''
POST=r'''
end)()
local function find(parent,name)for _,o in ipairs(objects)do if o.Parent==parent and o.Name==name then return o end end end
local full=CityMap.create({});local mini=CityMap.create({},true)
check(#Layout.GardenPvpRects>5 and #Layout.GardenPvpEdges>0,'Clipped canonical footprint absent')
check(full.arrow and not mini.arrow,'Existing modal/mini marker policy changed')
for i in ipairs(Layout.MapLandmarks)do
 local pin=find(full.map,'Landmark'..i)
 if pin then check(pin.ZIndex>2,'Map labels covered by territory fill')end
end
check(CityMap.mapHelp:find('Red: PvP',1,true) and not CityMap.mapHelp:find('North',1,true),'Legend/compass policy wrong')
for i,boss in ipairs(BossCatalog.Entries) do
 local pin=find(full.map,'BossPin_'..boss.id)
 check(pin and not find(mini.map,pin.Name),'Missing full boss pin or boss leaked to HUD')
 for j,v in ipairs(Layout.MapLandmarks) do
  if v.x==boss.x and v.z==boss.z then
   check(not find(full.map,'Landmark'..j),'Duplicate landmark under boss')
   check(CityMap.encounters[i]:find('B'..i..'  '..v.name:gsub('^%d+ ',''),1,true),'Missing shared landmark in legend')
  end
 end
end
for width=374,488 do
 local layout=CityMap.MiniLayout({X=width,Y=844},true,false)
 check(14+layout.height+8<=160.001 or width-layout.width-14>=314,'Quest tracker overlaps tall map')
end
local preview=CityMap.overview({})
full.overview=preview
local actor={Parent=true,Position=Vector3.new(25,0,45),CFrame={LookVector=Vector3.new(0,0,-1)}}
CityMap.update(full,actor)
check(preview.Visible and preview.Position==full.dot.Position,'Overview player lagged behind full map')
for _,boss in ipairs(BossCatalog.Entries) do
 local dot=find(preview.Parent,'Boss_'..boss.id)
 local pin=find(full.map,'BossPin_'..boss.id)
 check(dot and near(dot.Position.X.Scale,pin.Position.X.Scale) and near(dot.Position.Y.Scale,pin.Position.Y.Scale),'Overview boss position diverged')
 check(not find(mini.map,'Boss_'..boss.id),'Overview dots leaked into HUD')
end
CityMap.update(full,nil)
check(not preview.Visible,'Missing character retained overview player')
for _,width in ipairs({220,261,310}) do
 local right=-1
 for i=1,3 do
  local badge=find(full.map,'TrainingTier_TrainingPad'..i)
  local x=badge.Position.X.Scale*width+badge.Position.X.Offset-badge.AnchorPoint.X*badge.Size.X.Offset
  check(x>=right+2,'Training labels overlap')
  right=x+badge.Size.X.Offset
 end
end
for _,view in ipairs({full,mini})do
 for i,home in ipairs(Layout.TrainingHomes)do
  local mark=find(view.map,'Footprint_TrainingPad'..i);check(mark~=nil,'Sparring map footprint missing')
  local a,b=CityMap.Project(home.x-32,home.z-32),CityMap.Project(home.x+32,home.z+32)
  check(near(mark.Position.X.Scale,a.X.Scale) and near(mark.Position.Y.Scale,a.Y.Scale)
   and near(mark.Size.X.Scale,b.X.Scale-a.X.Scale) and near(mark.Size.Y.Scale,b.Y.Scale-a.Y.Scale),'Sparring circle projection lost its diameter')
  local rounded=false
  for _,o in ipairs(objects)do if o.Parent==mark and o.ClassName=='UICorner' and o.CornerRadius.Scale==.5 then rounded=true end end
  check(rounded,'Sparring map still shows a square')
 end
 for i,r in ipairs(Layout.GardenPvpRects)do
  local f=find(view.map,'GardenPvp_'..i);check(f~=nil,'Missing canonical rect')
  local a,b=CityMap.Project(r.minX,r.minZ),CityMap.Project(r.maxX,r.maxZ)
  check(near(f.Position.X.Scale,a.X.Scale)and near(f.Position.Y.Scale,a.Y.Scale),'PvP rect translated from world shape')
  check(near(f.Size.X.Scale,b.X.Scale-a.X.Scale)and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale),'PvP rect dimensions changed')
  check(f.BackgroundTransparency>0 and f.BackgroundTransparency<1 and not f.Active and not f.Selectable and not f.Interactable,'PvP fill not passive/translucent')
  for _,o in ipairs(objects)do check(not(o.Parent==f and o.ClassName=='UIStroke'),'Individual rect seam drawn')end
 end
 for i,e in ipairs(Layout.GardenPvpEdges)do
  local f=find(view.map,'GardenPvpEdge_'..i);check(f~=nil,'Missing exterior segment')
  local a=CityMap.Project(math.min(e.x1,e.x2),math.min(e.z1,e.z2))
  local b=CityMap.Project(math.max(e.x1,e.x2),math.max(e.z1,e.z2))
  check(near(f.Position.X.Scale,a.X.Scale)and near(f.Position.Y.Scale,a.Y.Scale),'Exterior edge shifted')
  check(near(f.Size.X.Scale,b.X.Scale-a.X.Scale)and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale),'Exterior edge distorted')
  local mx,mz=(e.x1+e.x2)/2,(e.z1+e.z2)/2
  check(Layout.InGardenPvpXZ(mx+e.inX*.01,mz+e.inZ*.01)~=Layout.InGardenPvpXZ(mx-e.inX*.01,mz-e.inZ*.01),'False interior seam')
 end
 local stadium=find(view.map,'ArenaBoundary');local a,b=CityMap.Project(Config.ZoneMin.X,Config.ZoneMin.Z),CityMap.Project(Config.ZoneMax.X,Config.ZoneMax.Z)
 check(near(stadium.Position.X.Scale,a.X.Scale)and near(stadium.Position.Y.Scale,a.Y.Scale)and near(stadium.Size.X.Scale,b.X.Scale-a.X.Scale)and near(stadium.Size.Y.Scale,b.Y.Scale-a.Y.Scale),'Existing stadium outline changed')
end
local w,d=Config.MapMax.X-Config.MapMin.X,Config.MapMax.Z-Config.MapMin.Z
for x=-320,320,5 do for z=-180,190,5 do
 local projected=CityMap.Project(x,z)
 local painted=false
 for i,r in ipairs(Layout.GardenPvpRects)do
  local f=find(full.map,'GardenPvp_'..i)
  if projected.X.Scale>=f.Position.X.Scale-1e-8 and projected.X.Scale<=f.Position.X.Scale+f.Size.X.Scale+1e-8 and projected.Y.Scale>=f.Position.Y.Scale-1e-8 and projected.Y.Scale<=f.Position.Y.Scale+f.Size.Y.Scale+1e-8 then painted=true end
 end
 if x~=-190 and x~=170 and z~=95 and z~=125 and x~=-108 and x~=-72 and z~=-170 and z~=-70 and x~=300 and z~=25 and z~=55 then
  check(painted==Config.InGardenPvp(Vector3.new(x,20,z)),'Projected PvP fill diverged from canonical server function')
 end
end end
local zoneValues={Text='',TextBounds={X=112},Size=UDim2.fromOffset(240,24)};local zoneWrites=0
local zoneShade={Enabled=true}
local trainingCues,gameplayAudio=0,{}
local function playGameplayCue(kind)
 check(kind=="TrainingWarning","Unexpected warning sound")
 trainingCues+=1
end
local zone=setmetatable({},{__index=zoneValues,__newindex=function(_,key,value)zoneWrites+=1;zoneValues[key]=value end});local white,gold,dark='white','gold','dark';local academy={TrainingRules=TrainingRules,strikeClockRight={Visible=false},strikeClock={Size=UDim2.fromOffset(0,0),Visible=false}};local root={Position=Vector3.new(0,20,0)}
function zoneValues:FindFirstChild(name)if name=='AcademyDepth' then return zoneShade end end
local function normalZoneStyle()
 return zone.Font==Enum.Font.GothamMedium and zone.BackgroundColor3==dark
  and zone.BackgroundTransparency==.08 and zoneShade.Enabled
end
local bossHint,arenaBossHint,protectionEnds
local attributes={};local humanoid={Health=100}
local character={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return humanoid end,GetAttribute=function(_,key)return attributes[key]end}
local p={Character=character,GetAttribute=function(_,name)
 if name=='PartySize' or name=='PartyExitLock' then return attributes[name] end
 if name=='ProtectionEnds' then return protectionEnds end
 if name=='ArenaBossCombatHint' then return arenaBossHint end
 if name=='BossCombatHintSource' then return nil end
 return bossHint
end}
local now=10
local workspace={GetServerTimeNow=function()return now end}
local function typeof(value)return type(value)=='table' and 'Vector3' or type(value)end
local data,gui={},{}
local ahead,classified,allowsRouteLights
academy.NavigationCatalog={AvoidWater=true}
academy.NavigationGuide={new=function(_,classifier,allowsLights,avoidWater)
 check(avoidWater==true,'Paired guide lost its lethal water policy')
 classified=classifier;allowsRouteLights=allowsLights
 return {HasPvPAhead=function()return ahead==true end}
end}
'''
visibility=next(line for line in client.splitlines() if line.startswith(' zone.Visible=gameplayVisible'))
POST2="local function zoneShown(gameplayVisible)\n"+visibility+"\n return zone.Visible\nend\n"+r'''
do
 local clock=academy.strikeClock
 local stamp={BossAttackStartAt=10,BossStateAt=10,BossAttackAt=12,BossWindupUntil=12}
 local model={GetAttribute=function(_,key)return stamp[key]end}
 academy.updateStrikeClock(model,10.5)
 check(clock.Visible and clock.Size.X.Offset==36,'Wrong windup time on late arrival')
 academy.updateStrikeClock(model,11.5)
 check(clock.Visible and clock.Size.X.Offset==12,'Timer did not shrink')
 local right=academy.strikeClockRight
 check(right.Visible and right.Size.X.Offset==12,'Right timer did not mirror left')
 zone.TextBounds.X=190
 academy.updateStrikeClock(model,10)
 check(clock.Size.X.Offset==9 and right.Size.X.Offset==9,'Countdown crossed text gutter')
 zone.TextBounds.X=230
 academy.updateStrikeClock(model,10)
 check(not clock.Visible and not right.Visible,'Countdown covered long label')
 zone.TextBounds.X=112
 academy.updateStrikeClock(model,11)
 academy.updateStrikeClock(model,12)
 check(not clock.Visible and not right.Visible,'Timer extended through impact grace')
 stamp.BossWindupUntil=14
 academy.updateStrikeClock(model,11)
 check(not clock.Visible,'Mixed timing displayed')
 stamp.BossWindupUntil=12;stamp.BossStateAt=9
 academy.updateStrikeClock(model,11)
 check(not clock.Visible,'Stale state accepted')
 stamp.BossStateAt=10
 academy.updateStrikeClock(model,11)
 local oldNow=now
 now=11;academy.zoneBoss=model
 academy.layoutZone({X=260,Y=540},true,{})
 check(not clock.Visible and not right.Visible,'Resize left wide timer across narrow text')
 academy.layoutZone({X=1280,Y=720},false,{Size=UDim2.fromOffset(250,28)})
 check(clock.Visible and right.Visible,'Resize failed to restore timer')
 now=oldNow
 academy.refreshZone()
 check(not clock.Visible,'Lost target kept clock')
end
academy.hideSafeStatus=true
academy.refreshZone();check(zone.Text=='GARDEN • PvP ON','Current local garden cue missing')
check(zoneShown(true) and not zoneShown(false),'PvP should remain visible whenever gameplay is visible')
bossHint='Step off the circles';academy.refreshZone();check(zone.Text=='GARDEN • PvP ON','Boss hint must not obscure active PvP')
root.Position=Vector3.new(0,20,110);academy.refreshZone()
check(zone.Text==bossHint,'Boss hint did not use existing safe status lane')
check(zoneShown(true),'Safe status preference removed boss warning')
bossHint=nil
attributes.TrainingStrikeAt=11;attributes.TrainingStrikeCenter=Vector3.new(0,17,110)
academy.refreshZone();check(zone.Text=='MOVE OR DODGE','Targeted strike did not reach the status lane')
check(academy.trainingWarning==true,'Training arrival did not receive the targeted strike')
check(zoneShown(true),'Safe status preference removed training warning')
check(zone.Font==Enum.Font.GothamBold and zone.TextColor3==white,'Training warning lost steady bold light text')
local danger=zone.BackgroundColor3
check(type(danger)=='table' and danger[1]==85 and danger[2]==31 and danger[3]==38
 and zone.BackgroundTransparency==.02,'Training warning did not use an opaque danger plate')
check(not zoneShade.Enabled,'Training warning retained a dimming gradient')
local warningWrites=zoneWrites
for _,time in ipairs({10.2,10.6,10.99})do now=time;academy.refreshZone() end
check(zoneWrites==warningWrites,'Stable training warning restyled as windup advanced')
now=10
root.Position=Vector3.new(4,20,110);academy.refreshZone();check(zone.Text=='MOVE OR DODGE','Warning ended on the inclusive strike edge')
root.Position=Vector3.new(4.1,20,110);academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Leaving the circle retained the training cue')
check(academy.trainingWarning==false,'Training arrival retained the strike outside its radius')
root.Position=Vector3.new(0,23.01,110);academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Ground warning retained above the damage band')
root.Position=Vector3.new(0,20,110);academy.refreshZone();check(zone.Text=='MOVE OR DODGE','Crossing back into the circle missed the warning')
check(trainingCues==1,"Missing warning or repeated sound on re-entry")
attributes.TrainingStrikeTier='brawler';attributes.TrainingStrikeHome=root.Position
attributes.TrainingStrikeOrigin=Vector3.new(0,20,96)
academy.refreshZone();check(zone.Text=='SIDESTEP' and academy.trainingDrill=='SIDESTEP','Lane warning lost its instruction')
root.Position=Vector3.new(3,20,110);academy.refreshZone()
check(not academy.trainingWarning and not academy.trainingDrill,'Old round warning leaked into a sidestep lane')
attributes.TrainingStrikeTier='elite'
root.Position=Vector3.new(9,20,110);academy.refreshZone()
check(zone.Text=='FIND THE GAP' and academy.trainingWarning,'Outer fan ray did not warn')
root.Position=Vector3.new(4,20,110);academy.refreshZone()
check(not academy.trainingWarning and not academy.trainingDrill,'Gap between rays still shows a dodge warning')
attributes.TrainingStrikeTier=nil;attributes.TrainingStrikeHome=nil;attributes.TrainingStrikeOrigin=nil
root.Position=Vector3.new(0,20,110)
humanoid.Health=0;academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Dead character retained the training cue')
humanoid.Health=100
bossHint='Step off the circles';academy.refreshZone();check(zone.Text==bossHint,'Training cue displaced the boss cue')
local function checkEscape()
 check(zone.Font==Enum.Font.GothamBold and zone.TextColor3==white and not zoneShade.Enabled
  and zone.BackgroundTransparency==.02 and zone.BackgroundColor3[1]==85,'Boss escape lost danger contrast')
end
checkEscape()
bossHint='Stay in the clear';academy.refreshZone()
check(normalZoneStyle() and zone.TextColor3==gold,'Clear cue retained danger style')
bossHint='Step forward or back';academy.refreshZone();checkEscape()
bossHint=nil
now=11.1;academy.refreshZone();check(zone.Text=='MOVE OR DODGE','Training cue disappeared before a delayed impact')
attributes.TrainingStrikeAt=nil;academy.refreshZone()
check(zone.Text=='SAFE • PvP OFF','Cleared training strike retained grace')
check(normalZoneStyle() and zone.TextColor3==white,'Warning styling leaked into ordinary status')
check(not zoneShown(true),'Safe status preference did not hide the ordinary badge')
academy.hideSafeStatus=false;check(zoneShown(true),'Ordinary status did not restore on toggle')
academy.hideSafeStatus=true
attributes.TrainingStrikeAt=11
now=11.25;academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Expired training cue retained')
attributes.TrainingStrikeAt=math.huge;academy.refreshZone()
check(zone.Text=='SAFE • PvP OFF','Invalid training deadline retained the cue')
attributes.TrainingStrikeAt=nil
root.Position=Vector3.new(0,20,110);academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Cafe path HUD unsafe')
academy.BossCatalog={Entries={{x=0,y=20,z=110,radius=10,engageHeight=12}}}
academy.refreshZone()
check(academy.inBossRing and zone.Text=='BOSS RING • PvP OFF','Boss ring promised safety')
root.Position=Vector3.new(10,32,110);academy.refreshZone()
check(zone.Text=='BOSS RING • PvP OFF','Ring boundary lost')
bossHint='Clear both lines';academy.refreshZone()
check(academy.inBossRing and zone.Text==bossHint and academy.zoneWarning,'Boss label displaced attack')
bossHint=nil
root.Position=Vector3.new(10.1,20,110);academy.refreshZone()
check(not academy.inBossRing and zone.Text=='SAFE • PvP OFF','Boss ring leaked beyond radius')
check(academy.bossView>.99,'View changed abruptly at the ring boundary')
root.Position=Vector3.new(18,20,110);academy.refreshZone()
check(near(academy.bossView,.5) and not academy.inBossRing,'Boss approach changed combat area or missed transition')
root.Position=Vector3.new(26,20,110);academy.refreshZone()
check(academy.bossView==0,'Boss view extended beyond approach')
root.Position=Vector3.new(0,32.1,110);academy.refreshZone()
check(academy.bossView==0 and zone.Text=='SAFE • PvP OFF','Boss ring leaked above arena')
academy.BossCatalog=nil
root.Position=Vector3.new(0,35,0);academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','HUD ignores height band')
root.Position=Vector3.new((Layout.ZoneMin.X+Layout.ZoneMax.X)/2,(Layout.ZoneMin.Y+Layout.ZoneMax.Y)/2,(Layout.ZoneMin.Z+Layout.ZoneMax.Z)/2)
academy.refreshZone();check(zone.Text=='ARENA • PvP ON','Existing stadium cue mislabeled')
academy.BossCatalog={Entries={{x=-330,y=0,z=120,radius=38,stadium=true}}}
root.Position=Vector3.new(-330,3,120);academy.refreshZone()
check(academy.bossView==1 and not academy.inBossRing and zone.Text=='ARENA • PvP ON','Stadium view displaced PvP or stayed narrow')
academy.BossCatalog.Entries[1].stadium=false;academy.refreshZone()
check(academy.bossView==0,'Nonstadium view leaked into PvP')
academy.BossCatalog=nil
bossHint='Step off the circles'
academy.refreshZone();check(zone.Text=='ARENA • PvP ON','A non-stadium boss changed the PvP label')
arenaBossHint='Step between lanes'
academy.refreshZone();check(zone.Text=='PvP ON • Step between lanes','Stadium boss warning disappeared under the PvP label')
checkEscape()
academy.partyWorld=true;attributes.PartySize=4
academy.refreshZone();check(zone.Text=='PvE • Step between lanes','Party hid Aurelia warning');checkEscape()
arenaBossHint=nil;academy.refreshZone()
check(zone.Text=='PARTY • PvE ONLY' and zone.TextColor3==gold,'Grouped stadium promised PvP')
attributes.PartySize=1;attributes.PartyExitLock=true;academy.refreshZone()
check(zone.Text=='Exit zone to enable PvP' and academy.zoneWarning,'Exit lock promised immediate PvP')
attributes.PartyExitLock=nil;academy.partyWorld=false
arenaBossHint='Stay in the clear';academy.refreshZone()
check(zone.Text=='PvP ON • Stay in the clear' and normalZoneStyle() and zone.TextColor3[2]==140,
 'Stadium clear cue retained danger style or lost PvP')
root.Position=Vector3.new(0,20,0)
academy.refreshZone();check(zone.Text=='GARDEN • PvP ON','Stadium warning leaked into Garden PvP')
root.Position=Vector3.new((Layout.ZoneMin.X+Layout.ZoneMax.X)/2,3,(Layout.ZoneMin.Z+Layout.ZoneMax.Z)/2)
bossHint=nil;arenaBossHint=nil
academy.refreshZone();check(zone.Text=='ARENA • PvP ON','Resolved warning left a stale PvP cue')
p.Character=nil;academy.refreshZone();check(zone.Text=='SAFE • PvP OFF','Missing character shows stale PvP')
local prior=zoneWrites;for _=1,1000 do academy.refreshZone()end;check(zoneWrites==prior,'Unchanged zone writes UI every frame')
p.Character=character;root.Position=Vector3.new(51,19.8,113)
local terrace=Vector3.new(80,16,126)
data.activeQuest='delivery';academy.guideSelection={kind='quest',id='delivery'}
check(classified(terrace),'Non-Beach route failed to classify a verified PvP terrace')
ahead=true;academy.refreshZone()
check(zone.Text=='SAFE • PvP AHEAD' and zone.TextColor3==gold,'Approach did not distinguish safe now from upcoming PvP')
check(zoneShown(true),'Safe status preference removed advance PvP warning')
academy.BossCatalog={Entries={{x=51,y=19.8,z=113,radius=10,engageHeight=12}}}
academy.refreshZone()
check(zone.Text=='BOSS • PvP AHEAD' and academy.zoneWarning,'Boss ring concealed upcoming PvP')
academy.BossCatalog=nil
data.activeQuest=nil
for _,selection in ipairs({{kind='place',id='coast'},{kind='boss',id='metronome'}}) do
 academy.guideSelection=selection
 check(classified(terrace),'Public guide without a quest failed to classify Garden PvP')
 academy.refreshZone()
 check(zone.Text=='SAFE • PvP AHEAD','Public guide without a quest lost the HUD warning')
end
data.activeQuest='beach';academy.guideSelection={kind='quest',id='beach'}
check(classified(terrace),'Beach route stopped flagging Garden PvP')
local cafe=Vector3.new(80,16,125)
local stadium=Vector3.new((Layout.ZoneMin.X+Layout.ZoneMax.X)/2,0,(Layout.ZoneMin.Z+Layout.ZoneMax.Z)/2)
check(classified(stadium),'Stadium route failed to classify PvP')
check(not classified(cafe),'Safe café edge marked PvP')
check(not classified(Vector3.new(80,32,126)) and not classified(Vector3.new(80,10,126)),'Route warning ignored garden height band')
check(not allowsRouteLights(terrace) and not allowsRouteLights(stadium) and allowsRouteLights(cafe),'Route Lights cannot tint known PvP ground')
Config.ResonanceLayout={Contains=function()return false end}
academy.refreshZone()
check(not classified(terrace) and zone.Text=='SAFE • PvP OFF','City route warning leaked into Resonance Hall')
local cityArena,originalTime=Config.InArena,now
Config.ResonanceLayout=hallLayout
Config.InArena=function(pos)return hallLayout.Contains(hallLayout.Hall,pos) and not hallLayout.IsSafeApron(pos) end
protectionEnds=now+1
root.Position=Vector3.new(hallLayout.HallEntry.x,3.8,hallLayout.HallEntry.z)
academy.refreshZone()
check(zone.Text=='TRAINING PORTAL • SAFE','Standalone Hall lost the training portal badge')
Config.ResonanceTravel=true
for _,linked in {false,true} do
 Config.ResonanceTravelLinked=linked
 academy.refreshZone()
 check(zone.Text=='OVERWORLD PORTAL • SAFE','Paired Hall apron does not name its overworld portal')
end
root.Position=Vector3.new(0,3.8,hallLayout.Apron.startZ-1);academy.refreshZone()
check(zone.Text=='PvP • SPAWN SHIELD' and zone.TextColor3==gold,'Hall PvP badge omitted active spawn shield')
now=protectionEnds;academy.refreshZone()
check(zone.Text=='RESONANCE HALL • PvP ON' and zone.TextColor3~=gold,'Hall badge retained an expired spawn shield')
protectionEnds=nil;Config.InArena=cityArena;Config.ResonanceTravel=nil;now=originalTime
Config.ResonanceTravelLinked=nil
Config.ResonanceLayout=nil
root.Position=Vector3.new(80,19.8,126);academy.refreshZone()
check(zone.Text=='GARDEN • PvP ON','Advance warning displaced live Garden PvP')
root.Position=Vector3.new(51,19.8,113);bossHint='Step off the circles';academy.refreshZone()
check(zone.Text==bossHint,'Advance warning displaced an active boss warning')
bossHint=nil;attributes.TrainingStrikeAt=12;attributes.TrainingStrikeCenter=Vector3.new(51,17,113);academy.refreshZone()
check(zone.Text=='MOVE OR DODGE','Advance warning displaced an active training warning')
local saveNotice={Size={X={Offset=250},Y={Offset=28}},
 Position=UDim2.new(.5,-125,0,40),Text='Temporary progress · saving unavailable',Visible=true}
for _,size in ipairs({{1920,819,false,240,24,13},{667,315,true,242,15,15},{320,568,true,180,14,11}})do
 academy.layoutZone({X=size[1],Y=size[2]},size[3],saveNotice)
 check(zone.Size.X.Offset==size[4] and zone.Size.Y.Offset==size[5] and zone.TextSize==size[6],
  'Resizing changed the warning panel bounds')
 check(zone.Text=='MOVE OR DODGE' and zone.Font==Enum.Font.GothamBold and zone.TextColor3==white
  and not zoneShade.Enabled,'Resizing dimmed the active warning')
end
root.Position=Vector3.new(0,20,0);academy.refreshZone()
check(zone.Text=='GARDEN • PvP ON' and normalZoneStyle() and zone.TextColor3[2]==140,
 'Training warning style leaked into PvP status')
root.Position=Vector3.new(51,19.8,113);attributes.TrainingStrikeAt=nil;ahead=false;academy.refreshZone()
check(zone.Text=='SAFE • PvP OFF','Advance warning remained after dangerous markers cleared')
for _,viewport in ipairs({{X=320,Y=568},{X=390,Y=844},{X=447,Y=220},{X=448,Y=220},{X=750,Y=381},{X=820,Y=359},{X=820,Y=360},{X=844,Y=390},
 {X=820,Y=539},{X=820,Y=540},{X=1179,Y=765},{X=820,Y=1110},{X=1280,Y=720},{X=1920,Y=819}})do
 for _,touch in ipairs({false,true})do
  academy.layoutZone(viewport,touch,saveNotice)
  local x=viewport.X*zone.Position.X.Scale+zone.Position.X.Offset
  local y=viewport.Y*zone.Position.Y.Scale+zone.Position.Y.Offset
  check(x>=0 and x+zone.Size.X.Offset<=viewport.X and y>=0 and y+zone.Size.Y.Offset<=viewport.Y,'Zone outside viewport')
  local saveX=viewport.X*saveNotice.Position.X.Scale+saveNotice.Position.X.Offset
  local saveY=saveNotice.Position.Y.Offset
  check(saveNotice.Visible and saveNotice.Text=='Temporary progress · saving unavailable','Status layout changed save visibility or copy')
  if not touch and viewport.X>=820 and viewport.Y>=360 then
   local bossLeft=(viewport.X-228)/2
   check(x+zone.Size.X.Offset<=bossLeft-8 and saveX+saveNotice.Size.X.Offset<=bossLeft-8,
    'Status badges overlap the centered boss nameplate lane')
   check(y>=182+6 and saveY>=y+zone.Size.Y.Offset+4 and saveY+saveNotice.Size.Y.Offset<=viewport.Y-108-8,
    'Status badges overlap the desktop guide or player health')
  elseif touch and viewport.X>=820 and viewport.Y>=540 then
   check(saveX+saveNotice.Size.X.Offset<=(viewport.X-228)/2-8,
    'Tablet save badge overlaps the centered boss nameplate lane')
   check(saveY>=278+6 and saveY+saveNotice.Size.Y.Offset<=math.min(viewport.Y-203,viewport.Y*.6)-8,
    'Tablet save badge overlaps Guide or movement controls')
  else
   check(saveX==(viewport.X-250)/2 and saveY==40,'Compact/short saving status moved from existing slot')
  end
  local touchLandscape=touch and viewport.X>=448 and viewport.X>viewport.Y and viewport.Y<540
  if touch or viewport.X<820 then
   check(y>=48 and 64-y-zone.Size.Y.Offset>=1 and x+zone.Size.X.Offset<=viewport.X-120,
    'Compact zone overlaps existing top buttons/HUD/right launcher lane')
   check(160-y-zone.Size.Y.Offset>=97,'Compact zone intrudes quest lane')
   if touchLandscape then
    check(zone.TextSize==15 and zone.Size.X.Offset==242 and zone.Size.Y.Offset==15,
     'Landscape touch zone lost its readable warning bounds')
   else
    check(y==49 and zone.TextSize==11 and zone.Size.X.Offset<=190,
     'Expanded zone leaked to a different layout')
   end
  elseif viewport.Y<360 then check(saveY-y-zone.Size.Y.Offset>=4,'Short desktop zone touches save status')end
 end
end
print('PASS '..n..' actual Map10 canonical fill/edge/projection + local zone cue assertions; mocked GUI, native/mobile still required')
'''
def code(s,hud,route):return PRE+layout+'\n'+BRIDGE+config+'\n'+CATALOG+BRIDGE2+s+'\n'+POST+'\n'+route+'\n'+hud+'\n'+POST2
def run(s,negative=False,hud=zone,route=guide):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False)as f:f.write(code(s,hud,route));p=Path(f.name)
 try:
  r=subprocess.run(['luau',str(p)],capture_output=True,text=True);out=r.stdout+r.stderr
  if negative:
   assert r.returncode and (negative is True or negative in out),out
   print('PASS negative control:',out.splitlines()[0])
  else:assert not r.returncode,out;print(out,end='')
 finally:p.unlink()
if __name__=='__main__':
 assert 'UDim2.fromOffset(125,36)' in client and 'UDim2.fromOffset(95,36)' in client
 assert 'UDim2.new(.5,-125,0,40)' in client and 'or 64)' in client
 assert 'Arena District: %d%% PvP' not in client
 p=argparse.ArgumentParser();p.add_argument('--negative-controls',action='store_true');a=p.parse_args();run(source)
 if a.negative_controls:
  run(source.replace('if sharedPin[i] or (CompactLayout','if false or (CompactLayout',1),'Duplicate landmark under boss')
  run(source.replace('UDim2.fromOffset(24,17)','UDim2.fromOffset(36,17)',1),'Training labels overlap')
  run(source.replace('86*CityMap.aspectRatio+16','119',1),'Quest tracker overlaps tall map')
  run(source.replace('view.overview.Position=view.dot.Position','view.overview.Position=nil',1),'Overview player lagged behind full map')
  run(source,'Boss ring promised safety',hud=zone.replace('bossRing=true','bossRing=false'))
  run(source,'Boss ring concealed upcoming PvP',hud=zone.replace('pvpAhead and "BOSS • PvP AHEAD"', 'false'))
  run(source,'Wrong windup time on late arrival',hud=zone.replace('(deadline-now)/(deadline-start)','1'))
  run(source,'Resize left wide timer',hud=zone.replace('if priorWidth and','if false and'))
  run(source,'Countdown crossed text gutter',hud=zone.replace('zone.TextBounds.X','112'))
  run(source,'Mixed timing displayed',hud=zone.replace('boss:GetAttribute("BossWindupUntil")==deadline','true'))
  run(source.replace('local spanX=roundPad and part.size.Y or part.size.X','local spanX=part.size.X'),'Sparring circle projection lost its diameter')
  run(source.replace('if roundPad then','if false then'),'Sparring map still shows a square')
  run(source.replace('finish.X.Scale-start.X.Scale,finish.Y.Scale-start.Y.Scale','1,1',1),True)
  run(source.replace('CityMap.GardenPvp(map,compact)','CityMap.NoGardenPvp(map,compact)',1).replace(' CityMap.GardenPvp(map,compact)','',1),True)
  for old,new,expected in [
   ('arenaBossHint and ("PvP ON • "..arenaBossHint)', 'false', 'Stadium boss warning disappeared under the PvP label'),
   ('academy.TrainingRules.ContainsStrike(center,position)','true','Leaving the circle retained the training cue'),
   ('academy.TrainingRules.ContainsStrike(center,position)','academy.TrainingRules.ContainsStrike(center,Vector3.new(position.X,center.Y+3,position.Z))','Ground warning retained above the damage band'),
   ('academy.TrainingRules.WarningTimeOpen(strikeAt,workspace:GetServerTimeNow())',
    'type(strikeAt)=="number" and workspace:GetServerTimeNow()<strikeAt','Training cue disappeared before a delayed impact'),
   ('academy.TrainingRules.WarningTimeOpen(strikeAt,workspace:GetServerTimeNow())','true','Cleared training strike retained grace'),
   ('or pvpAhead and "SAFE • PvP AHEAD"', 'or false and "SAFE • PvP AHEAD"', 'Approach did not distinguish safe now from upcoming PvP'),
   ('Config.ResonanceTravel and "OVERWORLD PORTAL • SAFE" or "TRAINING PORTAL • SAFE"',
    '"TRAINING PORTAL • SAFE"', 'Paired Hall apron does not name its overworld portal'),
   ('value=hallShield and "PvP • SPAWN SHIELD" or "RESONANCE HALL • PvP ON"',
    'value="RESONANCE HALL • PvP ON"', 'Hall PvP badge omitted active spawn shield'),
   ('layout and enabled and workspace:GetServerTimeNow()<(p:GetAttribute("ProtectionEnds") or 0)',
    'layout and enabled', 'Hall badge retained an expired spawn shield'),
   ('zone.Position=UDim2.fromOffset(14,48);zone.TextSize=15',
    'zone.Position=UDim2.fromOffset(14,48);zone.TextSize=11','Resizing changed the warning panel bounds'),
   ('zone.Position=UDim2.fromOffset(14,48);zone.TextSize=15',
    'zone.Position=UDim2.fromOffset(14,44);zone.TextSize=15','Compact zone overlaps existing top buttons'),
   ('zone.Font=warning and Enum.Font.GothamBold or Enum.Font.GothamMedium',
    'zone.Font=Enum.Font.GothamMedium','Training warning lost steady bold light text'),
   ('zone.TextColor3=warning and white or','zone.TextColor3=warning and gold or',
    'Training warning lost steady bold light text'),
   ('zone.BackgroundTransparency=warning and .02 or .08','zone.BackgroundTransparency=.08',
    'Training warning did not use an opaque danger plate'),
   ('shade.Enabled=not warning','shade.Enabled=true','Training warning retained a dimming gradient'),
   ('shade.Enabled=not warning','shade.Enabled=false','Clear cue retained danger style'),
   ('local escape=bossHint or arenaBossHint','local escape=bossHint','Boss escape lost danger contrast'),
   ('escape and escape~="Stay in the clear"','escape','Clear cue retained danger style'),
   ('escape and escape~="Stay in the clear"','false','Boss escape lost danger contrast'),
   ('if zone.Text~=value then','if true then','Stable training warning restyled as windup advanced'),
   (' local badgeTop=',' if academy.trainingWarning then zone.Font=Enum.Font.GothamMedium end\n local badgeTop=',
    'Resizing dimmed the active warning'),
   ('local leftRail=not touch and viewport.X>=820 and viewport.Y>=360','local leftRail=false',
    'Status badges overlap the centered boss nameplate lane'),
   ('local tabletSave=touch and viewport.X>=820 and viewport.Y>=540','local tabletSave=false',
    'Tablet save badge overlaps the centered boss nameplate lane'),
  ]:
   assert zone.count(old)==1
   run(source,expected,zone.replace(old,new))
  run(source,'Non-Beach route failed to classify a verified PvP terrace',
      route=guide.replace('not Config.ResonanceLayout and Config.InArena','data.activeQuest=="beach" and Config.InArena',1))
  run(source,'Approach did not distinguish safe now from upcoming PvP',
      hud=zone.replace('academy.guide and academy.guide:HasPvPAhead()', 'academy.guide and data.activeQuest=="beach" and academy.guide:HasPvPAhead()'))
  run(source,'Stadium route failed to classify PvP',route=guide.replace('and Config.InArena','and Config.InGardenPvp',1))
  run(source,'Safe café edge marked PvP',route=guide.replace('and Config.InArena(ground+Vector3.new(0,3,0))','and true',1))
  run(source,'City route warning leaked into Resonance Hall',
      route=guide.replace('not Config.ResonanceLayout and Config.InArena','Config.InArena',1))
