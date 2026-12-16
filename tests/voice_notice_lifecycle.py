"""Actual client wiring/controller/queue with simulated lifecycle and frame time."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
reactor=(root/'src/StarterPlayer/StarterPlayerScripts/VoiceReactor.luau').read_text()
compact_landscape=reactor[reactor.index('function Reactor.CompactLandscape('):reactor.index('function Reactor.Layout(')]
constructor=client[client.index(' sustainedControl=sustainedControl.new('):client.index(' ownClient(function() sustainedControl:Destroy()')]
constructor=constructor.replace('sustainedControl=sustainedControl.new(', 'sustainedControl=Controls.new(',1)

beam_blocked=client[client.index('local function beamBlocked()'):client.index('local function screenFeedbackAllowed()')]
toggle=client[client.index('local function castVoiceTitle('):client.index('local function releaseCapture(')]
notice_clear=client[client.index(' if academy.muteNoticePending'):client.index(' -- The optional gear hint')]
removal=next(line for line in client.splitlines() if line.startswith('connectClient(p.CharacterRemoving,') and 'hitFeedback:DiscardThrough' in line)
start=client.index('local function suspendGameplay()')
suspend=client[start:client.index('connectClient(UIS.WindowFocusReleased',start)]
assert 'sustainedControl:SetArmed(false)' in suspend
payload='''
local Queue=require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')
local Controls=require('../src/StarterPlayer/StarterPlayerScripts/SustainedControls')
local VoiceActivation=require('../src/ReplicatedStorage/Shared/VoiceActivation')
local Reactor={}
'''+compact_landscape+'''
local clientDestroyed=false
local academy={lockLostUntil=0,incomingHit={}} -- Presentation dependency; voice-notice assertions remain unchanged.
local gui={Enabled=true,AbsoluteSize={X=750,Y=381}}
local GuiService={MenuIsOpen=false}
local modal={Visible=false}
local openedTab
local function toggleTab(tab,resetScroll)
 openedTab=tab
 modal.Visible=true
end
local UIS={TouchEnabled=true,PreferredInput="Touch"}
local Enum={PreferredInput={Gamepad="Gamepad"}}
local Vector2={new=function(x,y)return {X=x,Y=y}end}
local TextService={GetTextSize=function(_,text,size)
 return {X=(utf8.len(text) or #text)*size*.46,Y=size}
end}
local notifications=Queue.new();local sustainedControl;local windowFocused=true
local action={FireServer=function()end};local unavailable=false
local function blocked()return unavailable end
local inputMuted=false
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
local Config={CompactCity=true}
local data={micReady=true,voiceEligible=true}
local p={CharacterRemoving={},GetAttribute=function(_,name)if name=='TestFlight' then return false end;assert(name=='ProtectionEnds');return shieldUntil end}
local removalCallback
local function connectClient(_,fn)removalCallback=fn end
local hitFeedback={DiscardThrough=function()end};local function setSprint()end
local function cancelCapture()end;local closeConversation=nil
'''+beam_blocked+constructor+toggle+removal+suspend+'\nlocal function renderVoiceNotice()\n local localVoiceRetry,localVoiceStalled=retryAvailable,stalled\n'+notice_clear+'\nend\n'+'''
local checks=0;local function check(ok,msg)assert(ok,msg);checks+=1 end
local touchPress={UserInputType={Name="Touch"}}
retryAvailable=true;mic.ready=false;data.micReady=false
toggleVoice(touchPress)
check(openedTab=="Settings" and modal.Visible and not sustainedControl.armed,
 'Recoverable touch mic denial did not open Settings without arming')
check(not notifications.active,'Opening Settings queued redundant retry guidance')
modal.Visible=false;openedTab=nil
local mousePress={UserInputType={Name="MouseButton1"}}
UIS.PreferredInput="KeyboardAndMouse"
toggleVoice(mousePress)
check(openedTab=="Settings" and modal.Visible and not sustainedControl.armed,
 'Hybrid mouse click did not open Settings without arming')
modal.Visible=false;openedTab=nil
UIS.TouchEnabled=false
toggleVoice(mousePress)
check(not openedTab and not modal.Visible and not sustainedControl.armed and notifications.active.text==retryText,
 'Mouse-only retry changed its existing notice or action')
UIS.TouchEnabled=true
UIS.PreferredInput="Touch"
toggleVoice()
check(not openedTab and notifications.active and notifications.active.text==retryText,
 'Keyboard retry guidance opened Settings or lost the existing notice')
toggleVoice({UserInputType={Name="Gamepad1"}})
check(not openedTab and not modal.Visible and not sustainedControl.armed,
 'Controller retry opened the touch Settings shortcut')
retryAvailable=false;mic.ready=true;data.micReady=true
renderVoiceNotice()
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
notifications=Queue.new();unavailable=false;mic.ready=false;mic.missingInput=true;data.micReady=false
toggleVoice()
check(not sustainedControl.armed and notifications.active.text:find('Roblox mic controls',1,true)
 and notifications.active.text:find('residents',1,true),'Missing input omitted device guidance or overworld alternative')
notifications=Queue.new();Config.ResonanceLayout=true;toggleVoice()
check(not notifications.active.text:find('residents',1,true) and notifications.active.text:find('Roblox mic controls',1,true),
 'Missing input sent an arena player to overworld residents')
notifications=Queue.new();notify("Saving is unavailable",true,"save");toggleVoice()
check(notifications.pending[1] and notifications.pending[1].key=="micMissing","Missing advice not queued behind save")
mic.missingInput=false;renderVoiceNotice()
check(#notifications.pending==0 and notifications.active.key=="save","Recovered input left stale advice or removed save")
Config.ResonanceLayout=nil;mic.missingInput=false;notifications=Queue.new();toggleVoice()
check(not notifications.active.text:find('Roblox mic controls',1,true),'Initial connection gave premature missing-device advice')
data.micReady=true;mic.ready=true
notifications=Queue.new();unavailable=true;shieldUntil=103
toggleVoice()
check(not sustainedControl.armed and notifications.active.text:find('Spawn protection blocked',1,true),
 'Shielded toggle omitted the reason or armed early')
shieldUntil=100;unavailable=false;toggleVoice()
check(sustainedControl.armed and notifications.active.text:find('Speech can fire',1,true),'Shield rejection persisted after expiry')
academy.VoiceReactor=Reactor
local cast={TextSize=13,Font="GothamBold",Visible=true,Parent={Visible=true},AbsoluteSize={X=260,Y=44}}
academy.castButton=cast
notifications=Queue.new()
sustainedControl:SetArmed(false)
notify('Old setup warning',true,'voice')
notify('Confirmed reward',false,'questReceipt')
toggleVoice()
check(sustainedControl.armed and notifications.active.key=='questReceipt' and #notifications.pending==0,
 'Fitting phone toggle retained stale voice guidance or disturbed a reward')
local function header()
 return castVoiceTitle(academy,cast,gui.AbsoluteSize,UIS.TouchEnabled,UIS.PreferredInput=="Gamepad",sustainedControl.armed)
end
check(screamToggleLabel(true,true,'Firing · 2.0s',false,false,header())==
 'BEAMS ON · Speech can fire · OFF to talk\\nFiring · 2.0s','Inline ON masked the independent firing line')
toggleVoice()
check(not sustainedControl.armed and header()=='BEAMS: OFF · Voice chat unchanged'
 and notifications.active.key=='questReceipt' and #notifications.pending==0,'Inline OFF lost state or queued an overlay')
for _,layout in ipairs({'narrow','intermediate','portrait','gamepad','hidden','disabled','desktop'}) do
 notifications=Queue.new()
 sustainedControl:SetArmed(false)
 cast.AbsoluteSize.X=layout=='narrow' and 170 or layout=='intermediate' and 230 or 260
 gui.AbsoluteSize=layout=='portrait' and {X=381,Y=750} or {X=750,Y=381}
 UIS.PreferredInput=layout=='gamepad' and "Gamepad" or "Touch"
 UIS.TouchEnabled=layout~='desktop'
 cast.Parent.Visible=layout~='hidden'
 gui.Enabled=layout~='disabled'
 toggleVoice()
 check(sustainedControl.armed and notifications.active and notifications.active.key=='voice',
  'Missing routine fallback for '..layout)
 if layout=='intermediate' then
  check(screamToggleLabel(true,true,'Aim and speak',false,false,header())=='BEAMS: ON\\nAim and speak',
   'Intermediate width replaced the ordinary Cast label')
 end
end
gui.Enabled=true;UIS.TouchEnabled=true
check(header()=='BEAMS ON · Speech can fire · OFF to talk','Returning to a suitable phone did not restore the title')
academy.phoneActionDock=true
cast.AbsoluteSize.X=212;cast.TextSize=12
check(header()=='BEAMS ON · Talk can fire · Tap OFF','Docked action lost the speech warning')
sustainedControl:SetArmed(false)
check(header()=='BEAMS OFF · Voice unchanged','Docked action lost the social voice state')
sustainedControl:SetArmed(true)
academy.phoneActionDock=false;cast.TextSize=13
cast.AbsoluteSize.X=310
check(header()=='BEAMS ON · Speech can fire · OFF to talk','Wide button dropped the explicit Beams label')
cast.AbsoluteSize.Y=36
check(not header(),'Short button hid the regular voice notice without room for two lines')
cast.AbsoluteSize.Y=44
notifications=Queue.new()
sustainedControl:SetArmed(false);unavailable=true;inputMuted=true
toggleVoice()
check(not sustainedControl.armed and notifications.active.key=='micMuted' and notifications.active.urgent,
 'Inline layout lost urgent microphone guidance')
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
 run(payload.replace('"BEAMS: OFF · Voice chat unchanged"','"BEAMS: OFF · Talk freely"'),'Inline OFF lost state or queued an overlay')
 run(payload.replace(' or inputName=="MouseButton1" and UIS.TouchEnabled',''),
  'Hybrid mouse click did not open Settings without arming')
 run(payload.replace('inputName=="MouseButton1" and UIS.TouchEnabled','inputName=="MouseButton1"'),
  'Mouse-only retry changed its existing notice or action')
 run(payload.replace('toggleTab("Settings",true)',''), 'Recoverable touch mic denial did not open Settings without arming')
 run(payload.replace('windowFocused and mic.missingInput then','windowFocused and mic.missingInput and not beamBlocked() then'),'Missing input omitted device guidance')
 run(payload.replace('notifications:Remove("micMissing")',''),'Recovered input left stale advice or removed save')
 run(payload.replace('if not inline then','if true then'),'Fitting phone toggle retained stale voice guidance')
 run(payload.replace('on,off="BEAMS ON · Talk can fire · Tap OFF"','on,off="BEAMS ON"'),'Docked action lost the speech warning')
 run(payload.replace('button.AbsoluteSize.X>=fit.width','true'),'Missing routine fallback for narrow')
 run(payload.replace('math.max(onBounds.X,offBounds.X)+16','math.max(onBounds.X,offBounds.X)-16'),'Missing routine fallback for intermediate')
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
