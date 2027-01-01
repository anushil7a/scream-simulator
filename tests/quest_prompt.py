"""Actual quest prompt handler with mocked prompts/characters; no native input."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
a=s.index('local function interactQuest(p,obj)');b=s.index('for _,obj in ipairs(workspace.ScreamSimulatorWorld:GetDescendants())',a)
progress=s[s.index('local function questProgress('):s.index('local function confirmBeamDodge(')]
setup='''
local now=0;local os={clock=function()return now end}
local sessions={};local workspace={ScreamSimulatorWorld={}}
local distance=5;local position=setmetatable({},{__sub=function()return {Magnitude=distance}end})
local root={Position=position};local function parts()return {},root end
local QuestGuide=require('../src/ReplicatedStorage/Shared/QuestGuide')
local Config={GetQuest=function(id)return id=='garden' and {id=id,goal=3,event='Garden'} or id=='beach' and {id=id,goal=6,event='Litter'} or (id=='sprint' or id=='delivery') and {id=id,goal=1,event=id=='sprint' and 'Race' or 'Delivery',startHint='Use Start 25s dash on the west promenade'} or nil end}
Config.DeliveryStops={{id='Pier',name='pier'}}
Config.GetDeliveryStop=function()return Config.DeliveryStops[1] end
local notices={};local function state(_,message,_,_,key) if message then table.insert(notices,{message=message,key=key}) end end
local awards=0
'''
checks='''
local applyProgress=questProgress
local function questProgress(p,...)
 local entry=sessions[p].data.quests[sessions[p].activeQuest]
 local before=entry.progress
 applyProgress(p,...)
 awards+=entry.progress-before
end
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
local p={};local session={activeQuest='garden',collected={},data={quests={garden={progress=0}}}}
sessions[p]=session
local kind='Garden';local deliveryStop='Pier'
local marker={Name='Bed1',Position=position,IsA=function()return true end,GetAttribute=function(_,key)return key=="DeliveryStop" and deliveryStop or kind end}
local obj={Enabled=true,Parent=marker,inWorld=true}
function obj:IsDescendantOf(world)assert(world==workspace.ScreamSimulatorWorld);return self.inWorld end
obj.Enabled=false;interactQuest(p,obj)
check(awards==0 and next(session.collected)==nil,'Disabled prompt awarded progress')
obj.Enabled=true;obj.inWorld=false;interactQuest(p,obj)
check(awards==0,'Removed prompt awarded progress')
obj.inWorld=true;distance=13;interactQuest(p,obj)
check(awards==0,'Distant prompt awarded progress')
distance=5;obj.Parent=nil;interactQuest(p,obj)
check(awards==0,'Unparented prompt awarded progress')
obj.Parent=marker;local saved=root;root=nil;interactQuest(p,obj)
check(awards==0,'Missing living character awarded progress');root=saved
interactQuest(p,obj)
check(awards==1 and session.collected.Bed1,'Valid prompt failed')
check(#notices==1 and notices[1].message:find('Flowers watered',1,true)==1,'Partial watering did not show feedback')
check(session.questMarkerOrigin==marker.Position,'Watering did not advance the Garden origin')
local bedOrigin=marker.Position
marker.Position={};interactQuest(p,obj)
check(awards==1,'Repeated garden prompt awarded twice')
check(session.questMarkerOrigin==bedOrigin,'Repeated prompt moved the Garden origin')
marker.Name='Bed2';session.data.quests.garden.progress=2;notices={};interactQuest(p,obj)
check(awards==2 and session.collected.Bed2 and session.data.quests.garden.progress==3,'Final watering did not complete the quest')
check(#notices==1 and notices[1].key=='questClaim','Final watering queued routine feedback alongside the claim reminder')
marker.Name='Bed3';interactQuest(p,obj)
check(awards==2 and not session.collected.Bed3,'Completed task accepted more progress')
sessions[p]=nil;interactQuest(p,obj)
check(awards==2,'Departed player prompt awarded progress')
sessions[p]=session;session.activeQuest='beach';session.data.quests.beach={progress=0}
kind='Litter';marker.Name='Bottle4';marker.Position=position
interactQuest(p,obj)
check(session.data.quests.beach.progress==1 and session.collected.Bottle4 and session.questMarkerOrigin==position,
 'Collecting Bottle4 did not advance the Beach origin')
marker.Position={};interactQuest(p,obj)
check(session.data.quests.beach.progress==1 and session.questMarkerOrigin==position,'Repeated bottle prompt moved the Beach origin')
session.activeQuest='sprint';session.data.quests.sprint={progress=0}
kind='RaceFinish';interactQuest(p,obj)
check(notices[#notices].message=='Use Start 25s dash on the west promenade and beat 25 seconds.',
 'Race finish retry pointed away from the real start')
kind='RaceStart';now=50;interactQuest(p,obj)
check(session.raceStart==50 and session.questDeadline==75,'Race failed to start with one consistent deadline')
now=52;interactQuest(p,obj)
check(session.raceStart==50 and session.questDeadline==75,'Repeated start reset active race')
kind='RaceFinish';local before=awards;interactQuest(p,obj)
check(awards==before and session.raceStart==50,'Too-early finish awarded progress')
now=55;interactQuest(p,obj)
check(awards==before+1 and not session.raceStart and not session.questDeadline,'Valid race finish failed')
interactQuest(p,obj);check(awards==before+1,'Repeated finish awarded progress twice')
kind='RaceStart';interactQuest(p,obj)
check(not session.raceStart,'Completed race restarted before reward claim')
session.activeQuest='delivery';session.data.quests.delivery={progress=0}
kind='Dropoff';before=awards;interactQuest(p,obj)
check(awards==before,'Delivery without pickup awarded progress')
kind='Pickup';now=100;interactQuest(p,obj)
check(session.carrying and session.deliveryStop=='Pier' and session.questDeadline==190,'Pickup did not set route/deadline')
now=110;interactQuest(p,obj)
check(session.deliveryStop=='Pier' and session.questDeadline==190,'Duplicate pickup replaced route/deadline')
kind='Dropoff';deliveryStop='Wrong';interactQuest(p,obj)
check(awards==before and session.carrying and session.deliveryStop=='Pier' and session.questDeadline==190,'Wrong destination consumed order or awarded progress')
deliveryStop='Pier';now=191;interactQuest(p,obj)
check(awards==before and session.carrying,'Expired delivery awarded progress')
-- Start a fresh attempt, simulating the existing timeout/reaccept flow.
session.carrying=false;session.deliveryStop=nil;session.questDeadline=nil
kind='Pickup';now=200;interactQuest(p,obj)
kind='Dropoff';now=290;interactQuest(p,obj)
check(awards==before+1 and not session.carrying and not session.deliveryStop and not session.questDeadline,'Delivery at exact deadline failed to complete/clear attempt')
interactQuest(p,obj);check(awards==before+1,'Duplicate dropoff awarded twice')
kind='Pickup';interactQuest(p,obj)
check(not session.carrying,'Completed delivery allowed another pickup before reward claim')
session.activeQuest=nil;session.collected={}
session.data.quests.garden.claimed=true;session.data.quests.beach.claimed=true
local priorNotices=#notices
kind='Garden';interactQuest(p,obj)
kind='Litter';interactQuest(p,obj)
check(#notices==priorNotices,'Claimed marker told player to accept an exhausted quest')
kind='Litter';session.data.quests.beach.claimed=false;interactQuest(p,obj)
check(#notices==priorNotices+1 and notices[#notices].message=='Accept the matching quest from the Quests menu first.',
 'An unclaimed inactive quest lost its accept hint')
print('PASS '..checks..' actual quest prompt checks with mocked instances')
'''
def run_server(handler, failure=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
        path=Path(f.name)
        receiver, assertions = checks.split('local checks=0;',1)
        f.write(setup+progress+receiver+handler+'local checks=0;'+assertions)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,timeout=15)
        if failure:
            assert result.returncode and failure in result.stderr,result.stdout+result.stderr
            print('PASS negative control: '+failure)
        else:
            assert result.returncode==0,result.stderr
            print(result.stdout,end='')
    finally:
        path.unlink()

handler=s[a:b]
run_server(handler)
guard='if markerProgress and markerProgress.claimed then return end'
assert handler.count(guard)==1
run_server(handler.replace(guard,''),'Claimed marker told player to accept an exhausted quest')

client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text(encoding='utf-8')
start=client.index('local function refreshQuestObject(')
end=client.index('\nend\n',client.index('local function refreshQuestObjects()',start))+len('\nend\n')
refresh=(client[start:end]+client[client.index('function academy.layoutCityTravelPrompt(',end):
                                client.index('local function saveStatus()',end)])
client_setup=r'''
local shown,added
local academy={};local gui={AbsoluteSize={X=800,Y=450}}
local game={GetService=function(_,name)
 assert(name=="ProximityPromptService");return {PromptShown={}}
end}
local function connectClient(signal,callback)
 if signal=="DescendantAdded" then added=callback else shown=callback end
end
local data={}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local Config={CityLayout={QuestMarkers={{id='Bed1',action='Garden'},{id='Bottle1',action='Litter'}}}}
local folder={Name="QuestObjects",children={}};function folder:GetChildren()return self.children end
local world={FindFirstChild=function(_,name)if name=="QuestObjects" then return folder end end}
local workspace={DescendantAdded="DescendantAdded",FindFirstChild=function(_,name)if name=="ScreamSimulatorWorld" then return world end end}
local function marker(name,action,parent)
 local part={Name=name,Parent=parent,LocalTransparencyModifier=.2}
 local prompt={Enabled=true,Parent=part,IsA=function(_,class)return class=="ProximityPrompt" end,GetAttribute=function()return nil end}
 function part:IsA(class)return class=="BasePart" end
 function part:GetAttribute(attr)if attr=="QuestAction" then return action end end
 function part:FindFirstChildOfClass()return prompt end
 function part:FindFirstChild(name)
  if name=='BottleVisual' then return self.visual elseif name=='GardenStatus' then return self.status end
 end
 return part,prompt
end
'''
client_checks=r'''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
local bed,bedPrompt=marker("Bed1","Garden",folder)
local otherBed,otherPrompt=marker("Bed2","Garden",folder)
local function gardenStatus(part)
 local ui={Name="GardenStatus",Parent=part,Enabled=false,IsA=function(_,class)return class=="BillboardGui" end}
 function ui:FindFirstChild(name) if name=="Caption" then return self.caption end end
 part.status=ui
 return ui
end
local function gardenCaption(ui)
 local caption={Name="Caption",Text="",Parent=ui,IsA=function(_,class)return class=="TextLabel" end}
 ui.caption=caption
 return caption
end
local bedStatus,otherStatus=gardenStatus(bed),gardenStatus(otherBed)
local bedCaption,otherCaption=gardenCaption(bedStatus),gardenCaption(otherStatus)
local bottle,bottlePrompt=marker("Bottle1","Litter",folder)
local function bottleVisual(part)
 local pieces={}
 for i=1,4 do pieces[i]={LocalTransparencyModifier=.2,IsA=function(_,class)return class=="BasePart" end} end
 part.visual={Name="BottleVisual",Parent=part,GetChildren=function()return pieces end}
 for _,piece in ipairs(pieces) do piece.Parent=part.visual end
 return pieces
end
local bottlePieces=bottleVisual(bottle)
local race,racePrompt=marker("RaceStart","RaceStart",folder)
function racePrompt:SetAttribute(key,value) self[key]=value end
folder.children={bed,otherBed,bottle,race}
refreshQuestObjects()
check(racePrompt.VisitRematch==false,"Unclaimed course advertised a replay")
local savedQuests=data.quests
data.quests={sprint={claimed=true}}
refreshQuestObjects()
check(racePrompt.VisitRematch and racePrompt.Enabled,"Claimed course lost the local rematch prompt")
data.quests=savedQuests
refreshQuestObjects()
check(bedPrompt.Enabled and otherPrompt.Enabled and bottlePrompt.Enabled,"Initial prompts became unavailable")
check(not bedStatus.Enabled and bedCaption.Text=="","Garden sign displayed before the first state packet")
data.collected={}
refreshQuestObjects()
check(bedStatus.Enabled and bedCaption.Text=="FLOWERBED","Inactive garden advertised an available action")
data.activeQuest="garden"
data.collected={Bed1=true,Bottle1=true,RaceStart=true}
refreshQuestObjects()
check(not bedPrompt.Enabled and otherPrompt.Enabled,"Only the watered bed should retire its prompt")
check(bedStatus.Enabled and bedCaption.Text=="WATERED" and otherStatus.Enabled and otherCaption.Text=="WATER BED",
 "Only the watered bed should change its status")
check(bedCaption.BackgroundColor3[2]>otherCaption.BackgroundColor3[2],"Garden sign states share the same tint")
data.activeQuest="beach"
refreshQuestObjects()
check(bedCaption.Text=="WATERED" and otherCaption.Text=="FLOWERBED","Switching quests lost watered state or advertised an inactive action")
data.activeQuest="garden"
check(bed.LocalTransparencyModifier==.2 and otherBed.LocalTransparencyModifier==.2,"Flowerbeds lost their world appearance")
check(not bottlePrompt.Enabled and bottle.LocalTransparencyModifier==1,"Collected bottle no longer hides")
for _,piece in ipairs(bottlePieces) do check(piece.LocalTransparencyModifier==1,"Collected bottle art remained visible") end
check(racePrompt.Enabled and race.LocalTransparencyModifier==.2,"Unrelated quest prompt mutated")
data.collected={}
refreshQuestObjects()
check(bedPrompt.Enabled and otherPrompt.Enabled,"Restart left a bed disabled")
check(bedStatus.Enabled and bedCaption.Text=="WATER BED","Reset did not restore the ready garden sign")
check(bottlePrompt.Enabled and bottle.LocalTransparencyModifier==0,"Restart left a bottle hidden")
for _,piece in ipairs(bottlePieces) do check(piece.LocalTransparencyModifier==0,"Restart left bottle art hidden") end
data.collected={Bottle1=true}
local newBottle,newPrompt=marker("Bottle1","Litter",folder)
local streamedParts=bottleVisual(newBottle)
shown(newPrompt)
check(not newPrompt.Enabled and streamedParts[4].LocalTransparencyModifier==1,"Late-loaded bottle art appeared after collection")
local laterBottle,laterPrompt=marker("Bottle1","Litter",folder)
shown(laterPrompt)
check(not laterPrompt.Enabled,"Late marker prompt stayed enabled")
local laterPieces=bottleVisual(laterBottle)
check(added~=nil,"Late art listener missing")
for _,piece in ipairs(laterPieces) do
 added(piece)
 check(piece.LocalTransparencyModifier==1,"Bottle art arriving after its prompt was visible")
end
local unrelatedBottle=marker("Bottle1","Litter",{})
local unrelatedPiece=bottleVisual(unrelatedBottle)[1]
added(unrelatedPiece)
check(unrelatedPiece.LocalTransparencyModifier==.2,"Bottle art outside QuestObjects was changed")
local nearbyBottle=marker("Bottle2","Litter",folder)
local nearbyPiece=bottleVisual(nearbyBottle)[1]
added(nearbyPiece)
check(nearbyPiece.LocalTransparencyModifier==.2,"Uncollected bottle art was changed")

data.collected={Bed1=true}
local streamed,streamedPrompt=marker("Bed1","Garden",folder)
shown(streamedPrompt)
check(not streamedPrompt.Enabled and streamed.LocalTransparencyModifier==.2,"Late-loaded watered bed showed a prompt")
local lateStatus=gardenStatus(streamed)
added(lateStatus)
check(not lateStatus.Enabled,"An incomplete garden sign was enabled")
local lateCaption=gardenCaption(lateStatus)
added(lateCaption)
check(lateStatus.Enabled and lateCaption.Text=="WATERED","Streamed garden caption lost watered state")
local lateReady=marker("Bed2",nil,folder)
local readyStatus=gardenStatus(lateReady)
local readyCaption=gardenCaption(readyStatus)
added(readyStatus)
check(readyStatus.Enabled and readyCaption.Text=="WATER BED","Streamed unwatered sign did not become ready")
local unrelated,unrelatedPrompt=marker("Bed1","Garden",{})
shown(unrelatedPrompt)
check(unrelatedPrompt.Enabled,"A similarly named prompt outside QuestObjects was mutated")
local unrelatedStatus=gardenStatus(unrelated)
local unrelatedCaption=gardenCaption(unrelatedStatus)
added(unrelatedCaption)
check(not unrelatedStatus.Enabled,"Garden status outside QuestObjects was mutated")
shown(otherPrompt)
check(otherPrompt.Enabled,"Unwatered nearby bed stopped being available")
-- Initial instances, late prompts and delayed attribute delivery must not need fresh State.
data.collected={Bottle1=true,Bed1=true}
local returningBottle,returningPrompt=marker("Bottle1","Litter",folder)
added(returningBottle)
check(returningBottle.LocalTransparencyModifier==1 and not returningPrompt.Enabled,
 "Streamed bottle stayed visible before its prompt was shown")
local lateBed,latePrompt=marker("Bed1",nil,folder)
added(latePrompt)
check(not latePrompt.Enabled and lateBed.LocalTransparencyModifier==.2,
 "Streamed collected prompt waited for its QuestAction attribute")
local lateBottle,lateBottlePrompt=marker("Bottle1",nil,folder)
local lateArt=bottleVisual(lateBottle)
added(lateArt[4])
check(lateArt[4].LocalTransparencyModifier==1 and not lateBottlePrompt.Enabled,
 "Streamed bottle art waited for its QuestAction attribute")
data.collected={};data.quests={garden={claimed=true},beach={claimed=true}}
refreshQuestObjects()
check(not bedPrompt.Enabled and not otherPrompt.Enabled and bed.LocalTransparencyModifier==.2,"Claimed garden restored watering prompts")
check(bedCaption.Text=="WATERED" and otherCaption.Text=="WATERED","Claimed garden badges lost watered state")
check(not bottlePrompt.Enabled and bottle.LocalTransparencyModifier==1 and bottlePieces[4].LocalTransparencyModifier==1,"Claimed beach restored collected bottles")
check(racePrompt.Enabled and race.LocalTransparencyModifier==.2,"Claim changed unrelated markers")
local claimedBottle,claimedPrompt=marker("Bottle1","Litter",folder)
shown(claimedPrompt)
check(not claimedPrompt.Enabled,"Claimed beach prompt reappeared on streaming")
local delayedBottle,delayedPrompt=marker("Bottle1",nil,folder)
local delayedPieces=bottleVisual(delayedBottle)
added(delayedPieces[4])
check(not delayedPrompt.Enabled and delayedPieces[4].LocalTransparencyModifier==1,"Claimed bottle waited for its attribute")
local delayedBed,delayedBedPrompt=marker("Bed1",nil,folder)
added(delayedBed)
check(not delayedBedPrompt.Enabled and delayedBed.LocalTransparencyModifier==.2,"Claimed garden waited for its attribute")
folder.children={bed,otherBed,bottle,race,delayedBottle,delayedBed}
data.quests={beach={progress=6,claimed=false}}
refreshQuestObjects()
check(bedPrompt.Enabled and bottlePrompt.Enabled and bottlePieces[4].LocalTransparencyModifier==0,"Unclaimed profile retained another profile's retirement")
check(delayedBedPrompt.Enabled and delayedPrompt.Enabled and delayedPieces[4].LocalTransparencyModifier==0,
 "Quest reset left a marker retired before its attribute arrived")
print("PASS "..checks.." local quest prompt presentation checks")
'''

def run_client(source, failure=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
        path=Path(f.name)
        f.write(client_setup+source+client_checks)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,timeout=15)
        if failure:
            assert result.returncode and failure in result.stderr, result.stdout+result.stderr
            print('PASS negative control: '+failure)
        else:
            assert result.returncode==0,result.stderr
            print(result.stdout,end='')
    finally:
        path.unlink()

run_client(refresh)
for old,new,failure in [
    ('or (action=="Garden" and gardenClaimed) or (action=="Litter" and beachClaimed)',
     '', 'Claimed garden restored watering prompts'),
    ('if not action and (not onlyRetired or gardenClaimed or beachClaimed) and Config.CityLayout and Config.CityLayout.QuestMarkers then',
     'if false then', 'Claimed bottle waited for its attribute'),
    ('(not onlyRetired or gardenClaimed or beachClaimed)',
     '(gardenClaimed or beachClaimed)', 'Quest reset left a marker retired before its attribute arrived'),
    ('action~="Litter" and action~="Garden"','action~="Litter"','Inactive garden advertised an available action'),
    ('if piece:IsA("BasePart") then piece.LocalTransparencyModifier=transparency end','if false then piece.LocalTransparencyModifier=transparency end','Collected bottle art remained visible'),
    ('if objects and object.Parent==objects then refreshQuestObject(object,true) end','if false then refreshQuestObject(object,true) end','Late-loaded bottle art appeared after collection'),
    ('if objects and marker.Parent==objects then refreshQuestObject(marker,true) end',
     'if false then refreshQuestObject(marker,true) end','Bottle art arriving after its prompt was visible'),
    ('local watering=data.activeQuest=="garden"','local watering=true','Inactive garden advertised an available action'),
    ('if caption and data.collected then','if caption then','Garden sign displayed before the first state packet'),
    ('caption.Text=collected and "WATERED" or (watering and "WATER BED" or "FLOWERBED")',
     'caption.Text=watering and "WATER BED" or "FLOWERBED"','Only the watered bed should change its status'),
    ('elseif parent.Name=="GardenStatus" and piece.Name=="Caption" and piece:IsA("TextLabel") then marker=parent.Parent',
     'elseif false then marker=parent.Parent','Streamed garden caption lost watered state'),
    ('if piece:IsA("ProximityPrompt") or (piece.Name=="GardenStatus"','if false or (piece.Name=="GardenStatus"',
     'Streamed collected prompt waited for its QuestAction attribute'),
]:
    assert refresh.count(old)==1,old
    run_client(refresh.replace(old,new),failure)
