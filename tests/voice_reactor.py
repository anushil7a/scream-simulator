"""Presentation module with UI doubles. No microphone/device or Studio evidence."""
from pathlib import Path
import subprocess,tempfile,sys
R=Path(__file__).resolve().parents[1]
module=(R/'src/StarterPlayer/StarterPlayerScripts/VoiceReactor.luau').read_text()
setup='''
local objects={}
local historyRotations=0
local builtins=table
local table=setmetatable({remove=function(values,index)
 historyRotations+=1
 return builtins.remove(values,index)
end},{__index=builtins})
Color3={fromRGB=function(r,g,b)return {r,g,b}end}
UDim={new=function(s,o)return {Scale=s,Offset=o}end}
UDim2={new=function(a,b,c,d)return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}}end}
UDim2.fromOffset=function(x,y)return UDim2.new(0,x,0,y)end
UDim2.fromScale=function(x,y)return UDim2.new(x,0,y,0)end
Vector2={new=function(x,y)return {X=x,Y=y}end}
Enum={Font={GothamMedium='GothamMedium'},TextXAlignment={Left='Left'}}
local sizeWrites,colorWrites=0,0
Instance={new=function(class)
 local properties={ClassName=class}
 local object=setmetatable({},{
  __index=properties,
  __newindex=function(_,key,value)
   if key=='Size' then sizeWrites+=1 end
   if key=='BackgroundColor3' then colorWrites+=1 end
   properties[key]=value
  end,
 })
 table.insert(objects,object)
 return object
end}
local Reactor=(function()
'''
checks=r'''
end)()
local n=0;local function check(v,msg)assert(v,msg);n+=1 end
for _,entry in ipairs({{-.5,0},{2,1},{0,0},{.42,.42},{math.huge,1},{-math.huge,0},{0/0,0},{'bad',0}})do check(Reactor.Power(entry[1])==entry[2],'Unbounded power')end
check(Reactor.Power(nil)==0,'Missing power')
local r=Reactor.new({})
check(#r.bars==28 and #r.history==28,'Incorrect sample bank')
check(not r.root.Active,'Decorative view intercepts input')
sizeWrites,colorWrites=0,0
for _=1,60 do r:Step(0,1/60,false,false) end
check(sizeWrites==0 and colorWrites==0,
 string.format('Silent meter wrote %d sizes and %d colors over 60 frames',sizeWrites,colorWrites))
check(historyRotations==0,'A silent, empty waveform rotated its history '..historyRotations..' times')
r:Step(.25,.04,false,true)
check(sizeWrites==2 and colorWrites==28,'First sample did not change exactly the fill, one bar and the palette')
sizeWrites,colorWrites=0,0
r:Step(.25,.01,false,true)
check(sizeWrites==0 and colorWrites==0,'Unsampled steady input rewrote the meter')
r:Step(.5,.01,true,true)
check(r.fill.Size.X.Scale==.5 and r.bars[1].Size.Y.Offset==12 and r.bars[28].Size.Y.Offset==12,
 'Reduced motion did not immediately use current power')
r:Step(.5,0,false,false)
check(r.bars[1].Size.Y.Offset==2 and r.bars[28].Size.Y.Offset==7 and r.bars[28].BackgroundColor3==Reactor.Theme.Quiet,
 'Leaving reduced motion did not restore stored history and inactive palette')
r=Reactor.new({})
r:Step(.8,.04,false,true)
check(r.history[28]==.8 and r.history[27]==0,'History not actual samples')
check(r.bars[28].Size.Y.Offset==18 and r.bars[27].Size.Y.Offset==2,'Amplitude geometry incorrect')
r:Step(.2,.04,true,true)
for _,b in ipairs(r.bars)do check(b.Size.Y.Offset==6,'Reduced effects animates history')end
for i=1,28 do r:Step(0,.04,false,false)end
for _,b in ipairs(r.bars)do check(b.Size.Y.Offset==2 and b.BackgroundColor3==Reactor.Theme.Quiet,'Silence fabricated activity')end
local drained=historyRotations
for _=1,60 do r:Step(0,1/60,false,true) end
check(historyRotations==drained,'Drained waveform resumed sampling silence')
r:Step(.4,.04,false,true)
check(r.history[28]==.4 and r.bars[28].Size.Y.Offset==10,'New input did not wake the drained waveform')
r:Step(0/0,0/0,false,true);check(r.fill.Size.X.Scale==0,'Invalid input leaked into geometry')
for _,v in ipairs({{320,true},{390,true},{844,true},{819,false},{820,false},{1280,false}})do
 local w,h=Reactor.Layout(v[1],v[2]);check(w<=v[1]-28 and h<=96,'Unsafe viewport size')
 local bottom=12;local top=bottom+h
 if v[2] or v[1]<820 then check(top<=99,'Meter overlaps reserved actions')end
 if not v[2] and v[1]>=820 then check((v[1]-w)/2>=256 and (v[1]+w)/2<=v[1]-274,'Desktop side HUD overlap')end
end
-- Native baseline footprints from stock Studio emulation. These coordinates
-- are specific to the profiles; physical touch and other stick modes are separate.
for _,v in ipairs({{388,762,103,293},{359,690,103,264}})do
 local w,h=Reactor.Layout(v[1],true,v[2])
 local left=(v[1]-w)/2
 local right=left+w
 check(left-v[3]>=8 and v[4]-right>=8,'Known stock-control clearance not preserved')
 check(h==84,'This fix should not push the meter upward toward actions')
 check(Reactor.Status('live',false,true,v[1],v[2],true)=='BEAMS OFF\nVoice chat unchanged','Compact state suggests mic mute')
 check(Reactor.Status('live','Voice access status',true,v[1],v[2],true)=='Voice access status','Voice access status precedence changed')
 check(Reactor.Status('live status unchanged',false,false,v[1],v[2],true)=='live status unchanged','Live status must stay truthful')
end
for _,v in ipairs({{749,388,true},{844,390,true},{388,762,false},{1280,900,false},{320,568,true},{343,942,true},{452,800,true}})do
 local oldW,oldH=Reactor.Layout(v[1],v[3])
 local w,h=Reactor.Layout(v[1],v[3],v[2])
 check(oldW==w and oldH==h,'Out-of-scope screen allocation changed')
 check(Reactor.Status('live',false,true,v[1],v[2],v[3])=='BEAMS OFF · TALK FREELY\nVoice chat is unchanged','Out-of-scope copy changed')
end
for width=344,451 do
 local w=Reactor.Layout(width,true,700)
 check((w-20)/28-3>0,'Portrait waveform has negative-width bars')
end
check(r.text.TextSize>=12,'Unreadable status')
local function cue(voiceCooldown,quiet,voiceActive,attack,onset,armed,state)
 __STATUS_CODE__
end
local text,color=cue(4.9,true,false,false,0,true)
check(text=='Cooldown 4.9s · go quiet' and color=='muted','Cooldown hides the reset instruction or looks charged')
text,color=cue(0,true,false,false,0,true)
check(text=='Go quiet' and color=='muted','Reset state encourages speech or looks ready')
text,color=cue(0,false,false,false,0,true)
check(text=='Aim and speak' and color=='gold','Ready cue does not give the next action')
local apron={hallApron=true}
check(cue(0,false,false,nil,0,true,apron)=='Step onto the PvP floor','Armed Hall apron invites an ineffective attack')
check(cue(2,false,false,nil,0,true,apron):find('2.0s',1,true)~=nil,'Apron guide hid cooldown')
local apronCue,apronColor,_,_,_,apronThreshold=cue(0,true,false,nil,0,true,apron)
check(apronCue=='Step onto the PvP floor' and apronColor=='muted' and not apronThreshold,'Idle apron hid the floor cue or invited attack')
local _,readyApronColor,_,_,_,readyApronThreshold=cue(0,false,false,nil,0,true,apron)
check(readyApronColor=='muted' and not readyApronThreshold,'Quiet apron looked ready to fire')
check(cue(0,true,true,true,0,true,apron)=='Attacking • 3.0s left','Apron hid an existing attack')
text=cue(0,false,false,false,.1,true)
check(text=='Voice detected • keep speaking','Onset cue changed')
text,color=cue(0,false,true,true,0,true)
check(text=='Attacking • 3.0s left' and color~='muted','Active status lost')
text=cue(4.9,true,false,false,0,false)
check(text=='Beams OFF • E to turn on','Cooldown hides explicit OFF')
local function short(state,cooldown,quiet,active,attack,onset,armed)
 state.touch=true;state.height=state.height or 241
 local _,_,button=cue(cooldown or 0,quiet or false,active or false,attack or false,onset or 0,armed~=false,state)
 return button
end
check(short({},4.9,true,false,false,0,true)=='BEAMS: ON\nCooldown 4.9s · go quiet','Short cooldown hides the quiet cue')
check(short({},4.9,false)=='BEAMS: ON\nCooldown 4.9s','Quiet cooldown still asks for silence')
local _,_,_,_,_,thresholdReady=cue(0,false,false,false,0,true)
local _,_,_,_,_,thresholdCooling=cue(4.9,false,false,false,0,true)
local _,_,_,_,_,thresholdOff=cue(0,false,false,false,0,false)
local _,_,_,_,_,thresholdUnavailable=cue(0,false,false,false,0,true,{serverReady=false})
check(thresholdReady and not thresholdCooling and not thresholdOff and not thresholdUnavailable,'Start threshold must reflect beam availability')
check(short({},0,true)=='BEAMS: ON\nGo quiet','Short reset hides the quiet cue')
check(short({},0,false)=='BEAMS: ON\nAim and speak','Short ready cue lost')
check(short({hallApron=true},0,false)=='BEAMS: ON\nEnter PvP floor','Short apron lost its next action')
check(short({trainingFar=true},0,false)=='BEAMS: ON\nMove closer','Short beam cue contradicted the training guide')
check(short({trainingFar=true},2,false)=='BEAMS: ON\nCooldown 2.0s','Training distance hid the beam cooldown')
check(short({height=314},0,false)=='BEAMS: ON\nAim and speak','Short cue disappears one pixel early')
check(short({height=315},0,false)=='BEAMS: ON\nTap to turn off','Short cue leaks into full meter layout')
check(short({},0,false,false,false,.1)=='BEAMS: ON\nKeep speaking','Short onset cue lost')
check(short({},0,false,true,true)=='BEAMS: ON\nFiring · 3.0s','Short firing cue lost')
check(short({},0,false,false,true)=='BEAMS: ON\nStarting attack…','Short pending acknowledgement claims firing')
check(short({},0,false,true,true,0,false)=='BEAMS: OFF\nTap to turn on','Stale firing masks OFF')
check(short({},4.9,true,false,false,0,false)=='BEAMS: OFF\nTap to turn on','Stale cooldown masks OFF')
check(short({voiceStatus='denied'},0,false,false,false,0,false)=='BEAMS: OFF\nCheck voice settings','Denied short cue suggests arming')
check(short({voiceStatus='unavailable'},0,false,false,false,0,false)=='BEAMS: OFF\nVoice check delayed','Delayed short cue missing')
check(short({voiceStatus='checking'},0,false,false,false,0,false)=='BEAMS: OFF\nChecking voice','Checking short cue missing')
local _,_,_,pendingVisible,pendingMeter=cue(0,false,false,false,0,false,{width=510,voiceStatus='checking',localReady=false})
check(pendingVisible and pendingMeter=='CHECKING VOICE\nBeams are OFF','Pending server check offered the wrong meter guidance')
local _,_,_,delayedVisible,delayedMeter=cue(0,false,false,false,0,false,{width=510,voiceStatus='unavailable',localReady=false})
check(delayedVisible and delayedMeter=='VOICE DELAYED\nAuto-retrying','Delayed server check hid the automatic retry')
local _,_,_,_,deniedMeter=cue(0,false,false,false,0,false,{width=510,voiceStatus='denied',localReady=false})
check(deniedMeter=='VOICE REQUIRED\nRoblox settings','Denial omitted Roblox settings')
local _,_,_,_,localRetryMeter=cue(0,false,false,false,0,false,{width=510,localReady=false,localCheckPending=false})
check(localRetryMeter=='NO MIC ACCESS\nRetry in Settings','Local check failure hid the game retry action')
check(short({voiceStatus='checking',voiceEligible=true})=='BEAMS: ON\nAim and speak','Eligible player was treated as still checking')
check(short({localReady=false},0,false,false,false,0,false)=='BEAMS: OFF\nConnecting mic','Local mic unavailable reported ready')
check(short({localReady=false,localCheckPending=false},0,false,false,false,0,false)=='BEAMS: OFF\nOpen mic settings','Completed local voice check failed to direct retry')
check(short({localReady=false,localCheckPending=true},0,false,false,false,0,false)=='BEAMS: OFF\nConnecting mic','Pending local check invited retry')
check(short({localReady=false,localCheckPending=false,voiceStatus='denied'},0,false,false,false,0,false)=='BEAMS: OFF\nCheck voice settings','Local retry masked server voice denial')
check(short({localReady=false,localCheckPending=false,narrow=true},0,false,false,false,0,false)=='BEAMS: OFF\nMic settings','Narrow local retry lost its short cue')

check(short({localReady=false,inactiveInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nMic inactive','Inactive input was labeled as connecting')
check(short({localReady=false,invalidSignal=true},0,false,false,false,0,false)=='BEAMS: OFF\nNo mic signal','Invalid signal was labeled as connecting')
check(short({localReady=false,localEligible=true},0,false,false,false,0,false)=='BEAMS: OFF\nWaiting for mic input','Missing input was labeled as connecting')
check(short({localReady=false,localEligible=true,missingInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nNo mic · check Voice',
 'Confirmed missing input lacked Roblox Voice guidance')
check(short({localReady=false,localEligible=true,missingInput=true,inactiveInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nMic inactive',
 'Missing input displaced the existing inactive input guidance')
check(short({localReady=false,localEligible=true,detachedInput=true,invalidSignal=true},0,false,false,false,0,false)=='BEAMS: OFF\nWaiting for mic input','Detached input retained an invalid-signal label')
check(short({localReady=false,mutedInput=true,inactiveInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nUnmute in Roblox','Inactive input masked mute guidance')
local _,_,narrowInactive=cue(0,false,false,false,0,false,{width=510,localReady=false,inactiveInput=true})
check(narrowInactive=='BEAMS: OFF\nMic inactive','Button hid the concrete input problem')
for _,device in ipairs({{1280,720},{1024,768,true},{768,1024,true},{1280,720,false,true}}) do
 local state={width=device[1],height=device[2],touch=device[3],gamepad=device[4],localReady=false,localEligible=true}
 local function folded(expected)
  local _,_,caption,visible=cue(0,false,false,false,0,false,state)
  local title=device[4] and 'BEAMS: OFF [RB/R1]' or 'BEAMS: OFF'
  check(not visible,'Idle microphone problem repeated in center meter')
  check(caption==title..'\n'..expected,'Missing or ambiguous single voice action: '..caption)
 end
 state.missingInput=true
 folded('No mic · Check Roblox Voice')
 state.missingInput=false
 folded(device[4] and 'Check Roblox Voice' or 'Waiting for mic input')
 state.inactiveInput=true
 folded('Mic inactive · Check Roblox Voice')
 state.inactiveInput=false;state.invalidSignal=true
 folded('No mic signal · Check your input')
 state.mutedInput=true
 folded('Mic muted · Unmute in Roblox')
 state.mutedInput=false;state.invalidSignal=false;state.localReady=true;state.serverReady=false
 folded('Connecting microphone…')
 state.serverReady=true
 local _,_,caption,visible,label=cue(0,false,false,false,0,false,state)
 check(visible and label=='BEAMS OFF · TALK FREELY\nVoice chat is unchanged' and caption:find('turn on',1,true),'Recovered meter kept warning')
 state.localReady=false
 state.voiceStatus='denied';folded('Voice required · Roblox settings')
 state.voiceStatus='unavailable';folded('Voice delayed · Auto-retrying')
 state.voiceStatus='checking';folded('Checking voice')
 state.voiceStatus=nil;state.localEligible=false;state.localCheckPending=true;state.localCheckStalled=true
 folded('Voice check stuck · Wait or rejoin')
 state.localCheckStalled=false;state.localCheckPending=false
 folded(device[3] and 'Open mic settings' or 'No mic access · Retry in Settings')
end
for _,state in ipairs({{protection=3},{flying=true},{rolling=true},{typing=true},{platform=true},{unfocused=true},{dead=true}}) do
 state.localReady=false;state.localEligible=true;state.missingInput=true
 local _,_,_,visible,label=cue(0,false,false,false,0,false,state)
 check(visible and label=='NO MIC INPUT\nCheck Roblox Voice','Missing input warning lost when action occupied')
end
local _,_,retryPad=cue(0,false,false,false,0,false,{localReady=false,localCheckPending=false,gamepad=true})
check(retryPad=='BEAMS: OFF [RB/R1]\nNo mic access · Retry in Settings','Controller local check failed to direct retry')
local _,_,wideMissing=cue(0,false,false,false,0,false,{localReady=false,localEligible=true})
local _,_,talkMissing=cue(0,false,false,false,0,false,{localReady=false,localEligible=true,nearNpc=true})
check(wideMissing==talkMissing and wideMissing=='BEAMS: OFF\nWaiting for mic input','Nearby TALK changed the microphone readiness cue')
for _,nearNpc in ipairs({false,true}) do
 local _,_,pad=cue(0,false,false,false,0,false,{localReady=false,localEligible=true,gamepad=true,nearNpc=nearNpc})
 check(pad=='BEAMS: OFF [RB/R1]\nCheck Roblox Voice','Controller missing input did not explain how to join voice')
end
local _,_,inactivePad=cue(0,false,false,false,0,false,{localReady=false,localEligible=true,gamepad=true,inactiveInput=true})
check(inactivePad=='BEAMS: OFF [RB/R1]\nMic inactive · Check Roblox Voice','Join guidance masked an existing inactive input')
local _,_,deniedPad=cue(0,false,false,false,0,false,{localReady=false,localEligible=true,gamepad=true,voiceStatus='denied'})
check(deniedPad=='BEAMS: OFF [RB/R1]\nVoice required · Roblox settings','Join guidance masked denied access')
check(short({localReady=false,mutedInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nUnmute in Roblox','Muted short cue omitted the recovery action')
check(short({localReady=false,mutedInput=true,detachedInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nConnecting mic','Detached input retained stale mute guidance')
check(short({voiceStatus='denied',localReady=false,mutedInput=true},0,false,false,false,0,false)=='BEAMS: OFF\nCheck voice settings','Mute cue masked denied access')
local _,_,_,_,mutedMeter=cue(0,false,false,false,0,false,{width=510,mutedInput=true,localReady=false})
check(mutedMeter=='MIC MUTED\nUnmute in Roblox','Visible meter omitted mute guidance')
check(short({serverReady=false},0,false)=='BEAMS: ON\nConnecting mic','Server mic unavailable reported ready')
check(short({tools=true},0,false)=='BEAMS: ON\nClose Test Tools','Blocked test tools reported ready')
check(short({protection=1.6},0,false)=='BEAMS: ON\nProtected 1.6s','Protection reported ready')
check(short({unconfirmed=true},0,true)=='BEAMS: ON\nGo quiet, then retry','Short rejected attempt hides recovery')
local _,_,touchOff,offMeter=cue(0,false,false,false,0,false,{touch=true,width=666,height=316})
check(not offMeter and touchOff=='BEAMS: OFF\nTap to turn on · Voice chat unchanged','Phone OFF loses its toggle or social-voice explanation')
local _,_,touchMuted,mutedTouchMeter=cue(0,false,false,false,0,false,{touch=true,width=666,height=316,localReady=false,mutedInput=true})
check(not mutedTouchMeter and touchMuted=='BEAMS: OFF\nUnmute in Roblox','Hiding the OFF meter lost muted recovery guidance')
local function dockedCaption(state)
 state.touch=true;state.width=state.width or 750;state.height=381
 local _,_,caption=cue(0,false,false,false,0,state.armed==true,state)
 return caption
end
check(dockedCaption({armed=true,localReady=false,localCheckPending=false})=='BEAMS: ON\nNo mic access · Retry in Settings',
 'Phone retry omits the cause or Settings action')
check(dockedCaption({localReady=false,voiceStatus='unavailable'})=='BEAMS: OFF\nVoice delayed · Auto-retrying',
 'Phone delayed voice check offered the wrong recovery action')
check(dockedCaption({localReady=false,localCheckPending=true,localCheckStalled=true})=='BEAMS: OFF\nVoice check stuck · Wait or rejoin',
 'Phone stalled check omitted its recovery action')
check(dockedCaption({width=400,narrow=true,localReady=false,localCheckPending=false})=='BEAMS: OFF\nMic settings',
 'Narrow phone retry does not fit the Cast button')
local _,_,touchOn,touchOnMeter,_,_,docked=cue(0,false,false,false,0,true,{touch=true,width=666,height=316})
check(not touchOnMeter and touchOn=='BEAMS: ON\nAim and speak' and docked,'Phone layout lost ready instructions or live input rail')
for _,size in ipairs({{750,381},{844,390},{899,449}})do
 local button={}
 local _,_,caption,combatPhoneMeter,_,_,strip=cue(0,false,true,true,0,true,{touch=true,width=size[1],height=size[2],button=button})
 check(not combatPhoneMeter,'Bottom-center MicPower obscures feet and warning lanes in phone combat')
 check(strip.Parent==button and caption:find('Firing',1,true)~=nil,'Phone firing lost its mic strip or firing instructions')
 check(not strip.Active and not strip.Selectable and not strip.Interactable,'Docked rail intercepts the Cast button')
 local y=strip.Position.Y.Offset;local height=strip.Size.Y.Offset
 check(strip.Position.Y.Scale==0 and y>=0 and y+height<=8,'Mic input rail overlaps Cast text or attack/cooldown rail')
 local x=strip.Position.X.Offset
 check(x>=0 and strip.Size.X.Scale==1 and x+strip.Size.X.Offset<=0,'Mic input rail escaped Cast bounds')
end
local state={width=750,height=381,touch=true,button={}}
local _,_,_,phoneVisible,_,_,strip=cue(2,true,false,false,0,true,state)
check(not phoneVisible and strip.Parent==state.button,'Phone cooldown moved mic feedback out of the Cast button')
state.academy.reactor:Step(.42,.04,false,true)
check(state.academy.reactor.fill.Parent==strip and state.academy.reactor.fill.Size.X.Scale==.42,
 'Docking lost instantaneous mic power')
state.academy.gamepad=true
local _,_,_,padVisible,_,_,padStrip=cue(0,false,false,false,0,true,state)
check(padVisible and padStrip==strip and padStrip.Parent==state.academy.reactor.root and padStrip.Position.Y.Scale==1
 and padStrip.Position.Y.Offset==-5,'Switching to gamepad did not restore the standalone meter')
for _,size in ipairs({{900,400},{820,450},{819,500}})do
 local _,_,_,visible=cue(0,false,false,false,0,true,{touch=true,width=size[1],height=size[2]})
 check(visible,'Roomy tablet lost the existing meter')
end
for _,w in ipairs({510,768,1179}) do
local _,_,tabletRetry,tabletRetryMeter=cue(0,false,false,false,0,false,
 {touch=true,width=w,height=819,localReady=false,localCheckPending=false})
check(not tabletRetryMeter and tabletRetry=='BEAMS: OFF\nOpen mic settings',
 'Tablet retry left a redundant card or hid the Settings action')
end
local roomyState={touch=true,width=800,height=500,button={}}
local _,_,idleCaption,idleVisible,_,_,idleRail=cue(0,false,false,false,0,false,roomyState)
check(not idleVisible and idleRail.Parent==roomyState.academy.reactor.root and idleRail.Position.Y.Scale==1 and idleCaption=='BEAMS: OFF\nTap to turn on',
 'Roomy landscape restored the redundant idle meter or docked its rail')
local _,_,_,mixedMeter=cue(0,false,false,false,0,false,{touch=true,gamepad=true,width=666,height=316})
check(mixedMeter,'Touch-capable controller lost its existing meter')
local _,_,_,touchPortraitMeter=cue(0,false,false,false,0,false,{touch=true,width=390,height=700})
check(touchPortraitMeter,'Landscape rule removed the portrait meter')
for _,size in {{318,567},{320,568},{343,600}} do
 local phone={touch=true,width=size[1],height=size[2],button={}}
 local _,_,caption,visible,_,_,rail=cue(0,false,false,false,0,false,phone)
 check(not visible and rail.Parent==phone.button and caption:find("Voice unchanged",1,true),"Small portrait mic overlaps the thumbstick")
 local _,_,active,activeVisible,_,_,activeRail=cue(0,false,true,true,0,true,phone)
 check(not activeVisible and activeRail.Parent==phone.button and active:find("Firing",1,true),"Portrait lost firing feedback")
end
local portrait={touch=true,width=375,height=620,button={},power=.48}
local _,_,readyCaption,readyMeter,readyText,_,readyRail=cue(0,false,false,false,0,false,portrait)
check(readyMeter and readyCaption=='BEAMS: OFF\nTap to turn on'
 and readyText=='LIVE MIC 48%\nVoice chat unchanged','Portrait idle duplicates toggle or loses live mic')
portrait.power=0
local _,_,_,idlePortraitMeter,idlePortraitText,_,idlePortraitRail=cue(0,false,false,false,0,false,portrait)
check(idlePortraitMeter and idlePortraitRail==readyRail
 and idlePortraitText=='LIVE MIC 0%\nVoice chat unchanged','Portrait idle loses stable mic panel at silence')
local foldedTitle='BEAMS: OFF · Voice chat unchanged'
for _,scenario in {
 {state={localReady=false,localEligible=true,missingInput=true},hint='No mic · check Voice'},
 {state={localReady=false,voiceStatus='denied'},hint='Voice required · Roblox settings'},
 {state={localReady=false,voiceStatus='checking'},hint='Checking voice'},
 {state={localReady=false,voiceStatus='unavailable'},hint='Voice delayed · Auto-retrying'},
 {state={localReady=false,localCheckPending=false},hint='Open mic settings'},
 {state={localReady=false,localCheckPending=true,localCheckStalled=true},hint='Voice check stuck · Wait or rejoin'},
 {state={localReady=false,mutedInput=true},hint='Unmute in Roblox'},
 {state={localReady=false,inactiveInput=true},hint='Mic inactive'},
 {state={localReady=false,invalidSignal=true},hint='No mic signal'},
} do
 local state=scenario.state
 state.touch,state.width,state.height,state.academy,state.button=true,375,620,portrait.academy,portrait.button
 local _,_,caption,visible,_,_,rail=cue(0,false,false,false,0,false,state)
 check(not visible and caption==foldedTitle..'\n'..scenario.hint and rail==readyRail,
  'Instantiated portrait idle meter or lost button guidance: '..scenario.hint..' / '..tostring(caption))
end
local _,_,restoredCaption,restoredMeter,restoredText,_,restoredRail=cue(0,false,false,false,0,false,portrait)
check(restoredMeter and restoredCaption==readyCaption and restoredText==idlePortraitText and restoredRail==readyRail,
 'Portrait mic recovery failed to restore the original live meter and toggle')
local _,_,_,_,portraitQuiet=cue(0,true,false,false,0,true,portrait)
local _,_,_,_,portraitCooldown=cue(4,true,false,false,0,true,portrait)
check(portraitQuiet=='LIVE MIC 0%\nGo quiet' and portraitCooldown=='LIVE MIC 0%\nCooldown 4.0s · go quiet',
 'Portrait idle styling hid armed silence or cooldown cues')
local _,_,_,_,portraitController=cue(0,false,false,false,0,false,{touch=true,width=375,height=620,gamepad=true})
check(portraitController:find('BEAMS OFF',1,true),'Portrait touch controller cue changed')
local _,_,_,wideTouchMeter=cue(0,false,false,false,0,false,{touch=true,width=900,height=650})
check(wideTouchMeter,'Landscape rule removed the wide tablet meter')
local _,_,desktop,meter=cue(0,true,false,false,0,true,{width=820,nearNpc=true})
check(not meter and desktop=='BEAMS: ON\nGo quiet','Desktop TALK hides the quiet cue')
_,_,desktop,meter=cue(4.9,true,false,false,0,true,{nearNpc=true})
check(not meter and desktop=='BEAMS: ON\nCooldown 4.9s · go quiet','Desktop TALK hides cooldown guidance')
_,_,desktop,meter=cue(0,false,false,false,0,false,{nearNpc=true})
check(not meter and desktop=='BEAMS: OFF\n[E] to turn on','Desktop compact OFF shows the wrong input')
local _,_,gamepad,gamepadMeter=cue(0,false,false,false,0,false,{nearNpc=true,gamepad=true})
check(not gamepadMeter and gamepad=='BEAMS: OFF [RB/R1]\nPress to turn on','Controller compact OFF shows the wrong input')
local _,_,wideGamepad,wideGamepadMeter,wideGamepadText=cue(0,false,false,false,0,false,{gamepad=true})
check(wideGamepadMeter and wideGamepad=='BEAMS: OFF\n[RB/R1] to turn on' and wideGamepadText:find('Voice chat is unchanged',1,true),
 'Controller full meter shows the wrong input')
local caption,writes=nil,0
local stable={button=setmetatable({},{
 __index=function(_,key)if key=='Text' then return caption end end,
 __newindex=function(_,key,value)if key=='Text' then writes+=1;caption=value end end,
})}
for _=1,60 do cue(0,false,false,false,0,false,stable) end
check(writes==1,'Settled Beams caption was repeatedly written: '..writes)
cue(0,false,false,false,0,true,stable)
check(writes==2 and caption=='BEAMS: ON\n[E] to turn off','Arming did not refresh the Beams caption')
local narrowPad={touch=true,gamepad=true,width=390,height=260,narrow=true}
local _,_,narrowOff=cue(0,false,false,false,0,false,narrowPad)
check(narrowOff=='BEAMS: OFF\nRB/R1','Narrow controller OFF lost its binding')
local _,_,narrowOn=cue(0,false,false,false,0,true,{touch=true,gamepad=true,width=390,height=320,narrow=true})
check(narrowOn=='BEAMS: ON\nRB/R1','Narrow controller ON uses a touch hint')
local _,_,narrowTouch=cue(0,false,false,false,0,false,{touch=true,width=390,height=260,narrow=true})
check(narrowTouch=='BEAMS: OFF\nTap to turn on','Narrow touch lost its action')
local _,_,narrowNoMic=cue(0,false,false,false,0,false,{touch=true,gamepad=true,width=390,height=260,narrow=true,localReady=false,localEligible=true})
check(narrowNoMic=='BEAMS: OFF\nCheck Roblox Voice','Narrow binding displaced microphone guidance')
_,_,desktop,meter=cue(0,true,false,false,0,true,{nearNpc=false})
check(meter and desktop=='BEAMS: ON\n[E] to turn off','Desktop meter or normal hint did not return')
_,_,desktop,meter=cue(0,true,false,false,0,true,{width=819,nearNpc=true})
check(meter and desktop=='BEAMS: ON\n[E] to turn off','Desktop TALK hid the separate narrow meter')
_,_,desktop,meter=cue(0,true,false,false,0,true,{width=567,height=314})
check(not meter and desktop=='BEAMS: ON\nGo quiet','Short desktop lost the quiet cue')
local _,_,shieldButton,shieldMeter=cue(0,false,false,false,0,false,{protection=3.9})
check(shieldMeter and shieldButton=='BEAMS: OFF\nSpawn protection • 3.9s','Wide Beams button invites arming during spawn protection')
local _,_,shieldPad=cue(0,false,false,false,0,false,{protection=3.9,gamepad=true})
check(shieldPad=='BEAMS: OFF [RB/R1]\nSpawn protection • 3.9s','Controller hides the spawn-protection countdown')
local _,_,afterShield=cue(0,false,false,false,0,false,{protection=0})
check(afterShield=='BEAMS: OFF\n[E] to turn on','Expired shield leaves the Beams prompt blocked')
local _,_,wideFiring=cue(0,false,true,true,0,true)
check(wideFiring=='BEAMS: ON\nAttacking • 3.0s left','Wide beam button hides firing phase')
local _,_,wideCooldown=cue(4.9,true,false,false,0,true)
check(wideCooldown=='BEAMS: ON\nCooldown 4.9s · go quiet','Wide beam button hides cooldown phase')
local timeout,_,timeoutButton=cue(4.9,false,false,false,0,true,{interrupted=3})
check(timeout=='Beam interrupted · 4.9s' and timeoutButton=='BEAMS: ON\nBeam interrupted · 4.9s','Timed-out beam looked like an ordinary release')
local compactTimeout,_,compactTimeoutButton=cue(4.9,true,false,false,0,true,{interrupted=3,width=520,height=240,touch=true})
check(compactTimeout=='Interrupted · 4.9s' and compactTimeoutButton=='BEAMS: ON\nInterrupted · 4.9s','Short timeout did not fit the compact cue')
local staleTimeout=cue(4.9,true,false,false,0,true,{interrupted=2})
check(staleTimeout=='Cooldown 4.9s · go quiet','Prior timeout leaked into a later cast cooldown')
local expiredTimeout=cue(0,false,false,false,0,true,{interrupted=3})
check(expiredTimeout=='Aim and speak','Timeout cue outlived the server cooldown')
local stuck={localReady=false,localCheckPending=true,localCheckStalled=true}
check(short(stuck,0,false,false,false,0,false)=='BEAMS: OFF\nVoice check stuck','Stalled local check still looks like ordinary connecting')
local _,_,wideStuck,stuckMeter=cue(0,false,false,false,0,false,{localReady=false,localCheckPending=true,localCheckStalled=true})
check(wideStuck=='BEAMS: OFF\nVoice check stuck · Wait or rejoin' and not stuckMeter,'Full HUD omitted stalled check guidance')
check(short({localReady=false,localCheckPending=true,localCheckStalled=true,voiceStatus='denied'},0,false,false,false,0,false)=='BEAMS: OFF\nCheck voice settings','Stalled local check masked server denial')
check(short({localReady=false,localCheckPending=false,localCheckStalled=true},0,false,false,false,0,false)=='BEAMS: OFF\nOpen mic settings','Stalled check guidance survived local completion')
print('PASS '..n..' VoiceReactor contracts with UI doubles; no Studio or live mic')
'''
s=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
start=s.index('  captureHint=not alive')
end=s.index('\n end\n meterText.Text=',start)
status_code=r'''
 state=state or {}
 local testFlying=state.flying
 local viewport={X=state.width or 1280,Y=state.height or 381}
 local talkTarget=state.nearNpc and {} or nil
 local alive,windowFocused,protectionRemaining,knocked,rolling,touch=not state.dead,not state.unfocused,state.protection or 0,false,state.rolling,state.touch==true
 local mic={ready=state.localReady~=false,eligible=state.localEligible==true,checkPending=state.localCheckPending,signalUnavailable=state.invalidSignal==true,missingInput=state.missingInput==true,
  checkStalled=state.localCheckStalled,
  input=(state.mutedInput or state.inactiveInput or state.invalidSignal) and
   {Muted=state.mutedInput,Active=not state.inactiveInput,Parent=not state.detachedInput} or nil}
 local devPanel={Visible=state.tools==true}
 local UIS={GetFocusedTextBox=function()return state.typing end}
 local humanoid={PlatformStand=state.platform}
 local data={micReady=state.serverReady~=false,voiceStatus=state.voiceStatus,voiceEligible=state.voiceEligible==true or state.voiceStatus==nil}
''' + s[s.index('local function voiceEligibilityHint('):s.index('-- Process every server transition')] + '''
 local eligibilityHint,inputMuted,localVoiceRetry,localVoiceStalled=voiceEligibilityHint(true)
 local p={GetAttribute=function(_,key)
  if key=='SustainedSequence' then return state.sequence or 3 end
  if key=='SustainedInterruptedSequence' then return state.interrupted end
  return 3
 end}
 local serverNow=0
 local sustainedControl={armed=armed,attack=attack,gate={needsQuiet=quiet,onset=onset},unconfirmedUntil=state.unconfirmed and os.clock()+10 or nil}
 local muted,gold='muted','gold'
 local meterFill={}
 local function blocked() return false end
 local function beamBlocked() return not mic.ready or data.voiceEligible~=true or blocked() end
 local captureHint
 local beamFloorReady=state.hallApron~=true
 local castButton=state.button or {}
 state.button=castButton
 local meterText,power,academy={},state.power or 0,state.academy or {VoiceReactor=Reactor,voiceThreshold={},gamepad=state.gamepad,narrowTouchActions=state.narrow,trainingNeedsCloser=function()return state.trainingFar end}
 state.academy=academy
 academy.reactor=academy.reactor or Reactor.new({})
''' + s[s.index(' local dockVoice='):s.index(' meter.Visible=gameplayVisible and showVoiceMeter')] + s[start:end] + s[s.index('\n meterText.Text=',end):s.index(' local shortLandscape=',end)] + s[s.index(' local castCaption\n'):s.index(' -- Keep attack duration/cooldown distinct')] + '''
 return captureHint,meterFill.BackgroundColor3,castButton.Text,showVoiceMeter,meterText.Text,academy.voiceThreshold.Visible,academy.reactor.track
'''
toggle_label=s[s.index('local function castVoiceTitle('):s.index('local function toggleVoice(')] + s[s.index('local function screamToggleLabel('):s.index('local function releaseCapture(')]
payload=setup+module+checks.replace('local function cue(',toggle_label+'local function cue(').replace('__STATUS_CODE__',status_code)

