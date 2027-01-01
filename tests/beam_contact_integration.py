"""Actual Client event/render/HUD slices and real control/hit/rig modules; synthetic events only."""
from pathlib import Path
import argparse
import subprocess
import tempfile
import beam_contact_visuals as support

ROOT = Path(__file__).resolve().parents[1]
CLIENT = ROOT / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau'


def fragments(client):
    helpers = client[client.index('local function blocked()'):client.index('local function beginCapture(')]
    start = client.index('connectClient(remotes.Effect.OnClientEvent,function(')
    event = client[start:client.index('\nlocal elapsed=0', start)]
    render_end = client.index(' -- A current local acknowledgement,', client.index('connectClient(Run.RenderStepped'))
    render_start = client.rfind(' if sustainedBeams then', 0, render_end)
    render = client[render_start:render_end]
    hud_start = client.index(' local confirmed=hitFeedback:Read(')
    hud = client[hud_start:client.index(' local dockVoice=', hud_start)]
    assert event.count('BeamVisuals.Contact(') == render.count('BeamVisuals.Animate(') == 1
    return helpers, event, render, hud


SETUP = r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local BeamVisuals=Visuals
local disconnectQuality
local function ownClient(cleanup) disconnectQuality=cleanup end
__QUALITY__
check(quality.reads==1 and quality.listener and not lowQuality,'Missing automatic quality subscription')
local Hits=require('../src/StarterPlayer/StarterPlayerScripts/HitFeedback')
local Controls=require('../src/StarterPlayer/StarterPlayerScripts/SustainedControls')
local Beams=require('../src/StarterPlayer/StarterPlayerScripts/SustainedBeams')
local hitFeedback=Hits.new()
local attrs={};local idleRoot=vec(12,0,0);local root={Position=idleRoot};local h={Health=100,PlatformStand=false}
local character={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return h end}
local p={UserId=7,Character=character,GetAttribute=function(_,key)return attrs[key]end}
p.CharacterRemoving={}
local function setSprint()end
local function cancelCapture()end
local academy={beamViewerPosition=function()return root.Position end}
local Config={VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')}
local sustainedBeams=__MANAGER_INIT__
workspace.GetServerTimeNow=function()return clock end
workspace.CurrentCamera={CFrame={Position=Vector3.zero}}
local GuiService={MenuIsOpen=false};local typing;local UIS={GetFocusedTextBox=function()return typing end}
local white=Color3.fromRGB(245,252,255)
local modal={Visible=false,Close={Text='X',TextSize=14,TextColor3=white}};local devPanel={Visible=false};local conversationPanel={Visible=false}
local conversationView={close={Text='X',TextSize=14,TextColor3=white}}
local mic={ready=true};local data={voiceEligible=true,settings={reducedShake=false}}
local clientDestroyed=false;local windowFocused=true;local platformReducedMotion=false
local gate={Cancel=function(self)self.next=nil end,Step=function(self)local n=self.next;self.next=nil;return n end}
local sent={};local sustainedControl=Controls.new(gate,function(verb,arg)table.insert(sent,{verb,arg})end,function()return {}end)
local callbacks={};local function connectClient(signal,callback)callbacks[signal]=callback end
local remotes={Effect={OnClientEvent={}}};local gold=color
local Players={PlayerRemoving={},GetPlayerByUserId=function(_,id)return (id==7 or id==8 or id==9 or id>=100 and id<125) and {} or nil end}
academy.testToolsAllowed=function()return true end;academy.incomingHit={}
local legacy=Color3.fromRGB(146,226,181)
local base=Color3.fromRGB(255,203,99)
Config.Auras={Gold=base,Mint=legacy}
Config.GetSound=function()return nil end
local engineTypeof=typeof
local function typeof(v)
 if type(v)=='table' and type(v.R)=='number' and type(v.G)=='number' and type(v.B)=='number' then return 'Color3' end
 return engineTypeof(v)
end
local attackAudioSettings={Range=100};local stops,pulses,cues,screenHits,screenClears=0,0,0,0,0
local attackAudio={Stop=function()stops+=1 end,Remove=function()end,Pulse=function()pulses+=1 end}
local beamScreenFeedback={Hit=function()screenHits+=1 end,Begin=function()end,Clear=function()screenClears+=1 end}
local defenderSounds={Hurt=0,EvadeConfirm=0}
local function playGameplayCue(kind)
 if defenderSounds[kind] then defenderSounds[kind]+=1;return end
 check(kind=='Hit','Hit changed sound cue');cues+=1
end
local beamFrame=0;local gameplayVisible=true
local protectionRemaining=0;local alive=true
local badgeWrites=0
'''

HUD_SETUP = r'''
aimGui={AbsoluteSize={Y=374},AbsolutePosition={X=-9,Y=-58}}
touch=false;viewport={X=391,Y=315}
function GuiService:GetInsetArea(kind) assert(kind=='topbar');return topbar end
local dark=Color3.fromRGB(17,25,29)
local UDim={new=function(scale,offset)return {Scale=scale,Offset=offset}end}
local function layout(xs,xo,ys,yo)return {X=UDim.new(xs,xo),Y=UDim.new(ys,yo)}end
UDim2={new=layout,fromOffset=function(x,y)return layout(0,x,0,y)end}
local Vector2={new=function(x,y)return {X=x,Y=y}end}
Enum.ScreenInsets={TopbarSafeInsets='topbar'}
local Enum={AutomaticSize={X='X'},TextXAlignment={Center='Center'},Font={GothamBold='GothamBold'}}
local decorations={}
local Instance={new=function(class)local item={};decorations[class]=item;return item end}
local function label(parent,value,size,position,textSize,color)
 local properties={Parent=parent,Text=value,Size=size,Position=position,TextSize=textSize,TextColor3=color,BackgroundTransparency=1}
 return setmetatable({},{__index=properties,__newindex=function(_,key,v)badgeWrites+=1;properties[key]=v end})
end
'''
HUD_CHECKS = r'''
check(hitText.BackgroundColor3==dark and hitText.BackgroundTransparency<=.15,'Combat cue lost its contrast backing')
check(hitText.AutomaticSize=='X' and hitText.TextWrapped==false and hitText.Size.X.Offset==0,'Combat cue must fit its text')
check(hitText.AnchorPoint.X==.5 and hitText.Position.X.Scale==.5 and hitText.Position.X.Offset==0,'Combat cue must stay centered')
check(hitText.Position.Y.Scale==.5 and hitText.Position.Y.Offset<=-78,'Combat cue dropped into the training nameplate lane')
check(not hitText.Visible and not hitText.Active and not hitText.Selectable and not hitText.Interactable,'Combat cue captured input or appeared early')
local padding=decorations.UIPadding
check(padding and padding.Parent==hitText and padding.PaddingLeft.Offset>=8 and padding.PaddingRight.Offset>=8,'Combat cue lacks horizontal padding')
'''


CHECKS = r'''
local send=callbacks[remotes.Effect.OnClientEvent]
local function beam(id)send('SustainedBeam',Vector3.zero,id or 7,'Gold',Vector3.zAxis,40,7,nil,100)end
local function appearance(kind,aura,key)
 send(kind,Vector3.zero,7,aura,Vector3.zAxis,40,7,nil,100)
 return sustainedBeams.entries[key].visual.color
end
check(appearance('SustainedBeam',color,7)==color,'Explicit Color3 lost its override')
check(appearance('SustainedBeam','Mint',7)==legacy,'Saved legacy color was dropped')
check(appearance('SustainedBeam','Gold',7)==base,'Base Gold was replaced by a different hue')
check(appearance('SustainedBeam','Unknown',7)==base,'Unknown palette name did not fall back to base Gold')
check(appearance('TestBeam',legacy,'test:7')==legacy,'Test Beam dropped its selected color')
academy.check={look=10}
beam(7)
check(sustainedBeams.entries[7].visual.level==10 and sustainedBeams.entries[7].visual.width==7,'Trial look changed striking core or lost the selected motif')
beam(8)
check(sustainedBeams.entries[8].visual.level==100,'Trial look concealed another player’s tier')
send('SustainedBeam',Vector3.zero,7,'Gold',Vector3.zAxis,40,.52,nil,1)
check(sustainedBeams.entries[7].visual.level==1,'Trial preference exposed locked motifs after a level reset')
academy.check=nil
local anchor=vec(2,1,24)
local function make(ack)
 sustainedBeams:Clear();BeamVisuals.Clear();hitFeedback=Hits.new();sustainedControl:Cancel();sustainedControl:SetArmed(true)
 clock+=1;beamFrame=0;windowFocused=true;platformReducedMotion=false;GuiService.MenuIsOpen=false;typing=nil
 modal.Visible=false;devPanel.Visible=false;conversationPanel.Visible=false;h.Health=100;h.PlatformStand=false
 mic.ready=true;data.voiceEligible=true;data.settings.reducedShake=false;workspace.CurrentCamera.CFrame.Position=Vector3.zero
 attrs={SustainedActive=false};cues=0;screenHits=0
 gate.next='start';sustainedControl:Step(.001,clock,0,true,true,false,0)
 academy.defenderHitUntil=nil;academy.defenderDodgeUntil=nil;academy.defenderCoverUntil=nil;academy.attackCueUntil=nil;protectionRemaining=0;alive=true
 local id=sustainedControl.attack.sequence;attrs.SustainedActive=true;attrs.SustainedSequence=id
 if ack~=false then sustainedControl:Step(.001,clock,0,true,true,true,id)end
 beam();local rig=sustainedBeams.entries[7].visual;frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Beam packet inferred hit')
 return rig,id
end
local function hit(id,total,pos)send('SustainedHit',pos,id,total);hud()end
local function retained(total)
 check(cues==1 and screenHits==1 and hitFeedback:Read(clock)==total and hitText.Visible and hitText.Text=='✓ HIT','Accepted hit lost retained sound/HUD')
end
local _,coverId=make()
send('SustainedCover',nil,coverId+1);hud()
check(not hitText.Visible and academy.attackCueUntil==nil,'Stale sequence showed cover')
send('SustainedCover',nil,coverId);hud()
check(hitText.Visible and hitText.Text=='BEAM HIT COVER','Confirmed cover was not shown')
aimGui.AbsoluteSize.Y=240;hud()
check(hitText.Position.Y.Scale==0 and hitText.Position.Y.Offset==10,'Short combat cue overlapped the Beams control')
aimGui.AbsoluteSize.Y=374;hud()
check(hitText.Position.Y.Scale==.5 and hitText.Position.Y.Offset==-82,'Combat cue did not return to its standard lane')
academy.shortObjective=true;aimGui.AbsoluteSize.Y=316;hud()
check(hitText.Position.Y.Scale==0 and hitText.Position.Y.Offset==10,'Combat cue covered the compact objective row')
academy.shortObjective=false;aimGui.AbsoluteSize.Y=374
touch=true
topbar={Min={X=164,Y=-58},Max={X=391,Y=0},Width=227,Height=58}
hud()
check(hitText.Position.X.Scale==0 and hitText.Position.X.Offset==286.5 and hitText.Position.Y.Offset==16 and hitText.TextSize==16,
 'Phone beam cue ignored the clear topbar inset or its coordinate origin')
local originalInset=topbar
topbar={Min={X=172,Y=-58},Max={X=399,Y=0},Width=227,Height=58};hud()
check(hitText.Position.X.Offset==294.5,'Shifted inset left the badge in its old position')
topbar=originalInset;hud()
topbar={Min={X=164,Y=-48},Max={X=321,Y=0},Width=157,Height=48};viewport.X=321;hud()
check(hitText.Position.X.Offset==251.5 and hitText.Position.Y.Offset==21 and hitText.TextSize==12,
 'Narrow topbar cue did not fit its reduced lane')
topbar={Min={X=190,Y=-48},Max={X=321,Y=0},Width=131,Height=48};hud()
check(hitText.Position.X.Scale==.5 and hitText.TextSize==16,'Cue adopted a topbar lane too narrow for its label')
viewport={X=455,Y=218};aimGui.AbsoluteSize.Y=276
topbar={Min={X=164,Y=-58},Max={X=455,Y=0},Width=291,Height=58};hud()
check(hitText.Position.Y.Offset==36 and hitText.Size.Y.Offset==18 and hitText.TextSize==14,
 'Short touch damage cue overlapped the target lane')
local shortBadgeX=hitText.Position.X.Offset
local originalAimOrigin=aimGui.AbsolutePosition
aimGui.AbsolutePosition={X=originalAimOrigin.X+10,Y=originalAimOrigin.Y};hud()
check(hitText.Position.X.Offset==shortBadgeX-10,'Moved aim GUI left the badge offset stale')
aimGui.AbsolutePosition=originalAimOrigin;hud()
touch=false;viewport={X=391,Y=315};aimGui.AbsoluteSize.Y=374;hud()
check(hitText.Size.Y.Offset==26 and hitText.TextSize==16,'Touch damage height leaked into the normal lane')
attrs.SustainedActive=false;hud()
check(not hitText.Visible,'Inactive cast showed cover')
attrs.SustainedActive=true
hit(coverId,3,anchor)
check(hitText.Visible and hitText.Text=='✓ HIT','Cover hid confirmed damage')
clock+=.75;send('SustainedCover',nil,coverId);hud()
check(not hitText.Visible,'Old cover resurfaced after damage')
local _,freshCoverId=make()
hit(freshCoverId,6,anchor)
clock+=.4;send('SustainedCover',nil,freshCoverId,6);hud()
check(hitText.Visible and hitText.Text=='BEAM HIT COVER','Fresh cover did not replace the hit tick')
local coverWrites=badgeWrites
for _=1,60 do hud()end
check(badgeWrites==coverWrites,'Steady mixed cover feedback repeated writes')
clock+=.35;hud()
check(hitText.Visible and hitText.Text=='BEAM HIT COVER','Fresh cover after damage was discarded')
hit(freshCoverId,9,anchor);hud()
check(hitText.Text=='✓ HIT','Restored contact kept the previous cover cue')
clock+=.75;hud()
check(not hitText.Visible,'Old cover resurfaced after damage')
send('SustainedCover',nil,freshCoverId,6);hud()
check(not hitText.Visible,'Cover tagged with older damage showed after a new hit')
local _,midcastDodgeId=make()
hit(midcastDodgeId,6,anchor)
clock+=.4;send('SustainedEvaded',nil,midcastDodgeId,6);hud()
check(hitText.Visible and hitText.Text=='OPPONENT DODGED','Dodge did not replace the hit tick')
clock+=.35;hud()
check(hitText.Visible and hitText.Text=='OPPONENT DODGED','Fresh dodge after damage was discarded')
hit(midcastDodgeId,8,anchor);clock+=.75;hud()
check(not hitText.Visible,'New damage did not clear midcast dodge')
send('SustainedEvaded',nil,midcastDodgeId,6);hud()
check(not hitText.Visible,'Dodge tagged with older damage showed after a new hit')
local _,stableId=make()
hit(stableId,6,anchor)
local before=badgeWrites
for _=1,60 do hud()end
check(badgeWrites==before,'Steady damage badge repeated writes')
send('SustainedEvaded',nil,stableId,6);hud()
check(hitText.Text=='OPPONENT DODGED' and badgeWrites==before+1,'Dodge transition did not make exactly one badge write')
before=badgeWrites
for _=1,60 do hud()end
check(badgeWrites==before,'Steady mixed feedback repeated writes')
clock+=1;hud()
check(not hitText.Visible and badgeWrites==before+1,'Expired badge did not hide once')
before=badgeWrites
for _=1,60 do hud()end
check(badgeWrites==before,'Hidden badge repeated writes')
local _,boundedId=make()
hit(boundedId,32768,anchor)
send('SustainedEvaded',nil,boundedId,32768)
touch=true;viewport={X=391,Y=315}
topbar={Min={X=164,Y=-48},Max={X=312,Y=0},Width=148,Height=48};hud()
check(hitText.Text=='DODGED' and hitText.TextSize==12,'Tight topbar badge overflowed with mixed feedback')
topbar={Min={X=164,Y=-48},Max={X=332,Y=0},Width=168,Height=48};hud()
check(hitText.Text=='DODGED','Topbar dropped the abbreviation before wide digits fit')
topbar={Min={X=164,Y=-48},Max={X=352,Y=0},Width=188,Height=48};hud()
check(hitText.Text=='OPPONENT DODGED' and hitText.TextSize==14,'Wider topbar did not restore full interruption text at a safe size')
topbar={Min={X=164,Y=-48},Max={X=374,Y=0},Width=210,Height=48};hud()
check(hitText.TextSize==14,'Topbar enlarged the badge before wide digits fit')
touch=false;hud()
check(hitText.Text=='OPPONENT DODGED' and hitText.TextSize==16,'Normal badge did not restore its text size')
local _,openId=make()
send('SustainedNoHit',nil,openId+1);hud()
check(not hitText.Visible,'Stale open cue appeared')
send('SustainedNoHit',nil,openId);hud()
check(hitText.Visible and hitText.Text=='NO HIT YET' and cues==0 and screenHits==0,'Open advisory missing or played a hit effect')
attrs.SustainedActive=false;hud()
check(not hitText.Visible,'Inactive cast showed an open advisory')
attrs.SustainedActive=true
send('SustainedCover',nil,openId);hud()
check(hitText.Visible and hitText.Text=='BEAM HIT COVER','Specific cover cue did not replace the open advisory')
local _,evadeId=make()
send('SustainedNoHit',nil,evadeId);hud()
send('SustainedEvaded',nil,evadeId);hud()
check(hitText.Visible and hitText.Text=='OPPONENT DODGED' and cues==0 and screenHits==0,'Opponent dodge cue missing or played a hit effect')
hit(evadeId,4,anchor)
check(hitText.Visible and hitText.Text=='✓ HIT','Opponent dodge cue hid confirmed damage')
clock+=.75;send('SustainedEvaded',nil,evadeId);send('SustainedNoHit',nil,evadeId);hud()
check(not hitText.Visible,'Old dodge resurfaced after damage')
make()
h.Health=94
do
 local bearing=vec(0,0,1)
 local camera=workspace.CurrentCamera.CFrame
 camera.LookVector=vec(0,0,-1)
 send('SustainedDamageTaken',{},bearing);hud()
 check(not academy.incomingHit.Visible,'Foreign humanoid injected a threat bearing')
 check(defenderSounds.Hurt==0,'Foreign humanoid triggered damage audio')
 beam(8);hud()
 check(not academy.incomingHit.Visible,'Visual beam packet inferred confirmed threat')
 send('SustainedDamageTaken',h,bearing);hud()
 check(defenderSounds.Hurt==1,'Confirmed damage missing its own distinct sound')
 check(academy.incomingHit.Text=='HIT: REAR','Confirmed rear hit lost its bearing')
 camera.LookVector=vec(1,0,0);hud()
 check(academy.incomingHit.Text=='HIT: RIGHT','Camera turn did not resolve right bearing')
 camera.LookVector=vec(-1,0,0);hud()
 check(academy.incomingHit.Text=='HIT: LEFT','Camera turn did not resolve left bearing')
 camera.LookVector=vec(0,0,1);hud()
 check(academy.incomingHit.Text=='BEAM HIT YOU','Front hit changed the ordinary hit label')
 camera.LookVector=vec(0,1,0);hud()
 check(academy.incomingHit.Text=='BEAM HIT YOU','Vertical view picked an arbitrary bearing')
 camera.LookVector=vec(0,0,-1)
 platformReducedMotion=true;data.settings.reducedShake=true;hud()
 check(academy.incomingHit.Text=='HIT: REAR','Reduced effects hid static threat feedback')
 platformReducedMotion=false;data.settings.reducedShake=false
 windowFocused=false;hud();check(not academy.incomingHit.Visible,'Inactive window exposed a threat bearing')
 windowFocused=true
 send('BeamDodged',h);hud();check(academy.incomingHit.Text=='HIT + DODGE','Bearing replaced the mixed cue')
 check(defenderSounds.EvadeConfirm==0,'Dodge masked incoming damage')
 clock+=1.41;hud();check(not academy.incomingHit.Visible,'Threat bearing extended hit lifetime')
 for _,invalid in ipairs({vec(0,0,0),vec(0,1,1),vec(0,0,2),vec(0,0,0/0),'not a vector'}) do
  send('SustainedDamageTaken',h,bearing);send('SustainedDamageTaken',h,invalid);hud()
  check(academy.incomingHit.Text=='BEAM HIT YOU','Invalid threat bearing was displayed or carried over')
 end
 send('SustainedDamageTaken',h,bearing);send('SustainedDamageTaken',h);hud()
 check(academy.incomingHit.Text=='BEAM HIT YOU','Legacy cue retained a sampled threat bearing')
 send('SustainedDamageTaken',h,bearing);send('BossHit',h);hud()
 check(academy.incomingHit.Text=='BOSS HIT YOU','Bearing replaced the boss cue')
 send('SustainedDamageTaken',h,bearing);send('TrainingHit',h);hud()
 check(academy.incomingHit.Text=='TRAINER HIT','Bearing replaced the trainer cue')
 send('SustainedDamageTaken',h,bearing);protectionRemaining=1;hud();protectionRemaining=0;hud()
 check(not academy.incomingHit.Visible and academy.defenderHitBearing==nil,'Spawn protection retained a threat bearing')
 send('SustainedDamageTaken',h,bearing);callbacks[p.CharacterRemoving]();hud()
 check(not academy.incomingHit.Visible and academy.defenderHitBearing==nil,'Removing the defender carried a previous-life threat bearing')
 sustainedControl:SetArmed(true)
 sustainedBeams:Remove(8)
 clock+=2;hud()
end
send('SustainedDamageTaken',h);hud()
clock+=.125;send('BeamDodged',h);hud()
clock+=.625;h.Health=88;hud() -- A second real hit can be inside the server's red-cue throttle.
check(academy.incomingHit.Visible and academy.incomingHit.Text=='HIT + DODGE',
 'A recent evade concealed damage in the overlapping defender window')
check(academy.incomingHit.TextColor3.R>academy.incomingHit.TextColor3.G,'Mixed result lost the damage color')
clock+=.66;hud()
check(not academy.incomingHit.Visible,'A dodge-only tail outlived the mixed damage window')
clock+=.13;send('BeamDodged',h);hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='BEAM DODGED','Fresh standalone dodge lost its cue')
clock+=1.41;hud()
check(not academy.incomingHit.Visible,'Fresh standalone dodge outlived its duration')
make()
send('SustainedDamageTaken',{});hud()
check(not academy.incomingHit.Visible,'Foreign Humanoid showed defender cue')
send('BeamDodged',{});hud()
check(not academy.incomingHit.Visible,'Foreign Humanoid showed dodge cue')
send('BeamDodged',h);hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='BEAM DODGED','Actual evade did not show the dodge label')
clock+=.2;send('SustainedDamageTaken',h);hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='HIT + DODGE','A hit after a dodge lost the mixed result')
clock+=1.25;hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='BEAM HIT YOU','Expired dodge masked a still-current hit')
academy.defenderHitUntil=nil;academy.defenderDodgeUntil=nil
send('SustainedDamageTaken',nil);hud()
check(not academy.incomingHit.Visible,'Nil Humanoid showed defender cue')
mic.ready=false;data.voiceEligible=false;sustainedControl:SetArmed(false)
send('SustainedDamageTaken',h);hud()
check(academy.incomingHit.Visible and cues==0 and screenHits==0 and not hitText.Visible,'Defender cue needs confirmed damage but no local microphone or outgoing cast')
windowFocused=false;hud();check(not academy.incomingHit.Visible,'Defender cue escaped inactive window')
windowFocused=true;gameplayVisible=false;hud();check(not academy.incomingHit.Visible,'Defender cue escaped covered gameplay')
gameplayVisible=true;hud();check(academy.incomingHit.Visible,'Defender cue failed to restore before expiry')
clock+=1.5;hud();check(not academy.incomingHit.Visible,'Defender cue outlived its duration')
send('SustainedDamageTaken',h);send('BeamDodged',h);protectionRemaining=1;hud();protectionRemaining=0;hud()
check(not academy.incomingHit.Visible,'Defender cue replayed after protection')
make()
send('BeamBodyBlocked',Vector3.zero);hud()
check(not academy.incomingHit.Visible,'Foreign Humanoid showed body cover cue')
local handled=pcall(send,'BeamBodyBlocked',h);hud()
check(handled and academy.incomingHit.Visible and academy.incomingHit.Text=='BODY BLOCK','Body cover was not shown')
check(cues==0 and screenHits==0 and not hitText.Visible,'Body cover fabricated hit feedback')
clock+=.3;send('SustainedDamageTaken',h);hud()
check(academy.incomingHit.Text=='BEAM HIT YOU','Body cover masked actual damage')
clock+=1.3;send('BeamBodyBlocked',h);hud()
check(academy.incomingHit.Text=='BEAM HIT YOU','New body cover masked actual damage')
clock+=.15;hud()
check(not academy.incomingHit.Visible,'Body cover outlived a higher-priority hit')
send('BeamBodyBlocked',h);hud()
clock+=.2;send('BeamDodged',h);hud()
check(academy.incomingHit.Text=='BEAM DODGED','Body cover masked actual dodge')
clock+=1.3;send('BeamBodyBlocked',h);hud()
clock+=.15;hud()
check(not academy.incomingHit.Visible,'Body cover outlived a higher-priority dodge')
send('BeamBodyBlocked',h);hud();clock+=1.41;hud()
check(not academy.incomingHit.Visible,'Body cover outlived its duration')
send('BeamBodyBlocked',h);hud();protectionRemaining=1;hud();protectionRemaining=0;hud()
check(not academy.incomingHit.Visible,'Body cover replayed after protection')
academy.lowHealth=true;hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='LOW HP','Critical HP cue missing')
send('BeamBodyBlocked',h);hud();check(academy.incomingHit.Text=='BODY BLOCK','Critical cue masked cover')
send('BeamDodged',h);hud();check(academy.incomingHit.Text=='BEAM DODGED','Critical cue masked dodge')
send('SustainedDamageTaken',h);hud();check(academy.incomingHit.Text=='HIT + DODGE','Critical cue masked hit')
clock+=2;hud();check(academy.incomingHit.Text=='LOW HP','Critical cue did not return')
gameplayVisible=false;hud();check(not academy.incomingHit.Visible,'Critical cue escaped modal')
gameplayVisible=true;academy.lowHealth=false;hud();check(not academy.incomingHit.Visible,'Critical cue survived healing')
clock+=2;send('SustainedDamageTaken',h);gameplayVisible=false;hud()
check(modal.Close.Text=='X','Hit cue escaped the app menu surface')
modal.Visible=true;hud()
check(modal.Close.Text=='HIT\nCLOSE' and modal.Close.TextColor3.R>modal.Close.TextColor3.G,
 'Open menu concealed confirmed damage')
