"""Disposable actual-client onboarding UI; synthetic mic, remotes and focus. No persistence.
Run in local Studio, join numbered ONBOARDING_CHUNK output, then Stop.
"""
from pathlib import Path
import json,subprocess,sys
root=Path(__file__).resolve().parents[1];out=root/'build'
subprocess.run([sys.executable,str(root/'tests/build_studio_harness.py')],cwd=root,check=True)
subprocess.run([sys.executable,str(root/'tests/build_ui_preview.py'),'390','844'],cwd=root,check=True)
def replace_once(text,old,new):
    assert text.count(old)==1,(old,text.count(old))
    return text.replace(old,new)
s=(out/'StudioUIPreview.luau').read_text()
assert s.count('\nlocal report={}')==1
s=s.split('\nlocal report={}')[0]
s=replace_once(s,'ready=true,power=.55,status="UI preview: simulated mic",eligible=true,interruptionEpoch=0','ready=false,power=0,status="UI preview: synthetic input availability",eligible=false,interruptionEpoch=0')
s=replace_once(s,'local receiver\nlocal sample=','local receiver\nmodules.fixtureVerbs={}\nlocal sample=')
s=replace_once(s,'level=100,xp=30,xpNext=1800','level=1,xp=0,xpNext=103')
s=replace_once(s,'activeQuest="garden",','')
s=replace_once(s,'FireServer=function(_,verb) if verb=="Sync"','FireServer=function(_,verb,arg) table.insert(modules.fixtureVerbs,verb); if verb=="SustainedBegin" then p:SetAttribute("SustainedActive",true);p:SetAttribute("SustainedSequence",arg.sequence) elseif verb=="SustainedStop" then p:SetAttribute("SustainedActive",false) end; if verb=="Sync"')
s=replace_once(s,'voiceEligible=true,voiceStatus="eligible"','voiceEligible=false,voiceStatus="checking"')
# Store fixture state on the harness table to stay under Luau’s register limit.
# Anchor the global constructor, not render's indented callback-lifetime wrapper.
s=replace_once(s,'\nlocal function button(parent,name,text,size,pos,callback,color)','\nmodules.fixtureCallbacks={}\nlocal function button(parent,name,text,size,pos,callback,color)')
s=replace_once(s,'b.Activated:Connect(activate)','modules.fixtureCallbacks[name]={button=b,callback=activate};b.Activated:Connect(activate)')
# Keep fixture-only locals in their own function register scope; actual Client remains intact.
s+='''
;(function()
local Http=game:GetService("HttpService")
local rowSerial=0
local function observe(stage)
 local seen={};local clipped={}
 for _,obj in ipairs(gui:GetDescendants()) do
  if obj:IsA("TextLabel") or obj:IsA("TextButton") then
   local visible=obj.Visible;local parent=obj.Parent
   while parent and parent~=screen do if parent:IsA("GuiObject") and not parent.Visible then visible=false end;parent=parent.Parent end
   if visible and obj.Text~="" then table.insert(seen,obj.Text);if not obj.TextFits then table.insert(clipped,obj.Text) end end
  end
 end
 local all=table.concat(seen," | "):lower()
 local avoidsProfanity=all:find("avoid profanity",1,true)~=nil
 local moderation=all:find("roblox may record voice for moderation",1,true)~=nil
 if stage=="settings" or stage=="settings-audio-cycle" then
  assert(avoidsProfanity and moderation and all:find("rating and settings",1,true) and all:find("volume, not words",1,true) and all:find("stopping attacks does not mute voice",1,true),"Settings voice safety distinctions missing")
  local found=0
  for _,obj in ipairs(content:GetDescendants()) do
   if obj:IsA("TextLabel") and obj.Text:find("VOICE SAFETY",1,true) then found+=1;assert(obj.TextFits,"Native voice safety text does not fit its allocated card") end
  end
  assert(found==1,"Settings voice safety card duplicated or missing")
  for _,name in ipairs({"AttackAudio","GameplayAudio"}) do
   local entry=modules.fixtureCallbacks[name]
   assert(entry and entry.button.TextFits,"Native audio label does not fit allocated button: "..name)
  end
  for _,obj in ipairs(content:GetDescendants()) do
   if obj:IsA("TextLabel") or obj:IsA("TextButton") then
    assert(obj.TextFits,"Native Settings text does not fit allocated object: "..obj.Name.." / "..obj.Text)
   end
  end
 end
 local pos,size=castButton.AbsolutePosition,castButton.AbsoluteSize
 local hits=p.PlayerGui:GetGuiObjectsAtPosition(pos.X+size.X/2,pos.Y+size.Y/2)
 local top=hits[1];local reachable=top==castButton or top and top:IsDescendantOf(castButton)
 local report={stage=stage,avoidsProfanity=avoidsProfanity,robloxVoiceModeration=moderation,viewport=tostring(gui.AbsoluteSize),armed=sustainedControl.armed,normalSpeechWarning=all:find("normal speech",1,true)~=nil,voiceUnchanged=all:find("voice chat",1,true)~=nil or all:find("live voice",1,true)~=nil or all:find("does not mute voice",1,true)~=nil,button=castButton.Text,buttonSize=tostring(size),buttonPosition=tostring(pos),controlsVisible=controls.Visible,reachable=reachable==true,reachabilityScope="Observation only: synthetic frame may extend outside Studio viewport; not physical-device reachability",clipped=clipped,text=seen,verbs=table.clone(modules.fixtureVerbs),micReady=mic.ready}
 rowSerial+=1
 local encoded=Http:JSONEncode(report);local chunks={};local start=1
 while start<=#encoded do
  local nextByte=utf8.offset(encoded,201,start) or (#encoded+1)
  table.insert(chunks,encoded:sub(start,nextByte-1));start=nextByte
 end
 for i,chunk in ipairs(chunks) do print("ONBOARDING_CHUNK "..rowSerial.." "..i.."/"..#chunks.." "..chunk) end
end
local fixtureChecks=0
local function check(ok,message) assert(ok,message);fixtureChecks+=1 end
local function settle() Run.RenderStepped:Wait();Run.RenderStepped:Wait();task.wait(.2) end
local function checkAudioFits()
 for _,name in ipairs({"AttackAudio","GameplayAudio"}) do
  local control=modules.fixtureCallbacks[name].button
  local top=control.AbsolutePosition.Y-content.AbsolutePosition.Y
  check(control.TextFits and control.AbsoluteSize.Y>=44,"Audio button clips or has a small target "..name)
  check(top>=-1 and top+control.AbsoluteSize.Y<=content.AbsoluteWindowSize.Y+1,"Audio button offscreen on open "..name)
  check(control.Parent.Name=="AudioSettings","Audio action escaped its section")
 end
end
local function awaitAttack()
 local deadline=os.clock()+2
 repeat Run.RenderStepped:Wait() until sustainedControl.attack or os.clock()>=deadline
 check(sustainedControl.attack~=nil,"Synthetic beam did not start within two seconds")
end
local function receiveEligibility(allowed,status)
 local nextData=table.clone(data);nextData.voiceEligible=allowed;nextData.voiceStatus=status;receiver(nextData)
end
local function countVerb(verb) local count=0;for _,v in ipairs(modules.fixtureVerbs) do if v==verb then count+=1 end end;return count end
local function press(name)
 local entry=modules.fixtureCallbacks[name];check(entry and entry.button.Parent,"Missing actual button callback "..name)
 entry.callback();settle()
end
local fixtureOk,fixtureError=xpcall(function()
local fixtureCharacter=p.Character or p.CharacterAdded:Wait();fixtureCharacter:WaitForChild("Humanoid")
windowFocused=true;data.activeQuest=nil;data.achievements={};modal.Visible=false
local fixtureOriginalTouchControls=GuiService.TouchControlsEnabled
for _,view in ipairs({{320,568,true},{390,844,true},{844,390,true},{1280,720,false}}) do
 gui.Size=UDim2.fromOffset(view[1],view[2]);fixtureTouch=view[3];mic.ready=false
 settle();check(controls.Visible and miniMapButton.Visible and not sustainedControl.armed,"Unavailable input blocked navigation or armed beams");observe("input-unavailable")
end
-- The wide HUD must leave exactly one recovery cue, and it must survive real font layout.
local function singleHint(expected)
 settle()
 check(controls.Visible and castButton.Visible and not meter.Visible,"Missing or duplicated recovery action: "..expected)
 check(castButton.Text:find("BEAMS: OFF",1,true) and castButton.Text:find(expected,1,true) and castButton.TextFits,"Wrong or clipped hint: "..castButton.Text)
end
singleHint("Checking voice")
receiveEligibility(false,"denied");singleHint("Voice required · Roblox settings")
receiveEligibility(false,"unavailable");singleHint("Voice delayed · Auto-retrying")
mic.eligible=true;mic.missingInput=true
receiveEligibility(true,"eligible");singleHint("No mic · Check Roblox Voice")
gui.Size=UDim2.fromOffset(768,1024);fixtureTouch=true
singleHint("No mic · Check Roblox Voice")
gui.Size=UDim2.fromOffset(1280,720);fixtureTouch=false
mic.missingInput=false;mic.eligible=false;mic.checkPending=true;mic.checkStalled=true
singleHint("Voice check stuck · Wait or rejoin")
mic.checkPending=false;mic.checkStalled=false
singleHint("No mic access · Retry in Settings")
mic.checkPending=nil
-- Availability is not a mandatory panel or calibration workflow.
check(GuiService.TouchControlsEnabled==fixtureOriginalTouchControls,"Unavailable input changed touch controls")
check(gui:FindFirstChild("MicSetup")==nil,"Retired setup panel returned")
gui.Size=UDim2.fromOffset(390,844);fixtureTouch=true;mic.ready=true;mic.eligible=true;data.micReady=true;mic.power=0
receiveEligibility(false,"checking");settle();check(not sustainedControl.armed,"Checking state armed")
observe("eligibility-checking")
receiveEligibility(true,"eligible");settle();check(not sustainedControl.armed,"Initial delayed eligibility silently armed");observe("first-ready")
for _,view in ipairs({{320,568,true},{390,844,true},{844,390,true},{1280,720,false}}) do
 gui.Size=UDim2.fromOffset(view[1],view[2]);fixtureTouch=view[3];windowFocused=true;mic.power=0
 if not sustainedControl.armed then toggleVoice() end
 notifications=modules.NotificationQueue.new();task.wait(.5);check(sustainedControl.armed,"Manual ON failed");observe("on")
 mic.power=.8;awaitAttack();check(sustainedControl.attack~=nil,"Synthetic beam did not start");observe("synthetic-active")
 local stops=countVerb("SustainedStop")
 toggleVoice();settle();check(not sustainedControl.armed and not sustainedControl.attack,"OFF retained attack")
 check(countVerb("SustainedStop")==stops+1,"OFF did not emit exactly one stop");observe("off")
 selected="Settings";modal.Visible=true;render();settle()
 if not academy.inputHelpOpen then press("InputHelp") end
 if not gameplayAudio.enabled then press("GameplayAudio") end
 observe("settings");checkAudioFits()
 for _,level in ipairs({"LOW","OFF","NORMAL"}) do
  press("AttackAudio");check(attackAudio.level==level,"Wrong audio level")
  check(modules.fixtureCallbacks.AttackAudio.button.Text==level,"Wrong beam label");checkAudioFits()
  local previous=modules.fixtureCallbacks.AttackAudio.button
  closeMenu();toggleTab("Settings",true);settle()
  check(previous~=modules.fixtureCallbacks.AttackAudio.button,"Reopen did not replace sound controls")
  check(modules.fixtureCallbacks.AttackAudio.button.Text==level,"Reopen reset beam level");checkAudioFits()
 end
 if not gameplayAudio.enabled then press("GameplayAudio") end
 press("GameplayAudio");check(not gameplayAudio.enabled,"Gameplay cues not OFF")
 check(modules.fixtureCallbacks.GameplayAudio.button.Text=="OFF","Pending upload masks OFF")
 closeMenu();toggleTab("Settings",true);settle();check(modules.fixtureCallbacks.GameplayAudio.button.Text=="OFF","Reopen masks cue OFF")
 observe("settings-audio-cycle");modal.Visible=false
end
-- Input loss must not introduce a setup wall or arm on recovery.
mic.ready=false;data.micReady=false;settle()
check(controls.Visible and miniMapButton.Visible,"Input loss trapped navigation")
check(not sustainedControl.armed,"Input loss retained armed state")
observe("ready-input-lost")
mic.ready=true;data.micReady=true;settle()
check(not sustainedControl.armed,"Input recovery auto-rearmed beams")
for _,status in ipairs({"denied","unavailable"}) do
 mic.power=0;toggleVoice();task.wait(.5);mic.power=.8;awaitAttack()
 check(sustainedControl.attack~=nil,"Eligibility interruption lacks active beam")
 local stops=countVerb("SustainedStop");local starts=countVerb("SustainedBegin")
 receiveEligibility(false,status)
 check(not sustainedControl.armed and not sustainedControl.attack,"Receiver failed immediate disarm")
 check(countVerb("SustainedStop")==stops+1,"Eligibility loss failed one stop")
 settle();observe("eligibility-"..status)
 receiveEligibility(true,"eligible");settle()
 check(not sustainedControl.armed and countVerb("SustainedBegin")==starts,"Eligibility recovery auto-restarted")
 mic.power=0;toggleVoice();task.wait(.5);check(sustainedControl.armed,"Manual resume failed")
 mic.power=.8;awaitAttack();check(countVerb("SustainedBegin")==starts+1,"Manual resume failed new beam")
 toggleVoice();settle();observe("manual-resume-"..status)
end
gui.Size=UDim2.fromOffset(390,844);fixtureTouch=true;windowFocused=true;mic.power=0;toggleVoice()
notifications=modules.NotificationQueue.new();task.wait(.5);observe("manual-ready")
castButton.Activated:Connect(function()task.defer(function()task.wait(.1);observe("manual-click")end)end)
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.E then task.defer(function()task.wait(.1);observe("manual-key")end) end end)
-- Final ready marker follows all assertions below.
-- Reuse the actual collection renderer for full-power stat/cooldown readability.
data.level=100;selected="Screams";modal.Visible=true
for _,view in ipairs({{390,844,true},{844,390,true},{1280,720,false}}) do
 gui.Size=UDim2.fromOffset(view[1],view[2]);fixtureTouch=view[3]
 Run.RenderStepped:Wait();render();Run.RenderStepped:Wait();Run.RenderStepped:Wait()
 local found,clipped=0,{}
 for _,obj in ipairs(content:GetDescendants()) do
  if obj:IsA("TextLabel") and (obj.Text:match("^Level %d+  ·  .- max DPS") or obj.Text:find("Higher-level beams reach farther",1,true)) then
   found+=1;if not obj.TextFits then table.insert(clipped,obj.Text) end
  end
 end
 print("BEAM_READOUT_RESULT",Http:JSONEncode({viewport=tostring(gui.AbsoluteSize),found=found,clipped=clipped,cooldown=sustainedRules.Cooldown}))
 assert(found==2 and #clipped==0,"Beam summary is missing or clipped")
end
modal.Visible=false;mic.power=0;settle()
end,debug.traceback)
if fixtureOk then print("ONBOARDING_READY synthetic mic/remotes/callbacks; no persistence") end
local fixtureResult={passed=fixtureOk,checks=fixtureChecks,error=not fixtureOk and tostring(fixtureError) or nil,synthetic=true,scope="Actual client UI with synthetic callbacks, mic power, focus and server state; no real transport/audio/eligibility service"}
workspace:SetAttribute("OnboardingReviewResult",Http:JSONEncode(fixtureResult))
print("ONBOARDING_RESULT",Http:JSONEncode(fixtureResult))
end)()
'''
(out/'OnboardingReview.client.luau').write_text(s)
subprocess.run(['luau-compile',str(out/'OnboardingReview.client.luau')],stdout=subprocess.DEVNULL,check=True)
project={'name':'OnboardingReview_DO_NOT_PUBLISH','tree':{'$className':'DataModel','ReplicatedStorage':{'$className':'ReplicatedStorage','Shared':{'$path':str(root/'src/ReplicatedStorage/Shared')}},'StarterPlayer':{'$className':'StarterPlayer','StarterPlayerScripts':{'$className':'StarterPlayerScripts','Review':{'$path':str(out/'OnboardingReview.client.luau')}}},'Workspace':{'$className':'Workspace','Floor':{'$className':'Part','$properties':{'Anchored':True,'Size':[400,1,400],'Position':[0,-5,0]}}}}}
(out/'OnboardingReview.project.json').write_text(json.dumps(project));subprocess.run(['rojo','build',str(out/'OnboardingReview.project.json'),'-o',str(out/'OnboardingReview.rbxl')],check=True)