def run(source, expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.reactor-',dir=R/'tests',delete=False,encoding='utf-8') as f:
  f.write(source);p=Path(f.name)
 try:
  result=subprocess.run(['luau',str(p)],cwd=R,capture_output=True,text=True)
 finally:p.unlink()
 if expected:
  assert result.returncode and expected in result.stderr,result.stdout+result.stderr
  print('PASS control: '+expected)
 else:
  assert result.returncode==0,result.stderr
  print(result.stdout,end='')

run(payload)
if '--negative-controls' in sys.argv:
 for old,new,expected in [
  ('if powerChanged then self.fill.Size=UDim2.fromScale(power,1) end',
   'self.fill.Size=UDim2.fromScale(power,1)','Silent meter wrote 60 sizes and 0 colors'),
  ('local paletteChanged=enabled~=lastEnabled','local paletteChanged=true',
   'Silent meter wrote 0 sizes and 1680 colors'),
  ('if height~=heights[i] then','if true then','First sample did not change exactly the fill'),
  ('sampled=power>0 or samplesToClear>0','sampled=true','A silent, empty waveform rotated'),
  ('sampled=power>0 or samplesToClear>0','sampled=power>0','Silence fabricated activity'),
  ('local geometryChanged=reduced~=lastReduced or (reduced and powerChanged or not reduced and sampled)',
   'local geometryChanged=sampled','Reduced motion did not immediately use current power'),
  ('wideAccess=showVoiceMeter and viewport.X>=540','wideAccess=showVoiceMeter and viewport.X>=820','Idle microphone problem repeated in center meter'),
  ('if wideAccess then showVoiceMeter=false end','','Idle microphone problem repeated in center meter'),
  (' and not rolling and not testFlying and not UIS:GetFocusedTextBox()','','Missing input warning lost when action occupied'),
  ('wideAccess and "No mic · Check Roblox Voice" or ','','Missing or ambiguous single voice action'),
  ('compactVoice or protectionRemaining>0 or inputMuted', 'compactVoice or inputMuted', 'Wide Beams button invites arming during spawn protection'),
  ('academy.gamepad and "Press to turn on" or ', '', 'Controller compact OFF shows the wrong input'),
  ('academy.gamepad and academy.narrowTouchActions and "RB/R1"', 'false', 'Narrow controller OFF lost its binding'),
  ('(status or "RB/R1")', '(status or "Tap to turn off")', 'Narrow controller ON uses a touch hint'),
  ('or not beamFloorReady and (compactVoice and "Enter PvP floor" or "Step onto the PvP floor")', '',
   'Armed Hall apron invites an ineffective attack'),
  ('status=captureHint','status=nil','Short cooldown hides the quiet cue'),
  ('mic.checkPending==false','mic.checkPending==true','Local check failure hid the game retry action'),
  ('retryOnTouchToggle and (academy.narrowTouchActions and "Mic settings" or "Open mic settings") or','', 'Completed local voice check failed to direct retry'),
  ('and interrupted==sequence','and true','Prior timeout leaked into a later cast cooldown'),
  ('compact and "Interrupted · %.1fs" or "Beam interrupted · %.1fs"','"Beam interrupted · %.1fs"','Short timeout did not fit the compact cue'),
  ('or academy.trainingNeedsCloser() and "Move closer"','', 'Short beam cue contradicted the training guide'),
  ('and not portraitVoiceFolded\n  and not','\n  and not','Instantiated portrait idle meter or lost button guidance: No mic'),
  ('portraitVoiceFolded and "BEAMS: OFF · Voice chat unchanged"','portraitVoiceFolded and "BEAMS: OFF"','Instantiated portrait idle meter or lost button guidance: No mic'),
  ('or portraitIdleVoice and','or false and','Portrait idle duplicates toggle or loses live mic'),
  ('and string.format("LIVE MIC %d%%\\nVoice chat unchanged",math.floor(power*100))','and "Voice chat unchanged"','Portrait idle duplicates toggle or loses live mic'),
  (' and not dockVoice','', 'Phone layout lost ready instructions or live input rail'),
  ('academy.reactor:DockTrack(dockVoice and castButton or nil)','', 'Phone firing lost its mic strip or firing instructions'),
  ('UDim2.fromOffset(10,3)','UDim2.fromOffset(10,38)','Mic input rail overlaps Cast text or attack/cooldown rail'),
  ('viewport.Y>=315','viewport.Y>=314','Short cue disappears one pixel early'),
  ('viewport.Y>=315','viewport.Y>=316','Short cue leaks into full meter layout'),
  ('if not mic.ready or serverReady~=true then','if serverReady~=true then','Local mic unavailable reported ready'),
  ('or sustainedControl and not sustainedControl.armed and inputHelp','','Missing input warning lost when action occupied'),
  ('if input.Active==false then','if false then', 'Inactive input was labeled as connecting'),
  ('if mic.signalUnavailable then','if false then', 'Invalid signal was labeled as connecting'),
  ('elseif mic.eligible then','elseif false then','Missing input was labeled as connecting'),
  ('gamepad and "Check Roblox Voice" or "Waiting for mic input"', '"Waiting for mic input"', 'Missing or ambiguous single voice action'),
  ('if mic.missingInput then','if false then','Confirmed missing input lacked Roblox Voice guidance'),
  ('or not mic.ready or data.micReady~=true or sustainedControl.armed','or sustainedControl.armed','Button hid the concrete input problem'),
  ('academy.narrowTouchActions and "Mic settings" or "Open mic settings"','"Open mic settings"',
   'Narrow local retry lost its short cue'),
  (' and not retryOnTouchToggle' ,'', 'Tablet retry left a redundant card or hid the Settings action'),
  ('if castCaption~=academy.castCaption then','if true then','Settled Beams caption was repeatedly written'),
  ('and not (not touch and viewport.X>=820 and talkTarget~=nil)','', 'Desktop TALK hides the quiet cue'),
  ('elseif localVoiceStalled then', 'elseif false then','Missing or ambiguous single voice action'),
  ('"No mic access · Retry in Settings"','"Retry in Settings"','Missing or ambiguous single voice action'),
  ('status="Tap to turn on · Voice chat unchanged"','status="Tap to turn on"','Phone OFF loses its toggle or social-voice explanation'),
  ('elseif eligibilityHint then', 'elseif false then','Denied short cue suggests arming'),
  (r'localVoiceRetry and "NO MIC ACCESS\nRetry in Settings" or eligibilityHint',
   'false','Pending server check offered the wrong meter guidance'),
  (r'compact and "VOICE DELAYED\nAuto-retrying"', r'compact and "VOICE DELAYED\nOpen Settings"',
   'Delayed server check hid the automatic retry'),
  ('if inputMuted then','if false then','Inactive input masked mute guidance'),
  (' or sustainedControl.armed and (voiceActive or voiceCooldown>0)','', 'Wide beam button hides firing phase'),
 ]:
  assert payload.count(old)==1,old
  run(payload.replace(old,new),expected)
targets=s[s.index('local function playerTargetInfo'):s.index('local sprintButton=')]
assert ' HP' not in targets and 'humanoid.MaxHealth' not in targets
assert 'local fraction=current/maximum' in s and 'fillBar(hf,fraction)' in s, 'Player health was removed'
assert 'academy.reactor:Step(power,dt,data.settings.reducedShake' in s