check(modal.Close.TextSize==11 and not academy.incomingHit.Visible,'Menu cue changed the covered battlefield HUD')
GuiService.MenuIsOpen=true;hud();check(modal.Close.Text=='X','Hit cue escaped into the Roblox system menu')
GuiService.MenuIsOpen=false;windowFocused=false;hud();check(modal.Close.Text=='X','Menu hit cue escaped inactive window')
windowFocused=true;alive=false;hud();check(modal.Close.Text=='X','Menu hit cue appeared after defeat')
alive=true;hud();check(modal.Close.Text=='HIT\nCLOSE','Menu hit cue did not restore before expiry')
clock+=1.5;hud()
check(modal.Close.Text=='X' and modal.Close.TextSize==14 and modal.Close.TextColor3==white,
 'Open menu kept a stale hit cue after expiry')
send('BeamDodged',h);send('BeamBodyBlocked',h);send('SustainedDamageTaken',{});hud()
check(modal.Close.Text=='X','Menu called an evade, cover, or unrelated hit damage')
send('SustainedDamageTaken',h);hud();check(modal.Close.Text=='HIT\nCLOSE','New menu hit did not restore warning')
protectionRemaining=1;hud();protectionRemaining=0;hud()
check(modal.Close.Text=='X','Menu hit cue replayed after protection')
modal.Visible=false;gameplayVisible=true;send('SustainedDamageTaken',h);hud()
check(academy.incomingHit.Visible and modal.Close.Text=='X','Defender cue failed to restore after closing')

