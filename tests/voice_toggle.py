"""Actual voice toggle helper with mocked availability; no UI/device evidence."""
from pathlib import Path
import subprocess
import sys
import tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text();a=s.index('local function toggleVoice(');b=s.index('local function releaseCapture(',a)
flight_start=s.index('connectClient(p:GetAttributeChangedSignal("TestFlight")')
flight=s[flight_start:s.index('connectClient(UIS.GamepadDisconnected',flight_start)]
respawn_line=next(line for line in s.splitlines() if line.startswith('connectClient(p.CharacterRemoving,') and 'hitFeedback:DiscardThrough' in line)
suspend_start=s.index('local function suspendGameplay()')
suspend=s[suspend_start:s.index('connectClient(UIS.WindowFocusReleased',suspend_start)]
protection_start=s.index('connectClient(p:GetAttributeChangedSignal("ProtectionEnds")')
protection=s[protection_start:s.index('\n;(function()',protection_start)]

setup='''
local unavailable=false;local windowFocused=true
local academy={lockLostUntil=0,incomingHit={}} -- Presentation dependency; voice assertions remain unchanged.
local mic={ready=true}
local data={micReady=true}
local workspace={GetServerTimeNow=function()return 0 end}
local flying=false
local p={GetAttribute=function(_,name)if name=="TestFlight" then return flying end end,
 GetAttributeChangedSignal=function(_,name)assert(name=="TestFlight");return {} end}
local flightChanged
local function connectClient(_,callback)flightChanged=callback end
local captureSource;local cancels=0
local function cancelCapture()cancels+=1;captureSource=nil end
local blocked=function()return unavailable end
local beamBlocked=function()return flying or blocked() end;local voiceEligibilityHint=function()return nil end
local calls=0;local sustainedControl={armed=false}
function sustainedControl:SetArmed(v)self.armed=v;calls+=1 end
local notices={};local noticeKey;local removedKey
local notifications={Remove=function(_,key)removedKey=key end}
local function notify(message,_,key)table.insert(notices,message);noticeKey=key end
'''
checks='''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
toggleVoice();check(sustainedControl.armed and calls==1,'Available gameplay could not arm')
check(notices[1]:match('^[^\\n]+\\n[^\\n]+$')~=nil,'ON notice regressed from two short lines')
check(notices[1]:find('Speech can fire',1,true) and notices[1]:find('OFF to talk',1,true),'ON notice omits speech risk or talk control')
unavailable=true;toggleVoice();check(not sustainedControl.armed and calls==2,'Unavailable gameplay prevented pause')
toggleVoice();check(not sustainedControl.armed and calls==2,'Menu/protection/mic block allowed hidden arming')
unavailable=false;windowFocused=false;toggleVoice();check(not sustainedControl.armed and calls==2,'Unfocused toggle armed voice')
windowFocused=true;toggleVoice();check(sustainedControl.armed and calls==3,'Fresh available action did not arm')
windowFocused=false;toggleVoice();check(not sustainedControl.armed and calls==4,'Unfocused pause was rejected')
sustainedControl=nil;toggleVoice();check(calls==4,'Legacy mode attempted automatic toggle')
for _,touch in ipairs({false,true}) do
 check(string.find(screamToggleLabel(true,touch),'BEAMS: ON',1,true)~=nil,'Missing explicit ON status')
 check(string.find(screamToggleLabel(false,touch),'BEAMS: OFF',1,true)~=nil,'Missing explicit OFF status')
 check(string.find(screamToggleLabel(false,touch),touch and 'Tap to turn on' or '[E] to turn on',1,true)~=nil,'Missing toggle action hint')
end
check(string.find(notices[#notices],'Voice chat is unchanged',1,true)~=nil,'Pause notice implies voice mute')
local pad={UserInputType={Name="Gamepad1"}}
sustainedControl={armed=false,SetArmed=function(self,v)self.armed=v end}
windowFocused=true;data.micReady=false;toggleVoice(pad)
check(not sustainedControl.armed and not academy.beamController,'Pending mic confirmation armed Beams')
check(notices[#notices]=='Beams stay OFF. Wait for the mic to connect, then turn Beams on.' and noticeKey=='voice',
 'Pending mic confirmation omitted the retry guidance')
data.micReady=true
check(not sustainedControl.armed,'Mic confirmation armed Beams without another press')
toggleVoice(pad)
check(sustainedControl.armed and academy.beamController==pad.UserInputType,'A fresh controller press after confirmation did not arm')
data.micReady=false;toggleVoice(pad)
check(not sustainedControl.armed,'Pending mic confirmation prevented turning Beams off')
data.micReady=true
local wasPaused={armed=false,SetArmed=function()error('Test Flight allowed arming')end}
sustainedControl=wasPaused;windowFocused=true;flying=true;toggleVoice()
check(notices[#notices]=='Turn Fly off to use Beams.' and noticeKey=='testFlight','Test Flight toggle omitted its recovery action')
flying=false
sustainedControl={armed=true,SetArmed=function(self,v)self.armed=v end}
flying=true;flightChanged()
check(not sustainedControl.armed,'Test Flight did not disarm live voice')
flying=false;flightChanged()
check(removedKey=='testFlight','Landing left stale Fly guidance queued')
check(not sustainedControl.armed,'Landing automatically re-armed live voice')
sustainedControl=nil;captureSource="keyboard"
flying=true;flightChanged()
check(captureSource==nil and cancels==1,'Test Flight did not cancel legacy capture')
flying=false
-- Use the actual toggle helper, controller, gate and server adapter together.
local Gate=require('../src/ReplicatedStorage/Shared/VoiceActivation')
local Controls=require('../src/StarterPlayer/StarterPlayerScripts/SustainedControls')
local Adapter=require('../src/ServerScriptService/SustainedAttackAdapter')
local api=Adapter.new(require('../src/ReplicatedStorage/Shared/SustainedAttack'),require('../src/ReplicatedStorage/Shared/VoiceCombat'),function()return 1 end)
local server=api.New();local now=0;local sent={};local mic={ready=true,power=0}
local context={origin=0,character={},level=1,amplifier=false}
sustainedControl=Controls.new(Gate.new(),function(verb,arg)
 table.insert(sent,verb)
 if verb=='SustainedBegin' then api.Begin(server,now,arg,context)
 elseif verb=='SustainedPulse' then api.Pulse(server,now,arg,context)
 elseif verb=='SustainedStop' then api.Stop(server,now,arg) end
end,function()return 20 end)
local function advance(seconds,power)
 mic.power=power
 for _=1,math.floor(seconds/.05+.5) do
  now+=.05;local active=server.protocol.active
  sustainedControl:Step(.05,now,mic.power,true,now>=server.protocol.nextStart,active~=nil,active and active.sequence)
  api.Step(server,now,context,function()return {},{} end)
 end
end
windowFocused=true;sustainedControl:ObserveAvailability(true)
advance(.4,0);advance(.4,.8)
check(server.protocol.active~=nil,'Toggle fixture did not start an attack')
toggleVoice()
check(not sustainedControl.armed and not sustainedControl.attack and not server.protocol.active and sent[#sent]=='SustainedStop','OFF did not explicitly stop the active attack')
check(mic.ready and mic.power==.8,'OFF changed microphone readiness or input')
local readyAt=server.protocol.nextStart;local pausedCount=#sent
check(readyAt>now,'OFF bypassed cooldown')
advance(.4,0);advance(.4,.8)
check(#sent==pausedCount,'OFF emitted combat messages')
toggleVoice();advance(.4,0);advance(.4,.8)
check(not server.protocol.active and #sent==pausedCount and server.protocol.nextStart==readyAt,'ON bypassed cooldown')
toggleVoice();sustainedControl:ObserveAvailability(false);sustainedControl:ObserveAvailability(true)
advance(11,0);advance(.4,.8)
check(not sustainedControl.armed and #sent==pausedCount,'Availability/respawn-like recovery re-enabled OFF')
toggleVoice();advance(.4,.8)
check(not server.protocol.active,'ON while speaking bypassed fresh quiet')
advance(.4,0);advance(.4,.8)
check(server.protocol.active~=nil,'ON failed after cooldown and fresh quiet')
toggleVoice();local finalCount=#sent;advance(1,.8)
check(#sent==finalCount and not server.protocol.active,'OFF repeatedly stopped or restarted')
-- Dispatch the actual CharacterRemoving callback with mocked character services.
local removalCallback,protectionCallback;local p={CharacterRemoving={}}
local protectionEnds=0
function p:GetAttribute(name)assert(name=="ProtectionEnds");return protectionEnds end
function p:GetAttributeChangedSignal(name)return name end
local function connectClient(signal,callback)
 if signal==p.CharacterRemoving then removalCallback=callback else protectionCallback=callback end
end
local hitFeedback={DiscardThrough=function()end}
local sprintStops,captureCancels=0,0
local function setSprint()sprintStops+=1 end
local function cancelCapture()captureCancels+=1 end;local closeConversation=nil
__RESPAWN_CALLBACK__
__PROTECTION_CALLBACK__
removalCallback();sustainedControl:ObserveAvailability(false);sustainedControl:ObserveAvailability(true)
advance(.4,0);advance(.4,.8)
check(not sustainedControl.armed and #sent==finalCount,'Actual removal callback lost OFF choice on respawn-like recovery')
advance(11,0);toggleVoice();advance(.4,0);advance(.4,.8)
check(server.protocol.active~=nil,'Removal setup did not start an attack')
removalCallback()
check(not sustainedControl.armed and not server.protocol.active and sent[#sent]=='SustainedStop','Actual removal callback did not stop and disarm')
sustainedControl:ObserveAvailability(false);sustainedControl:ObserveAvailability(true)
advance(11,0);advance(.4,.8)
check(not sustainedControl.armed and not server.protocol.active and mic.ready,'Respawn-like recovery resumed attacks or disabled mic')
toggleVoice();advance(.4,0);advance(.4,.8)
check(server.protocol.active~=nil,'Protected return setup did not start an attack')
local sprintBefore,captureBefore=sprintStops,captureCancels
protectionEnds=now+5;protectionCallback()
check(not sustainedControl.armed and not server.protocol.active and sent[#sent]=='SustainedStop','Same-avatar protection did not stop and disarm')
check(sprintStops==sprintBefore+1 and captureCancels==captureBefore+1,'Protected return left locomotion or capture running')
local beforeQuiet=#sent
advance(6,0);advance(.4,.8)
check(not server.protocol.active and #sent==beforeQuiet and mic.ready,'Protected return automatically restarted or disabled the mic')
toggleVoice();advance(.4,0);advance(.4,.8)
check(server.protocol.active~=nil,'Deliberate re-arm failed after protected return')
protectionEnds=0;protectionCallback()
check(sustainedControl.armed and server.protocol.active,'Cleared protection update disarmed an active cast')
protectionEnds=now-1;protectionCallback()
check(not sustainedControl.armed and not server.protocol.active,'Late protection grant did not disarm')
-- Deliver Begin after the local OFF, then expose its live acknowledgement before Stop arrives.
protectionEnds=0;advance(6,0);toggleVoice();advance(.4,0)
local deliver=sustainedControl.send
local pending={}
sustainedControl.send=function(verb,arg)table.insert(pending,{verb,arg})end
advance(.4,.8)
local inFlight=#pending
check(inFlight>=2 and pending[1][1]=='SustainedBegin' and sustainedControl.attack
 and not server.protocol.active,'Delayed Begin setup did not leave a cast pending')
local delayedSequence=pending[1][2].sequence
for index=2,inFlight do
 local verb,arg=table.unpack(pending[index])
 check(verb=='SustainedPulse' and arg.sequence==delayedSequence and arg.sample==index-1,
  'In-flight pulses lost order or sequence')
end
toggleVoice()
local stopIndex=inFlight+1
check(not sustainedControl.armed and not sustainedControl.attack and #pending==stopIndex
 and pending[stopIndex][1]=='SustainedStop' and pending[stopIndex][2]==delayedSequence,'OFF did not queue a matching Stop for delayed Begin')
deliver(table.unpack(pending[1]))
check(server.protocol.active and server.protocol.active.sequence==delayedSequence,'Server did not accept in-flight Begin')
for index=2,inFlight do
 advance(.15,.8)
 deliver(table.unpack(pending[index]))
 check(server.intent and server.intent.sample==index-1,'An ordered pulse did not reach the in-flight cast')
end
advance(.1,.8) -- The controller now sees the old sequence active with a Stop still in transit.
check(not sustainedControl.armed and not sustainedControl.attack and #pending==stopIndex
 and server.protocol.active,'Late acknowledgement resumed local attack or emitted another request')
deliver(table.unpack(pending[stopIndex]))
check(not server.protocol.active and server.protocol.nextStart>now,'Delayed Stop did not end the matching cast and start cooldown')
advance(7,.8)
check(not sustainedControl.armed and not server.protocol.active and #pending==stopIndex
 and now>server.protocol.nextStart and mic.power==.8,'Continued loud input restarted Beams after delayed Stop')
print('PASS '..checks..' actual voice toggle checks with mocked availability')
'''
checks=checks.replace('__RESPAWN_CALLBACK__',respawn_line).replace('__PROTECTION_CALLBACK__',suspend+protection)
def run(payload, expected_failure=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.voice_toggle_',dir=root/'tests',delete=False) as f:
        path=Path(f.name);f.write(payload)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
        if expected_failure:
            assert result.returncode!=0 and expected_failure in result.stderr, result.stdout+result.stderr
            print('PASS negative control caught: '+expected_failure)
        else:
            assert result.returncode==0,result.stdout+result.stderr
            print(result.stdout,end='')
    finally:
        path.unlink()

payload=setup+s[a:b]+flight+checks
run(payload)
if '--negative-controls' in sys.argv:
    needle='or beamBlocked() or data.micReady~=true) then'
    assert payload.count(needle)==1
    run(payload.replace(needle,'or beamBlocked()) then'), 'Pending mic confirmation armed Beams')
    needle='if not sustainedControl.armed and (localVoiceRetry or not windowFocused or beamBlocked() or data.micReady~=true) then'
    assert payload.count(needle)==1
    run(payload.replace(needle,'if data.micReady~=true or not sustainedControl.armed and (not windowFocused or beamBlocked()) then'),
        'Pending mic confirmation prevented turning Beams off')
    needle='  notifications:Remove("testFlight");return\n end\n'
    assert payload.count(needle)==1
    run(payload.replace(needle,needle+' if true then return end\n'),
        'Test Flight did not disarm live voice')
    run(payload.replace(needle,'  return\n end\n'),
        'Landing left stale Fly guidance queued')
    # Isolated fault injection into actual controller instances; production files untouched.
    needle="toggleVoice()\ncheck(not sustainedControl.armed and not sustainedControl.attack and not server.protocol.active"
    assert payload.count(needle)==1
    run(payload.replace(needle,"sustainedControl.Cancel=function()end\n"+needle),
        'OFF did not explicitly stop the active attack')
    needle="advance(11,0);advance(.4,.8)\ncheck(not sustainedControl.armed and #sent==pausedCount"
    assert payload.count(needle)==1
    run(payload.replace(needle,'sustainedControl:SetArmed(true)\n'+needle),
        'Availability/respawn-like recovery re-enabled OFF')

    needle='  suspendGameplay()'
    assert payload.count(needle)==1
    run(payload.replace(needle,'  setSprint(false)'),
        'Same-avatar protection did not stop and disarm')
    needle=' and (p:GetAttribute("ProtectionEnds") or 0)>0'
    assert payload.count(needle)==1
    run(payload.replace(needle,''),
        'Cleared protection update disarmed an active cast')
    run(payload.replace(needle,' and (p:GetAttribute("ProtectionEnds") or 0)>now'),
        'Late protection grant did not disarm')
    needle='deliver(table.unpack(pending[stopIndex]))'
    assert payload.count(needle)==1
    run(payload.replace(needle,'deliver("SustainedStop",delayedSequence+1)'),
        'Delayed Stop did not end the matching cast and start cooldown')
    needle='advance(.1,.8) -- The controller now sees'
    assert payload.count(needle)==1
    run(payload.replace(needle,'sustainedControl.armed=true;'+needle),
        'Late acknowledgement resumed local attack or emitted another request')
