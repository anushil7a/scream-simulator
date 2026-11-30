"""Actual client wiring/controller/queue with simulated lifecycle and frame time."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
constructor=client[client.index(' sustainedControl=sustainedControl.new('):client.index(' ownClient(function() sustainedControl:Destroy()')]
constructor=constructor.replace('sustainedControl=sustainedControl.new(', 'sustainedControl=Controls.new(',1)

toggle=client[client.index('local function toggleVoice('):client.index('local function releaseCapture(')]
notice_clear=client[client.index(' if academy.muteNoticePending'):client.index(' -- The optional gear hint')]
removal=next(line for line in client.splitlines() if line.startswith('connectClient(p.CharacterRemoving,') and 'hitFeedback:DiscardThrough' in line)
start=client.index('local function suspendGameplay()')
suspend=client[start:client.index('connectClient(UIS.WindowFocusReleased',start)]
assert 'sustainedControl:SetArmed(false)' in suspend
payload='''
local Queue=require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')
local Controls=require('../src/StarterPlayer/StarterPlayerScripts/SustainedControls')
local VoiceActivation=require('../src/ReplicatedStorage/Shared/VoiceActivation')
local clientDestroyed=false
local academy={lockLostUntil=0,incomingHit={}} -- Presentation dependency; voice-notice assertions remain unchanged.
local notifications=Queue.new();local sustainedControl;local windowFocused=true
local action={FireServer=function()end};local unavailable=false
local function blocked()return unavailable end
local beamBlocked=blocked;local inputMuted=false
local retryAvailable=false
local stalled=false
local stalledText="Beams stay OFF. Wait for the voice check. If it stays stuck, leave and rejoin."
local retryText="Beams stay OFF. Open Menu, then Settings, and choose Retry Voice Access."
local voiceEligibilityHint=function()
 if inputMuted then return "Beams stay OFF. Unmute in Roblox, then turn Beams on.",true end
 if retryAvailable then return retryText,false,true end
 if stalled then return stalledText,false,false,true end
end
local function notify(text,urgent,key)notifications:Push(text,urgent,key)end
local shieldUntil=0
local workspace={GetServerTimeNow=function()return 100 end}
local mic={ready=true}
local data={micReady=true}
local p={CharacterRemoving={},GetAttribute=function(_,name)if name=='TestFlight' then return false end;assert(name=='ProtectionEnds');return shieldUntil end}
local removalCallback
local function connectClient(_,fn)removalCallback=fn end
local hitFeedback={DiscardThrough=function()end};local function setSprint()end
local function cancelCapture()end;local closeConversation=nil
'''+constructor+toggle+removal+suspend+'\nlocal function renderVoiceNotice()\n local localVoiceRetry,localVoiceStalled=retryAvailable,stalled\n'+notice_clear+'\nend\n'+'''
local checks=0;local function check(ok,msg)assert(ok,msg);checks+=1 end
local function noVoice(reason)
 check(not (notifications.active and notifications.active.key=='voice'),reason..': stale active voice notice')
 for _,entry in ipairs(notifications.pending) do check(entry.key~='voice',reason..': stale queued voice notice') end
end
for _,kind in ipairs({'respawn','unavailable','suspend'}) do
 notifications=Queue.new();sustainedControl:SetArmed(false)
 notify('Saving is unavailable',true);toggleVoice()
 check(sustainedControl.armed and #notifications.pending==1,'Setup did not queue ON behind warning')
 local armedText=notifications.pending[1].text
 if kind=='respawn' then removalCallback()
 elseif kind=='unavailable' then sustainedControl:ObserveAvailability(false)
 else suspendGameplay() end
 check(not sustainedControl.armed,'Lifecycle did not disarm')
 noVoice(kind)
 check(notifications:Step(1/60,true)=='Saving is unavailable','Clearing guidance lost save warning')
 for _=1,400 do check(notifications:Step(1/60,true)~=armedText,'Disarmed ON guidance replayed') end
end
-- Active ON is withdrawn too, without removing unrelated queued feedback.
notifications=Queue.new();toggleVoice();notify('Reward');notifications:Step(1/60,true)
suspendGameplay();noVoice('active');check(notifications:Step(1/60,true)=='Reward','Voice removal lost unrelated reward')
-- Initial automatic arming invalidates setup guidance even without a click.
notifications=Queue.new();sustainedControl.initialized=nil;unavailable=true;toggleVoice();unavailable=false
check(notifications.active.key=='voice','Setup refusal missing')
sustainedControl:ObserveAvailability(true);noVoice('initial arm')
-- A no-op observation must not discard current, valid status.
toggleVoice();local current=notifications.active
sustainedControl:ObserveAvailability(true)
check(notifications.active==current and current.key=='voice','No-op availability removed valid OFF guidance')
notifications=Queue.new();notify('Saving is unavailable',true,'save')
unavailable=true;inputMuted=true;toggleVoice();renderVoiceNotice()
check(notifications.pending[1].key=='micMuted','Muted input has no queued recovery guidance')
inputMuted=false;renderVoiceNotice()
check(#notifications.pending==0 and notifications.active.key=='save','Recovered input left a stale mute notice or removed the save warning')
for _,behindSave in ipairs({false,true}) do
 notifications=Queue.new();unavailable=true;retryAvailable=true
 if behindSave then notify('Saving is unavailable',true,'save') end
 toggleVoice();notify('Earned reward',false,'questReceipt');renderVoiceNotice()
 local retry=behindSave and notifications.pending[1] or notifications.active
 check(retry and retry.text==retryText,'Valid retry guidance was removed early')
 retryAvailable=false;renderVoiceNotice()
 local expected=behindSave and 'Saving is unavailable' or 'Earned reward'
 check(notifications:Step(0,false)==expected,'Stale retry survived or clearing it removed another active notice')
 for _,entry in ipairs(notifications.pending) do
  check(entry.text~=retryText,'Stale retry remained queued after check start')
 end
end
notifications=Queue.new();notify('Saving is unavailable',true,'save')
unavailable=true;stalled=true;toggleVoice();renderVoiceNotice()
check(not sustainedControl.armed and notifications.pending[1] and notifications.pending[1].text==stalledText,'Stall tap had no recovery guidance or armed')
stalled=false;renderVoiceNotice()
check(#notifications.pending==0 and notifications.active.key=='save','Stale stalled-check guidance survived or removed a save warning')
notifications=Queue.new();unavailable=true;shieldUntil=103
toggleVoice()
check(not sustainedControl.armed and notifications.active.text:find('Spawn protection blocked',1,true),
 'Shielded toggle omitted the reason or armed early')
shieldUntil=100;unavailable=false;toggleVoice()
check(sustainedControl.armed and notifications.active.text:find('Speech can fire',1,true),'Shield rejection persisted after expiry')
print('PASS '..checks..' voice notice lifecycle assertions; synthetic timing and callbacks')
'''
def run(source,failure=None):
 with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',suffix='.luau',dir=root/'tests',delete=False) as f:
  path=Path(f.name);f.write(source)
 try:
  result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,encoding='utf-8')
  if failure:
   assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
   print('PASS lifecycle negative control: '+failure)
  else:
   print(result.stdout,end='');assert result.returncode==0,result.stderr
 finally:path.unlink()
run(payload)
if '--negative-controls' in sys.argv:
 run(payload.replace('Spawn protection blocked that toggle. Turn Beams on when the countdown is gone.', 'Wait for gameplay.'),'Shielded toggle omitted the reason or armed early')
 run(payload.replace('notifications:Remove("micMuted")',''),'Recovered input left a stale mute notice')
 run(payload.replace('notifications:Remove("micRetry")',''),'Stale retry survived or clearing it removed another active notice')
 run(payload.replace('notifications:Remove("micStalled")',''),'Stale stalled-check guidance survived or removed a save warning')
 retry_key='localVoiceRetry and "micRetry" or '
 assert payload.count(retry_key)==1
 run(payload.replace(retry_key,''),'Stale retry survived or clearing it removed another active notice')
 needle='function() notifications:Remove("voice") end'
 assert payload.count(needle)==1
 run(payload.replace(needle,'function() end'),'respawn: stale queued voice notice')
 controls=(root/'src/StarterPlayer/StarterPlayerScripts/SustainedControls.luau').read_text()
 hook='if self.onArmedChanged then self.onArmedChanged(armed) end'
 assert controls.count(hook)==1
 require="require('../src/StarterPlayer/StarterPlayerScripts/SustainedControls')"
 run(payload.replace(require,'(function()\n'+controls.replace(hook,'')+'\nend)()'),'respawn: stale queued voice notice')