make();gameplayVisible=false;conversationPanel.Visible=true;modal.Visible=true
send('BeamDodged',h);send('BeamBodyBlocked',h);send('SustainedDamageTaken',{});hud()
check(conversationView.close.Text=='X','Dialogue called an evade, cover, or unrelated hit damage')
send('SustainedDamageTaken',h);hud()
check(conversationView.close.Text=='HIT\nCLOSE' and modal.Close.Text=='X' and not academy.incomingHit.Visible,
 'Dialogue concealed confirmed damage or updated the underlying menu')
check(conversationView.close.TextSize==11 and conversationView.close.TextColor3.R>conversationView.close.TextColor3.G,
 'Dialogue did not emphasize confirmed damage')
GuiService.MenuIsOpen=true;hud();check(conversationView.close.Text=='X','Dialogue cue escaped into the Roblox menu')
GuiService.MenuIsOpen=false;windowFocused=false;hud();check(conversationView.close.Text=='X','Dialogue cue escaped inactive window')
windowFocused=true;alive=false;hud();check(conversationView.close.Text=='X','Dialogue hit cue appeared after defeat')
alive=true;hud();check(conversationView.close.Text=='HIT\nCLOSE','Dialogue did not restore an active warning')
conversationPanel.Visible=false;modal.Visible=false;gameplayVisible=true;hud()
check(conversationView.close.Text=='X' and academy.incomingHit.Visible,'Closing dialogue did not restore normal damage feedback')
conversationPanel.Visible=true;gameplayVisible=false;hud()
clock+=1.5;hud()
check(conversationView.close.Text=='X' and conversationView.close.TextSize==14 and conversationView.close.TextColor3==white,
 'Dialogue kept a stale hit cue after expiry')
