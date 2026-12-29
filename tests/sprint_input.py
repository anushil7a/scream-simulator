"""Actual client control callbacks with mocked UI, character and input events."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
start=s.index('local sprinting=false');end=s.index('local function playerTargetInfo(',start)
hud_start=s.index('local sprintButton=button(')
hud=s[hud_start:s.index(';academy.surface(sprintButton)',hud_start)]
cast_start=s.index('local castButton=button(')
dodge_start=s.index('local dodgeButton=button(')
cast_hud=s[cast_start:s.index(';castButton.TextColor3',cast_start)]
dodge_hud=s[dodge_start:s.index(';academy.surface(dodgeButton)',dodge_start)]
focus_start_hud=s.index('controls.BackgroundTransparency=1',s.index('local controls=frame('))+len('controls.BackgroundTransparency=1')
hud_focus_logic=s[focus_start_hud:cast_start]
setup='''
local h={Health=100};local attrs={};local character={FindFirstChildOfClass=function()return h end}
local p={Character=character,GetAttribute=function(_,k)return attrs[k]end}
local windowFocused=true;local mic={ready=true};local GuiService={MenuIsOpen=false,MenuClosed={}};local gui={}
function gui:FindFirstChild(name)return self[name] end
local typing=false;local UIS={GetFocusedTextBox=function()return typing and {} or nil end}
local micPanel={Visible=false};local modal={Visible=false};local devPanel={Visible=false};local conversationPanel={Visible=false}
local workspace={GetServerTimeNow=function()return 10 end}
local academy={}
local data={micReady=true}
local Config={};local function blocked()return modal.Visible end
local controls={};local activateHud={}
local UDim2={fromOffset=function()end}
local function button(parent,name,_,_,_,activate)
 local widget={}
 parent[name]=widget;activateHud[name]=activate
 return widget
end
local began,ended,changed,disconnected,menuClosed
local noticePages=0;local noticeView={PageDown=function()noticePages+=1;return true end}
local keys={LeftShift='shift',V='v',B='B',M='M',ButtonY='y',ButtonB='b',ButtonR1='r1',ButtonR2='r2',ButtonL1='l1',ButtonL2='l2',ButtonL3='l3'}
local Enum={KeyCode=keys};UIS.InputBegan={};UIS.InputEnded={};UIS.InputChanged={};UIS.GamepadDisconnected={}
local function connectClient(signal,fn)
 if signal==UIS.InputBegan then began=fn elseif signal==UIS.InputChanged then changed=fn elseif signal==UIS.InputEnded then ended=fn elseif signal==GuiService.MenuClosed then menuClosed=fn else disconnected=fn end
end
local captureSource;local sustainedControl={armed=false,SetArmed=function(self,armed)self.armed=armed end};local actions={}
local buttonFeedback={};local menuCues=0;local failMenuCue=false
local function playGameplayCue(kind)
 assert(kind=='MenuClick')
 if failMenuCue then error('unavailable cue') end
 menuCues+=1
end
local function toggle()table.insert(actions,'menu')end
local function toggleTab(name)table.insert(actions,name)end
local blockedBeam=false
local function beamBlocked()return blockedBeam end
local function voiceEligibilityHint()return nil end
local function notify()table.insert(actions,'voice')end
local function requestTalk()table.insert(actions,'talk')end
local function dodge()table.insert(actions,'dodge')end
local function closeMenu()modal.Visible=false end
local function closeConversation()conversationPanel.Visible=false end
local function beginCapture(source)captureSource=source end
local function releaseCapture(source)if captureSource==source then captureSource=nil;table.insert(actions,'release') end end
local function cancelCapture()captureSource=nil;table.insert(actions,'cancel')end
local boardRequests=0
local messages={};local action={FireServer=function(_,verb,arg)if verb=='EchoBoard' then assert(arg==nil);boardRequests+=1;return end;assert(verb=='Sprint');table.insert(messages,arg)end}
'''
dispatch=s[s.index('function buttonFeedback.play('):s.index('local function button(')]
dispatch+=s[s.index('academy.noticeTriggerDown={}'):s.index('connectClient(p.CharacterRemoving,',s.index('connectClient(UIS.InputBegan,'))]
voice=s[s.index('local function toggleVoice('):s.index('local function screamToggleLabel(')]
disconnect=s[s.index('connectClient(UIS.GamepadDisconnected,'):s.index('\ndo\n local scope')]
focus_start=s.index('do\n local scope')
focus=s[focus_start:s.index('connectClient(p:GetAttributeChangedSignal("ProtectionEnds")',focus_start)]
party_start=s.index('local function suspendGameplay()')
party=s[party_start:s.index('connectClient(UIS.WindowFocusReleased,',party_start)]
checks='''
local count=0;local function check(v,msg)assert(v,msg);count+=1 end
setSprint(true);check(sprinting and #messages==1 and messages[1],'Start was not transmitted')
setSprint(true);check(#messages==1,'Unchanged request spammed server')
setSprint(false);check(not sprinting and #messages==2 and messages[2]==false,'Release did not stop sprint')
local cases={
 function(v)windowFocused=not v end,
 function(v)GuiService.MenuIsOpen=v end,function(v)typing=v end,
 function(v)modal.Visible=v end,function(v)devPanel.Visible=v end,
 function(v)conversationPanel.Visible=v end,function(v)h.Health=v and 0 or 100 end,
 function(v)if v then p.Character=nil else p.Character=character end end,
 function(v)attrs.KnockdownEnds=v and 11 or 0 end,
 function(v)h.PlatformStand=v end,function(v)h.Sit=v end,
 function(v)h.SeatPart=v and {} or nil end,
 function(v)academy.partyOpen=v end,
}
for i,block in ipairs(cases) do
 setSprint(true);block(true);setSprint(true)
 check(not sprinting and messages[#messages]==false,'Interruption retained sprint '..i)
 local before=#messages;setSprint(true)
 check(#messages==before,'Blocked retry sent a start '..i)
 block(false);check(not sprinting,'Clearing block silently resumed sprint '..i)
end
mic.ready=false;setSprint(true);check(sprinting,'Unready microphone blocked dismissed-setup sprint');setSprint(false);mic.ready=true
setSprint(true);setSprint(not sprinting)
check(not sprinting,'Button toggle disagreed with keyboard start')
local shift={KeyCode=Enum.KeyCode.LeftShift}
began(shift,false);local sent=#messages;began(shift,false)
check(sprinting and #messages==sent,'Held key repeated requests')
ended(shift);check(not sprinting and messages[#messages]==false,'Actual key release retained sprint')
for i=1,20 do began(shift,false);ended(shift) end
check(not sprinting and #messages==sent+41,'Tap dispatch lost starts/stops')
began(shift,true);check(not sprinting,'Processed key started sprint')
began({KeyCode=Enum.KeyCode.V},false);check(not sprinting,'Removed view key changed sprint')
keys.G='G';keys.DPadRight='Right';data.echoBoardPass=true
began({KeyCode=keys.G},false);began({KeyCode=keys.DPadRight},false)
check(boardRequests==2,'Ride shortcuts missing')
modal.Visible=true;began({KeyCode=keys.G},false);modal.Visible=false
GuiService.SelectedObject=controls.Sprint;began({KeyCode=keys.DPadRight},false);GuiService.SelectedObject=nil
Config.ResonanceLayout=true;began({KeyCode=keys.G},false);Config.ResonanceLayout=nil
data.echoBoardPass=false;began({KeyCode=keys.G},false)
check(boardRequests==2,'Board shortcut captured blocked input')
attrs.EchoBoardRiding=true;activateHud.Sprint({UserInputType={Name='Touch'}},1);attrs.EchoBoardRiding=nil
check(boardRequests==3 and not sprinting,'Dismount started sprint')
setSprint(true) -- Same transition as the on-screen toggle.
began(shift,false);ended(shift)
check(sprinting,'Keyboard release canceled the on-screen sprint toggle')
setSprint(false)
local primary={Name='Gamepad1'}
local secondary={Name='Gamepad2'}
local keyboard={Name='Keyboard'}
local otherSelection={}
local function sprintFromHud(device,selection)
 GuiService.SelectedObject=selection
 activateHud.Sprint({UserInputType=device},1)
end
sprintFromHud(primary,sprintButton)
check(sprinting and GuiService.SelectedObject==nil,'Controller Sprint left walking captured by HUD')
sprintFromHud(primary,sprintButton)
check(not sprinting and GuiService.SelectedObject==nil,'Toggling Sprint off left walking captured by HUD')
sprintFromHud(primary,otherSelection)
check(sprinting and GuiService.SelectedObject==otherSelection,'Controller Sprint cleared unrelated focus')
sprintFromHud({Name='MouseButton1'},sprintButton)
check(not sprinting and GuiService.SelectedObject==sprintButton,'Pointer Sprint cleared controller focus')
GuiService.SelectedObject=nil
local function press(key,device,processed)
 local input={KeyCode=key,UserInputType=device or primary,Position={Z=1}}
 began(input,processed or false)
 if key==keys.ButtonR2 then ended(input) end
end
press(keys.ButtonY,keyboard)
press(keys.ButtonY,primary,true)
windowFocused=false;press(keys.ButtonY);windowFocused=true
GuiService.MenuIsOpen=true;press(keys.ButtonY);GuiService.MenuIsOpen=false
typing=true;press(keys.ButtonY);typing=false
check(#actions==0 and menuCues==0,'Blocked or non-gamepad input activated an action')
press(keys.ButtonR2,keyboard);press(keys.ButtonR2,primary,true)
windowFocused=false;press(keys.ButtonR2);windowFocused=true
GuiService.MenuIsOpen=true;press(keys.ButtonR2);GuiService.MenuIsOpen=false
typing=true;press(keys.ButtonR2);typing=false
check(noticePages==0,'Blocked input paged a notice')
local priorFocus={};GuiService.SelectedObject=priorFocus
press(keys.ButtonR2)
check(noticePages==1 and GuiService.SelectedObject==priorFocus and #actions==0,'Controller could not page with menu focus intact')
local function analog(z,processed)
 changed({KeyCode=keys.ButtonR2,UserInputType=primary,Position={Z=z}},processed==true)
end
analog(.12);analog(.24)
check(noticePages==1,'Trigger noise paged the notice')
analog(.31);analog(.6);analog(.18);analog(.4)
check(noticePages==2,'Held analog trigger paged more than once')
analog(.05);analog(.31)
check(noticePages==3,'Released analog trigger could not page again')
analog(0);analog(.31,true);analog(.7)
check(noticePages==3,'Processed analog trigger paged without a new press')
disconnected(primary);analog(.31)
check(noticePages==4 and GuiService.SelectedObject==priorFocus,'Analog disconnect left paging latched')
analog(0)

GuiService.SelectedObject=nil

press(keys.ButtonY);press(keys.ButtonR1);press(keys.ButtonL1);press(keys.ButtonL2)
check(table.concat(actions,',')=='menu,voice,dodge,talk','Controller actions were not dispatched')
check(menuCues==0,'Controller menu played a click')
press(keys.B,keyboard);press(keys.M,keyboard)
check(menuCues==0 and actions[#actions-1]=='menu' and actions[#actions]=='Map','Keyboard navigation failed or played a click')
academy.hideMap=true;press(keys.M,keyboard);academy.hideMap=false
check(menuCues==0,'Unavailable map shortcut played navigation feedback')
failMenuCue=true;press(keys.B,keyboard);failMenuCue=false
check(menuCues==0 and actions[#actions]=='menu','Missing audio broke keyboard navigation')
check(sustainedControl.armed,'Controller did not arm the voice double')
disconnected(secondary);check(sustainedControl.armed,'An unrelated controller disarmed voice')
disconnected(primary);check(not sustainedControl.armed,'Arming controller disconnect left voice armed')
-- The HUD button forwards the Activated input object to the same helper.
GuiService.SelectedObject=controls.Cast
activateHud.Cast({UserInputType=secondary},1)
check(GuiService.SelectedObject==nil,'Automatic Beams left walking captured by HUD')
check(sustainedControl.armed,'Controller activation did not arm the HUD toggle')
disconnected(primary);check(sustainedControl.armed,'Unrelated disconnect disarmed the HUD toggle')
disconnected(secondary);check(not sustainedControl.armed,'HUD arming controller disconnected with Beams still on')
blockedBeam=true;GuiService.SelectedObject=controls.Cast
activateHud.Cast({UserInputType=primary},1)
check(not sustainedControl.armed and not GuiService.SelectedObject,'Unavailable Beams retained HUD focus or armed')
blockedBeam=false
GuiService.SelectedObject=otherSelection;activateHud.Cast({UserInputType=primary},1)
check(sustainedControl.armed and GuiService.SelectedObject==otherSelection,'Automatic Beams cleared unrelated focus')
GuiService.SelectedObject=controls.Cast;activateHud.Cast({UserInputType={Name='Touch'}},1)
check(not sustainedControl.armed and GuiService.SelectedObject==controls.Cast,'Touch Beams cleared controller focus')
GuiService.SelectedObject=controls.Dodge;activateHud.Dodge({UserInputType=primary},1)
check(not GuiService.SelectedObject and actions[#actions]=='dodge','Controller Dodge left walking captured by HUD or skipped dodge')
GuiService.SelectedObject=otherSelection;activateHud.Dodge({UserInputType=primary},1)
check(GuiService.SelectedObject==otherSelection,'Controller Dodge cleared unrelated focus')
GuiService.SelectedObject=controls.Dodge;activateHud.Dodge({UserInputType={Name='MouseButton1'}},1)
check(GuiService.SelectedObject==controls.Dodge,'Mouse Dodge cleared controller focus')
GuiService.SelectedObject=nil
toggleVoice({UserInputType=secondary},1)
toggleVoice({UserInputType={Name='Touch'}},1)
toggleVoice({UserInputType={Name='MouseButton1'}},1)
disconnected(secondary);check(sustainedControl.armed,'Old controller disconnected after mouse re-arming and disarmed Beams')
toggleVoice()
modal.Visible=true;press(keys.ButtonB);check(not modal.Visible,'Controller back left Menu open')
conversationPanel.Visible=true;press(keys.ButtonB);check(not conversationPanel.Visible,'Controller back left conversation open')
local owned={IsDescendantOf=function(_,root)return root==gui end}
local foreign={IsDescendantOf=function()return false end}
GuiService.SelectedObject=owned
press(keys.ButtonB,primary,true)
check(GuiService.SelectedObject==owned,'Processed Back released HUD selection')
windowFocused=false;press(keys.ButtonB);windowFocused=true
GuiService.MenuIsOpen=true;press(keys.ButtonB);GuiService.MenuIsOpen=false
typing=true;press(keys.ButtonB);typing=false
check(GuiService.SelectedObject==owned,'Blocked Back released HUD selection')
devPanel.Visible=true;press(keys.ButtonB)
check(not devPanel.Visible and GuiService.SelectedObject==owned,'Controller Back left Test Tools open')
modal.Visible=true;press(keys.ButtonB)
check(not modal.Visible and GuiService.SelectedObject==owned,'Back bypassed normal Menu close behavior')
conversationPanel.Visible=true;press(keys.ButtonB)
check(not conversationPanel.Visible and GuiService.SelectedObject==owned,'Back bypassed normal conversation close behavior')
press(keys.ButtonB)
check(GuiService.SelectedObject==nil,'Back left ordinary HUD selection active')
GuiService.SelectedObject=foreign;press(keys.ButtonB)
check(GuiService.SelectedObject==foreign,'Back released selection outside our HUD')
GuiService.SelectedObject=nil;press(keys.ButtonB)

press(keys.ButtonL3);local padSent=#messages
check(sprinting and academy.sprintSource==primary,'Controller did not start sprint')
press(keys.ButtonL3)
ended({KeyCode=keys.ButtonL3,UserInputType=secondary})
disconnected(secondary)
check(sprinting and #messages==padSent,'Another controller interrupted sprint or repeat sent another start')
began(shift,false);ended(shift)
check(sprinting and #messages==padSent,'Keyboard release canceled the controller hold')
ended({KeyCode=keys.ButtonL3,UserInputType=primary})
check(not sprinting and messages[#messages]==false,'Controller release left sprint active')
began(shift,false);press(keys.ButtonL3)
ended({KeyCode=keys.ButtonL3,UserInputType=primary})
check(sprinting,'Controller release canceled the keyboard hold')
disconnected(primary)
check(sprinting,'Unrelated disconnect canceled the keyboard hold')
ended(shift);check(not sprinting,'Keyboard owner no longer stopped sprint')
press(keys.ButtonL3);disconnected(primary)
check(not sprinting and not academy.sprintSource,'Controller disconnect left sprint active')
sprintFromHud(primary,sprintButton)
local toggleSent=#messages
ended({KeyCode=keys.ButtonL3,UserInputType=primary})
disconnected(secondary)
check(sprinting and #messages==toggleSent,'Unrelated disconnect or L3 release canceled the HUD toggle')
disconnected(primary)
check(not sprinting and messages[#messages]==false,'HUD Sprint survived its controller disconnect')
activateHud.Sprint({UserInputType={Name='Touch'}},1)
disconnected(primary)
check(sprinting,'Controller disconnect canceled touch sprint')
setSprint(false)
press(keys.ButtonL3);windowFocused=false;setSprint(true);windowFocused=true
check(not sprinting and not academy.sprintSource,'Interruption kept stale sprint controller')
press(keys.ButtonL3);check(sprinting,'New press after interruption did not recover')
setSprint(false)
sustainedControl=nil
GuiService.SelectedObject=controls.Cast
activateHud.Cast({UserInputType=primary},1)
check(GuiService.SelectedObject==controls.Cast and not captureSource,'Legacy Cast activation changed hold capture or focus')
GuiService.SelectedObject=nil
press(keys.ButtonR1);check(captureSource==primary,'Legacy capture did not start on controller')
ended({KeyCode=keys.ButtonR1,UserInputType=secondary})
check(captureSource==primary,'Secondary controller released legacy capture')
disconnected(primary);check(not captureSource and actions[#actions]=='cancel','Disconnect fired or retained legacy capture')
press(keys.ButtonR1);ended({KeyCode=keys.ButtonR1,UserInputType=primary})
check(not captureSource and actions[#actions]=='release','Controller release failed for legacy capture')
local focusGui=gui
local function widget(parent)
 local o={Parent=parent,Visible=true,Selectable=true,Interactable=true}
 function o:FindFirstChild(name) return self[name] end
 function o:IsA(class) return class=='GuiObject' end
 function o:IsDescendantOf(root)
  local current=self.Parent
  while current do
   if current==root then return true end
   current=current.Parent
  end
  return false
 end
 return o
end
modal=widget(focusGui);modal.Visible=false;modal.Close=widget(modal)
conversationPanel=widget(focusGui);conversationPanel.Visible=false
conversationView={close=widget(conversationPanel)}
devPanel=widget(focusGui);devPanel.Visible=false
devPanel.Commands=widget(devPanel);devPanel.Commands.XP=widget(devPanel.Commands)
devPanel.Commands.BeamZero=widget(devPanel.Commands);devPanel.Commands.BeamZero.Visible=false
selected='Style';tabs={Style=widget(modal)}
Enum.SelectionBehavior={Stop='stop'}
local function ownClient() end
-- FOCUS IMPLEMENTATION
academy.gamepad=true
local launcher=widget(focusGui);GuiService.SelectedObject=launcher
devPanel.Visible=true;academy.updateControllerFocus()
check(devPanel.SelectionGroup and devPanel.SelectionBehaviorDown=='stop' and GuiService.SelectedObject==devPanel.Commands.XP,'Test Tools did not contain controller focus with preview unavailable')
press(keys.ButtonB);academy.updateControllerFocus()
check(not devPanel.Visible and GuiService.SelectedObject==nil,'Closing Test Tools left walking captured by HUD')
devPanel.Commands.BeamZero.Visible=true;devPanel.Visible=true;academy.updateControllerFocus()
check(GuiService.SelectedObject==devPanel.Commands.BeamZero,'Controller did not focus the first visible beam control')
GuiService.MenuIsOpen=true;GuiService.SelectedObject=foreign;academy.updateControllerFocus()
check(GuiService.SelectedObject==foreign,'Test Tools took focus from Roblox')
GuiService.MenuIsOpen=false;academy.updateControllerFocus()
check(GuiService.SelectedObject==devPanel.Commands.BeamZero,'Test Tools did not recover focus')
devPanel.Visible=false;modal.Visible=true;academy.updateControllerFocus()
check(GuiService.SelectedObject==tabs.Style,'Menu did not take focus from closed Test Tools')
modal.Visible=false;academy.updateControllerFocus()
check(GuiService.SelectedObject==nil,'Menu restored the closed Test Tools selection')
-- The shop preview is a sibling of the base modal. Exercise the real focus
-- and input handlers against its controls, including input changes mid-preview.
do
 selected='Shop';tabs.Shop=widget(modal);modal.Visible=true
 local function preview(twin,origin)
  local layer=widget(gui);gui.PassPreview=layer
  local panel=widget(layer);layer.Stage=panel
  local controls=widget(panel);panel.Controls=controls
  controls.Variant=widget(controls);controls.Variant.Selectable=twin
  controls.Exit=widget(controls);panel.ClosePreview=widget(panel)
  function layer:Destroy()
   self.Parent=nil;gui.PassPreview=nil
   if origin then GuiService.SelectedObject=origin end
  end
  return panel
 end
 GuiService.SelectedObject=nil
 local panel=preview(true,nil)
 academy.updateControllerFocus()
 check(GuiService.SelectedObject==panel.Controls.Variant,'Preview with no initial selection focused Store')
 for _,item in {panel.Controls.Exit,panel.ClosePreview,panel.Controls.Variant} do
  GuiService.SelectedObject=item;academy.updateControllerFocus()
  check(GuiService.SelectedObject==item,'Preview selection was reset')
 end
 GuiService.SelectedObject=tabs.Shop;academy.updateControllerFocus()
 check(GuiService.SelectedObject==panel.Controls.Variant,'Preview let focus escape to Store')
 press(keys.ButtonB,primary,true)
 GuiService.MenuIsOpen=true;press(keys.ButtonB);GuiService.MenuIsOpen=false
 windowFocused=false;press(keys.ButtonB);windowFocused=true
 check(gui.PassPreview and modal.Visible,'Blocked Back dismissed the preview')
 press(keys.ButtonB);academy.updateControllerFocus()
 check(not gui.PassPreview and modal.Visible and GuiService.SelectedObject==tabs.Shop,'Controller Back closed Shop instead of preview')
 local origin=widget(modal)
 panel=preview(false,origin)
 GuiService.SelectedObject=origin;academy.updateControllerFocus()
 check(GuiService.SelectedObject==panel.Controls.Exit,'Static preview focused its disabled variant')
 press(keys.B,keyboard);academy.updateControllerFocus()
 check(not gui.PassPreview and modal.Visible and GuiService.SelectedObject==origin,'Keyboard Back lost the preview launcher')
 press(keys.ButtonB);academy.updateControllerFocus()
 check(not modal.Visible and not GuiService.SelectedObject,'Second Back left the Shop open')
 selected='Style'
end
do
 keys.P='P'
 local opened=0
 local pending={}
 local playerGui={}
 function playerGui:SetAttribute(name,value)self[name]=value end
 local launcher={IsA=function(_,kind)return kind=='BindableEvent' end}
 function playerGui:FindFirstChild(name)if name=='OpenParty' then return launcher end end
 function playerGui:GetAttribute(name)return self[name]end
 function playerGui:GetAttributeChangedSignal(name)return name end
 local function connectClient(name,callback)pending[name]=callback end
 local notices={}
 local notifications={Remove=function(_,key)notices[key]=nil end}
 local function notify(text,_,key)notices[key]=text end
 local function render()end
 function launcher:Fire()
  check(not modal.Visible,'Party opened over a visible Shop')
  opened+=1;playerGui.PartyOpen=true;pending.PartyOpen()
 end
 press(keys.P,keyboard);check(opened==0,'Hall exposed party shortcut')
 academy.partyWorld=true
 -- PARTY IMPLEMENTATION
 local badge={}
 academy.invite={FindFirstChild=function(_,name)assert(name=="ReviewBadge");return badge end}
 playerGui.PartyInviteCount=2;pending.PartyInviteCount()
 check(badge.Visible and badge.Text=="2","Incoming Review count missing")
 check(notices.partyInvite and academy.partyInvites==2 and not academy.partyOpen,'Party invite lost or opened panel')
 press(keys.P,keyboard,true)
 typing=true;press(keys.P,keyboard);typing=false
 GuiService.MenuIsOpen=true;press(keys.P,keyboard);GuiService.MenuIsOpen=false
 modal.Visible=true;press(keys.P,keyboard)
 check(opened==0,'Party shortcut bypassed input guard')
 academy.openParty()
 check(opened==1 and academy.partyOpen and not notices.partyInvite,'Settings did not hand off to party')
 local calls=#actions;local selectedInParty=widget({})
 GuiService.SelectedObject=selectedInParty
 for _,key in {keys.ButtonY,keys.ButtonB,keys.ButtonR1,keys.ButtonL1,keys.ButtonL3,keys.P,keys.B} do press(key) end
 academy.updateControllerFocus()
 check(not sprinting and #actions==calls and opened==1 and GuiService.SelectedObject==selectedInParty,'Party leaked gameplay, menu or focus')
 playerGui.PartyOpen=false;pending.PartyOpen()
 setSprint(true)
 press(keys.P,keyboard)
 check(opened==2 and not sprinting,'Party hotkey did not interrupt sprint')
 playerGui.PartyOpen=false;pending.PartyOpen()
 playerGui.PartyInviteCount=0;pending.PartyInviteCount()
 check(academy.partyInvites==0 and not notices.partyInvite,'Expired party invite left badge')
 check(not badge.Visible,"Review badge retained after expiry")
 playerGui.RallyRequest="Typhon";pending.RallyRequest()
 check(badge.Visible and badge.Text=="1" and notices.partyRally,"Rally Review missing")
 playerGui.RallyRequest=nil;pending.RallyRequest()
 academy.invite=nil
 local oldSelect,oldResolve,oldClear=academy.selectGuide,academy.resolveGuide,academy.clearGuide
 academy.selectGuide=function(kind,id)academy.guideSelection={kind=kind,id=id}end
 academy.clearGuide=function()academy.guideSelection=nil end
 academy.resolveGuide=function(_,id)return id=='typhon' end
 academy.selectGuide('place','mar')
 playerGui.PartyGuide='typhon';pending.PartyGuidePress()
 check(academy.guideSelection.id=='typhon','Party guide lost')
 playerGui.PartyGuide=nil;pending.PartyGuide()
 check(academy.guideSelection.id=='mar','Party expiry lost personal guide')
 playerGui.PartyGuide='typhon';pending.PartyGuidePress()
 academy.selectGuide('place','coast')
 playerGui.PartyGuide=nil;pending.PartyGuide()
 check(academy.guideSelection.id=='coast','Party overrode newer guide')
 playerGui.MasteryGuide="typhon";playerGui.MasteryHint="Dodge";pending.MasteryGuide()
 check(academy.guideSelection.id=="typhon" and academy.masteryReminder.selection==academy.guideSelection,"Medal did not select boss route")
 check(not playerGui.MasteryGuide and not academy.rallySelection,"Medal guide took ownership of party navigation")
 academy.selectGuide,academy.resolveGuide,academy.clearGuide=oldSelect,oldResolve,oldClear
 academy.guideSelection=nil
 academy.partyWorld=false;GuiService.SelectedObject=nil
end
for _,panel in ipairs({modal,conversationPanel}) do
 gui.restoreLauncher=launcher;GuiService.SelectedObject=launcher
 panel.Visible=true;academy.updateControllerFocus()
 check(GuiService.SelectedObject:IsDescendantOf(panel),'Controller did not enter the open panel')
 press(keys.ButtonB);academy.updateControllerFocus()
 check(not panel.Visible and GuiService.SelectedObject==nil,'Closing a controller panel restored HUD selection and captured walking')
end
GuiService.SelectedObject=nil;modal.Visible=true;academy.updateControllerFocus()
GuiService.SelectedObject=launcher;modal.Visible=false;academy.updateControllerFocus()
check(GuiService.SelectedObject==nil,'Closing a controller panel kept a prior automatic HUD selection')
modal.Visible=true;academy.updateControllerFocus()
GuiService.SelectedObject=foreign;modal.Visible=false;academy.updateControllerFocus()
check(GuiService.SelectedObject==foreign,'Closing a controller panel cleared Roblox selection')
local function closeSystemMenu()
 if menuClosed then menuClosed() end
end
GuiService.SelectedObject=launcher
closeSystemMenu()
check(GuiService.SelectedObject==nil,'Roblox menu close retained gameplay HUD focus')
GuiService.SelectedObject=foreign
closeSystemMenu()
check(GuiService.SelectedObject==foreign,'Roblox menu close cleared unrelated focus')
for _,panel in ipairs({modal,conversationPanel,devPanel}) do
 panel.Visible=true
 local selected=widget(panel)
 GuiService.SelectedObject=selected
 closeSystemMenu()
 check(GuiService.SelectedObject==selected,'Roblox menu close stole focus from an open game panel')
 panel.Visible=false
end
print('PASS '..count..' actual sprint and controller input checks with mocked UI/character state')
'''
checks=checks.replace('-- PARTY IMPLEMENTATION',party)
def run(handler,disconnect_handler=disconnect,focus_handler=focus,voice_handler=voice,controls=s[start:end],hud_button=hud,cast_button=cast_hud,dodge_button=dodge_hud,hud_focus=hud_focus_logic):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.sprint_input_',dir=root/'tests',delete=False) as f:
        path=Path(f.name);f.write(setup+voice_handler+controls+hud_focus+'\n'+cast_button+'\n'+dodge_button+'\n'+hud_button+'\n'+handler+disconnect_handler+checks.replace("-- FOCUS IMPLEMENTATION", focus_handler))
    try:
        return subprocess.run(['luau',str(path)],cwd=root,text=True,capture_output=True)
    finally:
        path.unlink()

result=run(dispatch)
assert result.returncode==0,result.stdout+result.stderr
print(result.stdout.strip())
for wrong,correct,failure in (
    ('local passPreview=active==modal and gui:FindFirstChild("PassPreview")','local passPreview=nil',
     'Preview with no initial selection focused Store'),
    ('visibleSelection(buttons.Variant,passPreview) and buttons.Variant or buttons.Exit','buttons.Variant',
     'Static preview focused its disabled variant'),
    ('buttonFeedback.play("Close");passPreview:Destroy()','buttonFeedback.play("Close");closeMenu()',
     'Controller Back closed Shop instead of preview'),
    ('elseif devPanel.Visible then buttonFeedback.play("Close");devPanel.Visible=false', 'elseif devPanel.Visible then return', 'Controller Back left Test Tools open'),
    (' or devPanel.Visible and devPanel)', ')', 'Test Tools did not contain controller focus'),
    ('-- A launcher left selected keeps the left stick in GUI navigation.\n   GuiService.SelectedObject=nil',
     '-- A launcher left selected keeps the left stick in GUI navigation.\n   GuiService.SelectedObject=scope~=devPanel and gui.restoreLauncher or nil', 'Closing a controller panel restored HUD selection and captured walking'),
    ('if selection and selection:IsDescendantOf(gui) then\n   -- A launcher', 'if selection and selection:IsDescendantOf(scope) then\n   -- A launcher', 'Closing a controller panel kept a prior automatic HUD selection'),
    ('visibleSelection(preview,active) and preview or commands.XP', 'commands.XP', 'Controller did not focus the first visible beam control'),
    ('k==Enum.KeyCode.ButtonY then buttonFeedback.play();toggle()', 'k==Enum.KeyCode.ButtonY then return', 'Controller actions were not dispatched'),
    ('academy.sprintSource==input.UserInputType', 'academy.sprintSource~=input.UserInputType', 'Another controller interrupted sprint'),
    ('input.KeyCode==Enum.KeyCode.LeftShift and academy.sprintSource==Enum.KeyCode.LeftShift',
     'input.KeyCode==Enum.KeyCode.LeftShift','Keyboard release canceled the on-screen sprint toggle'),
    ('academy.beamController==inputType', 'academy.beamController~=inputType', 'An unrelated controller disarmed voice'),
    ('if selection and selection:IsDescendantOf(gui) then GuiService.SelectedObject=nil end',
     'if false then GuiService.SelectedObject=nil end', 'Back left ordinary HUD selection active'),
    ('if selection and selection:IsDescendantOf(gui) then GuiService.SelectedObject=nil end',
     'if selection then GuiService.SelectedObject=nil end', 'Back released selection outside our HUD'),
):
    target=next(part for part in (dispatch,disconnect,focus) if wrong in part)
    assert target.count(wrong)==1,wrong
    result=run(*(part.replace(wrong,correct) if part is target else part for part in (dispatch,disconnect,focus)))
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
ownership='local inputType=input and input.UserInputType\n academy.beamController='
assert ownership in voice
# Recreate the old split: RB tracks its device, while HUD activation discards it.
old_dispatch=dispatch.replace('toggleVoice(input)', 'toggleVoice(); if sustainedControl.armed then academy.beamController=inputType end')
result=run(old_dispatch,voice_handler=voice.replace(ownership,'local inputType=nil\n academy.beamController='))
assert result.returncode!=0 and 'HUD arming controller disconnected with Beams still on' in result.stderr,result.stdout+result.stderr
start_owner='elseif not sprinting then academy.sprintSource=source end'
assert s.count(start_owner)==1
result=run(dispatch,controls=s[start:end].replace(start_owner,'elseif source then academy.sprintSource=source end'))
assert result.returncode!=0 and 'Keyboard release canceled the on-screen sprint toggle' in result.stderr,result.stdout+result.stderr
close_focus='if not modal.Visible and not conversationPanel.Visible and not devPanel.Visible then restoreFocus() end'
assert focus.count(close_focus)==1
for restoration,failure in (
    ('', 'Roblox menu close retained gameplay HUD focus'),
    ('restoreFocus()', 'Roblox menu close stole focus from an open game panel'),
):
    result=run(dispatch,focus_handler=focus.replace(close_focus,restoration))
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
focus_condition='inputType and inputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control'
assert hud_focus_logic.count(focus_condition)==1
for condition,failure in (
    ('false', 'Controller Sprint left walking captured by HUD'),
    ('inputType and inputType.Name:match("^Gamepad%d+$")', 'Controller Sprint cleared unrelated focus'),
    ('GuiService.SelectedObject==control', 'Pointer Sprint cleared controller focus'),
):
    result=run(dispatch,hud_focus=hud_focus_logic.replace(focus_condition,condition))
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
cast_release='if sustainedControl then academy.releaseActionFocus(input,controls.Cast) end'
dodge_release='academy.releaseActionFocus(input,controls.Dodge)'
assert cast_hud.count(cast_release)==1 and dodge_hud.count(dodge_release)==1
for changed,failure in (
    (dict(cast_button=cast_hud.replace(cast_release,'')), 'Automatic Beams left walking captured by HUD'),
    (dict(cast_button=cast_hud.replace(cast_release,'academy.releaseActionFocus(input,controls.Cast)')), 'Legacy Cast activation changed hold capture or focus'),
    (dict(dodge_button=dodge_hud.replace(dodge_release,'')), 'Controller Dodge left walking captured by HUD'),
):
    result=run(dispatch,**changed)
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
hud_sprint_owner='setSprint(not sprinting,source)'
assert hud.count(hud_sprint_owner)==1
for replacement,failure in (
    ('setSprint(not sprinting)', 'HUD Sprint survived its controller disconnect'),
    ('setSprint(not sprinting,inputType)', 'Unrelated disconnect or L3 release canceled the HUD toggle'),
):
    result=run(dispatch,hud_button=hud.replace(hud_sprint_owner,replacement))
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
print('PASS 25 controller input negative controls')

for old,new,failure in (
    ('if input.KeyCode==Enum.KeyCode.ButtonR2 then academy.pageNoticeTrigger(input,processed);return end','',
     'Controller could not page with menu focus intact'),
    ('connectClient(UIS.InputChanged,academy.pageNoticeTrigger)','connectClient(UIS.InputChanged,function() end)',
     'Held analog trigger paged more than once'),
    ('pressure>=.25 and not academy.noticeTriggerDown[device]', 'pressure>=.25',
     'Held analog trigger paged more than once'),
):
    result=run(dispatch.replace(old,new))
    assert result.returncode!=0 and failure in result.stderr,result.stdout+result.stderr
print('PASS three notice paging dispatch negative controls')
