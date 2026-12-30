"""Actual aimed-player text helper with mocked replicated state; no raycast/UI evidence."""
from pathlib import Path
import subprocess
import sys
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
start=source.index('function academy.attackMovementStatus(')
end=source.index('local sprintButton=',start)
setup='''
local academy={TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules'),
 BossRules=require('../src/ReplicatedStorage/Shared/BossRules')}
local p={GetAttribute=function(self,key)return self[key] end}
local Progression=require('../src/ReplicatedStorage/Shared/Progression')
local vectorMeta={__sub=function(a,b)return {Magnitude=vector.magnitude(a.value-b.value)}end}
local function position(x,y,z)return setmetatable({value=vector.create(x,y,z)},vectorMeta)end
local function typeof(v)return type(v)=='table' and getmetatable(v)==vectorMeta and 'Vector3' or type(v)end
'''
checks='''
local attrs={ScreamLevel=100};local target={DisplayName='Test Player',GetAttribute=function(_,key)return attrs[key] end}
local h={Health=72.5,MaxHealth=135};local checks=0
local function check(v,msg)assert(v,msg);checks+=1 end
local text,ready=playerTargetInfo(target,h,true,true,false,10)
check(ready and text=='Test Player · LV 100\\nARENA OPPONENT','Opponent name/level/status text incorrect')
local hold={holdSelected=true,voiceMastery=true}
academy.partyWorld=true
for _,who in {p,attrs} do
 for key,value in {PartySize=2,PartyExitLock=true} do
  who[key]=value
  text,ready=playerTargetInfo(target,h,true,true,false,10)
  check(not ready and text=='Test Player · LV 100\\nPvE ONLY','Party actor appeared attackable')
  text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,hold,true)
  check(not ready and text:find("PvE ONLY"),"Mastery accepted party PvP")
  who[key]=nil
 end
end
academy.partyWorld=false
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,'FINISH DODGE')
check(not ready and text=='Test Player · LV 100\\nFINISH DODGE','PvP target looked attackable during the local dodge')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,'KNOCKDOWN')
check(not ready and text=='Test Player · LV 100\\nRECOVERING FROM KNOCKDOWN','PvP target looked attackable during local knockdown')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,true,'FINISH DODGE')
check(not ready and text=='Test Player · LV 100\\nYOUR SPAWN SHIELD','Local movement hid the spawn shield')
text,ready=playerTargetInfo(target,h,true,false,false,10,false,false,false,'FINISH DODGE')
check(not ready and text=='Test Player · LV 100\\nTARGET OUTSIDE PvP','Local movement hid the target zone boundary')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,true)
check(not ready and text=='Test Player · LV 100\\nYOUR SPAWN SHIELD','Own spawn shield left the opponent looking attackable')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false)
check(ready and text=='Test Player · LV 100\\nARENA OPPONENT','Opponent stayed unavailable after own shield expired')
text,ready=playerTargetInfo(target,h,false,true,false,10,false,false,true)
check(not ready and text=='Test Player · LV 100\\nYOU ARE OUTSIDE PvP','Own shield hid the local zone restriction')
text,ready=playerTargetInfo(target,h,true,false,false,10,false,false,true)
check(not ready and text=='Test Player · LV 100\\nTARGET OUTSIDE PvP','Own shield hid the target zone restriction')
attrs.ProtectionEnds=12
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,true)
check(not ready and text=='Test Player · LV 100\\nYOUR SPAWN SHIELD','Both shielded players gave the wrong next action')
attrs.ProtectionEnds=nil
text,ready=playerTargetInfo(target,h,false,false,false,10)
check(not ready and string.find(text,'BOTH OUTSIDE PvP',1,true),'Safe opponent labeled attackable')
text,ready=playerTargetInfo(target,h,true,false,false,10)
check(not ready and text=='Test Player · LV 100\\nTARGET OUTSIDE PvP','Target endpoint did not explain the PvP restriction')
attrs.ProtectionEnds=12
text,ready=playerTargetInfo(target,h,false,true,true,10,true,true)
check(not ready and text=='Test Player · LV 100\\nYOU ARE OUTSIDE PvP','Local endpoint restriction lost priority')
attrs.ProtectionEnds=12;text,ready=playerTargetInfo(target,h,true,true,false,10)
check(not ready and string.find(text,'PROTECTED · 2.0s',1,true),'Protection not displayed')
attrs.DodgeEnds=11;text,ready=playerTargetInfo(target,h,true,true,false,10)
check(not ready and string.find(text,'PROTECTED',1,true),'Roll hid protection')
attrs.ProtectionEnds=10;text,ready=playerTargetInfo(target,h,true,true,false,10)
check(not ready and string.find(text,'DODGING',1,true),'Roll not displayed at protection expiry')
attrs.DodgeEnds=12;text,ready=playerTargetInfo(target,h,true,true,false,11)
check(not ready and string.find(text,'DODGING',1,true),'Second dodge looked attackable')

attrs.DodgeEnds=10;text,ready=playerTargetInfo(target,h,true,true,true,10)
check(not ready and string.find(text,'OUT OF MAX RANGE',1,true),'Distant target labeled reachable')
text,ready=playerTargetInfo(target,h,true,true,false,10)
check(ready,'Expired protection/roll retained stale status')
attrs.ScreamLevel=nil;text=playerTargetInfo(target,h,true,true,false,10)
check(not string.find(text,'LV',1,true),'Unreplicated level was fabricated')
text,ready=playerTargetInfo(target,h,true,true,false,10,true)
check(not ready and string.find(text,'BEYOND CURRENT RANGE',1,true),'Low-power range displayed as reachable')
text,ready=playerTargetInfo(target,h,true,true,true,10,true)
check(not ready and string.find(text,'OUT OF MAX RANGE',1,true),'Current range hid absolute cap')
text,ready=playerTargetInfo(target,h,true,true,false,10,false)
check(ready and string.find(text,'ARENA OPPONENT',1,true),'In-range target stayed unavailable')
local beams={armed=false,gate={needsQuiet=false}}
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,false,20)
check(not ready and text:find('TURN ON BEAMS',1,true),'Disarmed PvP readout left an opponent highlighted')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,true,false,false,20)
check(not ready and text:find('CHECK BEAMS',1,true),'Unavailable voice did not explain the PvP block')
beams.armed=true
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,true,false,20)
check(not ready and text:find('BEAM COOLDOWN',1,true),'PvP cooldown left an opponent highlighted')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,false,20)
check(ready and text:find('ARENA OPPONENT',1,true),'Armed PvP readout stayed blocked')
beams.gate.needsQuiet=true
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,false,20)
check(not ready and text:find('GO QUIET',1,true),'PvP quiet reset left an opponent highlighted')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,true,false,20)
check(not ready and text:find('BEAM COOLDOWN',1,true),'Quiet reset displaced the PvP cooldown')
beams.gate.needsQuiet=false
beams.unconfirmedUntil=21
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,false,20)
check(not ready and text:find('GO QUIET',1,true),'PvP failed acknowledgement left an opponent highlighted')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,false,21)
check(ready and text:find('ARENA OPPONENT',1,true),'Expired retry delay still blocked the opponent')
beams.gate.needsQuiet=true
beams.attack={acknowledged=true}
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,true,20)
check(ready and text:find('ARENA OPPONENT',1,true),'Active beam showed a misleading quiet reset')
beams.attack=nil
text,ready=playerTargetInfo(target,h,true,true,false,10,false,true,false,nil,beams,true,true,false,20)
check(not ready and text:find('BEHIND COVER',1,true),'PvP readiness displaced cover')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,true,nil,beams,true,true,false,20)
check(not ready and text:find('YOUR SPAWN SHIELD',1,true),'PvP readiness displaced the spawn shield')
text,ready=playerTargetInfo(target,h,true,false,false,10,false,false,false,nil,beams,true,true,false,20)
check(not ready and text:find('TARGET OUTSIDE PvP',1,true),'PvP readiness displaced the arena boundary')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,false,true,20,true)
check(not ready and text:find('AIM AT CENTER',1,true),'Off-axis opponent still looked attackable')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,true,false,nil,beams,false,false,true,20,true)
check(not ready and text:find('BEHIND COVER',1,true),'Off-axis aim masked cover')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,true,false,20,true)
check(not ready and text:find('BEAM COOLDOWN',1,true),'Off-axis aim masked cooldown')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,beams,false,true,false,20,false,true)
check(not ready and text:find('BEAM INTERRUPTED',1,true),'Timed-out beam looked like an ordinary cooldown on the PvP card')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,true,false,nil,beams,false,true,false,20,false,true)
check(not ready and text:find('BEHIND COVER',1,true),'Beam interruption hid cover')
hold.voiceMastery=false
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,hold,true)
check(not ready and text:find("VOICE ONLY IN PvP"),"Free Hold advertised PvP")
hold.voiceMastery=true
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,hold,true)
check(ready and text:find("ARENA OPPONENT"),"Mastery still needs a microphone")
hold.holdRestriction="Wait for round"
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false,false,nil,hold,true)
check(not ready and text:find("Wait for round"),"Hold advertised an early duel attack")
hold.holdRestriction=nil
h.Health=0;text,ready=playerTargetInfo(target,h,true,true,false,10)
check(text==nil and not ready,'Dead target retained health readout')
local residentActive=true;local trainingHome,trainingTier
local resident={Name='Fallback',GetAttribute=function(_,key)if key=='ResidentActive' then return residentActive end;if key=='TrainingHome' then return trainingHome end;if key=='TrainingTier' then return trainingTier end;return key=='DisplayName' and 'Gardener' or nil end}
h.Health=40;h.MaxHealth=60
text,ready=residentTargetInfo(resident,h,false,false)
check(ready and text=='Gardener\\nCITY RESIDENT','Ordinary resident presented as a training fighter')
text,ready=residentTargetInfo(resident,h,true,true)
check(not ready and string.find(text,'OUT OF MAX RANGE',1,true),'Resident maximum range ignored')
text,ready=residentTargetInfo(resident,h,false,true)
check(not ready and string.find(text,'BEYOND CURRENT RANGE',1,true),'Resident current range ignored')
trainingTier='rookie'
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,nil,false,false,false,20,false,true)
check(not ready and text:find('AIM AT CENTER',1,true),'Trainer outside the beam still looked attackable')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(ready and string.find(text,'TRAINING FIGHTER',1,true),'Training tier did not identify a fighter')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),true)
check(not ready and text=='Gardener\\nYOUR SPAWN SHIELD','Own spawn shield left the fighter looking attackable')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false)
check(ready and text=='Gardener\\nTRAINING FIGHTER','Fighter stayed unavailable after shield expiry')

local disarmed={armed=false}
local armed={armed=true,gate={needsQuiet=false}}
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,disarmed,true)
check(not ready and text=='Gardener\\nCHECK BEAMS','Unavailable mic left an in-range fighter ready')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,disarmed,false)
check(not ready and text=='Gardener\\nTURN ON BEAMS','Disarmed beam left an in-range fighter ready')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(ready and text=='Gardener\\nTRAINING FIGHTER','Armed fighter lost its ready cue')
armed.gate.needsQuiet=true
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,true,false,20)
check(not ready and text:find('BEAM COOLDOWN',1,true),'Cooling beam left Rookie highlighted')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(not ready and text:find('GO QUIET',1,true),'Quiet reset left Rookie highlighted')
text,ready=residentTargetInfo(resident,h,false,false,true,position(10,5,-8),false,1,armed,false,false,false,20)
check(not ready and text:find('BEHIND COVER',1,true),'Quiet reset displaced training cover')
armed.attack={acknowledged=true}
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,true,20)
check(ready and text:find('TRAINING FIGHTER',1,true),'Active beam lost its ready fighter cue')
armed.attack=nil
armed.gate.needsQuiet=false
armed.unconfirmedUntil=21
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(not ready and text:find('GO QUIET',1,true),'Unconfirmed start left Rookie highlighted')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,21)
check(ready and text:find('TRAINING FIGHTER',1,true),'Expired retry delay still blocked Rookie')

text,ready=residentTargetInfo(resident,h,false,false,true,position(10,5,-8),false,1,disarmed,true)
check(not ready and text=='Gardener\\nBEHIND COVER','Voice cue hid the cover restriction')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),true,1,disarmed,true)
check(not ready and text=='Gardener\\nYOUR SPAWN SHIELD','Voice cue hid the spawn shield')
trainingTier=nil
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,disarmed,true)
check(ready and text=='Gardener\\nCITY RESIDENT','Voice cue leaked to an ordinary resident')
text,ready=residentTargetInfo(resident,h,false,false,false,nil,false,1,hold,true,false)
check(ready and text:find("CITY RESIDENT"),"Mastery could not target a resident")
text,ready=residentTargetInfo(resident,h,false,false,false,nil,false,1,hold,true,true)
check(not ready and text:find("BEAM COOLDOWN"),"Mastery ignored cooldown")
hold.voiceMastery=false
text,ready=residentTargetInfo(resident,h,false,false,false,nil,false,1,hold,true,false)
check(not ready and text:find("PRACTICE ON TRAINERS"),"Free Hold advertised a resident")
trainingTier='rookie'
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,44)
check(ready and text=='Gardener\\nTRAINING FIGHTER','Last level in the Rookie challenge band was excluded')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,45)
check(ready and text=='Gardener\\nNO CHALLENGE CREDIT','Outleveled Rookie looked like a qualifying fight')
text,ready=residentTargetInfo(resident,h,false,false,true,position(10,5,-8),false,45)
check(not ready and text=='Gardener\\nBEHIND COVER','Challenge guidance displaced a combat restriction')
trainingTier='brawler'
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,45)
check(ready and text=='Gardener\\nTRAINING FIGHTER','Same-level Brawler appeared to be ineligible')
trainingTier='rookie'

trainingHome=position(10,5,-8)
text,ready=residentTargetInfo(resident,h,false,false,false,position(42.01,5,-8))
check(not ready and string.find(text,'MOVE TOWARD PAD CENTER',1,true),'Outside the sparring pad looked attackable')
text,ready=residentTargetInfo(resident,h,false,false,false,position(42,5,-8))
check(ready and string.find(text,'TRAINING FIGHTER',1,true),'Exact sparring radius did not match server')
text,ready=residentTargetInfo(resident,h,false,false,false,position(42,6,-8))
check(not ready and string.find(text,'MOVE TOWARD PAD CENTER',1,true),'Training pad check ignored height')
text,ready=residentTargetInfo(resident,h,false,false,true,position(10,5,-8))
check(not ready and string.find(text,'BEHIND COVER',1,true),'Pad admission masked cover')
text,ready=residentTargetInfo(resident,h,false,false,false,position(42.01,5,-8),true)
check(not ready and text=='Gardener\\nMOVE TOWARD PAD CENTER','Own shield hid the sparring pad restriction')
sampleTrainingMovement(true,false,false)
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(not ready and text=='Gardener\\nFINISH DODGE','Rolling left the fighter looking attackable')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),true)
check(not ready and text=='Gardener\\nYOUR SPAWN SHIELD','Motion displaced the spawn shield')
text,ready=residentTargetInfo(resident,h,false,false,true,position(10,5,-8))
check(not ready and text=='Gardener\\nBEHIND COVER','Motion concealed cover')
sampleTrainingMovement(true,true,false)
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(not ready and text=='Gardener\\nKNOCKDOWN','Knockdown left the fighter looking attackable')
sampleTrainingMovement(false,false,true)
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(not ready and text=='Gardener\\nKNOCKDOWN','Platform stand left the fighter looking attackable')
trainingHome=nil;trainingTier=nil
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(ready and text=='Gardener\\nCITY RESIDENT','Motion changed ordinary resident guidance')
trainingTier='rookie';sampleTrainingMovement(false,false,false)
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8))
check(ready and text=='Gardener\\nTRAINING FIGHTER','Fighter stayed unavailable after motion cleared')
trainingTier=nil
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),true)
check(ready and text=='Gardener\\nCITY RESIDENT','Own shield changed ordinary resident guidance')
trainingTier='rookie'
armed.unconfirmedUntil=nil
academy.trainingWarning=true
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(not ready and text=='Gardener\\nMOVE OR DODGE','Incoming strike left the aimed fighter looking ready')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,true,false,20)
check(not ready and text=='Gardener\\nMOVE OR DODGE','Beam cooldown hid an incoming strike')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),true,1,armed,false,false,false,20)
check(not ready and text=='Gardener\\nYOUR SPAWN SHIELD','Incoming strike displaced spawn protection')
sampleTrainingMovement(true,false,false)
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(not ready and text=='Gardener\\nFINISH DODGE','Warning urged another dodge while rolling')
sampleTrainingMovement(false,false,false)
trainingTier=nil
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(ready and text=='Gardener\\nCITY RESIDENT','Warning changed the ordinary resident card')
trainingTier='rookie'
academy.trainingWarning=false
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,false,false,20)
check(ready and text=='Gardener\\nTRAINING FIGHTER','Leaving the strike did not restore the ready cue')
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,true,false,20,true)
check(not ready and text:find('BEAM INTERRUPTED',1,true),'Timed-out beam looked like an ordinary cooldown on the training card')
academy.trainingWarning=true
text,ready=residentTargetInfo(resident,h,false,false,false,position(10,5,-8),false,1,armed,false,true,false,20,true)
check(not ready and text:find('MOVE OR DODGE',1,true),'Beam interruption hid the ongoing training strike')
academy.trainingWarning=false
trainingTier=nil
residentActive=false;text,ready=residentTargetInfo(resident,h,false,false)
check(text==nil and not ready,'Recovering resident with live Humanoid retained readout')
residentActive=true
h.Health=0;text,ready=residentTargetInfo(resident,h,false,false)
check(text==nil and not ready,'Dead resident retained readout')
text,ready=residentTargetInfo(resident,nil,false,false)
check(text==nil and not ready,'Missing resident humanoid retained readout')
h.Health=40
text,ready=residentTargetInfo(resident,h,false,false,true)
check(not ready and string.find(text,'BEHIND COVER',1,true),'Covered resident labeled available')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,true)
check(not ready and string.find(text,'BEHIND COVER',1,true),'Covered player labeled available')
text,ready=playerTargetInfo(target,h,false,false,false,10,false,true)
check(not ready and string.find(text,'BOTH OUTSIDE PvP',1,true),'Cover hid safe-zone restriction')
text,ready=playerTargetInfo(target,h,true,true,true,10,true,true)
check(not ready and string.find(text,'OUT OF MAX RANGE',1,true),'Cover hid maximum range')
text,ready=playerTargetInfo(target,h,true,true,false,10,false,false)
check(ready,'Cleared cover retained unavailable status')
text,ready=bossTargetInfo('Metronome',10,1,265,265,'Idle',true)
check(not ready and text=='Metronome · REWARDS LV 10+\\nSTEP INTO RING TO FIGHT','Reward level hid the ring restriction')
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,265,265,'Idle',true)
check(not ready and text=='Whispering Metronome · LV 10\\nSTEP INTO RING TO FIGHT','Outside boss ring looked attackable')
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,265,265,'Idle',false,'OUT OF MAX RANGE')
check(not ready and string.find(text,'OUT OF MAX RANGE',1,true),'Out-of-range boss looked attackable')
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,265,265,'Idle',false,'BEHIND COVER')
check(not ready and string.find(text,'BEHIND COVER',1,true),'Covered boss looked attackable')
text,ready=bossTargetInfo('Metronome',10,1,265,265,'Idle',false,'BEHIND COVER')
check(not ready and text=='Metronome · REWARDS LV 10+\\nBEHIND COVER','Reward level hid cover')
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,265,265,'Windup',false)
check(ready and text=='Whispering Metronome · LV 10\\nINCOMING ATTACK · DODGE · 265/265','Boss windup warning missing')
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,140,265,'Recovery',false)
check(ready and text=='Whispering Metronome · LV 10\\nOPENING · STRIKE NOW · 140/265','Boss recovery window cue missing')
local control={armed=false,gate={needsQuiet=true}}
local function opening(cooling,unavailable,active)
 return academy.bossOpeningStatus(cooling,control,unavailable,10,active)
end
check(opening(false,false)=='BEAMS OFF','Disarmed beam invites a strike')
check(opening(true,false)=='BEAM COOLDOWN','Cooldown lost priority')
check(opening(false,true)=='BEAM UNAVAILABLE','Unavailable beam invites a strike')
control.armed=true
check(opening(false,false)=='GO QUIET','Quiet gate invites a strike')
control.gate.needsQuiet=false
control.unconfirmedUntil=11
check(opening(false,false)=='GO QUIET','Failed acknowledgement invites a strike')
control.unconfirmedUntil=10
check(opening(false,false)=='STRIKE NOW','Ready beam lost its opening cue')
control.attack={acknowledged=false}
check(opening(false,false,false)=='STARTING BEAM','Starting beam invites a second strike')
control.attack.acknowledged=true
check(opening(false,false,true)=='KEEP AIMING','Active beam invites a second strike')
check(opening(true,false,true)=='BEAM COOLDOWN','Stale active packet masks cooldown')
check(opening(false,true,true)=='BEAM UNAVAILABLE','Active beam masks newly unavailable input')
control.attack=nil
check(opening(false,false,true)=='BEAM ENDING','Ending beam invites a second strike')
check(opening(false,false,false)=='STRIKE NOW','Ready beam did not recover after active packet cleared')
check(academy.bossOpeningStatus(false,nil,false,10)=='STRIKE NOW','Legacy beam lost its opening cue')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Recovery',false,nil,nil,'BEAMS OFF')
check(ready and text=='Typhon\\nOPENING · BEAMS OFF · 518/565','Recovery hides the off cue')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Recovery',false,nil,nil,academy.bossOpeningStatus(true,nil,false,10))
check(ready and text=='Typhon\\nOPENING · BEAM COOLDOWN · 518/565','Boss recovery invites a beam during cooldown')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Idle',false,nil,nil,nil,nil,'FINISH DODGE')
check(not ready and text=='Typhon\\nFINISH DODGE','Boss idle cue invited a beam mid-dodge')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Recovery',false,nil,nil,'BEAM COOLDOWN',nil,'KNOCKDOWN')
check(not ready and text=='Typhon\\nRECOVERING FROM KNOCKDOWN','Boss recovery hid the player knockdown')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,nil,nil,nil,'Clear both lines','FINISH DODGE')
check(not ready and text=='Typhon\\nCLEAR BOTH LINES · 518/565','Rolling hid the committed warning or looked attackable')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,'BEHIND COVER',nil,nil,nil,'FINISH DODGE')
check(not ready and text=='Typhon\\nINCOMING ATTACK · 518/565','Rolling hid the backup incoming warning or suggested another dodge')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,nil,nil,nil,nil,'KNOCKDOWN')
check(not ready and text=='Typhon\\nINCOMING ATTACK · 518/565','Knockdown fallback invited an unavailable dodge')
local idleBoss={GetAttribute=function(_,key)return ({BossState='Idle',BossHealth=518,BossMaxHealth=565})[key] end}
sampleTrainingMovement(true,false,false)
check(aimedTyphon(idleBoss,10)=='Typhon\\nFINISH DODGE','Aimed boss did not receive the movement restriction')
sampleTrainingMovement(false,false,true)
check(aimedTyphon(idleBoss,10)=='Typhon\\nRECOVERING FROM KNOCKDOWN','PlatformStand was missing from the aimed boss readout')
sampleTrainingMovement(false,false,false)
check(aimedTyphon(idleBoss,10)=='Typhon\\nBOSS · HIT TO FIGHT · 518/565','Boss stayed unavailable after movement recovered')
local bossControl={armed=false,gate={}}
check(aimedTyphon(idleBoss,10,false,bossControl,false,0)=='Typhon\\nCHECK BEAMS · 518/565','Unavailable voice offered a boss attack')
check(aimedTyphon(idleBoss,10,false,bossControl,true,0)=='Typhon\\nTURN ON BEAMS · 518/565','Disarmed voice offered a boss attack')
bossControl.armed=true
check(aimedTyphon(idleBoss,10,false,bossControl,true,0)=='Typhon\\nAIM & SPEAK · 518/565','Ready voice lost its boss action')
check(aimedTyphon(idleBoss,10,false,bossControl,true,2)=='Typhon\\nBEAM COOLDOWN · 518/565','Idle boss hid beam cooldown')
bossControl.gate.needsQuiet=true
check(aimedTyphon(idleBoss,10,false,bossControl,true,0)=='Typhon\\nGO QUIET · 518/565','Idle boss ignored quiet gate')
check(aimedTyphon(idleBoss,10,false,bossControl,true,0,true)=='Typhon\\nCHECK BEAMS · 518/565','Muted voice offered a boss attack')
check(aimedTyphon(idleBoss,10,false,bossControl,true,0,false,'BEHIND COVER')=='Typhon\\nBEHIND COVER','Voice cue concealed boss cover')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'ImpactConfirmed',false,'BEHIND COVER')
check(not ready and text=='Typhon\\nBEHIND COVER','Pending impact timestamp concealed cover')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Recovery',false,'BEHIND COVER',nil,'BEAM COOLDOWN')
check(not ready and text=='Typhon\\nBEHIND COVER','Cooldown hides boss cover')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,nil,nil,'BEAM COOLDOWN')
check(ready and text:find('INCOMING ATTACK',1,true),'Cooldown hides incoming boss attack')
text,ready=bossTargetInfo('Ignis',50,50,300,350,'Windup',false,'BEYOND CURRENT RANGE',nil,nil,'Step between lanes')
check(not ready and text:find('STEP BETWEEN LANES',1,true),'Beam range hid the committed escape cue')
text,ready=bossTargetInfo('Ignis',50,50,300,350,'Windup',false,'LINE UP THE BEAM',nil,nil,'Stay in the clear')
check(not ready and text:find('STAY IN THE CLEAR',1,true),'Beam alignment hid the clear-position cue')
text,ready=bossTargetInfo('Ignis',50,50,300,350,'Windup',false,'BEYOND CURRENT RANGE',nil,nil,nil,nil,' · MOVE CLEAR')
check(not ready and text:find('INCOMING ATTACK · MOVE CLEAR',1,true),'Beam range hid the fallback attack warning')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,'BEHIND COVER')
check(not ready and text:find('INCOMING ATTACK · DODGE',1,true),'Beam cover hid the fallback attack warning')
text,ready=bossTargetInfo('Typhon',40,40,518,565,'UntargetedWindup',false,'BEHIND COVER')
check(not ready and text:find('BEHIND COVER',1,true),'Bystander lost cover guidance')
text,ready=bossTargetInfo('Ignis',50,50,300,350,'Windup',false,'BEYOND CURRENT RANGE','YOUR SPAWN SHIELD',nil,'Step between lanes')
check(not ready and text:find('YOUR SPAWN SHIELD',1,true),'Committed cue masked the active spawn shield')
do
 local attrs={BossAttackSerial=5,BossAttackAt=12,BossState='Windup',BossStateAt=10,BossHealth=518,BossMaxHealth=565}
 local warningAttrs={BossAttackSerial=5,BossAttackHint="Clear both lines",BossMarkerCount=2}
 local children={{},{}}
 local warning={GetAttribute=function(_,key)return warningAttrs[key]end,GetChildren=function()return children end}
 local boss={GetAttribute=function(_,key)return attrs[key]end,FindFirstChild=function()return warning end}
 local hint=academy.committedBossHint(boss,10)
 check(hint=="Clear both lines",'Committed warning lost its exact movement instruction')
 text,ready=bossTargetInfo('Typhon',40,40,518,565,'Windup',false,nil,nil,nil,hint)
 check(ready and text=='Typhon\\nCLEAR BOTH LINES · 518/565','Boss card lost committed movement instruction')
 local marker={Name='Hazard',Shape={Name='Block'},Size={X=4,Z=10},
  IsA=function(_,kind)return kind=='Part' end,CFrame={PointToObjectSpace=function(_,where)return where end}}
 children={marker,marker}
 local clear=academy.committedBossHint(boss,10,{X=4,Y=3,Z=0})
 check(clear=='Stay in the clear','Aim card ignored the clear warning position')
 check(academy.committedBossHint(boss,10,{X=2.5,Y=3,Z=0})==hint,'Aim card dropped the edge warning')
 warningAttrs.BossAttackSerial=4
 check(not academy.committedBossHint(boss,10),'Stale warning supplied a direction')
 warningAttrs.BossAttackSerial=5
 check(academy.committedBossHint(boss,12.1)=="Clear both lines",'Live windup lost its aimed cue before impact')
 check(not academy.committedBossHint(boss,12.25),'Expired warning supplied a direction')
 local openingControl={armed=true,gate={}}
 local exact=aimedTyphon(boss,12.249,false,openingControl,true)
 check(exact:find('CLEAR BOTH LINES',1,true),'Boss aim discarded a live grace-window warning')
 for _,now in ipairs({12.25,13,30}) do
  for _,bystander in ipairs({false,true}) do
   local expired=aimedTyphon(boss,now,bystander,openingControl,true)
   check(expired=='Typhon\\nWATCH THE BOSS · 518/565','Expired unconfirmed windup retained an attack cue')
  end
 end
 check(aimedTyphon(boss,13,false,openingControl,true,0,false,'BEHIND COVER')=='Typhon\\nBEHIND COVER',
  'Expired unconfirmed windup hid the current beam restriction')
 attrs.BossAttackImpactSerial=5;attrs.BossAttackImpactAt=12.32
 check(aimedTyphon(boss,12.33):find('OPENING',1,true),'Late confirmed impact lost its real recovery cue')
 attrs.BossAttackImpactSerial=nil;attrs.BossAttackImpactAt=nil
 attrs.BossAttackImpactSerial=5
 check(not academy.committedBossHint(boss,10),'Impacted warning supplied a direction')
 local result=aimedTyphon(boss,12.05)
 check(result:find('IMPACT CONFIRMED',1,true),'Confirmed impact still told the player to dodge')
 attrs.BossAttackImpactAt=12.05
 check(aimedTyphon(boss,12.06):find('OPENING · BEAM COOLDOWN',1,true),'Fresh impact did not show the actionable opening')
 for _,now in ipairs({12.31,12.80,14.50}) do
  local delayed=aimedTyphon(boss,now)
  check(not delayed:find('INCOMING ATTACK',1,true) and not delayed:find('OPENING',1,true),
   'Confirmed strike revived after its impact window')
 end
 attrs.BossStateAt=14.9
 check(aimedTyphon(boss,14.95):find('INCOMING ATTACK',1,true),'Old impact concealed a newer phase before its deadline')
 attrs.BossStateAt=15
 check(aimedTyphon(boss,12.08):find('INCOMING ATTACK',1,true),'Old impact concealed a newer windup')
 attrs.BossAttackAt=17
 check(aimedTyphon(boss,15):find('INCOMING ATTACK',1,true),'New windup timing inherited an old impact')
 attrs.BossStateAt=10
 check(aimedTyphon(boss,15):find('INCOMING ATTACK',1,true),'Future deadline inherited an old impact')
 check(aimedTyphon(boss,17):find('IMPACT CONFIRMED',1,true),'Stale impact timestamp claimed a new recovery')
 attrs.BossAttackImpactAt=16.9
 check(aimedTyphon(boss,17):find('IMPACT CONFIRMED',1,true),'Pre-deadline impact claimed a new recovery')
 attrs.BossAttackSerial=6;attrs.BossAttackAt=12
 check(aimedTyphon(boss,12.05):find('INCOMING ATTACK',1,true),'Nonmatching impact concealed the current windup')
 local bystander=aimedTyphon(boss,12.05,true)
 check(bystander:find('BOSS ATTACK IN PROGRESS',1,true) and not bystander:find('DODGE',1,true),'Bystander aim card gave a personal dodge order')
 attrs.BossAttackSerial=5
 attrs.BossAttackImpactSerial=nil;table.remove(children)
 check(not academy.committedBossHint(boss,10),'Incomplete warning supplied a direction')
 check(aimedTyphon(boss,10,false,nil,nil,0,nil,nil,3.0)=='Typhon\\nINCOMING ATTACK · MOVE CLEAR · 518/565','Cooling dodge was still suggested by the boss card')
 check(aimedTyphon(boss,10,false,nil,nil,0,nil,nil,0,'LAND FIRST')=='Typhon\\nINCOMING ATTACK · MOVE CLEAR · 518/565','Airborne dodge was still suggested by the boss card')
 check(aimedTyphon(boss,10,false,nil,nil,0,nil,nil,3.0,nil,true)=='Typhon\\nINCOMING ATTACK · 518/565','Immobile player was told to move clear')
 check(aimedTyphon(boss,10)=='Typhon\\nINCOMING ATTACK · DODGE · 518/565','Ready dodge lost its fallback cue')
 aimLayoutFixture.setInset({Width=260,Height=58,Min={X=195,Y=-58},Max={X=455,Y=0}})
 local shortText,shortReplaces=aimedTyphon(boss,10,false,nil,nil,0,nil,nil,3.0,nil,false,true)
 check(shortText=='Typhon 518/565'..string.char(10)..'MOVE CLEAR' and shortReplaces,
  'Short native label lost its upper HP or actionable instruction')
 aimLayoutFixture.setInset({Width=455,Height=276,Min={X=0,Y=-58},Max={X=455,Y=218}})
 shortText,shortReplaces=aimedTyphon(boss,10,false,nil,nil,0,nil,nil,3.0,nil,false,true)
 check(shortText=='Typhon · 518/565'..string.char(10)..'INCOMING ATTACK · MOVE CLEAR' and shortReplaces,
  'Shortest actual aim layout crowded its escape instruction or lost HP')
 aimLayoutFixture.setInset(nil)
 check(aimedTyphon(boss,10,true,nil,nil,0,nil,nil,3.0)=='Typhon\\nBOSS ATTACK IN PROGRESS · 518/565','Cooling bystander received personal guidance')
 table.insert(children,marker)
 check(aimedTyphon(boss,10,false,nil,nil,0,nil,nil,3.0)=='Typhon\\nCLEAR BOTH LINES · 518/565','Cooling dodge hid the committed escape cue')
end
text,ready=bossTargetInfo('Whispering Metronome · LV 10',10,15,0,265,'Defeated',false)
check(text==nil and not ready,'Defeated boss retained readout')
text,ready=bossTargetInfo('Aurelia',20,20,350,350,'Windup',false,nil,'YOUR SPAWN SHIELD')
check(not ready and string.find(text,'YOUR SPAWN SHIELD',1,true),'Boss looked vulnerable during own spawn shield')
text,ready=bossTargetInfo('Aurelia',20,20,350,350,'Idle',false,'LINE UP THE BEAM')
check(not ready and string.find(text,'LINE UP THE BEAM',1,true),'Misaligned boss looked attackable')
local earlyText,earlyReady,earlyReplaces=bossTargetInfo('Conductor',95,1,1570,1570,'Idle',false)
check(earlyText=='Conductor · REWARDS LV 95+\\nBOSS · HIT TO FIGHT · 1570/1570' and earlyReady and earlyReplaces,
 'The starter beam lost boss HP, reward level or attack readiness')
local _,_,defeatReplaces=bossTargetInfo('Eclipse Conductor',95,80,0,1570,'Defeated',false)
check(not defeatReplaces,'Defeated card suppressed the overhead respawn timer')
local function patchable(level,phase,blocked,outside)
 local _,_,_,warningHP=bossTargetInfo("Eclipse Conductor",95,level,1500,1570,phase,outside,nil,blocked,nil,"Step off the circles")
 return warningHP
end
check(patchable(95,"Windup")== " · 1500/1570","Visible warning lost its sampled HP suffix")
check(patchable(1,"Windup")==" · 1500/1570","Early entrants lost the live boss dodge cue")
check(not patchable(95,"Windup","YOUR SPAWN SHIELD")
 and not patchable(95,"UntargetedWindup") and not patchable(95,"Windup",nil,true),
 "A higher priority boss status was eligible for a live cue patch")
local _,_,showsHealth=bossTargetInfo('Typhon',40,40,550,565,'Idle',false)
do
 local nl=string.char(10)
 local recovery,_,show=bossTargetInfo('Whispering Metronome · LV 10',10,10,264,265,'Recovery',false,
  nil,nil,'BEAM UNAVAILABLE',nil,nil,nil,false,true,'Metronome')
 check(recovery=='Metronome 264/265'..nl..'CHECK BEAMS' and show,'Short recovery lost HP or its beam instruction')
 local captain,_,_,suffix,name=bossTargetInfo('Seagull Siren Captain · LV 70',70,70,1100,1100,'Windup',false,
  nil,nil,nil,'Find the center gap',nil,nil,true,true,'Captain')
 check(captain=='Captain 1100/1100'..nl..'FIND CENTER GAP' and suffix=='' and name=='Captain 1100/1100',
  'Short Captain tell lost its gap instruction or upper HP')
 local conductor=bossTargetInfo('Eclipse Conductor · LV 95',95,95,1570,1570,'Windup',false,
  nil,nil,nil,'Step off the circles',nil,nil,true,true,'Conductor')
 check(conductor=='Conductor 1570/1570'..nl..'LEAVE THE CIRCLES','Short Conductor card lost its full health or movement instruction')
 local model={}
 academy.aimedBossWarning={model=model,serial=17,label=name,hpSuffix=suffix,short=true}
 academy.zoneBoss=model;academy.zoneBossSerial=17;academy.zoneBossCue='Step forward or back'
 academy.refreshVisibleBossCue()
 check(aimLayoutFixture.card.Text=='Captain 1100/1100'..nl..'FORWARD OR BACK',
  'Live short boss cue moved HP back underneath Core health')
 academy.aimedBossWarning=nil;academy.zoneBoss=nil;academy.zoneBossSerial=nil;academy.zoneBossCue=nil
end
check(showsHealth,'Focused boss health did not replace the overhead HP')
_,_,showsHealth=bossTargetInfo('Typhon',40,40,550,565,'Idle',false,'BEHIND COVER')
check(not showsHealth,'Cover cue suppressed the only boss HP display')
local _,_,rangeReplaces=bossTargetInfo('Eclipse Conductor',95,95,1400,1570,'Idle',false,'BEYOND CURRENT RANGE')
check(not rangeReplaces,'Range cue suppressed the only boss HP display')
_,_,showsHealth=bossTargetInfo('Typhon',40,40,550,565,'Windup',false,nil,nil,nil,'Leave the circle')
check(showsHealth,'Windup with HP did not replace the overhead HP')
local narrowText,narrowReady,narrowHealth=bossTargetInfo('Eclipse Conductor',95,95,1800,1800,'Windup',false,
 'BEYOND CURRENT RANGE',nil,nil,nil,nil,' · MOVE CLEAR',true)
check(not narrowReady and not narrowHealth and narrowText=='Eclipse Conductor\\nINCOMING ATTACK · MOVE CLEAR',
 'Tight fallback carried the health fraction or hid the warning')
do
 local aim=aimLayoutFixture
 local viewport={X=1179,Y=761}
 local topbar={Width=1016,Height=58,Min={X=136,Y=-58},Max={X=1152,Y=0}}
 aim.overlay.AbsoluteSize={X=1179,Y=819}
 aim.setInset(topbar)
 tabletDamageContext(true,true,true,viewport,true,{Position="arena"})
 academy.layoutAimCard(viewport,true,false,false,false,true)
 local cardRight=aim.card.Position.X.Offset+aim.card.Size.X.Offset
 local unit=academy.layoutDamageBadge(viewport,true,false)
 local damageCenter=aim.damage.Position.X.Offset
 check(unit=="DAMAGE" and aim.damage.Position.Y.Scale==0 and aim.damage.Position.Y.Offset==16
  and aim.damage.TextSize==16 and damageCenter-116>=cardRight+8 and damageCenter+116<=topbar.Max.X-8,
  'Tablet PvP damage did not clear opponent and target card')
 academy.layoutAimCard(viewport,true,false,false,false,false)
 academy.layoutDamageBadge(viewport,true,false)
 check(aim.damage.Position.X.Offset==damageCenter,'Losing the PvP target moved a running damage badge')
 tabletDamageContext(true,false,true,viewport,true,{Position="arena"})
 academy.layoutDamageBadge(viewport,true,false)
 check(aim.damage.Position.Y.Scale==.5,'Damage rail leaked into non-PvP feedback')
 tabletDamageContext(true,true,true,viewport,true,{Position="arena"})
 aim.setInset({Width=710,Height=58,Min={X=164,Y=-58},Max={X=874,Y=0}})
 academy.layoutDamageBadge(viewport,true,false)
 check(aim.damage.Position.Y.Scale==.5,'Narrow inset could not fit a tablet damage total beside target')
 aim.setInset(topbar)
 academy.layoutDamageBadge(viewport,true,true)
 check(aim.damage.Position.Y.Scale==0 and aim.damage.Position.Y.Offset==10,'Tablet PvP displaced the short top damage lane')
 academy.layoutDamageBadge(viewport,false,false)
 check(aim.damage.Position.Y.Scale==.5,'Tablet PvP rail leaked onto desktop')
 local small={X=959,Y=541}
 local smallInset={Width=775,Height=58,Min={X=100,Y=-58},Max={X=875,Y=0}}
 aim.setInset(smallInset)
 aim.overlay.AbsoluteSize={X=959,Y=599}
 academy.layoutAimCard(small,true,false,false,false,true)
 academy.layoutDamageBadge(small,true,false)
 local smallerCenter=aim.damage.Position.X.Offset
 check(aim.damage.TextSize==14 and smallerCenter-94>=aim.card.Position.X.Offset+310+8
  and smallerCenter+94<=smallInset.Max.X-8,'Tighter tablet rail could not fit damage beside target')
 for _,state in {{true,true,"apron"},{true,false,"arena"},{false,true,"arena"},{true,true,false}} do
  tabletDamageContext(state[1],true,true,small,state[2],state[3] and {Position=state[3]})
  academy.layoutDamageBadge(small,true,false)
  check(aim.damage.Position.Y.Scale==.5,'Tablet damage rail survived outside the active Hall floor')
 end
 local minimum={X=900,Y=541}
 aim.overlay.AbsoluteSize={X=900,Y=599}
 tabletDamageContext(true,true,true,minimum,true,{Position="arena"})
 for _,width in {736,718,717} do
  local left,right=164,164+width
  aim.setInset({Width=width,Height=58,Min={X=left,Y=-58},Max={X=right,Y=0}})
  academy.layoutAimCard(minimum,true,false,false,false,true)
  local unit=academy.layoutDamageBadge(minimum,true,false)
  local actual=aim.damage.Position
  if width>=718 then
   check(unit=="DAMAGE" and aim.damage.TextSize==14 and actual.Y.Scale==0
    and actual.X.Offset-94>=aim.card.Position.X.Offset+310+8 and actual.X.Offset+94<=right-8,
    '900-wide tablet lost the supported 188px damage rail')
  else
   check(actual.Y.Scale==.5,'Tablet damage rail accepted less than its 188px reserve')
  end
 end
 -- With CoreGui absent, the inset can describe the entire screen.
 local full={Width=1179,Height=819,Min={X=0,Y=0},Max={X=1179,Y=819}}
 aim.overlay.AbsolutePosition={X=0,Y=0}
 aim.overlay.AbsoluteSize={X=1179,Y=819}
 aim.setInset(full)
 tabletDamageContext(true,true,true,viewport,true,{Position="arena"})
 academy.layoutAimCard(viewport,true,false,false,false,true)
 local fullCard=aim.card.Position
 check(aim.card.Parent==aim.overlay and fullCard.Y.Offset==9 and fullCard.X.Offset==434.5,
  'Full-height inset vertically centered the PvP card over the opponent')
 academy.layoutDamageBadge(viewport,true,false)
 local badge=aim.damage.Position
 check(badge.Y.Offset==58 and badge.X.Offset==589.5 and aim.damage.TextSize==16,
  'Full-height inset failed to stack damage below the upper opponent card')
 local projectedHead={X=580,Y=388}
 check(fullCard.Y.Offset+40<projectedHead.Y and badge.Y.Offset+26<projectedHead.Y,
  'Full-height inset still overlaps the opponent head')
 check(badge.X.Offset+116<1051 and badge.X.Offset-116>256,
  'Upper tablet damage covers Test Tools or the profile and menu region')
 for _,height in {87,88} do
  aim.setInset({Width=1179,Height=height,Min={X=0,Y=0},Max={X=1179,Y=height}})
  academy.layoutDamageBadge(viewport,true,false)
  check(aim.damage.Position.Y.Offset==(height==88 and 58 or 16),
   'Tablet damage stacked before the second row fit')
 end
 aim.setInset({Width=1179,Height=719,Min={X=0,Y=100},Max={X=1179,Y=819}})
 academy.layoutAimCard(viewport,true,false,false,false,true)
 academy.layoutDamageBadge(viewport,true,false)
 check(aim.card.Parent~=aim.overlay and aim.damage.Position.Y.Scale==.5,
  'Unrelated inset below the top was treated as the tablet rail')
 local short={X=900,Y=500}
 aim.overlay.AbsoluteSize=short
 local noCore={Width=900,Height=500,Min={X=0,Y=0},Max={X=900,Y=500}}
 aim.setInset(noCore)
 Config.ResonanceLayout={}
 tabletDamageContext(true,true,true,short,true,{Position="arena"})
 local function refreshStatus()
  academy.layoutZone(short,true,aim.saveNotice,academy.shortTabletStatusRail(short,true))
 end
 refreshStatus()
 academy.layoutAimCard(short,true,false,false,false,true)
 academy.layoutDamageBadge(short,true,false)
 local save=aim.saveNotice.Position
 local combat=aim.damage.Position
 check(save.X.Scale==0 and save.X.Offset==16 and save.Y.Offset>=158+8,
  'Save warning still covers stacked tablet combat feedback')
 for _,testTools in {false,true} do
  local notice=aim.noticeLayout.Get(900,500,true,nil,testTools,false,{X=14,Y=64},{X=242,Y=94},0,256,academy.statusBadgeArea)
  check(notice.available and (notice.x>=combat.X.Offset+116 or notice.x+notice.width<=combat.X.Offset-116
   or notice.y>=combat.Y.Offset+26 or notice.y+notice.height<=combat.Y.Offset),
   'Queued notice still covers stacked tablet combat feedback')
 end
 aim.setInset({Width=736,Height=58,Min={X=164,Y=0},Max={X=900,Y=58}})
 refreshStatus()
 check(aim.saveNotice.Position.X.Scale==.5 and aim.saveNotice.Position.Y.Offset==40 and academy.statusBadgeArea==nil,
  'Ordinary short tablet lost its save warning placement')
 aim.setInset(noCore)
 refreshStatus()
 check(aim.saveNotice.Position.X.Offset==16,'Returning to the stacked tablet layout did not release the center')
 Config.ResonanceLayout=nil
 refreshStatus()
 check(aim.saveNotice.Position.X.Scale==.5 and academy.statusBadgeArea==nil,
  'Stacked Hall layout moved the Overworld save warning')
 aim.overlay.AbsolutePosition={X=0,Y=-58}
 academy.pvpDamageOnTablet=nil
 aim.overlay.AbsoluteSize={X=666,Y=374}
 aim.setInset(nil)
end
do
 local aim=aimLayoutFixture
 local phone={X=666,Y=316}
 aim.setInset({Width=502,Height=58,Min={X=164,Y=-58},Max={X=666,Y=0}})
 academy.layoutAimCard(phone,true)
 check(aim.card.Parent==aim.overlay and aim.card.Position[1]==260 and aim.card.Position[2]==9,
   'Phone target card stayed over combat HUD')
 aim.overlay.AbsoluteSize={X=666,Y=374}
 aim.setInset({Width=503,Height=58,Min={X=163,Y=-58},Max={X=666,Y=0}})
 academy.layoutAimCard(phone,true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==310 and aim.card.Size[2]==40
  and aim.card.Position[1]>=167 and aim.card.Position[1]+aim.card.Size[1]<=517,
  'Compact boss HP overlaps the native health strip')
 academy.gamepad=true
 academy.layoutAimCard(phone,true,false,true)
 check(aim.card.Position[1]==259.5 and aim.card.Size[1]==310,'Phone health reserve leaked into controller layout')
 academy.gamepad=false
 aim.setInset({Width=336,Height=58,Min={X=164,Y=-58},Max={X=500,Y=0}})
 academy.layoutAimCard(phone,true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==310 and aim.card.Position[1]==177,
  'Already shortened inset lost boss width to a duplicate health reserve')
 aim.overlay.AbsoluteSize={X=567,Y=318}
 local smallPhone={X=567,Y=260}
 aim.setInset({Width=403,Height=58,Min={X=164,Y=-58},Max={X=567,Y=0}})
 local fullReadout=bossTargetInfo('Aurelia, Dame of the Deadly Anthem · LV 20',20,20,539,540,
  'Recovery',false,nil,nil,'BEAM UNAVAILABLE',nil,nil,nil,false,true)
 aim.card.Text=fullReadout
 academy.layoutAimCard(smallPhone,true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==247 and aim.card.Size[2]==40
  and aim.card.Position[1]==168 and aim.card.Position[2]==9 and aim.card.TextScaled,
  'Compact native phone lost the full-height boss-readout lane')
 check(aim.card.Text=='Aurelia, Dame of the Deadly Anthem · LV 20'..string.char(10)..'OPENING · BEAM UNAVAILABLE · 539/540',
  'Compact boss-readout lane truncated its longest identity and status')
 aim.setInset({Width=255,Height=58,Min={X=164,Y=-58},Max={X=419,Y=0}})
 academy.layoutAimCard(smallPhone,true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==247 and aim.card.Position[1]==168,
  'Pre-shortened compact inset dropped a usable boss-readout lane')
 aim.setInset({Width=567,Height=318,Min={X=0,Y=-58},Max={X=567,Y=260}})
 academy.layoutAimCard(smallPhone,true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==310 and aim.card.Position[1]==128.5 and aim.card.Position[2]==9,
  'Full-height inset treated hidden CoreGui controls as a health strip')
 aim.setInset({Width=567,Height=208,Min={X=0,Y=52},Max={X=567,Y=260}})
 academy.layoutAimCard(smallPhone,true,false,true)
 check(aim.card.Parent==aim.hud and aim.card.Size[1]==310,'Late inset moved the boss card into a mid-screen rail')
 aim.overlay.AbsoluteSize={X=540,Y=374}
 aim.setInset({Width=376,Height=58,Min={X=164,Y=-58},Max={X=540,Y=0}})
 academy.layoutAimCard({X=540,Y=316},true,false,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]>=212 and aim.card.Size[2]==40
  and aim.card.TextScaled and aim.card.Position[1]>=168 and aim.card.Position[1]+aim.card.Size[1]<=392,
  'Narrow boss card lost its readable two-line safe-area slot')
 aim.overlay.AbsoluteSize={X=666,Y=374}
 aim.setInset({Width=502,Height=58,Min={X=164,Y=-58},Max={X=666,Y=0}})
 academy.layoutAimCard({X=666,Y=220},true,true)
 check(aim.card.Parent==aim.hud,'Target card stole the short viewport damage lane')
 academy.layoutAimCard({X=539,Y=316},true)
 check(aim.card.Parent==aim.hud and aim.card.Position[1]==.5,'Narrow damage lane was taken by target card')
 academy.layoutAimCard({X=374,Y=608},true)
 check(aim.card.Parent==aim.hud,'Portrait target card left the reticle lane')
 academy.layoutAimCard(phone,false)
 check(aim.card.Parent==aim.hud,'Desktop target card left the reticle lane')
 aim.compactHud.Position=UDim2.fromOffset(14,64)
 aim.compactHud.Size=UDim2.fromOffset(242,94)
 local compact={X=568,Y=242}
 aim.overlay.AbsoluteSize={X=568,Y=300}
 aim.setInset({Width=404,Height=58,Min={X=164,Y=-58},Max={X=568,Y=0}})
 aim.damage.Visible=true
 academy.layoutAimCard(compact,false,true,true)
 check(aim.card.Parent==aim.overlay and aim.card.Position.X.Offset==211 and aim.card.Position.Y.Offset==4,
  'Compact desktop boss card overlapped CompactHUD')
 check(aim.card.Size.X.Offset==310 and aim.card.Size.Y.Offset==30 and aim.card.TextSize==12 and not aim.card.TextScaled,
  'Compact boss card lost room for the full fixed-size warning')
 check(aim.damage.Position.X.Offset==366 and aim.damage.Position.Y.Offset==36 and aim.damage.Size.Y.Offset==18
  and aim.card.Position.Y.Offset+aim.card.Size.Y.Offset<aim.damage.Position.Y.Offset,
  'Compact desktop boss card overlapped confirmed damage')
 local shifted={X=650,Y=276}
 aim.overlay.AbsoluteSize={X=650,Y=334}
 aim.setInset({Width=486,Height=58,Min={X=164,Y=-58},Max={X=650,Y=0}})
 academy.layoutAimCard(shifted,false,false,true)
 check(aim.card.Position.X.Offset==252 and aim.damage.Visible and aim.damage.Position.X.Offset==407
  and aim.damage.Position.Y.Offset==36,'Visible damage did not follow the resized boss inset')
 academy.layoutAimCard(shifted,false,false,false)
 check(aim.card.Parent==aim.hud and aim.damage.Visible and aim.damage.Position.Y.Scale==.5
  and aim.damage.Position.Y.Offset==-82 and aim.damage.Size.Y.Offset==26,
  'Visible damage did not restore immediately when aiming away')
 academy.layoutAimCard(shifted,false,false,true)
 check(aim.damage.Visible and aim.damage.Position.Y.Offset==36 and aim.damage.Size.Y.Offset==18,
  'Visible damage did not return on reacquiring the boss')
 academy.setDesktopBossAimInset(nil,shifted,false,false)
 check(not academy.desktopBossAimInset and aim.damage.Visible and aim.damage.Position.Y.Offset==-82,
  'Visible damage retained the boss lane after clearing aim')
 academy.gamepad=true
 aim.overlay.AbsoluteSize={X=568,Y=300}
 aim.setInset({Width=404,Height=58,Min={X=164,Y=-58},Max={X=568,Y=0}})
 academy.layoutAimCard(compact,false,true,true)
 check(aim.card.Parent==aim.overlay and academy.desktopBossAimInset,'Controller on desktop lost the compact boss lane')
 academy.gamepad=false
 aim.overlay.AbsolutePosition={X=0,Y=0}
 academy.layoutAimCard(compact,false,true,true)
 check(aim.card.Parent==aim.hud and not academy.desktopBossAimInset,
  'Invalid inset origin placed the boss card off screen')
 aim.overlay.AbsoluteSize={X=568,Y=242}
 aim.setInset({Width=404,Height=0,Min={X=164,Y=0},Max={X=568,Y=0}})
 academy.layoutAimCard(compact,false,true,true)
 check(aim.card.Parent==aim.hud and aim.card.Position[1]==.5 and aim.card.Size.X.Offset==310
  and aim.card.Size.Y.Offset==40 and aim.damage.Position.Y.Offset==10,
  'Zero inset changed the existing compact desktop layout')
 aim.setInset({Width=404,Height=58,Min={X=164,Y=0},Max={X=568,Y=58}})
 academy.layoutAimCard(compact,false,true,true)
 check(aim.card.Parent==aim.overlay and aim.card.Position.Y.Offset==4 and aim.damage.Position.Y.Offset==36,
  'Valid zero-origin inset did not place both labels')
 aim.compactHud.Position=UDim2.new(0,14,1,-108)
 academy.layoutAimCard({X=1280,Y=720},false,false,true)
 check(aim.card.Parent==aim.hud and not academy.desktopBossAimInset and aim.damage.Visible
  and aim.damage.Position.Y.Offset==-82,'Widening left visible damage in the compact boss inset')
 aim.damage.Visible=false
 aim.overlay.AbsolutePosition={X=0,Y=-58}
 aim.setInset(nil)
 academy.layoutAimCard({X=959,Y=400},true)
 check(aim.card.Parent==aim.hud,'Wide target card left the reticle lane')
 for _,sample in ipairs({{2042,872,false,true},{1280,720,false,true},{1000,640,false,true},
  {999,720,false,false},{1280,639,false,false},{1000,600,false,false},{1280,720,true,false}}) do
  local w,h,touch,wide=table.unpack(sample)
  academy.layoutAimCard({X=w,Y=h},touch,false,true)
  local pos=aim.card.Position
  if wide then
   check(aim.card.Parent==aim.hud and pos[1]==0 and pos[2]==14 and pos[3]==1 and pos[4]==-156
    and aim.card.Size[2]==40,'Wide boss target card did not clear CompactHUD by eight pixels')
   local viewport={X=w,Y=h}
   academy.layoutZone(viewport,false,aim.saveNotice)
   local _,guideTop,_,guideHeight=academy.guideLayout(viewport,false,64)
   local note=aim.noticeLayout.Get(w,h,false,{available=true,width=160,height=172},true,false,
    {X=14,Y=h-108},{X=242,Y=94},guideTop+guideHeight,0,academy.statusBadgeArea)
   check(note.available and note.y+note.height+8<=pos[3]*h+pos[4],
    'Full-height desktop notice overlaps the relocated boss target card')
  else
   check(pos[1]==.5 and pos[2]==-155 and pos[3]==.5 and pos[4]==-56,
    'Wide boss placement leaked into touch or a short/narrow window')
  end
  academy.layoutAimCard({X=w,Y=h},touch,false,false)
  check(aim.card.Position[1]==.5 and aim.card.Position[4]==-56,'Ordinary target kept the wide boss placement')
 end
 aim.compactHud.Position={X={Scale=0,Offset=18},Y={Scale=1,Offset=-112}}
 academy.layoutAimCard({X=1280,Y=720},false,false,true)
 check(aim.card.Position[2]==18 and aim.card.Position[4]==-160,'Wide boss target card ignored the CompactHUD anchor')
 academy.layoutAimCard({X=1280,Y=720},false)
 check(aim.card.Position[1]==.5 and aim.card.Position[4]==-56,'Missing target category kept the wide boss placement')
 aim.setInset({Width=317,Height=58,Min={X=200,Y=-58},Max={X=517,Y=0}});academy.layoutAimCard(phone,true)
 check(aim.card.Parent==aim.hud,'Target card exceeded top-bar width')
 aim.setInset({Width=502,Height=47});academy.layoutAimCard(phone,true)
 check(aim.card.Parent==aim.hud,'Target card exceeded top-bar height')
 aim.setInset({Width=291,Height=58,Min={X=164,Y=-58},Max={X=455,Y=0}})
 academy.layoutAimCard({X=455,Y=218},true,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==283 and aim.card.Size[2]==30
   and aim.card.Position[1]==168 and aim.card.Position[2]==4 and aim.card.TextSize==12,
   'Short touch card covers the action buttons')
 aim.overlay.AbsoluteSize={X=515,Y=291}
 aim.setInset({Width=351,Height=58,Min={X=164,Y=-58},Max={X=515,Y=0}})
 local shortPhone={X=515,Y=233}
 academy.layoutAimCard(shortPhone,true,true,true)
 academy.layoutDamageBadge(shortPhone,true,true)
 check(aim.card.Parent==aim.overlay and aim.card.Size[1]==195 and aim.card.Size[2]==30
   and aim.card.Position[1]==168 and aim.card.Position[2]==4 and not aim.card.TextScaled and aim.card.TextSize==12,
   'Short boss card overlaps Core health or lost readable fixed-height type')
 check(aim.damage.Position.Y.Offset==36 and aim.damage.Size.Y.Offset==18,
   'Short boss card displaced the confirmed-damage row')
 aim.overlay.AbsoluteSize={X=455,Y=276}
 aim.setInset({Width=291,Height=58,Min={X=164,Y=-58},Max={X=455,Y=0}})
 academy.layoutAimCard({X=455,Y=218},true,true,true)
 check(aim.card.Size[1]==135 and aim.card.Size[2]==30 and aim.card.TextSize==11 and aim.card.TextWrapped==false,
   'Narrowest phone boss type wrapped or shrank unpredictably')
 aim.overlay.AbsoluteSize={X=448,Y=275}
 aim.setInset({Width=260,Height=58,Min={X=188,Y=-58},Max={X=448,Y=0}})
 academy.layoutAimCard({X=448,Y=217},true,true,true)
 check(aim.card.Size[1]==104 and aim.card.Position[1]==192 and aim.card.TextSize==10 and not aim.card.TextScaled,
   'Minimum native short inset lost its fixed two-line boss rail')
 aim.overlay.AbsoluteSize={X=455,Y=276}
 aim.setInset({Width=291,Height=58,Min={X=164,Y=-58},Max={X=455,Y=0}})
 check(academy.shortAimInset({X=455,Y=218},true,true)~=nil,'Short touch damage lane did not reserve its own slot')
 Config.ObjectDestruction=true
 academy.layoutAimCard({X=455,Y=218},true,true)
 check(aim.card.Parent==aim.hud,'Legacy three-line destructible card lost its full height')
 Config.ObjectDestruction=false
 aim.setInset({Width=291,Height=57,Min={X=164,Y=-57},Max={X=455,Y=0}})
 academy.layoutAimCard({X=455,Y=218},true,true)
 check(aim.card.Parent==aim.hud and aim.card.Size[1]==310 and aim.card.TextSize==14,'Short inset overflow or stale target size')
end
do
 local aim=aimLayoutFixture
 local tablet={X=959,Y=541}
 academy.trainerAimRail={x=605,y=66,width=220,height=40}
 academy.layoutAimCard(tablet,true,false,false,true)
 check(aim.card.Parent==aim.hud and aim.card.Position[1]==605 and aim.card.Position[2]==66 and aim.card.Size[1]==220,
  "Tablet trainer aim did not use its reserved rail")
 academy.layoutAimCard(tablet,true,false,true,false)
 check(aim.card.Position[1]==.5 and aim.card.Size[1]==310,"Tablet boss used the trainer rail")
 academy.layoutAimCard(tablet,true,false,false,false)
 check(aim.card.Position[1]==.5 and aim.card.Size[1]==310,"Tablet resident used the trainer rail")
 academy.trainerAimRail=nil
 academy.layoutAimCard(tablet,true,false,false,true)
 check(aim.card.Position[1]==.5 and aim.card.Size[1]==310,"Trainer aim did not recover the default anchor")
end
do
 local phone={X=750,Y=381}
 local function plate(enabled)
  local board={Enabled=enabled,Parent=true,IsA=function(_,class)return class=="BillboardGui" end}
  return board,{FindFirstChild=function(_,name)if name=="BossNameplate" then return board end end}
 end
 local first,core=plate(true)
 local second,otherCore=plate(true)
 local disabled,disabledCore=plate(false)
 local update=academy.updateAimedBossPlate or function()end
 local boss={GetAttribute=function(_,key)
  return ({BossState="Idle",BossHealth=208,BossMaxHealth=265})[key]
 end}
 local status,compactReplaces=aimedTyphon(boss,10,false,nil,nil,0,false,"BEYOND CURRENT RANGE",nil,nil,nil,true,phone)
 check(status=="Typhon"..string.char(10).."BEYOND CURRENT RANGE · 208/265" and compactReplaces,
  "Phone range card lost its HP or left a second readout")
 update(compactReplaces and core or nil,phone,true)
 check(not first.Enabled,"Phone range card retained the overlapping world plate")
 update(nil,phone,true)
 check(first.Enabled,"Phone range card failed to release the world plate")
 local desktop,desktopReplaces=aimedTyphon(boss,10,false,nil,nil,0,false,"BEYOND CURRENT RANGE",nil,nil,nil,false,{X=1280,Y=720})
 check(desktop=="Typhon"..string.char(10).."BEYOND CURRENT RANGE" and not desktopReplaces,
  "Phone status behavior changed the desktop range card")
 for _,consider in ipairs({
  {10,true,"YOUR SPAWN SHIELD","STEP INTO RING TO FIGHT"},
  {10,false,"YOUR SPAWN SHIELD","YOUR SPAWN SHIELD"},
  {10,false,nil,"STEP FORWARD OR BACK"},
 }) do
  local level,outside,blocked,action=table.unpack(consider,1,4)
  local text,_,replaces=bossTargetInfo("Whispering Metronome · LV 10",10,level,208,265,"Windup",
   outside,"BEYOND CURRENT RANGE",blocked,nil,"Step forward or back",nil,nil,false,true)
  check(text=="Whispering Metronome · LV 10"..string.char(10)..action.." · 208/265" and replaces,
   "Phone HP changed the critical instruction priority")
 end
 local early,_,earlyReplaces=bossTargetInfo("Metronome",10,1,208,265,"Windup",
  false,"BEYOND CURRENT RANGE",nil,nil,"Step forward or back",nil,nil,true,true,"Metronome")
 check(early=="Metronome 208/265"..string.char(10).."FORWARD OR BACK" and earlyReplaces,
  "Phone lost starter health or dodge cues below the reward level")
 local _,_,withoutHP=bossTargetInfo("Typhon",40,40,208,nil,"Idle",false,"BEYOND CURRENT RANGE",nil,nil,nil,nil,nil,false,true)
 check(not withoutHP,"Phone hid the world plate without replacement HP")
 update(core,phone,true)
 check(not first.Enabled and second.Enabled,'Compact aim left two copies of the boss readout')
 academy.layoutAimCard(phone,true,false,true)
 check(aimInfo.TextScaled,"Compact boss card cannot fit its identity, status and HP")
 academy.layoutAimCard(phone,true,false,false)
 check(not aimInfo.TextScaled,"Resident card kept compact boss text fitting")
 academy.layoutAimCard({X=1280,Y=720},false,false,true)
 check(not aimInfo.TextScaled,"Desktop boss card adopted compact phone fitting")
 update(otherCore,phone,true)
 check(first.Enabled and not second.Enabled,'Changing aim left the previous boss plate hidden')
 update(nil,phone,true)
 check(second.Enabled,'Clearing aim did not restore the boss plate')
 update(disabledCore,phone,true)
 update(nil,phone,true)
 check(not disabled.Enabled,'Clearing aim enabled a plate already disabled')
 update(core,phone,false)
 update(otherCore,{X=960,Y=400},true)
 check(first.Enabled and second.Enabled,'Suppressed a boss plate outside compact touch')
 update(core,phone,true)
 update(core,phone,false)
 check(first.Enabled,'Switching away from compact touch did not restore the plate')
 update(core,phone,true)
 first.Parent=nil
 update(nil)
 first.Parent=true
 check(first.Enabled,'Streamed-in plate stayed hidden after the compact target cleared')
end
print('PASS '..checks..' actual target readout checks with mocked replicated state')
'''
def run(fragment, expected=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.target_',dir=root/'tests',delete=False) as file:
        path=Path(file.name);file.write(setup+fragment+checks)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
    finally:
        path.unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stderr
        print('PASS control:', expected)
    else:
        assert result.returncode==0, result.stderr
        print(result.stdout.strip())


layout=source[source.index('function academy.shortAimInset('):source.index('local reportedReady=nil;')]
layout+=source[source.index('function academy.layoutZone('):source.index('\nlocal tracked=',source.index('function academy.layoutZone('))]
layout+='\n'+source[source.index('academy.guideLayout=function('):source.index('function academy.questReward(',source.index('academy.guideLayout=function('))]

setup+='''
local function ownClient()end
local Config={Progression=Progression}
local gui={AbsolutePosition={X=0,Y=0}}
local tracked={Visible=true,AbsolutePosition={Y=214},AbsoluteSize={Y=50}}
local controls={Visible=true,AbsolutePosition={Y=413}}
local hud={Position={X={Scale=0,Offset=14},Y={Scale=1,Offset=-108}}}
local aimGui={AbsolutePosition={X=0,Y=-58},AbsoluteSize={X=455,Y=276}}
local aimInfo={Parent=gui}
local hitText={}
local UDim2={fromOffset=function(x,y)return {x,y,X={Scale=0,Offset=x},Y={Scale=0,Offset=y}} end,
 new=function(xs,x,ys,y)return {xs,x,ys,y,X={Scale=xs,Offset=x},Y={Scale=ys,Offset=y}} end}
local zone={}
local inset
local Enum={ScreenInsets={TopbarSafeInsets=1}}
local GuiService={GetInsetArea=function()return inset end}
local aimLayoutFixture={card=aimInfo,hud=gui,compactHud=hud,overlay=aimGui,damage=hitText,setInset=function(value)inset=value end,
 saveNotice={Size=UDim2.fromOffset(250,28)},noticeLayout=require('../src/StarterPlayer/StarterPlayerScripts/NoticeLayout')}
'''
candidate_call=next(line for line in source.splitlines() if 'local text,available=residentTargetInfo(' in line)
assert candidate_call.endswith(',root.Position,protectionRemaining>0,data.level,sustainedControl,voiceUnavailable,voiceCooling,voiceActive,os.clock(),interrupted,offCenter)'), 'Aimed fighter did not receive live shield and beam state'
aimed_start=source.index('    local phase=',source.index('local bossModel,beamEdge='))
aimed_end=source.index('    aimText=text or "";',aimed_start)
catalog=(root/'src/ReplicatedStorage/Shared/BossCatalog.luau').read_text().split('local Layout=',1)[0]
aimed=catalog+'''
local function aimedTyphon(bossModel,serverNow,bystander,sustainedControl,micReady,cooldown,inputMuted,beamStatus,cd,dodgeStatus,dodgeWaiting,touchLayout,aimViewport)
 bossModel.Name="typhon"
 local p={Character={GetAttribute=function()return not bystander and bossModel:GetAttribute("BossAttackSerial") or nil end}}
 local spec
 for _,entry in ipairs(Catalog.Entries) do if entry.id==bossModel.Name then spec=entry;break end end
 local labelText,reqLevel="Typhon",spec.level
 local data={level=40,micReady=micReady~=false}
 local bossRoot={Position={X=0,Y=3,Z=0}}
 local windowFocused=true
 local function beamBlocked()return false end
 local voiceActive
 local voiceCooldown=cooldown or 1
 local viewport=aimViewport or {X=455,Y=218}
 local touch,topDamageLane=touchLayout==true,true
 cd=cd or 0
''' + source[aimed_start:aimed_end] + '''
 return text,replacesPlate
end
'''
motion_line=next(line for line in source.splitlines() if 'academy.trainingMovement=' in line)
motion='''
local function sampleTrainingMovement(rolling,knocked,platformStand)
 local humanoid={PlatformStand=platformStand}
'''+motion_line+'\nend\n'
damage_gate_start=source.index(' academy.pvpDamageOnTablet=showDamage')
damage_gate=source[damage_gate_start:source.index('\n if showDamage then',damage_gate_start)]
damage_context="""
local function tabletDamageContext(showDamage,hall,touch,viewport,alive,root)
 local Config={ResonanceLayout=hall}
 local arenaActive=root and root.Position=="arena"
"""+damage_gate+"\nend\n"
protection=source[source.index('function academy.partyProtected('):source.index('function academy.partyRayFilter(')]
readout=protection+source[start:end]+layout+aimed+motion+damage_context
run(readout)
if '--negative-controls' in sys.argv:
    for old,new,expected in [
        ('or movement or voiceStatus','or movement','Unavailable mic left an in-range fighter ready'),
        ('and not movement and not voiceStatus','and not movement','Unavailable mic left an in-range fighter ready'),
        ('incoming and (academy.trainingDrill or "MOVE OR DODGE") or ', '', 'Incoming strike left the aimed fighter looking ready'),
        ('local available=not incoming and not outsidePad', 'local available=not outsidePad', 'Incoming strike left the aimed fighter looking ready'),
        ('local incoming=training and academy.trainingWarning', 'local incoming=academy.trainingWarning', 'Warning changed the ordinary resident card'),
        ('and not trainingShielded and not movement\n local status=incoming', 'and not trainingShielded\n local status=incoming', 'Warning urged another dodge while rolling'),
        ('voiceStatus=showBeam and academy.aimedBeamStatus(','voiceStatus=academy.aimedBeamStatus(','Voice cue leaked to an ordinary resident'),
        ('  or phase=="Windup" and hint and (string.upper(hint)..hpSuffix)\n', '', 'Rolling hid the committed warning or looked attackable'),
        ('  or academy.attackMovementStatus(movement)\n', '', 'Boss idle cue invited a beam mid-dodge'),
        ('or rolling and "DODGING" or academy.attackMovementStatus(movement)', 'or rolling and "DODGING"', 'PvP target looked attackable during the local dodge'),
        ('and not rolling and not movement and not far', 'and not rolling and not far', 'PvP target looked attackable during the local dodge'),
        ('  or phase=="Windup" and ("INCOMING ATTACK"',
         '  or phase=="Windup" and not movement and beamStatus\n  or phase=="Windup" and ("INCOMING ATTACK"',
         'Beam range hid the fallback attack warning'),
        ('movement and "" or dodgeCue or " · DODGE"', '" · DODGE"', 'Rolling hid the backup incoming warning or suggested another dodge'),
        (',academy.trainingMovement,dodgeCue,tightWarning,', ',nil,dodgeCue,tightWarning,', 'Aimed boss did not receive the movement restriction'),
        ('(tightWarning and "" or hpSuffix)', 'hpSuffix', 'Shortest actual aim layout crowded its escape instruction or lost HP'),
        ('local shortName=academy.shortBossTopbarWidth(shortInset) and',
         'local shortName=false and', 'Short native label lost its upper HP or actionable instruction'),
        ('cd>0 or dodgeStatus~=nil', 'dodgeStatus~=nil', 'Cooling dodge was still suggested by the boss card'),
        ('cd>0 or dodgeStatus~=nil', 'cd>0', 'Airborne dodge was still suggested by the boss card'),
        ('dodgeWaiting and "" or (cd>0', '(cd>0', 'Immobile player was told to move clear'),
        ('local phase=academy.bossDisplayPhase(bossModel,serverNow)', 'local phase=bossModel:GetAttribute("BossState")',
         'Expired unconfirmed windup retained an attack cue'),
        ('or model:GetAttribute("BossAttackImpactSerial")~=serial', '',
         'Boss aim discarded a live grace-window warning'),
        ('local fallback=not warningOpen and currentDeadline and "WindupExpired" or phase',
         'local fallback=phase','Expired unconfirmed windup retained an attack cue'),
        ('not warningOpen and currentDeadline and "WindupExpired"', 'not warningOpen and "WindupExpired"',
         'Old impact concealed a newer phase before its deadline'),
        ('and "Recovery" or "Moving"', 'and "Recovery" or phase',
         'Confirmed strike revived after its impact window'),
        ('and "Recovery" or "Moving"', 'and "Recovery" or "Recovery"',
         'Confirmed strike revived after its impact window'),
        ('type(stateAt)~="number" or impactAt>=stateAt-.05', 'true',
         'Old impact concealed a newer phase before its deadline'),
        (' or now<deadline-.05', '', 'New windup timing inherited an old impact'),
        ('impactAt>=deadline-.05 and ', '', 'Stale impact timestamp claimed a new recovery'),
        ('  or beamStatus\n  or phase=="ImpactConfirmed" and ("IMPACT CONFIRMED"..hpSuffix)',
         '  or phase=="ImpactConfirmed" and ("IMPACT CONFIRMED"..hpSuffix)\n  or beamStatus',
         'Pending impact timestamp concealed cover'),
        ('or warning:GetAttribute("BossAttackSerial")~=serial', '', 'Stale warning supplied a direction'),
        ('or not academy.BossRules.WarningTimeOpen(deadline,now)', '', 'Expired warning supplied a direction'),
        ('phase=="Windup" and not academy.BossRules.WarningTargets', 'false and not academy.BossRules.WarningTargets', 'Bystander aim card gave a personal dodge order'),
        ('academy.BossRules.DodgeHint(hint,children,position)','hint','Aim card ignored the clear warning position'),
        ('not academy.BossRules.WarningTimeOpen(deadline,now)', 'deadline<=now', 'Live windup lost its aimed cue before impact'),
        ('or #children~=count', '', 'Incomplete warning supplied a direction'),
        ('local area=not topDamageLane and touch','local area=touch', 'Target card stole the short viewport damage lane'),
        ('and not topDamageLane and academy.pvpDamageOnTablet','and not topDamageLane and academy.pvpDamageOnTablet and academy.pvpAimCard',
         'Tablet PvP damage did not clear opponent and target card'),
        ('showDamage and Config.ResonanceLayout and touch','showDamage and touch',
         'Damage rail leaked into non-PvP feedback'),
        ('and viewport.X>viewport.Y and alive and arenaActive','and viewport.X>viewport.Y',
         'Tablet damage rail survived outside the active Hall floor'),
        ('damageSpace>=188 and 188','damageSpace>=210 and 188','900-wide tablet lost the supported 188px damage rail'),
        ('damageSpace>=188 and 188','damageSpace>=187 and 188','Tablet damage rail accepted less than its 188px reserve'),
        ('(tabletPvp or phoneBoss) and math.min(58,area.Height) or area.Height','phoneBoss and math.min(58,area.Height) or area.Height',
         'Full-height inset vertically centered the PvP card over the opponent'),
        ('local tabletStacked=tablet and tablet.Height>=88','local tabletStacked=false',
         'Full-height inset failed to stack damage below the upper opponent card'),
        ('local tabletStacked=tablet and tablet.Height>=88','local tabletStacked=tablet and tablet.Height>=87',
         'Tablet damage stacked before the second row fit'),
        ('and (area.Height<=58 or area.Min.Y<=origin.Y+58)','',
         'Unrelated inset below the top was treated as the tablet rail'),
        ('local saveOnLeft=tabletSave or shortTabletStatusRail','local saveOnLeft=tabletSave',
         'Save warning still covers stacked tablet combat feedback'),
        ('academy.statusBadgeArea=(saveOnLeft or','academy.statusBadgeArea=(tabletSave or',
         'Queued notice still covers stacked tablet combat feedback'),
        ('tablet.Max.X-8-tabletWidth*.5-origin.X','(tablet.Min.X+tablet.Max.X)*.5-origin.X',
         'Tablet PvP damage did not clear opponent and target card'),
        ('local shortArea=academy.shortAimInset(viewport,touch,topDamageLane)', 'local shortArea=nil', 'Short touch card covers the action buttons'),
        ('if inset and inset.Width>=318 and inset.Height>=58\n','if false\n',
         'Compact desktop boss card overlapped CompactHUD'),
        ('shortArea.Min.Y+36-origin.Y','shortArea.Min.Y+4-origin.Y',
         'Compact desktop boss card overlapped confirmed damage'),
        ('if hitText.Visible then academy.layoutDamageBadge(viewport,touch,topDamageLane) end',
         'if hitText.Visible and inset then academy.layoutDamageBadge(viewport,touch,topDamageLane) end',
         'Visible damage did not restore immediately when aiming away'),
        ('and inset.Min.X+4>=origin.X and inset.Min.Y+4>=origin.Y',
         'and inset.Min.X+4>=origin.X',
         'Invalid inset origin placed the boss card off screen'),
        ('local minInsetWidth=phoneBoss and 208 or 318', 'local minInsetWidth=phoneBoss and 208 or 317', 'Target card exceeded top-bar width'),
        ('if phoneBoss and not fullHeight then right=academy.phoneBossTopbarRight(area) end', '', 'Compact boss HP overlaps the native health strip'),
        ('return math.min(area.Max.X,aimGui.AbsolutePosition.X+aimGui.AbsoluteSize.X-148)', 'return area.Max.X-148', 'Already shortened inset lost boss width to a duplicate health reserve'),
        ('local minInsetWidth=phoneBoss and 208 or 318', 'local minInsetWidth=318', 'Pre-shortened compact inset dropped a usable boss-readout lane'),
        ('local fullHeight=phoneBoss and area.Height>72', 'local fullHeight=false', 'Full-height inset treated hidden CoreGui controls as a health strip'),
        ('local phoneBoss=scaleBoss and not academy.gamepad', 'local phoneBoss=scaleBoss', 'Phone health reserve leaked into controller layout'),
        ('local shortBossWidth=scaleBoss and academy.shortBossTopbarWidth(shortArea)', 'local shortBossWidth=nil',
         'Short boss card overlaps Core health or lost readable fixed-height type'),
        ('if aimInfo.TextWrapped~=(not shortBossWidth) then aimInfo.TextWrapped=not shortBossWidth end', 'aimInfo.TextWrapped=true',
         'Narrowest phone boss type wrapped or shrank unpredictably'),
        ('labelText..=" "..hp', 'status..=hpSuffix', 'Short native label lost its upper HP or actionable instruction'),
        ('if card.short then instruction=academy.shortBossInstruction(instruction) end', '',
         'Live short boss cue moved HP back underneath Core health'),
        ('if bossCard and not touch and viewport.X>=1000 and viewport.Y>=640 then','if false then',
         'Wide boss target card did not clear CompactHUD by eight pixels'),
        ('viewport.X>=1000 and viewport.Y>=640','viewport.X>=1000 and viewport.Y>=600',
         'Wide boss placement leaked into touch or a short/narrow window'),
        ('viewport.X>=540 and ', '', 'Narrow damage lane was taken by target card'),
        ('local visibleWarning=not outsideRing and not blocked and phase=="Windup" and hint',
         'local visibleWarning=hint',
         'A higher priority boss status was eligible for a live cue patch'),
        ('local visibleWarning=not outsideRing', 'local visibleWarning=playerLevel>=requiredLevel and not outsideRing',
         'Early entrants lost the live boss dodge cue'),
        ('local trainerRail=trainerCard and academy.trainerAimRail','local trainerRail=nil',
         'Tablet trainer aim did not use its reserved rail'),
        ('board.Enabled=false;academy.hiddenBossPlate=board', '', 'Phone range card retained the overlapping world plate'),
        ('hpSuffix~="" and (compactBoss or string.sub(status,-#hpSuffix)==hpSuffix)', 'true', 'Cover cue suppressed the only boss HP display'),
        ('if compactBoss and hpSuffix~="" and string.sub(status,-#hpSuffix)~=hpSuffix then', 'if false then',
         'Shortest actual aim layout crowded its escape instruction or lost HP'),
        ('if aimInfo.TextScaled~=scaleText then aimInfo.TextScaled=scaleText end', '',
         'Compact native phone lost the full-height boss-readout lane'),
        ('if previous then previous.Enabled=true end', '', 'Phone range card failed to release the world plate'),
        ('board:IsA("BillboardGui") and board.Enabled', 'board:IsA("BillboardGui")', 'Clearing aim enabled a plate already disabled'),
        ('core and academy.compactBossReadout(viewport,touch)', 'core', 'Suppressed a boss plate outside compact touch'),
        (' if cooling then return "BEAM COOLDOWN" end\n', '', 'Cooldown lost priority'),
        ('active and control.attack.acknowledged and "KEEP AIMING" or ', '', 'Active beam invites a second strike'),
        ('or "STARTING BEAM"', 'or "STRIKE NOW"', 'Starting beam invites a second strike'),
        ('  if active then return "BEAM ENDING" end\n', '', 'Ending beam invites a second strike'),
        ('  if not control.armed then return "BEAMS OFF" end\n', '', 'Disarmed beam invites a strike'),
        (' if unavailable then return "BEAM UNAVAILABLE" end\n', '', 'Unavailable beam invites a strike'),
        ('control.gate.needsQuiet or ', '', 'Quiet gate invites a strike'),
        ('or now<(control.unconfirmedUntil or 0)', '', 'Failed acknowledgement invites a strike'),
        (' or sustainedControl and (phase=="Idle" or phase=="Moving")', '', 'Unavailable voice offered a boss attack'),
        ('local unavailable=inputMuted or not windowFocused', 'local unavailable=not windowFocused', 'Muted voice offered a boss attack'),
        ('openingStatus=="BEAMS OFF" and "TURN ON BEAMS"', 'openingStatus=="BEAMS OFF" and "AIM & SPEAK"', 'Disarmed voice offered a boss attack'),
        ('(openingStatus or "STRIKE NOW")', '"STRIKE NOW"', 'Recovery hides the off cue'),
        ('or voiceStatus or offCenter and "AIM AT CENTER" or "ARENA OPPONENT"','or offCenter and "AIM AT CENTER" or "ARENA OPPONENT"','Disarmed PvP readout left an opponent highlighted'),
        ('showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)',
         'showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,false,voiceActive,localNow,interrupted)',
         'Cooling beam left Rookie highlighted'),
        ('showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)',
         'showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,true,localNow,interrupted)',
         'Quiet reset left Rookie highlighted'),
        ('or offCenter and "AIM AT CENTER" or "ARENA OPPONENT"', 'or "ARENA OPPONENT"', 'Off-axis opponent still looked attackable'),
        ('and not covered and not voiceStatus and not offCenter', 'and not covered and not voiceStatus', 'Off-axis opponent still looked attackable'),
        ('or movement or voiceStatus or offCenter and "AIM AT CENTER"', 'or movement or voiceStatus', 'Trainer outside the beam still looked attackable'),
        ('and not movement and not voiceStatus and not offCenter', 'and not movement and not voiceStatus', 'Trainer outside the beam still looked attackable'),
        ('or voiceCooling and (interrupted and "BEAM INTERRUPTED" or "BEAM COOLDOWN")','', 'PvP cooldown left an opponent highlighted'),
        ('interrupted and "BEAM INTERRUPTED" or "BEAM COOLDOWN"', '"BEAM COOLDOWN"',
         'Timed-out beam looked like an ordinary cooldown on the PvP card'),
        ('local voiceStatus=showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)',
         'local voiceStatus=showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow)',
         'Timed-out beam looked like an ordinary cooldown on the training card'),
        ('voiceControl.gate.needsQuiet or ', '', 'PvP quiet reset left an opponent highlighted'),
        ('or localNow<(voiceControl.unconfirmedUntil or 0)', '', 'PvP failed acknowledgement left an opponent highlighted'),
        ('or not voiceActive and not voiceControl.attack', 'or true', 'Active beam showed a misleading quiet reset'),
        ('or localShielded and "YOUR SPAWN SHIELD"', '', 'Local movement hid the spawn shield'),
        ('and not localShielded and protection<=0', 'and protection<=0', 'Own spawn shield left the opponent looking attackable'),
        ('(training and "TRAINING FIGHTER" or "CITY RESIDENT")', '"TRAINING RESIDENT"', 'Ordinary resident presented as a training fighter'),
        ('trainingTier~=nil', 'false', 'Training tier did not identify a fighter'),
        ('status="NO CHALLENGE CREDIT"', 'status="TRAINING FIGHTER"', 'Outleveled Rookie looked like a qualifying fight'),
        ('RewardLevel(tier,level))<.5', 'RewardLevel(tier,level))<=.5', 'Last level in the Rookie challenge band was excluded'),
        ('if training and available and level then', 'if training and level then', 'Challenge guidance displaced a combat restriction'),
        ('or trainingShielded and "YOUR SPAWN SHIELD"', '', 'Own spawn shield left the fighter looking attackable'),
        ('not outsidePad and not trainingShielded and not far', 'not outsidePad and not far', 'Own spawn shield left the fighter looking attackable'),
        ('local trainingShielded=training and localShielded', 'local trainingShielded=localShielded', 'Own shield changed ordinary resident guidance'),
        ('local movement=training and academy.trainingMovement', 'local movement=academy.trainingMovement', 'Motion changed ordinary resident guidance'),
        ('or rolling and "FINISH DODGE" or nil', 'or nil', 'Rolling left the fighter looking attackable'),
        ('(knocked or humanoid and humanoid.PlatformStand)', 'knocked', 'Platform stand left the fighter looking attackable'),
        ('and not covered and not movement', 'and not covered', 'Rolling left the fighter looking attackable'),
        ('typeof(home)=="Vector3" and (position-home).Magnitude>academy.TrainingRules.Radius', 'false', 'Outside the sparring pad looked attackable'),
        ('Magnitude>academy.TrainingRules.Radius', 'Magnitude>=academy.TrainingRules.Radius', 'Exact sparring radius did not match server'),
        ('  or blocked\n  or phase=="Windup" and hint', '  or phase=="Windup" and hint', 'Committed cue masked the active spawn shield'),
        ('and not beamStatus and not blocked','and not blocked','Out-of-range boss looked attackable'),
        ('and not blocked and not movement','and not blocked','Boss idle cue invited a beam mid-dodge'),
    ]:
        assert readout.count(old)==1, old
        run(readout.replace(old,new),expected)