send('SustainedDamageTaken',h);hud();protectionRemaining=1;hud();protectionRemaining=0;hud()
check(conversationView.close.Text=='X','Dialogue cue replayed after protection')
conversationPanel.Visible=false;gameplayVisible=true

local rig,id=make();check(sustainedControl.attack.acknowledged,'Real Controls did not acknowledge')
hit(id,10,anchor);send('SustainedDamageTaken',h);hud();retained(10);frame(1/30)
check(academy.incomingHit.Visible and hitText.Visible,'Outgoing damage replaced defender cue')
check(rig.contactPosition==anchor and rig.contactSequence==id and #rig.contact.parts==16,'Current accepted hit missing contact')
local born=rig.contactBorn;clock+=.1;hit(id,11,vec(3,2,25));frame(1/30)
check(cues==2 and hitText.Text=='✓ HIT' and rig.contactBorn==born and rig.contactPosition==anchor,'Increasing total extended contact cooldown')
clock=born+.4;beam();frame(1/30);check(#rig.contact.parts==0,'Expired pulse remained')
for _,total in ipairs({11,10,1})do hit(id,total,anchor);frame(1/30);check(cues==2 and #rig.contact.parts==0,'Duplicate/backward total replayed contact')end
hit(id-1,20,anchor);check(cues==2 and not rig.contactPosition,'Stale accepted history replayed contact')
hit(id,12,anchor);frame(1/30);check(cues==3 and #rig.contact.parts==16 and hitText.Text=='✓ HIT','Increasing confirmed total after cooldown rejected')
-- A monotonic HitFeedback result alone cannot decorate a newer current rig.
for _,case in ipairs({
 {'stale sequence',function(n)return n-1 end},
 {'future sequence',function(n)return n+1 end},
 {'no acknowledgement',nil,function()sustainedControl.attack.acknowledged=false end},
 {'no local attack',nil,function()sustainedControl:Cancel()end},
 {'inactive server',nil,function()attrs.SustainedActive=false end},
 {'server sequence mismatch',nil,function(n)attrs.SustainedSequence=n+1 end},
 {'local sequence mismatch',nil,function(n)sustainedControl.attack.sequence=n+1 end},
 {'expired entry',nil,function()sustainedBeams.entries[7].expires=clock end},
 {'missing rig',nil,function()sustainedBeams:Remove(7)end},
 {'ended rig',nil,function()send('SustainedBeamEnd',nil,7)end},
})do
 rig,id=make();if case[3]then case[3](id)end
 local packet=case[2] and case[2](id) or id
 hit(packet,10,anchor);retained(10)
 check(not rig.contactPosition,'Ineligible hit decorated new rig: '..case[1]);frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Ineligible hit decorated new rig: '..case[1])
end
for _,position in ipairs({false,'bad',{},vec(0/0,1,24),vec(1,math.huge,24),vec(0,0,181)})do
 rig,id=make();if position==false then hit(id,10,nil)else hit(id,10,position)end;retained(10);frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Missing/malformed target decorated rig')
end
rig,id=make(false);hit(id,10,anchor);retained(10);frame(1/30);check(not rig.contactPosition,'Unacknowledged real control decorated rig')
local blockers={
 function(v)windowFocused=not v end,function(v)mic.ready=not v end,function(v)data.voiceEligible=not v end,
 function(v)GuiService.MenuIsOpen=v end,function(v)typing=v and {} or nil end,
 function(v)modal.Visible=v end,function(v)devPanel.Visible=v end,function(v)conversationPanel.Visible=v end,
 function(v)h.Health=v and 0 or 100 end,function(v)h.PlatformStand=v end,
 function(v)attrs.ProtectionEnds=v and clock+1 or 0 end,function(v)attrs.DodgeEnds=v and clock+1 or 0 end,
 function(v)attrs.KnockdownEnds=v and clock+1 or 0 end}
for i,block in ipairs(blockers)do
 rig,id=make();block(true);hit(id,10,anchor);retained(10)
 check(not rig.contactPosition,'Blocked hit created contact '..i);frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Blocked hit created contact '..i)
 block(false)
 rig,id=make();hit(id,10,anchor);frame(1/30);check(#rig.contact.parts==16,'Cleanup fixture contact missing')
 block(true);clock+=.01;frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Blocked frame retained contact '..i)
 block(false);frame(1/30);check(#rig.contact.parts==0,'Unblock replayed contact '..i)
end
for _,case in ipairs({
 {'cancel',function()sustainedControl:Cancel()end},
 {'disarm',function()sustainedControl:SetArmed(false)end},
 {'inactive',function()attrs.SustainedActive=false end},
 {'mismatch',function(n)attrs.SustainedSequence=n+1 end},
 {'lost acknowledgement',function()sustainedControl.attack.acknowledged=false end},
 {'contact owner mismatch',function(n,r)r.contactSequence=n-1 end}})do
 rig,id=make();hit(id,10,anchor);frame(1/30);check(#rig.contact.parts==16,'Current contact fixture missing')
 case[2](id,rig);clock+=.01;frame(1/30)
 check(not rig.contactPosition and #rig.contact.parts==0,'Current-state frame gate retained contact: '..case[1])
end
rig,id=make();hit(id,10,anchor);frame(1/30)
local before=#rig.parts;platformReducedMotion=true;clock+=.02;frame(1/30)
check(#rig.contact.parts==8 and #rig.parts==4 and rig.level==100 and rig.parts[1].Material==Enum.Material.SmoothPlastic and rig.parts[3].Material==Enum.Material.Neon,'OS quiet contact or beam missed quiet mode')
data.settings.reducedShake=true;clock+=.02;frame(1/30);check(#rig.contact.parts==8 and #rig.parts==4,'Game reduced mode missed contact/core policy')
data.settings.reducedShake=false;platformReducedMotion=false;workspace.CurrentCamera.CFrame.Position=vec(0,0,111);frame(1/30)
check(#rig.contact.parts==8 and #rig.parts==4,'Far contact/core policy changed')
workspace.CurrentCamera.CFrame.Position=vec(0,0,181);frame(1/30);check(#rig.contact.parts==0 and not rig.contactPosition,'Culled client retained contact')
workspace.CurrentCamera.CFrame.Position=Vector3.zero;frame(1/30);check(#rig.contact.parts==0,'Client return replayed culled contact')
rig,id=make();hit(id,10,anchor);frame(1/30);send('SustainedBeamEnd',nil,8);check(sustainedBeams.entries[7]~=nil,'Remote end removed local rig')
send('SustainedBeamEnd',nil,7);check(not sustainedBeams.entries[7] and #rig.contact.parts==0 and stops>0 and screenClears>0,'Local end retained contact/audio/screen state')
rig,id=make();hit(id,10,anchor);frame(1/30);clock=sustainedBeams.entries[7].expires;frame(1/30)
check(not sustainedBeams.entries[7] and #rig.parts==0 and #rig.contact.parts==0,'Expired client entry retained contact')
-- Actual event slice: attacker level, not viewer or selected sound, drives both IDs.
platformReducedMotion=false;data.settings.reducedShake=false
workspace.CurrentCamera.CFrame.Position=vec(0,10,0)
for _,level in ipairs({1,10,20,30,40,50,60,70,80,90,100})do
 for _,attacker in ipairs({7,8})do
  send('SustainedBeam',Vector3.zero,attacker,'Gold',Vector3.zAxis,40,7,'TinyAah',level)
  frame(1/30)
  local visual=sustainedBeams.entries[attacker].visual
  local spec=StyleSource.Detail(level,false,0)
  check(visual.level==level and visual.width==7 and visual.length==40,'Packet lost attacker level or changed gameplay dimensions')
  check(#visual.parts==5+spec.rings*(spec.waveSegments or 10)+2*(spec.forkSegments or 0)+spec.strands*12+spec.sparks,
   'Packet milestone recipe lost')
  if level>=10 and attacker==7 then check(visual.parts[1].Material==Enum.Material.Neon and visual.parts[1].Size.Y<.26,'Own sustained cast lost its tier contour') end
 end
end
rig,id=make()
send('SustainedBeam',Vector3.zero,8,'Gold',Vector3.zAxis,40,7,'TinyAah',50)
local incomingVisual=sustainedBeams.entries[8].visual
local function aimCamera(x,z)
 workspace.CurrentCamera.CFrame.Position=vec(x,0,z)
 frame(1/30)
end
aimCamera(6,14)
check(#incomingVisual.parts==4 and incomingVisual.color==base,'Incoming close beam kept full detail or lost base yellow')
check(#rig.parts>5,'Camera guard reduced the owner beam')
aimCamera(7.5,14)
check(#incomingVisual.parts==4,'Incoming beam flickered at the camera guard edge')
aimCamera(8,14)
check(#incomingVisual.parts>5,'Incoming beam detail did not restore outside the camera guard')
aimCamera(7.5,14)
check(#incomingVisual.parts>5,'Camera guard used its exit margin for entry')
aimCamera(0,50)
check(#incomingVisual.parts>5,'Camera guard reduced a beam beyond its endpoint')
aimCamera(6,14)
check(#incomingVisual.parts==4,'Camera guard did not re-enter near the rendered beam')
platformReducedMotion=true;aimCamera(7.5,14);platformReducedMotion=false;aimCamera(7.5,14)
check(#incomingVisual.parts>5,'Camera guard retained stale state after reduced motion')
root.Position=vec(0,0,14);aimCamera(12,14)
check(#incomingVisual.parts==4,'Off-axis beam crossing the local avatar kept full detail')
check(#rig.parts>5,'Avatar guard reduced the owner beam')
root.Position=vec(5,0,14);aimCamera(12,14)
check(#incomingVisual.parts==4,'Off-axis avatar guard flickered at the edge')
root.Position=vec(6,0,14);aimCamera(12,14)
check(#incomingVisual.parts>5,'Off-axis beam stayed quiet away from the local avatar')
root.Position=vec(5,0,14);aimCamera(12,14)
check(#incomingVisual.parts>5,'Off-axis avatar guard used its exit margin for entry')
root.Position=vec(0,0,46);aimCamera(12,14)
check(#incomingVisual.parts>5,'Off-axis avatar guard ignored the finite endpoint')
root.Position=vec(0,0,14);alive=false;aimCamera(12,14)
check(#incomingVisual.parts>5,'Off-axis avatar guard followed a defeated character')
alive=true
-- The authored imported ribbon can cover a defender beyond the hit cylinder.
root.Position=vec(7,0,14);beam(8);aimCamera(12,14)
check(#incomingVisual.parts==4,'High-tier outer ribbon bypassed the defender guard')
check(#rig.parts>5,'High-tier defender protection reduced the owner beam')
root.Position=vec(9,0,14);aimCamera(12,14)
check(#incomingVisual.parts==4,'High-tier defender guard lost its exit margin')
root.Position=vec(10,0,14);aimCamera(12,14)
check(#incomingVisual.parts>5,'High-tier beam stayed quiet past its visual guard')
root.Position=vec(9,0,14);aimCamera(12,14)
check(#incomingVisual.parts>5,'High-tier defender guard entered in the exit margin')
root.Position=vec(0,0,50);aimCamera(12,14)
check(#incomingVisual.parts>5,'High-tier defender guard crossed the finite endpoint')
root.Position=idleRoot

rig,id=make()
workspace.CurrentCamera.CFrame.Position=vec(0,10,0)
beam(8)
send('SustainedBeam',vec(111,0,0),9,'Gold',Vector3.zAxis,40,7,'TinyAah',100)
frame(1/30)
check(#sustainedBeams.entries[8].visual.parts>5,'Far rig incorrectly triggered secondary suppression')
beam(9);hit(id,10,anchor);frame(1/30)
check(#rig.parts>5 and #rig.contact.parts==16,'Crowded mode removed local detail or hit confirmation')
check(rig.parts[4].Transparency==.86,'Local endpoint lens obscured confirmed hit')
check(#sustainedBeams.entries[8].visual.parts==5 and #sustainedBeams.entries[9].visual.parts==5,'Crowded mode kept remote secondary geometry')
send('TestBeam',Vector3.zero,7,color,Vector3.zAxis,40,7,nil,100)
frame(1/30)
check(#sustainedBeams.entries['test:7'].visual.parts>5,'Crowded mode removed local tool detail')
check(sustainedBeams.entries['test:7'].visual.parts[1].Material==Enum.Material.Neon and sustainedBeams.entries['test:7'].visual.parts[1].Size.Y<.26,'Own Test Beam lost its tier contour')
send('TestBeamEnd',nil,7);send('SustainedBeamEnd',nil,9);frame(1/30)
check(#sustainedBeams.entries[8].visual.parts>5,'Secondary geometry did not restore after overlap')
quality.SavedQualityLevel={Name='QualityLevel3',Value=3};quality.listener()
frame(1/30)
check(not academy.crowded and #sustainedBeams.entries[8].visual.parts==5 and #rig.parts>5,'Low quality did not preserve only local detail')
quality.SavedQualityLevel={Name='Automatic',Value=0};quality.listener()
frame(1/30)
check(#sustainedBeams.entries[8].visual.parts>5 and quality.reads==1,'Automatic quality did not restore detail or settings polled')
clock+=.29;beam();frame(1/30)
check(rig.parts[4].Transparency==.58 and #rig.contact.parts==0,'Endpoint lens did not restore after hit expiry')
rig,id=make()
send('SustainedBeam',vec(0,0,10),7,'Gold',Vector3.zAxis,50,7,nil,100)
send('SustainedBeam',vec(20,0,60),8,'Gold',vec(-1,0,0),20,7,nil,100)
local function farBeam(origin,direction,length)
 send('SustainedBeam',vec(0,0,origin),9,'Gold',vec(0,0,direction),length,7,nil,100)
 frame(1/30)
end
farBeam(113,-1,53)
check(#sustainedBeams.entries[8].visual.parts==5,'Converging far beam missed the crowd count')
check(#rig.parts>5 and #sustainedBeams.entries[9].visual.parts==4,'Convergence changed local detail or far LOD')
farBeam(113,1,53)
check(#sustainedBeams.entries[8].visual.parts>5,'Beam pointing away still counted as nearby')
farBeam(113,-1,2)
check(#sustainedBeams.entries[8].visual.parts>5,'Ray extension beyond the endpoint counted as nearby')
root.Position=vec(0,0,10) -- Player range admits the packet, but camera still culls it.
farBeam(181,-1,80)
check(#sustainedBeams.entries[8].visual.parts>5 and #sustainedBeams.entries[9].visual.parts==0,'Culled beam counted as nearby')
rig,id=make()
send('TestBeam',Vector3.zero,7,color,Vector3.zAxis,40,7,nil,100)
aimCamera(6,14)
check(#sustainedBeams.entries['test:7'].visual.parts>5,'Camera guard reduced the test beam')
send('TestBeamEnd',nil,7)
clock+=2;pcall(send,'BossHit',{});hud()
check(not academy.incomingHit.Visible,'Boss cue accepted an obsolete humanoid')
local bossCueHandled=pcall(send,'BossHit',h);hud()
check(bossCueHandled and academy.incomingHit.Visible and academy.incomingHit.Text=='BOSS HIT YOU','Landed boss hit did not appear')
send('SustainedDamageTaken',h);hud()
check(academy.incomingHit.Text=='BEAM HIT YOU','A new beam hit retained the previous boss label')
send('BossHit',h);gameplayVisible=false;modal.Visible=true;hud()
check(modal.Close.Text=='HIT\nCLOSE','Boss hit lost the existing open-menu warning')
modal.Visible=false;gameplayVisible=true;protectionRemaining=1;hud();protectionRemaining=0;hud()
check(not academy.incomingHit.Visible,'Boss hit survived spawn protection')
send('BossHit',h);hud()
clock+=.3;send('BeamDodged',h);hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='HIT + DODGE','Boss hit hid a later beam dodge')
clock+=1.2;hud()
check(not academy.incomingHit.Visible,'A beam dodge outlived its earlier boss hit')
send('BeamDodged',h);hud()
clock+=.3;send('BossHit',h);hud()
check(academy.incomingHit.Text=='HIT + DODGE','A later boss hit hid a current beam dodge')
clock+=1.15;hud()
check(academy.incomingHit.Visible and academy.incomingHit.Text=='BOSS HIT YOU','Boss hit source did not return after the earlier beam dodge')
clock+=.3;hud()
pcall(send,'TrainingHit',{});hud()
check(not academy.incomingHit.Visible,'Spar cue accepted an obsolete humanoid')
local trainingCueHandled=pcall(send,'TrainingHit',h);hud()
check(trainingCueHandled and academy.incomingHit.Visible and academy.incomingHit.Text=='TRAINER HIT','Landed training strike did not appear')
clock+=2;hud()
check(not academy.incomingHit.Visible,'Training cue outlived the damage window')
send('TrainingHit',h);send('BossHit',h);hud()
check(academy.incomingHit.Text=='BOSS HIT YOU','A newer boss hit retained the training label')
clock+=2;hud()
pcall(send,'TrainingDodged',{});hud()
check(not academy.incomingHit.Visible,'Trainer dodge accepted an obsolete humanoid')
local trainerDodgeHandled=pcall(send,'TrainingDodged',h);hud()
check(trainerDodgeHandled and academy.incomingHit.Visible and academy.incomingHit.Text=='STRIKE DODGED',
 'Confirmed trainer dodge did not appear')
send('BeamDodged',h);hud()
check(academy.incomingHit.Text=='BEAM DODGED','A new beam dodge retained the trainer caption')
send('TrainingDodged',h);send('TrainingHit',h);hud()
check(academy.incomingHit.Text=='HIT + DODGE','Trainer overlap lost a confirmed result')
protectionRemaining=1;hud();protectionRemaining=0;hud()
check(not academy.incomingHit.Visible,'Trainer dodge replayed after protection')
pcall(send,'BossDodged',{});hud()
check(not academy.incomingHit.Visible,'Boss dodge accepted an obsolete humanoid')
local bossDodgeHandled=pcall(send,'BossDodged',h);hud()
check(bossDodgeHandled and academy.incomingHit.Visible and academy.incomingHit.Text=='STRIKE DODGED','Confirmed boss dodge did not appear')
send('BossHit',h);hud()
check(academy.incomingHit.Text=='HIT + DODGE','Boss overlap lost a confirmed result')
clock+=2;hud()
check(not academy.incomingHit.Visible,'Boss dodge survived its feedback window')
rig,id=make()
root.Position=idleRoot
sustainedBeams:Remove(p.UserId)
for remote=100,123 do clock+=.005;beam(remote)end
frame(1/30)
check(sustainedBeams.count==Beams.Limit and not sustainedBeams.entries[p.UserId],'Could not stage a saturated remote scene')
beam()
local crowdedOwn=sustainedBeams.entries[p.UserId]
check(crowdedOwn and not sustainedBeams.entries[100] and sustainedBeams.count==Beams.Limit,
 'Client did not prioritize its own beam at capacity')
hit(id,6,anchor);frame(1/30)
check(#crowdedOwn.visual.parts>5 and #crowdedOwn.visual.contact.parts==16,'Full scene hid the local beam or confirmed damage')
local r=root.Position
send('SustainedBeam',vec(r.X,r.Y,r.Z-15),124,'Gold',Vector3.zAxis,40,7,nil,100)
frame(1/30)
local danger=sustainedBeams.entries[124]
check(danger and #danger.visual.parts==4 and not sustainedBeams.entries[101],
 'Incoming packet at capacity did not show the beam crossing the defender')
send('SustainedBeam',vec(r.X,r.Y+1.5,r.Z-15),8,'Gold',Vector3.zAxis,30,.52,nil,1)
frame(1/30)
check(sustainedBeams.entries[8] and #sustainedBeams.entries[8].visual.parts==4 and sustainedBeams.entries[124]==danger
 and not sustainedBeams.entries[102] and sustainedBeams.count==Beams.Limit,'Head-height packet lost in a crowd')
check(sustainedBeams.entries[p.UserId]==crowdedOwn and #crowdedOwn.visual.contact.parts==16,
 'Incoming admission hid the local beam or confirmed hit')
do
 sustainedBeams:Clear()
 local head={Position=Vector3.zero,Size=vec(2,1,1),CFrame={LookVector=Vector3.zAxis,UpVector=Vector3.yAxis},IsA=function(_,t)return t=="BasePart"end}
 local function spawn()return {Parent=workspace,FindFirstChild=function(_,n)if n=='Head' then return head end end}end
 local old={UserId=8,Character=spawn()}
 local current=old
 Players.GetPlayerByUserId=function(_,id)return id==7 and p or id==8 and current or nil end
 local function packet(kind,owner,sequence,range)
  send(kind,Vector3.zero,owner.UserId,'Gold',Vector3.zAxis,range or 40,7,nil,100,sequence,owner,true,owner.Character)
 end
 for _,kind in {'SustainedBeam','TestBeam'} do
  local key=kind=='TestBeam' and 'test:8' or 8
  packet(kind,current,4)
  local first=sustainedBeams.entries[key]
  packet(kind,current,5)
  local recent=sustainedBeams.entries[key]
  check(first and recent and first~=recent,'New cast inherited earlier contacts')
  local plays,ends=pulses,stops
  packet(kind,current,4,0)
  send(kind..'End',nil,8,4,current,true)
  check(sustainedBeams.entries[key]==recent and pulses==plays and stops==ends,'Stale clip or stop affected a fresh cast')
  send(kind..'End',nil,8,5,current,true)
  packet(kind,current,5)
  check(not sustainedBeams.entries[key] and pulses==plays,'Ended sequence replayed')
  callbacks[Players.PlayerRemoving](current)
  check(not sustainedBeams.casts[key],'Player history retained after departure')
  old=current;current=nil
  packet(kind,old,11)
  check(not sustainedBeams.casts[key],'Departure recreated cast history')
  current={UserId=8,Character=spawn()}
  packet(kind,current,1)
  local joined=sustainedBeams.entries[key]
  packet(kind,old,12)
  send(kind..'End',nil,8,12,old,true)
  send(kind..'End',nil,8,12,nil,true)
  check(joined and sustainedBeams.entries[key]==joined and sustainedBeams.casts[key].sequence==1,'Rejoined player inherited old packets')
  local rig=joined.visual
  local deadline=joined.expires
  for _,dt in {1/30,1/120,1/60,1/30} do
   head.Position+=vec(1,.25,0)
   frame(dt)
   check((rig.origin-head.Position-vec(0,-.15,.48)).Magnitude<.0001,'Moving beam detached from current mouth')
   check((rig.origin+rig.direction*rig.length-vec(0,0,40)).Magnitude<.0001 and rig.width==7 and joined.expires==deadline,'Following mouth moved accepted endpoint, changed width or kept cast alive')
  end
  local previous=current.Character
  current.Character=spawn();frame(1/120)
  check(not sustainedBeams.entries[key],'Replaced avatar inherited old beam')
  send(kind,Vector3.zero,8,'Gold',Vector3.zAxis,40,7,nil,100,2,current,true,previous)
  check(not sustainedBeams.entries[key],'Late update reattached to a replacement avatar')
  head.Position=Vector3.zero
  packet(kind,current,2,.3);frame(1/30)
  check(not sustainedBeams.entries[key],'Mouth behind wall rendered a backward ray')
  packet(kind,current,3);head.Position=vec(64,0,0);frame(1/30)
  check(not sustainedBeams.entries[key],'Teleport left an energy tether')
  head.Position=Vector3.zero
 end
 local clears=screenClears
 local prev=sustainedControl.attack
 sustainedControl.attack={sequence=9}
 send('SustainedBeamEnd',nil,7,8,p,true)
 check(screenClears==clears,'Old end muted current screen feedback before first pulse')
 sustainedControl.attack=prev
end
sustainedBeams:Destroy();sustainedControl:Destroy();BeamVisuals.Clear();check(BeamVisuals.Budget()==0 and made==dead,'Integrated cleanup leaked')
disconnectQuality()
check(not quality.listener and quality.reads==1,'Quality listener leaked or settings service polled')
print('PASS',checks,'actual Client contact integration checks; real acknowledgement/hit/manager/renderer, mocked transport/HUD/audio')
'''


def build(client, visual):
    helpers, event, render, hud = fragments(client)
    departure = next(line for line in client.splitlines() if 'connectClient(Players.PlayerRemoving,function(leaving) sustainedBeams:' in line)
    event = departure+'\n'+event
    start = client.index('local hitText=label(aimGui,')
    creation = client[start:client.index('\nlocal ', start + len('local hitText'))]
    hud_creation = 'local hitText, aimGui, UDim2, touch, viewport, topbar\ndo\n' + HUD_SETUP + creation.removeprefix('local ') + '\n' + HUD_CHECKS + '\nend\n'
    shared_inset = client[client.index('function academy.shortAimInset('):client.index('function academy.layoutAimCard(')]
    init = next(line.strip().split('=', 1)[1] for line in client.splitlines()
                if 'sustainedBeams=sustainedBeams.new(' in line)
    teardown = next(line for line in client.splitlines() if line.startswith('connectClient(p.CharacterRemoving,function() academy.defenderHitUntil='))
    setup = SETUP.replace('__MANAGER_INIT__', init.replace('sustainedBeams.new', 'Beams.new')
                          .replace('createOwnedBeam', 'BeamVisuals.Create'))
    quality = client[client.index('local lowQuality=false'):client.index('local beamFrame=0')]
    setup = setup.replace('__QUALITY__', quality)
    body = support.fixture(visual, setup + hud_creation + shared_inset + helpers + teardown + '\n' + event + '\nlocal function frame(dt)\n' + render + '\nend\nlocal function hud()\n' + hud + '\nend\n' + CHECKS)
    style = (ROOT/'src/ReplicatedStorage/Shared/BeamStyle.luau').read_text(encoding='utf-8-sig')
    settings = """local quality={SavedQualityLevel=0,reads=0}
local function UserSettings()
 quality.reads+=1
 return {GetService=function(_,name) assert(name=="UserGameSettings");return quality end}
end
function quality:GetPropertyChangedSignal(name)
 assert(name=="SavedQualityLevel")
 return {Connect=function(_,fn)
  assert(not quality.listener);quality.listener=fn
  return {Disconnect=function() quality.listener=nil end}
 end}
end
local StyleSource=(function()
__STYLE__
end)()
"""
    return body.replace("local StyleSource=require('../src/ReplicatedStorage/Shared/BeamStyle')", settings.replace('__STYLE__',style))


def run(client, visual, expected=None):
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.luau', prefix='tmp_contact_client_', dir=ROOT / 'tests', delete=False) as f:
        path = Path(f.name)
        f.write(build(client, visual))
    try:
        result = subprocess.run(['luau', str(path)], cwd=ROOT, capture_output=True, text=True, timeout=30)
    finally:
        path.unlink()
    output = result.stdout + result.stderr
    if expected:
        assert result.returncode and expected in output, output
        print('PASS control:', expected)
    else:
        assert result.returncode == 0, output
        print(output.strip())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--negative-controls', action='store_true')
    args = parser.parse_args()
    client = CLIENT.read_text(encoding='utf-8-sig')
    server = (ROOT/'src/ServerScriptService/Bootstrap.server.luau').read_text(encoding='utf-8-sig')
    for mode in ('TestBeam', 'SustainedBeam'):
        for event_name, verb in [(mode,'FireClient(viewer,'),(mode+'End','FireAllClients(')]:
            matches = [line.strip() for line in server.splitlines() if ('effect:'+verb+'"'+event_name+'",') in line]
            suffix=',p,true)' if event_name.endswith('End') else ',p,true,p.Character)'
            if event_name=='SustainedBeam':
                suffix=',p,true,p.Character,math.round(beam.power*3))'
            assert len(matches)==1 and matches[0].endswith(suffix), (event_name, matches)
    visual = support.VISUAL.read_text(encoding='utf-8-sig')
    run(client, visual)
    if args.negative_controls:
        helpers, event, render, hud = fragments(client)
        departure = next(line for line in client.splitlines() if 'connectClient(Players.PlayerRemoving,function(leaving) sustainedBeams:' in line)
        damage_layout = client[client.index('function academy.layoutDamageBadge('):client.index('function academy.setDesktopBossAimInset(')]
        teardown = next(line for line in client.splitlines() if line.startswith('connectClient(p.CharacterRemoving,function() academy.defenderHitUntil='))
        cases = [
            (event, 'sender~=Players:GetPlayerByUserId(id)', 'not Players:GetPlayerByUserId(id)', 'Rejoined player inherited old packets'),
            (event, 'or endedSequence>=sustainedControl.attack.sequence', 'or true', 'Old end muted current screen feedback before first pulse'),
            (departure, 'sustainedBeams:Forget(leaving.UserId)', 'sustainedBeams:Remove(leaving.UserId)', 'Player history retained after departure'),
            (event, 'if not sustainedBeams:Admit(', 'if false and not sustainedBeams:Admit(', 'New cast inherited earlier contacts'),
            (damage_layout, '(topbar.Min.X+topbar.Max.X)*.5-origin.X', '(topbar.Min.X+topbar.Max.X)*.5', 'Phone beam cue ignored the clear topbar inset or its coordinate origin'),
            (damage_layout, 'topbar.Width>=218 and 16 or topbar.Width>=188 and 14 or 12', '16', 'Narrow topbar cue did not fit its reduced lane'),
            (damage_layout, 'useTopbar and topbar.Width<174 and "DMG" or "DAMAGE"', '"DAMAGE"', 'Tight topbar badge overflowed with mixed feedback'),
            (damage_layout, 'topbar.Width<174','topbar.Width<168','Topbar dropped the abbreviation before wide digits fit'),
            (damage_layout, 'topbar.Width>=218','topbar.Width>=210','Topbar enlarged the badge before wide digits fit'),
            (hud, ' or unit~=academy.badgeUnit', '', 'Wider topbar did not restore full interruption text at a safe size'),
            (damage_layout, 'topbar.Width>=148', 'true', 'Cue adopted a topbar lane too narrow for its label'),
            (event, 'if hitFeedback:Accept(id,aura,os.clock()) then', 'if (function()hitFeedback:Accept(id,aura,os.clock());return true end)() then', 'Duplicate/backward total replayed'),
            (event, 'attack and attack.acknowledged and attack.sequence==id', 'attack and attack.sequence==id', 'Ineligible hit decorated new rig: no acknowledgement'),
            (event, 'and attack.sequence==id', '', 'Ineligible hit decorated new rig: local sequence mismatch'),
            (event, 'and attack.sequence==id and p:GetAttribute("SustainedActive")==true',
             'and attack.sequence==id', 'Ineligible hit decorated new rig: inactive server'),
            (event, 'and p:GetAttribute("SustainedSequence")==id', '', 'Ineligible hit decorated new rig: server sequence mismatch'),
            (event, 'now<entry.expires', 'true', 'Ineligible hit decorated new rig: expired entry'),
            (event, 'and windowFocused and not beamBlocked()', '', 'Blocked hit created contact'),
            (event, 'playGameplayCue("Hit");', '', 'Accepted hit lost retained sound/HUD'),
            (event, ' and id==p:GetAttribute("SustainedSequence")', '', 'Stale sequence showed cover'),
            (event, 'aura==hitFeedback.total', 'false', 'Fresh cover did not replace the hit tick'),
            (event, '(kind=="SustainedCover" or kind=="SustainedEvaded") and aura', 'kind=="SustainedCover" and aura', 'Dodge did not replace the hit tick'),
            (hud, 'suffix=="SustainedEvaded"', 'false', 'Dodge did not replace the hit tick'),
            (hud, 'suffix=="SustainedCover"', 'false', 'Fresh cover did not replace the hit tick'),
            (event, '   if id==academy.attackCueSequence then academy.attackCueUntil=nil end', '', 'Cover hid confirmed damage'),
            (event, '"OPPONENT DODGED" or "BEAM HIT COVER"', '"BEAM HIT COVER" or "BEAM HIT COVER"', 'Fresh dodge after damage was discarded'),
            (event, '"NO HIT YET" or kind', '"BEAM HIT COVER" or kind', 'Open advisory missing or played a hit effect'),
            (event, 'if kind=="BeamDodged" or kind=="TrainingDodged" or kind=="BossDodged" then','if false then', 'Bearing replaced the mixed cue'),
            (damage_layout, 'if lane~=academy.damageLane or area~=academy.damageInset or origin~=academy.damageOrigin then','if true then','Steady mixed cover feedback repeated writes'),
            (hud, 'if confirmed~=academy.badgeTotal or suffix~=academy.badgeSuffix or unit~=academy.badgeUnit then','if true then','Steady mixed cover feedback repeated writes'),
            (damage_layout, 'or area~=academy.damageInset', '', 'Shifted inset left the badge in its old position'),
            (damage_layout, 'or origin~=academy.damageOrigin', '', 'Moved aim GUI left the badge offset stale'),
            (hud, 'conversationPanel.Visible and conversationView.close or modal.Visible and modal.Close',
             'modal.Visible and modal.Close', 'Dialogue concealed confirmed damage'),
            (hud, 'local activeClose=conversationPanel.Visible and conversationView.close or modal.Visible and modal.Close',
             'local activeClose=modal.Visible and modal.Close or conversationPanel.Visible and conversationView.close',
             'Dialogue concealed confirmed damage'),
            (hud, 'local showCloseHit=hit and windowFocused', 'local showCloseHit=false and windowFocused', 'Open menu concealed confirmed damage'),
            (hud, 'local showCloseHit=hit and windowFocused', 'local showCloseHit=(hit or dodged or covered) and windowFocused', 'Menu called an evade, cover, or unrelated hit damage'),
            (hud, 'alive and not GuiService.MenuIsOpen', 'alive', 'Hit cue escaped into the Roblox system menu'),
            (hud, 'hit and dodged and "HIT + DODGE"\n    or ', '', 'Bearing replaced the mixed cue'),
            (hud, 'hit and dodged and "HIT + DODGE"', 'hit and not academy.defenderHitText and dodged and "HIT + DODGE"',
             'Boss hit hid a later beam dodge'),
            (event, 'kind=="BossHit" and "BOSS HIT YOU" or ', '', 'Bearing replaced the boss cue'),
            (event, 'kind=="TrainingHit" and "TRAINER HIT" or nil', 'nil', 'Bearing replaced the trainer cue'),
            (event, 'kind~="BeamDodged" and "STRIKE DODGED" or nil', 'nil', 'Confirmed trainer dodge did not appear'),
            (event, 'or kind=="BossDodged" or kind=="BeamBodyBlocked"', 'or kind=="BeamBodyBlocked"', 'Confirmed boss dodge did not appear'),
            (event, 'hitUntil and hitUntil>now and hitUntil or expires','expires','A dodge-only tail outlived the mixed damage window'),
            (event, ' or kind=="BeamBodyBlocked" then', ' then', 'Body cover was not shown'),
            (event, 'if now>=math.max(academy.defenderHitUntil or 0,academy.defenderDodgeUntil or 0) then', 'if true then', 'Body cover outlived a higher-priority hit'),
            (hud, 'academy.defenderDodgeUntil=nil;academy.defenderCoverUntil=nil;academy.defenderHitBearing=nil end', 'academy.defenderDodgeUntil=nil;academy.defenderHitBearing=nil end', 'Body cover replayed after protection'),
            (hud, 'or academy.lowHealth==true','', 'Critical HP cue missing'),
            (hud, 'or covered and "BODY BLOCK" or "LOW HP"', 'or covered and not academy.lowHealth and "BODY BLOCK" or "LOW HP"', 'Critical cue masked cover'),
            (hud, 'local hit=now<(academy.defenderHitUntil or 0)', 'local hit=academy.defenderHitUntil~=nil', 'Threat bearing extended hit lifetime'),
            (event, 'character:FindFirstChildOfClass("Humanoid")==pos', 'true', 'Foreign humanoid injected a threat bearing'),
            (event, 'beamWidth,color,appearance,data.settings.reducedShake)\n  if identified==true then sustainedBeams:Track(id,', 'beamWidth,Config.Auras.Gold,appearance,data.settings.reducedShake)\n  if identified==true then sustainedBeams:Track(id,', 'Explicit Color3 lost its override'),
            (event, 'local look=id==p.UserId and academy.check', 'local look=academy.check', 'Trial look concealed another player’s tier'),
            (event, 'sustainedBeams:Track(id,sender,castCharacter)', '', 'Moving beam detached from current mouth'),
            (event, 'sustainedBeams:Track(key,sender,castCharacter)', '', 'Moving beam detached from current mouth'),
            (event, 'not ended and (not castCharacter or castCharacter~=sender.Character)', 'not ended and not castCharacter', 'Late update reattached to a replacement avatar'),
            (hud, 'if protectionRemaining>0 then academy.defenderHitUntil=nil;academy.defenderDodgeUntil=nil;academy.defenderCoverUntil=nil;academy.defenderHitBearing=nil end', '', 'Spawn protection retained a threat bearing'),
            (event, 'and id.Y==0', '', 'Invalid threat bearing was displayed or carried over'),
            (event, 'kind=="SustainedDamageTaken" and typeof(id)=="Vector3"', 'false and typeof(id)=="Vector3"', 'Confirmed rear hit lost its bearing'),
            (hud, 'local side=(look.X*bearing.Z-look.Z*bearing.X)/horizontal', 'local side=1', 'Camera turn did not resolve left bearing'),
            (hud, 'forward<.57 and math.abs(side)>.6', 'true', 'Front hit changed the ordinary hit label'),
            (hud, 'local bearing=hit and not dodged and academy.defenderHitBearing', 'local bearing=hit and academy.defenderHitBearing', 'Bearing replaced the mixed cue'),
            (teardown, 'academy.defenderHitBearing=nil;', '', 'Removing the defender carried a previous-life threat bearing'),
            (hud, 'aimGui.AbsoluteSize.Y<300', 'false', 'Short combat cue overlapped the Beams control'),
            (damage_layout, 'shortArea.Min.Y+36-origin.Y', 'shortArea.Min.Y+4-origin.Y', 'Short touch damage cue overlapped the target lane'),
            (hud, 'academy.shortObjective and not academy.routeRailFallback or aimGui.AbsoluteSize.Y<300', 'aimGui.AbsoluteSize.Y<300', 'Combat cue covered the compact objective row'),
            (hud, 'local showDamage=gameplayVisible and (confirmed~=nil or attackCue)', 'local showDamage=gameplayVisible and attackCue', 'Cover hid confirmed damage'),
            (render, 'windowFocused and not beamBlocked() and attack', 'attack', 'Blocked frame retained contact'),
            (render, 'attack and attack.acknowledged', 'attack', 'Current-state frame gate retained contact: lost acknowledgement'),
            (render, 'and p:GetAttribute("SustainedActive")==true', '', 'Current-state frame gate retained contact: inactive'),
            (render, 'and p:GetAttribute("SustainedSequence")==attack.sequence', '', 'Current-state frame gate retained contact: mismatch'),
            (render, 'entry.visual.contactSequence==attack.sequence', 'true', 'Current-state frame gate retained contact: contact owner mismatch'),
            (render, ',incoming,avatar,', ',false,avatar,', 'Incoming close beam kept full detail or lost base yellow'),
            (render, ',incoming,avatar,', ',incoming,nil,', 'Off-axis beam crossing the local avatar kept full detail'),
            (render, ',id==p.UserId or id==ownTestKey)', ',id==ownTestKey)', 'Own sustained cast lost its tier contour'),
            (render, ',id==p.UserId or id==ownTestKey)', ',id==p.UserId)', 'Own Test Beam lost its tier contour'),
            (render, 'local avatar=alive and root', 'local avatar=root', 'Off-axis avatar guard followed a defeated character'),
            (render, 'local incoming=type(id)=="number" and id~=p.UserId', 'local incoming=type(id)=="number"', 'Current accepted hit missing contact'),
            (render, 'local incoming=type(id)=="number" and id~=p.UserId', 'local incoming=id~=p.UserId or id=="test:"..p.UserId', 'Camera guard reduced the test beam'),
            (render, 'platformReducedMotion,crowded', 'false,crowded', 'OS quiet contact or beam missed quiet mode'),
            (render, 'academy.crowded or lowQuality or', 'academy.crowded or', 'Low quality did not preserve only local detail'),
            (render, 'crowded and id~=p.UserId and id~=ownTestKey', 'crowded', 'Crowded mode removed local detail or hit confirmation'),
            (render, 'crowded and id~=p.UserId and id~=ownTestKey', 'false', 'Crowded mode kept remote secondary geometry'),
        ]
        for fragment, old, new, expected in cases:
            assert fragment.count(old) == 1, old
            assert client.count(fragment) == 1
            run(client.replace(fragment, fragment.replace(old, new)), visual, expected)
        for old, new, expected in [
            ('sustainedBeams.new(createOwnedBeam,BeamVisuals.Update,BeamVisuals.Destroy,p.UserId,academy.beamViewerPosition,Config.VoiceCombat.InBeam)',
             'sustainedBeams.new(createOwnedBeam,BeamVisuals.Update,BeamVisuals.Destroy)',
             'Client did not prioritize its own beam at capacity'),
            (',p.UserId,academy.beamViewerPosition,Config.VoiceCombat.InBeam)', ',p.UserId)',
             'Incoming packet at capacity did not show the beam crossing the defender'),
            ('hitText.BackgroundTransparency=.08', 'hitText.BackgroundTransparency=1', 'Combat cue lost its contrast backing'),
            ('hitText.AutomaticSize=Enum.AutomaticSize.X', 'hitText.AutomaticSize=nil', 'Combat cue must fit its text'),
            ('UDim2.new(.5,0,.5,-82),16,gold)', 'UDim2.new(.5,0,.5,-48),16,gold)', 'Combat cue dropped into the training nameplate lane'),
        ]:
            assert client.count(old) == 1, old
            run(client.replace(old, new), visual, expected)
        for old, new, expected in [
            ('if not near and distance<=Style.DrawDistance then', 'if false then', 'Converging far beam missed the crowd count'),
            ('math.clamp(offset:Dot(rig.direction),0,rig.length)\n    near=', 'math.max(0,offset:Dot(rig.direction))\n    near=', 'Ray extension beyond the endpoint counted as nearby'),
            ('math.clamp(offset:Dot(rig.direction),0,rig.length)\n local separation=', 'math.max(0,offset:Dot(rig.direction))\n local separation=', 'Camera guard reduced a beam beyond its endpoint'),
            ('local margin=rig.proximityQuiet and .75 or 0', 'local margin=0', 'Incoming beam flickered at the camera guard edge'),
            ('nearRenderedSegment(rig,avatar,avatarRadius+margin)', 'nearRenderedSegment(rig,avatar,avatarRadius)', 'Off-axis avatar guard flickered at the edge'),
            ('avatarRadius=math.max(avatarRadius,ribbonRadius)', 'avatarRadius=rig.width*.5+1', 'High-tier outer ribbon bypassed the defender guard'),
            ('if not near and distance<=Style.DrawDistance then', 'if not near then', 'Culled beam counted as nearby'),
        ]:
            assert visual.count(old) == 1, old
            run(client, visual.replace(old, new), expected)


if __name__ == '__main__':
    main()
