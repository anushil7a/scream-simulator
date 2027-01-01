-- This owner covers only this Client's resources; terminal cleanup is reentrant.
local clientConnections={}
local clientCleanups={}
local clientDestroyed=false
local function attemptClientCleanup(callback)
 local ok=pcall(callback)
 if not ok then warn("ScreamSimulator Client cleanup failed") end
end
local function retireClient()
 if clientDestroyed then return end
 clientDestroyed=true
 for _,connection in ipairs(clientConnections) do attemptClientCleanup(function() connection:Disconnect() end) end
 table.clear(clientConnections)
 for i=#clientCleanups,1,-1 do attemptClientCleanup(clientCleanups[i]) end
 table.clear(clientCleanups)
end
local function ownClient(cleanup)
 if clientDestroyed then attemptClientCleanup(cleanup) else table.insert(clientCleanups,cleanup) end
end
local function clientCheckpoint()
 if not clientDestroyed and not script:IsDescendantOf(game) then retireClient() end
 return not clientDestroyed
end
table.insert(clientConnections,script.Destroying:Connect(retireClient))
local function loadClientDependency(parent,name,direct)
 if not clientCheckpoint() then return end
 local dependency
 if direct then dependency=parent[name] else dependency=parent:WaitForChild(name) end
 if not clientCheckpoint() then return end
 local value=require(dependency)
 if not clientCheckpoint() then return end
 return value
end
if not clientCheckpoint() then return end
local CityMap=loadClientDependency(script.Parent,"CityMap");if not clientCheckpoint() then return end
local DodgeVisuals=loadClientDependency(script.Parent,"DodgeVisuals");if not clientCheckpoint() then return end
ownClient(function() DodgeVisuals.Destroy() end)
local FestivalButtons=loadClientDependency(script.Parent,"FestivalButtons");if not clientCheckpoint() then return end
local HudFold=loadClientDependency(script.Parent,"HudFold");if not clientCheckpoint() then return end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local TextService=game:GetService("TextService")
local GuiService=game:GetService("GuiService")
local function connectClient(signal,callback)
 if clientDestroyed then return end
 local connection=signal:Connect(function(...)
  if not clientDestroyed then callback(...) end
 end)
 table.insert(clientConnections,connection)
 return connection
end
-- Claim only a true-to-false write at the start of this panel interval.
local touchControlsClaim
local function updateTouchControls(suppress)
 if suppress then
  if touchControlsClaim==nil then
   touchControlsClaim=GuiService.TouchControlsEnabled
   if touchControlsClaim then GuiService.TouchControlsEnabled=false end
  elseif touchControlsClaim and GuiService.TouchControlsEnabled then
   touchControlsClaim=false
  end
 elseif touchControlsClaim~=nil then
  local restore=touchControlsClaim
  touchControlsClaim=nil
  if restore and not GuiService.TouchControlsEnabled then GuiService.TouchControlsEnabled=true end
 end
end
ownClient(function() updateTouchControls(false) end)
local p=Players.LocalPlayer
local originalCameraMode=p.CameraMode
local originalMinZoom,originalMaxZoom=p.CameraMinZoomDistance,p.CameraMaxZoomDistance
local lastCameraMode,lastMinZoom,lastMaxZoom
ownClient(function()
 if lastCameraMode~=nil and p.CameraMode==lastCameraMode then p.CameraMode=originalCameraMode end
 if lastMinZoom~=nil and p.CameraMinZoomDistance==lastMinZoom then p.CameraMinZoomDistance=originalMinZoom end
 if lastMaxZoom~=nil and p.CameraMaxZoomDistance==lastMaxZoom then p.CameraMaxZoomDistance=originalMaxZoom end
end)
-- Keep wheel/pinch zoom outside first person on desktop and touch.
local function applyThirdPerson()
 if clientDestroyed then return end
 lastMaxZoom=math.max(originalMaxZoom,6);p.CameraMaxZoomDistance=lastMaxZoom
 lastMinZoom=math.max(originalMinZoom,6);p.CameraMinZoomDistance=lastMinZoom
 lastCameraMode=Enum.CameraMode.Classic;p.CameraMode=lastCameraMode
end
applyThirdPerson()
connectClient(p.CharacterAdded,applyThirdPerson)
local shared=RS:WaitForChild("Shared");if not clientCheckpoint() then return end
local Config=loadClientDependency(shared,"Config");if not clientCheckpoint() then return end
-- Resolve locally before drawing or replicating a movement frame. A wall
-- Part here would also obstruct aim rays through the open portal approach.
if Config.ResonanceTravel and Config.ResonanceLayout then
 local motion={}
 connectClient(Run.PostSimulation,function()
  local character=p.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if character~=motion.character or not root then
   motion.character=character;motion.apronPrevious=nil
  end
  if not root then return end
  local locked=p:GetAttribute("HallCombatLock")==true and not p:GetAttribute("TestFlight")
   and workspace:GetServerTimeNow()>=(p:GetAttribute("ProtectionEnds") or 0)
  Config.ResonanceLayout.EnforceApron(motion,root,locked,true)
 end)
end
local InteractionRules=loadClientDependency(RS.Shared,"InteractionRules");if not clientCheckpoint() then return end
local mic=loadClientDependency(script.Parent,"Microphone");if not clientCheckpoint() then return end
mic=mic.new()
ownClient(function() mic:Destroy() end);if not clientCheckpoint() then return end
local attackAudio=loadClientDependency(script.Parent,"AttackAudio");if not clientCheckpoint() then return end
attackAudio=attackAudio.new()
p:SetAttribute("KitAttackMix",attackAudio.level)
ownClient(function() attackAudio:Destroy() end);if not clientCheckpoint() then return end
local attackAudioSettings=loadClientDependency(RS.Shared,"AttackAudioConfig",true);if not clientCheckpoint() then return end
local gameplayAudio=loadClientDependency(script.Parent,"GameplayAudio");if not clientCheckpoint() then return end
gameplayAudio=gameplayAudio.new()
ownClient(function() gameplayAudio:Destroy() end);if not clientCheckpoint() then return end
local gameplayAudioSettings=loadClientDependency(RS.Shared,"GameplayAudioConfig",true);if not clientCheckpoint() then return end

connectClient(p.CharacterRemoving,function() gameplayAudio:Clear() end)
ownClient(function() p:SetAttribute("TrainingAudioWarning",nil) end)
local ShopUI=loadClientDependency(script.Parent,"ShopUI");if not clientCheckpoint() then return end
local shopUsed=false
local function clearShop()
 if shopUsed then ShopUI.Clear() end
end
ownClient(clearShop)
local ScreamEffects=loadClientDependency(script.Parent,"ScreamEffects");if not clientCheckpoint() then return end
local screamEffectsUsed=false
ownClient(function() if screamEffectsUsed then ScreamEffects.Clear() end end)
local remotes=RS:WaitForChild("ScreamRemotes");if not clientCheckpoint() then return end
local action=remotes:WaitForChild("Action");if not clientCheckpoint() then return end
-- Required channels can replicate separately from the folder.
remotes:WaitForChild("State");if not clientCheckpoint() then return end
remotes:WaitForChild("Effect");if not clientCheckpoint() then return end
local playerGui=p:WaitForChild("PlayerGui");if not clientCheckpoint() then return end
local gui=Instance.new("ScreenGui");ownClient(function() gui:Destroy() end);if not clientCheckpoint() then return end
gui.Name="ScreamUI";gui.ResetOnSpawn=false;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui
local dark=Color3.fromRGB(17,25,29);local panel=Color3.fromRGB(35,47,52);local gold=Color3.fromRGB(235,190,105);local white=Color3.fromRGB(246,241,226);local muted=Color3.fromRGB(177,192,193)
local data={level=1,xp=0,xpNext=Config.XPToNext(1),coins=0,health=100,sound="TinyAah",aura="Gold",quests={},settings={volume=.55,reducedShake=false}}
-- Match the aim GUI's viewport coordinates without moving the camera or covering HUD.
local beamFeedbackGui=Instance.new("ScreenGui");ownClient(function() beamFeedbackGui:Destroy() end);if not clientCheckpoint() then return end
beamFeedbackGui.Name="BeamFeedback";beamFeedbackGui.ResetOnSpawn=false
beamFeedbackGui.ScreenInsets=Enum.ScreenInsets.None;beamFeedbackGui.DisplayOrder=-1;beamFeedbackGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;beamFeedbackGui.Parent=p.PlayerGui
local beamScreenFeedback=loadClientDependency(script.Parent,"BeamScreenFeedback");if not clientCheckpoint() then return end
beamScreenFeedback=beamScreenFeedback.new(beamFeedbackGui)
ownClient(function() beamScreenFeedback:Destroy() end);if not clientCheckpoint() then return end

connectClient(p.CharacterRemoving,function() beamScreenFeedback:Clear() end)
connectClient(UIS.WindowFocusReleased,function() beamScreenFeedback:Clear() end)
connectClient(GuiService.MenuOpened,function() beamScreenFeedback:Clear() end)
-- Fail quiet if the platform comfort preference cannot be read.
local platformReducedMotion=true
local function refreshScreenComfort()
 local ok,value=pcall(function() return GuiService.ReducedMotionEnabled end)
 platformReducedMotion=not ok or value==true
 if platformReducedMotion then beamScreenFeedback:Clear() end
end
refreshScreenComfort()
do
 local comfortOk,comfortSignal=pcall(function() return GuiService:GetPropertyChangedSignal("ReducedMotionEnabled") end)
 if comfortOk then connectClient(comfortSignal,refreshScreenComfort) end
end
local function frame(parent,name,size,pos,color)
 local f=Instance.new("Frame");f.Name=name;f.Size=size;f.Position=pos;f.BackgroundColor3=color or dark;f.BorderSizePixel=0;f.Parent=parent
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,10);c.Parent=f;return f
end
local function label(parent,text,size,pos,fontSize,color)
 local l=Instance.new("TextLabel");l.Size=size;l.Position=pos;l.BackgroundTransparency=1;l.Text=text;l.TextSize=fontSize or 15;l.Font=Enum.Font.GothamMedium;l.TextColor3=color or white;l.TextXAlignment=Enum.TextXAlignment.Left;l.TextWrapped=true;l.Parent=parent;return l
end
local buttonFeedback={}
function buttonFeedback.reduced()
 return platformReducedMotion or data.settings.reducedShake
end
function buttonFeedback.focus(name)
 if clientDestroyed or not buttonFeedback.menu then return end
 buttonFeedback.menu:Focus(name,os.clock())
end
function buttonFeedback.show(button)
 if buttonFeedback.responses then buttonFeedback.responses:Press(button,os.clock(),data.coins) end
 if buttonFeedback.reduced() then return end
 local center=button.AbsolutePosition+button.AbsoluteSize/2-gui.AbsolutePosition
 local bounds=gui.AbsoluteSize
 if center.X<0 or center.Y<0 or center.X>bounds.X or center.Y>bounds.Y then return end
 if not buttonFeedback.ring then
  -- Keep the activation mark outside cards that redraw in their callback.
  local ring=Instance.new("Frame")
  ring.Name="ButtonActivationRing"
  ring.AnchorPoint=Vector2.new(.5,.5)
  ring.Size=UDim2.fromOffset(18,18)
  ring.BackgroundTransparency=1
  ring.Active=false;ring.Interactable=false;ring.Selectable=false
  ring.ZIndex=100
  local corner=Instance.new("UICorner")
  corner.CornerRadius=UDim.new(.5,0)
  corner.Parent=ring
  local accent=Instance.new("UIStroke")
  accent.Name="ButtonActivationAccent"
  accent.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  accent.Color=gold
  accent.Thickness=2
  accent.Parent=ring
  ring.Parent=gui
  buttonFeedback.ring=ring
  buttonFeedback.accent=accent
 end
 if buttonFeedback.fade then buttonFeedback.fade:Cancel() end
 buttonFeedback.ring.Position=UDim2.fromOffset(center.X,center.Y)
 buttonFeedback.accent.Transparency=.15
 buttonFeedback.fade=Tween:Create(buttonFeedback.accent,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Transparency=1})
 buttonFeedback.fade:Play()
end
function buttonFeedback.play(name)
 -- The claim sound still needs a confirmed server day change.
 if name=="ClaimDailySignal" then buttonFeedback.awaitDailyUntil=os.clock()+5 end
 local menu=buttonFeedback.menu
 if menu and not clientDestroyed then
  local response=buttonFeedback.responses
  pcall(menu.Play,menu,name,buttonFeedback.closing(name),os.clock(),response and response.kind=="Pending" and response.request==name)
 end
end
local function button(parent,name,text,size,pos,callback,color)
 local b=Instance.new("TextButton");b.Name=name;b.Size=size;b.Position=pos;b.BackgroundColor3=color or panel;b.TextColor3=white;b.Text=text;b.TextSize=14;b.Font=Enum.Font.GothamBold;b.AutoButtonColor=true;b.BorderSizePixel=0;b.Parent=parent
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=b
 FestivalButtons.Style(b,buttonFeedback)
 local function activate(...)
  if clientDestroyed or not b.Visible or not b.Active or not b.Interactable then return end
  pcall(buttonFeedback.show,b)
  buttonFeedback.play(name)
  callback(...)
 end
 b.Activated:Connect(activate)
 return b
end
-- Presentation only: no subscriptions, assets, input handlers or independent lifetime.
local academy={}
function academy.beamColor()
  local launchColor=Config.Auras[data.aura] or Config.Auras.Gold
  if data.spectrumPass==true and data.useCustomColor==true and type(data.customColor)=="string"
   and data.customColor:match("^%x%x%x%x%x%x$") then
   launchColor=Color3.fromHex(data.customColor)
  end
  return launchColor
end
function academy.surface(object,accent)
 local stroke=Instance.new("UIStroke");stroke.Name="AcademyEdge";stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=accent or Color3.fromRGB(89,110,114);stroke.Transparency=.45;stroke.Thickness=1;stroke.Parent=object
 local shade=Instance.new("UIGradient");shade.Name="AcademyDepth";shade.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(183,196,201));shade.Rotation=90;shade.Parent=object
end
function academy.mark(parent,kind,pos,size,color)
 local icon=Instance.new("Frame");icon.Name="AcademyIcon_"..kind;icon.BackgroundTransparency=1;icon.Position=pos;icon.Size=UDim2.fromOffset(size,size);icon.Active=false;icon.Selectable=false;icon.Interactable=false;icon.Parent=parent
 local function bar(x,y,w,h)
  local f=Instance.new("Frame");f.Name="Glyph";f.BorderSizePixel=0;f.BackgroundColor3=color;f.Position=UDim2.fromScale(x,y);f.Size=UDim2.fromScale(w,h);f.Active=false;f.Selectable=false;f.Interactable=false;f.Parent=icon
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,2);corner.Parent=f
 end
 if kind=="voice" then
  bar(.08,.36,.12,.28);bar(.30,.18,.12,.64);bar(.52,.06,.12,.88);bar(.74,.26,.12,.48)
 elseif kind=="health" then bar(.36,.1,.28,.8);bar(.1,.36,.8,.28)
 elseif kind=="progress" then bar(.10,.65,.18,.25);bar(.40,.4,.18,.5);bar(.70,.1,.18,.8)
 end
 return icon
end
-- Original, static menu glyphs. Labels remain the accessible action identity.
academy.tabIcons={}
function academy.tabIcon(parent,kind)
 local icon=Instance.new("Frame");icon.Name="MenuIcon_"..kind;icon.Size=UDim2.fromOffset(20,20)
 icon.ZIndex=parent.ZIndex+1;icon.BackgroundTransparency=1;icon.Visible=false;icon.Active=false;icon.Selectable=false;icon.Interactable=false;icon.Parent=parent
 local ink=Color3.fromRGB(28,36,64);local light=Color3.fromRGB(255,242,199)
 local warm=Color3.fromRGB(240,190,91);local cool=Color3.fromRGB(143,191,202)
 local function shape(name,x,y,w,h,color,rotation,round)
  local f=Instance.new("Frame");f.Name=name;f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h)
  f.ZIndex=icon.ZIndex;f.BorderSizePixel=0;f.BackgroundColor3=color;f.Rotation=rotation or 0
  f.Active=false;f.Selectable=false;f.Interactable=false;f.Parent=icon
  if round then local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,round);c.Parent=f end
  return f
 end
 if kind=="Shop" then
  shape("StackInk",2,8,16,10,ink,0,4);shape("StackShade",4,10,12,6,warm,0,3)
  shape("CoinInk",2,2,16,11,ink,0,5);shape("CoinFace",4,4,12,7,light,0,4);shape("CoinFacet",5,8,10,2,warm,0,1)
 elseif kind=="Screams" then
  shape("BeamInk",2,7,16,7,ink,-18,2);shape("BeamFace",3,8,14,4,warm,-18,1)
  shape("EmitterInk",2,5,6,11,ink,-18,2);shape("EmitterFace",3,6,3,8,cool,-18,1)
  shape("Core",7,8,10,2,light,-18,1)
 elseif kind=="Quests" then
  shape("PageInk",3,1,14,18,ink,0,3);shape("PageFace",5,3,10,14,light,0,2)
  shape("CheckShort",6,7,3,2,cool,40);shape("CheckLong",8,6,6,2,cool,-42)
  shape("LineOne",7,12,6,2,warm);shape("LineTwo",7,15,4,1,warm)
 elseif kind=="Style" then
  shape("BackInk",2,3,12,14,ink,-18,3);shape("BackFace",4,5,8,10,cool,-18,2)
  shape("FrontInk",6,3,12,14,ink,15,3);shape("FrontFace",8,5,8,10,warm,15,2);shape("Shine",9,6,5,2,light,15,1)
 elseif kind=="Map" then
  shape("MapInk",1,3,18,15,ink,0,2);shape("WestFold",3,5,4,10,light)
  shape("MiddleFold",7,4,6,12,cool);shape("EastFold",13,5,4,10,light)
  shape("Route",5,9,10,2,warm,-18);shape("Destination",13,7,3,3,ink,0,1)
 elseif kind=="Records" then
  shape("Handles",1,4,18,8,warm,0,4);shape("Hollow",3,6,14,4,ink,0,2)
  shape("Stem",9,11,2,6,warm);shape("Base",5,16,10,3,light,0,1)
  shape("Cup",5,2,10,12,warm,0,4);shape("Rim",4,2,12,3,light,0,1)
  shape("Facet",7,6,2,5,light,0,1)
 elseif kind=="Arcade" then
  shape("LeftGrip",1,8,6,10,ink,14,3);shape("RightGrip",13,8,6,10,ink,-14,3)
  shape("Controller",1,4,18,10,ink,0,4)
  shape("PadX",3,8,6,2,light);shape("PadY",5,6,2,6,light)
  shape("Jump",12,9,3,3,warm,0,2);shape("Action",15,6,3,3,cool,0,2)
 elseif kind=="Settings" then
  for i=0,2 do
   shape("Rail"..i,2,3+i*6,16,3,ink,0,1)
   local x=({5,11,7})[i+1]
   shape("KnobInk"..i,x,1+i*6,5,7,ink,0,2)
   shape("KnobFace"..i,x+1,2+i*6,3,4,i==1 and cool or light,0,1)
  end
 end
 local padding=Instance.new("UIPadding");padding.Name="MenuTextInset";padding.Parent=parent
 return icon,padding
end
function academy.layoutTab(button,icon,padding,width)
 -- Scaled controller and accessibility captions can exceed the authored TextSize.
 local reading=button.TextScaled and button:FindFirstChild("ReadingSize")
 local size=reading and reading.MaxTextSize or button.TextSize
 local measured=TextService:GetTextSize(button.Text,size,button.Font,Vector2.new(1000,1000)).X
 local total=20+6+math.ceil(measured)
 local fits=width>=total+16
 icon.Visible=fits
 padding.PaddingRight=UDim.new(0,fits and (width-total)/2 or 0)
 button.TextXAlignment=fits and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center
 icon.Position=UDim2.new(0,(width-total)/2,0.5,-10)
end
local top=frame(gui,"Navigation",UDim2.fromOffset(250,40),UDim2.fromOffset(14,12));top.BackgroundTransparency=1
local windowFocused=true
function academy.hapticsBlocked()
 local pending=academy.pendingSettings and academy.pendingSettings.reducedShake
 return data.settings.reducedShake or platformReducedMotion or not windowFocused
  or (pending~=nil and pending.value and pending.session==data.testSession and os.clock()<pending.untilAt)
end
local function cueContext()
 local enabled=gameplayAudio.enabled==true
 local voice=not mic.ready or mic.power>.12 -- unknown microphone state uses the conservative duck
 local speaking=mic.ready==true and mic.power>.12
 if gameplayAudio.musicVoice~=speaking then gameplayAudio.musicVoice=speaking;p:SetAttribute("MusicVoiceActive",speaking) end
 local suppressed=mic.phase~=nil -- quiet/voice calibration; spectators without a mic can hear
 if gameplayAudio.bossEnabled~=enabled then gameplayAudio.bossEnabled=enabled;p:SetAttribute("BossAudioEnabled",enabled) end
 if gameplayAudio.bossVoice~=voice then gameplayAudio.bossVoice=voice;p:SetAttribute("BossAudioVoiceActive",voice) end
 if gameplayAudio.bossSuppressed~=suppressed then gameplayAudio.bossSuppressed=suppressed;p:SetAttribute("BossAudioSuppressed",suppressed) end
 local training=enabled and gameplayAudio.trainingThreat==true
 if training~=(gameplayAudio.trainingCue==true) then
  gameplayAudio.trainingCue=training
  p:SetAttribute("TrainingAudioWarning",training or nil)
 end
 local warning=p:GetAttribute("BossCombatHint") or p:GetAttribute("ArenaBossCombatHint")
 gameplayAudio:SetContext(speaking,suppressed,not mic.ready,enabled and (warning~=nil or training),p:GetAttribute("HoldPvESelected")==true)
end
local function playGameplayCue(kind,position)
 cueContext()
 if position then
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  if not root or (root.Position-position).Magnitude>gameplayAudioSettings.Range then return end
 end
 gameplayAudio:Play(kind,os.clock(),position)
 if not position and academy.haptics then
  academy.haptics:Pulse(kind,os.clock(),academy.hapticsBlocked())
 end
end
-- Attribute edges report accepted changes, not button requests or sprint renewals.
connectClient(p:GetAttributeChangedSignal("Sprinting"),function()
 if p:GetAttribute("Sprinting")==true then playGameplayCue("Sprint") end
end)
for _,attribute in {"TestFlight","EchoBoardRiding"} do
 local active=p:GetAttribute(attribute)==true
 connectClient(p:GetAttributeChangedSignal(attribute),function()
  local nextActive=p:GetAttribute(attribute)==true
  if active==nextActive then return end
  active=nextActive
  if p.Character then
   if attribute=="EchoBoardRiding" then playGameplayCue(active and "BoardMount" or "BoardStow")
   else playGameplayCue(active and "Takeoff" or "Touchdown") end
  end
 end)
end
local modal=frame(gui,"Menu",UDim2.fromOffset(720,520),UDim2.fromScale(.5,.5));modal.AnchorPoint=Vector2.new(.5,0);modal.ZIndex=10;modal.Visible=false
do
 local menuEdge=Instance.new("UIStroke");menuEdge.Color=Color3.fromRGB(101,159,241);menuEdge.Transparency=.26;menuEdge.Thickness=2;menuEdge.Parent=modal
 modal.BackgroundColor3=Color3.new(1,1,1)
 local menuGlow=Instance.new("UIGradient");menuGlow.Color=ColorSequence.new(Color3.fromRGB(24,48,93),Color3.fromRGB(8,14,34));menuGlow.Rotation=62;menuGlow.Parent=modal
 local cyan=Color3.fromRGB(103,235,255)
 frame(modal,"SignalStripe",UDim2.fromOffset(68,4),UDim2.fromOffset(22,0),cyan)
 local wave=frame(modal,"Waveform",UDim2.fromOffset(144,36),UDim2.new(1,-224,0,14))
 wave.BackgroundTransparency=1;academy.menuWave=wave
 for i,h in {4,8,14,8,6,12,22,32,18,9,5,11,17,25,15,6,9,16,11,7,4} do
  local band=frame(wave,"Band",UDim2.fromOffset(4,h),UDim2.fromOffset((i-1)*7,18-h/2),i>11 and gold or cyan)
  band.BackgroundTransparency=.12+math.abs(i-11)*.06;band.Rotation=14
 end
end
local menuScale=Instance.new("UIScale");menuScale.Parent=modal
local title=label(modal,"BEAM COLLECTION",UDim2.new(1,-85,0,36),UDim2.fromOffset(22,15),23,Color3.fromRGB(248,251,255))
title.Font=Enum.Font.GothamBlack
local subtitle=label(modal,"Train for XP. Unlock a new beam style every ten levels.",UDim2.new(1,-44,0,25),UDim2.fromOffset(22,52),14,Color3.fromRGB(182,209,247))
local renderedMenuKey,renderedTab
local renderRevision=0
local function closeMenu()
 if academy.arcadeOpen then academy.leaveArcade() end
 academy.returnTile=nil
 academy.recordReturn=nil;academy.recordRestore=nil
 academy.recordScope=nil;academy.recordFocus=nil
 if academy.clearTestCode then academy.clearTestCode() end
 if academy.clearWorldTravelFocus then academy.clearWorldTravelFocus() end
 academy.beamIllustration=nil
 academy.focusMicRetry=nil
 modal.Visible=false
 academy.menuNoticeRequested=nil
 academy.menuQuestFocus=nil
 if academy.refreshTestLauncher then academy.refreshTestLauncher() end
 clearShop()
 -- Retain the previous tab/scroll position, but rebuild its subscriptions on reopen.
 renderedMenuKey=nil;renderRevision+=1
end
button(modal,"Close","X",UDim2.fromOffset(44,44),UDim2.new(1,-56,0,10),function() closeMenu() end).BackgroundColor3=Color3.fromRGB(130,52,86)
local content=Instance.new("ScrollingFrame");content.Name="Content";content.Size=UDim2.new(1,-40,1,-148);content.Position=UDim2.fromOffset(20,132);content.BackgroundTransparency=1;content.BorderSizePixel=0;content.ScrollBarThickness=4;content.AutomaticCanvasSize=Enum.AutomaticSize.Y;content.CanvasSize=UDim2.new();content.Parent=modal
content.ScrollBarImageColor3=Color3.fromRGB(110,221,255)
do local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,10);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=content end
local selected="Style";local render;local tabs={};local mapDot;local devPanel;local narrow=false;local lastLayoutWidth=0
function buttonFeedback.closing(name)
 if name=="TestToggle" then return devPanel and devPanel.Visible or false end
 return modal.Visible and (not name or name=="ShopToggle" or name=="MiniMap" and selected=="Map")
end
academy.hideMap=Config.ResonanceLayout~=nil
academy.partyWorld=Config.CompactCity==true and not Config.ResonanceLayout
academy.hallWorld=Config.ResonanceTravel and Config.ResonanceLayout~=nil
local conversationPanel,showConversation,closeConversation
local observedMicInterruption=0
function academy.gearUpgrade(data)
 local highestOwned
 for index,item in ipairs(Config.Gear.Items) do
  if Config.Gear.Owned(data,item.id) then highestOwned=index end
 end
 return highestOwned and Config.Gear.Items[highestOwned+1]
end
function academy.hasStrongerGear(data,item)
 for _,ownedGear in ipairs(Config.Gear.Items) do
  if ownedGear.bonus>item.bonus and Config.Gear.Owned(data,ownedGear.id) then return true end
 end
 return false
end
local function toggleTab(name,resetScroll,focusQuest)
 if academy.partyOpen then return end
 if name=="Map" and academy.hideMap then return end
 if academy.clearTestCode then academy.clearTestCode() end
 local opening=not modal.Visible or selected~=name
 if academy.arcadeOpen and name~="Arcade" then academy.leaveArcade() end
 if selected=="Records" and name~="Records" then
  academy.recordReturn=nil;academy.recordFocus=nil
  academy.homeButton.NextSelectionDown=nil
 end
 if opening and modal.Visible and selected=="Home" and academy.deck and name~="Rewards" then
  for _,row in ipairs(academy.deck.cards) do
   if row.button.Name=="Open"..name then
    academy.returnTile={button=row.button,scroll=academy.deck.root.CanvasPosition}
    break
   end
  end
 end
 selected=name;if not opening then closeMenu();return end;modal.Visible=true
 academy.menuQuestFocus=name=="Quests" and focusQuest or nil
 if academy.hideMiniMapForMenu then academy.hideMiniMapForMenu() end
 if academy.refreshTestLauncher then academy.refreshTestLauncher() end
 if opening then
  if name=="Style" then
   -- Keep item positions stable across a purchase response while this tab is open.
   local nextUpgrade=academy.gearUpgrade(data)
   if nextUpgrade~=academy.nextGearUpgrade then resetScroll=true end
   academy.nextGearUpgrade=nextUpgrade
  end
  if name=="Map" and Config.CompactCity~=false and academy.sidebarMenu and academy.guideTarget then resetScroll=true end
  if resetScroll then renderedTab=nil;renderedMenuKey=nil end
  if name=="Shop" then action:FireServer("ShopRefresh") end
  if closeConversation then closeConversation() end
  if devPanel then devPanel.Visible=false end
  render()
 end
end
local function toggle()
 if modal.Visible then closeMenu()
 elseif academy.starterGearReady then toggleTab("Style",true)
 else toggleTab("Home",true) end
end
local shop=button(top,"ShopToggle","MENU [B]",UDim2.fromOffset(125,36),UDim2.fromOffset(0,0),toggle,gold);shop.TextColor3=dark
local notifications
local questsToggle=button(top,"QuestsToggle","QUESTS",UDim2.fromOffset(95,36),UDim2.fromOffset(134,0),function()
 academy.menuNoticeRequested=academy.noticeShortcut
 local active=notifications and notifications.active
 local gear=academy.noticeShortcut and active and active.key=="gearReceipt"
 toggleTab(gear and "Style" or "Quests",true)
end)
questsToggle.Visible=false
academy.surface(shop);academy.surface(questsToggle)
questsToggle.BackgroundColor3=Color3.fromRGB(27,49,91)
academy.passesToggle=button(top,"PassesToggle","PASSES",UDim2.fromOffset(64,46),UDim2.fromOffset(80,0),function()
 if academy.passesToggle.Visible and not modal.Visible and not GuiService.MenuIsOpen then toggleTab("Shop",true) end
end,Color3.fromRGB(78,55,27))
academy.passesToggle.TextColor3=gold;academy.passesToggle.Visible=false
academy.surface(academy.passesToggle,gold)
do
 local signal=frame(academy.passesToggle,"StoreSignal",UDim2.fromOffset(24,2),UDim2.new(.5,-12,1,-6),gold)
 signal.Interactable=false;signal.Active=false;signal.Selectable=false
end
local function questLauncherText()
 return academy.questLauncherCaption or "QUESTS"
end
local hud=frame(gui,"CompactHUD",UDim2.fromOffset(242,94),UDim2.new(0,14,1,-108));hud.BackgroundTransparency=.04
hud.BackgroundColor3=Color3.fromRGB(18,33,66)
academy.surface(hud,Color3.fromRGB(101,159,241))
frame(hud,"EnergyAccent",UDim2.fromOffset(48,3),UDim2.fromOffset(12,0),Color3.fromRGB(103,235,255))
local levelBadge=frame(hud,"LevelBadge",UDim2.fromOffset(82,24),UDim2.fromOffset(12,8),gold)
levelBadge.Active=false;levelBadge.Selectable=false;levelBadge.Interactable=false
local stats=label(levelBadge,"LEVEL 1",UDim2.fromScale(1,1),UDim2.new(),12,dark)
stats.Name="LevelValue";stats.Font=Enum.Font.GothamBold;stats.TextXAlignment=Enum.TextXAlignment.Center;stats.TextWrapped=false
local coins=label(hud,"0 coins",UDim2.fromOffset(128,24),UDim2.fromOffset(102,8),13,white)
coins.TextColor3=Color3.fromRGB(255,215,124);coins.Name="CoinValue";coins.Font=Enum.Font.GothamBold;coins.TextXAlignment=Enum.TextXAlignment.Right;coins.TextWrapped=false
coins.Active=false;coins.Selectable=false;coins.Interactable=false
do local scale=Instance.new("UITextSizeConstraint");scale.Name="CoinTextScale";scale.MinTextSize=9;scale.MaxTextSize=13;scale.Parent=coins end
academy.healthMark=academy.mark(hud,"health",UDim2.fromOffset(12,36),10,Color3.fromRGB(130,211,174))
local health=label(hud,"100 HP",UDim2.fromOffset(204,18),UDim2.fromOffset(26,32),14)
health.Name="HealthValue";health.Font=Enum.Font.GothamBold;health.TextWrapped=false
academy.incomingHit=label(hud,"BEAM HIT YOU",UDim2.fromOffset(116,18),UDim2.fromOffset(114,32),13,Color3.fromRGB(255,157,146))
academy.incomingHit.Name="IncomingBeamHit"
academy.incomingHit.Font=Enum.Font.GothamBold
academy.incomingHit.TextXAlignment=Enum.TextXAlignment.Right
academy.incomingHit.TextWrapped=false
academy.incomingHit.Visible=false
academy.incomingHit.Active=false;academy.incomingHit.Selectable=false;academy.incomingHit.Interactable=false
local hf
do
 local track=frame(hud,"HealthTrack",UDim2.fromOffset(218,8),UDim2.fromOffset(12,51),Color3.fromRGB(6,14,31))
 academy.healthLoss=frame(track,"RecentLoss",UDim2.new(),UDim2.new(),Color3.fromRGB(255,179,159))
 academy.healthLoss.Visible=false;academy.healthLoss.Interactable=false
 hf=frame(track,"Fill",UDim2.fromScale(1,1),UDim2.new(),Color3.fromRGB(105,224,158))
 local sheen=Instance.new("UIGradient");sheen.Color=ColorSequence.new(Color3.fromRGB(218,232,255),Color3.new(1,1,1));sheen.Parent=hf
 for i=1,3 do
  local tick=Instance.new("Frame");tick.Name="Quarter";tick.BorderSizePixel=0;tick.Interactable=false
  tick.Size=UDim2.new(0,2,1,0);tick.Position=UDim2.new(i/4,-1,0,0)
  tick.BackgroundColor3=track.BackgroundColor3;tick.BackgroundTransparency=.32;tick.Parent=track
 end
end
local displayedHealth,displayedMaximum,healthSource
do
 local barTweens={}
 function academy.settleBars()
  for fill,motion in barTweens do
   motion.tween:Cancel()
   fill.Size=motion.size
  end
  table.clear(barTweens)
 end
 ownClient(academy.settleBars)
 function academy.fillBar(fill,fraction)
  local motion=barTweens[fill]
  if motion and motion.fraction==fraction then return end
  if motion then motion.tween:Cancel();barTweens[fill]=nil end
  local size=UDim2.fromScale(fraction,1)
  if fill.Size==size then return end
  if platformReducedMotion or (data.settings and data.settings.reducedShake) or not (Tween and Tween.Create) then
   fill.Size=size
   return
  end
  local tween=Tween:Create(fill,TweenInfo.new(.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=size})
  barTweens[fill]={tween=tween,size=size,fraction=fraction}
  tween:Play()
 end
end
local function refreshHealth()
 local character=p.Character
 if platformReducedMotion or (data.settings and data.settings.reducedShake) then academy.settleBars() end
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 -- Keep the last observed value between characters; a generic server snapshot
 -- must not briefly show full health over a dead or missing character.
 local loss=academy.healthLoss
 if loss.Visible and (healthSource~=humanoid or os.clock()>=academy.lossUntil) then loss.Visible=false end
 if not humanoid and displayedHealth~=nil then healthSource=nil;academy.lowHealth=false;return end
 local maximum=math.max(1,humanoid and humanoid.MaxHealth or data.maxHealth or 100)
 local current=math.clamp(humanoid and humanoid.Health or data.health or maximum,0,maximum)
 local sameLife=humanoid and humanoid==healthSource and maximum==displayedMaximum
 if current==displayedHealth and maximum==displayedMaximum and humanoid==healthSource then return end
 -- Keep the start of a damage burst behind the live fill. Healing or a new life clears it.
 if sameLife and current>0 and current<displayedHealth then
  if not loss.Visible then loss.Size=UDim2.fromScale(displayedHealth/maximum,1) end
  academy.lossUntil=os.clock()+.55
  loss.Visible=true
 else loss.Visible=false end
 displayedHealth,displayedMaximum,healthSource=current,maximum,humanoid
 local fraction=current/maximum
 academy.lowHealth=current>0 and fraction<=.25
 hf.BackgroundColor3=fraction<=.25 and Color3.fromRGB(255,81,92) or fraction<=.5 and Color3.fromRGB(255,186,74) or Color3.fromRGB(105,224,158)
 health.TextColor3=academy.lowHealth and Color3.fromRGB(255,171,164) or white
 health.Text=string.format("%d/%d",math.ceil(current),math.ceil(maximum))
 academy.fillBar(hf,fraction)
end
local xpText=label(hud,"0 / 103 XP",UDim2.new(1,-38,0,19),UDim2.fromOffset(26,61),12,Color3.fromRGB(202,221,255))
xpText.Name="Experience";xpText.TextScaled=true
do local xpScale=Instance.new("UITextSizeConstraint");xpScale.Name="XPTextScale";xpScale.MaxTextSize=12;xpScale.MinTextSize=9;xpScale.Parent=xpText end
local xf=frame(frame(hud,"XPTrack",UDim2.fromOffset(218,4),UDim2.fromOffset(12,82),panel),"Fill",UDim2.fromScale(0,1),UDim2.new(),gold)
academy.progressMark=academy.mark(hud,"progress",UDim2.fromOffset(12,64),10,gold)
function academy.layoutStatusCard(compact,forcedWidth)
 compact=compact or forcedWidth~=nil
 local width=forcedWidth or (compact and 218 or 242)
 local narrow=width<218
 local warningX=compact and math.min(112,width-92) or 114
 hud.Size=UDim2.fromOffset(width,compact and 78 or 94)
 levelBadge.Size=UDim2.fromOffset(compact and 68 or 82,compact and 20 or 24)
 levelBadge.Position=UDim2.fromOffset(12,compact and 6 or 8)
 coins.Size=UDim2.fromOffset(compact and width-98 or 128,compact and 20 or 24)
 coins.TextScaled=narrow
 coins.Position=UDim2.fromOffset(compact and 86 or 102,compact and 6 or 8)
 health.Size=UDim2.fromOffset(warningX-30,18)
 health.Position=UDim2.fromOffset(26,compact and 27 or 32)
 academy.healthMark.Position=UDim2.fromOffset(12,compact and 31 or 36)
 academy.incomingHit.Size=UDim2.fromOffset(width-warningX-12,18)
 academy.incomingHit.Position=UDim2.fromOffset(warningX,compact and 27 or 32)
 academy.incomingHit.TextSize=compact and 11 or 13
 hf.Parent.Size=UDim2.new(1,-24,0,compact and 6 or 8)
 hf.Parent.Position=UDim2.fromOffset(12,compact and 46 or 51)
 xpText.Size=UDim2.new(1,-38,0,compact and 15 or 19)
 xpText.Position=UDim2.fromOffset(26,compact and 53 or 61)
 academy.progressMark.Position=UDim2.fromOffset(12,compact and 55 or 64)
 xf.Parent.Size=UDim2.new(1,-24,0,4)
 xf.Parent.Position=UDim2.fromOffset(12,compact and 70 or 82)
end
local zone=label(gui,"SAFE • PvP OFF",UDim2.fromOffset(240,28),UDim2.new(.5,-120,0,12),13);zone.Name="ZoneStatus";zone.TextXAlignment=Enum.TextXAlignment.Center
zone.BackgroundColor3=Color3.fromRGB(18,33,66);zone.BackgroundTransparency=.08
do local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=zone end
academy.surface(zone)
-- Keep the time cue inside the existing status pill, including narrow touch layouts.
academy.strikeClock=frame(zone,"StrikeClock",UDim2.new(),UDim2.new(0,10,.5,0),gold)
academy.strikeClock.AnchorPoint=Vector2.new(0,.5)
academy.strikeClock.Visible=false
academy.strikeClockRight=frame(zone,"StrikeClockRight",UDim2.new(),UDim2.new(1,-10,.5,0),gold)
academy.strikeClockRight.AnchorPoint=Vector2.new(1,.5)
academy.strikeClockRight.Visible=false
function academy.updateStrikeClock(boss,now)
 local bar,right=academy.strikeClock,academy.strikeClockRight
 local remaining
 if boss then
  local start=boss:GetAttribute("BossAttackStartAt")
  local deadline=boss:GetAttribute("BossAttackAt")
  -- The zone cue already checks participant, serial, impact and footprint.
  -- Ignore partial timing updates and never lengthen the tell for network grace.
  if type(start)=="number" and type(deadline)=="number" and start<=now and now<deadline
   and boss:GetAttribute("BossStateAt")==start and boss:GetAttribute("BossWindupUntil")==deadline and deadline-start<=4 then
   remaining=(deadline-now)/(deadline-start)
  end
 end
 local show=false
 if remaining then
  -- Short phone rows have no vertical space below the text. Reserve the
  -- rounded ends and six pixels of clearance on either side of the cue.
  local room=math.floor((zone.Size.X.Offset-zone.TextBounds.X)/2)-16
  if room>0 then
   show=true
   local width=math.max(1,math.floor(room*remaining+.5))
   if bar.Size.X.Offset~=width then
    bar.Size=UDim2.fromOffset(width,3)
    right.Size=bar.Size
   end
  end
 end
 if bar.Visible~=show then bar.Visible=show;right.Visible=show end
end
-- Immediate local zone cue only; server damage authorization remains independent.
function academy.refreshZone()
 local character=p.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local position=root and root.Position
 local enabled=position and Config.InArena(position)==true or false
 academy.inArena=enabled
 local garden=enabled and Config.InGardenPvp and Config.InGardenPvp(position)==true
 local layout=Config.ResonanceLayout
 local hallApron=layout and position and not enabled and layout.Contains(layout.Hall,position) and layout.IsSafeApron(position)
 local arenaBossHint=enabled and not garden and not layout and p:GetAttribute("ArenaBossCombatHint")
 local bossHint=not enabled and position and p:GetAttribute("BossCombatHint")
 academy.zoneBoss=nil;academy.zoneBossCue=nil;academy.zoneBossSerial=nil
 local source=(bossHint or arenaBossHint) and p:GetAttribute("BossCombatHintSource")
 if type(source)=="string" and source~="" then
  local world=workspace:FindFirstChild("ScreamSimulatorWorld")
  local encounters=world and world:FindFirstChild("BossEncounters")
  local boss=encounters and encounters:FindFirstChild(source)
  local cue=boss and (not arenaBossHint or boss:GetAttribute("BossStadium")==true)
   and academy.liveBossZoneCue(boss,character,position,workspace:GetServerTimeNow())
  if cue then
   academy.zoneBoss=boss;academy.zoneBossCue=cue;academy.zoneBossSerial=boss:GetAttribute("BossAttackSerial")
  end
  if bossHint then bossHint=cue end
  if arenaBossHint then arenaBossHint=cue end
 end
 local strikeAt=not enabled and not bossHint and position and character:GetAttribute("TrainingStrikeAt")
 local trainingHint=false
 local drill="MOVE OR DODGE"
 if academy.TrainingRules.WarningTimeOpen(strikeAt,workspace:GetServerTimeNow()) then
  local center=character:GetAttribute("TrainingStrikeCenter")
  local humanoid=character:FindFirstChildOfClass("Humanoid")
  if typeof(center)=="Vector3" and humanoid and humanoid.Health>0 then
   local tier=character:GetAttribute("TrainingStrikeTier")
   if tier=="brawler" or tier=="elite" then
    local origin=character:GetAttribute("TrainingStrikeOrigin")
    local home=character:GetAttribute("TrainingStrikeHome")
    if typeof(origin)=="Vector3" and typeof(home)=="Vector3" then
     local lanes=academy.TrainingRules.Lanes(tier,center,origin,home)
     trainingHint=academy.TrainingRules.InLanes(lanes,center,position)
     drill=tier=="elite" and "FIND THE GAP" or "SIDESTEP"
    end
   else trainingHint=academy.TrainingRules.ContainsStrike(center,position) end
  end
 end
 academy.trainingWarning=trainingHint
 gameplayAudio.trainingThreat=trainingHint==true
 -- One cue per committed deadline. A late join or walking back into the
 -- same footprint must never restart the warning just before impact.
 if trainingHint and academy.warnedStrike~=strikeAt then
  academy.warnedStrike=strikeAt
  if strikeAt-workspace:GetServerTimeNow()>=.20 then playGameplayCue("TrainingWarning") end
 end
 academy.trainingDrill=trainingHint and drill~="MOVE OR DODGE" and drill or nil
 local bossRing=false
 academy.bossView=0
 if position and not garden and not layout and Config.CompactCity and academy.BossCatalog then
  for _,spec in ipairs(academy.BossCatalog.Entries) do
   if enabled and not spec.stadium then continue end
   local inside,view=academy.bossInsideRing(position,spec)
   academy.bossView=math.max(academy.bossView,view)
   if inside then
    if not enabled and not bossHint and not trainingHint then bossRing=true end
    break
   end
  end
 end
 local hallShield=layout and enabled and workspace:GetServerTimeNow()<(p:GetAttribute("ProtectionEnds") or 0)
 local pvpAhead=not layout and not enabled and not bossHint and not trainingHint and position
  and academy.guide and academy.guide:HasPvPAhead()
 local value=arenaBossHint and ("PvP ON • "..arenaBossHint)
  or enabled and (garden and "GARDEN • PvP ON" or "ARENA • PvP ON") or bossHint or trainingHint and drill
  or bossRing and (pvpAhead and "BOSS • PvP AHEAD" or "BOSS RING • PvP OFF")
  or pvpAhead and "SAFE • PvP AHEAD" or "SAFE • PvP OFF"
 -- The arena still drives boss geometry and warning timing. Only the
 -- combat status changes when a party cannot participate in PvP.
 local grouped=academy.partyWorld and position and (p:GetAttribute("PartySize") or 1)>1
 local exitLock=academy.partyWorld and position and p:GetAttribute("PartyExitLock")==true
 if grouped or exitLock then
  value=arenaBossHint and ("PvE • "..arenaBossHint) or bossHint or trainingHint and drill
   or exitLock and "Exit zone to enable PvP" or "PARTY • PvE ONLY"
 end
 if layout and position then
  if enabled then value=hallShield and "PvP • SPAWN SHIELD" or "RESONANCE HALL • PvP ON"
  elseif not Config.ResonanceTravel and layout.Contains(layout.Practice,position) then value="TRAINING LANDING • SAFE"
  elseif hallApron then value=Config.ResonanceTravel and "OVERWORLD PORTAL • SAFE" or "TRAINING PORTAL • SAFE" end
  local card=data and data.hallCard
  if card and (card.active or hallApron) then
   local seconds=math.max(0,math.ceil(card.endsAt-workspace:GetServerTimeNow()))
   if card.active then
    value=("R%d   %d–%d   %s %ds"):format(card.round,card.score,card.other,card.phase=="live" and "DUEL" or "IN",seconds)
    local centre=p:GetAttribute("DuelCentre")
    if centre and (position.X-centre.X)^2+(position.Z-centre.Z)^2>(layout.OuterGroove-14)^2 then
     value="DUEL • RETURN TO CENTRE"
    end
   elseif card.phase=="queue" then value="SAFE • FINDING RIVAL"
   elseif card.phase=="offer" then value=card.ready and "SAFE • WAITING" or ("DUELS & TRAVEL • %ds"):format(seconds)
   elseif card.phase=="result" then value=("SAFE • %d–%d • REMATCH?"):format(card.score,card.other) end
  end
 end
 academy.inBossRing=not not (bossRing or bossHint)
 academy.zoneWarning=not not (enabled or bossHint or trainingHint or pvpAhead or exitLock)
 if zone.Text~=value then
  zone.Text=value
  local escape=bossHint or arenaBossHint
  local warning=trainingHint and value==drill or escape and escape~="Stay in the clear"
  zone.TextColor3=warning and white or (hallShield or grouped or exitLock) and gold or enabled and Color3.fromRGB(255,140,139) or (bossHint or pvpAhead) and gold or white
  zone.Font=warning and Enum.Font.GothamBold or Enum.Font.GothamMedium
  local alpha,tint=warning and .02 or .08,warning and Color3.fromRGB(85,31,38) or dark
  if academy.access then academy.access:Apply(zone,alpha,tint)
  else zone.BackgroundTransparency=alpha;zone.BackgroundColor3=tint end
  local shade=zone:FindFirstChild("AcademyDepth")
  if shade then shade.Enabled=not warning end
 end
 academy.updateStrikeClock(academy.zoneBoss,workspace:GetServerTimeNow())
 return enabled,hallApron
end
function academy.layoutZone(viewport,touch,saveNotice,shortTabletStatusRail)
 local priorWidth=academy.zoneBoss and zone.Size.X.Offset
 -- On roomy desktops, leave the upper center clear for world-space boss nameplates.
 local leftRail=not touch and viewport.X>=820 and viewport.Y>=360
 -- A tall touch layout has space below Guide and above the native movement controls.
 local tabletSave=touch and viewport.X>=820 and viewport.Y>=540
 local saveOnLeft=tabletSave or shortTabletStatusRail
 local touchLandscape=touch and viewport.X>=448 and viewport.X>viewport.Y and viewport.Y<540
 if academy.phoneBossRail and viewport.Y>=304 then
  zone.Size=UDim2.fromOffset(242,20)
  zone.Position=UDim2.fromOffset(14,52);zone.TextSize=15
 elseif touchLandscape then
  -- The full navigation hitboxes end at y48 and CompactHUD begins at y64.
  zone.Size=UDim2.fromOffset(242,15)
  zone.Position=UDim2.fromOffset(14,48);zone.TextSize=15
 elseif touch or viewport.X<820 then
  zone.Size=UDim2.fromOffset(math.min(190,math.max(120,viewport.X-140)),14)
  zone.Position=UDim2.fromOffset(14,49);zone.TextSize=11
 else
  zone.Size=UDim2.fromOffset(240,24);zone.TextSize=13
  zone.Position=leftRail and UDim2.fromOffset(16,188) or UDim2.new(.5,-120,0,12)
 end
 if priorWidth and priorWidth~=zone.Size.X.Offset then
  academy.updateStrikeClock(academy.zoneBoss,workspace:GetServerTimeNow())
 end
 saveNotice.Position=saveOnLeft and UDim2.fromOffset(16,tabletSave and 284 or 170)
  or leftRail and UDim2.fromOffset(16,216) or UDim2.new(.5,-125,0,40)
 local badgeTop=saveOnLeft and saveNotice.Position.Y.Offset or zone.Position.Y.Offset
 academy.statusBadgeArea=(saveOnLeft or not touch and viewport.X>=820) and {
  x=viewport.X*saveNotice.Position.X.Scale+saveNotice.Position.X.Offset,
  y=badgeTop,width=saveNotice.Size.X.Offset,
  height=saveNotice.Position.Y.Offset+saveNotice.Size.Y.Offset-badgeTop,
 } or nil
end

local tracked=label(gui,"",UDim2.fromOffset(290,50),UDim2.fromOffset(16,56),13);tracked.Name="QuestTracker";tracked.TextYAlignment=Enum.TextYAlignment.Top
tracked.BackgroundColor3=dark;tracked.BackgroundTransparency=.06
academy.surface(tracked)
do
 local trackerCorner=Instance.new("UICorner");trackerCorner.CornerRadius=UDim.new(0,8);trackerCorner.Parent=tracked
 local trackerPadding=Instance.new("UIPadding");trackerPadding.PaddingLeft=UDim.new(0,6);trackerPadding.PaddingRight=UDim.new(0,6);trackerPadding.PaddingTop=UDim.new(0,4);trackerPadding.PaddingBottom=UDim.new(0,4);trackerPadding.Parent=tracked
end
local toast=label(gui,"",UDim2.new(.7,0,0,48),UDim2.fromScale(.15,.72),16,gold);toast.TextXAlignment=Enum.TextXAlignment.Center;toast.AnchorPoint=Vector2.new(.5,1);toast.Position=UDim2.fromScale(.5,.72)
toast.Name="Notification";toast.ZIndex=30;toast.BackgroundColor3=dark;toast.BackgroundTransparency=.08;toast.Visible=false
local saveNotice=label(gui,"",UDim2.fromOffset(250,28),UDim2.new(.5,-125,0,40),12,gold);saveNotice.TextXAlignment=Enum.TextXAlignment.Center
saveNotice.Name="SaveNotice";saveNotice.BackgroundColor3=dark;saveNotice.BackgroundTransparency=.08
do local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=saveNotice end
academy.surface(saveNotice,gold)
notifications=loadClientDependency(script.Parent,"NotificationQueue");if not clientCheckpoint() then return end
notifications=notifications.new();if not clientCheckpoint() then return end
local NoticeLayout=loadClientDependency(script.Parent,"NoticeLayout");if not clientCheckpoint() then return end
local noticeView=loadClientDependency(script.Parent,"NoticeView");if not clientCheckpoint() then return end
noticeView=noticeView.new(gui,toast)
ownClient(function() noticeView:Destroy() end);if not clientCheckpoint() then return end

local function notify(t,urgent,key) notifications:Push(t,urgent,key) end
do
 local lastStatusUpdate
 local function travelNotice()
  local update=p:GetAttribute("TravelStatus")
  if update and update==lastStatusUpdate then return end
  lastStatusUpdate=update
  local result=type(update)=="string" and update:gsub("^%d+|","",1)
  local message=result or p:GetAttribute("TravelArrivalStatus")
  if message then
   local key=result and "travel" or "travelArrival"
   notifications:Remove(key=="travel" and "travelArrival" or "travel")
   notify(message,false,key)
  else
   notifications:Remove("travelArrival")
   notifications:Remove("travel")
  end
 end
 connectClient(p:GetAttributeChangedSignal("TravelStatus"),travelNotice)
 connectClient(p:GetAttributeChangedSignal("TravelArrivalStatus"),travelNotice)
 travelNotice()
end
do
 local function ambient(entry)
  return entry and not entry.urgent and (entry.discovery or entry.key=="welcome" or entry.key=="travelArrival")
 end
 function academy.deferArrivalNotice(shortLandscape,arenaActive)
  local sharedTitle=academy.compactMenu and modal.Visible
  local hall=academy.hideMap and shortLandscape and (modal.Visible or arenaActive)
  if not ((sharedTitle or hall) and not academy.menuNoticeRequested and ambient(notifications.active)) then return false end
  -- A deferred welcome must never hold up the result of an action in the menu.
  for _,entry in ipairs(notifications.pending) do
   if not ambient(entry) then return false end
  end
  return true
 end
end
local nextCast=0;local sequence=0;local captureSource=nil
local sustainedControl,sustainedRules
local voiceAccessInterrupted=false
do
 local readout=loadClientDependency(script.Parent,"DamageReadout");if not clientCheckpoint() then return end
 academy.damageReadout=readout.new(gui,frame,label,academy.surface,gold,muted)
 ownClient(function() academy.damageReadout.root:Destroy() end)
 connectClient(p.CharacterRemoving,function() academy.damageReadout:Clear() end)
 local function bind(remote)
  if academy.damageReadout.available or remote.Name~="DamageSummary" or not remote:IsA("RemoteEvent") then return end
  academy.damageReadout.available=true
  connectClient(remote.OnClientEvent,function(phase,dps,total)
   academy.damageReadout:Receive(phase,dps,total,os.clock())
  end)
 end
 connectClient(remotes.ChildAdded,bind)
 local remote=remotes:FindFirstChild("DamageSummary");if remote then bind(remote) end
end
local function cancelCapture()
 if sustainedControl then sustainedControl:Cancel();return end
 captureSource=nil;mic:Cancel();action:FireServer("CancelCast")
end
local function blocked()
 if academy.partyOpen then return true end
 local character=p.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 or humanoid.PlatformStand then return true end
 local now=workspace:GetServerTimeNow()
 return GuiService.MenuIsOpen or UIS:GetFocusedTextBox()~=nil or (conversationPanel and conversationPanel.Visible) or modal.Visible or (devPanel and devPanel.Visible) or now<(p:GetAttribute("ProtectionEnds") or 0) or now<(p:GetAttribute("DodgeEnds") or 0) or now<(p:GetAttribute("KnockdownEnds") or 0)
end
-- Nick's retry reuses the ordinary acceptance path. No guide is silently
-- replaced, and an old offer carries only the failed attempt's identity.
function academy.canRetryNick()
 local retry=data.nickRetry
 if not retry or Config.ResonanceLayout or data.activeQuest or academy.guideSelection or not windowFocused
  or not data.availableQuests or not data.availableQuests.nick or p:GetAttribute("TestFlight") or blocked() then return false end
 local progress=data.quests and data.quests.nick
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if not root or not progress or progress.claimed or progress.progress>=Config.GetQuest("nick").goal then return false end
 local center=Config.CompactCity and Config.CityLayout.Soccer.center or Vector3.new(647,4,547)
 return (root.Position-center).Magnitude<=90
end
function academy.nickRetryText(short)
 local retry=data.nickRetry
 if not retry then return "" end
 return (short and "RETRY" or retry.reason).."\n"..retry.score
end
function academy.retryNick(button)
 if not academy.canRetryNick() then return end
 if button and GuiService.SelectedObject==button then GuiService.SelectedObject=nil end
 action:FireServer("AcceptQuest",{id="nick",retryAttempt=data.nickRetry.attempt})
end
local function beamBlocked()
 if sustainedControl and sustainedControl.holdSelected then
  return p:GetAttribute("TestFlight")==true or blocked() or academy.holdRestriction()~=nil
 end
 return not mic.ready or data.voiceEligible~=true or p:GetAttribute("TestFlight")==true or blocked()
end
local function screenFeedbackAllowed()
 return not clientDestroyed and windowFocused and sustainedControl~=nil and (sustainedControl.armed or sustainedControl.holdSelected)
  and not data.settings.reducedShake and not platformReducedMotion and not beamBlocked()
end
local function beginCapture(source)
 if sustainedControl or captureSource or beamBlocked() or os.clock()<nextCast then return end
 if mic:Begin() then sequence+=1;captureSource=source;action:FireServer("BeginCast",sequence) end
end
function academy.trainingHeadAt(ray,distance)
 local picked
 for _,head in ipairs(game:GetService("CollectionService"):GetTagged("TrainingAimHead")) do
  local model=head.Parent
  if not model or model:GetAttribute("ResidentActive")==false then continue end
  local origin=head.CFrame:PointToObjectSpace(ray.Origin)
  local direction=head.CFrame:VectorToObjectSpace(ray.Direction)
  local half=head.Size/2
  local enter,leave=0,distance
  for _,axis in ipairs({"X","Y","Z"}) do
   local start,speed,extent=origin[axis],direction[axis],half[axis]
   if math.abs(speed)<.00001 then
    if math.abs(start)>extent then enter=math.huge;break end
   else
    local a,b=(-extent-start)/speed,(extent-start)/speed
    enter=math.max(enter,math.min(a,b));leave=math.min(leave,math.max(a,b))
    if enter>leave then break end
   end
  end
  if enter>.01 and enter<=leave and enter<distance then picked=model;distance=enter end
 end
 return picked,distance
end
local function usesCenterAim()
 local input=UIS.PreferredInput
 return input==Enum.PreferredInput.Touch or input==Enum.PreferredInput.Gamepad or academy.holdPointer==true
end
function academy.partyProtected(player)
 return (player:GetAttribute("PartySize") or 1)>1 or player:GetAttribute("PartyExitLock")==true
end
function academy.partyRayFilter(excluded)
 local pve=academy.partyProtected(p)
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=p and other.Character and (pve or academy.partyProtected(other)) then
   table.insert(excluded,other.Character)
  end
 end
end
function academy.duelRayFilter(excluded)
 local ring=p:GetAttribute("DuelRing")
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=p and other.Character and other:GetAttribute("DuelRing")~=ring then
   table.insert(excluded,other.Character)
  end
 end
end
local function aimRay(viewportPixel)
 local camera=workspace.CurrentCamera
 if not camera or camera.ViewportSize.X<2 or camera.ViewportSize.Y<2 then return nil end
 local location=viewportPixel or (usesCenterAim() and camera.ViewportSize/2 or UIS:GetMouseLocation())
 local ray=camera:ViewportPointToRay(location.X,location.Y)
 local excluded={p.Character}
 if academy.partyWorld then academy.partyRayFilter(excluded) end
 if academy.hallWorld then academy.duelRayFilter(excluded) end
 local params=RaycastParams.new();params.FilterDescendantsInstances=excluded;params.FilterType=Enum.RaycastFilterType.Exclude;params.RespectCanCollide=true
 local hit=workspace:Raycast(ray.Origin,ray.Direction*1000,params)
 local limit=hit and hit.Distance or 1000
 -- Heads are noncollidable. Sample only a head the original camera ray enters before cover.
 local trainer,distance=academy.trainingHeadAt(ray,limit)
 local boss,bossDepth=academy.bossIntersection(ray,trainer and distance or limit)
 if boss then return ray,nil,nil,ray.Origin+ray.Direction*bossDepth,boss end
 local point=trainer and (ray.Origin+ray.Direction*distance) or hit and hit.Position or (ray.Origin+ray.Direction*1000)
 return ray,hit,trainer,point
end
if remotes:GetAttribute("AutomaticVoice")==true then
 sustainedRules=loadClientDependency(RS.Shared,"SustainedAttack");if not clientCheckpoint() then return end
 local VoiceActivation=loadClientDependency(RS.Shared,"VoiceActivation");if not clientCheckpoint() then return end
 sustainedControl=loadClientDependency(script.Parent,"SustainedControls");if not clientCheckpoint() then return end
 sustainedControl=sustainedControl.new(VoiceActivation.new(),
  function(verb,arg) if verb=="SustainedStop" or not clientDestroyed then action:FireServer(verb,arg) end end,
  function()
   if not workspace.CurrentCamera then return nil end
   local _,_,_,point=aimRay()
   return point
  end,function() notifications:Remove("voice") end)
 ownClient(function() sustainedControl:Destroy() end);if not clientCheckpoint() then return end
 do
  -- The server owns this flag. Level, test-panel stats and duel scaling
  -- never grant access locally. Hold sends only the existing aim protocol.
  function academy.holdAvailable()
   return not Config.ResonanceLayout or sustainedControl.voiceMastery==true
  end
  function academy.holdRestriction()
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   if not root then return "Respawning" end
   if data.testBeamActive then return "Test active" end
   if p:GetAttribute("EchoBoardRiding") then return "Dismount" end
   if Config.ResonanceLayout then
    if not sustainedControl.voiceMastery then return "Mic required" end
    local duel=data.hallCard
    if p:GetAttribute("DuelRing") or duel and duel.active then
     local centre=p:GetAttribute("DuelCentre")
     if not centre or not duel or not duel.active or duel.phase~="live" then return "Wait for round" end
     local d=root.Position-centre
     if d.X*d.X+d.Z*d.Z>Config.ResonanceLayout.OuterGroove^2 then return "Return to ring" end
    end
    if not Config.InArena(root.Position) then return "Enter PvP floor" end
   end
   if sustainedControl.voiceMastery then return nil end
   if Config.InArena(root.Position) then return "Exit PvP" end
   if (p:GetAttribute("PartySize") or 1)>1 then return "Solo only" end
  end
  function academy.selectHold(selected)
   if selected and not academy.holdAvailable() then return end
   sustainedControl:SelectHold(selected)
   academy.holdPointer=false
   academy.beamController=nil
   p:SetAttribute("HoldPvESelected",selected)
   notifications:Remove("voice")
  end
  function academy.pressHold(source)
   local now=workspace:GetServerTimeNow()
   if not windowFocused or beamBlocked() or p:GetAttribute("SustainedActive")==true
    or now<(p:GetAttribute("SustainedReadyAt") or 0) or sustainedControl.attack then return end
   academy.holdPointer=source=="mouse"
   if not sustainedControl:PressHold(source,os.clock(),true) then academy.holdPointer=false end
  end
  local hadMasteryState=false
  local function refreshMastery()
   local flag=p:GetAttribute("VoiceMasteryReady")
   local ready=flag==true
   local before=sustainedControl.voiceMastery
   local known=hadMasteryState
   hadMasteryState=flag~=nil
   if before==ready then return end
   sustainedControl.voiceMastery=ready
   if not ready then notifications:Remove("voiceMastery") end
   if not ready and sustainedControl.holdSelected then
    sustainedControl:Cancel()
    if Config.ResonanceLayout then academy.selectHold(false) end
   elseif ready and academy.preferredHold==true then
    academy.selectHold(true)
   end
   if ready and known and before==false and not academy.masteryAnnounced then
    academy.masteryAnnounced=true
    -- The server flag covers both level 50 and early access. Its level
    -- attribute can arrive later, so don't guess which one caused it.
    notify("Hold to fire in PvP\nSettings → Input → Hold",false,"voiceMastery")
   end
   if academy.resizeCast then academy.resizeCast() end
   if modal.Visible and render and (selected=="Settings" or selected=="Quests") then
    renderedMenuKey=nil;render()
   end
  end
  refreshMastery()
  connectClient(p:GetAttributeChangedSignal("VoiceMasteryReady"),refreshMastery)
  ownClient(function() p:SetAttribute("HoldPvESelected",nil) end)
 end
end
local function voiceEligibilityHint(compact)
 if data.voiceEligible==true then
  local input=mic.input
  if input and input.Parent and input.Muted then
   return compact and "MIC MUTED\nUnmute in Roblox" or "Beams stay OFF. Unmute in Roblox, then turn Beams on.",true
  end
  if mic.checkPending and mic.checkStalled then
   return compact and "VOICE CHECK STUCK\nWait or rejoin"
    or "Beams stay OFF. Wait for the voice check. If it stays stuck, leave and rejoin.",false,false,true
  end
  if mic.eligible==false and mic.checkPending==false then
   return compact and "Retry in Settings"
    or "Beams stay OFF. Open Menu, then Settings, and choose Retry Voice Access.",false,true
  end
  return nil
 end
 if data.voiceStatus=="denied" then
  return compact and "VOICE REQUIRED\nRoblox settings" or "Beams stay OFF. Roblox did not grant voice access. Check Voice Chat in Roblox settings. Voice chat is unchanged."
 end
 if data.voiceStatus=="unavailable" then
  return compact and "VOICE DELAYED\nAuto-retrying" or "Beams OFF: Voice verification is delayed. The server retries when a check can run. Voice chat is unchanged."
 end
 return compact and "CHECKING VOICE\nBeams are OFF" or "Beams OFF: Checking Roblox voice access. Voice chat is unchanged."
end
-- Process every server transition, not only the last state visible next frame.
local function observeVoiceEligibility(nextData)
 if nextData.voiceEligible==true then return end
 if nextData.voiceStatus=="denied" or nextData.voiceStatus=="unavailable" then voiceAccessInterrupted=true end
 if sustainedControl then sustainedControl:SetArmed(false)
 elseif captureSource then cancelCapture() end
end
local function castVoiceTitle(academy,button,viewport,touch,gamepad,armed)
 local reactor=academy.VoiceReactor
 if not reactor or not button or not button.Visible or not button.Parent or not button.Parent.Visible
  or not reactor.CompactLandscape(viewport.X,viewport.Y,touch,gamepad) then return nil end
 local size,font=button.TextSize,button.Font
 local on,off="BEAMS ON · Speech can fire · OFF to talk","BEAMS: OFF · Voice chat unchanged"
 if academy.phoneActionDock then on,off="BEAMS ON · Talk can fire · Tap OFF","BEAMS OFF · Voice unchanged" end
 local fit=academy.castVoiceFit
 if not fit or fit.size~=size or fit.font~=font or fit.title~=on then
  local bounds=Vector2.new(1000,1000)
  local onBounds=TextService:GetTextSize(on,size,font,bounds)
  local offBounds=TextService:GetTextSize(off,size,font,bounds)
  fit={size=size,font=font,title=on,width=math.max(onBounds.X,offBounds.X)+16,
   height=math.max(onBounds.Y,offBounds.Y)*2+16}
  academy.castVoiceFit=fit
 end
 if button.AbsoluteSize.X>=fit.width and button.AbsoluteSize.Y>=fit.height then return armed and on or off end
end
local function toggleVoice(input)
 if not sustainedControl then return end
 if sustainedControl.holdSelected then
  if input and input.KeyCode==Enum.KeyCode.ButtonR1 then
   academy.pressHold(input.UserInputType)
  elseif not input then academy.pressHold("keyboard") end
  return
 end
 -- Pausing is always allowed; arming must be an available gameplay action.
 local hint,inputMuted,localVoiceRetry,localVoiceStalled
 if not sustainedControl.armed then hint,inputMuted,localVoiceRetry,localVoiceStalled=voiceEligibilityHint() end
 local inputName=input and input.UserInputType and input.UserInputType.Name
 if localVoiceRetry and (inputName=="Touch" or inputName=="MouseButton1" and UIS.TouchEnabled)
  and windowFocused and not modal.Visible and not GuiService.MenuIsOpen then
  academy.focusMicRetry=true
  toggleTab("Settings",true)
  return
 end
 if not sustainedControl.armed and (localVoiceRetry or not windowFocused or beamBlocked() or data.micReady~=true) then
  if inputMuted then academy.muteNoticePending=true end
  if localVoiceRetry then academy.retryNoticePending=true end
  if localVoiceStalled then academy.stalledNoticePending=true end
  local flightHint=not hint and p:GetAttribute("TestFlight")==true
  if flightHint then
   hint="Turn Fly off to use Beams."
  elseif not hint and mic.ready and (p:GetAttribute("ProtectionEnds") or 0)>workspace:GetServerTimeNow() then
   hint="Spawn protection blocked that toggle. Turn Beams on when the countdown is gone."
  elseif not hint and windowFocused and mic.missingInput then
   academy.missingNoticePending=true
   hint="Check your Roblox mic controls and selected microphone."
   if Config.CompactCity and not Config.ResonanceLayout then
    hint=hint..(academy.idleOffer=="mar" and " Choose Guide to meet Mar. Her quests need no mic."
     or " Visit residents for quests with Beams off.")
   end
   notify(hint,true,"micMissing");return
  elseif not hint and windowFocused and data.micReady~=true and not beamBlocked() then
   hint="Beams stay OFF. Wait for the mic to connect, then turn Beams on."
  end
  notify(hint or "Beams stay OFF. Wait for live microphone input and gameplay to be ready, then turn them on.",true,inputMuted and "micMuted" or localVoiceStalled and "micStalled" or localVoiceRetry and "micRetry" or flightHint and "testFlight" or "voice");return
 end
 sustainedControl:SetArmed(not sustainedControl.armed)
 local inputType=input and input.UserInputType
 academy.beamController=sustainedControl.armed and inputType and inputType.Name:match("^Gamepad%d+$") and inputType or nil
 local inline=academy.castButton and gui.Enabled and not GuiService.MenuIsOpen and not modal.Visible
  and not (conversationPanel and conversationPanel.Visible)
  and castVoiceTitle(academy,academy.castButton,gui.AbsoluteSize,UIS.TouchEnabled,
   UIS.PreferredInput==Enum.PreferredInput.Gamepad,sustainedControl.armed)
 if not inline then
  notify(sustainedControl.armed and "Speech can fire.\nOFF to talk."
   or "Beams OFF. Talk freely without attacking. Voice chat is unchanged.",false,"voice")
 end
end
local function screamToggleLabel(armed,touch,status,gamepad,narrow,inlineTitle)
 local prompt=gamepad and "[RB/R1]" or touch and "Tap" or "[E]"
 local title=inlineTitle or (armed and "BEAMS: ON" or "BEAMS: OFF")
 if gamepad and narrow then return title.."\n"..(status or "RB/R1") end
 if gamepad and status then title..=" "..prompt end
 return title.."\n"..(status or prompt..(armed and " to turn off" or " to turn on"))
end
local function releaseCapture(source)
 if captureSource~=source then return end
 captureSource=nil
 if beamBlocked() then cancelCapture();return end
 local power,reason=mic:Release();if power<.08 then action:FireServer("CancelCast");notify(reason or "Use your voice while holding attack.",true,"capture");return end
 local _,_,_,point=aimRay()
 if not point then action:FireServer("CancelCast");return end
 action:FireServer("Cast",{sequence=sequence,power=power,aim=point})
 nextCast=os.clock()+4
end
local function dodge()
 -- The legacy hold input cancels on this gesture. Automatic beams wait for the server.
 if not sustainedControl then cancelCapture() end
 if not blocked() then action:FireServer("Dodge") end
end
local controls=frame(gui,"Actions",UDim2.fromOffset(260,88),UDim2.new(1,-274,1,-102));controls.BackgroundTransparency=1
function academy.releaseActionFocus(input,control)
 local inputType=input and input.UserInputType
 if inputType and inputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control then
  GuiService.SelectedObject=nil
 end
end
local castButton=button(controls,"Cast","BEAM  [E]",UDim2.fromOffset(260,44),UDim2.fromOffset(0,0),function(input)
 if sustainedControl then academy.releaseActionFocus(input,controls.Cast) end
 if sustainedControl and sustainedControl.holdSelected then return end
 toggleVoice(input)
end,gold);castButton.TextColor3=dark
academy.castButton=castButton
castButton.TextWrapped=true;castButton.Selectable=true
academy.surface(castButton,gold)
do
 local mark=academy.mark(castButton,"voice",UDim2.fromOffset(15,12),20,muted)
 academy.castVoiceMark=mark
 mark.Visible=sustainedControl~=nil
 if sustainedControl then
  castButton.TextColor3=Color3.fromRGB(248,251,255)
  local edge=castButton.AcademyEdge;edge.Transparency=.16;edge.Thickness=1.5
  local glyphs=mark:GetChildren()
  local faces={
   off={Color3.fromRGB(28,61,117),Color3.fromRGB(109,208,255)},
   armed={Color3.fromRGB(115,69,17),Color3.fromRGB(255,213,91)},
   firing={Color3.fromRGB(8,94,89),Color3.fromRGB(95,255,182)},
   cooldown={Color3.fromRGB(63,47,106),Color3.fromRGB(204,173,255)},
  }
  local current
  function academy.setBeamFace(armed,firing,cooldown)
   local mode=not armed and "off" or firing and "firing" or cooldown and "cooldown" or "armed"
   if mode==current then return end
   current=mode
   local face,accent=table.unpack(faces[mode])
   castButton.BackgroundColor3=face;edge.Color=accent
   for _,bar in ipairs(glyphs) do bar.BackgroundColor3=accent end
  end
  academy.setBeamFace(false,false,false)
 end
end
academy.pulseFrame=ShopUI.PulseFrame(castButton,frame)
local voiceTimeTrack=frame(castButton,"VoiceTimeTrack",UDim2.new(1,-60,0,3),UDim2.new(0,48,1,-6),dark)
voiceTimeTrack.Active=false;voiceTimeTrack.Interactable=false;voiceTimeTrack.Selectable=false
local voiceTimeFill=frame(voiceTimeTrack,"RemainingOrRecovery",UDim2.fromScale(0,1),UDim2.new(),muted)
voiceTimeFill.Active=false;voiceTimeFill.Interactable=false;voiceTimeFill.Selectable=false
voiceTimeTrack.Visible=false
castButton.InputBegan:Connect(function(input)
 if sustainedControl and sustainedControl.holdSelected then
  if input.UserInputType==Enum.UserInputType.MouseButton1 then academy.pressHold("mouse")
  elseif input.UserInputType==Enum.UserInputType.Touch
   or (input.KeyCode==Enum.KeyCode.ButtonA and GuiService.SelectedObject==castButton) then academy.pressHold(input) end
  return
 end
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then beginCapture(input) end
end)

academy.VoiceReactor=loadClientDependency(script.Parent,"VoiceReactor");if not clientCheckpoint() then return end
academy.reactor=academy.VoiceReactor.new(gui)
do
 local SoccerGuide=loadClientDependency(script.Parent,"SoccerGuide");if not clientCheckpoint() then return end
 academy.soccerGuide=SoccerGuide.new(p,academy.reactor.track,Config)
 ownClient(function() academy.soccerGuide:Destroy() end);if not clientCheckpoint() then return end
end
local meter=academy.reactor.root
local meterText=academy.reactor.text
local meterFill=academy.reactor.fill
if sustainedControl then
 local threshold=frame(academy.reactor.track,"VoiceStartThreshold",UDim2.fromOffset(2,7),UDim2.fromScale(sustainedControl.gate.OnPower,.5),white)
 threshold.AnchorPoint=Vector2.new(.5,.5);threshold.ZIndex=meterFill.ZIndex+1
 threshold.Visible=false;academy.voiceThreshold=threshold
end
local aimGui=Instance.new("ScreenGui");aimGui.Name="ScreamAim";aimGui.ResetOnSpawn=false;aimGui.ScreenInsets=Enum.ScreenInsets.None;aimGui.Parent=p.PlayerGui
ownClient(function() aimGui:Destroy() end);if not clientCheckpoint() then return end
local reticle=label(aimGui,"+",UDim2.fromOffset(24,24),UDim2.new(.5,-12,.5,-12),22,white);reticle.Name="Crosshair";reticle.TextXAlignment=Enum.TextXAlignment.Center;reticle.Visible=false
reticle.TextStrokeColor3=dark;reticle.TextStrokeTransparency=0
do
 local Aim=loadClientDependency(script.Parent,"AimFeedback");if not clientCheckpoint() then return end
 academy.aimFeedback=Aim.new(reticle)
 ownClient(function() academy.aimFeedback:Destroy() end);if not clientCheckpoint() then return end
 local Reward=loadClientDependency(script.Parent,"BossRewardFeedback");if not clientCheckpoint() then return end
 academy.bossReward=Reward.new(coins,xpText,gameplayAudio)
 ownClient(function() academy.bossReward:Destroy() end);if not clientCheckpoint() then return end
 local Accents=loadClientDependency(script.Parent,"BeamAccents");if not clientCheckpoint() then return end
 attackAudio.accents=Accents.new(attackAudio,gameplayAudio)
 ownClient(function() attackAudio.accents:Destroy() end);if not clientCheckpoint() then return end
 local Finisher=loadClientDependency(script.Parent,"BeamFinisher");if not clientCheckpoint() then return end
 academy.finisher=Finisher.new()
 ownClient(function() academy.finisher:Destroy() end);if not clientCheckpoint() then return end
 local Contact=loadClientDependency(script.Parent,"CombatAccents");if not clientCheckpoint() then return end
 academy.contactFx=Contact.new()
 ownClient(function() academy.contactFx:Destroy() end);if not clientCheckpoint() then return end
 local Menu=loadClientDependency(script.Parent,"MenuFeedback");if not clientCheckpoint() then return end
 buttonFeedback.menu=Menu.new(gameplayAudio,mic,GuiService)
 if FestivalButtons.Responses then
  buttonFeedback.responses=FestivalButtons.Responses(gui,buttonFeedback,modal,title,coins,castButton,stats,noticeView)
 end
 ownClient(function() buttonFeedback.menu:Destroy() end);if not clientCheckpoint() then return end
 local Haptics=loadClientDependency(script.Parent,"HapticFeedback");if not clientCheckpoint() then return end
 academy.haptics=Haptics.new()
 ownClient(function() academy.haptics:Destroy() end);if not clientCheckpoint() then return end
 connectClient(p.CharacterRemoving,function() if academy.haptics then academy.haptics:Stop() end end)
do
 local FestivalMenu=loadClientDependency(script.Parent,"FestivalMenu");if not clientCheckpoint() then return end
 academy.deck=FestivalMenu.new(modal,button,toggleTab,Config.ResonanceLayout~=nil)
 function academy.arcadeBack()
  if not academy.arcadeOpen or not modal.Visible then return end
  if not academy.arcade:Back() then toggleTab("Home",true) end
 end
 function academy.recordBack()
  local previous=academy.recordReturn
  if previous and previous.page=="Home" then
   academy.returnTile={button=academy.recordsButton,scroll=previous.scroll}
  elseif previous then
   academy.recordRestore=previous
  end
  toggleTab(previous and previous.page or "Home",true)
 end
 academy.homeButton=button(modal,"BackstageHome","‹",UDim2.fromOffset(44,44),UDim2.fromOffset(8,10),function()
  if not modal.Visible then return end
  if selected=="Arcade" then academy.arcadeBack()
  elseif selected=="Records" then academy.recordBack()
  elseif selected~="Home" then toggleTab("Home",true) end
 end,Color3.fromRGB(29,69,104))
 academy.homeButton.TextSize=30
 academy.homeButton.Visible=false
 academy.scrollHint=label(modal,"SCROLL ↓",UDim2.fromOffset(86,44),UDim2.new(1,-151,0,2),12,Color3.fromRGB(128,235,234))
 academy.scrollHint.Name="ScrollHint"
 academy.scrollHint.TextXAlignment=Enum.TextXAlignment.Right
 academy.scrollHint.Visible=false
 -- Keep Records in the fixed header. The Home progress panel is hidden
 -- in landscape and the starter-gear shortcut can skip Home entirely.
 local records=button(modal,"OpenRecords","RECORDS",UDim2.fromOffset(110,44),UDim2.new(1,-174,0,7),function()
  if not modal.Visible or GuiService.MenuIsOpen or academy.partyOpen then return end
  if selected~="Home" and selected~="Style" and selected~="Screams" then return end
  local origin=selected=="Home" and academy.deck.root or content
  academy.recordReturn={page=selected,scroll=origin.CanvasPosition}
  toggleTab("Records",true)
 end,Color3.fromRGB(26,78,100))
 records.Visible=false;records.TextColor3=Color3.fromRGB(149,248,225)
 academy.recordsButton=records
 local arcade=button(modal,"OpenArcade","ARCADE",UDim2.fromOffset(110,44),UDim2.new(1,-292,0,7),function()
  if not modal.Visible or GuiService.MenuIsOpen or academy.partyOpen or selected~="Home" or not academy.arcade then return end
  academy.returnTile={button=academy.arcadeButton,scroll=academy.deck.root.CanvasPosition}
  toggleTab("Arcade",true)
 end,Color3.fromRGB(255,205,91))
 arcade.Visible=false;arcade.TextColor3=Color3.fromRGB(15,30,56)
 academy.arcadeButton=arcade
 arcade.NextSelectionRight=records
 arcade.NextSelectionDown=academy.deck.first
 academy.deck.first.NextSelectionUp=arcade
 if academy.deck.cards[2] then academy.deck.cards[2].button.NextSelectionUp=records end
 function academy.layoutRecordsHeader()
  local home=selected=="Home"
  local show=home or selected=="Style" or selected=="Screams"
  academy.recordEntry=show
  records.Visible=show
  arcade.Visible=home
  academy.homeButton.NextSelectionRight=show and records or nil
  local width=academy.menuWidth
  if not width then return end
  local compact=academy.compactMenu
  local room=compact and (width>=470 and 158 or 84) or 64
  local inset=(home or selected=="Rewards") and 22 or 60
  local w=width>=620 and 140 or width>=470 and 110 or math.clamp(math.floor(width*.25),76,94)
  -- Keep both actions on one line even when no optional title fits.
  academy.homeTitleHidden=home and width-room-2*w-36<100
  if academy.homeTitleHidden then w=math.max(44,math.floor((width-room-20)/2)) end
  local reserved=home and 2*w+14 or show and w+6 or 0
  academy.menuWave.Visible=not show and width>=620 and not compact
  title.Size=academy.homeTitleHidden and UDim2.fromOffset(0,36) or UDim2.new(1,-inset-room-reserved,0,36)
  academy.shortRecordsTitle=show and width-inset-room-reserved<245
  if home then
   -- Home's data key deliberately omits viewport size. Refit on rotation too.
   title.Text=Config.ResonanceLayout and (academy.shortRecordsTitle and "HALL" or "RESONANCE HALL")
    or (academy.shortRecordsTitle and "NEXUS" or "NEXUS CITY")
   if academy.homeTitleHidden then title.Text="" end
   arcade.Size=UDim2.fromOffset(w,44)
   arcade.TextSize=w<92 and 12 or 14
   local art=academy.tabIcons.Arcade
   academy.layoutTab(arcade,art.icon,art.padding,w)
   arcade.Position=UDim2.new(1,-room-2*w-8,0,compact and 2 or 7)
  end
  if not show then return end
  records.Size=UDim2.fromOffset(w,44)
  records.TextSize=w<92 and 12 or 14
  local decoration=academy.tabIcons.Records
  academy.layoutTab(records,decoration.icon,decoration.padding,w)
  records.Position=UDim2.new(1,-room-w,0,compact and 2 or 7)
  records.NextSelectionDown=home and (academy.deck.cards[2] or academy.deck.cards[1]).button or not compact and tabs[selected] or nil
  records.NextSelectionLeft=home and arcade or academy.homeButton
  records.NextSelectionRight=modal.Close
 end
end
do
 local icon,padding=academy.tabIcon(academy.recordsButton,"Records")
 academy.tabIcons.Records={icon=icon,padding=padding}
 local art,inset=academy.tabIcon(academy.arcadeButton,"Arcade")
 academy.tabIcons.Arcade={icon=art,padding=inset}
end
 academy.folded=false
 academy.fold=HudFold.new(hud,button,function(input)
  if not hud.Visible or modal.Visible or academy.partyOpen or GuiService.MenuIsOpen then return end
  if input then academy.releaseActionFocus(input,academy.fold.button) end
  academy.folded=not academy.folded
 end);if not clientCheckpoint() then return end
 local Slots=loadClientDependency(script.Parent,"QuickSlots");if not clientCheckpoint() then return end
 academy.quickSlots=Slots.new(gui,aimGui,p,Config.Gear,Config.ResonanceLayout,GuiService,action,function(fromGear)
  if clientDestroyed or not gui.Enabled or not windowFocused or GuiService.MenuIsOpen or UIS:GetFocusedTextBox()
   or academy.partyOpen or p:GetAttribute("TestFlight") or devPanel and devPanel.Visible then return false end
  if fromGear then return modal.Visible and selected=="Style" end
  return not blocked()
 end,button,label,academy.surface,gold)
 ownClient(function() academy.quickSlots:Destroy() end);if not clientCheckpoint() then return end
 local Preview=loadClientDependency(script.Parent,"GearPreview");if not clientCheckpoint() then return end
 academy.gearPreview=Preview.new(Config.VoiceCombat,sustainedRules)
 ownClient(function() academy.gearPreview:Destroy() end);if not clientCheckpoint() then return end
 connectClient(p.CharacterRemoving,function()
  academy.aimFeedback:Reset()
  academy.finisher:Clear()
  attackAudio.accents:Clear(true)
 end)
end
local hitFeedback=loadClientDependency(script.Parent,"HitFeedback");if not clientCheckpoint() then return end
hitFeedback=hitFeedback.new();if not clientCheckpoint() then return end
do
 local numbers=loadClientDependency(script.Parent,"DamageNumbers");if not clientCheckpoint() then return end
 academy.numbers=numbers.new(beamFeedbackGui);if not clientCheckpoint() then return end
 connectClient(p.CharacterRemoving,function() academy.numbers:Clear() end)
 connectClient(UIS.WindowFocusReleased,function() academy.numbers:Clear() end)
end
local hitText=label(aimGui,"",UDim2.fromOffset(0,26),UDim2.new(.5,0,.5,-82),16,gold)
hitText.Name="ConfirmedDamage";hitText.AnchorPoint=Vector2.new(.5,0);hitText.AutomaticSize=Enum.AutomaticSize.X
hitText.TextXAlignment=Enum.TextXAlignment.Center;hitText.TextWrapped=false;hitText.Font=Enum.Font.GothamBold
hitText.BackgroundColor3=dark;hitText.BackgroundTransparency=.08;hitText.BorderSizePixel=0
hitText.Visible=false;hitText.Active=false;hitText.Selectable=false;hitText.Interactable=false
do
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,7);corner.Parent=hitText
 local padding=Instance.new("UIPadding");padding.PaddingLeft=UDim.new(0,10);padding.PaddingRight=padding.PaddingLeft;padding.Parent=hitText
end
local aimInfo=label(gui,"",UDim2.fromOffset(310,40),UDim2.new(.5,-155,.5,-56),14,gold);aimInfo.TextXAlignment=Enum.TextXAlignment.Center
aimInfo.Name="TargetReadout";aimInfo.Active=false;aimInfo.Selectable=false;aimInfo.Interactable=false
aimInfo.Font=Enum.Font.GothamBold;aimInfo.BackgroundColor3=dark;aimInfo.BackgroundTransparency=1
aimInfo.TextStrokeColor3=dark;aimInfo.TextStrokeTransparency=.12
do
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=aimInfo
 local stroke=Instance.new("UIStroke");stroke.Name="AimEdge";stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=gold;stroke.Transparency=1;stroke.Thickness=1;stroke.Parent=aimInfo
 local fit=Instance.new("UITextSizeConstraint");fit.Name="CompactBossTextSize";fit.MaxTextSize=14;fit.Parent=aimInfo
end
function academy.shortAimInset(viewport,touch,topDamageLane)
 local inset=not Config.ObjectDestruction and topDamageLane and touch and viewport.X>=448 and viewport.X<540 and viewport.X>viewport.Y
  and GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
 if inset and inset.Width>=260 and inset.Height>=58 then return inset end
 return nil
end
function academy.compactBossReadout(viewport,touch)
 return touch==true and viewport.X<900 and viewport.X>viewport.Y
end
function academy.phoneBossTopbarRight(area)
 -- CoreGui's health strip can overlay TopbarSafeInsets while it animates.
 return math.min(area.Max.X,aimGui.AbsolutePosition.X+aimGui.AbsoluteSize.X-148)
end
function academy.shortBossTopbarWidth(area)
 if academy.gamepad or not area or area.Height>72 then return nil end
 return math.min(310,academy.phoneBossTopbarRight(area)-area.Min.X-8)
end
function academy.tabletPvpTopbar()
 local area=GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
 local origin,size=aimGui.AbsolutePosition,aimGui.AbsoluteSize
 if area and area.Width>=318 and area.Height>=48
  and area.Min.X>=origin.X and area.Max.X<=origin.X+size.X
  and area.Min.Y>=origin.Y and area.Max.Y<=origin.Y+size.Y
  and (area.Height<=58 or area.Min.Y<=origin.Y+58) then return area end
end
function academy.shortTabletStatusRail(viewport,touch)
 local area=Config.ResonanceLayout and touch and viewport.X>=900 and viewport.X>viewport.Y and viewport.Y<540
  and aimGui.AbsoluteSize.Y>=300 and academy.tabletPvpTopbar()
 return area and area.Height>=88 or false
end
function academy.layoutDamageBadge(viewport,touch,topDamageLane)
 local shortArea=academy.desktopBossAimInset or academy.shortAimInset(viewport,touch,topDamageLane)
 local topbar=not shortArea and touch and viewport.X<540 and viewport.X>viewport.Y
  and GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
 local useTopbar=topbar and topbar.Width>=148 and topbar.Height>=34
 local tablet=not shortArea and not useTopbar and not topDamageLane and academy.pvpDamageOnTablet
  and touch and viewport.X>=900 and viewport.X>viewport.Y and academy.tabletPvpTopbar()
 -- Reserve the centered 310px opponent card plus an 8px gap and edge padding.
 local damageSpace=tablet and tablet.Width*.5-155-16 or 0
 -- Without the Roblox topbar the inset can be the whole screen. Stack
 -- below the opponent card in the upper center, away from side launchers.
 local tabletStacked=tablet and tablet.Height>=88
 local tabletWidth=(tabletStacked or damageSpace>=232) and 232 or damageSpace>=188 and 188 or nil
 local lane=shortArea and "short" or useTopbar and "inset" or tabletStacked and "tabletStack"
  or tabletWidth and "tablet" or topDamageLane and "top" or "center"
 local area=shortArea or (useTopbar and topbar or tabletWidth and tablet or nil)
 local origin=area and aimGui.AbsolutePosition
 if lane~=academy.damageLane or area~=academy.damageInset or origin~=academy.damageOrigin then
  academy.damageLane,academy.damageInset,academy.damageOrigin=lane,area,origin
  hitText.Size=UDim2.fromOffset(0,shortArea and 18 or 26)
  if shortArea then
   hitText.Position=UDim2.fromOffset((shortArea.Min.X+shortArea.Max.X)*.5-origin.X,shortArea.Min.Y+36-origin.Y)
   hitText.TextSize=14
  elseif useTopbar then
   -- GetInsetArea and AbsolutePosition share Roblox's inset-relative coordinates.
   hitText.Position=UDim2.fromOffset((topbar.Min.X+topbar.Max.X)*.5-origin.X,(topbar.Min.Y+topbar.Max.Y-26)*.5-origin.Y)
   -- Allow for wide five-digit totals, the DODGED suffix, and padding.
   hitText.TextSize=topbar.Width>=218 and 16 or topbar.Width>=188 and 14 or 12
  elseif tabletStacked then
   hitText.Position=UDim2.fromOffset((tablet.Min.X+tablet.Max.X)*.5-origin.X,tablet.Min.Y+58-origin.Y)
   hitText.TextSize=16
  elseif tabletWidth then
   hitText.Position=UDim2.fromOffset(tablet.Max.X-8-tabletWidth*.5-origin.X,tablet.Min.Y+(math.min(58,tablet.Height)-26)*.5-origin.Y)
   hitText.TextSize=tabletWidth>=232 and 16 or 14
  else
   hitText.Position=topDamageLane and UDim2.new(.5,0,0,10) or UDim2.new(.5,0,.5,-82)
   hitText.TextSize=16
  end
 end
 return useTopbar and topbar.Width<174 and "DMG" or "DAMAGE"
end
function academy.setDesktopBossAimInset(inset,viewport,touch,topDamageLane)
 if academy.desktopBossAimInset==inset then return end
 academy.desktopBossAimInset=inset
 if hitText.Visible then academy.layoutDamageBadge(viewport,touch,topDamageLane) end
end
function academy.bossCardHitsProfile(viewport,x,y,width,height)
 local p,s=hud.Position,hud.Size
 local left=viewport.X*p.X.Scale+p.X.Offset
 local top=viewport.Y*p.Y.Scale+p.Y.Offset
 return x<left+s.X.Offset and x+width>left and y<top+s.Y.Offset and y+height>top
end
function academy.layoutAimCard(viewport,touch,topDamageLane,bossCard,trainerCard,pvpCard)
 academy.actionAimDirty=false
 academy.bossAimOnRail=false
 local left,top=viewport.X*.5-155,viewport.Y*.5-56
 local desktopInset
 if bossCard and not touch and viewport.X<820 and academy.bossCardHitsProfile(viewport,left,top,310,40) then
  local inset=GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
  local origin,size=aimGui.AbsolutePosition,aimGui.AbsoluteSize
  if inset and inset.Width>=318 and inset.Height>=58
   and inset.Min.X+4>=origin.X and inset.Min.Y+4>=origin.Y
   and inset.Max.X-4<=origin.X+size.X and inset.Min.Y+54<=origin.Y+size.Y then
   desktopInset=inset
  end
 end
 academy.setDesktopBossAimInset(desktopInset,viewport,touch,topDamageLane)
 local scaleBoss=bossCard==true and academy.compactBossReadout(viewport,touch)
 local shortArea=academy.shortAimInset(viewport,touch,topDamageLane)
 local shortBossWidth=scaleBoss and academy.shortBossTopbarWidth(shortArea)
 local scaleText=scaleBoss and not shortBossWidth
 if aimInfo.TextScaled~=scaleText then aimInfo.TextScaled=scaleText end
 if aimInfo.TextWrapped~=(not shortBossWidth) then aimInfo.TextWrapped=not shortBossWidth end
 local trainerRail=trainerCard and academy.trainerAimRail
 if trainerRail then
  if aimInfo.Parent~=gui then aimInfo.Parent=gui end
  aimInfo.Size=UDim2.fromOffset(trainerRail.width,trainerRail.height)
  aimInfo.TextSize=14
  aimInfo.Position=UDim2.fromOffset(trainerRail.x,trainerRail.y)
  return
 end
 shortArea=desktopInset or shortArea
 if shortArea then
  local origin=aimGui.AbsolutePosition
  local width=shortBossWidth or math.min(310,shortArea.Width-8)
  aimInfo.Size=UDim2.fromOffset(width,30)
  aimInfo.TextSize=if not shortBossWidth or width>=172 then 12 elseif width>=125 then 11 else 10
  if aimInfo.Parent~=aimGui then aimInfo.Parent=aimGui end
  local left=shortBossWidth and shortArea.Min.X+4 or (shortArea.Min.X+shortArea.Max.X-width)*.5
  aimInfo.Position=UDim2.fromOffset(left-origin.X,shortArea.Min.Y+4-origin.Y)
  return
 end
 local cardHeight=40
 aimInfo.TextSize=14
 local phoneBoss=scaleBoss and not academy.gamepad
 local tabletPvp=pvpCard and viewport.X>=900
 local area=not topDamageLane and touch and viewport.X>=540 and (viewport.X<900 or tabletPvp) and viewport.X>viewport.Y
  and (if tabletPvp then academy.tabletPvpTopbar() else GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets))
 local minInsetWidth=phoneBoss and 208 or 318
 if area and area.Width>=minInsetWidth and area.Height>=48 then
  local origin=aimGui.AbsolutePosition
  local fullHeight=phoneBoss and area.Height>72
  local right=area.Max.X
  if phoneBoss and not fullHeight then right=academy.phoneBossTopbarRight(area) end
  local width=phoneBoss and math.min(310,right-area.Min.X-8) or 310
  if width>=200 and (not fullHeight or area.Min.Y<=origin.Y+58) then
   if aimInfo.Parent~=aimGui then aimInfo.Parent=aimGui end
   local stripHeight=(tabletPvp or phoneBoss) and math.min(58,area.Height) or area.Height
   aimInfo.Size=UDim2.fromOffset(width,cardHeight)
   aimInfo.Position=UDim2.fromOffset((area.Min.X+right-width)*.5-origin.X,area.Min.Y+stripHeight*.5-20-origin.Y)
   return
  end
 end
 aimInfo.Size=UDim2.fromOffset(310,cardHeight)
 if aimInfo.Parent~=gui then aimInfo.Parent=gui end
 -- At 640px, a notice below the status badges ends at y476 and the card starts at y484.
 if bossCard and not touch and viewport.X>=1000 and viewport.Y>=640 then
  local anchor=hud.Position
  aimInfo.Position=UDim2.new(anchor.X.Scale,anchor.X.Offset,anchor.Y.Scale,anchor.Y.Offset-cardHeight-8)
  academy.bossAimOnRail=true
  return
 end
 local actions=touch and academy.shiftedActions
 -- The crosshair uses the entire display. In portrait the safe HUD can
 -- start well below it, so centering both independently covers the target.
 if touch and viewport.Y>viewport.X and aimGui.AbsoluteSize.Y>0 then
  local origin=gui.AbsolutePosition.Y
  local cross=aimGui.AbsolutePosition.Y+aimGui.AbsoluteSize.Y*.5-origin
  local below=math.max(cross+24,tracked.Visible and tracked.AbsolutePosition.Y-origin+tracked.AbsoluteSize.Y+4 or 0)
  local limit=controls.Visible and controls.AbsolutePosition.Y-origin or viewport.Y
  if below+30+4<=limit then
   if below+cardHeight+4>limit then
    aimInfo.Size=UDim2.fromOffset(310,30);aimInfo.TextSize=12
   end
   aimInfo.Position=UDim2.new(.5,-155,0,below)
   return
  end
 end
 if actions and left+310>actions.x and left<actions.x+actions.width and top+40>actions.y and top<actions.y+actions.height then
  local above=actions.y-48
  -- Short tablets still need the status badges and an unobstructed Cast target.
  if above<74 and not Config.ObjectDestruction then
   aimInfo.Size=UDim2.fromOffset(310,30);aimInfo.TextSize=12
   above=actions.y-34
  end
  aimInfo.Position=UDim2.new(.5,-155,0,above)
 else
  aimInfo.Position=UDim2.new(.5,-155,.5,-56)
 end
end
function academy.trainerAimClear()
 local notice=academy.trainerAimNotice
 if not notice then return true end
 local parent=aimInfo.Parent
 if not parent then return false end
 local position,size=aimInfo.Position,aimInfo.Size
 local origin=parent.AbsolutePosition-gui.AbsolutePosition
 local width,height=parent.AbsoluteSize.X,parent.AbsoluteSize.Y
 local x=origin.X+width*position.X.Scale+position.X.Offset
 local y=origin.Y+height*position.Y.Scale+position.Y.Offset
 local right=x+width*size.X.Scale+size.X.Offset
 local bottom=y+height*size.Y.Scale+size.Y.Offset
 return right<=notice.x or notice.x+notice.width<=x or bottom<=notice.y or notice.y+notice.height<=y
end
function academy.updateAimedBossPlate(core,viewport,touch)
 local board=core and academy.compactBossReadout(viewport,touch) and core:FindFirstChild("BossNameplate")
 local previous=academy.hiddenBossPlate
 if board==previous then return end
 if previous then previous.Enabled=true end
 academy.hiddenBossPlate=nil
 if board and board:IsA("BillboardGui") and board.Enabled then
  board.Enabled=false;academy.hiddenBossPlate=board
 end
end
ownClient(function() academy.updateAimedBossPlate() end)
local reportedReady=nil;local readyReportAt=0
local dodgeButton=button(controls,"Dodge","DODGE  [Q]",UDim2.fromOffset(108,32),UDim2.fromOffset(0,52),function(input)
 academy.releaseActionFocus(input,controls.Dodge)
 dodge()
end);academy.surface(dodgeButton)
dodgeButton.BackgroundColor3=Color3.fromRGB(27,49,91)
local sprinting=false
local nextSprintSend=0
local function setSprint(requested,source)
 local character=p.Character;local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if requested and (not windowFocused or GuiService.MenuIsOpen or UIS:GetFocusedTextBox()~=nil
  or academy.partyOpen or modal.Visible or (devPanel and devPanel.Visible) or (conversationPanel and conversationPanel.Visible)
  or not humanoid or humanoid.Health<=0 or humanoid.PlatformStand or humanoid.Sit or humanoid.SeatPart
  or workspace:GetServerTimeNow()<(p:GetAttribute("KnockdownEnds") or 0)) then requested=false end
 if not requested then academy.sprintSource=nil
 elseif not sprinting then academy.sprintSource=source end
 -- Reconcile a held request after a transient quota rejection; never retry OFF.
 local now=os.clock()
 if sprinting==requested and (not requested or now<nextSprintSend) then return end
 sprinting=requested;nextSprintSend=now+.5;action:FireServer("Sprint",requested)
end
local function previewAttackOrigin(root)
 local character=p.Character;local head=character and character:FindFirstChild("Head")
 if head and head:IsA("BasePart") and (head.Position-root.Position).Magnitude<5 then return head.Position end
 return root.Position+Vector3.new(0,1,0)
end
local function beamTargetRange(root,targetRoot,aimPoint,stats,pvp)
 local origin=previewAttackOrigin(root)
 local aim=aimPoint-origin
 local direction=aim.Magnitude>=.01 and aim.Unit
 local delta=targetRoot.Position-origin
 local projection=direction and delta:Dot(direction) or math.huge
 local rootDistance=pvp and (targetRoot.Position-root.Position).Magnitude or 0
 local far=projection<0 or projection>stats.maxRange or rootDistance>stats.maxRange+2
 local currentFar=projection>stats.range or rootDistance>stats.range+2
 return far,currentFar,origin
end
function academy.previewObstruction(origin,direction,length,targetModel)
 -- Match the server's beam-shortening ray. Actor sightlines are separate.
 local excluded=game:GetService("CollectionService"):GetTagged("CityResident")
 table.insert(excluded,targetModel)
 for _,player in ipairs(Players:GetPlayers()) do
  if player.Character then table.insert(excluded,player.Character) end
 end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=excluded;params.RespectCanCollide=true
 return workspace:Raycast(origin,direction*length,params)
end
local function targetLineBlocked(origin,delta,targetModel)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local excluded={p.Character,targetModel}
 if academy.partyWorld then academy.partyRayFilter(excluded) end
 if academy.hallWorld then academy.duelRayFilter(excluded) end
 params.FilterDescendantsInstances=excluded;params.RespectCanCollide=true
 return workspace:Raycast(origin,delta,params)~=nil
end
local function targetCovered(origin,targetRoot,targetModel,aimPoint,stats)
 local delta=targetRoot.Position-origin
 if targetLineBlocked(origin,delta,targetModel) then return true end
 local aim=aimPoint-origin
 if aim.Magnitude<.01 then return false end
 local direction=aim.Unit
 local projection=delta:Dot(direction)
 if projection<=0 then return false end
 -- A wall just beyond the target can shorten the shaft into a narrower tip.
 local obstruction=academy.previewObstruction(origin,direction,stats and stats.range or projection,targetModel)
 if obstruction and obstruction.Distance<projection then return true end
 if not stats then return false end
 local length=obstruction and obstruction.Distance or stats.range
 local landed,offset=Config.VoiceCombat.InBeam(origin,direction,targetRoot.Position,length,stats.width,1,1.5)
 if not landed then return false,true end
 if offset~=0 and targetLineBlocked(origin,delta+Vector3.new(0,offset,0),targetModel) then return true end
 return false,false
end
function academy.attackMovementStatus(movement)
 return movement=="KNOCKDOWN" and "RECOVERING FROM KNOCKDOWN" or movement
end
function academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)
 if voiceControl and voiceControl.holdSelected then
  return voiceCooling and "BEAM COOLDOWN" or voiceControl.holdRestriction
 end
 return voiceControl and (voiceUnavailable and "CHECK BEAMS"
  or not voiceControl.armed and "TURN ON BEAMS" or voiceCooling and (interrupted and "BEAM INTERRUPTED" or "BEAM COOLDOWN")
  or not voiceActive and not voiceControl.attack
   and (voiceControl.gate.needsQuiet or localNow<(voiceControl.unconfirmedUntil or 0)) and "GO QUIET")
end
local function playerTargetInfo(target,humanoid,inPvp,targetInPvp,far,now,currentFar,covered,localShielded,movement,voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,offCenter,interrupted)
 if humanoid.Health<=0 then return nil,false end
 local protection=math.max(0,(target:GetAttribute("ProtectionEnds") or 0)-now)
 local rolling=now<(target:GetAttribute("DodgeEnds") or 0)
 local voiceStatus=voiceControl and voiceControl.holdSelected and not voiceControl.voiceMastery and "VOICE ONLY IN PvP"
  or academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)
 local status=not inPvp and (targetInPvp and "YOU ARE OUTSIDE PvP" or "BOTH OUTSIDE PvP")
  or not targetInPvp and "TARGET OUTSIDE PvP"
  or localShielded and "YOUR SPAWN SHIELD"
  or protection>0 and string.format("PROTECTED · %.1fs",protection)
  or rolling and "DODGING" or academy.attackMovementStatus(movement)
  or far and "OUT OF MAX RANGE" or currentFar and "BEYOND CURRENT RANGE" or covered and "BEHIND COVER" or voiceStatus or offCenter and "AIM AT CENTER" or "ARENA OPPONENT"
 local level=target:GetAttribute("ScreamLevel")
 if academy.hallWorld and target:GetAttribute("DuelRing") then level=Config.ResonanceLayout.Duel.level end
 local name=target.DisplayName..(type(level)=="number" and string.format(" · LV %d",level) or "")
 if academy.partyWorld and (academy.partyProtected(p) or academy.partyProtected(target)) then
  return name.."\nPvE ONLY",false
 end
 return string.format("%s\n%s",name,status),
  inPvp and targetInPvp and not localShielded and protection<=0 and not rolling and not movement and not far and not currentFar and not covered and not voiceStatus and not offCenter
end
local function residentTargetInfo(model,humanoid,far,currentFar,covered,position,localShielded,level,voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted,offCenter)
 if model:GetAttribute("ResidentActive")==false then return nil,false end
 if not humanoid or humanoid.Health<=0 then return nil,false end
 local home=model:GetAttribute("TrainingHome")
 local outsidePad=typeof(home)=="Vector3" and (position-home).Magnitude>academy.TrainingRules.Radius
 local trainingTier=model:GetAttribute("TrainingTier")
 local training=trainingTier~=nil
 if not training and voiceControl and voiceControl.holdSelected and not voiceControl.voiceMastery then
  return string.format("%s\nPRACTICE ON TRAINERS",model:GetAttribute("DisplayName") or model.Name),false
 end
 local trainingShielded=training and localShielded
 local movement=training and academy.trainingMovement
 local showBeam=training or voiceControl and voiceControl.holdSelected and voiceControl.voiceMastery
 local voiceStatus=showBeam and academy.aimedBeamStatus(voiceControl,voiceUnavailable,voiceCooling,voiceActive,localNow,interrupted)
 local incoming=training and academy.trainingWarning and not trainingShielded and not movement
 local status=incoming and (academy.trainingDrill or "MOVE OR DODGE") or outsidePad and "MOVE TOWARD PAD CENTER" or trainingShielded and "YOUR SPAWN SHIELD"
  or far and "OUT OF MAX RANGE" or currentFar and "BEYOND CURRENT RANGE" or covered and "BEHIND COVER"
  or movement or voiceStatus or offCenter and "AIM AT CENTER"
  or (training and "TRAINING FIGHTER" or "CITY RESIDENT")
 local available=not incoming and not outsidePad and not trainingShielded and not far and not currentFar and not covered and not movement and not voiceStatus and not offCenter
 if training and available and level then
  for _,tier in ipairs(academy.TrainingRules.Tiers) do
   if tier.id==trainingTier and Config.Progression.RewardFactor(level,academy.TrainingRules.RewardLevel(tier,level))<.5 then
    status="NO CHALLENGE CREDIT"
    break
   end
  end
 end
 return string.format("%s\n%s",model:GetAttribute("DisplayName") or model.Name,status),available
end
function academy.bossBeamStatus(origin,aimPoint,bossModel,stats,edgeOnly)
 local aim=aimPoint-origin
 if aim.Magnitude<.01 then return "LINE UP THE BEAM" end
 local direction=aim.Unit
 -- Use the same clipped segment as the server, including for grazing shots.
 local obstruction=academy.previewObstruction(origin,direction,stats.range,bossModel)
 local clip=obstruction and obstruction.Distance or stats.range
 local depth,sample=academy.BossRules.BodyHit(bossModel,origin,direction,clip,stats.width)
 if depth then
  if targetLineBlocked(origin,sample-origin,bossModel) then return "BEHIND COVER" end
  return nil,depth
 end
 -- Only a directly aimed boss needs a reason for missing. A longer diagnostic
 -- ray may explain the miss, but it must never grant a hit.
 if edgeOnly then return "LINE UP THE BEAM" end
 local beyond=academy.BossRules.BodyHit(bossModel,origin,direction,math.max(1000,stats.maxRange),stats.width)
 if not beyond then return "LINE UP THE BEAM" end
 if beyond>stats.maxRange then return "OUT OF MAX RANGE" end
 if beyond>stats.range then return "BEYOND CURRENT RANGE" end
 return obstruction and "BEHIND COVER" or "LINE UP THE BEAM"
end
function academy.bossOpeningStatus(cooling,control,unavailable,now,active)
 if cooling then return "BEAM COOLDOWN" end
 if control and control.holdSelected then
  if control.holdRestriction then return "BEAM UNAVAILABLE" end
  if not control.attack then return "HOLD TO FIRE" end
  if active and control.attack.acknowledged then return "KEEP AIMING" end
  return "STARTING BEAM"
 end
 if unavailable then return "BEAM UNAVAILABLE" end
 if control then
  if not control.armed then return "BEAMS OFF" end
  if control.attack then
   return active and control.attack.acknowledged and "KEEP AIMING" or "STARTING BEAM"
  end
  if active then return "BEAM ENDING" end
  if control.gate.needsQuiet or now<(control.unconfirmedUntil or 0) then return "GO QUIET" end
 end
 return "STRIKE NOW"
end
function academy.bossDisplayPhase(model,now)
 local phase=model:GetAttribute("BossState")
 if phase~="Windup" then return phase end
 local stateAt,deadline=model:GetAttribute("BossStateAt"),model:GetAttribute("BossAttackAt")
 if type(deadline)~="number" or now<deadline-.05 then return phase end
 local warningOpen=academy.BossRules.WarningTimeOpen(deadline,now)
 -- A newer windup's phase can arrive before its deadline.
 local currentDeadline=type(stateAt)~="number" or stateAt<=deadline
 local fallback=not warningOpen and currentDeadline and "WindupExpired" or phase
 local serial=model:GetAttribute("BossAttackSerial")
 if type(serial)~="number" or serial<=0 or model:GetAttribute("BossAttackImpactSerial")~=serial then return fallback end
 local impactAt=model:GetAttribute("BossAttackImpactAt")
 -- New windup deadlines and state times can arrive before their serial.
 if type(impactAt)=="number" and impactAt>=deadline-.05 and impactAt<=now+.05
  and (type(stateAt)~="number" or impactAt>=stateAt-.05) then
  return academy.BossRules.WarningTimeOpen(impactAt,now) and "Recovery" or "Moving"
 end
 if warningOpen
  and (type(stateAt)~="number" or academy.BossRules.WarningTimeOpen(deadline,stateAt)) then return "ImpactConfirmed" end
 return fallback
end
function academy.typhonEscape(model,warning,markers,now,position)
 local camera=workspace.CurrentCamera
 local character=p.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local center=warning:GetAttribute("BossHintCenter")
 local radius=warning:GetAttribute("BossHintRange")
 local height=warning:GetAttribute("BossHintHeight")
 if not camera or not humanoid or humanoid.Health<=0 or typeof(center)~="Vector3" or type(radius)~="number" or not (radius>1)
  or type(height)~="number" or not (height>0) then return nil end
 local state=humanoid:GetState()
 if state~=Enum.HumanoidStateType.Running and state~=Enum.HumanoidStateType.Landed then return nil end
 for _,marker in ipairs(markers) do
  if marker.Name~="Hazard" or not marker:IsA("Part") or marker.Shape.Name~="Block" then return nil end
 end
 local look=camera.CFrame.LookVector
 local forward=Vector3.new(look.X,0,look.Z)
 if forward.Magnitude<.15 then return nil end
 forward=forward.Unit
 local cached=academy.typhonEscapeCache
 if cached and cached.warning==warning and cached.character==character and now<cached.at+.12 then
  if (position-cached.position).Magnitude<=1 and forward:Dot(cached.forward)>.985 then return cached.hint end
  return nil
 end
 local nextCue={warning=warning,character=character,position=position,forward=forward,at=now}
 academy.typhonEscapeCache=nextCue
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character,model}
 params.RespectCanCollide=true
 params.IgnoreWater=true
 local queries=0
 local queryLimit=64
 local function floor(point)
  if queries>=queryLimit then return nil end
  queries+=1
  local hit=workspace:Raycast(point+Vector3.yAxis,Vector3.new(0,-7,0),params)
  return hit and hit.Normal.Y>=.72 and hit.Position.Y or nil
 end
 local startY=floor(position)
 if not startY or position.Y-startY<1 or position.Y-startY>4.5 then return nil end
 local bodySize=Vector3.new(2,2.8,2)
 local overlap=OverlapParams.new()
 overlap.FilterType=Enum.RaycastFilterType.Exclude
 overlap.FilterDescendantsInstances=params.FilterDescendantsInstances
 overlap.RespectCanCollide=true
 overlap.MaxParts=1
 queries+=1
 if #workspace:GetPartBoundsInBox(CFrame.new(Vector3.new(position.X,startY+2.5,position.Z)),bodySize,overlap)>0 then return nil end
 local function walkable(direction,distance)
  local previous=position
  local lastGround=startY
  local steps=math.ceil(distance/1.5)
  local side=direction:Cross(Vector3.yAxis)
  for i=1,steps do
   local point=position+direction*(distance*i/steps)
   local offset=point-center
   if offset.X^2+offset.Z^2>(radius-1)^2 or math.abs(offset.Y)>height then return false end
   local ground=floor(point)
   if not ground or math.abs(ground-lastGround)>.8 then return false end
   local leftGround,rightGround=floor(point-side),floor(point+side)
   if not leftGround or not rightGround or math.abs(leftGround-ground)>.8 or math.abs(rightGround-ground)>.8
    or queries>=queryLimit then return false end
   local body=Vector3.new(point.X,ground+2.5,point.Z)
   local from=Vector3.new(previous.X,lastGround+2.5,previous.Z)
   queries+=1
   if workspace:Blockcast(CFrame.new(from),bodySize,body-from,params) then return false end
   previous,lastGround=point,ground
  end
  return true
 end
 local right=forward:Cross(Vector3.yAxis)
 local directions={
  {"Move left",-right},{"Move right",right},
  {"Move forward",forward},{"Move back",-forward},
  {"Move forward-left",(forward-right).Unit},{"Move forward-right",(forward+right).Unit},
  {"Move back-left",(-forward-right).Unit},{"Move back-right",(-forward+right).Unit},
 }
 local eligible={}
 for index,candidate in ipairs(directions) do
  local label,direction=table.unpack(candidate)
  for step=1,20 do
   local distance=step*.5
   if academy.BossRules.DodgeHint("",markers,position+direction*distance)=="Stay in the clear" then
    -- One half-stud advantage keeps a near-tie lateral route easy to read.
    table.insert(eligible,{label=label,direction=direction,distance=distance,rank=(step-(index<=2 and 1 or 0))*8+index})
    break
   end
  end
 end
 table.sort(eligible,function(a,b)return a.rank<b.rank end)
 for _,candidate in ipairs(eligible) do
  if queries>=queryLimit then break end
  if walkable(candidate.direction,candidate.distance) then
   nextCue.hint=candidate.label
   return nextCue.hint
  end
 end
end
function academy.sirenGapBearing(markers,position,camera)
 if not camera then return end
 local forward=camera.CFrame.LookVector
 forward=Vector3.new(forward.X,0,forward.Z)
 if forward.Magnitude<.15 then return end
 for _,lane in ipairs(markers) do
  if lane.Name~="Hazard" or not lane:IsA("Part") or lane.Shape.Name~="Block"
   or lane.CFrame.UpVector.Y<.999 or lane.Size.Z<=lane.Size.X*2
   or not lane:FindFirstChild("TwinSirensTop") then return end
 end
 local a,b=markers[1],markers[2]
 local separation=a.CFrame:PointToObjectSpace(b.Position)
 if math.abs(a.CFrame.RightVector:Dot(b.CFrame.RightVector))<.999
  or math.abs(separation.Z)>.1 or math.abs(separation.Y)>.1
  or math.abs(a.Size.X-b.Size.X)>.1 or math.abs(a.Size.Z-b.Size.Z)>.1
  or math.abs(separation.X)<=(a.Size.X+b.Size.X)/2 then return end
 for index,lane in ipairs(markers) do
  local localPoint=lane.CFrame:PointToObjectSpace(position)
  if math.abs(localPoint.X)<=lane.Size.X/2 and math.abs(localPoint.Z)<lane.Size.Z/2-1 then
   -- The gap runs parallel to both lanes. Axial distance from their midpoint is irrelevant.
   local other=markers[3-index]
   local side=math.sign(lane.CFrame:PointToObjectSpace(other.Position).X)
   local normal=lane.CFrame.RightVector*side
   forward=forward.Unit
   local across=normal:Dot(forward:Cross(Vector3.yAxis))
   local along=normal:Dot(forward)
   if math.abs(across)>.85 then return across>0 and "Gap right" or "Gap left" end
   if math.abs(along)>.85 then return along>0 and "Gap ahead" or "Gap behind" end
   if math.abs(across)>.45 and math.abs(along)>.45 then
    return (along>0 and "Gap ahead-" or "Gap back-")..(across>0 and "right" or "left")
   end
  end
 end
end
function academy.committedBossHint(model,now,position): string?
 local warning=model:FindFirstChild("DodgeWarning")
 if not warning then return nil end
 local serial=model:GetAttribute("BossAttackSerial")
 local deadline=model:GetAttribute("BossAttackAt")
 local count=warning:GetAttribute("BossMarkerCount")
 local children=warning:GetChildren()
 if type(serial)~="number" or warning:GetAttribute("BossAttackSerial")~=serial
  or model:GetAttribute("BossAttackImpactSerial")==serial or not academy.BossRules.WarningTimeOpen(deadline,now)
  or type(count)~="number" or count<1 or count>16 or #children~=count then return nil end
 local hint=warning:GetAttribute("BossAttackHint")
 if type(hint)~="string" or hint=="" then return nil end
 local cue=academy.BossRules.DodgeHint(hint,children,position)
 if position and cue==hint and count==2 and model.Name=="leviathan" and now<deadline
  and model:GetAttribute("BossState")=="Windup" and model:GetAttribute("BossAttackStyle")=="TwinSirens"
  and academy.BossRules.WarningTargets(p.Character,"leviathan",serial) then
  return academy.sirenGapBearing(children,position,workspace.CurrentCamera) or hint
 end
 if position and cue==hint and count==2 and model.Name=="typhon"
  and model:GetAttribute("BossAttackStyle")=="TremorCross"
  and academy.BossRules.WarningTargets(p.Character,"typhon",serial) then
  return academy.typhonEscape(model,warning,children,now,position) or hint
 end
 if position and cue==hint and count==1 and model.Name=="metronome"
  and model:GetAttribute("BossAttackStyle")=="PendulumSweep"
  and academy.BossRules.WarningTargets(p.Character,"metronome",serial) then
  local marker,camera=children[1],workspace.CurrentCamera
  if not camera or marker.Name~="Hazard" or not marker:IsA("Part") or marker.Shape.Name~="Block"
   or marker.Size.Z<marker.Size.X*1.7 or marker.CFrame.UpVector.Y<.98
   or not marker:FindFirstChild("PendulumSweepTop") then return cue end
  local point=marker.CFrame:PointToObjectSpace(position)
  if math.abs(point.X)>marker.Size.X/2 or math.abs(point.Z)>marker.Size.Z/2 then return cue end
  local look=camera.CFrame.LookVector
  local forward=Vector3.new(look.X,0,look.Z)
  if forward.Magnitude<.15 then return cue end
  forward=forward.Unit
  -- The marker's local X is its width. Compare crossings in the camera's movement plane.
  local axis=marker.CFrame.RightVector
  local lateral=math.abs(axis:Dot(forward:Cross(Vector3.yAxis)))
  local longitudinal=math.abs(axis:Dot(forward))
  if lateral-longitudinal>.25 then return "Step left or right" end
  if longitudinal-lateral>.25 then return "Step forward or back" end
 end
 return cue
end
-- Revalidate the accent-selected encounter before using its live position cue.
function academy.liveBossZoneCue(boss,character,position,now)
 if not boss:IsA("Model") or boss:GetAttribute("BossState")~="Windup"
  or not academy.BossRules.WarningTargets(character,boss.Name,boss:GetAttribute("BossAttackSerial")) then return nil end
 local warning=boss:FindFirstChild("DodgeWarning")
 if not warning then return nil end
 local center=warning:GetAttribute("BossHintCenter")
 local range=warning:GetAttribute("BossHintRange")
 local height=warning:GetAttribute("BossHintHeight")
 if typeof(center)~="Vector3" or type(range)~="number" or type(height)~="number" then return nil end
 local delta=position-center
 if not (math.abs(delta.Y)<=height and delta.X^2+delta.Z^2<=range^2) then return nil end
 return academy.committedBossHint(boss,now,position)
end
do
 local shortInstructions={
  ["BEAM UNAVAILABLE"]="CHECK BEAMS",["STEP INTO RING TO FIGHT"]="ENTER THE RING",
  ["BEYOND CURRENT RANGE"]="BEYOND LIVE RANGE",["TURN OFF TEST FLIGHT"]="TURN OFF FLIGHT",
  ["STEP FORWARD OR BACK"]="FORWARD OR BACK",["STEP LEFT OR RIGHT"]="LEFT OR RIGHT",
  ["BOSS ATTACK IN PROGRESS"]="BOSS ATTACK",["INCOMING ATTACK · MOVE CLEAR"]="MOVE CLEAR",
  ["INCOMING ATTACK · DODGE"]="DODGE NOW",["LEAVE THE SWEEP LANE"]="LEAVE SWEEP LANE",
  ["AVOID THE KICK ZONE"]="LEAVE KICK ZONE",["NO CLEAR STEP · DODGE"]="DODGE · NO STEP",
  ["FIND THE CENTER GAP"]="FIND CENTER GAP",["STEP OFF THE CIRCLES"]="LEAVE THE CIRCLES",
  ["STEP BACK OR ASIDE"]="BACK OR ASIDE",["STEP BETWEEN LANES"]="USE THE GAPS",
  ["STAY IN THE CLEAR"]="STAY CLEAR",["YOUR SPAWN SHIELD"]="SPAWN SHIELD",
 }
 function academy.shortBossInstruction(status)
  status=string.gsub(status,"^OPENING · ","")
  return shortInstructions[status] or status
 end
end
function academy.refreshVisibleBossCue()
 local card=academy.aimedBossWarning
 local cue=academy.zoneBossCue
 if not card or not cue or card.model~=academy.zoneBoss or card.serial~=academy.zoneBossSerial or card.hint==cue then return end
 local instruction=string.upper(cue)
 if card.short then instruction=academy.shortBossInstruction(instruction) end
 aimInfo.Text=card.label.."\n"..instruction..card.hpSuffix
 card.hint=cue
end
local function bossTargetInfo(labelText,requiredLevel,playerLevel,health,maxHealth,phase,outsideRing,beamStatus,blocked,openingStatus,hint,movement,dodgeCue,tightWarning,compactBoss,shortName)
 if type(health)~="number" or health<=0 or phase=="Defeated" then return nil,false end
 -- Level changes payout eligibility only. Keep the action and damage cues in the second line.
 if not shortName and requiredLevel and (playerLevel or 1)<requiredLevel then
  labelText..=" · REWARDS LV "..requiredLevel.."+"
 end
 local hp=type(maxHealth)=="number" and maxHealth>0 and string.format("%d/%d",math.ceil(health),math.ceil(maxHealth))
 local hpSuffix=hp and " · "..hp or ""
 local visibleWarning=not outsideRing and not blocked and phase=="Windup" and hint
 local status=outsideRing and "STEP INTO RING TO FIGHT"
  or blocked
  or phase=="Windup" and hint and (string.upper(hint)..hpSuffix)
  or phase=="Windup" and ("INCOMING ATTACK"..(movement and "" or dodgeCue or " · DODGE")..(tightWarning and "" or hpSuffix))
  or academy.attackMovementStatus(movement)
  or beamStatus
  or phase=="ImpactConfirmed" and ("IMPACT CONFIRMED"..hpSuffix)
  or phase=="WindupExpired" and ("WATCH THE BOSS"..hpSuffix)
  or phase=="UntargetedWindup" and ("BOSS ATTACK IN PROGRESS"..hpSuffix)
  or phase=="Recovery" and ("OPENING · "..(openingStatus or "STRIKE NOW")..hpSuffix)
  or openingStatus and ((openingStatus=="STRIKE NOW" and "AIM & SPEAK"
   or openingStatus=="BEAM UNAVAILABLE" and "CHECK BEAMS"
   or openingStatus=="BEAMS OFF" and "TURN ON BEAMS" or openingStatus)..hpSuffix)
  or ("BOSS · HIT TO FIGHT"..hpSuffix)
 if shortName then
  labelText=shortName
  if hpSuffix~="" then
   if string.sub(status,-#hpSuffix)==hpSuffix then status=string.sub(status,1,-#hpSuffix-1) end
   labelText..=" "..hp
  end
  status=academy.shortBossInstruction(status)
 elseif compactBoss and hpSuffix~="" and string.sub(status,-#hpSuffix)~=hpSuffix then
  -- Keep the narrow warning line dedicated to the escape instruction.
  if tightWarning then labelText..=hpSuffix else status..=hpSuffix end
 end
 return string.format("%s\n%s",labelText,status),not outsideRing and not beamStatus and not blocked and not movement,
  hpSuffix~="" and (compactBoss or string.sub(status,-#hpSuffix)==hpSuffix),
  visibleWarning and (shortName and "" or hpSuffix),labelText
end
local sprintButton=button(controls,"Sprint","SPRINT [SHIFT]",UDim2.fromOffset(144,32),UDim2.fromOffset(116,52),function(input)
 academy.releaseActionFocus(input,controls.Sprint)
 if p:GetAttribute("EchoBoardRiding")==true then action:FireServer("EchoBoard");return end
 local inputType=input and input.UserInputType
 -- A HUD toggle survives stick release but ends when its controller disconnects.
 local source=inputType and inputType.Name:match("^Gamepad%d+$") and {controller=inputType} or nil
 setSprint(not sprinting,source)
end);academy.surface(sprintButton)
sprintButton.BackgroundColor3=Color3.fromRGB(27,49,91)
do
 local track=frame(sprintButton,"StaminaTrack",UDim2.new(1,-18,0,4),UDim2.new(0,9,1,-7),Color3.fromRGB(8,16,34))
 local fill=frame(track,"Stamina",UDim2.fromScale(1,1),UDim2.new(),Color3.fromRGB(103,235,255))
 track.Active=false;track.Interactable=false;track.Selectable=false
 fill.Active=false;fill.Interactable=false;fill.Selectable=false
 academy.staminaFill=fill
end
function academy.layoutActions(viewport,touch,shortLandscape,phoneWidth)
 academy.phoneActionDock=phoneWidth~=nil
 local compact=touch and shortLandscape and viewport.X>=448 and viewport.Y>=150
 -- Short safe areas need a column beside Jump; an extra row above it gets clipped.
 local stacked=compact and viewport.Y<239
 local landscapeRow=touch and viewport.X>=310 and viewport.X>viewport.Y and viewport.Y>=239
 local packed=landscapeRow and viewport.X<540
 local width=phoneWidth or stacked and math.min(140,viewport.X-346) or compact and math.min(196,viewport.X-264)
  or packed and math.clamp(viewport.X-254,96,196) or 260
 local narrow=(packed or phoneWidth~=nil) and width<176
 local height=touch and 44 or 32
 local dodgeWidth=stacked and width or (packed or narrow) and math.min(84,math.floor((width-8)/2)) or (compact or phoneWidth) and 84 or 108
 local sprintWidth=stacked and width or width-dodgeWidth-8
 academy.actionBasePosition=stacked and UDim2.new(1,-width-106,0,6)
  or UDim2.new(1,-width-14,1,touch and -195 or -102)
 controls.Size=UDim2.fromOffset(width,stacked and 144 or touch and 96 or 88)
 castButton.Size=UDim2.fromOffset(width,44)
 if academy.resizeCast then academy.resizeCast(width) end
 castButton.TextWrapped=narrow or stacked and width<140
 local mark=castButton:FindFirstChild("AcademyIcon_voice")
 if mark then mark.Visible=sustainedControl~=nil and not stacked and not narrow end
 dodgeButton.Position=UDim2.fromOffset(0,stacked and 50 or 52)
 dodgeButton.Size=UDim2.fromOffset(dodgeWidth,height)
 sprintButton.Position=UDim2.fromOffset(stacked and 0 or dodgeWidth+8,stacked and 100 or 52)
 sprintButton.Size=UDim2.fromOffset(sprintWidth,height)
 academy.stackedTouchActions=stacked
 academy.narrowTouchActions=narrow
 academy.touchActionRail=landscapeRow and viewport.X-width-22 or nil
 academy.packedTouchActions=packed
 return stacked
end
-- Native controls use a different inset than the HUD. Always measure both
-- endpoints in HUD pixels, including after TouchGui is replaced on spawn.
function academy.nativeBounds(node,viewport)
 local frame=node and node.Parent
 local screen=frame and frame.Parent
 if not screen or screen.Parent~=playerGui or not screen.Enabled or not frame.Visible or not node.Visible then return end
 local origin=gui.AbsolutePosition
 local x,y=node.AbsolutePosition.X-origin.X,node.AbsolutePosition.Y-origin.Y
 local w,h=node.AbsoluteSize.X,node.AbsoluteSize.Y
 if w<=0 or h<=0 or x>=viewport.X or y>=viewport.Y or x+w<=0 or y+h<=0 then return end
 return {x=x,y=y,w=w,h=h}
end
function academy.placeActions(viewport,touch,visible,layoutChanged)
 if layoutChanged or academy.usedPlacement~=academy.touchPlacement then academy.stockJumpDirty=true end
 if not visible or not academy.stockJumpDirty then return end
 academy.stockJumpDirty=false
 academy.usedPlacement=academy.touchPlacement
 if academy.phoneActionDock then academy.layoutActions(viewport,touch,viewport.Y<300 and viewport.X>viewport.Y) end
 local position=academy.actionBasePosition
 local shifted
 local regions={}
 academy.nativeRegions=regions
 if touch and GuiService.TouchControlsEnabled then
  local jump=academy.nativeBounds(academy.stockJump,viewport)
  local fixed=academy.nativeBounds(academy.stockStick,viewport)
  local dynamic=academy.nativeBounds(academy.stockDynamic,viewport)
  local phoneWidth=212
  -- Roblox's transparent listener can extend under Jump. Keep movement on
  -- the left without chasing the thumb glyph during a drag. On narrow phones
  -- leave the input shortcut and 160px Cast available beside a 128px pad.
  if dynamic and dynamic.x<=0 and (dynamic.x+dynamic.w>=viewport.X-1
   or academy.stockDynamic.Active==false and academy.stockDynamic.BackgroundTransparency==1) then
   local right=dynamic.x+dynamic.w
   dynamic.x=0
   dynamic.w=math.min(right,viewport.X*.5,math.max(128,viewport.X-phoneWidth-14-8))
  end
  if fixed then table.insert(regions,fixed) end
  if dynamic then table.insert(regions,dynamic) end
  local width,height=controls.Size.X.Offset,controls.Size.Y.Offset
  local x,y=viewport.X*position.X.Scale+position.X.Offset,viewport.Y*position.Y.Scale+position.Y.Offset
  -- Reserve the active thumb region only on rows it actually reaches.
  local function stickEdge(row)
   local edge=8
   for _,r in regions do
    if row+height+8>r.y and row<r.y+r.h+8 then edge=math.max(edge,math.ceil(r.x+r.w+8)) end
   end
   return edge
  end
  local function fit(right,row,desired,minimum)
   right,row=math.floor(right),math.floor(row)
   if row<4 or row+height>viewport.Y or right>viewport.X-6 then return false end
   local w=math.min(desired,right-math.max(stickEdge(row),minimum))
   -- A compressed row needs two 44px targets and the 8px gap.
   if w<96 then return false end
   if w~=width then academy.layoutActions(viewport,touch,viewport.Y<300 and viewport.X>viewport.Y,w) end
   position=UDim2.fromOffset(right-w,row)
   shifted={x=right-w,y=row,width=w,height=height}
   return true
  end
  if jump then
   local left,top=jump.x,jump.y
   local preference=not academy.gamepad and academy.touchPlacement
   local sideMin=math.ceil(viewport.X*.4)+8
   local function above()
    return fit(viewport.X-14,top-height-8,width,8)
   end
   local function beside()
    if viewport.X<viewport.Y and left-8-sideMin<phoneWidth and top>height+12 then return false end
    local row=preference=="Beside" and math.clamp(top+(jump.h-height)/2,4,math.max(4,viewport.Y-height-8)) or y
    return fit(left-8,row,width,sideMin)
   end
   local dockX=math.floor(left-phoneWidth-8)
   local bottomFree=viewport.Y>=315 or academy.shortObjective or academy.hideMap
   local clash=x+width>left-8 and x<left+jump.w+8 and y+height>top-8 and y<top+jump.h+8
   if preference=="Above" then
    if not above() then beside() end
   elseif preference=="Beside" then
    if not beside() then above() end
   elseif not academy.gamepad and viewport.X>=660 and viewport.X<900 and bottomFree and viewport.Y<450
    and left+jump.w<=viewport.X+1 and top>=viewport.Y-108 and top+jump.h<=viewport.Y+1
    and dockX>=viewport.X*.5+12 then
    fit(dockX+phoneWidth,viewport.Y-108,phoneWidth,8)
   end
   if not shifted and clash and not beside() then above() end
   if not shifted and x<stickEdge(y) and not clash then
    -- With a short portrait dock the authored row can reach the thumb pad.
    fit(x+width,y,width,8)
   end
   table.insert(regions,jump)
  elseif x<stickEdge(y) then
   fit(x+width,y,width,8)
  end
 end
 academy.shiftedActions=shifted
 if controls.Position~=position then
  controls.Position=position;academy.actionAimDirty=true
 end
end
local talkTarget
do
 local jumpConnections={}
 local stockScreen,stockFrame
 local function clearJumpConnections()
  for _,connection in ipairs(jumpConnections) do connection:Disconnect() end
  table.clear(jumpConnections)
 end
 local function dirtyJump() academy.stockJumpDirty=true end
 local function watchChild(parent,name,callback)
  local function changed(child) if child.Name==name then callback() end end
  table.insert(jumpConnections,parent.ChildAdded:Connect(changed))
  table.insert(jumpConnections,parent.ChildRemoved:Connect(changed))
 end
 local function bindStockJump()
  local screen=playerGui:FindFirstChild("TouchGui")
  if screen and not screen:IsA("ScreenGui") then screen=nil end
  local candidate=screen and screen:FindFirstChild("TouchControlFrame")
  local frame=if candidate and candidate:IsA("GuiObject") then candidate else nil
  local jump=frame and frame:FindFirstChild("JumpButton")
  if jump and not jump:IsA("GuiButton") then jump=nil end
  local stick=frame and frame:FindFirstChild("ThumbstickFrame")
  local dynamic=frame and frame:FindFirstChild("DynamicThumbstickFrame")
  if stick and not stick:IsA("GuiObject") then stick=nil end
  if dynamic and not dynamic:IsA("GuiObject") then dynamic=nil end
  if screen==stockScreen and frame==stockFrame and jump==academy.stockJump
   and stick==academy.stockStick and dynamic==academy.stockDynamic then return end
  clearJumpConnections()
  stockScreen,stockFrame=screen,frame
  academy.stockJump,academy.stockStick,academy.stockDynamic=jump,stick,dynamic
  dirtyJump()
  -- Direct child signals also fire when Roblox reparents a control within PlayerGui.
  if screen then watchChild(screen,"TouchControlFrame",bindStockJump) end
  if not frame then return end
  for _,name in {"JumpButton","ThumbstickFrame","DynamicThumbstickFrame"} do watchChild(frame,name,bindStockJump) end
  table.insert(jumpConnections,screen:GetPropertyChangedSignal("Enabled"):Connect(dirtyJump))
  table.insert(jumpConnections,frame:GetPropertyChangedSignal("Visible"):Connect(dirtyJump))
  for _,control in {jump,stick,dynamic} do
   for _,property in ipairs({"Visible","AbsolutePosition","AbsoluteSize"}) do
    table.insert(jumpConnections,control:GetPropertyChangedSignal(property):Connect(dirtyJump))
   end
  end
 end
 local function touchGuiChanged(child) if child.Name=="TouchGui" then bindStockJump() end end
 connectClient(playerGui.ChildAdded,touchGuiChanged)
 connectClient(playerGui.ChildRemoved,touchGuiChanged)
 connectClient(gui:GetPropertyChangedSignal("AbsolutePosition"),dirtyJump)
 connectClient(GuiService:GetPropertyChangedSignal("TouchControlsEnabled"),dirtyJump)
 ownClient(clearJumpConnections)
 bindStockJump()
end
local nextResidentUi=0
-- Display the owner's practice health without overwriting replicated NPC UI.
-- One plate per resident, retired with the life or the streamed model.
academy.practiceBars=setmetatable({},{__mode="k"})
function academy.retirePracticeBar(bot)
 local record=academy.practiceBars[bot]
 if not record then return end
 academy.practiceBars[bot]=nil
 record.plate:Destroy()
end
function academy.clearPracticeBars()
 for bot in pairs(academy.practiceBars) do academy.retirePracticeBar(bot) end
end
ownClient(academy.clearPracticeBars)
connectClient(p.CharacterRemoving,academy.clearPracticeBars)
-- A streamed-out model no longer appears in refreshResidentLabels.
connectClient(game:GetService("CollectionService"):GetInstanceRemovedSignal("CityResident"),academy.retirePracticeBar)
function academy.practiceHealth(bot,hp,maximum)
 if type(hp)~="number" or type(maximum)~="number" or not (maximum>0 and maximum<math.huge and hp>=0 and hp<=maximum) then return end
 if not bot or not bot:IsDescendantOf(workspace) or not bot:HasTag("CityResident") then return end
 local head=bot:FindFirstChild("Head")
 local record=academy.practiceBars[bot]
 if record and (not head or record.plate.Parent~=head) then
  academy.retirePracticeBar(bot);record=nil
 end
 local original=head and head:FindFirstChild("Nameplate")
 if not original or not original:FindFirstChild("Health") or not original:FindFirstChild("HealthTrack")
  or not original.HealthTrack:FindFirstChild("HealthFill") or not original:FindFirstChild("Plate") then return end
 if not record then
  local plate=original:Clone()
  plate.Name="PracticePlate";plate.Enabled=false;plate.MaxDistance=100
  plate.Plate.Size=UDim2.fromOffset(180,60)
  plate.Health.Visible=true;plate.HealthTrack.Visible=true
  plate.Parent=head
  record={plate=plate};academy.practiceBars[bot]=record
 end
 local plate=record.plate
 record.readyAt=hp<=0 and os.clock()+Config.BotRespawnSeconds or nil
 plate.Health.Text=hp<=0 and "Practice KO" or string.format("Test · %d / %d HP",hp,maximum)
 plate.HealthTrack.HealthFill.Size=UDim2.fromScale(math.clamp(hp/maximum,0,1),1)
end
local function refreshResidentLabels(root,camera,residents)
 local nearest,best=nil,13
 local speechDistance,damageDistance=24,math.huge
 local nearestPlate,damagedPlate,speaker
 local enabled=table.create(3)
 for _,bot in ipairs(residents) do
  local r=bot:FindFirstChild("HumanoidRootPart");local head=bot:FindFirstChild("Head");local h=bot:FindFirstChildOfClass("Humanoid")
  if not head then academy.retirePracticeBar(bot);continue end
  local nameplate=head:FindFirstChild("Nameplate");local speech=head:FindFirstChild("SpeechBubble")
  local practice=academy.practiceBars and academy.practiceBars[bot]
  if practice then
   if practice.plate.Parent~=head or (practice.readyAt and os.clock()>=practice.readyAt) then
    academy.retirePracticeBar(bot);practice=nil
   else
    if nameplate and nameplate.Enabled then nameplate.Enabled=false end
    nameplate=practice.plate
   end
  end
  if nameplate and nameplate.Enabled then table.insert(enabled,nameplate) end
  if speech and speech.Enabled then table.insert(enabled,speech) end
  if not r or not root or not camera or not h or h.Health<=0 or bot:GetAttribute("ResidentActive")==false then continue end
  local distance=(r.Position-root.Position).Magnitude
  local canTalk=distance<best
  local canShowDamage=practice~=nil and distance<damageDistance and distance<100
  if h.Health<h.MaxHealth and distance<damageDistance then
   -- A fighter can take beam damage farther away than an ordinary nameplate.
   local home=distance>=18 and bot:GetAttribute("TrainingHome")
   if distance<18 or typeof(home)=="Vector3" and (root.Position-home).Magnitude<=academy.TrainingRules.Radius then
    canShowDamage=true
   end
  end
  local words=distance<speechDistance and speech and speech:FindFirstChildOfClass("TextLabel")
  local canShowSpeech=words and words.Visible
  if not canTalk and not canShowDamage and not canShowSpeech then continue end
  local _,onScreen=camera:WorldToViewportPoint(head.Position)
  if not onScreen then continue end
  if canTalk and InteractionRules.CanReachNpc(root.Parent,bot,13) then
   nearest=bot;best=distance
   -- Compact Talk already carries this healthy resident's name.
   nearestPlate=(nameplate~=academy.talkNameplate or h.Health<h.MaxHealth) and nameplate or nil
  end
  if canShowDamage then damagedPlate=nameplate;damageDistance=distance end
  if canShowSpeech then speaker=speech;speechDistance=distance end
 end
 -- Apply each visibility change once after choosing the interaction, damage and speech winners.
 for _,board in ipairs(enabled) do
  if board~=nearestPlate and board~=damagedPlate and board~=speaker then board.Enabled=false end
 end
 if nearestPlate and not nearestPlate.Enabled then nearestPlate.Enabled=true end
 if damagedPlate and not damagedPlate.Enabled then damagedPlate.Enabled=true end
 if speaker and not speaker.Enabled then speaker.Enabled=true end
 return nearest
end
local function requestTalk()
 if academy.partyOpen then return end
 if not windowFocused or GuiService.MenuIsOpen or UIS:GetFocusedTextBox() or modal.Visible
  or (devPanel and devPanel.Visible) or (conversationPanel and conversationPanel.Visible) then return end
 local target=talkTarget
 if not target or not target.Parent or target:GetAttribute("ResidentActive")==false
  or not InteractionRules.CanReachNpc(p.Character,target,13) then return end
 -- A rejected Talk request should not cancel the current beam.
 action:FireServer("Talk",target:GetAttribute("NpcId") or target.Name)
end
local talkButton=button(gui,"Talk","TALK [T]",UDim2.fromOffset(120,34),UDim2.new(.5,-60,1,-108),function(input)
 academy.releaseActionFocus(input,gui.Talk)
 requestTalk()
end);talkButton.Visible=false;academy.surface(talkButton,gold)
local function liveTalkHumanoid(target)
 if not target or not target.Parent or target:GetAttribute("ResidentActive")==false then return nil end
 local humanoid=target:FindFirstChildOfClass("Humanoid")
 return humanoid and humanoid.Health>0 and humanoid or nil
end
function academy.presentTalk(button,target,touch,shortLandscape,gamepad,viewport)
 local width=button.Size.X.Offset
 local caption=gamepad and width>=84 and "TALK [LT/L2]" or (touch or width<72 or gamepad) and "TALK" or "TALK [T]"
 local textSize=14
 local previous=academy.talkNameplate
 local phone=button.Visible and viewport and academy.VoiceReactor.CompactLandscape(viewport.X,viewport.Y,touch)
 local compact=button.Visible and width>=84 and (shortLandscape or phone)
 local humanoid=(previous or compact) and liveTalkHumanoid(target)
 local replacement,outlined
 if compact and humanoid then
  local trainer=target:GetAttribute("TrainingTier")
  if shortLandscape or phone and not trainer then
   local head=target:FindFirstChild("Head")
   local plate=head and head:FindFirstChild("Nameplate")
   local identity=plate and plate:FindFirstChild("Identity")
   local name=identity and identity.Text
   if head and not trainer and (not name or name=="") then name=target:GetAttribute("DisplayName") end
   if type(name)=="string" and name~="" then
    caption..="\n"..name
    textSize=12
    if not trainer then outlined=target end
    -- Injured residents keep their independent world-space health readout.
    if humanoid.Health>=humanoid.MaxHealth then replacement=plate end
   end
  end
 end
 if previous and previous~=replacement and humanoid and previous:IsDescendantOf(target) then previous.Enabled=true end
 academy.talkNameplate=replacement
 if replacement and replacement.Enabled then replacement.Enabled=false end
 local outline=academy.talkOutline
 if outlined and not outline then
  outline=Instance.new("Highlight")
  outline.Name="TalkTargetOutline";outline.DepthMode=Enum.HighlightDepthMode.Occluded
  outline.OutlineColor=gold;outline.FillTransparency=1;outline.OutlineTransparency=.18;outline.Enabled=false
  outline.Parent=gui;academy.talkOutline=outline
 end
 if outline then
  if outline.Adornee~=outlined then outline.Adornee=outlined end
  if outline.Enabled~=(outlined~=nil) then outline.Enabled=outlined~=nil end
 end
 local truncate=textSize==12 and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
 if button.TextTruncate~=truncate then button.TextTruncate=truncate end
 if button.TextSize~=textSize then button.TextSize=textSize end
 if button.Text~=caption then button.Text=caption end
end
ownClient(function()
 local plate=academy.talkNameplate
 if plate and plate.Parent and liveTalkHumanoid(plate.Parent.Parent) then plate.Enabled=true end
 if academy.talkOutline then academy.talkOutline:Destroy();academy.talkOutline=nil end
end)
local localFlightTools=Run:IsStudio() and game.PlaceId==0 and game.GameId==0 and workspace:GetAttribute("LocalSustainedPrototype")==true
-- Display capability is server-produced, not client authorization. Nil fallback
-- exists only for unchanged disposable local UI startup fixtures.
function academy.testToolsAllowed()
 if clientDestroyed or data.devAccess~=true then return false end
 local capability=remotes:GetAttribute("TestToolsAvailable")
 if capability==nil then return localFlightTools end
 return capability==true and data.testBeamAvailable==true
end
function academy.testBeamAudioTier(level)
 return math.max(1,math.floor(level/10)*10)
end
devPanel=frame(gui,"TestPanel",UDim2.fromOffset(230,330),UDim2.new(1,-244,0,60));devPanel.Visible=false;devPanel.ZIndex=10;academy.surface(devPanel)
do
 local testContent=Instance.new("ScrollingFrame");testContent.Name="Commands";testContent.BackgroundTransparency=1;testContent.BorderSizePixel=0;testContent.ScrollBarThickness=4;testContent.Position=UDim2.fromOffset(8,76);testContent.Size=UDim2.new(1,-16,1,-84);testContent.CanvasSize=UDim2.fromOffset(0,235);testContent.Parent=devPanel
 local testTitle=label(devPanel,"TEST SESSION",UDim2.fromOffset(210,25),UDim2.fromOffset(10,8),17,gold)
 local testHelp=label(devPanel,"Progress is temporary.\nTest fights are isolated.",UDim2.new(1,-20,0,38),UDim2.fromOffset(10,35),12,muted)
 function academy.sizeTestList(compact)
  testTitle.Text=compact and "TEST · Temporary · Isolated ↓" or "TEST SESSION"
  testTitle.TextSize=compact and 12 or 17
  testTitle.Position=UDim2.fromOffset(10,compact and 0 or 8)
  testTitle.Size=UDim2.new(1,-20,0,25)
  testHelp.Visible=not compact
  testContent.Position=UDim2.fromOffset(8,compact and 25 or 76)
  testContent.Size=UDim2.new(1,-16,1,compact and -29 or -84)
 end
 do
  local testCommands={{"XP","+500 XP"},{"AddLevels","+10 levels"},{"Coins","+1,000 coins"},{"MaxLevel","Level "..Config.MaxLevel},{"LevelOne","Level 1"},{"Heal","Heal"},{"Hub","Safe hub"},{"Arena","Arena"}}
  if not Config.ResonanceLayout then table.insert(testCommands,{"Beach","Beach"}) end
  table.insert(testCommands,{"ResetQuests","Reset quests"})
  table.insert(testCommands,1,{"Fly","Fly on / off"})
  table.insert(testCommands,2,{"InfiniteStamina","Stamina"})
  if Run:IsStudio() then table.insert(testCommands,{"ResetBots","Reset bots"});table.insert(testCommands,{"StudioMovement","Test movement"}) end
  academy.testCommandButtons={}
  for _,item in ipairs(testCommands) do
   local b=button(testContent,item[1],item[2],UDim2.new(.5,-6,0,44),UDim2.new(),function()
    if item[1]=="Fly" and not academy.testToolsAllowed() then return end
    if item[1]=="InfiniteStamina" and (not devPanel.Visible or GuiService.MenuIsOpen or not academy.testToolsAllowed()) then return end
    action:FireServer("DevCommand",item[1])
   end)
   if item[1]=="Fly" then b.Visible=false end
   if item[1]=="InfiniteStamina" then b.Visible=false;b.TextSize=12;b.TextWrapped=true end
   table.insert(academy.testCommandButtons,{button=b,id=item[1]})
  end
  -- This requests temporary server-side effects. No purchase or ownership
  -- change is performed here, and only confirmed State changes the label.
  local passTest=button(testContent,"TestPasses","",UDim2.new(1,-6,0,48),UDim2.fromOffset(0,164),function()
   if not devPanel.Visible or GuiService.MenuIsOpen or data.canTestPasses~=true or not academy.testToolsAllowed() then return end
   action:FireServer("DevCommand","TestPasses")
  end)
  passTest.Visible=false;passTest.TextSize=12;passTest.TextWrapped=true
  function academy.layoutTestCommands(allowed)
   local showPasses=allowed and data.canTestPasses==true
   local active=showPasses and data.testingPasses==true
   local infinite=data.infiniteStamina==true
   if academy.testerToolsVisible==allowed and passTest.Visible==showPasses and academy.passPreviewActive==active and academy.staminaTest==infinite then return end
   academy.staminaTest=infinite
   academy.testerToolsVisible=allowed
   academy.passPreviewActive=active
   passTest.Visible=showPasses
   if showPasses then
    passTest.Text=(active and "TEST 12 PASSES · ON" or "TEST 12 PASSES · OFF").."\nTemporary · No purchase"
    passTest.BackgroundColor3=active and Color3.fromRGB(18,91,79) or Color3.fromRGB(37,70,123)
   end
   local index=0;local beamOffset=allowed and 164 or 0
   if showPasses then beamOffset+=56 end
   for _,entry in ipairs(academy.testCommandButtons) do
    local visible=(entry.id~="Fly" and entry.id~="InfiniteStamina") or allowed
    if entry.id=="InfiniteStamina" then
     entry.button.Text=infinite and "Infinite\nstamina ON" or "Infinite\nstamina OFF"
     entry.button.BackgroundColor3=infinite and Color3.fromRGB(18,91,79) or Color3.fromRGB(37,70,123)
    end
    entry.button.Visible=visible
    if visible then
     entry.button.Position=UDim2.new((index%2)*.5,0,0,beamOffset+math.floor(index/2)*47);index+=1
    end
   end
   testContent.CanvasSize=UDim2.fromOffset(0,beamOffset+math.ceil(index/2)*47)
  end
 end
 testContent.XP.Modal=true
 do
  local TestBeamTools=loadClientDependency(script.Parent,"TestBeamTools");if not clientCheckpoint() then return end
  -- Remember a deliberate pause before the mouse crosses the world to click
  -- Test Beam. Only use it on panel entry, never to smooth a moving shot.
  local testBeam
  local lastWorldPixel,anchor,settled,aimCamera,aimSize
  local anchorAt,settledAt=0,0
  local function clearTestAim()
   academy.testAimPoint=nil
   lastWorldPixel,anchor,settled,aimCamera,aimSize=nil,nil,nil,nil,nil
  end
  local function testAimPixel(camera)
   local center=camera.ViewportSize/2
   if usesCenterAim() then clearTestAim();return center end
   if camera~=aimCamera or camera.ViewportSize~=aimSize then
    clearTestAim()
    aimCamera,aimSize=camera,camera.ViewportSize
   end
   local mouse=UIS:GetMouseLocation()
   local corner,size=devPanel.AbsolutePosition,devPanel.AbsoluteSize
   -- AbsolutePosition shares the Roblox GUI inset; mouse and camera share the full viewport.
   local left,top=corner.X-aimGui.AbsolutePosition.X,corner.Y-aimGui.AbsolutePosition.Y
   local now=os.clock()
   if mouse.X<0 or mouse.Y<0 or mouse.X>=aimSize.X or mouse.Y>=aimSize.Y then
    clearTestAim();return center
   elseif mouse.X<left or mouse.X>=left+size.X or mouse.Y<top or mouse.Y>=top+size.Y then
    lastWorldPixel=mouse
    if not anchor or math.abs(mouse.X-anchor.X)>4 or math.abs(mouse.Y-anchor.Y)>4 then
     anchor,anchorAt=mouse,now
    elseif now-anchorAt>=.12 then
     settled,settledAt=mouse,now
    end
   else
    if settled and not testBeam.running and now-settledAt<=.6 then lastWorldPixel=settled end
    anchor,settled=nil,nil
   end
   return lastWorldPixel or center
  end
  local testAim=label(aimGui,"+",UDim2.fromOffset(28,28),UDim2.new(.5,-14,.5,-14),26,gold)
  testAim.Name="TestBeamCrosshair";testAim.TextXAlignment=Enum.TextXAlignment.Center;testAim.Visible=false
  testAim.TextStrokeColor3=dark;testAim.TextStrokeTransparency=0
  local testAimHint=label(aimGui,"TEST AIM",UDim2.fromOffset(100,20),UDim2.new(.5,-50,.5,18),11,gold)
  testAimHint.Name="TestBeamAimHint";testAimHint.TextXAlignment=Enum.TextXAlignment.Center;testAimHint.Visible=false
  testAimHint.TextStrokeColor3=dark;testAimHint.TextStrokeTransparency=0
  local function testBeamAllowed()
   return academy.testToolsAllowed() and devPanel.Visible and data.devAccess==true and windowFocused
    and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox() and not modal.Visible
    and not (conversationPanel and conversationPanel.Visible) and p:GetAttribute("TestFlight")~=true
  end
  local function remainingCooldown()
   local shared=p:GetAttribute("SustainedReadyAt") or 0
   local deadline=data.testBeamReadyAt
   if shared==0 and not deadline then return data.testBeamCooldown or 0 end
   local now=workspace:GetServerTimeNow()
   return math.max(0,shared-now,deadline and deadline-now or data.testBeamCooldown or 0)
  end
  testBeam=TestBeamTools.new({
   cooldown=remainingCooldown,
   now=os.clock,state=function() return data end,allowed=testBeamAllowed,
   aim=function()
    local camera=workspace.CurrentCamera
    if not camera or camera.ViewportSize.X<2 or camera.ViewportSize.Y<2 then return nil end
    -- Use the same world point as live aiming so a nearby target lines up
    -- with the cursor when the camera is offset from the avatar's head.
    local _,_,_,point=aimRay(testAimPixel(camera))
    return point
   end,
   send=function(verb,payload) action:FireServer(verb,payload) end,
  })
  local previewControls={}
  local powerLabel=label(testContent,"TEST SOUND · LEVEL 1 · 50%",UDim2.new(1,-4,0,22),UDim2.fromOffset(0,0),12,gold)
  powerLabel.Name="TestBeamPower";powerLabel.Visible=false;table.insert(previewControls,powerLabel)
  local explanation=label(testContent,"Preview · no damage",UDim2.new(1,-4,0,20),UDim2.fromOffset(0,22),10,muted)
  explanation.Visible=false;table.insert(previewControls,explanation)
  for i,item in ipairs({{"BeamZero","0%",0},{"BeamLess","-10%",-10},{"BeamMore","+10%",10},{"BeamFull","100%",100}}) do
   local b=button(testContent,item[1],item[2],UDim2.new(.25,-4,0,44),UDim2.new((i-1)*.25,0,0,44),function()
    if not academy.testToolsAllowed() then return end
    testBeam:SetPower((i==1 or i==4) and item[3] or testBeam.power+item[3])
   end);b.TextSize=12;b.Selectable=true;b.Visible=false;table.insert(previewControls,b)
  end
  local fire=button(testContent,"TestBeam","TEST BEAM",UDim2.new(1,-4,0,44),UDim2.fromOffset(0,92),function() if not academy.testToolsAllowed() then return end;cancelCapture();testBeam:Toggle() end)
  fire.Selectable=true;fire.Visible=false;table.insert(previewControls,fire)
  local status=label(testContent,"Click Test Beam, then move the mouse.",UDim2.new(1,-4,0,22),UDim2.fromOffset(0,138),10,muted)
  status.Name="TestBeamStatus";status.Visible=false;table.insert(previewControls,status)
  function academy.refreshTesterTools()
   local allowed=academy.testToolsAllowed()
   local style=Config.GetSound(data.sound)
   local previewTier=allowed and data.testBeamAvailable==true and academy.testBeamAudioTier(data.level or 1)
   attackAudio:PrepareLocal(style and style.level,previewTier)
   academy.layoutTestCommands(allowed)
   for _,control in ipairs(previewControls) do if control.Visible~=allowed then control.Visible=allowed end end
   if not allowed then clearTestAim();testBeam:Stop();testAim.Visible=false;testAimHint.Visible=false end
  end
  connectClient(remotes:GetAttributeChangedSignal("TestToolsAvailable"),academy.refreshTesterTools)
  academy.refreshTesterTools()
  connectClient(Run.Heartbeat,function()
   if not academy.testerToolsVisible then return end
   testBeam:Tick()
   if testBeamAllowed() and (data.testBeamAvailable==true or testBeam.running) and workspace.CurrentCamera then
    local pixel=testAimPixel(workspace.CurrentCamera)
    academy.testAimPoint=pixel
    -- The camera excludes phone cutouts. Draw on the full-screen aim layer
    -- without changing the viewport pixel used to cast the ray.
    if usesCenterAim() then pixel=aimGui.AbsoluteSize/2 end
    testAim.Position=UDim2.fromOffset(pixel.X-14,pixel.Y-14)
    testAimHint.Position=UDim2.fromOffset(pixel.X-50,pixel.Y+18)
    -- A centered plus over the minus-power control changes its meaning.
    -- Occlude only the graphics and leave the validated aim point untouched.
    local corner,bounds=devPanel.AbsolutePosition,devPanel.AbsoluteSize
    local x=pixel.X+aimGui.AbsolutePosition.X-corner.X
    local y=pixel.Y+aimGui.AbsolutePosition.Y-corner.Y
    testAim.Visible=x+14<=0 or x-14>=bounds.X or y+14<=0 or y-14>=bounds.Y
    testAimHint.Visible=testAim.Visible and (x+50<=0 or x-50>=bounds.X or y+38<=0 or y+18>=bounds.Y)
   else
    testAim.Visible=false;testAimHint.Visible=false
    clearTestAim()
   end
   if not devPanel.Visible then return end
   local damaging=data.testBeamDamageAvailable==true
   local description=damaging and (Config.ResonanceLayout and "Hits testers in PvP" or "Practice on bosses and NPCs") or "Preview · no damage"
   if explanation.Text~=description then explanation.Text=description end
   powerLabel.Text=string.format("TEST SOUND · LEVEL %d · %d%%",academy.testBeamAudioTier(data.level or 1),testBeam.power)
   fire.Text=testBeam.running and "STOP TEST BEAM" or "TEST BEAM"
   local remaining=remainingCooldown()
   status.Text=data.testBeamActive==true and string.format(damaging and "Active: %d%% · test damage" or "Active: %d%% · preview",data.testBeamPower or 0)
    or remaining>0 and string.format("Cooldown: %.1fs",math.max(.1,remaining))
    or p:GetAttribute("TestFlight")==true and "Turn Fly off to test the beam."
    or data.testBeamAvailable~=true and "Authorized test session required."
    or testBeam.power==0 and "0% · no beam. Increase power to test."
    or damaging and (Config.ResonanceLayout and "Both players need a test session." or "Enter the ring · no test rewards.")
    or (usesCenterAim() and "Aim with the crosshair." or "Click Test Beam, then move the mouse.")
  end)
  local function resetPreview()
   clearTestAim()
   testBeam:Stop()
  end
  connectClient(devPanel:GetPropertyChangedSignal("Visible"),function() if not devPanel.Visible then resetPreview() end end)
  connectClient(UIS.WindowFocusReleased,resetPreview)
  connectClient(GuiService.MenuOpened,resetPreview)
  connectClient(p.CharacterRemoving,resetPreview)
  ownClient(resetPreview)
 end
end
local testButton=button(gui,"TestToggle","TEST TOOLS",UDim2.fromOffset(112,32),UDim2.new(1,-126,0,14),function() if not academy.canShowTestLauncher() then return end;devPanel.Visible=not devPanel.Visible;if devPanel.Visible then closeMenu() end end);testButton.Visible=false;testButton.ZIndex=11;academy.surface(testButton)
-- One visibility owner: replicated State and the frame loop must agree while menus are open.
-- Keep modal transitions synchronous so no launcher frame leaks before RenderStepped.
function academy.canShowTestLauncher()
 return not clientDestroyed and not academy.testLauncherBlocked and data.devAccess==true and not GuiService.MenuIsOpen and not modal.Visible and not (conversationPanel and conversationPanel.Visible)
end
function academy.refreshTestLauncher()
 testButton.Visible=academy.canShowTestLauncher()
end
-- Flight controls exist only as UI. The server handles motion and access.
local flightUp=false;local flightDown=false;local flightSentAt=0;local flightFocused=true
local flightStatus=label(gui,"",UDim2.fromOffset(360,28),UDim2.new(.5,-180,0,110),13,gold)
flightStatus.Name="FlightStatus";flightStatus.Visible=false
-- Reuse the two touch action rows. Their parent already avoids the stock Jump dock.
local upButton=button(controls,"FlightUp","FLY UP",UDim2.new(1,0,0,44),UDim2.fromOffset(0,0),function() if not academy.testToolsAllowed() then return end;flightUp=not flightUp;flightDown=false end)
local downButton=button(controls,"FlightDown","FLY DOWN",UDim2.new(1,0,0,44),UDim2.fromOffset(0,50),function() if not academy.testToolsAllowed() then return end;flightDown=not flightDown;flightUp=false end)
upButton.TextSize=12;downButton.TextSize=12
upButton.Visible=false;downButton.Visible=false
connectClient(UIS.WindowFocusReleased,function() flightFocused=false;flightUp=false;flightDown=false end)
connectClient(UIS.WindowFocused,function() flightFocused=true end)
connectClient(Run.Heartbeat,function()
 local active=p:GetAttribute("TestFlight")==true
 if active and not academy.testToolsAllowed() then
  if not academy.testerFlightStopSent then academy.testerFlightStopSent=true;action:FireServer("FlightStop") end
  active=false
 else academy.testerFlightStopSent=false end
 local touchFlight=active and UIS.TouchEnabled and not academy.gamepad
 if academy.touchFlight~=touchFlight then
  academy.touchFlight=touchFlight
  castButton.Visible=not touchFlight;dodgeButton.Visible=not touchFlight;sprintButton.Visible=not touchFlight
  if academy.resizeCast then academy.resizeCast(controls.Size.X.Offset) end
  flightUp=false;flightDown=false
 end
 local ready=active and flightFocused and not UIS:GetFocusedTextBox() and not GuiService.MenuIsOpen
  and not academy.partyOpen and not modal.Visible and not (conversationPanel and conversationPanel.Visible)
  and not (academy.gamepad and GuiService.SelectedObject)
 if not ready then flightUp=false;flightDown=false end
 flightStatus.Visible=active and not touchFlight and ready
 upButton.Visible=touchFlight and ready;downButton.Visible=touchFlight and ready
 if not active then flightUp=false;flightDown=false;return end
 flightStatus.Text=academy.gamepad and "FLY · Stick · A up / X down" or "FLY · WASD · Space up / Ctrl down"
 upButton.Text=flightUp and "UP: STOP" or "FLY UP";downButton.Text=flightDown and "DOWN: STOP" or "FLY DOWN"
 local now=os.clock();if now-flightSentAt<.05 then return end;flightSentAt=now
 local x,z,y=0,0,0
 if ready then
  x=(UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)-(UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
  z=(UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)-(UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
  local pad=academy.gamepad and UIS:GetLastInputType()
  if pad and (not pad.Name:match("^Gamepad%d+$") or GuiService.SelectedObject) then pad=nil end
  local up=flightUp or UIS:IsKeyDown(Enum.KeyCode.Space) or pad and UIS:IsGamepadButtonDown(pad,Enum.KeyCode.ButtonA)
  local down=flightDown or UIS:IsKeyDown(Enum.KeyCode.LeftControl) or pad and UIS:IsGamepadButtonDown(pad,Enum.KeyCode.ButtonX)
  y=(up and 1 or 0)-(down and 1 or 0)
  local c=p.Character;local h=c and c:FindFirstChildOfClass("Humanoid");local root=c and c:FindFirstChild("HumanoidRootPart")
  local cam=workspace.CurrentCamera
  if h and root then
   local move=h.MoveDirection
   if x~=0 or z~=0 then
    local right=(cam or root).CFrame.RightVector
    right=Vector3.new(right.X,0,right.Z)
    if right.Magnitude>.001 then
     right=right.Unit
     move=right*x+Vector3.new(right.Z,0,-right.X)*z
     if move.Magnitude>1 then move=move.Unit end
    end
   end
   -- Native stick input already includes camera rotation and analog strength.
   if move.Magnitude>.1 then
    x=math.clamp(move:Dot(root.CFrame.RightVector),-1,1)
    z=math.clamp(move:Dot(root.CFrame.LookVector),-1,1)
   else x,z=0,0 end
  end
 end
 action:FireServer("FlightInput",{x=x,y=y,z=z})
end)
ownClient(function() if p:GetAttribute("TestFlight")==true then action:FireServer("FlightStop") end end)
-- The City keeps a separate HUD map when the menu replaces its map view.
local miniMapButton=not academy.hideMap and button(gui,"MiniMap","MAP",UDim2.fromOffset(112,132),UDim2.new(1,-126,0,14),function() toggleTab("Map",true) end) or nil
local miniMapHolder,miniMapView
if miniMapButton then
 miniMapButton.TextSize=12;miniMapButton.TextYAlignment=Enum.TextYAlignment.Top;miniMapButton.Visible=false
 local miniMapPadding=Instance.new("UIPadding");miniMapPadding.PaddingTop=UDim.new(0,10);miniMapPadding.Parent=miniMapButton
 miniMapHolder=frame(miniMapButton,"MiniMapHolder",UDim2.new(1,-16,1,-42),UDim2.fromOffset(8,34));miniMapHolder.BackgroundTransparency=1
 miniMapView=CityMap.create(miniMapHolder,true)
end
local miniMapAvailable=false
academy.noMiniMapLayout={width=0,height=0,available=false}
-- Hide the HUD map before menu dispatch/render; keep normal restoration frame-owned.
function academy.hideMiniMapForMenu()
 if not miniMapButton then return end
 miniMapButton.Visible=false
 CityMap.MiniUpdate(miniMapView,nil,os.clock(),false)
end
local function card(height)
 local c=frame(content,"Card",UDim2.new(1,-8,0,height),UDim2.new(),Color3.fromRGB(22,36,65))
 c:SetAttribute("AccessBackplate",true)
 local edge=Instance.new("UIStroke");edge.Color=Color3.fromRGB(72,105,158);edge.Transparency=.48;edge.Parent=c
 return c
end
-- Keep the code out of chat, saved settings and replicated state.
function academy.clearTestCode()
 if academy.testInput then academy.testInput.Text="";academy.testInput:ReleaseFocus(false) end
 academy.testInput=nil;academy.askCode=nil
end
function academy.testAccessCard(makeButton)
 local box=card(148)
 local hint=label(box,"Enter your early tester code.",UDim2.new(1,-24,0,34),UDim2.fromOffset(12,2),13,muted)
 local input=Instance.new("TextBox")
 input.Name="TesterCode";input.Text="";input.ClearTextOnFocus=false;input.MultiLine=false
 input.Size=UDim2.new(1,-24,0,44);input.Position=UDim2.fromOffset(12,38)
 input.BackgroundColor3=Color3.fromRGB(12,21,40);input.TextTransparency=1;input.BorderSizePixel=0
 input.Selectable=true;input.Parent=box;academy.testInput=input
 local mask=label(input,"Access code",UDim2.new(1,-18,1,0),UDim2.fromOffset(9,0),16)
 mask.TextXAlignment=Enum.TextXAlignment.Center
 input:GetPropertyChangedSignal("Text"):Connect(function()
  mask.Text=input.Text=="" and "Access code" or string.rep("•",math.min(14,#input.Text))
 end)
 local function submit()
  if input~=academy.testInput or not modal.Visible or not academy.askCode or os.clock()<(academy.retryCodeAt or 0) then return end
  local code=input.Text
  input.Text=""
  if #code==0 or #code>64 then hint.Text="Enter your tester code.";return end
  hint.Text="Checking code…"
  action:FireServer("UnlockTestTools",code)
  task.delay(4,function()
   if input==academy.testInput and hint.Text=="Checking code…" then hint.Text="No response. Try again." end
  end)
 end
 input.FocusLost:Connect(function(enter) if enter then submit() end end)
 makeButton(box,"CancelTester","BACK",UDim2.new(.5,-16,0,44),UDim2.fromOffset(12,92),function()
  academy.clearTestCode();render()
 end)
 local unlock=makeButton(box,"UnlockTester","UNLOCK",UDim2.new(.5,-16,0,44),UDim2.new(.5,4,0,92),submit,Color3.fromRGB(36,90,181))
 input.NextSelectionDown=unlock;unlock.NextSelectionUp=input
 if academy.gamepad then GuiService.SelectedObject=input end
 task.spawn(function()
  while input==academy.testInput and input.Parent do
   local left=math.ceil((academy.retryCodeAt or 0)-os.clock())
   if left>0 then
    hint.Text="Incorrect code. Retry in "..left.."s."
   elseif unlock.Text=="WAIT" then hint.Text="Enter your early tester code." end
   unlock.Text=left>0 and "WAIT" or "UNLOCK"
   unlock.Interactable=left<=0
   task.wait(.2)
  end
 end)
end
function academy.menuContentWidth()
 local width=academy.menuWidth or math.min(840,gui.AbsoluteSize.X-24)
 return width+content.Size.X.Offset
end
local function info(text,height) local width=math.max(1,academy.menuContentWidth()-36);local fit=TextService:GetTextSize(text,15,Enum.Font.GothamMedium,Vector2.new(width,10000)).Y+24;local c=card(math.max(height or 70,fit));label(c,text,UDim2.new(1,-28,1,-20),UDim2.fromOffset(14,10),15);return c end
-- The record face is passive. Keep both actions above the fold on a phone.
function academy.hallDuelHeader(duel,level,width,room)
 local height=math.floor(math.min(286,width*.46,room-(duel and 324 or width>=490 and 306 or 402)))
 if height<116 then return end
 local hero=card(height)
 hero.Name="DuelFaceoff"
 hero.LayoutOrder=-8
 hero.BackgroundColor3=Color3.new(1,1,1)
 local rgb=Color3.fromRGB
 local sky,sun,ink=rgb(88,224,255),rgb(255,205,82),rgb(10,19,45)
 local wash=Instance.new("UIGradient")
 wash.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,rgb(16,66,123)),
  ColorSequenceKeypoint.new(.38,rgb(13,34,76)),
  ColorSequenceKeypoint.new(.55,ink),
  ColorSequenceKeypoint.new(.74,rgb(66,39,48)),
  ColorSequenceKeypoint.new(1,rgb(117,61,33))})
 wash.Parent=hero
 local centre=Vector2.new(.5,.5)
 local cx,cy=width*.5,height*.51
 local small=width<480 or height<174
 local function mark(name,x,y,w,h,angle,color,alpha)
  local piece=Instance.new("Frame")
  piece.Name=name;piece.AnchorPoint=centre
  piece.Size=UDim2.fromOffset(w,h)
  piece.Position=UDim2.fromOffset(x,y)
  piece.Rotation=angle;piece.BorderSizePixel=0
  piece.BackgroundColor3=color;piece.BackgroundTransparency=alpha or 0
  piece.Active=false;piece.Interactable=false;piece.Selectable=false
  piece.Parent=hero
  return piece
 end
 local function text(name,value,x,y,w,h,size,color)
  local title=label(hero,value,UDim2.fromOffset(w,h),UDim2.fromOffset(x,y),size,color)
  title.Name=name;title.AnchorPoint=centre;title.Font=Enum.Font.GothamBlack
  title.TextXAlignment=Enum.TextXAlignment.Center
  title.TextScaled=true;title.TextWrapped=false;title.TextTruncate=Enum.TextTruncate.AtEnd
  title.Active=false;title.Interactable=false;title.Selectable=false
  local fit=Instance.new("UITextSizeConstraint")
  fit.MinTextSize=11;fit.MaxTextSize=size;fit.Parent=title
 end
 local particles={}
 local phase=duel and duel.phase
 for _,side in {-1,1} do
  local own=side<0
  local color=own and sky or sun
  local rim=own and rgb(28,117,255) or rgb(246,114,36)
  local points=duel and (own and duel.score or duel.other) or 0
  local x=cx+side*width*.31
  local name=own and "YOU" or duel and duel.opponent or "RIVAL"
  text(own and "Contender" or "Challenger",name,x,height*.145,width*.345,height*.17,small and 15 or 25,color)
  for i=1,3 do
   local d=small and 7 or 12
   local px=x+(i-2)*d*2.45
   mark("RoundSlot",px,height*.85,d+2,d+2,45,color,.47)
   mark(i<=points and "RoundWon" or "RoundOpen",px,height*.85,d,d,45,i<=points and color or ink)
  end
  local function slash(name,x1,y1,x2,y2,weight,tint,alpha)
   local dx=(x2-x1)*width
   local dy=(y2-y1)*height
   return mark(name,cx+side*width*(x1+x2)/2,cy+height*(y1+y2)/2,
    math.sqrt(dx*dx+dy*dy)+1,math.max(1,height*weight),math.deg(math.atan2(dy,dx))*side,tint,alpha)
  end
  -- Diagonal energy bands and broken lightning rails converge on one seal.
  slash("Wake",.028,0,.465,.035,.175,rim,.68)
  slash("Flare",.03,0,.438,.022,.094,rim,.07)
  slash("Core",.032,0,.455,.022,.046,color)
  slash("HotLine",.032,0,.463,.022,.013,white)
  slash("Bolt",.04,-.015,.188,-.118,.036,color)
  slash("Bolt",.181,-.109,.275,-.061,.021,color)
  slash("Bolt",.275,-.061,.415,-.128,.012,color)
  slash("Shard",.095,.027,.228,.137,.027,rim)
  slash("Shard",.224,.129,.375,.092,.012,color)
  slash("Glint",.288,-.151,.353,-.174,.009,color,.24)
  slash("Glint",.116,.126,.178,.182,.011,color,.32)
  for i=1,3 do
   mark("Pressure",cx+side*(.42+i*.013)*width,cy+height*.022,height*.013,height*(.36-.08*i),side*16,color,.13*i)
  end
  table.insert(particles,{spark=mark("Surge",cx+side*width*.235,cy+height*.012,
   width*.033,height*.035,side*8,white),side=side})
 end
 local seal=math.min(height*.33,width*.145)
 mark("CrestEdge",cx,cy,seal+6,seal+6,45,white)
 mark("Crest",cx,cy,seal+2,seal+2,45,ink)
 mark("CrestInner",cx,cy,seal*.84,seal*.84,45,rgb(31,54,105))
 text("Clash","VS",cx,cy,seal*.86,seal*.59,math.floor(seal*.51),white)
 local status=("LEVEL %d"):format(level)
 if phase=="queue" then status="SEARCHING"
 elseif phase=="result" then status=duel.score==duel.other and "DRAW" or duel.score>duel.other and "VICTORY" or "DEFEAT"
 elseif phase=="offer" then status=duel.ready and "WAITING" or "READY?"
 elseif duel and duel.active then status="ROUND "..duel.round end
 text("DuelStatus",status,cx,height*.85,width*.31,height*.135,small and 12 or 19,white)
 local nextAt,static=0,false
 academy.duelBeat=function(now,reduced)
  if reduced and static or not reduced and now<nextAt then return end
  nextAt=now+.06;static=reduced
  local t=reduced and .5 or now*.56%1
  local offset=.38-.25*t
  for _,ray in particles do
   ray.spark.Position=UDim2.fromOffset(cx+ray.side*offset*width,cy+height*.045*offset)
   ray.spark.BackgroundTransparency=.85-.76*math.sin(math.pi*t)
  end
 end
end
function academy.hallDuelCard(makeButton,tab,travelRow)
 local remote=remotes:FindFirstChild("HallDuel")
 if not remote then return end
 local duel=data.hallCard
 local rules=Config.ResonanceLayout.Duel
 local mode=duel and duel.phase
 local room=modal.Size.Y.Offset+content.Size.Y.Offset
 if room>=400 then academy.hallDuelHeader(duel,rules.level,academy.menuContentWidth()-8,room) end
 local anchor=academy.compactMenu and academy.homeButton or tab
 local travel=travelRow and tab.NextSelectionDown
 local previous=travel or anchor
 local blocked=data.hallDuelBlocker
 local split=travel and not duel and academy.menuContentWidth()>=500
 if travel then
  anchor.NextSelectionDown=travel
  travel.NextSelectionUp=anchor
  if split then
   travelRow.Size=UDim2.new(1,-8,0,92)
   travel.Size=UDim2.new(.5,-16,0,44)
   travel.Position=UDim2.new(.5,6,0,36)
   label(travelRow,"LEAVE HALL",UDim2.new(.5,-16,0,22),UDim2.new(.5,6,0,8),14,Color3.fromRGB(118,230,220))
  end
 end
 local clear=academy.clearWorldTravelFocus
 academy.clearWorldTravelFocus=function()
  if clear then clear() end
  academy.duelBeat=nil
  anchor.NextSelectionDown=nil
  academy.clearWorldTravelFocus=nil
 end
 local function control(id,caption,command,tint)
  local primary=command~="leave"
  local row=split and travelRow or card(primary and 92 or 60)
  local slot=split and .5 or 1
  local pad=split and -16 or -20
  if primary then
   label(row,blocked or ("1v1   /   LEVEL %d"):format(rules.level),UDim2.new(slot,pad,0,24),UDim2.fromOffset(10,7),14,blocked and Color3.fromRGB(255,175,141) or gold)
  end
  local b=makeButton(row,id,caption,UDim2.new(slot,pad,0,44),UDim2.fromOffset(10,primary and 36 or 8),function()
   if remote.Parent~=remotes or primary and (blocked or data.hallDuelBlocker) then return end
   if (data.hallCard and data.hallCard.token)==(duel and duel.token) then remote:FireServer(command,duel and duel.token) end
  end,tint)
  b.TextColor3=dark
  academy.surface(b,white)
  if primary and blocked then
   b.Interactable=false;b.Selectable=false;b.BackgroundTransparency=.48;b.TextColor3=white
   return
  end
  if split then
   anchor.NextSelectionDown=b
   b.NextSelectionUp=anchor;b.NextSelectionRight=travel;travel.NextSelectionLeft=b
   return
  end
  b.NextSelectionUp=previous;previous.NextSelectionDown=b
  previous=b
 end
 if not duel then
  control("FindDuel","FIND DUEL","join",gold)
 elseif mode=="queue" then
  info("Finding a rival… Stay at cyan spawn.",52)
 else
  local score=duel.score and (" · %d–%d"):format(duel.score,duel.other) or ""
  local hint=duel.active and "Stay inside the outer ring."
    or duel.ready and "Waiting for rival…"
    or duel.otherReady and "Rival ready" or "Both players must confirm."
  info("VS  "..duel.opponent..score.."\n"..hint,62)
  if not duel.active and not duel.ready then
   control("AcceptDuel",mode=="result" and "REMATCH" or "READY","ready",gold)
  end
 end
 if duel then
  control("LeaveDuel",duel.active and "LEAVE DUEL" or mode=="result" and "DONE" or "CANCEL","leave",Color3.fromRGB(250,162,138))
 end
 local nextStep=blocked=="Return to cyan spawn" and "Follow the blue outer lanes."
  or blocked=="Mic or Voice Mastery needed" and "Check mic settings or unlock Hold at Lv 50."
  or not duel and not blocked and "Both players confirm to start."
 local summary=("Best of 3 · %ds rounds · Most HP wins\nEqual stats · One dodge · No boosts or rewards"):format(rules.duration)
 info(nextStep and summary.."\n"..nextStep or summary,nextStep and 76 or 60)
end
function academy.worldTravelButton(makeButton,tab)
 local remote=remotes:FindFirstChild("PortalTravelRequest")
 if not remote then return end
 local destination=Config.ResonanceLayout and "OVERWORLD" or "PVP ARENA"
 local row=card(62)
 local preview=Config.ResonanceLayout and Config.ResonanceTravelLinked==false
 local control=makeButton(row,"WorldTravel",(preview and "PREVIEW " or "TRAVEL TO ")..destination,UDim2.new(1,-20,0,44),UDim2.fromOffset(10,9),function()
  if remote.Parent~=remotes then return end
  closeMenu()
  remote:FireServer()
 end,Color3.fromRGB(104,230,222))
 control.TextColor3=dark
 academy.surface(control,white)
 tab.NextSelectionDown=control
 control.NextSelectionUp=tab
 academy.clearWorldTravelFocus=function()
  tab.NextSelectionDown=nil
  control.NextSelectionUp=nil
  academy.clearWorldTravelFocus=nil
 end
 return row
end
ownClient(function() modal.Visible=false;renderedMenuKey=nil;renderRevision+=1 end)
-- Guidance is session-local and can only be selected by an explicit button.
academy.NavigationCatalog=loadClientDependency(shared,"NavigationCatalog");if not clientCheckpoint() then return end
academy.RouteEmblems=loadClientDependency(shared,"RouteEmblems");if not clientCheckpoint() then return end
academy.RouteBoard=loadClientDependency(script.Parent,"RouteBoard");if not clientCheckpoint() then return end
function academy.routeLayout()
 local width=academy.menuContentWidth()-8
 local height=modal.Size.Y.Offset+content.Size.Y.Offset-2
 return academy.RouteBoard.Layout(width,height-(data.cityCrestPass and 38 or 0),CityMap.aspectRatio)
end
academy.BeamCollection=loadClientDependency(script.Parent,"BeamCollection");if not clientCheckpoint() then return end
academy.SoundCheckView=loadClientDependency(script.Parent,"SoundCheckView");if not clientCheckpoint() then return end
academy.RecordsView=loadClientDependency(script.Parent,"RecordsView");if not clientCheckpoint() then return end
do
 local Arcade=loadClientDependency(script.Parent,"Arcade");if not clientCheckpoint() then return end
 -- Keep the host outside Content, where a data refresh clears ordinary cards.
 local host=Instance.new("Frame")
 host.Name="ArcadeHost";host.BackgroundTransparency=1;host.BorderSizePixel=0
 host.Visible=false;host.Parent=modal
 function academy.layoutArcade()
  local top=academy.compactMenu and 50 or 60
  host.Position=UDim2.fromOffset(12,top)
  host.Size=UDim2.new(1,-24,1,-top-8)
  host:SetAttribute("MenuScale",academy.appliedMenuScale or 1)
  if not academy.arcadeOpen then return end
  subtitle.Visible=false
  for _,tab in pairs(tabs) do tab.Visible=false end
  academy.scrollHint.Visible=false
  title.Text=(academy.menuWidth or 720)<410 and "ARCADE" or "BEAM ARCADE"
  title.Size=UDim2.new(1,-126,0,36)
 end
 academy.layoutArcade()
 academy.arcade=Arcade.new(host,remotes)
 function academy.leaveArcade()
  if not academy.arcadeOpen then return end
  academy.arcadeOpen=false
  academy.arcade:Close()
  host.Visible=false
  academy.homeButton.Text="‹";academy.homeButton.TextSize=30
  academy.homeButton.NextSelectionDown=nil
 end
 ownClient(function()
  academy.leaveArcade()
  academy.arcade:Destroy()
 end);if not clientCheckpoint() then return end
 function academy.openArcade()
  if academy.arcadeOpen then return end
  academy.arcadeOpen=true
  content.Visible=false
  host.Visible=true
  academy.layoutArcade()
  academy.arcade:Open(data)
 end
end
do
 local Access=loadClientDependency(script.Parent,"InterfaceAccess");if not clientCheckpoint() then return end
 local function redraw()
  renderedMenuKey=nil
  if not clientDestroyed and modal.Visible and render then render() end
 end
 academy.access=Access.new(gui,p,GuiService,UIS,connectClient,redraw,function()
  for _,decoration in academy.tabIcons do
   local tab=decoration.icon.Parent
   if tab then academy.layoutTab(tab,decoration.icon,decoration.padding,tab.Size.X.Offset) end
  end
 end)
 noticeView.access=academy.access
 ownClient(function() academy.access:Destroy() end);if not clientCheckpoint() then return end
 if sustainedControl then
  local shortcut=button(controls,"InputShortcut","",UDim2.fromOffset(44,44),UDim2.fromOffset(0,0),function()
   if not windowFocused or blocked() or p:GetAttribute("TestFlight") or sustainedControl.attack or p:GetAttribute("SustainedActive") then return end
   academy.access.page="Controls"
   toggleTab("Settings",true)
  end,Color3.fromRGB(25,52,88))
  academy.surface(shortcut,Color3.fromRGB(109,218,232))
  -- Mixer glyph. Keep the input shortcut outside the Cast hit target.
  for index,offset in {5,14,9} do
   local bar=frame(shortcut,"Track",UDim2.fromOffset(2,22),UDim2.fromOffset(12+9*(index-1),11),Color3.fromRGB(136,226,240))
   local knob=frame(shortcut,"Fader",UDim2.fromOffset(8,5),UDim2.fromOffset(9+9*(index-1),10+offset),index==2 and gold or white)
   bar.Interactable=false;knob.Interactable=false
  end
  function academy.resizeCast(width)
   width=width or controls.Size.X.Offset
   local inset=width>=212 and academy.holdAvailable() and 52 or 0
   shortcut.Visible=inset>0 and not academy.touchFlight
   castButton.Position=UDim2.fromOffset(inset,0)
   castButton.Size=UDim2.fromOffset(width-inset,44)
  end
  academy.inputShortcut=shortcut
  shortcut.Visible=false
 end
end
academy.check={}
academy.DailyRewards=loadClientDependency(script.Parent,"DailyRewards");if not clientCheckpoint() then return end
academy.DailySignalAmount=loadClientDependency(shared,"DailySignalAmount");if not clientCheckpoint() then return end
academy.TrainingRules=loadClientDependency(shared,"TrainingRules");if not clientCheckpoint() then return end
academy.BossCatalog=loadClientDependency(shared,"BossCatalog");if not clientCheckpoint() then return end
academy.BossRules=loadClientDependency(shared,"BossRules");if not clientCheckpoint() then return end
do

 local launchFovAt,hitFovAt,bossFov=-10,-10,0
 local viewCamera,baseFov,lastFov
 local function clearCameraImpulse()
  if viewCamera and viewCamera.FieldOfView==lastFov then viewCamera.FieldOfView=baseFov end
  viewCamera,baseFov,lastFov=nil,nil,nil
  bossFov=0;launchFovAt=-10;hitFovAt=-10
 end
 ownClient(clearCameraImpulse)

 local strikeAnchor,outerRim,timingRing
 local function ensureStrikeRing()
  if strikeAnchor then return end
  strikeAnchor=Instance.new("Part")
  strikeAnchor.Name="LocalTrainingStrikeRing";strikeAnchor.Size=Vector3.new(.2,.2,.2)
  strikeAnchor.Anchored=true;strikeAnchor.CanCollide=false;strikeAnchor.CanTouch=false;strikeAnchor.CanQuery=false;strikeAnchor.CastShadow=false;strikeAnchor.Transparency=1
  outerRim=Instance.new("CylinderHandleAdornment")
  outerRim.Name="StrikeOuterRim";outerRim.Adornee=strikeAnchor;outerRim.CFrame=CFrame.Angles(math.pi/2,0,0)
  outerRim.Angle=360;outerRim.Height=.06;outerRim.Color3=Color3.fromRGB(255,224,158);outerRim.Transparency=.16;outerRim.Parent=gui
  timingRing=Instance.new("CylinderHandleAdornment")
  timingRing.Name="StrikeTimingRing";timingRing.Adornee=strikeAnchor;timingRing.CFrame=CFrame.Angles(math.pi/2,0,0)
  timingRing.Angle=360;timingRing.Height=.07;timingRing.Color3=Color3.fromRGB(255,112,102);timingRing.Transparency=.12;timingRing.Parent=gui
 end
 -- Private trainer cuts use the same frozen geometry as server impact.
 -- The practice actor never puts a warning in the shared world.
 academy.practiceLanes={}
 function academy.clearPracticeLanes()
  for _,tile in ipairs(academy.practiceLanes) do tile:Destroy() end
  table.clear(academy.practiceLanes)
 end
 local function clearStrikeRing()
  academy.clearPracticeLanes()
  if strikeAnchor then strikeAnchor.Parent=nil;outerRim.Visible=false;timingRing.Visible=false end
 end
 ownClient(academy.clearPracticeLanes)
 ownClient(function() if strikeAnchor then clearStrikeRing();outerRim:Destroy();timingRing:Destroy();strikeAnchor:Destroy();strikeAnchor=nil end end)

 local hitHighlight
 local hitFlashUntil=0
 local function clearHitFlash()
  hitFlashUntil=0
  if hitHighlight then hitHighlight.Enabled=false;hitHighlight.Adornee=nil end
 end
 ownClient(function() if hitHighlight then clearHitFlash();hitHighlight:Destroy();hitHighlight=nil end end)

 local function clearCombatFeedback(all)
  launchFovAt=-10;hitFovAt=-10
  if all then clearCameraImpulse();clearStrikeRing();clearHitFlash() end
 end
 connectClient(p.CharacterRemoving,function() clearCombatFeedback(true) end)
 connectClient(UIS.WindowFocusReleased,function() clearCombatFeedback(false) end)
 connectClient(GuiService.MenuOpened,function() clearCombatFeedback(false) end)
 do
  local comfortOk,comfortSignal=pcall(function() return GuiService:GetPropertyChangedSignal("ReducedMotionEnabled") end)
  if comfortOk then connectClient(comfortSignal,function()
   local ok,value=pcall(function() return GuiService.ReducedMotionEnabled end)
   if not ok or value==true then clearCombatFeedback(true) end
  end) end
 end
 function academy.hitFov()
  if not (data.settings.reducedShake or platformReducedMotion) then hitFovAt=os.clock() end
 end
 function academy.flashHitTarget(model)
  if typeof(model)~="Instance" or not model:IsA("Model") or not model:IsDescendantOf(workspace)
   or data.settings.reducedShake or platformReducedMotion then return end
  local bossHealth=model:GetAttribute("BossHealth")
  if model:GetAttribute("ResidentActive")==false or (type(bossHealth)=="number" and bossHealth<=0) then return end
  if not hitHighlight then
   hitHighlight=Instance.new("Highlight")
   hitHighlight.Name="BeamHitFlash";hitHighlight.DepthMode=Enum.HighlightDepthMode.Occluded
   hitHighlight.FillColor=Color3.fromRGB(255,244,214);hitHighlight.OutlineColor=gold
   hitHighlight.FillTransparency=1;hitHighlight.OutlineTransparency=1;hitHighlight.Parent=gui
  end
  hitHighlight.Adornee=model;hitHighlight.Enabled=true;hitFlashUntil=os.clock()+.12
 end
 function academy.onLaunchFeedback()
  if windowFocused and not beamBlocked() then playGameplayCue("Launch") end
  if screenFeedbackAllowed() and not (data.settings.reducedShake or platformReducedMotion) then launchFovAt=os.clock() end
 end
 function academy.stepCombatFeedback(serverNow,alive,arenaActive,character,dt,humanoid)
  local cam=workspace.CurrentCamera
  local fxClock=os.clock()
  local desired=0
  if viewCamera and (cam~=viewCamera or viewCamera.FieldOfView~=lastFov) then clearCameraImpulse() end
  local ownView=cam and alive and cam.CameraType==Enum.CameraType.Custom and cam.CameraSubject==humanoid
   and not (data.settings.reducedShake or platformReducedMotion)
  if ownView and screenFeedbackAllowed() then
   local lt=(fxClock-launchFovAt)/.22
   if lt>=0 and lt<1 then desired+=1.8*math.sin(lt*math.pi) end
   local ht=(fxClock-hitFovAt)/.15
   if ht>=0 and ht<1 then desired+=.8*math.sin(ht*math.pi) end
   desired=math.min(2.2,desired)
  end
  if ownView and (baseFov or cam.FieldOfView)==70 and (academy.bossView>0 or bossFov>0) then
   -- Keep the player's angle and stock collision camera. Fade out for distant zoom.
   local zoom=(cam.CFrame.Position-cam.Focus.Position).Magnitude
   local target=22*academy.bossView*math.clamp((100-zoom)/75,0,1)
   local step=32*math.min(dt,.05)
   bossFov+=math.clamp(target-bossFov,-step,step)
   desired+=bossFov
  else bossFov=0 end
  if desired>0 then
   viewCamera=cam;baseFov=baseFov or cam.FieldOfView
   local fov=math.min(120,baseFov+desired)
   if math.abs(cam.FieldOfView-fov)>.0001 then cam.FieldOfView=fov end
   lastFov=cam.FieldOfView
  elseif viewCamera then clearCameraImpulse() end
  local strikeAt=character and alive and not arenaActive and character:GetAttribute("TrainingStrikeAt")
  local strikeCenter=academy.TrainingRules.WarningTimeOpen(strikeAt,serverNow) and character:GetAttribute("TrainingStrikeCenter")
  local tier=strikeCenter and character:GetAttribute("TrainingStrikeTier")
  if typeof(strikeCenter)=="Vector3" and tier~="elite" and tier~="brawler" then
   ensureStrikeRing()
   local radius=academy.TrainingRules.StrikeRadius
   strikeAnchor.CFrame=CFrame.new(strikeCenter+Vector3.new(0,.14,0))
   outerRim.Radius=radius;outerRim.InnerRadius=radius-.24;outerRim.Visible=true
   if data.settings.reducedShake or platformReducedMotion then
    timingRing.Visible=false
   else
    local windup=academy.TrainingRules.Windup or 1.1
    local frac=1-math.clamp((strikeAt-serverNow)/windup,0,1)
    local inner=math.max(.6,radius*(1-frac*.85))
    timingRing.Radius=inner;timingRing.InnerRadius=math.max(0,inner-.34);timingRing.Visible=true
   end
   if strikeAnchor.Parent~=workspace then strikeAnchor.Parent=workspace end
  elseif strikeAnchor and strikeAnchor.Parent then
   clearStrikeRing()
  end
  local practiceLanes=academy.practiceLanes
  local practiceAt=(tier=="brawler" or tier=="elite") and character:GetAttribute("PracticeWindupEnds")
  if not practiceAt or practiceAt~=strikeAt then
   if practiceLanes.at then academy.clearPracticeLanes() end
  elseif practiceLanes.at~=practiceAt then
   academy.clearPracticeLanes()
   local origin,home=character:GetAttribute("TrainingStrikeOrigin"),character:GetAttribute("TrainingStrikeHome")
   if typeof(origin)=="Vector3" and typeof(home)=="Vector3" and typeof(strikeCenter)=="Vector3" then
    practiceLanes.at=practiceAt
    for index,lane in ipairs(academy.TrainingRules.Lanes(tier,strikeCenter,origin,home)) do
     local tile=Instance.new("Part")
     tile.Name="LocalPracticeLane";tile.Anchored=true;tile.CanCollide=false;tile.CanQuery=false;tile.CanTouch=false;tile.CastShadow=false
     tile.Size=Vector3.new(lane.width,.1,lane.length)
     tile.CFrame=CFrame.new(lane.x,strikeCenter.Y+.07+index*.007,lane.z)*CFrame.Angles(0,lane.angle,0)
     tile.Color=Color3.fromRGB(255,90,70);tile.Material=Enum.Material.Neon
     tile.Parent=workspace;table.insert(practiceLanes,tile)
    end
   end
  end
  if practiceLanes.at then
   local fade=.24+.41*math.clamp((practiceLanes.at-serverNow)/academy.TrainingRules.Windup,0,1)
   for _,tile in ipairs(practiceLanes) do tile.Transparency=fade end
  end
  if hitHighlight and hitHighlight.Enabled then
   local rem=(hitFlashUntil-os.clock())/.12
   if rem<=0 or data.settings.reducedShake or platformReducedMotion then
    clearHitFlash()
   else
    hitHighlight.FillTransparency=1-.35*rem
    hitHighlight.OutlineTransparency=1-.8*rem
   end
  end
 end
end
function academy.bossInsideRing(position,spec,corePosition)
 local x,z=spec and spec.x or corePosition.X,spec and spec.z or corePosition.Z
 local y=spec and (spec.y or 0) or corePosition.Y-14
 local dx,dz=position.X-x,position.Z-z
 local radius=spec and spec.radius or 38
 if math.abs(position.Y-y)>(spec and spec.engageHeight or 12) then return false,0 end
 local squared=dx*dx+dz*dz
 if squared<=radius*radius then return true,1 end
 -- Widen on approach. The actual boundary and the view inside it stay fixed.
 if squared>=(radius+16)^2 then return false,0 end
 return false,(radius+16-math.sqrt(squared))/16
end
function academy.bossEncounters()
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 return world and world:FindFirstChild("BossEncounters")
end
function academy.bossIntersection(ray,distance)
 local encounters=academy.bossEncounters()
 if not encounters then return nil end
 local picked,pickedDepth,bestEnter=nil,nil,distance
 for _,boss in ipairs(encounters:GetChildren()) do
  local health=boss:GetAttribute("BossHealth")
  local phase=boss:GetAttribute("BossState")
  local core=boss:FindFirstChild("Core")
  if type(health)=="number" and health>0 and phase~="Defeated" and core and core:IsA("BasePart") then
   -- The reticle is a ray, not a beam. Converge the muzzle inside the first
   -- visible body part without snapping sideways or aiming past cover.
   local enter,_,leave=academy.BossRules.BodyHit(boss,ray.Origin,ray.Direction,distance,0)
   if enter and leave>0 and (enter<bestEnter or (picked and enter==bestEnter and boss.Name<picked.Name)) then
    pickedDepth=(enter+leave)*.5
    picked=boss;bestEnter=enter
   end
  end
 end
 return picked,pickedDepth
end
function academy.bossAt(picked,root,aimPoint,stats)
 if picked or not root then return picked end
 local encounters=academy.bossEncounters()
 if not encounters then return nil end
 -- The reticle can miss while the beam's width still reaches a body part.
 local position=root.Position
 local inPvp=Config.InArena(position)
 local origin,nearest,bestDepth
 for _,spec in ipairs(academy.BossCatalog.Entries) do
  if (not inPvp or spec.stadium) and academy.bossInsideRing(position,spec) then
   local boss=encounters:FindFirstChild(spec.id)
   local core=boss and boss:FindFirstChild("Core")
   local health=boss and boss:GetAttribute("BossHealth")
   if core and core:IsA("BasePart") and type(health)=="number" and health>0 and boss:GetAttribute("BossState")~="Defeated" then
    origin=origin or previewAttackOrigin(root)
    local _,depth=academy.bossBeamStatus(origin,aimPoint,boss,stats,true)
    if depth and (not nearest or depth<bestDepth or (depth==bestDepth and boss.Name<nearest.Name)) then
     nearest=boss;bestDepth=depth
    end
   end
  end
 end
 if nearest then return nearest,true end
end
academy.NavigationGuide=loadClientDependency(script.Parent,"NavigationGuide");if not clientCheckpoint() then return end
academy.guide=academy.NavigationGuide.new(gui,function(ground)
 -- Apply the City combat bounds to a standing avatar above the validated ground sample.
 return not Config.ResonanceLayout and Config.InArena(ground+Vector3.new(0,3,0))
end,function(ground)
 return not Config.InArena(ground+Vector3.new(0,3,0))
end,academy.NavigationCatalog.AvoidWater,Config.CityLayout)
ownClient(function() academy.guide:Destroy() end);if not clientCheckpoint() then return end
academy.guidePanel=frame(gui,"SelectedGuide",UDim2.fromOffset(290,62),UDim2.fromOffset(16,120));academy.guidePanel.Visible=false
academy.surface(academy.guidePanel)
academy.guideText=label(academy.guidePanel,"",UDim2.new(1,-86,1,-8),UDim2.fromOffset(6,4),12)
academy.clearGuide=function(sourceButton)
 if sourceButton and GuiService.SelectedObject==sourceButton then GuiService.SelectedObject=nil end
 academy.guideSelection=nil;academy.guideTarget=nil;academy.residentPosition=nil;academy.guide:Clear();academy.guidePanel.Visible=false
 renderedMenuKey=nil
end
academy.clearGuideButton=button(academy.guidePanel,"ClearGuide","CLEAR",UDim2.fromOffset(72,44),UDim2.new(1,-78,.5,-22),function()
 academy.clearGuide(academy.clearGuideButton)
end)
-- Route to a known landmark until the resident actually streams in.
academy.residentStops={
 mar={area="gardens",name="Mar Soler",short="Mar",landmark="Mar's work area"},
 pau={area="market",name="Pau Vidal",short="Pau",landmark="Market · find Pau"},
 runner={area="coast",name="Boardwalk runner",short="Runner",landmark="Coast · find runner"},
}
function academy.resolveGuide(kind,id)
 if kind=="speaker" and id=="sound-check" and Config.CompactCity and not Config.ResonanceLayout then
  return academy.SoundCheckView.Destination(Config.CityLayout.Spawn)
 end
 if kind=="place" and id=="hall_portal" then
  local position=academy.hallPortalPosition
  if typeof(position)=="Vector3" then
   return {position=position,label="PvP Arena Portal",arrivalDistance=academy.hallPortalDistance}
  end
  return nil
 end
 local stop=academy.residentStops[kind]
 if not stop then return academy.NavigationCatalog.Resolve(kind,id,data) end
 local area=academy.NavigationCatalog.Resolve("place",stop.area,data)
 if not area then return nil end
 local position=academy.guideSelection and academy.guideSelection.kind==kind and academy.residentPosition
 return {position=position or area.position,label=position and stop.name or stop.landmark}
end
academy.refreshGuide=function()
 local selection=academy.guideSelection
 if not selection then return end
 local target=academy.resolveGuide(selection.kind,selection.id)
 if not target then academy.clearGuide();return end
 local previous=academy.guideTarget
 local moving=academy.residentStops[selection.kind]~=nil and previous~=nil
 if moving and previous.label==target.label and (previous.position-target.position).Magnitude<3 then return end
 if not previous or previous.position~=target.position or previous.label~=target.label
  or previous.arrivalDistance~=target.arrivalDistance or previous.action~=target.action then
  academy.guideTarget=target;academy.guide:SetTarget(target,moving)
 end
end
function academy.refreshResidentGuide(playerRoot,residents)
 local stop=academy.guideSelection and academy.residentStops[academy.guideSelection.kind]
 if not stop then return end
 academy.residentPosition=nil
 for _,resident in ipairs(residents) do
  if resident.Parent and resident:GetAttribute("DisplayName")==stop.name and resident:GetAttribute("ResidentActive")~=false then
   local root=resident:FindFirstChild("HumanoidRootPart")
   local humanoid=resident:FindFirstChildOfClass("Humanoid")
   if playerRoot and root and humanoid and humanoid.Health>0 and (root.Position-playerRoot.Position).Magnitude<=90 then
    academy.residentPosition=root.Position;break
   end
  end
 end
 academy.refreshGuide()
end
function academy.refreshTrainingGuide(playerRoot,residents)
 local selection=academy.guideSelection
 academy.walkupFighter=nil
 academy.trainingGuideFighter=nil
 academy.trainingGuideTarget=nil
 academy.trainingGuideReadiness=nil
 academy.trainingReachSelection=nil
 academy.trainingReachCharacter=nil
 local court=academy.guideTarget and academy.guideTarget.position
 if not selection then
  -- Sample only at the recommended pad. This is a local hint, never a route.
  if not playerRoot or not sustainedControl or academy.idleOffer or data.activeQuest or data.testSession
   or not Config.CompactCity or Config.ResonanceLayout or not data.micReady then return end
  local pad=academy.NavigationCatalog.Resolve("place","training",data)
  if not pad or (playerRoot.Position-pad.position).Magnitude>academy.TrainingRules.Radius+1 then return end
  court=pad.position
 elseif selection.kind~="place" or selection.id~="training" then return end
 local tier=academy.TrainingRules.Recommended(data.level).id
 if typeof(court)~="Vector3" then return end
 for _,resident in ipairs(residents) do
  if resident.Parent and resident:GetAttribute("TrainingTier")==tier then
   -- The pier apprentice shares Rookie stats. Match the fixed court home,
   -- allowing for the 0.2 stud offset between the guide and standing rig.
   local home=resident:GetAttribute("TrainingHome")
   if typeof(home)~="Vector3" or (home-court).Magnitude>1 then continue end
   if not selection then
    if academy.trainingCourtReadiness(playerRoot,resident)==true then
     academy.walkupFighter=resident
     academy.walkupCharacter=p.Character
    end
    return
   end
   academy.trainingGuideFighter=resident
   academy.trainingGuideTarget=academy.guideTarget
   if academy.guide:GetStatus()=="Follow the markers" then
    local readiness=academy.trainingCourtReadiness(playerRoot,resident)
    if readiness~=nil then
     academy.trainingGuideReadiness=readiness
     academy.trainingReachSelection=selection
     academy.trainingReachCharacter=p.Character
    end
   end
   return
  end
 end
end
academy.selectGuide=function(kind,id,sourceButton)
 if not academy.resolveGuide(kind,id) then return end
 -- Leaving the HUD selected routes the left stick to UI instead of walking.
 if sourceButton and GuiService.SelectedObject==sourceButton then GuiService.SelectedObject=nil end
 if not academy.guideSelection or academy.guideSelection.kind~=kind then
  academy.residentPosition=nil
  if academy.residentStops[kind] then academy.guideTarget=nil end
 end
 academy.guideSelection={kind=kind,id=id};academy.refreshGuide();renderedMenuKey=nil
end
function academy.canGuideTraining()
 return Config.CompactCity==true and not data.activeQuest and not academy.guideSelection
end
-- Offers never select a route, accept a quest or change the mic on their own.
academy.soloTasks={
 {id="garden",resident="mar",name="Garden"},{id="beach",resident="mar",name="Beach"},
 {id="delivery",resident="pau",name="Coffee"},{id="sprint",resident="runner",name="Dash"},
}
academy.soloLabels={}
for _,taskInfo in ipairs(academy.soloTasks) do academy.soloLabels[taskInfo.id]=taskInfo.name end
function academy.idleChoice()
 if Config.ResonanceLayout or not academy.canGuideTraining() then return nil end
 if academy.canRetryNick() then return "retry" end
 if data.testSession or not sustainedControl then return nil end
 if academy.soundCheckPassed and sustainedControl.holdSelected then return nil end
 if academy.check and academy.check.near and not academy.check.skipped and not academy.soundCheckPassed
  and data.level<10 and not sustainedControl.holdRestriction then return "speaker" end
 local denied=data.voiceStatus=="denied" and not data.voiceEligible
 local input=mic.input
 local muted=input and input.Parent and input.Muted
 if not denied and not muted and mic.ready then return nil end
 local inactive=input and input.Parent and input.Active==false and mic.inactiveSince and os.clock()-mic.inactiveSince>=2
 local missing=data.voiceEligible and (muted or inactive or mic.missingInput or mic.signalUnavailable
  or mic.eligible==false and mic.checkPending==false)
 if not denied and not missing then return nil end
 local quests=data.quests
 local available=data.availableQuests
 for _,entry in ipairs(academy.soloTasks) do
  local id=entry.id
  if not (quests and quests[id] and quests[id].claimed) then
   return available and available[id] and id or entry.resident
  end
 end
 return "setup"
end
function academy.useIdleOffer(source)
 local choice=academy.idleOffer
 -- Do not act on a different offer if voice or quest state changed mid-tap.
 if choice~=academy.idleChoice() then return end
 if choice=="retry" then academy.retryNick(source)
 elseif choice=="speaker" then
  academy.check.skipped=true
  if source and GuiService.SelectedObject==source then GuiService.SelectedObject=nil end
 elseif academy.residentStops[choice] then academy.selectGuide(choice,academy.residentStops[choice].area,source)
 elseif choice=="setup" then toggleTab("Settings",true)
 elseif choice then toggleTab("Quests",true,choice)
 else academy.selectGuide("place","training",source) end
end
academy.trainingGuideButton=button(tracked,"GuideTraining","GUIDE",UDim2.fromOffset(78,44),UDim2.new(1,-78,.5,-22),function()
 if academy.trainingGuideButton.Visible and academy.canGuideTraining() then academy.useIdleOffer(academy.trainingGuideButton) end
end)
academy.trainingGuideButton.TextColor3=gold
academy.trainingGuideButton.Visible=false
academy.compactObjective=button(top,"CompactObjective","",UDim2.fromOffset(104,44),UDim2.fromOffset(62,0),function()
 if not academy.shortObjective or not academy.compactObjective.Visible
  or GuiService.MenuIsOpen or modal.Visible or devPanel.Visible or conversationPanel.Visible then return end
 if data.activeQuest and not academy.hideQuestHUD and not academy.compactMarGuide() then toggleTab("Quests",true,data.activeQuest)
 elseif academy.guideSelection then academy.clearGuide(academy.compactObjective)
 elseif academy.canGuideTraining() then academy.useIdleOffer(academy.compactObjective) end
end)
academy.compactObjective.Visible=false
academy.compactObjective.TextSize=12
academy.surface(academy.compactObjective,gold)
function academy.compactMarGuide()
 local selection=academy.guideSelection
 return selection and selection.kind=="mar" and academy.guideTarget and (data.questTime or 0)<=0
  and academy.isPlayerQuest(Config.GetQuest(data.activeQuest))
end
function academy.beamPreviewStats(power,active)
 local combat=Config.VoiceCombat
 if data.hallCard and data.hallCard.active then return combat.Stats(data.hallCard.level,power,false,false,1) end
 -- TestBeam.Step already applied the cast's gear when computing effectivePower.
 if not active and data.testBeamActive and data.testBeamLevel and data.testBeamEffectivePower then
  return combat.Stats(data.testBeamLevel,data.testBeamEffectivePower,false)
 end
 if active then
  -- Level and gear are fixed on the server for each accepted cast.
  local profile=p:GetAttribute("SustainedRangeProfile")
  if type(profile)=="string" then
   local sequence,level,multiplier=profile:match("^(%d+)|(%d+)|([^|]+)$")
   level,multiplier=tonumber(level),tonumber(multiplier)
   if sequence and tonumber(sequence)==p:GetAttribute("SustainedSequence")
    and level and level>=1 and level<=combat.MaxLevel and multiplier and multiplier>=1 and multiplier<=1.32 then
    return combat.WithStance(combat.Stats(level,power,false,false,multiplier),not academy.inArena and p:GetAttribute("SustainedStance"))
   end
  end
  -- A partial acknowledgement must not borrow reach from newer inventory state.
  return combat.Stats(1,power,false)
 end
 return combat.WithStance(combat.Stats(data.level,power,data.amplifierEquipped,data.megaphoneEquipped,data.gearMultiplier),
  not academy.inArena and data.pveStance)
end
function academy.trainingLaunchStats()
 return Config.VoiceCombat.WithStance(Config.VoiceCombat.Stats(data.level,sustainedControl.holdSelected and (sustainedControl.voiceMastery and 1 or sustainedRules.HoldPower(0)) or sustainedControl.gate.OnPower,
  data.amplifierEquipped,data.megaphoneEquipped,data.gearMultiplier),not academy.inArena and data.pveStance)
end
function academy.trainingPreviewStats(stats,power,active,training)
 if training and sustainedControl and not active and not sustainedControl.attack and power<sustainedControl.gate.OnPower then
  return academy.trainingLaunchStats()
 end
 return stats
end
function academy.trainingNeedsCloser()
 local selection=academy.guideSelection
 local fighter=academy.trainingGuideFighter
 if not selection or selection.kind~="place" or selection.id~="training" or not fighter or not fighter.Parent
  or fighter:GetAttribute("ResidentActive")~=true or academy.guide:GetStatus()~="Arrived" then return false end
 local fighterRoot=fighter:FindFirstChild("HumanoidRootPart")
 local character=p.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root or not fighterRoot then return false end
 -- Give the player a good position for a beam that just clears the voice gate.
 local launchRange=academy.trainingLaunchStats().range
 return (fighterRoot.Position-previewAttackOrigin(root)).Magnitude>launchRange
end
function academy.trainingCourtReadiness(root,fighter)
 -- Sample with the resident refresh. Only a known, nearby recovery can use false.
 if not root then return nil end
 local home=fighter:GetAttribute("TrainingHome")
 if typeof(home)~="Vector3" or (root.Position-home).Magnitude>academy.TrainingRules.Radius then return nil end
 local active=fighter:GetAttribute("ResidentActive")
 if active==false then return false end
 if not sustainedControl or active~=true then return nil end
 local fighterRoot=fighter:FindFirstChild("HumanoidRootPart")
 local humanoid=fighter:FindFirstChildOfClass("Humanoid")
 if not (fighterRoot and humanoid and humanoid.Health>0) then return nil end
 local origin=previewAttackOrigin(root)
 local delta=fighterRoot.Position-origin
 return (delta.Magnitude<=academy.trainingLaunchStats().range and not targetLineBlocked(origin,delta,fighter)) or nil
end
function academy.trainingArrival(ready,short,voiceCooldown,shielded)
 if ready==false then return short and "FIGHTER RESTING" or "Fighter recovering" end
 if ready~=true then return short and "SPARRING PAD" or "Sparring pad" end
 if shielded then return short and "SPAWN SHIELD" or "Wait for spawn shield" end
 local movement=academy.trainingMovement
 if movement then
  return short and movement or (movement=="FINISH DODGE" and "Finish your dodge" or "Recovering from knockdown")
 end
 if academy.trainingWarning then return academy.trainingDrill or (short and "MOVE OR DODGE" or "Move or dodge") end
 if not sustainedControl then return short and "HIT TO SPAR" or "Hit the fighter to spar" end
 if sustainedControl.holdSelected then
  if sustainedControl.holdRestriction then return sustainedControl.holdRestriction end
  if voiceCooldown>0 then return string.format(short and "WAIT %.1fs" or "Hold again in %.1fs",voiceCooldown) end
  if not sustainedControl.attack and academy.trainingNeedsCloser() then
   return short and "TOO FAR" or "Move closer before firing"
  end
  if sustainedControl.attack then return short and "KEEP AIMING" or "Keep aiming · Release to stop" end
  return short and "HOLD TO SPAR" or sustainedControl.voiceMastery and "Aim and hold for full power" or "Aim and hold the PvE beam"
 end
 -- A confirmed voice denial is different from a temporary microphone delay.
 -- Offer an earned, voice-free first objective without selecting it for them.
 if data.voiceStatus=="denied" and not data.voiceEligible and not data.activeQuest
  and Config.CompactCity~=false and not Config.ResonanceLayout
  and not (data.availableQuests or {}).garden and not ((data.quests or {}).garden or {}).claimed then
  return short and "QUESTS → MAR" or "No voice? Quests → Guide to Mar"
 end
 local _,inputMuted=voiceEligibilityHint(true)
 if inputMuted or not windowFocused or data.micReady~=true or beamBlocked() then
  return short and "CHECK BEAMS" or "Check the Beams button"
 end
 if not sustainedControl.armed then
  -- Use the current input, even when a phone also has a controller.
  if UIS.PreferredInput==Enum.PreferredInput.Gamepad then return short and "RB/R1 · BEAMS" or "Press RB/R1 to turn Beams on" end
  if UIS.PreferredInput==Enum.PreferredInput.Touch then return short and "TAP BEAMS" or "Tap Beams to turn attacks on" end
  return short and "E · BEAMS" or "Press E to turn Beams on"
 end
 if voiceCooldown>0 then return short and "COOLDOWN" or "Wait for cooldown" end
 local attack=sustainedControl.attack
 if attack then
  if attack.acknowledged then return short and "KEEP AIMING" or "Keep aiming. Go quiet to stop." end
  return short and "BEAM STARTING" or "Starting beam…"
 end
 if sustainedControl.gate.needsQuiet or os.clock()<(sustainedControl.unconfirmedUntil or 0) then
  return short and "GO QUIET" or "Go quiet, then speak"
 end
 if sustainedControl.gate.onset>0 then return short and "KEEP SPEAKING" or "Keep speaking" end
 if academy.trainingNeedsCloser() then return short and "MOVE CLOSER" or "Move closer to the fighter" end
 return short and "AIM & SPEAK" or "Aim at the fighter and speak"
end
function academy.trainingGuideCue(status,short,voiceCooldown,shielded)
 local selection=academy.guideSelection
 if not selection or selection.kind~="place" or selection.id~="training" then return nil end
 local fighter=academy.trainingGuideTarget==academy.guideTarget and academy.trainingGuideFighter or nil
 local ready=fighter and fighter.Parent and fighter:GetAttribute("ResidentActive")
 if status~="Arrived" and not (status=="Follow the markers" and ready~=nil and academy.trainingGuideReadiness==ready
  and academy.trainingReachSelection==selection and academy.trainingReachCharacter==p.Character) then return nil end
 return academy.trainingArrival(ready,short,voiceCooldown,shielded)
end
function academy.walkupHint(voiceCooldown,shielded)
 local fighter=academy.walkupFighter
 if not fighter or academy.guideSelection or data.activeQuest or academy.idleOffer
  or not data.micReady or not fighter.Parent or academy.walkupCharacter~=p.Character
  or fighter:GetAttribute("ResidentActive")~=true then return nil end
 return academy.trainingArrival(true,true,voiceCooldown or 0,shielded)
end
academy.bossArrivalVoiceText={
 ["HOLD TO FIRE"]={"Aim and hold the PvE beam","Hold","Hold to fire"},
 ["BEAM COOLDOWN"]={"Wait for beam cooldown","Wait","Beam cooldown"},
 ["BEAM UNAVAILABLE"]={"Check the Beams button","Beams","Check Beams"},
 ["BEAMS OFF"]={"Turn Beams on","Beam off"},
 ["GO QUIET"]={"Go quiet, then speak","Quiet"},
 ["STARTING BEAM"]={"Starting beam…","Starting"},
 ["KEEP AIMING"]={"Keep aiming","Aim"},
 ["BEAM ENDING"]={"Beam ending","Ending"},
 ["STRIKE NOW"]={"Aim at boss and speak","Aim\nSpeak","Aim & speak"},
}
function academy.bossGuideArrival(id,serverNow,voiceCooldown,shielded,voiceActive)
 if data.testSession and not localFlightTools and data.testBeamDamageAvailable~=true then return "Rejoin to fight","Rejoin" end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local encounters=world and world:FindFirstChild("BossEncounters")
 local boss=encounters and encounters:FindFirstChild(id)
 local health=boss and boss:GetAttribute("BossHealth")
 local phase=boss and academy.bossDisplayPhase(boss,serverNow)
 if health==0 or phase=="Defeated" then
  local deadline=boss:GetAttribute("BossRespawnAt")
  if type(deadline)=="number" and deadline>serverNow and deadline<math.huge then
   local remaining=math.ceil(deadline-serverNow).."s"
   return "Returns in "..remaining,"Back "..remaining
  end
  return "Boss defeated","Defeated"
 end
 if health and health>0 and phase then
  local character=p.Character
  if not shielded and phase=="Windup"
   and academy.BossRules.WarningTimeOpen(boss:GetAttribute("BossAttackAt"),serverNow)
   and academy.BossRules.WarningTargets(character,id,boss:GetAttribute("BossAttackSerial")) then
   local root=character:FindFirstChild("HumanoidRootPart")
   local hint=root and not academy.trainingMovement and academy.committedBossHint(boss,serverNow,root.Position)
   if hint=="Stay in the clear" then return hint,"Stay\nclear","Stay clear" end
   if hint and string.sub(hint,1,4)=="Gap " then
    local depth,side=string.match(hint,"^Gap (%a+)%-(%a+)$")
    local tight=depth and ((depth=="ahead" and "Ahead" or "Back").."\n"..side) or "Gap\n"..string.sub(hint,5)
    return hint,tight,hint
   end
   if hint and string.sub(hint,1,5)=="Move " then return hint,("Move\n"..string.sub(hint,6)),hint end
   if hint then return hint,"Move\nclear","Move clear" end
   return "Incoming attack","Attack"
  end
  local reminder=academy.masteryReminder
  if reminder and reminder.selection and reminder.selection==academy.guideSelection and reminder.selection.id==id
   and not data.testSession and not shielded and not academy.trainingMovement and windowFocused
   and phase~="Windup" and phase~="WindupExpired" and not academy.zoneBossCue then
   academy.masteryReminder=nil
   if data.level>=academy.guideTarget.minimumLevel then
    notify(reminder.hint.." Hit back on your next cast.",false,"masteryCounter")
   end
  end
  local rewardDeadline=not data.testSession and data.bossRewardDeadlines and data.bossRewardDeadlines[id]
  if type(rewardDeadline)=="number" and rewardDeadline>serverNow and rewardDeadline<math.huge then
   local remaining=math.ceil(rewardDeadline-serverNow).."s"
   return "Reward cooldown "..remaining,"Loot wait","Loot wait "..remaining
  end
  if phase=="WindupExpired" and not shielded and not academy.trainingMovement then
   return "Watch the boss","Watch"
  end
  if not sustainedControl then return "Hit boss to join","Hit boss" end
  if shielded then return "Wait for spawn shield","Shield","Spawn shield" end
  local motion=academy.trainingMovement
  if motion=="FINISH DODGE" then return "Finish your dodge","Dodge" end
  if motion=="KNOCKDOWN" then return "Recovering from knockdown","Down","Knocked down" end
  local _,inputMuted=voiceEligibilityHint(true)
  local unavailable=not windowFocused or beamBlocked() or data.micReady~=true or inputMuted
  local cue=academy.bossOpeningStatus((voiceCooldown or 0)>0,sustainedControl,unavailable,os.clock(),voiceActive)
  local labels=academy.bossArrivalVoiceText[cue]
  return labels[1],labels[2],labels[3]
 end
 return "Boss unavailable","No boss"
end
function academy.questGuideArrival(selection)
 local stop=academy.residentStops[selection.kind]
 if stop then
  if academy.residentPosition then return "Talk to "..stop.name,"Talk "..stop.short end
  return "Look for "..stop.name,"Find "..stop.short
 end
 if selection.kind~="quest" or selection.id~=data.activeQuest then return end
 if selection.id=="garden" then return "Use the Water prompt","Water" end
 if selection.id=="beach" then return "Use the Collect prompt","Collect" end
 if selection.id=="crowd" then return "Hit 3 NPCs in one beam","3 NPCs" end
 if selection.id=="sprint" then
  local action=academy.guideTarget and academy.guideTarget.action
  if action=="RaceFinish" then
   if (data.questTime or 0)<=0 then return "Time's up","Expired" end
   return "Use the Finish dash prompt","Finish"
  end
  if action=="RaceStart" then return "Use the Start 25s dash prompt","Start" end
 end
 if selection.id=="delivery" then
  if (data.questTime or 0)>0 then return "Use the Deliver prompt","Deliver" end
  return "Use the order prompt","Pick up"
 end
end
function academy.portalPromptHint()
 local input=UIS.PreferredInput
 if input==Enum.PreferredInput.Gamepad then
  return "Hold X/Square at the portal","Hold X/Square","Hold\nprompt"
 end
 if input==Enum.PreferredInput.Touch then
  return "Hold the portal prompt","Hold prompt","Hold\nprompt"
 end
 return "Hold F at the portal","Hold F","Hold F"
end
function academy.compactObjectiveText(voiceCooldown,serverNow,shielded,voiceActive)
 local selection=academy.guideSelection
 local quest=Config.GetQuest(data.activeQuest)
 if quest and not academy.hideQuestHUD and not academy.compactMarGuide() then
  local saved=data.quests[quest.id]
  local timer=data.questTime or 0
  local progress=string.format("%d/%d%s",saved and saved.progress or 0,quest.goal,timer>0 and string.format(" · %ds",timer) or "")
  if selection and selection.kind=="quest" and academy.guideTarget and academy.guide:GetStatus()=="Arrived" then
   local _,cue=academy.questGuideArrival(selection)
   if cue then return progress,nil,cue end
  end
  return "VIEW QUEST\n"..progress
 end
 local count=(data.combatChallenges or {}).fighters or 0
 if not selection then return string.upper(data.training or "Rookie").." GUIDE\n"..count.."/3 fighters" end
 local status,_,_,stepCue=academy.guide:GetStatus(true)
 local target=academy.guideTarget
 if status=="Jump the chain" then return "Jump the chain\nWater kills\nClear guide","Water\nkills" end
 if status=="Arrived" and selection.kind=="boss" and target and target.minimumLevel then
  local arrival,short,compactArrival=academy.bossGuideArrival(selection.id,serverNow,voiceCooldown,shielded,voiceActive)
  return (compactArrival or arrival).."\nClear guide",short
 end
 if status=="Arrived" and selection.kind=="place" and selection.id=="hall_portal" then
  local _,hold,tight=academy.portalPromptHint()
  return "Clear guide\n"..hold,tight
 end
 if status=="Arrived" and selection.kind=="speaker" then return "Menu › Beams\nClear guide","Beams" end
 if status=="Arrived" and academy.residentStops[selection.kind] then
  local arrival,short=academy.questGuideArrival(selection)
  return "Clear guide\n"..arrival,short
 end
 local heading=status=="Route unavailable" and (stepCue or "NO ROUTE") or status=="Arrived" and "ARRIVED" or stepCue or "FOLLOW GUIDE"
 if selection.kind=="place" and selection.id=="training" then
  heading=academy.trainingGuideCue(status,true,voiceCooldown,shielded) or heading
  return heading.."\n"..count.."/3 · Clear"
 end
 return heading.."\nClear guide"
end
academy.shortCues={
 ["VIEW QUEST"]="QUEST",["FOLLOW GUIDE"]="GUIDE",["FIGHTER RESTING"]="RESTING",["HIT TO SPAR"]="SPAR",["SPARRING PAD"]="SPAR",
 ["CHECK BEAMS"]="Beams",["QUESTS → MAR"]="Quests",["TAP BEAMS"]="Tap ON",["E · BEAMS"]="E key",["RB/R1 · BEAMS"]="RB/R1",
 ["SPAWN SHIELD"]="Shield",["COOLDOWN"]="Wait",["GO QUIET"]="Quiet",["FINISH DODGE"]="Dodge",["KNOCKDOWN"]="Down",
 ["MOVE OR DODGE"]="Dodge",["KEEP AIMING"]="Aim",["BEAM STARTING"]="Starting",["KEEP SPEAKING"]="Speak",["MOVE CLOSER"]="Closer",
 ["AIM & SPEAK"]="Aim\nSpeak",
}
function academy.refreshCompactObjective(limited,voiceCooldown,serverNow,shielded,voiceActive)
 local objective=academy.compactObjective
 objective.Size=UDim2.fromOffset(limited and 52 or 104,46)
 objective.TextSize=limited and 11 or 12
 if academy.idleOffer then
  if academy.idleOffer=="retry" then
   objective.Text=limited and "RETRY\nNick" or academy.nickRetryText(true)
  elseif academy.idleOffer=="speaker" then
   objective.Text=limited and "Sound\ncheck\nSKIP" or "Sound check\nSKIP"
  elseif academy.idleOffer=="setup" then
   objective.Text=limited and "Solo ✓\nMic help" or "Solo tasks done\nVoice settings"
  elseif academy.residentStops[academy.idleOffer] then
   local name=academy.residentStops[academy.idleOffer].short
   objective.Text=limited and "Solo\nGUIDE\n"..name or "Mic optional\nFind "..name
  else
   local taskName=academy.soloLabels[academy.idleOffer]
   objective.Text=limited and "Solo\nQUEST\n"..taskName or "Mic optional\n"..taskName.." quest"
  end
  return
 end
 if academy.walkupCue and not data.activeQuest and not academy.guideSelection then
  local cue=academy.walkupCue
  if limited then cue=academy.shortCues[cue] or "Wait" end
  objective.Text=cue.."\nGUIDE"
  return
 end
 local text,routeShort,questCue=academy.compactObjectiveText(voiceCooldown,serverNow,shielded,voiceActive)
 if questCue then text=(limited and "QUEST" or "VIEW QUEST").."\n"..questCue.."\n"..text
 elseif limited and routeShort then text="CLEAR\n"..routeShort
 elseif limited then
  local headline,detail=string.match(text,"([^\n]+)\n(.*)")
  local shortTitle=academy.shortCues[headline]
  local progress,seconds=detail:match("^(%d+/%d+) · (%d+s)$")
  if headline=="VIEW QUEST" and seconds then text=progress.."\n"..seconds
  elseif academy.guideSelection and (not data.activeQuest or academy.hideQuestHUD or academy.compactMarGuide()) then
   local routeStatus=({["Go forward"]="Ahead",["Ahead right"]="Fwd R",["Go right"]="Right",["Back right"]="Back R",
    ["Go back"]="Back",["Back left"]="Back L",["Go left"]="Left",["Ahead left"]="Fwd L",
    ["FOLLOW GUIDE"]="En route",["NO ROUTE"]="No route",["ARRIVED"]="Arrived"})[headline]
   local count=detail:match("^%d+/%d+")
   if headline=="AIM & SPEAK" and count then
    text="Clear "..count.."\nAim\nSpeak"
   else
    text="CLEAR\n"..(routeStatus or shortTitle or "Guide")
    if count then text..="\n"..count end
   end
  else
   local footer=detail:match("^[%d/]+") or ""
   local destination=not data.activeQuest and (data.training or "Rookie").."\n" or ""
   text=destination..(shortTitle or "GUIDE").."\n"..footer
  end
 end
 objective.Text=text
end
function academy.refreshMenuCaption(width,touch,gamepad)
 if gamepad==nil then gamepad=academy.gamepad end
 local narrow=width<74
 local menuText=narrow and "MENU" or gamepad and "MENU [Y/△]" or touch and "MENU" or "MENU [B]"
 if academy.starterGearReady then menuText..=narrow and "\nGEAR" or "\nGEAR READY" end
 shop.Text=menuText
 shop.TextSize=academy.starterGearReady and 11 or narrow and 12 or 14
end
function academy.trainingTopObjective(viewport,touch)
 local selection=academy.guideSelection
 if not (Config.CompactCity==true and not Config.ResonanceLayout and touch
  and viewport.X>=600 and viewport.Y>=280 and viewport.Y<315 and not data.activeQuest
  and academy.guideTarget and selection and selection.kind=="place" and selection.id=="training") then return false end
 local _,_,_,_,_,centerTracker=academy.trackerLayout(viewport,touch,160)
 return centerTracker==true
end
function academy.layoutObjectiveNav(viewport,touch,stacked,gamepad,trackerY)
 local w,h=viewport.X,viewport.Y
 local cross=touch and h>w and aimGui and aimGui.AbsolutePosition and aimGui.AbsolutePosition.Y+aimGui.AbsoluteSize.Y*.5-gui.AbsolutePosition.Y
 local x,y,width,height,canShare,centerTracker=academy.trackerLayout(viewport,touch,trackerY or 160,cross,data.activeQuest~=nil)
 -- Keep the shoulder lane clear without wrapping the longest quest step (243 px + padding).
 local phoneTracker=touch and w>=640 and w>h and not centerTracker and Config.CompactCity
 if phoneTracker and data.activeQuest and h<540 then
  width=math.min(width,262)
 elseif phoneTracker and not data.activeQuest and not academy.guideTarget then
  -- In short views 184 keeps 94 px for the two training lines after padding and Guide.
  width=math.min(width,math.floor(w/2)-x-84,h<540 and 184 or width)
 end
 if academy.touchActionRail and not centerTracker and y<h-99 and y+height>h-195 then
  width=math.min(width,academy.touchActionRail-x)
 end
 if academy.touchActionRail and w<448 and width>=196 and y+height<=h-95 then
  canShare=true
 end
 local tight=w<380
 -- Keep the action in the top rail when the full tracker has neither vertical
 -- clearance below the HUD nor enough width beside combat or stock controls.
 local shortDesktop=not touch and w>=480 and w<820 and h>=150
  and (h<210 or w<580 and h<228 or w<510 and h<312)
 local shortTouch=touch and (w>=448 and w<512 and h<346 or w>=310 and w<448 and h<294) and h>=239 and w>h
 local compact=stacked or shortDesktop or shortTouch or academy.phoneBossRail
 -- If neither lower lane can show route status and Clear, keep them in the top objective.
 local topFits=touch and w>=448 and w>h and h>=239 or not touch and w>=480 and w<820 and h>=150
 local city=Config.CompactCity==true and not Config.ResonanceLayout
 -- A fitted desktop tracker keeps the live quest step and deadline in view.
 local keepQuestTracker=data.activeQuest and not touch and h<315 and y+height<=h
  and (x+width<=w-274 or y+height<=h-102)
 local routeFallback=city and not compact and topFits and not canShare and not keepQuestTracker
  and not academy.guideLayout(viewport,touch,y)
 -- On short landscape phones, the borrowed guide card covers the trainer and player.
 local idlePhone=centerTracker and w>=660 and w<900 and h>=280 and h<315 and not data.activeQuest and not academy.guideTarget
 compact=city and (compact or routeFallback or academy.trainingTopObjective(viewport,touch) or idlePhone)
 academy.shortObjective=compact
 academy.routeRailFallback=routeFallback
 local narrowNav=stacked or tight or compact
 local menuWidth=compact and 45 or narrowNav and 50 or 74
 local passesWidth=compact and 52 or narrowNav and 60 or 64
 top.Position=UDim2.fromOffset(14,stacked and 0 or (touch or viewport.X<820) and 2 or 12)
 shop.Size=UDim2.fromOffset(menuWidth,touch and 46 or 36)
 academy.refreshMenuCaption(menuWidth,touch,gamepad)
 academy.passesToggle.Size=UDim2.fromOffset(passesWidth,(touch or compact) and 46 or 36)
 academy.passesToggle.Position=UDim2.fromOffset(menuWidth+6,0)
 academy.passesToggle.TextSize=narrowNav and 11 or 13
 local nextX=menuWidth+passesWidth+12
 local shortcutWidth=compact and 45 or narrowNav and 54 or 78
 questsToggle.Size=UDim2.fromOffset(shortcutWidth,touch and 46 or 36)
 questsToggle.Position=UDim2.fromOffset(nextX+(compact and 58 or 0),0)
 questsToggle.TextSize=narrowNav and 10 or 13
 academy.compactObjective.Position=UDim2.fromOffset(nextX,0)
 return x,y,width,height,canShare,centerTracker
end
academy.guideMenu=function(compact)
 local selection=academy.guideSelection
 if not selection or not academy.guideTarget then return end
 local revision=renderRevision
 local c=card(compact and 60 or 110)
 if compact then c.LayoutOrder=-2 end
 local target=academy.guideTarget
 local heading=label(c,(compact and "GUIDING\n" or "GUIDING: ")..target.label,
  UDim2.new(1,compact and -104 or -28,0,48),UDim2.fromOffset(14,6),14,gold)
 if compact then heading.TextTruncate=Enum.TextTruncate.AtEnd end
 button(c,"ClearGuide",compact and "CLEAR" or "CLEAR GUIDE",UDim2.fromOffset(compact and 76 or 140,44),
  compact and UDim2.new(1,-84,0,8) or UDim2.fromOffset(14,58),function()
   if not modal.Visible or revision~=renderRevision or academy.guideSelection~=selection then return end
   academy.clearGuide();render()
  end)
end
-- On landscape phones the left rail may have no room above touch controls.
function academy.portraitRail(w,h,touch)
 return touch and w>=310 and w<388 and h>=500
end
function academy.trackerLayout(viewport,touch,defaultY,cross,active)
 local w,h=viewport.X,viewport.Y
 -- One column below the 78px status card, one for the 64px shortcuts.
 -- Keep the centre free for aim even when the tester launcher is visible.
 if academy.portraitRail(w,h,touch) then
  return 14,148,math.min(w-100,242),active and 56 or 50,true
 end
 -- Reserve the 24px reticle, two pixels of clearance and a compact
 -- two-line target card above the portrait action cluster.
 if cross and defaultY<cross+14 and defaultY+50>cross-14 and math.ceil(cross+14)+50+38<=h-195 then
  defaultY=math.ceil(cross+14)
 end
 local canShare=touch and w>h and h>=315 and h<346 and w-274>=314 and defaultY+50<=h-102
 if touch and h>=239 and h<346 and w>h and not canShare then
  -- Keep the Guide target out of the stock movement frame and clear of Jump.
  local left,right=math.ceil(w*.4)+8,w-103
  local width=math.min(290,right-left)
  if width>=196 then
   return math.floor((left+right-width)/2),math.max(defaultY,h-91),width,60,true,true
  end
 end
 if not touch and h>=defaultY+68 and defaultY+50>h-102 then
  local width=math.min(290,w-274-8-16)
  if width>=212 then return 16,defaultY,width,60,true end
 end
 return 16,defaultY,290,50,canShare
end
academy.guideLayout=function(viewport,touch,trackedY)
 local w,h=viewport.X,viewport.Y
 if w>=230 and trackedY+118<h-(touch and 260 or 120) then
  return 16,trackedY+56,math.min(290,w-32),62,false
 end
 local left,right=264,w-182 -- retain space for the HUD and widest minimap
 local width=math.min(244,right-left)
 if h>=346 and width>=194 then
  return math.floor((left+right-width)/2),48,width,48,true
 end
end
function academy.questReward(data)
 if not data.quests then return end
 local current=Config.GetQuest(data.activeQuest)
 local function readyToClaim(quest)
  if not quest then return false end
  local available=quest==current or quest.retired==true or quest.menuAvailable==true or (data.availableQuests and data.availableQuests[quest.id])
  local progress=available and data.quests[quest.id]
  return progress and not progress.claimed and progress.progress>=quest.goal
 end
 if readyToClaim(current) then return current end
 for _,quest in ipairs(Config.Quests) do
  if readyToClaim(quest) then return quest end
 end
end
function academy.isPlayerQuest(quest)
 return quest and (quest.event=="ArenaAssist" or quest.event=="Underdog" or quest.event=="Evade")
end
function academy.starterCoinAction(data)
 if Config.ResonanceLayout then return end
 if academy.questReward(data) then return "claim" end
 local active=data.activeQuest
 local quest=Config.GetQuest(active)
 local openQuest=quest and not quest.retired and quest.coins>0
 local objective=openQuest and academy.NavigationCatalog.Resolve("quest",active,data)
 local pvpQuest=openQuest and academy.isPlayerQuest(quest)
 if objective and not pvpQuest then return "objective" end
 if not academy.NavigationCatalog.Resolve("place","gardens",data) then
  return objective and "objective" or nil
 end
 local canGuide=false
 local unlocked
 for _,id in ipairs({"garden","beach"}) do
  local quest=Config.GetQuest(id)
  local progress=(data.quests or {})[id]
  if quest and not quest.retired and not (progress and progress.claimed) then
   canGuide=true
   if not unlocked and (data.availableQuests or {})[id] then unlocked=id end
  end
 end
 if unlocked and (not active or pvpQuest) then return pvpQuest and "soloQuest" or "quest",unlocked end
 if canGuide and (not active or pvpQuest) then return "guide" end
 if objective then return "objective" end
end
local function menuKey()
 local fields
 if selected=="Home" then return "Home:"..tostring(data.level)..":"..tostring(data.xp)..":"..tostring(data.coins)..":"..tostring(data.sound) end
 if selected=="Screams" then fields={level=data.level,sound=data.sound,amplifier=data.amplifierEquipped,megaphone=data.megaphoneEquipped,signalDeck=data.signalDeckPass,gear=data.gearMultiplier,aura=data.aura,custom=data.customColor,customEquipped=data.useCustomColor,pass=data.spectrumPass,short=gui.AbsoluteSize.Y<440}
  fields.pveStance=data.pveStance
 elseif selected=="Quests" then fields={duel=data.hallCard,quests=data.quests,active=data.activeQuest,attempt=data.questAttempt,available=data.availableQuests,navigation=data.questNavigation,challenges=data.combatChallenges,level=data.level}
  fields.duelBlocker=data.hallDuelBlocker
  if Config.ResonanceLayout then fields.height=gui.AbsoluteSize.Y end
 elseif selected=="Rewards" then fields={day=math.floor(workspace:GetServerTimeNow()/86400),claim=p:GetAttribute("StagedDailySignalDay"),streak=p:GetAttribute("DailySignalStreak"),level=data.level,capXP=data.level==Config.MaxLevel-1 and data.xp or nil,testing=data.testSession,height=gui.AbsoluteSize.Y,width=gui.AbsoluteSize.X,mode=remotes:GetAttribute("DailySignalMode"),coins=data.coins,saving=data.savingAvailable,delayed=data.savingDelayed}
 elseif selected=="Style" then
  local starterAction,starterQuest=academy.starterCoinAction(data)
  fields={board=data.echoBoardPass,gearOwned=data.gearOwned,gearEquipped=data.gearEquipped,level=data.level,coins=data.coins,aura=data.aura,custom=data.customColor,customEquipped=data.useCustomColor,pass=data.spectrumPass,owned=data.amplifierOwned,equipped=data.amplifierEquipped,megaphoneOwned=data.megaphoneOwned,megaphoneEquipped=data.megaphoneEquipped,starterAction=starterAction,starterQuest=starterQuest}
  fields.pveStance=data.pveStance
 elseif selected=="Shop" then fields={testingPasses=data.testingPasses,speed=data.doubleSpeedPass,board=data.echoBoardPass,canBuySpeed=data.shop and data.shop.canBuyDoubleSpeed,canBuyBoard=data.shop and data.shop.canBuyEchoBoard,canBuyAura=data.shop and data.shop.canBuyAuraCollection,canBuyXP=data.shop and data.shop.canBuyDoubleXP,canUseXP=data.shop and data.shop.canSpendTimedXP,permanentXP=data.shop and data.shop.permanentXP,kit=data.styleKit,styles=data.premiumBeamPass,permanent=data.doubleXPPass,presets=data.loadoutsPass,finishers=data.finishersPass,auras=data.auraCollectionPass,maxLevel=data.level and data.level>=Config.MaxLevel,featureLayout=ShopUI.FeatureLayout(gui.AbsoluteSize.X,gui.AbsoluteSize.Y),spectrum=data.spectrumPass,movement=data.movementPass,encore=data.encorePass,afterimage=data.afterimagePass,cityGlow=data.cityGlowPass,signalDeck=data.signalDeckPass,cityCrest=data.cityCrestPass,pulseFrame=data.pulseFramePass,routeLights=data.routeLightsPass,harborBadge=data.harborBadgePass,sprintRibbon=data.sprintRibbonPass,inventory=data.shop and data.shop.inventory,ends=data.shop and data.shop.ends,ready=data.shop and data.shop.ready,saving=data.savingAvailable}
 elseif selected=="Settings" and academy.askCode then fields={prompt=true}
 elseif selected=="Records" then
  fields={revision=data.records and data.records.revision,scope=academy.recordScope or "visit",level=data.level,
   savingAvailable=data.savingAvailable,savingDelayed=data.savingDelayed,testSession=data.testSession}
 elseif selected=="Settings" then fields={music=p:GetAttribute("WorldMusicReady")==true,invites=academy.partyInvites,code=data.testCodeAvailable and not data.devAccess,short=gui.AbsoluteSize.Y<360,input=UIS.PreferredInput.Name,settings=data.settings,micStatus=mic.status,micEligible=mic.eligible,micPending=mic.checkPending,
  menuSize=academy.uiScale,applied=academy.appliedMenuScale,systemMotion=platformReducedMotion}
 elseif selected=="Map" then fields={level=data.level,height=gui.AbsoluteSize.Y,cityCrest=data.cityCrestPass,hallPortal=typeof(academy.hallPortalPosition)=="Vector3",quest=data.activeQuest,route=academy.guideSelection}
 else fields={} end
 if selected=="Shop" then
  fields.mastery=data.shop and data.shop.voiceMasteryPass
  fields.canBuyMastery=data.shop and data.shop.canBuyVoiceMastery
  fields.masteryLevel=data.level and data.level>=(Config.VoiceMasteryLevel or 50)
 end
 fields.menuWidth=academy.menuWidth
 return selected..":"..gui.AbsoluteSize.X..":"..content.Size.X.Offset..":"..tostring(academy.sidebarMenu==true)..":"..game:GetService("HttpService"):JSONEncode(fields)
end
render=function()
 if academy.arcadeOpen and selected=="Arcade" then return end
 if selected=="Screams" then
  subtitle.Text=data.level>=Config.MaxLevel and ("Level "..Config.MaxLevel.." • MAX LEVEL") or ("Level "..data.level.." • "..data.xp.." / "..data.xpNext.." XP")
 end
 local key=menuKey()
 if key==renderedMenuKey then return end
 local scroll=renderedTab==selected and content.CanvasPosition or Vector2.zero
 local returning=academy.recordRestore
 academy.recordRestore=nil
 if returning and returning.page==selected then scroll=returning.scroll end
 local sameTab=renderedTab==selected
 local restoreAction=sameTab and (selected=="Screams" or selected=="Settings" or selected=="Shop" or selected=="Map" or selected=="Style" or selected=="Rewards")
 local actionFocus
 local allowReading=selected=="Settings" or selected=="Shop" or selected=="Records"
 renderedMenuKey=key;renderedTab=selected;renderRevision+=1
 local revision=renderRevision
 -- Card callbacks belong to this visible render, not a later reopened panel.
 local makeButton=button
 local function button(parent,name,text,size,pos,callback,color)
  color=color or Color3.fromRGB(37,70,123)
  return makeButton(parent,name,text,size,pos,function(...)
   if clientDestroyed or not modal.Visible or revision~=renderRevision then return end
   return callback(...)
  end,color)
 end
 clearShop()
 academy.beamIllustration=nil
 if academy.clearWorldTravelFocus then academy.clearWorldTravelFocus() end
 mapDot=nil
 narrow=academy.sidebarMenu==true or (academy.menuWidth or gui.AbsoluteSize.X-24)<620
 if academy.gamepad and modal.Visible and not GuiService.MenuIsOpen then
  local focused=GuiService.SelectedObject
  -- Move focus before the selected card is destroyed and Roblox picks a neighboring tab.
  if focused and focused:IsDescendantOf(content) then
   local sameQuestGuide=sameTab and selected=="Quests" and (string.sub(focused.Name,1,6)=="Guide_" or focused.Name=="WorldTravel"
    or focused.Name=="CreditHelp" or string.sub(focused.Name,-4)=="Duel")
   if (restoreAction or sameQuestGuide or selected=="Records" and sameTab) and (focused:IsA("GuiButton") or allowReading and focused:IsA("Frame")) then actionFocus=focused.Name end
   if selected=="Records" then GuiService.SelectedObject=academy.homeButton
   else
    GuiService.SelectedObject=academy.compactMenu and selected~="Rewards" and academy.homeButton or tabs[selected]
   end
  end
 end
 for _,c in ipairs(content:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
 for name,b in pairs(tabs) do b.BackgroundColor3=name==selected and Color3.fromRGB(38,93,200) or Color3.fromRGB(30,48,80) end
 if academy.deck then
  local home=selected=="Home"
  academy.deck.root.Visible=home
  content.Visible=not home
  academy.homeButton.Visible=not home and selected~="Rewards"
  if academy.layoutRecordsHeader then academy.layoutRecordsHeader() end
  for _,tab in pairs(tabs) do tab.Visible=not home and selected~="Rewards" and not academy.compactMenu end
  if selected=="Arcade" then academy.openArcade();return end
  if home then
   title.Text=Config.ResonanceLayout and "RESONANCE HALL" or "NEXUS CITY"
   if academy.shortRecordsTitle then title.Text=Config.ResonanceLayout and "HALL" or "NEXUS" end
   if academy.homeTitleHidden then title.Text="" end
   subtitle.Text=""
   academy.deck:Progress(data,Config,sustainedControl and sustainedControl.holdSelected)
   if not sameTab then
    local previous=academy.returnTile
    academy.returnTile=nil
    academy.deck.root.CanvasPosition=previous and previous.scroll or Vector2.zero
    if academy.gamepad then GuiService.SelectedObject=previous and previous.button or academy.deck.first end
   end
   return
  end
 end
 if selected=="Shop" then
  title.Text="PASS SHOP";subtitle.Text="Permanent passes & 30-minute boosts"
  local function jump(to,source)
   local target=content:FindFirstChild(to)
   if not target then return end
   local origin=content.CanvasPosition.Y-content.AbsolutePosition.Y
   local offset=target.AbsolutePosition.Y+origin
   local windowHeight=content.AbsoluteWindowSize.Y
   local destination
   if academy.gamepad and not GuiService.MenuIsOpen and GuiService.SelectedObject==source then
    local candidate=target:FindFirstChild(to=="BoostsSection" and "BrowseSpectrumFeature" or "BrowseTimedBoosts")
    if candidate and candidate.Visible and candidate.Selectable and candidate.Interactable then
     destination=candidate
     local top=candidate.AbsolutePosition.Y+origin
     local minimum=math.min(top,top+candidate.AbsoluteSize.Y-windowHeight)
     offset=math.clamp(offset,minimum,top)
    end
   end
   local maximum=math.max(0,content.AbsoluteCanvasSize.Y-windowHeight)
   scroll=Vector2.new(0,math.clamp(offset,0,maximum))
   -- Roblox can scroll on selection, so apply the measured offset last.
   if destination then GuiService.SelectedObject=destination end
   content.CanvasPosition=scroll
  end
  shopUsed=true;ShopUI.Render(data,{player=p,access=academy.access,card=card,frame=frame,label=label,button=button,preview=function(key,variant)
    local preview=require(script.Parent:WaitForChild("PassPreview"))
    if not clientDestroyed and modal.Visible and selected=="Shop" and revision==renderRevision then
     preview.Show(gui,modal,key,variant,data)
    end
   end,info=info,jump=jump,guiService=GuiService,narrow=narrow,featureLayout=ShopUI.FeatureLayout(gui.AbsoluteSize.X,gui.AbsoluteSize.Y)},action)
 elseif selected=="Records" then
  title.Text=academy.compactMenu and "RECORDS" or "PERSONAL RECORDS"
  subtitle.Text="This visit & career"
  local scope=academy.recordScope or "visit"
  local first=academy.RecordsView.Draw(data,{card=card,frame=frame,label=label,button=button,
   width=academy.menuContentWidth(),hall=Config.ResonanceLayout~=nil,scope=scope,
   choose=function(nextScope)
    if nextScope==scope or (nextScope~="visit" and nextScope~="career") then return end
    academy.recordScope=nextScope
    renderedTab=nil;renderedMenuKey=nil;render()
   end})
  academy.recordFocus=first
  academy.homeButton.NextSelectionDown=first
  for _,name in {"RecordsVisit","RecordsCareer"} do
   local control=content:FindFirstChild(name,true)
   if control then control.NextSelectionUp=academy.homeButton end
  end
  if not sameTab then
   content.CanvasPosition=Vector2.zero
   if academy.gamepad and not GuiService.MenuIsOpen then GuiService.SelectedObject=first end
  end
 elseif selected=="Rewards" then
  title.Text="DAILY REWARDS";subtitle.Text="A chest every 7 claims"
  if academy.dailyRenderedSize~=gui.AbsoluteSize then scroll=Vector2.zero end
  academy.dailyRenderedSize=gui.AbsoluteSize
  academy.dailyRenderedDay=math.floor(workspace:GetServerTimeNow()/86400)
  academy.DailyRewards.Draw(content,frame,label,button,academy.DailySignalAmount,academy.dailyRenderedDay,p,remotes,action,data,Config.MaxLevel,gui.AbsoluteSize)
 elseif selected=="Screams" then
  title.Text="BEAM COLLECTION"
  if academy.shortRecordsTitle then title.Text="BEAMS" end
  local nextStyle,noStyleSoundEquipped,equippedStyle,currentStyle
  for _,style in ipairs(Config.Sounds) do
   if style.level>data.level and (not nextStyle or style.level<nextStyle.level) then nextStyle=style end
   if style.level<=data.level and (not currentStyle or style.level>currentStyle.level) then currentStyle=style end
   if sustainedRules and style.id==data.sound then
    equippedStyle=style
    noStyleSoundEquipped=not attackAudioSettings.FallbackForLevel(style.level)
   end
  end
  if sustainedRules then
   if academy.SoundCheckView then
    academy.SoundCheckView.Showcase(academy,Config,data,card,label,button,currentStyle,nextStyle,
     gui.AbsoluteSize.Y<440,p,sustainedControl,closeMenu,function() renderedMenuKey=nil;render() end,equippedStyle)
   else
    academy.beamIllustration=academy.BeamCollection.Draw(card,label,data.level,currentStyle,nextStyle,academy.beamColor(),academy.menuContentWidth(),gui.AbsoluteSize.Y<440)
   end
  end
  local milestone=card(noStyleSoundEquipped and 86 or 70)
  milestone.Name="BeamMilestone"
  if data.signalDeckPass==true then ShopUI.SignalDeckSkin(milestone) end
  local heading=sustainedRules and (Config.ResonanceLayout and "ARENA STANCE" or "PvE STANCE") or (nextStyle and "NEXT STYLE" or "BEAM STYLES")
  local detail=nextStyle and (nextStyle.name.." · Lv "..nextStyle.level) or "All unlocked"
  if sustainedRules then
   detail=not Config.ResonanceLayout and data.pveStance or "Standard"
  end
  local gearWidth=narrow and 92 or 112
  local textInset=gearWidth+38
  label(milestone,heading,UDim2.new(1,-textInset,0,19),UDim2.fromOffset(14,8),12,gold)
  label(milestone,detail,UDim2.new(1,-textInset,0,34),UDim2.fromOffset(14,28),15)
  button(milestone,"OpenBeamGear","VIEW GEAR",UDim2.fromOffset(gearWidth,44),UDim2.new(1,-gearWidth-14,.5,-22),function() toggleTab("Style") end)
  if noStyleSoundEquipped then
   label(milestone,"NOW · NO STYLE SOUND",UDim2.new(1,-textInset,0,16),UDim2.fromOffset(14,62),11,muted)
  end
  local maximum=Config.VoiceCombat.Stats(data.level,1,data.amplifierEquipped,data.megaphoneEquipped,data.gearMultiplier)
  local combatSummary=sustainedRules and string.format("Level %d  ·  %.1f max DPS",data.level,maximum.maxDps)
   or string.format("Level %d  ·  %d max damage",data.level,maximum.damage)
  local fitted=sustainedRules and (data.pveStance=="Focus" or data.pveStance=="Sweep")
  if fitted then
   combatSummary..=data.pveStance=="Focus" and "\nFocus · Longer, narrower beam in PvE" or "\nSweep · Shorter, wider beam in PvE"
  end
  if nextStyle then
   local nextStats=Config.VoiceCombat.Stats(nextStyle.level,1,false)
   local forecast=sustainedRules and string.format("%.1f max DPS",nextStats.maxDps) or (nextStats.damage.." damage")
   combatSummary..=string.format("\nLevel %d  ·  %d HP · %s",nextStyle.level,nextStats.health,forecast)
  end
  info(combatSummary,48)
  local styleHelp=sustainedRules and "Higher-level beams reach farther. New look every 10 levels. Pick any unlocked sound.\nMax DPS needs steady, full-power hits. Cover blocks beams."
   or "Higher-level beams reach farther and hit harder. Styles only change visuals. Low power reduces both. Cover blocks beams."
  info(styleHelp,52)
  for _,s in ipairs(Config.Sounds) do
   local c=card(sustainedRules and (narrow and 108 or 64) or (narrow and 150 or 76))
   if data.signalDeckPass==true then ShopUI.SignalDeckSkin(c) end
   local noStyleSound=sustainedRules and not attackAudioSettings.FallbackForLevel(s.level)
   label(c,s.name..(data.level>=s.level and ("  ·  Lv "..s.level) or "")..(noStyleSound and "\nNO STYLE SOUND" or ""),UDim2.new(1,narrow and -28 or -156,0,(narrow or sustainedRules) and 44 or 26),UDim2.fromOffset(14,8),17,gold)
   if not sustainedRules then
   label(c,s.description,UDim2.new(1,narrow and -28 or -158,0,narrow and 40 or 25),UDim2.fromOffset(14,narrow and 54 or 36),13)
   end
   local unlocked=data.level>=s.level
   local b=button(c,s.id,data.sound==s.id and "EQUIPPED" or unlocked and "EQUIP" or "LEVEL "..s.level,UDim2.fromOffset(116,44),UDim2.new(1,-130,0,sustainedRules and (narrow and 60 or 10) or (narrow and 102 or 16)),function() if unlocked then action:FireServer("EquipSound",s.id) end end)
   if not unlocked then b.TextColor3=muted;b.BackgroundTransparency=1;b.AutoButtonColor=false end
  end
 elseif selected=="Quests" and Config.ResonanceLayout then
  title.Text=Config.ResonanceTravel and "DUELS & TRAVEL" or "RESONANCE HALL";subtitle.Text="Duel at cyan spawn · Mic or Voice Mastery"
  local combat="PvP past the cyan line once your spawn shield ends."
  if Config.ResonanceTravel then
   local travelRow=academy.worldTravelButton(button,tabs.Quests)
   academy.hallDuelCard(button,tabs.Quests,travelRow)
   local route="Portal behind spawn · Cyan zone and travel unlock 10s after combat."
   local mode=Config.ResonanceTravelLinked and "" or " Preview stays in the Hall."
   info("OVERWORLD · Follow the Rookie Training sign."..mode.."\n"..route.."\n"..combat,70)
  else
   info(combat.."\n\nTRAINING LANDING\nFollow cyan signs. Take the return portal back.",82)
  end
 elseif selected=="Quests" then
  title.Text="QUESTS & COMBAT";subtitle.Text="One active quest at a time"
  local current=Config.GetQuest(data.activeQuest)
  local fromAttempt=data.questAttempt
  local reward=academy.questReward(data)
  local sea=Color3.fromRGB(106,235,213)
  local art=academy.RouteEmblems
  local function headline(c,id,state,text,margin,top,height,size)
   local inset=art and 36 or 0
   if art then art.quest(c,id,state,27,top+math.min(22,height/2),math.min(32,height+2)) end
   local heading=label(c,text,UDim2.new(1,-margin-inset,0,height),UDim2.fromOffset(14+inset,top),size,gold)
   heading.Font=Enum.Font.GothamBold
   if art then art.fitTitle(heading) end
  end
  local function measure(text,size,inset)
   local bounds=Vector2.new(math.max(1,academy.menuContentWidth()-inset-12),10000)
   return math.max(size+6,TextService:GetTextSize(text,size,Enum.Font.GothamMedium,bounds).Y+6)
  end
  local function track(c,done,goal,y)
   local rail=frame(c,"QuestProgress",UDim2.new(1,-28,0,5),UDim2.fromOffset(14,y),Color3.fromRGB(42,71,104))
   rail.BackgroundTransparency=1
   for i=1,goal do
    frame(rail,"Step"..i,UDim2.new(1/goal,-4,1,0),UDim2.new((i-1)/goal,2,0,0),
     done>=i and sea or Color3.fromRGB(57,91,124))
   end
  end
  if reward then
   local payout=data.level>=Config.MaxLevel and (reward.coins.." coins (base)")
    or string.format("%d coins · %d XP (base)",reward.coins,reward.xp)
   local textBounds=Vector2.new(math.max(1,academy.menuContentWidth()-166),10000)
   local nameHeight=math.max(19,TextService:GetTextSize(reward.name,15,Enum.Font.GothamMedium,textBounds).Y+2)
   local payoutHeight=math.max(16,TextService:GetTextSize(payout,12,Enum.Font.GothamMedium,textBounds).Y+2)
   local c=card(math.max(60,nameHeight+payoutHeight+18))
   c.Name="QuestReward";c.LayoutOrder=-2
   c.BackgroundColor3=Color3.fromRGB(14,65,73)
   if art and academy.menuContentWidth()>=440 then
    headline(c,reward.id,"ready",reward.name,158,8,nameHeight,14)
   else
    label(c,reward.name,UDim2.new(1,-158,0,nameHeight),UDim2.fromOffset(14,8),15,gold).Font=Enum.Font.GothamBold
   end
   label(c,payout,UDim2.new(1,-158,0,payoutHeight),UDim2.fromOffset(14,nameHeight+10),12,muted)
   local actionName=reward==current and not reward.retired and "ActiveQuestAction" or "ReadyQuestAction"
   button(c,actionName,"CLAIM",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,1),function()
    action:FireServer("ClaimQuest",reward.id)
   end)
  end
  if data.activeQuest and not (current and current.retired==true) and (not reward or current~=reward) then
   local activeId,attempt=data.activeQuest,data.questAttempt
   local target=academy.NavigationCatalog.Resolve("quest",activeId,data)
   local name=current and current.name or activeId
   local done=(data.quests[activeId] or {}).progress or 0
   local goal=current and current.goal or 1
   local step=(done.."/"..goal.."   ·   ")..(target and target.label or data.questStep or "Continue in the city")
   local head=math.max(46,measure(name,15,140))
   local detail=measure(step,14,28)
   local foot=math.max(46,measure("Abandon resets progress.",12,140))
   local c=card(head+detail+foot+40)
   c.Name="ActiveQuest";c.BackgroundColor3=Color3.fromRGB(15,54,77)
   headline(c,activeId,"active",name,140,6,head,academy.menuContentWidth()<390 and 13 or 15)
   button(c,"Guide_ResumeQuest","RESUME",UDim2.fromOffset(102,44),UDim2.new(1,-114,0,6),function()
    if target then academy.selectGuide("quest",activeId) end
    closeMenu()
   end,Color3.fromRGB(16,112,105))
   label(c,step,UDim2.new(1,-28,0,detail),UDim2.fromOffset(14,head+8),14,sea)
   track(c,done,goal,head+detail+14)
   label(c,"Abandon resets progress.",UDim2.new(1,-140,0,foot),UDim2.fromOffset(14,head+detail+28),12,muted)
   button(c,"ActiveQuestAction","ABANDON",UDim2.fromOffset(102,44),UDim2.new(1,-114,0,head+detail+28),function()
    action:FireServer("AbandonQuest",{id=activeId,attempt=attempt})
   end,Color3.fromRGB(65,57,83))
  elseif not reward and academy.NavigationCatalog.Resolve("place","training",data) then
   local trainer=data.training or "Rookie"
   local spec=Config.Progression.Challenges[1]
   local count=(data.combatChallenges or {})[spec.id] or 0
   local payout=data.level>=Config.MaxLevel and "Max level" or ("+"..Config.Progression.ChallengeXP(data.level).." XP")
   local line=count.."/"..spec.goal.." fighters   ·   "..payout
   local hint="Deal at least 10% per fighter. Dodge marked attacks."
   local head=math.max(48,measure("Training",15,156)+measure(line,13,156))
   local detail=measure(hint,13,28)
   local c=card(head+detail+38)
   c.Name="TrainingTask";c.BackgroundColor3=Color3.fromRGB(15,54,77)
   local inset=academy.menuContentWidth()>=370 and 50 or academy.menuContentWidth()>=306 and 38 or 28
   if art then art.quest(c,"training",nil,9+inset/2,8+head/2,inset) end
   local heading=label(c,"TRAINING",UDim2.new(1,-156-inset,0,23),UDim2.fromOffset(14+inset,6),academy.menuContentWidth()<355 and 14 or 17,gold)
   heading.Font=Enum.Font.GothamBlack
   if art then art.fitTitle(heading) end
   local compact=count.."/"..spec.goal.."  ·  "..payout
   label(c,academy.menuContentWidth()<420 and compact or line,UDim2.new(1,-156-inset,0,head-23),UDim2.fromOffset(14+inset,29),12,sea)
   button(c,"Guide_TrainingCourt","GUIDE TO "..string.upper(trainer),UDim2.fromOffset(130,44),UDim2.new(1,-140,0,8),function()
    academy.selectGuide("place","training");closeMenu()
   end,Color3.fromRGB(16,112,105)).TextSize=12
   track(c,count,spec.goal,head+12)
   label(c,hint,UDim2.new(1,-28,0,detail),UDim2.fromOffset(14,head+24),13)
  end
  academy.guideMenu()
  button(card(54),"CreditHelp",academy.creditOpen and "−   How credit works" or "+   How credit works",UDim2.new(1,-12,0,44),UDim2.fromOffset(6,5),function()
   academy.creditOpen=not academy.creditOpen
   renderedMenuKey=nil;render()
  end,Color3.fromRGB(28,52,85))
  if academy.creditOpen then
   for _,spec in ipairs(Config.Progression.Challenges) do
    local rewardText=data.level>=Config.MaxLevel and "MAX LEVEL · no XP awarded" or ("+"..Config.Progression.ChallengeXP(data.level).." XP on completion")
    info(spec.name.." · "..((data.combatChallenges or {})[spec.id] or 0).."/"..spec.goal.."\n"..rewardText.." · renews automatically",68)
   end
   info("For credit, deal 10%+ damage and stay no more than 20 levels above the tier.\nRookie 1–24 · Brawler 25–59 · Elite 60–100\nEach KO or assist counts once. PvP XP scales with damage. Weaker or repeat opponents pay less.")
  end
  local currentProgress=current and data.quests[current.id]
  local unfinished=current and not current.retired and not (currentProgress and (currentProgress.claimed or currentProgress.progress>=current.goal))
  local combatEvents={Crowd=true,Evade=true,Underdog=true,PracticeBeam=true,ArenaAssist=true,Soccer=true}
  local questGroups={{title="NO MIC NEEDED",combat=false},
   {title=sustainedControl and sustainedControl.voiceMastery and "COMBAT  ·  Hold or mic" or "COMBAT  ·  Mic required for PvP",combat=true}}
  for _,group in ipairs(questGroups) do
   local headingShown=false
   for _,q in ipairs(Config.Quests) do
    if (combatEvents[q.event]==true)~=group.combat then continue end
    local v=data.quests[q.id] or {progress=0}
    if q.retired==true and (v.claimed or v.progress<q.goal) then continue end
    local available=q.retired==true or q.menuAvailable==true or (data.availableQuests and data.availableQuests[q.id])
    if q.hidden and not available then continue end
    if not headingShown then info(group.title,50);headingShown=true end
    local restarting=available and not v.claimed and v.progress>0 and v.progress<q.goal and data.activeQuest~=q.id
    local switching=unfinished and q~=current and available and not q.retired and not v.claimed and v.progress<q.goal
    local description=q.retired==true and "Earned reward available." or q.description
    if switching then description..="\n\nReplaces "..current.name..". Unfinished progress resets." end
    if restarting then description..="\n\nRestarting resets this unfinished progress." end
    if not available then description..="\nTalk to "..(q.giver or "a resident") end
    local focused=q.id==academy.menuQuestFocus
    local focusedStart=focused and q~=current and available and not v.claimed and v.progress<q.goal
    local canGuide=not focusedStart and academy.NavigationCatalog.Resolve("quest",q.id,data)~=nil
    local headerGuide=narrow and focused and q==current and canGuide
    local headerAction=headerGuide or narrow and focusedStart
    local contentWidth=academy.menuContentWidth()-8
    local nameMargin=narrow and not headerAction and 28 or 158
    local textWidth=math.max(1,contentWidth-(narrow and 28 or 158))
    local nameHeight=math.max(26,TextService:GetTextSize(q.name,17,Enum.Font.GothamMedium,Vector2.new(math.max(1,contentWidth-nameMargin),10000)).Y+4)
    local descriptionHeight=math.max(28,TextService:GetTextSize(description,13,Enum.Font.GothamMedium,Vector2.new(textWidth,10000)).Y+8)
    local descriptionY=math.max(12+nameHeight,headerAction and 56 or 0)
    local rewardY=descriptionY+descriptionHeight+5
    local actionY=headerAction and 6 or narrow and rewardY+34 or 32
    local guideToMar=not available and (q.id=="garden" or q.id=="beach") and academy.NavigationCatalog.Resolve("place","gardens",data)~=nil
    local contact=not available and (q.id=="delivery" and "pau" or q.id=="sprint" and "runner")
    local stop=contact and academy.residentStops and academy.residentStops[contact]
    local guideToStop=stop and academy.NavigationCatalog.Resolve("place",stop.area,data)
    local height=math.max(canGuide and 164 or 150,rewardY+35)
    if narrow then
     height=headerAction and rewardY+36 or actionY+(canGuide and 106 or 54)
    end
    local c=card(height)
    if q.id==academy.menuQuestFocus and not (academy.sidebarMenu and q==reward) then c.LayoutOrder=-1 end
    local badge=v.claimed and "done" or not available and "locked" or v.progress>=q.goal and "ready" or q==current and "active"
    c.BackgroundColor3=badge=="done" and Color3.fromRGB(25,54,61) or badge=="active" and Color3.fromRGB(15,54,77)
     or badge=="ready" and Color3.fromRGB(57,51,48) or badge=="locked" and Color3.fromRGB(23,37,61) or Color3.fromRGB(24,45,78)
    local compactHeader=headerAction and contentWidth<360
    if compactHeader then
     label(c,q.name,UDim2.new(1,-nameMargin,0,nameHeight),UDim2.fromOffset(14,8),16,gold).Font=Enum.Font.GothamBold
    else
     headline(c,q.id,badge,q.name,nameMargin,8,nameHeight,contentWidth<365 and 15 or 17)
    end
    label(c,description,UDim2.new(1,narrow and -28 or -158,0,descriptionHeight),UDim2.fromOffset(14,descriptionY),13)
    local x=compactHeader and 43 or 14
    if compactHeader and art then art.quest(c,q.id,badge,24,rewardY+15,26) end
    label(c,v.progress.."/"..q.goal,UDim2.fromOffset(35,28),UDim2.fromOffset(x,rewardY+1),13,muted).Font=Enum.Font.GothamBold
    local xp=label(c,data.level>=Config.MaxLevel and "MAX" or "+"..q.xp.." XP",UDim2.fromOffset(74,24),UDim2.fromOffset(x+36,rewardY+3),12,sea)
    local coins=label(c,"+"..q.coins.." coins",UDim2.fromOffset(math.min(90,contentWidth-x-122),24),UDim2.fromOffset(x+116,rewardY+3),12,gold)
    if art then art.reward(xp,false);art.reward(coins,true) end
    if not headerGuide then
     local choice=button(c,q.id,guideToMar and "GUIDE TO MAR" or guideToStop and "FIND "..string.upper(stop.short) or not available and "MEET NPC" or v.claimed and "CLAIMED" or v.progress>=q.goal and "CLAIM" or data.activeQuest==q.id and "ACTIVE" or switching and "SWITCH" or restarting and "RESTART" or "ACCEPT",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,actionY),function()
      if guideToMar then academy.selectGuide("mar","gardens");closeMenu();return end
      if guideToStop then academy.selectGuide(contact,stop.area);closeMenu();return end
      if available and not v.claimed then
       if v.progress>=q.goal then action:FireServer("ClaimQuest",q.id)
       elseif data.activeQuest~=q.id then action:FireServer("AcceptQuest",{id=q.id,fromAttempt=fromAttempt}) end
      end
     end)
     choice.TextSize=12
     if not (guideToMar or guideToStop) and (not available or v.claimed or q==current and v.progress<q.goal) then
      choice.Selectable=false;choice.Interactable=false;choice.BackgroundTransparency=.65
     end
    end
    if canGuide then
     button(c,"Guide_"..q.id,"GUIDE",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,headerGuide and actionY or actionY+52),function()
      academy.selectGuide("quest",q.id);closeMenu()
     end)
    end
   end
  end
 elseif selected=="Style" then
  title.Text="GEAR & BEAM COLOR";subtitle.Text=Config.ResonanceLayout and "Earn coins in PvP" or "Train or quest for coins"
  if academy.shortRecordsTitle then title.Text="GEAR" end
  local selectedGear=Config.Gear.Selected(data)
  local sidebarGear=academy.sidebarMenu==true
  local compactGear=not sidebarGear and narrow and gui.AbsoluteSize.X>=500
  if sustainedRules then academy.gearPreview:Begin(data.level,Config.Gear.Multiplier(data),data.pveStance) end
  local function gearCard(item,starter)
   local owned=Config.Gear.Owned(data,item.id)
   local locked=data.level<item.level
   local remaining=owned and 0 or math.max(0,item.price-data.coins)
   local canAct=not locked and remaining==0
   local equipped=selectedGear and selectedGear.id==item.id
   local canBuy=canAct and not owned
   local starterGuidance=starter and not canAct and not academy.hasStrongerGear(data,item)
   local coinAction=starterGuidance and not locked and remaining>0 and academy.starterCoinAction(data) or nil
   local shortfall="NEED "..remaining.." COINS"
   local stateText=locked and ("LEVEL "..item.level) or equipped and "UNEQUIP" or owned and "EQUIP"
    or coinAction=="claim" and ("VIEW REWARDS\n"..shortfall) or coinAction=="guide" and ("GUIDE TO MAR\n"..shortfall)
    or coinAction=="objective" and ("GUIDE QUEST\n"..shortfall)
    or coinAction=="quest" and ("VIEW QUEST\n"..shortfall)
    or coinAction=="soloQuest" and ("SOLO QUEST\n"..shortfall)
    or remaining>0 and shortfall or ("BUY & EQUIP\n"..item.price.." COINS")
   local compare=sustainedRules and not locked
   local stacked=compare and academy.menuContentWidth()<470
   local wide=sustainedRules and not narrow
   local header=wide and 64 or sidebarGear and 96 or compactGear and 72 or narrow and 116 or 82
   local c=card(header+(compare and (stacked and 82 or 52) or 0))
   local left=wide and 98 or sidebarGear and 12 or 15
   if wide then
    local tile=frame(c,"Power",UDim2.fromOffset(78,48),UDim2.fromOffset(10,8),Color3.fromRGB(27,64,116))
    local power=label(tile,Config.Gear.PowerLabel(item),UDim2.fromOffset(78,26),UDim2.fromOffset(0,2),22,gold)
    power.Font=Enum.Font.GothamBlack;power.TextXAlignment=Enum.TextXAlignment.Center
    label(tile,"BEAM POWER",UDim2.fromOffset(72,16),UDim2.fromOffset(6,28),10,Color3.fromRGB(168,224,255)).Font=Enum.Font.GothamBold
   end
   local heading=label(c,string.upper(item.name),UDim2.new(1,-left-(sidebarGear and 130 or 153),0,wide and 22 or sidebarGear and 38 or compactGear and 20 or narrow and 44 or 28),
    UDim2.fromOffset(left,6),sidebarGear and (gui.AbsoluteSize.X<480 and 12 or 14) or 16,gold)
   if sustainedRules then heading.Font=wide and Enum.Font.GothamBlack or Enum.Font.GothamBold end
   local status=equipped and "Equipped · " or owned and "Owned · " or not canBuy and (item.price.." coins · ") or ""
   local detail=(wide and ("Lv "..item.level.." · ") or Config.Gear.BonusLabel(item).."\n")..status.."Wallet: "..data.coins
   if starterGuidance then
    detail..=Config.ResonanceLayout and "\nEarn coins from PvP KOs" or coinAction=="claim" and "\nClaim coins in Quests" or coinAction=="guide" and "\nEarn coins with Mar's quests" or coinAction=="objective" and "\nFollow your current quest" or coinAction=="quest" and "\nOpen an unlocked quest" or coinAction=="soloQuest" and "\nSolo option for earning coins" or "\nEarn coins from training or quests"
   end
   label(c,detail,UDim2.new(1,wide and -254 or (sidebarGear or narrow and not compactGear) and -28 or -170,0,wide and 32 or sidebarGear and 44 or compactGear and 42 or 48),
    UDim2.fromOffset(left,wide and 28 or sidebarGear and 50 or compactGear and 26 or narrow and 57 or 34),sidebarGear and 12 or 13)
   if compare then
    local lower=selectedGear and selectedGear.bonus>item.bonus
    local after=equipped and 1 or 1+item.bonus
    local accent=(equipped or lower) and Color3.fromRGB(255,184,116) or Color3.fromRGB(99,244,201)
    local band=frame(c,"GearComparison",UDim2.new(1,-20,0,stacked and 74 or 46),UDim2.fromOffset(10,header),Color3.fromRGB(11,23,48))
    local meter=label(band,"",UDim2.new(stacked and 1 or 0,stacked and -20 or 84,0,stacked and 21 or 46),UDim2.fromOffset(6,0),11,Color3.fromRGB(140,196,255))
    meter.Font=Enum.Font.GothamBold
    local function column(second,color)
     local y=second and 47 or 21
     local x=second and .5 or 0
     local inset=second and 42 or 92
     local key=label(band,"",stacked and UDim2.fromOffset(64,26) or UDim2.new(.5,-54,0,18),
      stacked and UDim2.fromOffset(10,y) or UDim2.new(x,inset,0,4),11,color)
     key.Font=Enum.Font.GothamBold
     local stat=label(band,"",stacked and UDim2.new(1,-81,0,26) or UDim2.new(.5,-48,0,23),
      stacked and UDim2.fromOffset(74,y) or UDim2.new(x,inset,0,19),stacked and (sidebarGear and 10 or 12) or 14,color)
     stat.Font=second and Enum.Font.GothamBold or Enum.Font.GothamMedium
     return key,stat
    end
    local now,stats=column(false,Color3.fromRGB(213,225,255))
    local result,estimate=column(true,accent)
    academy.gearPreview:Bind({meter=meter,stacked=stacked,now=now,stats=stats,result=result,estimate=estimate,
     multiplier=after,starter=equipped or item.id=="Megaphone",caption=equipped and "WITHOUT" or lower and "LOWER" or "WITH"})
   end
   local buttonWidth=sidebarGear and 112 or 135
   local control
   control=button(c,item.id,stateText,UDim2.fromOffset(buttonWidth,44),UDim2.new(1,-buttonWidth-14,0,(sidebarGear or narrow) and 6 or wide and 10 or 18),function(input)
    if canAct then
     action:FireServer("Gear",{id=item.id,intent=canBuy and "buy" or equipped and "unequip" or "equip"});return
    end
    local currentAction,questId=academy.starterCoinAction(data)
    if coinAction and currentAction==coinAction then
     if coinAction=="claim" then
      local focusClaim=input and input.UserInputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control
      toggleTab("Quests",true)
      if focusClaim and not GuiService.MenuIsOpen and GuiService.SelectedObject==tabs.Quests then
       local reward=academy.questReward(data)
       local active=reward and reward.id==data.activeQuest and not reward.retired
       local claim=reward and content:FindFirstChild(active and "ActiveQuestAction" or "ReadyQuestAction",true)
       if claim and claim:IsA("GuiButton") and claim.Text=="CLAIM" and claim.Visible and claim.Selectable and claim.Interactable then
        GuiService.SelectedObject=claim
       end
      end
     elseif coinAction=="objective" then academy.selectGuide("quest",data.activeQuest);closeMenu()
     elseif coinAction=="quest" or coinAction=="soloQuest" then
      local focusQuest=input and input.UserInputType.Name:match("^Gamepad%d+$") and GuiService.SelectedObject==control
      toggleTab("Quests",true,questId)
      if focusQuest and not GuiService.MenuIsOpen and GuiService.SelectedObject==tabs.Quests then
       local decision=content:FindFirstChild(questId,true)
       if decision and decision:IsA("GuiButton") and decision.Visible and decision.Selectable and decision.Interactable
        and (decision.Text=="ACCEPT" or decision.Text=="SWITCH" or decision.Text=="RESTART") then
        GuiService.SelectedObject=decision
       end
      end
     else academy.selectGuide("mar","gardens");closeMenu() end
    end
   end)
   if canAct or coinAction then
    control.BackgroundColor3=canBuy and gold or Color3.fromRGB(40,92,190)
    if canBuy then control.TextColor3=Color3.fromRGB(15,29,56) end
   end
   control.TextSize=sidebarGear and 11 or 13
   control.Interactable=canAct or coinAction~=nil
   if not control.Interactable then control.TextColor3=muted end
  end
  local starter=Config.Gear.Get("Megaphone")
  local nextUpgrade=academy.nextGearUpgrade
  if nextUpgrade then gearCard(nextUpgrade,false) end
  if starter then gearCard(starter,true) end
  if sustainedRules and data.pveStance and not Config.ResonanceLayout then
   if selectedGear and selectedGear.id~="Megaphone" then
    info("For Focus or Sweep, use the Academy Megaphone or unequip gear.",narrow and 92 or 66)
   else
    academy.gearPreview:Stances(card,button,label,action,narrow,academy.menuContentWidth())
   end
  end
  if academy.quickSlots then academy.quickSlots:Draw(card,button,label) end
  if sustainedRules then
   info("Gear boosts active beams up to 100%. Damage assumes 4s of contact.\nLAST = recent voice · DEMO = 50% power",58)
  end
  shopUsed=true;ShopUI.ColorMixer(data,{card=card,frame=frame,label=label,button=button},action)
  if not sustainedRules then
   info("Equip one item. It boosts range and damage once your voice triggers an attack, up to full power.",58)
  end
  for _,item in ipairs(Config.Gear.Items) do
   if item~=starter and item~=nextUpgrade then gearCard(item,false) end
  end
  local base=card(76)
  label(base,"YELLOW BASE",UDim2.new(1,-158,0,48),UDim2.fromOffset(15,10),17,Config.Auras.Gold)
  button(base,"BaseColor",data.aura=="Gold" and not data.useCustomColor and "EQUIPPED" or "USE YELLOW",UDim2.fromOffset(126,44),UDim2.new(1,-140,0,16),function() action:FireServer("SetAura","Gold") end)
  if data.aura~="Gold" and not data.useCustomColor then
   info("Switching to yellow permanently replaces "..data.aura..".")
  end
 elseif selected=="Map" and Config.CompactCity and academy.routeLayout() then
  title.Text="CITY MAP"
  subtitle.Text="Choose a destination"
  local travel=academy.worldTravelButton(button,tabs.Map)
  local restore=academy.clearWorldTravelFocus
  local anchor=tabs.Map.Visible and tabs.Map or academy.homeButton
  academy.clearWorldTravelFocus=function()
   if restore then restore() end
   anchor.NextSelectionDown=nil
   academy.clearWorldTravelFocus=nil
  end
  mapDot=academy.RouteBoard.Draw(academy,data,CityMap,{
   height=modal.Size.Y.Offset+content.Size.Y.Offset-2,card=card,button=button,frame=frame,label=label,
   tab=anchor,playerGui=playerGui,gui=GuiService,close=closeMenu,crest=ShopUI.CityCrestSkin,player=p,
   redraw=function() renderedMenuKey=nil;render() end,
   alive=function() return modal.Visible and revision==renderRevision end,
  },academy.routeLayout(),travel)
  CityMap.update(mapDot,p.Character and p.Character:FindFirstChild("HumanoidRootPart"))
 -- Archived city and exceptionally small windows use a linear list. Never
 -- overlap map targets or shrink the controls to fit at high UI scale.
 elseif selected=="Map" then
  title.Text="OVERWORLD"
  subtitle.Text="Routes & travel"
  local travel=academy.worldTravelButton(button,tabs.Map)
  local routeOnTop=Config.CompactCity~=false and academy.sidebarMenu and academy.guideTarget~=nil
  if routeOnTop then academy.guideMenu(true) end
  local routes={}
  for _,id in ipairs({"training","hall_portal"}) do
   local destination=academy.resolveGuide("place",id)
   if destination then
    local destinationCard=card(narrow and 106 or 70)
    table.insert(routes,destinationCard)
    local routeLabel=label(destinationCard,destination.label,UDim2.new(1,narrow and -28 or -160,0,44),UDim2.fromOffset(14,8),14,gold)
    if academy.RouteEmblems then academy.RouteEmblems.card(destinationCard,routeLabel,id) end
    local selection=academy.guideSelection
    local isGuiding=selection and selection.kind=="place" and selection.id==id
    button(destinationCard,"GuidePlace_"..id,isGuiding and "CLEAR" or "GUIDE",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,narrow and 54 or 13),function()
     if isGuiding then
      local current=academy.guideSelection
      if current and current.kind=="place" and current.id==id then academy.clearGuide() end
      render()
     else
      academy.selectGuide("place",id);closeMenu()
     end
    end)
   end
  end
  local height=300
  -- Measure before AbsoluteWindowSize catches up. Reserve a separate travel row on narrow cards.
  local room=modal.Size.Y.Offset+content.Size.Y.Offset
  local width=academy.menuContentWidth()-8
  local crest=data.cityCrestPass==true and Config.CompactCity and not Config.ResonanceLayout
  local budget=room-(crest and 30 or 0)-(width<580 and travel and 72 or 0)
  local compact=budget<(width>=580 and 300 or 258)
  if not compact then height=math.min(height,budget) end
  local c=card(height)
  if crest then
   c.Size=UDim2.new(1,-8,0,height+30);c.Name="CityCrestMap"
   ShopUI.CityCrestSkin(c,{frame=frame,label=label})
  end
  local holder=frame(c,"MapHolder",UDim2.new(1,-26,1,-26),UDim2.fromOffset(13,13));holder.BackgroundTransparency=1
  if crest then holder.Size=UDim2.new(1,-26,1,-56);holder.Position=UDim2.fromOffset(13,43) end
  mapDot=CityMap.create(holder)
  if academy.RouteEmblems then academy.RouteEmblems.map(mapDot,CityMap,academy.hallPortalPosition,academy.resolveGuide("place","training")) end
  local split=width>=580 and not compact
  local function dock(row,parent,x,y)
   row.Parent=parent
   row.Size=UDim2.new(1,-x-8,0,row.Size.Y.Offset)
   row.Position=UDim2.fromOffset(x,y)
  end
  if split then
   c.LayoutOrder=-1
   holder.Size=UDim2.fromOffset(270,274)
   local top=crest and 40 or 10
   local heading=label(c,"QUICK ROUTES",UDim2.new(1,-312,0,22),UDim2.fromOffset(306,top),16,gold)
   heading.Font=Enum.Font.GothamBlack
   label(c,"Gold: you   /   Red: PvP\nNumbers: places   /   L: training   /   B: boss",UDim2.new(1,-312,0,36),UDim2.fromOffset(306,top+22),12)
   local y=top+60
   if travel then dock(travel,c,292,y);y+=64 end
   for _,row in ipairs(routes) do dock(row,c,292,y);y+=74 end
  elseif compact and not routeOnTop and ((width>=360 and room>=100) or (width>=235 and room>=166)) then
   -- The small overview shows territory and position. Keep all readable pins on the detailed map below.
   local slim=width<360
   local h=slim and math.min(144,room-72) or math.min(180,room-2)
   local summary=card(h);summary.LayoutOrder=-1
   local inset=math.min(h,width-(slim and 124 or 236))
   local preview=frame(summary,"MapOverview",UDim2.fromOffset(inset-14,h-14),UDim2.fromOffset(7,7))
   preview.BackgroundTransparency=1
   mapDot.overview=CityMap.overview(preview)
   local y=math.max(1,math.floor((h-(slim and 88 or 101))/2))
   local colors=slim and "Gold: you\nRed: PvP\nViolet: boss" or "Gold: you  /  Red: PvP  /  Violet: boss"
   local key=label(summary,colors,UDim2.new(1,-inset-16,0,slim and 48 or 19),UDim2.fromOffset(inset+6,y),width>=480 and 14 or 11,gold)
   key.Font=Enum.Font.GothamBold
   label(summary,"Scroll for guides and the full map",UDim2.new(1,-inset-16,0,slim and 36 or 20),UDim2.fromOffset(inset+6,y+(slim and 49 or 20)),width>=480 and 13 or 11)
   if travel and not slim then dock(travel,summary,inset-4,y+39) end
  elseif not routeOnTop then
   c.LayoutOrder=-1
  end
  CityMap.update(mapDot,p.Character and p.Character:FindFirstChild("HumanoidRootPart"))
  if not split then info(CityMap.mapHelp,64) end
  if CityMap.places then
   local columns=width>=536
   local function legend(title,lines,color)
    local w=columns and math.floor((width-36)/2) or width-24
    local rows=0
    for _,line in ipairs(lines) do
     rows+=math.max(20,TextService:GetTextSize(line,13,Enum.Font.GothamMedium,Vector2.new(w,1000)).Y+4)
    end
    return {title=title,lines=lines,color=color,height=rows+38,width=w}
   end
   local places=legend("PLACES & TRAINING",CityMap.places,Color3.fromRGB(126,229,237))
   local bosses=legend("BOSSES · REWARD LEVEL",CityMap.encounters,Color3.fromRGB(219,177,255))
   local list=card(columns and math.max(places.height,bosses.height) or places.height+bosses.height)
   for _,group in ipairs({places,bosses}) do
    local x=columns and group==bosses and places.width+24 or 12
    local y=not columns and group==bosses and places.height or 0
    label(list,group.title,UDim2.fromOffset(group.width,22),UDim2.fromOffset(x,y+5),14,group.color).Font=Enum.Font.GothamBold
    local row=label(list,table.concat(group.lines,"\n"),UDim2.fromOffset(group.width,group.height-32),UDim2.fromOffset(x,y+30),13)
    row.TextYAlignment=Enum.TextYAlignment.Top;row.LineHeight=1.32
   end
  else info(CityMap.legend,CityMap.legendHeight) end
  info(CityMap.activityHelp,86)
  if Config.CompactCity~=false then
  if not routeOnTop then academy.guideMenu() end
  info("Fight any boss. Rewards start at its listed level. No rewards in test sessions.",90)
  if academy.partyWorld then
   local medals=card(60)
   button(medals,"MasteryBook","BOSS MASTERY  ·  WEEKLY TRIO",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,8),
    function() academy.openParty(true) end)
  end
  for _,boss in ipairs(academy.BossCatalog.Entries) do
   local c=card(narrow and 112 or 72)
   label(c,boss.name.." · REWARDS LV "..boss.level.."+",UDim2.new(1,narrow and -28 or -160,0,48),UDim2.fromOffset(14,6),14,gold)
   button(c,"GuideBoss_"..boss.id,"GUIDE",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,narrow and 60 or 14),function() academy.selectGuide("boss",boss.id);closeMenu() end)
  end
  for _,place in ipairs(academy.NavigationCatalog.Places) do
   if place.id=="training" then continue end
   local c=card(70)
   label(c,place.label,UDim2.new(1,-160,0,50),UDim2.fromOffset(14,10),14)
   button(c,"GuidePlace_"..place.id,"GUIDE",UDim2.fromOffset(116,44),UDim2.new(1,-130,0,13),function() academy.selectGuide("place",place.id);closeMenu() end)
  end
  end
 elseif selected=="Settings" and academy.askCode then
  title.Text="TEST TOOLS";subtitle.Text="Early access · This server only"
  scroll=Vector2.zero
  academy.testAccessCard(button)
 else
  title.Text="SETTINGS & CONTROLS";subtitle.Text=""
  local access=academy.access
  if access and academy.focusMicRetry then access.page="Controls" end
  local function showPage(page,key)
   if GuiService.MenuIsOpen or not modal.Visible then return end
   if page~="Controls" and mic.phase then mic:CancelCalibration() end
   access.page=page
   if academy.gamepad and key then GuiService.SelectedObject=content:FindFirstChild(key,true) end
   renderedMenuKey=nil
   content.CanvasPosition=Vector2.zero
   render()
  end
  local width=academy.menuContentWidth()-8
  local tight=gui.AbsoluteSize.Y<360 and width>=440
  local chip=width<350 and 84 or 112
  local helpSize=width>=540 and not tight and 13 or 12
  if access then
   helpSize+=access.text=="Largest" and 4 or (access.text=="Large" or academy.gamepad) and 2 or 0
   if width>=560 then chip=144 end
  end
  if academy.partyWorld then
   local invites=academy.partyInvites or 0
   local keyboard=UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
   local party=card(64);party.Name="BossParty"
   local accent=invites>0 and gold or Color3.fromRGB(102,225,216)
   local heading=label(party,"BOSS PARTY",UDim2.fromOffset(width-chip-34,22),UDim2.fromOffset(13,9),14,accent)
   heading.Font=Enum.Font.GothamBlack
   local tip=academy.rallyRequest and ("Rally · "..academy.rallyRequest)
    or invites>0 and (invites==1 and "1 invite waiting" or invites.." invites waiting") or "1–4 players · PvE only"
   label(party,tip,UDim2.fromOffset(width-chip-34,22),UDim2.fromOffset(13,31),12,muted)
   local open=button(party,"OpenParty",keyboard and "OPEN [P]" or "OPEN",UDim2.fromOffset(chip,44),
    UDim2.new(1,-chip-12,0,10),function() academy.openParty() end,accent)
   open.TextColor3=dark;open.TextSize=14
  end
  local group,y
  local function section(name,heading,tip,accent)
   y=tight and 24 or 32
   if width>=360 then
    y=math.max(y,TextService:GetTextSize(tip,helpSize,Enum.Font.GothamMedium,Vector2.new(width-148,1000)).Y+6)
   end
   group=card(y);group.Name=name
   label(group,heading,UDim2.new(1,-26,0,y),UDim2.fromOffset(13,0),14,accent).Font=Enum.Font.GothamBlack
   if width>=360 then
    local hint=label(group,tip,UDim2.new(1,-148,0,y),UDim2.fromOffset(134,0),helpSize,muted)
    hint.TextXAlignment=Enum.TextXAlignment.Right
   end
  end
  -- Refresh dependent labels in place so toggling audio keeps focus and scroll.
  local refreshWhen={}
  local function setting(name,caption,hint,read,change,dependsOn)
   local available=width-chip-36
   local hintHeight=TextService:GetTextSize(hint,helpSize,Enum.Font.GothamMedium,Vector2.new(available,1000)).Y
   local point=math.max(width<350 and 13 or 15,helpSize)
   local headline=math.max(20,TextService:GetTextSize(caption,point,Enum.Font.GothamBold,Vector2.new(available,1000)).Y+2)
   local h=math.max(tight and 52 or 62,hintHeight+headline+12)
   local top=y+math.floor((h-hintHeight-headline)/2)
   label(group,caption,UDim2.fromOffset(available,headline),UDim2.fromOffset(13,top),point).Font=Enum.Font.GothamBold
   label(group,hint,UDim2.fromOffset(available,hintHeight+2),UDim2.fromOffset(13,top+headline),helpSize,muted)
   local control
   local function refresh()
    local value=read()
    local off=value=="OFF" or value=="0%" or value=="MUTED"
    control.Text=value
    control.TextColor3=off and white or dark
    control.BackgroundColor3=off and Color3.fromRGB(50,73,111) or value=="LOW" and gold or Color3.fromRGB(102,225,216)
   end
   control=button(group,name,"",UDim2.fromOffset(chip,44),UDim2.new(1,-chip-12,0,y+math.floor((h-44)/2)),function()
    if GuiService.MenuIsOpen then return end
    change();refresh()
    if refreshWhen[name] then refreshWhen[name]() end
   end)
   if dependsOn then refreshWhen[dependsOn]=refresh end
   control.TextSize=width<350 and 12 or 14
   refresh()
   y+=h
   group.Size=UDim2.new(1,-8,0,y+(tight and 0 or 4))
  end
  section("AudioSettings","AUDIO","Select to change",Color3.fromRGB(115,231,245))
  if p:GetAttribute("WorldMusicReady")==true then
   setting("WorldMusic","Music","This visit",function() return p:GetAttribute("WorldMusicLevel") or "LOW" end,function()
    local mode=p:GetAttribute("WorldMusicLevel") or "LOW"
    p:SetAttribute("WorldMusicLevel",mode=="LOW" and "NORMAL" or mode=="NORMAL" and "OFF" or "LOW")
   end)
  end
  setting("AttackAudio","Beam sounds","All beams · This visit",function() return attackAudio.level end,function()
   attackAudio:SetLevel(attackAudio.level=="NORMAL" and "LOW" or attackAudio.level=="LOW" and "OFF" or "NORMAL")
   p:SetAttribute("KitAttackMix",attackAudio.level)
   if attackAudio.accents then attackAudio.accents:Step(os.clock()) end
  end)
  setting("GameplayAudio","Game sounds","Combat, clicks & rewards · This visit",function() return gameplayAudio.enabled and "LOW" or "OFF" end,function()
   gameplayAudio:SetEnabled(not gameplayAudio.enabled);cueContext()
   if not gameplayAudio.enabled and buttonFeedback and buttonFeedback.menu then buttonFeedback.menu:Clear() end
   if attackAudio.accents then attackAudio.accents:Step(os.clock()) end
  end)
  -- Coalesced replies can lag a second tap. Keep only the latest local
  -- choice for each saved setting, never mutate the authoritative snapshot.
  local function preference(key)
   local pending=academy.pendingSettings and academy.pendingSettings[key]
   if pending and pending.session==data.testSession and os.clock()<pending.untilAt then return pending.value end
   return data.settings[key]
  end
  local function requestSetting(key,value)
   academy.pendingSettings=academy.pendingSettings or {}
   local pending=academy.pendingSettings[key]
   if not pending then
    pending={}
    academy.pendingSettings[key]=pending
    local function settle()
     if clientDestroyed then return end
     local left=pending.untilAt-os.clock()
     if left>0 then task.delay(left,settle);return end
     academy.pendingSettings[key]=nil
     -- A rejected or interrupted request falls back to the last server value.
     if modal.Visible and selected=="Settings" and data.settings[key]~=pending.value then
      renderedMenuKey=nil;render()
     end
    end
    task.delay(1.5,settle)
   end
   pending.value=value;pending.session=data.testSession;pending.untilAt=os.clock()+1.5
   if key=="reducedShake" and value and academy.haptics then academy.haptics:Stop() end
   action:FireServer("SetSettings",{[key]=value})
  end
  if not Config.ResonanceLayout then
   setting("Volume","City audio","Breeze, pier and fountain",function() return math.round(preference("volume")*100).."%" end,function()
    local level=preference("volume")
    requestSetting("volume",level>=.99 and 0 or math.min(1,level+.25))
   end)
  end
  setting("MenuClicks","Menu clicks","Follows Game sounds · This visit",function()
   if not buttonFeedback.menu.enabled then return "OFF" end
   return gameplayAudio.enabled and "ON" or "MUTED"
  end,function() buttonFeedback.menu:SetEnabled(not buttonFeedback.menu.enabled) end,"GameplayAudio")
  section("DisplaySettings","DISPLAY","Combat warnings stay visible",gold)
  setting("ReducedFX","Reduced effects",platformReducedMotion and "Roblox already reduces motion. Also soften beams." or "Less shake & softer beams",function() return preference("reducedShake") and "ON" or "OFF" end,function()
   requestSetting("reducedShake",not preference("reducedShake"))
  end)
  if academy.damageReadout.available then
    setting("CombatStats","Combat stats","DPS & recaps · This visit",function() return academy.damageReadout.enabled and "ON" or "OFF" end,function()
    academy.damageReadout:SetEnabled(not academy.damageReadout.enabled)
   end)
  end
  local function hud(key,caption,hint)
   setting(key,caption,hint.." · This visit",function() return academy[key] and "OFF" or "ON" end,function()
    academy[key]=not academy[key]
   end)
  end
  local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
  local gamepad=UIS.PreferredInput==Enum.PreferredInput.Gamepad
  if academy.fold then
   setting("CompactHUDMode","Compact HUD",gamepad and "Condense health and objectives · This visit" or touch and "Tap health to toggle · This visit" or "Click health or press H · This visit",function()
    return academy.folded and "ON" or "OFF"
   end,function() academy.folded=not academy.folded end)
  end
  if not academy.hideMap then
   hud("hideQuestHUD","Quest tracker","Current objective and progress")
   hud("hideHUDMap","Minimap","Full map stays in Menu")
  end
  hud("hideSafeStatus","Safe status","Safe zone indicator")
  if data.testCodeAvailable and not data.devAccess then
   local entry=card(60)
   button(entry,"OpenTestCode","TEST TOOLS  ·  ENTER CODE",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,8),function()
    academy.askCode=true;render()
   end)
  end
  local attackHelp
  if sustainedControl then
   local toggleBinding=gamepad and "RB/R1" or touch and "Tap BEAMS" or "E / BEAMS"
   attackHelp=string.format("Beams start OFF. BEAMS ON: normal speech can fire attacks. Aim and speak (%.0fs max, %.0fs cooldown).\n%s to toggle. OFF: voice chat is unchanged. Go quiet before each beam.",sustainedRules.MaxDuration,sustainedRules.Cooldown,toggleBinding)
  elseif gamepad then attackHelp="Hold RB/R1, speak into your mic, then release to fire through the center reticle."
  else attackHelp=touch and "Hold BEAM, speak into your mic, then release to fire toward the center of your view." or "Hold E / BEAM, speak into your mic, then release to fire toward your aim." end
  -- Controller navigation needs selectable stops beyond the final switch, even without Retry.
  local helpIndex=0
  local function help(text,height)
   local c=info(text,height)
   if gamepad then
    helpIndex+=1
    c.Name="SettingsHelp"..helpIndex
    c.Selectable=true
   end
  end
  if academy.SoundCheckView and sustainedControl then
   section("InputSettings","INPUT","Voice chat is separate",gold)
  end
  if academy.holdAvailable and academy.holdAvailable() and access then
   access:Mode(card,button,label,sustainedControl,function(held)
    if GuiService.MenuIsOpen or not modal.Visible then return end
    if mic.phase then mic:CancelCalibration() end
    academy.chosenInput=true
    academy.preferredHold=held
    academy.selectHold(held)
    showPage("Controls",held and "HoldPvEPreference" or "MicPreference")
   end)
   if sustainedControl.holdSelected then
    local binding=gamepad and "Hold RB/R1" or touch and "Press and hold" or "Hold E"
    local scope=sustainedControl.voiceMastery and "Works in both worlds and duels. Parties are PvE only."
     or "At level 50 or with Voice Mastery, Hold works at full power and in PvP."
    attackHelp=string.format("%s to fire. Release to stop (%.0fs max, %.0fs cooldown).\n%s",
     binding,sustainedRules.MaxDuration,sustainedRules.Cooldown,scope)
   end
  elseif Config.ResonanceLayout and sustainedControl then
   help("VOICE MASTERY\nFull-power Hold works in both worlds. Unlock it free at level 50 or early with the permanent pass.")
  end
  if academy.SoundCheckView and sustainedControl and not sustainedControl.holdSelected then
   academy.SoundCheckView.Calibration(academy.check,card,label,button,mic,sustainedControl)
  end
  if attackHelp then help(attackHelp,52) end
  if access and not academy.inputHelpOpen then
   help("Stopping attacks does not mute voice. Use the mic icon to mute yourself. Roblox may record voice for moderation.",52)
  end
  if access then
   button(card(54),"InputHelp",academy.inputHelpOpen and "−   Hide help" or "+   Controls & voice safety",
    UDim2.new(1,-12,0,44),UDim2.fromOffset(6,5),function()
     academy.inputHelpOpen=not academy.inputHelpOpen
     renderedMenuKey=nil;render()
    end,Color3.fromRGB(28,52,85))
  end
  if not access or academy.inputHelpOpen then
   help("VOICE SAFETY\nStopping attacks does not mute voice. Use the mic icon to mute yourself.\nOpen the Roblox menu. Use the speaker icon to mute someone. Under People, choose Block or use the flag for Report Abuse.\nRoblox may record voice for moderation. Beams read volume, not words.\nAvoid profanity. Rules vary by rating and settings. No harassment, threats or hate speech. Violations may restrict voice or your account.",100)
   local hallPortal=Config.ResonanceTravel and "overworld portal" or "training portal"
   local hallReturn=Config.ResonanceLayout and not Config.ResonanceTravel and "\nTraining Landing: use Return to arena." or ""
   if gamepad then
    help(string.format("Left stick · Move    Right stick · Aim\nLB/L1 · Dodge forward (%.0fs cooldown)\nL3 · Sprint %.0fs · Rest %.0fs when empty · Refill after %.0fs",Config.DodgeCooldown,Config.SprintDuration,Config.SprintRecovery,Config.SprintRegenDelay),78)
    local worldHelp=Config.ResonanceLayout and ("Follow the cyan signs and use the "..hallPortal.." prompt.") or "LT/L2: talk near a resident. Follow the quest prompts."
    help(worldHelp..hallReturn.."\nY/Triangle: toggle menu · B/Circle: back",80)
   else
    help(string.format("%s · Dodge forward (%.0fs cooldown)\n%s · Sprint %.0fs · Rest %.0fs when empty · Refill after %.0fs",touch and "DODGE" or "Q / DODGE",Config.DodgeCooldown,touch and "SPRINT" or "Shift / SPRINT",Config.SprintDuration,Config.SprintRecovery,Config.SprintRegenDelay),60)
    if Config.ResonanceLayout then
     help((touch and ("Touch and hold the "..hallPortal.." prompt. Follow the cyan signs around the Hall.")
      or ("F: hold at the "..hallPortal.." · B: toggle menu"))..hallReturn,touch and 80 or 54)
    else
     help(touch and "Tap TALK near a resident. Tap MENU to open the tabs or X to close them." or "T: talk · F: quest interactions · M: map · B: toggle menu",touch and 80 or 54)
    end
   end
   help("HEADSET SETUP\nRequires an age-checked 13+ Roblox account in a supported region. In Roblox’s in-experience Settings, turn on Voice Chat or choose Join Voice. Unmute in Roblox and on your headset. Choose Mic, then turn Beams on.",76)
   help("MICROPHONE\n"..mic.status,54)
  end
  if not mic.eligible and not mic.checkPending then
   local accessCard=card(64)
   accessCard.Name="RetryInput"
   button(accessCard,"RetryVoiceAccess","RETRY VOICE ACCESS",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,10),function()
    if not mic.eligible and not mic.checkPending then mic:Check() end
   end)
  end
  if access then
   section("AccessSettings","ACCESS","Personalize this visit",gold)
   local requested,applied=academy.uiScale or 1,academy.appliedMenuScale or 1
   setting("PanelScale","Menu size",applied<requested-.001 and ("Screen fits "..math.round(applied*100).."% · Choice kept") or "Fits the available space",function()
    return tostring(math.round((academy.uiScale or 1)*100)).."%"
   end,function()
    academy.uiScale=access.Next(academy.uiScale or 1,{1,1.1,1.2})
   end)
   setting("TextScale","Text size","Auto uses Roblox text size.",function()
    return access.text
   end,function()
    access.text=access.Next(access.text,{"Auto","Large","Largest"})
    access:Refresh()
    task.defer(function()
     if not clientDestroyed and modal.Visible and revision==renderRevision then renderedMenuKey=nil;render() end
    end)
   end)
   setting("PanelContrast","High contrast","Darker panels & clearer focus",function()
    return access.contrast and "ON" or "OFF"
   end,function() access.contrast=not access.contrast;access:Refresh() end)
   setting("PanelOpacity","Panel opacity","High contrast keeps panels solid.",function()
    return access.background
   end,function()
    access.background=access.Next(access.background,{"Auto","Soft","Solid"})
    access:Refresh()
   end)
   if UIS.TouchEnabled then
    setting("TouchPlacement","Touch layout","Position buttons around Jump.",function()
     return academy.touchPlacement or "Auto"
    end,function()
     academy.touchPlacement=access.Next(academy.touchPlacement or "Auto",{"Auto","Beside","Above"})
    end)
   end
   if access.page=="Access" and gui.AbsoluteSize.Y>=440 then access:Example(card,label,frame,width) end
   if gamepad then access:PadKeys(card,label) end
   access:Pages(content,card,button,showPage)
  end
 end
 -- Restore stable actions. A Quest claim or switch can change meaning on redraw.
 local actionToReveal
 if returning and returning.page==selected and academy.gamepad and not GuiService.MenuIsOpen then
  GuiService.SelectedObject=academy.recordsButton
 end
 if actionFocus and (GuiService.SelectedObject==tabs[selected] or (academy.compactMenu or selected=="Records") and GuiService.SelectedObject==academy.homeButton) then
  local replacement=content:FindFirstChild(actionFocus,true)
  if selected=="Shop" and replacement and actionFocus:sub(1,3)=="Buy" and not replacement.Selectable then
   replacement=replacement.Parent
  elseif selected=="Shop" and replacement and replacement.Parent==content and replacement:IsA("Frame") then
   -- A cached quote can be ready on redraw while the player is reading this card.
   replacement.Selectable=true
  end
  if replacement and (replacement:IsA("GuiButton") or allowReading and replacement:IsA("Frame")) and replacement.Visible and replacement.Selectable and replacement.Interactable then
   GuiService.SelectedObject=replacement
   if allowReading or selected=="Screams" or selected=="Quests" or (selected=="Map" and actionFocus=="WorldTravel") then actionToReveal=replacement end
  end
 end
 -- Restore only after AutomaticCanvasSize has measured the replacement cards.
 task.spawn(function()
  Run.Heartbeat:Wait()
  if revision~=renderRevision then return end
  local y=scroll.Y
  local reveal=if actionToReveal and GuiService.SelectedObject==actionToReveal and academy.gamepad and not GuiService.MenuIsOpen then actionToReveal else nil
  if academy.focusMicRetry then
   academy.focusMicRetry=nil
   if modal.Visible and selected=="Settings" then reveal=content:FindFirstChild("RetryVoiceAccess",true) end
  end
  if reveal then
   -- Leave a pixel at each edge for fractional layout and scroll rounding.
   local top=reveal.AbsolutePosition.Y-content.AbsolutePosition.Y+content.CanvasPosition.Y-1
   local bottom=top+reveal.AbsoluteSize.Y+2
   y=math.clamp(y,math.min(top,bottom-content.AbsoluteWindowSize.Y),top)
  end
  content.CanvasPosition=Vector2.new(0,math.clamp(y,0,math.max(0,content.AbsoluteCanvasSize.Y-content.AbsoluteWindowSize.Y)))
 end)
end
academy.menuTabs={"Style","Screams","Quests","Shop","Map","Settings"}
if academy.hideMap then table.remove(academy.menuTabs,table.find(academy.menuTabs,"Map")) end
for i,name in ipairs(academy.menuTabs) do
 local tabText=name=="Style" and "GEAR" or name=="Screams" and "BEAMS" or name=="Quests" and Config.ResonanceLayout and (Config.ResonanceTravel and "DUELS & TRAVEL" or "RULES") or name=="Shop" and "STORE" or name:upper()
 tabs[name]=button(modal,name,tabText,UDim2.fromOffset(126,34),UDim2.fromOffset(20+(i-1)*134,88),function()
  if clientDestroyed or not modal.Visible then return end
  toggleTab(name)
 end)
 local icon,padding=academy.tabIcon(tabs[name],name);academy.tabIcons[name]={icon=icon,padding=padding}
end
local conversationNPC,conversationUntil
local conversationRevision=0
local conversationView={compact=false}
conversationPanel=frame(gui,"Conversation",UDim2.fromOffset(460,300),UDim2.fromScale(.5,.5));conversationPanel.AnchorPoint=Vector2.new(.5,.5);conversationPanel.Visible=false;conversationPanel.ZIndex=10
academy.surface(conversationPanel,gold)
local conversationName=label(conversationPanel,"",UDim2.new(1,-80,0,36),UDim2.fromOffset(18,12),19,gold)
local conversationList=Instance.new("ScrollingFrame");conversationList.Size=UDim2.new(1,-36,1,-66);conversationList.Position=UDim2.fromOffset(18,54);conversationList.BackgroundTransparency=1;conversationList.BorderSizePixel=0;conversationList.ScrollBarThickness=4;conversationList.AutomaticCanvasSize=Enum.AutomaticSize.Y;conversationList.CanvasSize=UDim2.new();conversationList.Parent=conversationPanel
conversationView.listLayout=Instance.new("UIListLayout")
conversationView.listLayout.Padding=UDim.new(0,10);conversationView.listLayout.SortOrder=Enum.SortOrder.LayoutOrder;conversationView.listLayout.Parent=conversationList
function conversationView.orderOptions()
 if not conversationView.intro then return end
 conversationView.intro.LayoutOrder=conversationView.compact and conversationView.secondaryOrder or 1
 conversationView.hint.LayoutOrder=conversationView.compact and conversationView.secondaryOrder+1 or 2
 if conversationView.switchAction then
  local detailOrder=conversationView.switchOrder
  conversationView.switchAction.LayoutOrder=detailOrder+(conversationView.compact and 0 or 1)
  conversationView.switchDescription.LayoutOrder=detailOrder+(conversationView.compact and 1 or 0)
 end
end
function conversationView.vendorOffer(item)
 if Config.Gear.Owned(data,item.id) then return item.name.."\nOwned · See Gear",false end
 if data.level<item.level then return item.name.."\nUnlocks at level "..item.level,false end
 local shortfall=item.price-data.coins
 if shortfall>0 then return item.name.."\n"..item.price.." coins · Need "..shortfall.." more",false end
 return "Buy "..item.name.."\n"..item.price.." coins",true
end
function conversationView.refreshProducts()
 if not conversationView.products then return end
 for item,control in pairs(conversationView.products) do
  local text,canBuy=conversationView.vendorOffer(item)
  if control.Text~=text then control.Text=text end
  if control.Interactable~=canBuy then
   if not canBuy and GuiService.SelectedObject==control then GuiService.SelectedObject=conversationView.close end
   control.Interactable=canBuy;control.Active=canBuy;control.AutoButtonColor=canBuy;control.Selectable=canBuy
   control.TextColor3=canBuy and white or muted
  end
 end
end
closeConversation=function()
 conversationRevision+=1
 if conversationPanel.Visible then action:FireServer("EndConversation") end
 conversationPanel.Visible=false;conversationNPC=nil;conversationView.products=nil
 academy.testLauncherBlocked=false;academy.refreshTestLauncher()
end
local function refreshConversation()
 if not conversationPanel.Visible then return end
 local character=p.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local npc=if conversationNPC and conversationNPC.Parent then conversationNPC else nil
 local npcRoot=npc and npc:FindFirstChild("HumanoidRootPart")
 local npcHumanoid=npc and npc:FindFirstChildOfClass("Humanoid")
 if modal.Visible or not root or not humanoid or humanoid.Health<=0 or humanoid.PlatformStand or not npcRoot or not npcHumanoid or npcHumanoid.Health<=0 or npcHumanoid.PlatformStand or npc:GetAttribute("ResidentActive")==false
  or (root.Position-npcRoot.Position).Magnitude>18 or os.clock()>=conversationUntil then closeConversation() end
end
conversationView.close=button(conversationPanel,"Close","X",UDim2.fromOffset(38,34),UDim2.new(1,-50,0,12),closeConversation)
function conversationView.layout(viewport)
 conversationView.compact=viewport.X>viewport.Y and viewport.Y<205
 conversationPanel.Size=UDim2.fromOffset(math.min(460,viewport.X-24),math.min(340,viewport.Y-(conversationView.compact and 16 or 36)))
 conversationList.Size=UDim2.new(1,-36,1,conversationView.compact and -52 or -66)
 conversationList.Position=UDim2.fromOffset(18,conversationView.compact and 46 or 54)
 conversationView.listLayout.Padding=UDim.new(0,conversationView.compact and 6 or 10)
 conversationName.Position=UDim2.fromOffset(18,conversationView.compact and 4 or 12)
 conversationView.close.Size=conversationView.compact and UDim2.fromOffset(44,44) or UDim2.fromOffset(38,34)
 conversationView.close.Position=conversationView.compact and UDim2.new(1,-50,0,0) or UDim2.new(1,-50,0,12)
 conversationView.orderOptions()
end
showConversation=function(info)
 academy.testLauncherBlocked=true;if academy.hideMiniMapForMenu then academy.hideMiniMapForMenu() end;academy.refreshTestLauncher();cancelCapture();closeMenu();if devPanel then devPanel.Visible=false end
 local guidedResident=academy.guideSelection and academy.residentStops[academy.guideSelection.kind]
 if guidedResident and info.name==guidedResident.name then academy.clearGuide() end
 conversationRevision+=1;local revision=conversationRevision
 conversationNPC=info.npc;conversationUntil=os.clock()+20;conversationName.Text=info.name
 for _,child in ipairs(conversationList:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
 local order=0
 local function words(text,color)
  order+=1;local l=label(conversationList,text,UDim2.new(1,-10,0,0),UDim2.new(),14,color);l.AutomaticSize=Enum.AutomaticSize.Y;l.LayoutOrder=order;return l
 end
 local line=words(info.line,white)
 local function choice(text,callback)
  order+=1;local b=button(conversationList,"Choice",text,UDim2.new(1,-10,0,48),UDim2.new(),function(...)
   if clientDestroyed or not conversationPanel.Visible or revision~=conversationRevision then return end
   return callback(...)
  end);b.TextWrapped=true;b.LayoutOrder=order;return b
 end
 local hint=choice("Tell me about this neighborhood",function() line.Text=info.hint end)
 conversationView.products=info.products and {} or nil
 for _,product in ipairs(info.products or {}) do
  local item=Config.Gear.Get(product.id)
  if not item then continue end
  words(product.description,muted)
  local text=conversationView.vendorOffer(item)
  local b=choice(text,function()
   local _,canBuy=conversationView.vendorOffer(item)
   if not canBuy then conversationView.refreshProducts();return end
   if conversationNPC then action:FireServer("VendorPurchase",{npc=conversationNPC:GetAttribute("NpcId"),product=item.id});closeConversation() end
  end)
  conversationView.products[item]=b
 end
 conversationView.refreshProducts()
 local fromAttempt=data.questAttempt
 local activeQuest=data.activeQuest
 local switchWarningShown=false
 conversationView.switchAction,conversationView.switchDescription=nil,nil
 for _,q in ipairs(info.quests or {}) do
  local spec=Config.GetQuest(q.id);local progress=data.quests[q.id]
  local restarting=not q.claimed and not q.complete and spec and progress and progress.progress>0 and progress.progress<spec.goal and data.activeQuest~=q.id
  local switching=activeQuest and activeQuest~=q.id and not q.claimed and not q.complete
  local firstSwitch=switching and not switchWarningShown
  if switching and not switchWarningShown then
   local current=Config.GetQuest(activeQuest)
   words("Switching ends "..(current and current.name or "your current task")..". Unfinished progress resets.",muted)
   switchWarningShown=true
  end
  local description=words(q.description..(restarting and "\n\nRestarting resets this unfinished progress." or ""),muted)
  if not q.claimed and not q.complete and data.activeQuest==q.id then
   if academy.NavigationCatalog.Resolve("quest",q.id,data) then
    choice("Continue: "..q.name,function()
     if data.activeQuest~=q.id or not academy.NavigationCatalog.Resolve("quest",q.id,data) then return end
     academy.selectGuide("quest",q.id);closeConversation()
    end)
   else
    words("In progress: "..q.name,gold)
   end
   continue
  end
  local b=choice(q.claimed and (q.name.." · completed") or ((q.complete and "Claim: " or switching and "Switch to: " or restarting and "Restart: " or "Accept: ")..q.name),function()
   if not q.claimed then
    if q.complete then action:FireServer("ClaimQuest",q.id)
    else action:FireServer("AcceptQuest",{id=q.id,fromAttempt=fromAttempt}) end
    closeConversation()
   end
  end)
  -- A restart's own reset disclosure must stay above its action.
  if firstSwitch and not restarting then
   conversationView.switchAction,conversationView.switchDescription=b,description
   conversationView.switchOrder=description.LayoutOrder
  end
  b.Active=not q.claimed;b.AutoButtonColor=not q.claimed
  if academy.NavigationCatalog.Resolve("quest",q.id,data) then
   choice("Guide me: "..q.name,function() academy.selectGuide("quest",q.id);closeConversation() end)
  end
 end
 conversationView.intro,conversationView.hint=nil,nil
 if info.quests and #info.quests>0 then
  conversationView.intro,conversationView.hint,conversationView.secondaryOrder=line,hint,order+1
  order+=2
  conversationView.orderOptions()
 end
 if Config.CompactCity~=false then choice("Choose a boss or place to guide me to",function() toggleTab("Map") end) end
 choice("See you later",closeConversation)
 conversationList.CanvasPosition=Vector2.zero;conversationPanel.Visible=true
 academy.testLauncherBlocked=false;academy.refreshTestLauncher()
end
local function refreshQuestObject(object,onlyRetired)
 if not object:IsA("BasePart") then return end
 local gardenStatus=object:FindFirstChild("GardenStatus")
 local action=object:GetAttribute("QuestAction") or (gardenStatus and "Garden")
 local quests=data.quests
 local gardenClaimed=quests and quests.garden and quests.garden.claimed==true
 if (action=="RaceStart" or action=="RaceFinish") and Config.CityLayout then
  local prompt=object:FindFirstChildOfClass("ProximityPrompt")
  if prompt then
   local replay=quests and quests.sprint and quests.sprint.claimed
   if action=="RaceStart" then
    prompt.ObjectText="Boardwalk Dash"
    prompt:SetAttribute("VisitRematch",replay==true)
    prompt.ActionText=replay and "Rematch · visit best" or "Start 25s dash"
   else prompt.Enabled=not replay end
  end
  return
 end
 local beachClaimed=quests and quests.beach and quests.beach.claimed==true
 -- A claimed marker can stream in before QuestAction; use its authored marker ID.
 if not action and (not onlyRetired or gardenClaimed or beachClaimed) and Config.CityLayout and Config.CityLayout.QuestMarkers then
  for _,spec in ipairs(Config.CityLayout.QuestMarkers) do
   if spec.id==object.Name then action=spec.action;break end
  end
 end
 local collected=(data.collected and data.collected[object.Name]==true)
  or (action=="Garden" and gardenClaimed) or (action=="Litter" and beachClaimed)
 if onlyRetired and not collected and not gardenStatus then return end
 if action~="Litter" and action~="Garden" and (action~=nil or not collected) then return end
 -- A collected marker may stream in before its QuestAction attribute.
 local bottle=action~="Garden" and object:FindFirstChild("BottleVisual")
 if action=="Litter" or bottle then
  local transparency=collected and 1 or 0
  object.LocalTransparencyModifier=transparency
  if bottle then
   for _,piece in bottle:GetChildren() do
    if piece:IsA("BasePart") then piece.LocalTransparencyModifier=transparency end
   end
  end
 end
 if action=="Garden" and gardenStatus then
  local caption=gardenStatus:FindFirstChild("Caption")
  if caption and data.collected then
   local watering=data.activeQuest=="garden"
   caption.Text=collected and "WATERED" or (watering and "WATER BED" or "FLOWERBED")
   caption.BackgroundColor3=collected and Color3.fromRGB(37,85,55)
    or (watering and Color3.fromRGB(31,63,88) or Color3.fromRGB(61,52,41))
   gardenStatus.Enabled=true
  end
 end
 local prompt=object:FindFirstChildOfClass("ProximityPrompt")
 if prompt then prompt.Enabled=not collected end
end
local function refreshQuestObjects()
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local objects=world and world:FindFirstChild("QuestObjects")
 if not objects then return end
 for _,object in objects:GetChildren() do refreshQuestObject(object) end
end
do
 local tags=game:GetService("CollectionService")
 local tag=Config.ResonanceLayout and "HallTravelPortal" or "CityTravelPortal"
 local radii={}
 local function restore(prompt)
  local radius=radii[prompt]
  if radius then
   radii[prompt]=nil
   if prompt.MaxActivationDistance==0 then prompt.MaxActivationDistance=radius end
  end
 end
 local function update(prompt)
  if modal.Visible or devPanel.Visible or conversationPanel.Visible then
   if prompt.MaxActivationDistance>0 and not radii[prompt] then
    -- Suppress native input locally without taking ownership of prompt.Enabled.
    radii[prompt]=prompt.MaxActivationDistance
    prompt:InputHoldEnd()
    prompt.MaxActivationDistance=0
   end
  else
   restore(prompt)
  end
 end
 local function refresh()
  for _,prompt in tags:GetTagged(tag) do update(prompt) end
 end
 connectClient(tags:GetInstanceAddedSignal(tag),update)
 connectClient(tags:GetInstanceRemovedSignal(tag),restore)
 for _,panelRoot in {modal,devPanel,conversationPanel} do
  connectClient(panelRoot:GetPropertyChangedSignal("Visible"),refresh)
 end
 ownClient(function()
  for prompt in radii do restore(prompt) end
 end)
 refresh()
end
function academy.layoutCityTravelPrompt(prompt,viewport)
 if viewport.X<=0 or viewport.Y<=0 then return end
 local offset=prompt:GetAttribute("LandscapeUIOffset")
 local touchOffset=prompt:GetAttribute("TouchLandscapeUIOffset")
 if typeof(touchOffset)=="Vector2" then
  -- Match the compact landscape HUD rail, using the player's current input.
  local compactTouch=viewport.X>=448 and viewport.X>viewport.Y and viewport.Y<540
    and UIS.PreferredInput==Enum.PreferredInput.Touch
  offset=compactTouch and touchOffset or Vector2.zero
 elseif typeof(offset)~="Vector2" then return
 elseif viewport.Y>viewport.X then
  -- In portrait, lifting the City portal places it behind the Academy Guide.
  offset=Vector2.zero
 end
 if prompt.UIOffset~=offset then prompt.UIOffset=offset end
end
function academy.layoutTravelPrompts(viewport)
 local tag=Config.ResonanceLayout and "HallTravelPortal" or "CityTravelPortal"
 for _,prompt in game:GetService("CollectionService"):GetTagged(tag) do
  academy.layoutCityTravelPrompt(prompt,viewport)
 end
end
-- Reapply this player's collection state if a marker loads after its state packet.
connectClient(game:GetService("ProximityPromptService").PromptShown,function(prompt)
 academy.layoutCityTravelPrompt(prompt,gui.AbsoluteSize)
 local object=prompt.Parent
 if not object or not object.Parent or object.Parent.Name~="QuestObjects" then return end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local objects=world and world:FindFirstChild("QuestObjects")
 if objects and object.Parent==objects then refreshQuestObject(object,true) end
end)
-- Streamed markers, prompts and presentation children may arrive separately.
connectClient(workspace.DescendantAdded,function(piece)
 local parent=piece.Parent
 if not parent then return end
 local marker
 if piece:IsA("ProximityPrompt") or (piece.Name=="GardenStatus" and piece:IsA("BillboardGui")) then marker=parent
 elseif parent.Name=="GardenStatus" and piece.Name=="Caption" and piece:IsA("TextLabel") then marker=parent.Parent
 elseif piece:IsA("BasePart") then
  if parent.Name=="BottleVisual" then marker=parent.Parent else marker=piece end
 end
 if not marker or not marker.Parent or marker.Parent.Name~="QuestObjects" then return end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local objects=world and world:FindFirstChild("QuestObjects")
 if objects and marker.Parent==objects then refreshQuestObject(marker,true) end
end)
local function saveStatus()
 if data.testSession then return "TEST SESSION · progress is temporary" end
 if data.recoveryWarning then
  return (data.savingAvailable==false and "TEMPORARY · recovered save" or data.savingDelayed and "Save delayed · retrying" or "Recovered save").."\nRecent progress may be missing"
 end
 return data.savingDelayed and "Save delayed · retrying automatically" or data.savingAvailable==false and "Temporary progress · saving unavailable" or ""
end
local function hudNumber(value)
 if value<1000 then return tostring(value) end
 return (tostring(value):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function progressLabel(compact)
 if compact then
  if data.recoveryWarning and not data.testSession then
   return (data.savingAvailable==false and "UNSAVED" or data.savingDelayed and "DELAYED" or "RECOVERED").." · progress may be missing"
  end
  if data.testSession or data.savingAvailable==false then return "TEMPORARY PROGRESS • not saved" end
  if data.savingDelayed then return "SAVE DELAYED • retrying" end
 end
 if data.level>=Config.MaxLevel then return "MAX LEVEL" end
 if academy.shownXP~=data.xp or academy.shownGoal~=data.xpNext then
  academy.shownXP,academy.shownGoal=data.xp,data.xpNext
  academy.xpLabel=hudNumber(data.xp).." / "..hudNumber(data.xpNext).." XP"
 end
 return academy.xpLabel
end
local trackedQuestText=""
local lastMilestone=nil
-- Sparse career records omit zeros. An existing save, an assist and a
-- test-session rollback are not first wins. Hall access itself is ungated.
function academy.observeTraining(before,after)
 if Config.ResonanceLayout or not Config.CompactCity then return end
 if after.testSession then
  notifications:Remove("hallUnlock")
  notifications:Remove("trainingTier")
  return
 end
 if not before or before.testSession~=false or after.testSession~=false then return end
 local prior=before.records and before.records.career
 local career=after.records and after.records.career
 if prior and career and (prior.trainerWins or 0)==0 and (career.trainerWins or 0)>0
  and (career.pvpWins or 0)==0 and (career.duels or 0)==0 then
  notify("Resonance Hall · PvP\nMap → Travel → Hall portal",false,"hallUnlock")
 end
 if after.training and before.training and after.training~=before.training and after.level>before.level then
  notify("Train with "..after.training.."\nMap → Training",false,"trainingTier")
 end
end
local starterGear={pending={},shown={},announced={}}
connectClient(remotes.State.OnClientEvent,function(nextData)
 observeVoiceEligibility(nextData)
 academy.observeTraining(data,nextData)
 cueContext()
 local cueTime=os.clock()
 if buttonFeedback and buttonFeedback.responses then buttonFeedback.responses:Observe(data,nextData,cueTime) end
 local levelCuePlayed=gameplayAudio:ObserveLevel(nextData.level,nextData.testSession,cueTime)
 if levelCuePlayed and academy.haptics then
  local kind=math.floor(nextData.level/10)>math.floor((data.level or 1)/10) and "BeamUnlock" or "LevelUp"
  academy.haptics:Pulse(kind,cueTime,academy.hapticsBlocked() or nextData.settings.reducedShake)
 end
 if nextData.messageKey=="bossReceipt" then
  if academy.bossReward then academy.bossReward:Observe(nextData,cueTime,levelCuePlayed) end
 else
  pcall(gameplayAudio.ObserveReceipt,gameplayAudio,nextData.messageKey,nextData.message,cueTime,levelCuePlayed)
 end
 -- A fast collection can finish before the first instruction is visible.
 -- Retire only the old court's notices, including those behind receipts.
 if data and data.nickPhase and (data.nickPhase~=nextData.nickPhase
  or data.questAttempt~=nextData.questAttempt or nextData.activeQuest~="nick") then
  notifications:Remove("nickInstruction")
 end
 if nextData.activeQuest=="nick" and (not data or data.questAttempt~=nextData.questAttempt) then
  notifications:Remove("welcome")
 end
 if nextData.nickRetry then
  if not data or not data.nickRetry or data.nickRetry.attempt~=nextData.nickRetry.attempt then
   notify(nextData.nickRetry.notice,true,"nickRetry")
  end
 elseif data and data.nickRetry then notifications:Remove("nickRetry") end
 if nextData.nickInstruction and nextData.nickPhase and nextData.activeQuest=="nick" then
  notify(nextData.nickInstruction,false,"nickInstruction")
 end
 if nextData.hallCard and nextData.hallCard.active and not (data.hallCard and data.hallCard.active) then
  closeMenu()
 end
 if nextData.hallCard and nextData.hallCard.phase=="live" and data.hallCard and data.hallCard.phase=="countdown" then
  playGameplayCue("HallEnter")
 end
 data=nextData
 if academy.quickSlots then academy.quickSlots:Sync(data) end
 if data.testCodeWait then academy.retryCodeAt=os.clock()+data.testCodeWait end
 if academy.askCode and data.devAccess==true then
  closeMenu()
  devPanel.Visible=academy.canShowTestLauncher()
 end
 if data.shop then data.shop.receivedAt=os.clock() end
 academy.pulseFrame.Visible=data.pulseFramePass==true
 if academy.refreshTesterTools then academy.refreshTesterTools() end
 p:SetAttribute("BossReducedEffects",not data.settings or data.settings.reducedShake~=false)
 academy.refreshGuide() -- Update only a destination the player already chose.
 local unclaimed=0
 for _,quest in ipairs(Config.Quests) do
  local progress=data.quests[quest.id]
  if progress and not progress.claimed and progress.progress>=quest.goal then unclaimed+=1 end
 end
 if unclaimed==0 then notifications:Remove("questClaim") end
 academy.questLauncherCaption=unclaimed>0 and ("QUESTS "..unclaimed) or nil
 if selected=="Home" and modal.Visible and academy.deck then
  academy.deck:Progress(data,Config,sustainedControl and sustainedControl.holdSelected)
 end
 local questColor=unclaimed>0 and gold or white
 if questsToggle.TextColor3~=questColor then questsToggle.TextColor3=questColor end
 refreshQuestObjects();stats.Text="LEVEL "..data.level;coins.Text=hudNumber(data.coins).." coins";refreshHealth()
 xpText.Text=progressLabel(gui.AbsoluteSize.X<820);academy.fillBar(xf,data.level>=Config.MaxLevel and 1 or data.xp/data.xpNext)
 academy.refreshZone()
 academy.refreshTestLauncher()
 local q=Config.GetQuest(data.activeQuest);local v=q and data.quests[q.id]
 local trainingHint=Config.CompactCity==true and "" or " · west courtyard"
 local challengeHint=Config.CompactCity==true and "" or " · Quests for challenges"
 tracked.Text=q and (q.name.."\n"..(data.questStep or "").."\n"..(v and v.progress or 0).."/"..q.goal..(data.questTime>0 and "  •  "..data.questTime.."s left" or "")) or ("Train: "..(data.training or "Rookie")..trainingHint.."\nFighters "..((data.combatChallenges or {}).fighters or 0).."/3"..challengeHint)
 trackedQuestText=tracked.Text
 if data.savingAvailable==true and not data.savingDelayed then notifications:Remove("save") end
 local newMilestone=data.milestone and data.milestone~=lastMilestone
 if newMilestone then
  lastMilestone=data.milestone
  if academy.check and not Config.ResonanceLayout then
   academy.check.compare=true
   notify(data.milestone.."   Menu  ›  Beams to try it.",false,"beamUnlock")
  else notify(data.milestone,false,"beamUnlock") end
 end
 local key=data.messageKey
 if data.message and (not newMilestone or data.messageUrgent or key=="trainingReceipt" or key=="bossReceipt" or key=="gearReceipt") then
  if key~="questClaim" or unclaimed>0 then
   notify(data.message,data.messageUrgent,(key=="save" or key=="questClaim" or key=="questReceipt" or key=="trainingReceipt" or key=="bossReceipt" or key=="gearReceipt" or key=="knockout" or key=="levelStats" or key=="welcome") and key or nil)
  end
 end
 local gearReady=false
 if Config.CompactCity or Config.ResonanceLayout then
  -- Coin gear can be bought in either world. Only the first city upgrade
  -- changes the Menu shortcut. A loaded wallet is a baseline, not a reward.
  local strongest=0
  for _,item in ipairs(Config.Gear.Items) do
   if Config.Gear.Owned(data,item.id) then strongest=math.max(strongest,item.bonus) end
  end
  for _,item in ipairs(Config.Gear.Items) do
   local id=item.id
   local ready=not data.testSession and data.level>=item.level and data.coins>=item.price
    and item.bonus>strongest and not Config.Gear.Owned(data,id)
   if id=="Megaphone" and Config.CompactCity and not Config.ResonanceLayout then gearReady=ready end
   if not ready then
    starterGear.pending[id]=nil
    if starterGear.announced[id] then
     notifications:Remove("gearReady")
     table.clear(starterGear.announced)
    end
   elseif not starterGear.shown[id] and starterGear.lastCoins
    and (starterGear.lastCoins<item.price or starterGear.lastLevel<item.level) then
    starterGear.pending[id]=item
   end
  end
  starterGear.lastCoins=not data.testSession and data.coins or nil
  starterGear.lastLevel=data.level
 end
 if (academy.starterGearReady==true)~=gearReady then
  academy.starterGearReady=gearReady
  academy.refreshMenuCaption(shop.Size.X.Offset,UIS.TouchEnabled)
 end
 if data.conversation then showConversation(data.conversation)
 elseif conversationPanel.Visible then conversationView.refreshProducts() end
 if academy.arcadeOpen then academy.arcade:Sync(data)
 elseif modal.Visible then render() end
end)
academy.noticeTriggerDown={}
function academy.pageNoticeTrigger(input,processed)
 if academy.partyOpen then return end
 if input.KeyCode~=Enum.KeyCode.ButtonR2 or not input.UserInputType.Name:match("^Gamepad%d+$") then return end
 local device,pressure=input.UserInputType,input.Position.Z
 if pressure<=.1 then
  academy.noticeTriggerDown[device]=nil
 elseif pressure>=.25 and not academy.noticeTriggerDown[device] then
  academy.noticeTriggerDown[device]=true
  if not processed and windowFocused and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox() then
   noticeView:PageDown(os.clock())
  end
 end
end
connectClient(UIS.InputChanged,academy.pageNoticeTrigger)
connectClient(UIS.InputBegan,function(input,processed)
 if academy.partyOpen then return end
 if input.KeyCode==Enum.KeyCode.ButtonR2 then academy.pageNoticeTrigger(input,processed);return end
 if processed or GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then return end
 local k=input.KeyCode
 local inputType=input.UserInputType
 if academy.partyWorld and k==Enum.KeyCode.P and not modal.Visible then
  academy.openParty();return
 end
 local passPreview=modal.Visible and gui:FindFirstChild("PassPreview")
 if passPreview then
  -- Back dismisses only the top layer. Its Destroying hook restores the
  -- launcher when it still exists. Keep shortcuts off the covered shop.
  local pad=inputType and inputType.Name:match("^Gamepad%d+$")
  if windowFocused and (k==Enum.KeyCode.B or (pad and (k==Enum.KeyCode.ButtonB or k==Enum.KeyCode.ButtonY))) then
   buttonFeedback.play("Close");passPreview:Destroy()
  end
  return
 end
 if academy.arcadeOpen then
  -- Lanes own the number keys and D-pad. Never forward them to hot slots,
  -- travel, board or other gameplay shortcuts while the host is active.
  if windowFocused then
   if k==Enum.KeyCode.ButtonB then buttonFeedback.play();academy.arcadeBack()
   elseif k==Enum.KeyCode.B or k==Enum.KeyCode.ButtonY then buttonFeedback.play("Close");closeMenu() end
  end
  return
 end
 if k==Enum.KeyCode.R and academy.idleOffer=="retry" then academy.retryNick();return end
 if k==Enum.KeyCode.H and windowFocused and not modal.Visible and not devPanel.Visible
  and not conversationPanel.Visible and inputType==Enum.UserInputType.Keyboard then
  academy.folded=not academy.folded
  return
 end
 if academy.quickSlots and academy.quickSlots:Input(k) then return end
 if data.echoBoardPass and not Config.ResonanceLayout and windowFocused and not blocked()
  and (k==Enum.KeyCode.G or k==Enum.KeyCode.DPadRight and not GuiService.SelectedObject) then
  action:FireServer("EchoBoard");return
 end
 if inputType and string.match(inputType.Name,"^Gamepad%d+$") then
  if not windowFocused then return end
  -- Right stays reserved for an owned board. Never steal navigation from a
  -- focused control or act on a hidden or stale tracker.
  if k==Enum.KeyCode.DPadRight and not data.echoBoardPass and not GuiService.SelectedObject
   and tracked.Visible and academy.trainingGuideButton.Visible and academy.canGuideTraining()
   and not modal.Visible and not devPanel.Visible and not conversationPanel.Visible then
   academy.useIdleOffer(academy.trainingGuideButton)
   return
  end
  if k==Enum.KeyCode.DPadUp and academy.gift and academy.gift.Visible and not GuiService.SelectedObject then buttonFeedback.play("DailyGift");academy.openDaily()
  elseif k==Enum.KeyCode.DPadDown and academy.invite and academy.invite.Visible and not GuiService.SelectedObject then
   buttonFeedback.play("InviteFriend");academy.openInvite()
  elseif k==Enum.KeyCode.ButtonY then buttonFeedback.play();toggle()
  elseif k==Enum.KeyCode.ButtonR1 then
   if sustainedControl then
    toggleVoice(input)
   else beginCapture(inputType) end
  elseif k==Enum.KeyCode.ButtonL1 then dodge()
  elseif k==Enum.KeyCode.ButtonL2 then requestTalk()
  elseif k==Enum.KeyCode.ButtonL3 then setSprint(true,inputType)
  elseif k==Enum.KeyCode.ButtonB then
   if modal.Visible then
    buttonFeedback.play()
    if selected=="Records" then academy.recordBack()
    elseif academy.deck and selected~="Home" and selected~="Rewards" then toggleTab("Home",true) else closeMenu() end
   elseif conversationPanel and conversationPanel.Visible then buttonFeedback.play("Close");closeConversation()
   elseif devPanel.Visible then buttonFeedback.play("Close");devPanel.Visible=false
   else
    local selection=GuiService.SelectedObject
    if selection and selection:IsDescendantOf(gui) then GuiService.SelectedObject=nil end
   end
  end
  return
 end
 if k==Enum.KeyCode.E then if sustainedControl then toggleVoice() else beginCapture("keyboard") end elseif k==Enum.KeyCode.Q then dodge()
 elseif k==Enum.KeyCode.B then buttonFeedback.play();toggle()
 elseif k==Enum.KeyCode.M and not academy.hideMap then buttonFeedback.play("MiniMap");toggleTab("Map",true)
 elseif k==Enum.KeyCode.LeftShift then setSprint(true,k)
 elseif k==Enum.KeyCode.T then requestTalk() end
end)
connectClient(UIS.InputEnded,function(input)
 if sustainedControl and sustainedControl.holdSelected then
  if input.KeyCode==Enum.KeyCode.E then sustainedControl:ReleaseHold("keyboard")
  elseif input.KeyCode==Enum.KeyCode.ButtonR1 then sustainedControl:ReleaseHold(input.UserInputType)
  elseif input.UserInputType==Enum.UserInputType.MouseButton1 then sustainedControl:ReleaseHold("mouse")
  else sustainedControl:ReleaseHold(input) end
 end
 if input.KeyCode==Enum.KeyCode.ButtonR2 then academy.noticeTriggerDown[input.UserInputType]=nil end
 if input.KeyCode==Enum.KeyCode.E then releaseCapture("keyboard")
 elseif (input.KeyCode==Enum.KeyCode.ButtonR1 and captureSource and captureSource==input.UserInputType)
  or captureSource==input
  or (typeof(captureSource)=="Instance" and captureSource.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1) then
  releaseCapture(captureSource)
 end
 if input.KeyCode==Enum.KeyCode.ButtonL3 and academy.sprintSource and academy.sprintSource==input.UserInputType then setSprint(false) end
 if input.KeyCode==Enum.KeyCode.LeftShift and academy.sprintSource==Enum.KeyCode.LeftShift then setSprint(false) end
end)
connectClient(p.CharacterRemoving,function() academy.defenderHitUntil=nil;academy.defenderDodgeUntil=nil;academy.defenderCoverUntil=nil;academy.defenderHitBearing=nil;academy.attackCueUntil=nil;academy.incomingHit.Visible=false;hitFeedback:DiscardThrough(sustainedControl and sustainedControl.sequence or hitFeedback.sequence);setSprint(false);if sustainedControl then sustainedControl:SetArmed(false) end;cancelCapture();if closeConversation then closeConversation() end end)
connectClient(UIS.WindowFocused,function() windowFocused=true end)
local function suspendGameplay()
 if sustainedControl then sustainedControl:SetArmed(false) end
 setSprint(false);cancelCapture()
end
if academy.partyWorld then
 function academy.openParty(medals)
  if clientDestroyed or academy.partyOpen or not windowFocused or GuiService.MenuIsOpen or UIS:GetFocusedTextBox()
   or conversationPanel.Visible or devPanel.Visible then return end
  local opener=playerGui:FindFirstChild("OpenParty")
  if not opener or not opener:IsA("BindableEvent") then
   notify("Party is still connecting. Try again shortly.",false,"partyLoading")
   return
  end
  if modal.Visible then closeMenu() end
  opener:Fire(medals==true)
 end
 local function partyVisibility()
  academy.partyOpen=playerGui:GetAttribute("PartyOpen")==true
  if academy.partyOpen then
   suspendGameplay()
   notifications:Remove("partyInvite")
   notifications:Remove("partyRally")
   table.clear(academy.noticeTriggerDown)
  end
 end
 function academy.reviewBadge()
  local badge=academy.invite and academy.invite:FindFirstChild("ReviewBadge")
  if not badge then return end
  local count=(academy.partyInvites or 0)+(academy.rallyRequest and 1 or 0)
  badge.Text=tostring(count)
  badge.Visible=count>0
 end
 local function partyInvites()
  local count=playerGui:GetAttribute("PartyInviteCount") or 0
  local previous=academy.partyInvites or 0
  academy.partyInvites=count
  academy.reviewBadge()
  if count>previous and not academy.partyOpen then
   notify("Boss party invite · Tap Review or open Boss Party",false,"partyInvite")
  elseif count==0 then notifications:Remove("partyInvite") end
  if modal.Visible and selected=="Settings" then render() end
 end
 connectClient(playerGui:GetAttributeChangedSignal("PartyOpen"),partyVisibility)
 connectClient(playerGui:GetAttributeChangedSignal("PartyInviteCount"),partyInvites)
 function academy.partyGuide(medal,hint)
  local boss=medal or playerGui:GetAttribute("PartyGuide")
  -- Remember the actual selection object so manually choosing or clearing
  -- a guide (even this same boss) always wins over a later party update.
  if not medal and academy.rallySelection and academy.guideSelection==academy.rallySelection then
   local previous=academy.beforeRally
   academy.clearGuide()
   if previous then academy.selectGuide(previous.kind,previous.id) end
  end
  academy.rallySelection=nil;academy.beforeRally=nil
  if boss and academy.resolveGuide("boss",boss) then
   if not medal then academy.beforeRally=academy.guideSelection end
   academy.selectGuide("boss",boss)
   if medal then
    academy.masteryReminder={selection=academy.guideSelection,hint=hint}
   else academy.rallySelection=academy.guideSelection end
  end
 end
 function academy.partySignal()
  academy.rallyRequest=playerGui:GetAttribute("RallyRequest")
  academy.reviewBadge()
  if academy.rallyRequest and not academy.partyOpen then
   notify("Rally · "..academy.rallyRequest.." · Review in Boss Party",false,"partyRally")
  else notifications:Remove("partyRally") end
  if modal.Visible and selected=="Settings" then render() end
 end
 connectClient(playerGui:GetAttributeChangedSignal("PartyGuide"),function()
  if not playerGui:GetAttribute("PartyGuide") then academy.partyGuide() end
 end)
 connectClient(playerGui:GetAttributeChangedSignal("PartyGuidePress"),academy.partyGuide)
 connectClient(playerGui:GetAttributeChangedSignal("MasteryGuide"),function()
  local id=playerGui:GetAttribute("MasteryGuide")
  if id then
   academy.partyGuide(id,playerGui:GetAttribute("MasteryHint"))
   playerGui:SetAttribute("MasteryGuide",nil)
  end
 end)
 connectClient(playerGui:GetAttributeChangedSignal("RallyRequest"),academy.partySignal)
 connectClient(playerGui:GetAttributeChangedSignal("BossMedal"),function()
  local award=playerGui:GetAttribute("BossMedal")
  if award then
   noticeView.medalId=playerGui:GetAttribute("BossMedalId")
   noticeView.medalStill=function()
    return platformReducedMotion or not data.settings or data.settings.reducedShake~=false
   end
   notify("Mastery · "..award.." · Map → Boss Mastery",false,"bossMastery")
   pcall(gameplayAudio.Play,gameplayAudio,"Receipt",os.clock())
   playerGui:SetAttribute("BossMedal",nil)
  end
 end)
 academy.partyGuide();academy.partySignal()
 partyVisibility();partyInvites()
end
connectClient(UIS.WindowFocusReleased,function()
 windowFocused=false
 if academy.haptics then academy.haptics:Stop() end
 suspendGameplay()
end)
connectClient(GuiService.MenuOpened,suspendGameplay)
connectClient(p:GetAttributeChangedSignal("TestFlight"),function()
 if p:GetAttribute("TestFlight")~=true then
  notifications:Remove("testFlight");return
 end
 if sustainedControl then sustainedControl:SetArmed(false)
 elseif captureSource then cancelCapture() end
end)
connectClient(UIS.GamepadDisconnected,function(inputType)
 if academy.haptics and inputType==Enum.UserInputType.Gamepad1 then academy.haptics:Stop() end
 if sustainedControl and sustainedControl.holdSelected then
  local source=sustainedControl.attack and sustainedControl.attack.holdSource
  if typeof(source)=="Instance" and source.UserInputType==inputType then sustainedControl:ReleaseHold(source)
  else sustainedControl:ReleaseHold(inputType) end
 end
 academy.noticeTriggerDown[inputType]=nil
 local sprintSource=academy.sprintSource
 if sprintSource==inputType or type(sprintSource)=="table" and sprintSource.controller==inputType then
  setSprint(false)
 end
 if captureSource==inputType then cancelCapture() end
 if sustainedControl and academy.beamController==inputType then
  academy.beamController=nil
  sustainedControl:SetArmed(false)
 end
end)
do
 local scope
 for _,panelRoot in ipairs({modal,conversationPanel,devPanel}) do
  panelRoot.SelectionGroup=true
  panelRoot.SelectionBehaviorUp=Enum.SelectionBehavior.Stop
  panelRoot.SelectionBehaviorDown=Enum.SelectionBehavior.Stop
  panelRoot.SelectionBehaviorLeft=Enum.SelectionBehavior.Stop
  panelRoot.SelectionBehaviorRight=Enum.SelectionBehavior.Stop
 end
 local function visibleSelection(selection,root)
  if not selection or not selection.Selectable or not selection.Interactable or not selection:IsDescendantOf(root) then return false end
  local ancestor=selection
  while ancestor~=gui do
   if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
   ancestor=ancestor.Parent
  end
  return true
 end
 local function restoreFocus()
  local selection=GuiService.SelectedObject
  if selection and selection:IsDescendantOf(gui) then
   -- A launcher left selected keeps the left stick in GUI navigation.
   GuiService.SelectedObject=nil
  end
  scope=nil
 end
 function academy.updateControllerFocus()
  if GuiService.MenuIsOpen or academy.partyOpen then return end
  if academy.arcadeOpen then
   local playing=academy.arcade:Playing()
   local back=academy.homeButton
   local labelText=playing and "EXIT" or "‹"
   if back.Text~=labelText then back.Text=labelText;back.TextSize=playing and 12 or 30 end
  end
  local active=academy.gamepad and (modal.Visible and modal or conversationPanel.Visible and conversationPanel or devPanel.Visible and devPanel)
  if scope and scope~=active then restoreFocus() end
  if not active then return end
  local selection=GuiService.SelectedObject
  scope=active
  if active==modal and academy.arcadeOpen then
   if academy.arcade:Playing() then
    if selection and selection:IsDescendantOf(gui) then GuiService.SelectedObject=nil end
   else
    local first=academy.arcade:Focus()
    if visibleSelection(first,active) then
     academy.homeButton.NextSelectionDown=first
     if not visibleSelection(selection,active) then GuiService.SelectedObject=first end
    end
   end
   return
  end
  -- The full-screen preview is a sibling of the shop. Keep the underlying
  -- panel's scope so closing the preview preserves its restored selection.
  local passPreview=active==modal and gui:FindFirstChild("PassPreview")
  if passPreview then
   if not visibleSelection(selection,passPreview) then
    local buttons=passPreview.Stage.Controls
    GuiService.SelectedObject=visibleSelection(buttons.Variant,passPreview) and buttons.Variant or buttons.Exit
   end
   return
  end
  if not visibleSelection(selection,active) then
   if active==devPanel then
    local commands=devPanel.Commands
    local preview=commands:FindFirstChild("BeamZero")
    GuiService.SelectedObject=visibleSelection(preview,active) and preview or commands.XP
   elseif active==modal then
    local tab=selected=="Rewards" and content:FindFirstChild("ClaimDailySignal",true) or tabs[selected]
    if selected=="Home" then tab=academy.deck.first end
    if selected=="Records" then tab=academy.recordFocus or academy.homeButton
    elseif academy.compactMenu and selected~="Home" and selected~="Rewards" then tab=academy.homeButton end
    GuiService.SelectedObject=visibleSelection(tab,active) and tab or modal.Close
   else
    GuiService.SelectedObject=conversationView.close
   end
  end
 end
 connectClient(GuiService.MenuClosed,function()
  -- Roblox can leave a gameplay HUD button selected when its menu closes.
  if not modal.Visible and not conversationPanel.Visible and not devPanel.Visible then restoreFocus() end
 end)
 ownClient(function()
  local selection=GuiService.SelectedObject
  if selection and selection:IsDescendantOf(gui) then GuiService.SelectedObject=nil end
 end)
end
connectClient(p:GetAttributeChangedSignal("ProtectionEnds"),function()
 -- A positive update is a server protection grant, even if it arrives late.
 if sustainedControl and (p:GetAttribute("ProtectionEnds") or 0)>0 then
  suspendGameplay()
 else
  setSprint(false)
 end
end)
;(function()
local function fxPart(position,color,size)
 local f=Instance.new("Part");f.Anchored=true;f.CanCollide=false;f.CanTouch=false;f.CanQuery=false;f.CastShadow=false;f.Material=Enum.Material.Neon;f.Color=color;f.Size=size;f.Position=position;f.Transparency=.3;f.Parent=workspace;Debris:AddItem(f,1.1);return f
end
local BeamVisuals=loadClientDependency(script.Parent,"BeamVisuals");if not clientCheckpoint() then return end
local beamVisualsUsed=false
-- Registered before the manager so reverse cleanup destroys owned rigs first.
ownClient(function() if beamVisualsUsed then BeamVisuals.Clear() end end)
local function createOwnedBeam(...)
 if clientDestroyed then return end
 beamVisualsUsed=true;return BeamVisuals.Create(...)
end
academy.check.visuals=BeamVisuals
academy.check.create=createOwnedBeam
ownClient(function()
 if academy.SoundCheckView.Destroy then academy.SoundCheckView.Destroy(academy.check) end
end)
local lowQuality=false
do
 local qualityConnection=BeamVisuals.WatchQuality(function(low) lowQuality=low end)
 if qualityConnection then ownClient(function() qualityConnection:Disconnect() end) end
end
local beamFrame=0
function academy.beamViewerPosition()
 local character=p.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 return root and root.Position
end
local sustainedBeams
if sustainedControl then
 sustainedBeams=loadClientDependency(script.Parent,"SustainedBeams");if not clientCheckpoint() then return end
 sustainedBeams=sustainedBeams.new(createOwnedBeam,BeamVisuals.Update,BeamVisuals.Destroy,p.UserId,academy.beamViewerPosition,Config.VoiceCombat.InBeam)
 ownClient(function() sustainedBeams:Destroy() end);if not clientCheckpoint() then return end
 connectClient(p.CharacterRemoving,function() sustainedBeams:Clear() end)
 connectClient(p.CharacterRemoving,function() attackAudio:Clear("respawn",p.UserId,sustainedControl.sequence) end)
 connectClient(Players.PlayerRemoving,function(leaving) sustainedBeams:Forget(leaving.UserId);sustainedBeams:Forget("test:"..tostring(leaving.UserId)) end)
 connectClient(Players.PlayerRemoving,function(leaving) attackAudio:Remove(leaving.UserId) end)
 connectClient(Players.PlayerRemoving,function(leaving) attackAudio.accents:Remove(leaving.UserId) end)

end
connectClient(remotes.Effect.OnClientEvent,function(kind,pos,id,aura,direction,length,beamWidth,audioStyleId,attackLevel,audioSequence,sender,identified,castCharacter)
 if kind=="ExtraJump" then return end -- consumed by the owner motion listener
 -- Scope the lifetime check to current server packets. Legacy local probes
 -- have no sender. Reject stale updates before touching visuals or audio.
 if kind=="SustainedBeam" or kind=="TestBeam" or kind=="SustainedBeamEnd" or kind=="TestBeamEnd" then
  local ended=kind=="SustainedBeamEnd" or kind=="TestBeamEnd"
  if ended then sender=direction;identified=length end
  if identified==true then
   if not sender or sender~=Players:GetPlayerByUserId(id) or not sustainedBeams then return end
   if not ended and (not castCharacter or castCharacter~=sender.Character) then return end
   local key=(kind=="TestBeam" or kind=="TestBeamEnd") and ("test:"..tostring(id)) or id
   if not sustainedBeams:Admit(key,if ended then aura else audioSequence,ended,os.clock()) then return end
  end
 end
 if kind=="PracticeHealth" then
  if direction and direction==p.Character then academy.practiceHealth(pos,id,aura) end
  return
 end
 if kind=="BeamVictory" then
  if direction and direction==p.Character and windowFocused and typeof(pos)=="Vector3" then
   local color=typeof(aura)=="Color3" and aura or Config.Auras[aura] or Config.Auras.Gold
   academy.finisher:Play(pos,id,color,os.clock(),data.settings.reducedShake or platformReducedMotion,academy.zoneBossCue or academy.trainingWarning or academy.crowded)
  end
  return
 end
 if kind=="DamageNumber" then
  -- Target, confirmed delta, contact and recipient character are private to this hit.
  if direction and direction==p.Character then academy.numbers:Add(pos,id,aura,direction,os.clock()) end
  return
 end
 if kind=="TestBeamEnd" then
  local key="test:"..tostring(id)
  if sustainedBeams then sustainedBeams:Remove(key) end
  if id==p.UserId then attackAudio:Stop(key,os.clock(),aura) end
  if id==p.UserId and attackAudio.accents then attackAudio.accents:Stop(key,os.clock(),aura) end
  return
 end
 if kind=="TestBeam" then
  if not academy.testToolsAllowed() or not sustainedBeams then return end
  local key="test:"..tostring(id)
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  local distance=root and (root.Position-pos).Magnitude
  local now=os.clock()
  if not Players:GetPlayerByUserId(id) or not distance or distance>180 or length<.05 then
   sustainedBeams:Remove(key)
   if id==p.UserId then attackAudio:Remove(key,now) end
   if id==p.UserId and attackAudio.accents then attackAudio.accents:Remove(key,now) end
   return
  end
  local color=typeof(aura)=="Color3" and aura or Config.Auras[aura] or Config.Auras.Gold
  sustainedBeams:Update(key,now,pos,direction,length,beamWidth,color,attackLevel or 1,data.settings.reducedShake)
  if identified==true then sustainedBeams:Track(key,sender,castCharacter) end
  if id==p.UserId and type(attackLevel)=="number" and type(audioSequence)=="number" then
   -- Audition the temporary level locally without changing the equipped sound.
   local tier=academy.testBeamAudioTier(attackLevel)
   attackAudio:Pulse(key,now,pos,true,tier,distance,audioSequence)
   if attackAudio.accents then attackAudio.accents:Pulse(key,now,pos,true,tier,distance,audioSequence) end
  end
  return
 end
 if kind=="SustainedDamageTaken" or kind=="BossHit" or kind=="TrainingHit" or kind=="BeamDodged" or kind=="TrainingDodged" or kind=="BossDodged" or kind=="BeamBodyBlocked" then
  local character=p.Character
  if pos and character and character:FindFirstChildOfClass("Humanoid")==pos then
   local now=os.clock()
   local expires=now+1.4
   if kind=="BeamBodyBlocked" then
    if now>=math.max(academy.defenderHitUntil or 0,academy.defenderDodgeUntil or 0) then
     academy.defenderCoverUntil=expires
    end
   else
    academy.defenderCoverUntil=nil
    if kind=="BeamDodged" or kind=="TrainingDodged" or kind=="BossDodged" then
     -- A damage cue can be throttled during this window. Do not leave a dodge-only tail.
     local hitUntil=academy.defenderHitUntil
     if academy.contactFx and (not hitUntil or now>=hitUntil) then academy.contactFx:Evade(pos,now) end
     if windowFocused and (not hitUntil or now>=hitUntil) then playGameplayCue("EvadeConfirm") end
     academy.defenderDodgeUntil=hitUntil and hitUntil>now and hitUntil or expires
     academy.defenderDodgeText=kind~="BeamDodged" and "STRIKE DODGED" or nil
    else
     academy.defenderHitUntil=expires
     if windowFocused then playGameplayCue("Hurt") end
     if academy.contactFx then academy.contactFx.evade=nil end
     academy.defenderHitText=kind=="BossHit" and "BOSS HIT YOU" or kind=="TrainingHit" and "TRAINER HIT" or nil
     academy.defenderHitBearing=kind=="SustainedDamageTaken" and typeof(id)=="Vector3" and id.Y==0
      and math.abs(id.X*id.X+id.Z*id.Z-1)<.01 and id or nil
    end
   end
  end
  return
 end
 if kind=="SustainedCover" or kind=="SustainedEvaded" or kind=="SustainedNoHit" then
  -- An interruption can end damaging contact. Its previous total must match the latest hit.
  local freshInterruption=(kind=="SustainedCover" or kind=="SustainedEvaded") and aura==hitFeedback.total
  if type(id)=="number" and p:GetAttribute("SustainedActive")==true and id==p:GetAttribute("SustainedSequence")
   and id>hitFeedback.discardedThrough and (id~=hitFeedback.sequence or freshInterruption) then
   academy.attackCueSequence=id;academy.attackCueUntil=os.clock()+.9
   academy.attackCueKind=kind
   academy.attackCueText=kind=="SustainedNoHit" and "NO HIT YET" or kind=="SustainedEvaded" and "OPPONENT DODGED" or "BEAM HIT COVER"
   if attackAudio.accents then attackAudio.accents:Interrupt(kind,id,os.clock()) end
   if kind=="SustainedCover" and academy.contactFx and pos and direction then
    academy.contactFx:Cover(pos,direction,id,os.clock())
   end
   if kind=="SustainedCover" and academy.aimFeedback and academy.aimFeedback:Cover(id,os.clock()) then
    academy.attackCueText="COVER · SIDESTEP";academy.attackCueUntil=os.clock()+1.5
   end
  end
  return
 end
 if kind=="SustainedHit" then
  if hitFeedback:Accept(id,aura,os.clock()) then
   if academy.damageReadout then academy.damageReadout:Contact(id,aura,os.clock()) end
   playGameplayCue("Hit");beamScreenFeedback:Hit(os.clock(),screenFeedbackAllowed())
   if academy.contactFx then academy.contactFx.cover=nil end
   if academy.aimFeedback then academy.aimFeedback:Hit() end
   if screenFeedbackAllowed() and academy.hitFov then academy.hitFov() end
   if academy.flashHitTarget then academy.flashHitTarget(direction) end
   if id==academy.attackCueSequence then academy.attackCueUntil=nil end
   if sustainedBeams and typeof(pos)=="Vector3" then
    local attack=sustainedControl and sustainedControl.attack
    local entry=sustainedBeams.entries[p.UserId];local now=os.clock()
    if attack and attack.acknowledged and attack.sequence==id and p:GetAttribute("SustainedActive")==true
     and p:GetAttribute("SustainedSequence")==id and entry and now<entry.expires and windowFocused and not beamBlocked() then
     BeamVisuals.Contact(entry.visual,pos,now,id)
    end
   end
  end
  return
 end
 if kind=="SustainedBeamEnd" then
  local endedSequence=aura
  if id==p.UserId and (identified~=true or not sustainedControl.attack or endedSequence>=sustainedControl.attack.sequence) then
   if academy.damageReadout then academy.damageReadout:Release(endedSequence) end
   -- Clear local screen feedback on an end, including an attempt waiting for acknowledgment.
   local ended=sustainedControl and sustainedControl.attack
   if ended then beamScreenFeedback:Begin(ended.sequence,os.clock(),nil,false) end
   beamScreenFeedback:Clear()
  end
  if Players:GetPlayerByUserId(id) then attackAudio:Stop(id,os.clock(),endedSequence) end
  if attackAudio.accents then attackAudio.accents:Stop(id,os.clock(),endedSequence) end
  if sustainedBeams then sustainedBeams:Remove(id) end
  return
 end
 if kind=="SustainedBeam" then
  if not sustainedBeams then return end
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  local distance=root and (root.Position-pos).Magnitude
  if not Players:GetPlayerByUserId(id) or not distance or distance>180 or length<.05 then
   if attackAudio.accents then attackAudio.accents:Remove(id,os.clock()) end
   sustainedBeams:Remove(id);attackAudio:Remove(id,os.clock());return
  end
  local color=typeof(aura)=="Color3" and aura or Config.Auras[aura] or Config.Auras.Gold
  -- The local look never changes remote attack readability or the server core.
  local look=id==p.UserId and academy.check and academy.check.look
  local appearance=look and attackLevel and look<attackLevel and look or attackLevel or 1
  sustainedBeams:Update(id,os.clock(),pos,direction,length,beamWidth,color,appearance,data.settings.reducedShake)
  if identified==true then sustainedBeams:Track(id,sender,castCharacter) end
  local entry=identified==true and sustainedBeams.entries[id]
  if entry then entry.visual.stance=Config.VoiceCombat.ReadStance(attackLevel,beamWidth) end
  local style=distance<=attackAudioSettings.Range and type(audioStyleId)=="string" and Config.GetSound(audioStyleId)
  attackAudio:Pulse(id,os.clock(),pos,id==p.UserId,style and style.level,distance,audioSequence)
  if attackAudio.accents then attackAudio.accents:Pulse(id,os.clock(),pos,id==p.UserId,attackLevel,distance,audioSequence) end
  return
 end
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if not root or (root.Position-pos).Magnitude>180 then return end
 if kind=="Break" then
  playGameplayCue("Break",pos)
  if not (data.settings.reducedShake or platformReducedMotion) then
   local tint=typeof(id)=="Color3" and id or Config.Auras[id] or gold
   for i=1,6 do
    local chip=fxPart(pos,tint,Vector3.new(.5,.5,.5))
    Tween:Create(chip,TweenInfo.new(.45),{Position=pos+Vector3.new(math.cos(i)*3,2,math.sin(i)*3),Transparency=1}):Play()
   end
  end
  return
 end
 local chosenColor=kind=="Dodge" and id or aura
 local color=typeof(chosenColor)=="Color3" and chosenColor or Config.Auras[chosenColor] or gold
 if kind=="Dodge" then
  if id==p.UserId then playGameplayCue("SelfDodge") else playGameplayCue("Dodge",pos) end
  local actor=type(id)=="number" and Players:GetPlayerByUserId(id)
  if actor and actor.Character then DodgeVisuals.Play(actor.Character,data.settings.reducedShake or platformReducedMotion) end
  return
 end
 local s=Config.GetSound(id);if not s then return end
 -- Actual voice stays on Roblox proximity audio. Owner-selected SFX are separate.
 direction=direction or Vector3.new(0,0,-1);length=length or Config.VoiceCombat.Stats(data.level,1,false).range
 if identified==true and (not sender or not castCharacter or castCharacter~=sender.Character) then return end
 screamEffectsUsed=true;ScreamEffects.Render(s.effect,pos,direction,length,beamWidth or 4,color,data.settings.reducedShake,s.variant,sender,castCharacter)
end)
local elapsed=0
local lastViewport,lastTouch,lastDevAccess
-- Visible modal buttons keep the pointer available while interacting with panels.
modal.Close.Modal=true;conversationPanel.Close.Modal=true
-- Shoulder aim owns only its Humanoid.CameraOffset writes.
do
 local owned,lastOffset,denied,clearanceFilter
 local binding,worldOffset
 local function applyOffset(root)
  local offset=root.CFrame:VectorToObjectSpace(worldOffset)
  if (offset-lastOffset).Magnitude>.0001 then
   owned.CameraOffset=offset
   lastOffset=owned.CameraOffset
  end
 end
 -- Physics can turn the root between RenderStepped and the next stock camera sample.
 -- Preserve the last collision-checked world offset through that change of basis.
 local function beforeCamera()
  local camera=workspace.CurrentCamera
  if not owned or not worldOffset or not camera or camera.CameraSubject~=owned
   or camera.CameraType~=Enum.CameraType.Custom or owned.CameraOffset~=lastOffset then return end
  local root=owned.RootPart
  if root then applyOffset(root) end
 end
 local blend=0
 local function release()
  if owned then
   Run:UnbindFromRenderStep(binding)
   worldOffset=nil
   if lastOffset~=Vector3.zero and owned.CameraOffset==lastOffset then owned.CameraOffset=Vector3.zero end
   clearanceFilter.FilterDescendantsInstances={}
  end
  owned,lastOffset,blend=nil,nil,0
 end
 local function clearShoulderReach(point,direction,reach)
  -- Start behind the center so a wall inside the probe radius is still detected.
  local lead=.34
  local hit=workspace:Spherecast(point-direction*lead,.28,direction*(reach+lead),clearanceFilter)
  return hit and math.max(0,hit.Distance-lead-.05) or reach
 end
 ownClient(release)
 connectClient(p.CharacterRemoving,release)
 function academy.stepControllerShoulder(dt,humanoid,camera,enabled)
  if denied and (not enabled or denied~=humanoid) then denied=nil end
  if owned and owned~=humanoid then release() end
  if not enabled and not owned then return end
  local root=humanoid and humanoid.RootPart
  local character=humanoid and humanoid.Parent
  if not root or not character or not camera or camera.CameraType~=Enum.CameraType.Custom or camera.CameraSubject~=humanoid then
   release();return
  end
  if owned and humanoid.CameraOffset~=lastOffset then
   denied=humanoid
   release()
  end
  if not owned then
   if not enabled or denied==humanoid or humanoid.CameraOffset~=Vector3.zero then return end
   binding=binding or "BeamShoulder_"..game:GetService("HttpService"):GenerateGUID(false)
   Run:BindToRenderStep(binding,Enum.RenderPriority.Camera.Value-1,beforeCamera)
   owned,lastOffset=humanoid,Vector3.zero
   if not clearanceFilter then
    clearanceFilter=RaycastParams.new()
    clearanceFilter.FilterType=Enum.RaycastFilterType.Exclude
    clearanceFilter.RespectCanCollide=true
    clearanceFilter.IgnoreWater=true
   end
   clearanceFilter.FilterDescendantsInstances={character}
  end
  local requested=camera.CFrame.RightVector*2.3+camera.CFrame.UpVector*.2
  local magnitude,direction=requested.Magnitude,requested.Unit
  local head=character:FindFirstChild("Head")
  local available=clearShoulderReach(head and head.Position or root.Position,direction,magnitude)
  if available>0 then
   -- The stock camera already contains our last offset. Sweep from its unshifted position.
   local neutral=camera.CFrame.Position-root.CFrame:VectorToWorldSpace(lastOffset)
   available=clearShoulderReach(neutral,direction,available)
  end
  local clearance=available/magnitude
  blend=math.min(blend,clearance)
  local target=enabled and clearance or 0
  blend+=(target-blend)*(1-math.exp(-14*dt))
  if math.abs(target-blend)<.001 then blend=target end
  if not enabled and blend==0 then release();return end
  worldOffset=requested*blend
  applyOffset(root)
 end
end
function academy.stepDamageReadout(now,dt,available)
 academy.damageReadout:Step(now,dt,available,gui,hud,tracked,academy.guidePanel,
  academy.bossAimOnRail and aimInfo or nil,testButton,noticeView.root,talkButton,meter,controls,zone,saveNotice,academy.gift,academy.invite,miniMapButton,academy.boostPill)
end
do
 local pill=label(gui,"",UDim2.fromOffset(120,24),UDim2.new(),13,Color3.fromRGB(255,221,142))
 pill.Name="BoostPill";pill.Visible=false;academy.boostPill=pill
 pill.Active=false;pill.Selectable=false;pill.Interactable=false
 pill.BackgroundColor3=Color3.fromRGB(18,33,66);pill.BackgroundTransparency=.06
 pill.TextXAlignment=Enum.TextXAlignment.Center;pill.Font=Enum.Font.GothamBold
 pill.TextScaled=true;pill.TextWrapped=false
 local cap=Instance.new("UITextSizeConstraint");cap.MinTextSize=10;cap.MaxTextSize=13;cap.Parent=pill
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=pill
 academy.surface(pill,gold)
 local lastXP,lastCoins,lastStacked
 local function timer(kind,seconds)
  return string.format("2× %s %02d:%02d",kind,math.floor(seconds/60),seconds%60)
 end
 function academy.refreshBoost(viewport,touch,gameplayVisible,now)
  local boosts=data.shop
  if not gameplayVisible or Config.ResonanceLayout or not (boosts and boosts.ready and boosts.ends and boosts.serverNow and boosts.receivedAt) then
   pill.Visible=false;return
  end
  -- Use the same snapshot clock as the Store, independent of the device's wall clock.
  local stamp=boosts.serverNow+math.floor(now-boosts.receivedAt)
  local xp=math.max(0,(boosts.ends.xp or 0)-stamp)
  local cash=math.max(0,(boosts.ends.coins or 0)-stamp)
  if xp==0 and cash==0 then pill.Visible=false;return end
  local both=xp>0 and cash>0
  local portrait=touch and viewport.X<388 and viewport.X<viewport.Y
  local stacked=both and portrait
  local width,height=both and not stacked and 218 or 120,stacked and 40 or 24
  if xp~=lastXP or cash~=lastCoins or stacked~=lastStacked then
   lastXP,lastCoins,lastStacked=xp,cash,stacked
   pill.Text=(xp>0 and timer("XP",xp) or "")..(stacked and "\n" or both and "  ·  " or "")..(cash>0 and timer("COINS",cash) or "")
  end
  -- Stack away from the card, skipping occupied rows. Notices take priority below.
  local origin=gui.AbsolutePosition
  local pos=hud.AbsolutePosition-origin
  local bottom=not touch and viewport.X>=820
  local x,y=pos.X,bottom and pos.Y-30 or pos.Y+hud.AbsoluteSize.Y+6
  -- The desktop boss readout can open above the card later in this same frame.
  local desktopBossLane=bottom and viewport.X>=1000 and viewport.Y>=640
  if desktopBossLane then
   x=pos.X+hud.AbsoluteSize.X+6;y=pos.Y
  end
  local siblings=gui:GetChildren()
  local slots=academy.quickSlots
  local beside=desktopBossLane
  local function reserve(left,upper,w,h)
   if x<left+w+4 and x+width+4>left and y<upper+h+4 and y+height+4>upper then
    y=bottom and (not beside or desktopBossLane) and upper-height-6 or upper+h+6
   end
  end
  while x+width<=viewport.X-4 do
   if y<58 or y+height>viewport.Y-4 then
    if beside then break end
    -- Short canvases can leave no free row between the card and the controls.
    beside=true
    x=portrait and viewport.X-width-14 or pos.X+hud.AbsoluteSize.X+6
    if bottom and tracked.Visible then x=math.max(x,tracked.AbsolutePosition.X-origin.X+tracked.AbsoluteSize.X+6) end
    y=math.max(64,pos.Y)
    if x+width>viewport.X-4 or y+height>viewport.Y-4 then break end
   end
   local row=y
   if desktopBossLane then reserve(pos.X,pos.Y-48,310,40) end
   reserve(viewport.X*.5-34,viewport.Y*.5-28,68,56)
   if touch and academy.nativeRegions then
    for _,r in academy.nativeRegions do reserve(r.x,r.y,r.w,r.h) end
   end
   if aimInfo.Visible and aimInfo.Parent~=gui and aimInfo.Parent.Enabled then
    local at=aimInfo.AbsolutePosition-origin
    reserve(at.X,at.Y,aimInfo.AbsoluteSize.X,aimInfo.AbsoluteSize.Y)
   end
   for _,item in siblings do
    if item~=pill and item~=noticeView.root and item:IsA("GuiObject") and item.Visible and not (slots and slots.own[item]) then
     local size=item.AbsoluteSize
     if size.X>0 and size.Y>0 and (size.X<viewport.X or size.Y<viewport.Y) then
      local start=item.AbsolutePosition-origin
      reserve(start.X,start.Y,size.X,size.Y)
     end
    end
   end
   if y==row then
    local target=UDim2.fromOffset(x,y)
    local wasVisible=pill.Visible
    local moved=pill.Size.X.Offset~=width or pill.Size.Y.Offset~=height or pill.Position~=target
    if moved then pill.Position=target;pill.Size=UDim2.fromOffset(width,height) end
    pill.Visible=true
    if noticeView:Overlaps(pill,gui) or noticeView:Overlaps(pill,gui,talkButton) then pill.Visible=false end
    if slots and pill.Visible and (moved or not wasVisible) then slots.nextLayout=0 end
    return
   end
  end
  pill.Visible=false
 end
end
function academy.focusCounter(visible,serverNow,arenaActive)
 -- refreshZone has already fenced the participant, serial, arena, deadline
 -- and streamed markers. Do not promote a bystander's targeted aim card.
 local boss=visible and academy.zoneBoss
 local cue=boss and academy.zoneBossCue
 local tag,brief
 if cue then
  for _,spec in ipairs(academy.BossCatalog.Entries) do
   if spec.id==boss.Name then tag=spec.shortName;break end
  end
  tag=string.upper(tag or boss.Name)
  if arenaActive then
   tag=(p:GetAttribute("PartySize") or 1)>1 and "PARTY • PvE" or p:GetAttribute("PartyExitLock") and "PvE" or "PvP ON"
  end
  brief=academy.shortBossInstruction(string.upper(cue))
 end
 academy.focusBanner=academy.damageReadout:Threat(gui,boss,cue,serverNow,shop,miniMapButton,testButton,brief,tag,academy.compactObjective)
end
function academy.openDaily()
 if not academy.gift.Visible or modal.Visible or GuiService.MenuIsOpen then return end
 if selected~="Rewards" then academy.beforeRewards=selected end
 toggleTab("Rewards",true)
end
academy.invitation={}
function academy.inviteReady()
 return not clientDestroyed and windowFocused and academy.invite.Visible and not GuiService.MenuIsOpen
  and not UIS:GetFocusedTextBox() and not academy.partyOpen and not modal.Visible and not devPanel.Visible
  and not conversationPanel.Visible and p.Parent~=nil
end
function academy.openInvite()
 if academy.partyWorld then
  if academy.inviteReady() then academy.openParty(false) end
  return
 end
 academy.DailyRewards.Invite(academy.invitation,p,game:GetService("SocialService"),academy.inviteReady,notify)
end
academy.gift,academy.invite=academy.DailyRewards.Launcher(gui,button,frame,label,academy.openDaily,academy.openInvite)
if academy.partyWorld then academy.reviewBadge() end
connectClient(p:GetAttributeChangedSignal("WorldMusicReady"),function()
 if modal.Visible and selected=="Settings" then render() end
end)
connectClient(p:GetAttributeChangedSignal("StagedDailySignalDay"),function()
 local requested=buttonFeedback.awaitDailyUntil
 buttonFeedback.awaitDailyUntil=nil
 if requested and os.clock()<=requested and p:GetAttribute("StagedDailySignalDay")==math.floor(workspace:GetServerTimeNow()/86400) then
  playGameplayCue("DailyClaim")
  if buttonFeedback.responses then buttonFeedback.responses:Daily(os.clock(),data.coins) end
 end
end)
for _,signal in ipairs({p:GetAttributeChangedSignal("StagedDailySignalDay"),p:GetAttributeChangedSignal("DailySignalStreak"),remotes:GetAttributeChangedSignal("DailySignalMode")}) do
 connectClient(signal,function() if modal.Visible and selected=="Rewards" then render() end end)
end
connectClient(Run.RenderStepped,function(dt)
 if academy.haptics then academy.haptics:Step(os.clock(),academy.hapticsBlocked()) end
 if modal.Visible and selected=="Rewards" and academy.dailyRenderedDay~=math.floor(workspace:GetServerTimeNow()/86400) then render() end
 local eligibilityHint,inputMuted,localVoiceRetry,localVoiceStalled=voiceEligibilityHint(true)
 if academy.muteNoticePending and not inputMuted then
  notifications:Remove("micMuted")
  academy.muteNoticePending=false
 end
 if academy.missingNoticePending and (not mic.missingInput or data.voiceEligible~=true) then
  notifications:Remove("micMissing")
  academy.missingNoticePending=false
 end
 if academy.retryNoticePending and not localVoiceRetry then
  notifications:Remove("micRetry")
  academy.retryNoticePending=false
 end
 if academy.stalledNoticePending and not localVoiceStalled then
  notifications:Remove("micStalled")
  academy.stalledNoticePending=false
 end
 -- The optional gear hint yields to payouts and other notices already waiting.
 if next(starterGear.pending) and not notifications.active then
  local count,one=0,nil
  table.clear(starterGear.announced)
  for id,item in pairs(starterGear.pending) do
   count+=1;one=item
   starterGear.shown[id]=true
   starterGear.announced[id]=true
  end
  local text=count==1 and (one.name.."\n"..one.price.." coins · Menu → Gear") or (count.." upgrades available\nMenu → Gear")
  notify(text,false,"gearReady")
  table.clear(starterGear.pending)
 end
 local notice=notifications:Step(0,false)
 if notice~=toast.Text then toast.Text=notice end
 -- NoticeView owns full-text visibility and readable dwell.
 ShopUI.Tick()
 refreshHealth()
 local viewport=gui.AbsoluteSize
 if viewport~=lastViewport then academy.layoutTravelPrompts(viewport) end
 local touch=UIS.TouchEnabled
 academy.gamepad=UIS.PreferredInput==Enum.PreferredInput.Gamepad
 academy.updateControllerFocus()
 local trainingTop=academy.trainingTopObjective(viewport,touch)
 local shortTabletStatusRail=academy.shortTabletStatusRail(viewport,touch)
 local routeWidth=touch and viewport.X>=640 and viewport.X>viewport.Y and not trainingTop and academy.guideTarget~=nil
 local layoutChanged=academy.dailyLayout~=(selected=="Rewards") or viewport~=lastViewport or touch~=lastTouch or data.devAccess~=lastDevAccess
  or academy.homeLayout~=(selected=="Home")
  or academy.menuScaleRequest~=(academy.uiScale or 1)
  or academy.foldedLayout~=academy.folded
  or academy.routeWidthLayout~=routeWidth or academy.questLayoutActive~=(data.activeQuest~=nil) or academy.trainingTopLayout~=trainingTop
  or academy.shortTabletStatusLayout~=shortTabletStatusRail or academy.hiddenMiniMapLayout~=(academy.hideHUDMap==true)
 if layoutChanged then
  academy.dailyLayout=selected=="Rewards"
  academy.homeLayout=selected=="Home"
  academy.menuScaleRequest=academy.uiScale or 1
  academy.foldedLayout=academy.folded
  lastViewport=viewport;lastTouch=touch;lastDevAccess=data.devAccess;academy.questLayoutActive=data.activeQuest~=nil
  academy.routeWidthLayout=routeWidth
  academy.trainingTopLayout=trainingTop
  academy.shortTabletStatusLayout=shortTabletStatusRail
  academy.hiddenMiniMapLayout=academy.hideHUDMap==true
 end
 if layoutChanged then conversationView.layout(viewport) end
 refreshConversation()
 saveNotice.Text=saveStatus()
 saveNotice.Visible=saveNotice.Text~="" and not modal.Visible and viewport.X>=820
 local progress=progressLabel(viewport.X<820)
 if xpText.Text~=progress then xpText.Text=progress end
 -- Consume every observed input interruption before availability can recover.
 local micInterruption=mic.interruptionEpoch or 0
 if micInterruption~=observedMicInterruption then
  observedMicInterruption=micInterruption
  if sustainedControl then sustainedControl:SetArmed(false) end
  if not (sustainedControl and sustainedControl.holdSelected) then cancelCapture() end
 end
 if reportedReady~=mic.ready or (data.micReady~=mic.ready and os.clock()>readyReportAt) then reportedReady=mic.ready;readyReportAt=os.clock()+1;action:FireServer("MicReady",mic.ready) end
 local serverNow=workspace:GetServerTimeNow()
 local protectionRemaining=math.max(0,(p:GetAttribute("ProtectionEnds") or 0)-serverNow)
 local rolling=serverNow<(p:GetAttribute("DodgeEnds") or 0)
 local knocked=serverNow<(p:GetAttribute("KnockdownEnds") or 0)
 local voiceCooldown,voiceActive
 local character=p.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local alive=humanoid~=nil and humanoid.Health>0
 local arenaActive,hallApron=academy.refreshZone()
 -- Sample both the outgoing mouse aim and its HUD from the same field of view.
 if academy.stepCombatFeedback then academy.stepCombatFeedback(serverNow,alive,arenaActive,character,dt,humanoid) end
 -- Keep the quest button and the message lane stable between boss windups.
 local bossRail=touch and Config.CompactCity==true and not Config.ResonanceLayout and academy.inBossRing and viewport.X>=640 and viewport.X<900
  and viewport.Y>=280 and viewport.Y<540
 if academy.phoneBossRail~=bossRail then academy.phoneBossRail=bossRail;layoutChanged=true end
 local beamFloorReady=not Config.ResonanceLayout or arenaActive
 if sustainedControl then
  if data.voiceStatus=="denied" or data.voiceStatus=="unavailable" then voiceAccessInterrupted=true end
  academy.gearPreview:Step(os.clock(),modal.Visible and selected=="Style",
   windowFocused and mic.ready==true and not mic.phase and data.voiceEligible==true,mic.power,sustainedControl.gate.OnPower,
   platformReducedMotion or data.settings.reducedShake or not windowFocused)
  if academy.selectHold then
   -- A failed check offers local controls, never permission to use speech.
   -- After a deliberate selection or first use, only Settings can switch.
   if academy.holdAvailable() and not academy.chosenInput and not modal.Visible and not sustainedControl.holdSelected then
    if sustainedControl.armed then academy.chosenInput=true;academy.preferredHold=false
    elseif data.voiceStatus=="denied" or data.voiceStatus=="unavailable" or mic.missingInput or mic.checkStalled
     or mic.eligible==false and mic.checkPending==false then academy.selectHold(true) end
   end
   if sustainedControl.holdSelected then
    sustainedControl.holdRestriction=academy.holdRestriction()
    if not sustainedControl.attack then academy.holdPointer=false end
   end
  end
  sustainedControl:ObserveAvailability(alive and mic.ready and data.voiceEligible==true,false)
  voiceCooldown=math.max(0,(p:GetAttribute("SustainedReadyAt") or 0)-workspace:GetServerTimeNow())
  voiceActive=p:GetAttribute("SustainedActive")==true
  sustainedControl:Step(dt,os.clock(),mic.power,alive and windowFocused and not beamBlocked(),
   data.micReady==true,voiceActive,p:GetAttribute("SustainedSequence"),voiceCooldown>0,beamFloorReady)
 end
 academy.stepControllerShoulder(dt,humanoid,workspace.CurrentCamera,
  alive and windowFocused and (academy.testAimPoint~=nil
   or sustainedControl and (sustainedControl.armed and data.micReady==true or sustainedControl.holdSelected) and beamFloorReady and not beamBlocked()))
 if captureSource and beamBlocked() then cancelCapture() end
 if captureSource and mic.captureStarted and os.clock()-mic.captureStarted>Config.VoiceCombat.CaptureExpiry then
  cancelCapture();notify("Capture expired. Hold attack again and use a fresh live voice input.",true,"capture")
 end
 if sprinting then setSprint(true) end
 local gameplayVisible=not GuiService.MenuIsOpen and not modal.Visible and not conversationPanel.Visible and not academy.partyOpen
 academy.combatFocus=gameplayVisible and alive and windowFocused and not devPanel.Visible and academy.zoneBossCue~=nil
 if academy.bossReward then academy.bossReward:Step(os.clock(),gameplayVisible and windowFocused and hud.Visible,data.settings.reducedShake or platformReducedMotion) end
 if academy.finisher then academy.finisher:Step(os.clock(),data.settings.reducedShake or platformReducedMotion,academy.zoneBossCue or academy.trainingWarning or academy.crowded) end
 if academy.contactFx and academy.contactFx:Active() then
  local camera=workspace.CurrentCamera
  local cast=sustainedControl and sustainedControl.attack
  local visible=gameplayVisible and windowFocused and alive and not devPanel.Visible
  local accepted=cast and cast.acknowledged and p:GetAttribute("SustainedActive")==true and p:GetAttribute("SustainedSequence")==cast.sequence
  academy.contactFx:Step(os.clock(),character and character:FindFirstChild("HumanoidRootPart"),humanoid,
   camera and camera.CFrame.Position,accepted and cast.sequence or nil,not visible or data.settings.reducedShake or platformReducedMotion)
 end
 do
  local root=character and character:FindFirstChild("HumanoidRootPart")
  academy.numbers:Step(os.clock(),workspace.CurrentCamera,root,gameplayVisible and windowFocused and alive,
   data.settings.reducedShake or platformReducedMotion)
  local routeLights=data.routeLightsPass==true and root~=nil
  academy.guide:Step(root,os.clock(),gameplayVisible and alive and not devPanel.Visible and not academy.combatFocus,routeLights)
  if academy.masteryReminder and gameplayVisible and alive and not devPanel.Visible
   and academy.guideSelection==academy.masteryReminder.selection and academy.guideSelection
   and academy.guide:GetStatus()=="Arrived" then
   academy.bossGuideArrival(academy.guideSelection.id,serverNow,voiceCooldown,protectionRemaining>0,voiceActive)
  end
 end

 updateTouchControls(UIS.TouchEnabled and not gameplayVisible)
 academy.idleOffer=academy.idleChoice()
 academy.walkupCue=academy.walkupHint(voiceCooldown,protectionRemaining>0)
 local trackerAction="GUIDE"
 if academy.idleOffer=="retry" then
  tracked.Text=academy.nickRetryText(false)
  trackerAction=UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse and "RETRY [R]" or "RETRY"
 elseif academy.idleOffer=="speaker" then
  tracked.Text=academy.check.pocket or "Sound check\nHit speaker · 1s"
  trackerAction="SKIP"
 elseif academy.idleOffer=="setup" then
  tracked.Text="Solo tasks done\nVoice settings"
  trackerAction="SETUP"
 elseif academy.idleOffer then
  local meet=academy.residentStops[academy.idleOffer]
  local goal=meet and "Find "..meet.short or academy.soloLabels[academy.idleOffer].." quest"
  tracked.Text="Mic optional\n"..goal
  trackerAction=meet and "GUIDE" or "QUEST"
 else
  tracked.Text=academy.walkupCue and ((data.training or "Rookie").." training\n"..academy.walkupCue) or trackedQuestText
 end
 academy.trainingGuideButton.Text=academy.gamepad and not data.echoBoardPass and (trackerAction.."\nD-pad →") or trackerAction
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if os.clock()>=nextResidentUi then
  nextResidentUi=os.clock()+.1
  if academy.SoundCheckView then
   academy.SoundCheckView.Step(academy,root,p,mic,sustainedControl,voiceCooldown,voiceActive,
    windowFocused and gameplayVisible and alive and not devPanel.Visible,modal.Visible and selected=="Settings" and windowFocused,
    Config,playGameplayCue,notify,gui.AbsoluteSize,touch,tracked.Visible)
   if modal.Visible and selected=="Screams" then academy.SoundCheckView.RefreshTry(academy.check,p) end
  end
  local residents=game:GetService("CollectionService"):GetTagged("CityResident")
  talkTarget=refreshResidentLabels(root,workspace.CurrentCamera,residents)
  academy.refreshResidentGuide(root,residents)
  academy.refreshTrainingGuide(root,residents)
 end
 local confirmed=hitFeedback:Read(os.clock())
 local attackCue=alive and windowFocused and p:GetAttribute("SustainedActive")==true
  and p:GetAttribute("SustainedSequence")==academy.attackCueSequence and os.clock()<(academy.attackCueUntil or 0)
 local topDamageLane=not academy.phoneBossRail and academy.shortObjective and not academy.routeRailFallback or aimGui.AbsoluteSize.Y<300
 local showDamage=gameplayVisible and (confirmed~=nil or attackCue) and not (academy.combatFocus and topDamageLane)
 if hitText.Visible~=showDamage then hitText.Visible=showDamage end
 -- The Hall floor owns this lane. Losing aim or knocking out an opponent
 -- must not move the total while the caster remains in the ring.
 academy.pvpDamageOnTablet=showDamage and Config.ResonanceLayout and touch and viewport.X>=900
  and viewport.X>viewport.Y and alive and arenaActive
 if showDamage then
  local unit=academy.layoutDamageBadge(viewport,touch,topDamageLane)
  if confirmed then
   -- Target anchors own the accumulating number. A later interruption
   -- replaces the hit tick instead of claiming a hit through cover.
   local suffix=attackCue and academy.attackCueKind or ""
   if confirmed~=academy.badgeTotal or suffix~=academy.badgeSuffix or unit~=academy.badgeUnit then
    academy.badgeTotal,academy.badgeSuffix,academy.badgeUnit=confirmed,suffix,unit
    local compact=unit=="DMG"
    hitText.Text=suffix=="SustainedEvaded" and (compact and "DODGED" or "OPPONENT DODGED")
     or suffix=="SustainedCover" and (compact and "COVER" or "BEAM HIT COVER")
     or (compact and "HIT" or "✓ HIT")
   end
  else
   academy.badgeTotal=nil
   if hitText.Text~=academy.attackCueText then hitText.Text=academy.attackCueText end
  end
 end
 if protectionRemaining>0 then academy.defenderHitUntil=nil;academy.defenderDodgeUntil=nil;academy.defenderCoverUntil=nil;academy.defenderHitBearing=nil end
 do
  local now=os.clock()
  local hit=now<(academy.defenderHitUntil or 0)
  local dodged=now<(academy.defenderDodgeUntil or 0)
  local covered=now<(academy.defenderCoverUntil or 0)
  local showCloseHit=hit and windowFocused and alive and not GuiService.MenuIsOpen
  local activeClose=conversationPanel.Visible and conversationView.close or modal.Visible and modal.Close
  for index=1,2 do
   local close=index==1 and modal.Close or conversationView.close
   local closeHit=showCloseHit and close==activeClose
   local closeText=closeHit and "HIT\nCLOSE" or "X"
   if close.Text~=closeText then
    close.Text=closeText
    close.TextSize=closeHit and 11 or 14
    close.TextColor3=closeHit and Color3.fromRGB(255,157,146) or white
   end
  end
  academy.incomingHit.Visible=gameplayVisible and windowFocused and alive and (hit or dodged or covered or academy.lowHealth==true)
  if academy.incomingHit.Visible then
   local text=hit and dodged and "HIT + DODGE"
    or hit and (academy.defenderHitText or "BEAM HIT YOU")
    or dodged and (academy.defenderDodgeText or "BEAM DODGED") or covered and "BODY BLOCK" or "LOW HP"
   local bearing=hit and not dodged and academy.defenderHitBearing
   if bearing then
    local camera=workspace.CurrentCamera
    local look=camera and camera.CFrame.LookVector
    local horizontal=look and math.sqrt(look.X*look.X+look.Z*look.Z) or 0
    if horizontal>.01 then
     local forward=(look.X*bearing.X+look.Z*bearing.Z)/horizontal
     local side=(look.X*bearing.Z-look.Z*bearing.X)/horizontal
     if forward<-.72 then text="HIT: REAR"
     elseif forward<.57 and math.abs(side)>.6 then text=side<0 and "HIT: LEFT" or "HIT: RIGHT" end
    end
   end
   if academy.incomingHit.Text~=text then
    academy.incomingHit.Text=text
    academy.incomingHit.TextColor3=(hit or text=="LOW HP") and Color3.fromRGB(255,157,146) or dodged and Color3.fromRGB(147,236,192) or Color3.fromRGB(168,221,255)
   end
  end
 end
 local testFlying=p:GetAttribute("TestFlight")==true
 local dockVoice=sustainedControl and academy.VoiceReactor.CompactLandscape(viewport.X,viewport.Y,touch,academy.gamepad)
 -- Below 344 px there isn't room for a readable meter between both thumbs.
 local narrowVoiceDock=sustainedControl and touch and not academy.gamepad and viewport.X<344 and viewport.X<viewport.Y
 dockVoice=dockVoice or narrowVoiceDock
 local retryOnTouchToggle=localVoiceRetry and touch and not academy.gamepad and sustainedControl and not sustainedControl.armed
 local portraitIdleVoice=sustainedControl and not sustainedControl.armed and not academy.gamepad
  and not voiceActive and voiceCooldown<=0 and academy.VoiceReactor.CompactPortrait(viewport.X,viewport.Y,touch)
 local portraitVoiceFolded=portraitIdleVoice and (inputMuted or eligibilityHint or not mic.ready or data.micReady~=true)
 local showVoiceMeter=viewport.Y>=315 and not dockVoice and not retryOnTouchToggle and not portraitVoiceFolded
  and not (not touch and viewport.X>=820 and talkTarget~=nil)
  and not (sustainedControl and not sustainedControl.armed and touch and not academy.gamepad and viewport.X>viewport.Y and viewport.X<820)
 local compactVoice=not showVoiceMeter
 -- Keep the separate warning when a higher-priority state occupies the toggle.
 local wideAccess=showVoiceMeter and viewport.X>=540 and sustainedControl and not sustainedControl.armed
  and not voiceActive and voiceCooldown<=0 and (eligibilityHint or not mic.ready or data.micReady~=true)
  and alive and windowFocused and protectionRemaining<=0 and not knocked and not humanoid.PlatformStand
  and not rolling and not testFlying and not UIS:GetFocusedTextBox()
 if wideAccess then showVoiceMeter=false end
 local inputStatus,inputHelp
 if sustainedControl then
  inputStatus,inputHelp=academy.VoiceReactor.InputStatus(mic,data.micReady,compactVoice,academy.gamepad,wideAccess)
 end
 local aimVisible=gameplayVisible and windowFocused and alive and root~=nil
 academy.reactor:DockTrack(dockVoice and castButton or nil)
 meter.Visible=gameplayVisible and showVoiceMeter;reticle.Visible=aimGui.Enabled and usesCenterAim() and aimVisible and not academy.testAimPoint
 if academy.SoundCheckView and academy.SoundCheckView.Focus then
  local guide=aimVisible and academy.idleOffer=="speaker" and not academy.combatFocus and not devPanel.Visible and not academy.testAimPoint
  if academy.SoundCheckView.Focus(academy.check,guide,aimGui,hud,tracked,reticle.Visible,
   guide and not reticle.Visible and UIS:GetMouseLocation() or nil) then layoutChanged=true end
 end
 if academy.aimFeedback and reticle.Visible then
  local armed=sustainedControl and sustainedControl.armed
  local cooling=armed and voiceCooldown>0 and not voiceActive
  local ready=armed and not cooling and data.micReady==true and beamFloorReady and not inputMuted and not beamBlocked()
   and (voiceActive or not sustainedControl.gate.needsQuiet)
  if sustainedControl and sustainedControl.holdSelected then
   cooling=voiceCooldown>0 and not voiceActive
   ready=not cooling and not beamBlocked()
  end
  academy.aimFeedback:Step(ready,cooling,attackCue and academy.attackCueKind)
 end
 local power=academy.VoiceReactor.Power(captureSource and mic:CapturePower() or mic.power)
 if sustainedControl and sustainedControl.holdSelected then
  power=sustainedControl.voiceMastery and 1 or sustainedRules.HoldPower(sustainedControl.attack and os.clock()-sustainedControl.attack.started or 0)
  academy.reactor:Step(sustainedControl.attack and power or 0,dt,data.settings.reducedShake or platformReducedMotion,true)
 else
  academy.reactor:Step(power,dt,data.settings.reducedShake or platformReducedMotion,mic.ready)
 end
 academy.soccerGuide:Step(dt,data,power,aimVisible and not devPanel.Visible and not (sustainedControl and sustainedControl.holdSelected and not sustainedControl.voiceMastery),
  sustainedControl and sustainedControl.gate.OnPower or Config.VoiceCombat.MinimumPower)
 if academy.beamIllustration then
  academy.beamIllustration=academy.BeamCollection.Step(academy.beamIllustration,data.settings.reducedShake or platformReducedMotion)
 end
 if academy.check and academy.check.trial then
  academy.SoundCheckView.Animate(academy.check,p,data,gameplayVisible and windowFocused and alive and not voiceActive and not devPanel.Visible,
   data.settings.reducedShake or platformReducedMotion)
 end
 local captureRemaining=mic.captureStarted and math.max(0,Config.VoiceCombat.MaxCapture-(os.clock()-mic.captureStarted)) or 0
 local captureHint=captureSource and (captureRemaining>0 and string.format("Speak now • %.1fs left",captureRemaining) or "Window ended • release to fire") or "Hold attack before speaking"
 if sustainedControl then
  captureHint=not alive and (compactVoice and "Respawning" or "Respawning • beams OFF")
   or not windowFocused and (compactVoice and "Attack paused" or "Window inactive • attack paused")
   or protectionRemaining>0 and string.format(compactVoice and "Protected %.1fs" or "Spawn protection • %.1fs",protectionRemaining)
   or (knocked or humanoid.PlatformStand) and (compactVoice and "Recovering" or "Recovering • attack unavailable")
   or rolling and (compactVoice and "Dodging" or "Dodging • attack cancelled")
   or UIS:GetFocusedTextBox()~=nil and (compactVoice and "Typing · paused" or "Typing • attack paused")
   or testFlying and "Turn Fly off"
   or compactVoice and devPanel.Visible and "Close Test Tools"
   or inputStatus
   or not sustainedControl.armed and (compactVoice and (academy.gamepad and academy.narrowTouchActions and "RB/R1"
    or academy.gamepad and "Press to turn on" or touch and "Tap to turn on" or "[E] to turn on")
    or touch and "Beams OFF • tap to turn on" or "Beams OFF • E to turn on")
   or voiceCooldown>0 and academy.VoiceReactor.CooldownStatus(voiceCooldown,sustainedControl.gate.needsQuiet,compactVoice,
    not voiceActive and p:GetAttribute("SustainedInterruptedSequence"),p:GetAttribute("SustainedSequence"))
   or sustainedControl.attack and (voiceActive and string.format(compactVoice and "Firing · %.1fs" or "Attacking • %.1fs left",math.max(0,(p:GetAttribute("SustainedEndsAt") or 0)-serverNow)) or "Starting attack…")
   or os.clock()<(sustainedControl.unconfirmedUntil or 0) and (compactVoice and "Go quiet, then retry" or "Not confirmed • quiet, then retry")
   or not beamFloorReady and (compactVoice and "Enter PvP floor" or "Step onto the PvP floor")
   or sustainedControl.gate.needsQuiet and "Go quiet"
   or sustainedControl.gate.onset>0 and (compactVoice and "Keep speaking" or "Voice detected • keep speaking")
   or academy.trainingNeedsCloser() and "Move closer"
   or "Aim and speak"
  meterFill.BackgroundColor3=voiceActive and Color3.fromRGB(104,222,157)
   or (not sustainedControl.armed or voiceCooldown>0 or sustainedControl.gate.needsQuiet or not beamFloorReady or blocked()) and muted or gold
  academy.voiceThreshold.Visible=sustainedControl.armed and beamFloorReady and voiceCooldown<=0 and windowFocused
   and data.micReady==true and not inputMuted and not beamBlocked()
 end
 meterText.Text=academy.VoiceReactor.Status(
  string.format("%s %d%%\n%s",captureSource and "BEAM POWER" or "LIVE MIC",math.floor(power*100),captureHint),
  localVoiceRetry and "NO MIC ACCESS\nRetry in Settings" or eligibilityHint
   or sustainedControl and not sustainedControl.armed and inputHelp
   or portraitIdleVoice and not portraitVoiceFolded and string.format("LIVE MIC %d%%\nVoice chat unchanged",math.floor(power*100)),
  sustainedControl and not sustainedControl.armed,viewport.X,viewport.Y,touch)
 local shortLandscape=viewport.Y<300 and viewport.X>viewport.Y
 if sustainedControl and sustainedControl.holdSelected then
  meterText.Text=sustainedControl.holdRestriction or voiceCooldown>0 and "BEAM COOLDOWN"
   or sustainedControl.attack and string.format("BEAT %d%%\nRelease to stop",math.floor(power*100))
   or sustainedControl.voiceMastery and "VOICE MASTERY\nHold for full power"
   or "SOLO PvE\nHold to fire · Mic in Settings"
  meterFill.BackgroundColor3=voiceActive and Color3.fromRGB(104,222,157) or muted
 end
 if layoutChanged then
 academy.layoutZone(viewport,touch,saveNotice,shortTabletStatusRail)
 local short=viewport.Y<550
 -- Reflow *before* enlargement. Keep a complete interaction row and a
 -- readable 320-unit card width even in split view or after rotation.
 local scale=academy.dailyLayout and 1 or math.clamp(math.min(academy.menuScaleRequest,
  (viewport.X-24)/348,(viewport.Y-16)/224),1,1.2)
 local compact=not academy.dailyLayout and (viewport.Y/scale<=550 or viewport.X/scale<=545)
 local width=math.min(academy.dailyLayout and 720 or 840,math.floor((viewport.X-24)/scale))
 local micro=compact and viewport.Y<200
 local menuHeight=math.min(760,math.floor((viewport.Y-(micro and 10 or compact and 16 or 76))/scale))
 local sidebarChanged=academy.compactMenu~=compact or academy.appliedMenuScale~=scale
 academy.menuWidth=width
 academy.compactMenu=compact
 academy.appliedMenuScale=scale
 academy.sidebarMenu=compact and menuHeight<195
 menuScale.Scale=scale
 modal.Size=UDim2.fromOffset(width,menuHeight)
 modal.Position=UDim2.new(.5,0,0,compact and 8 or 64+math.floor((viewport.Y-76-menuHeight*scale)/2))
 modal.Close.Position=UDim2.new(1,-56,0,compact and 2 or 10)
 title.Position=UDim2.fromOffset(22,compact and 5 or 15)
 title.TextSize=width<350 and 16 or width<620 and 19 or 24
 academy.menuWave.Visible=width>=620 and not short and not compact
 subtitle.Visible=not short and not compact;subtitle.Size=UDim2.new(1,-44,0,width<620 and 42 or 25)
 local tabY=compact and 54 or width<620 and 102 or 88
 local columns=(width>=620 or shortLandscape and width>=500) and #academy.menuTabs or 3
 local rows=math.ceil(#academy.menuTabs/columns)
 local tabWidth=(width-40-(columns-1)*8)/columns
 local tabLeft,tabGap,tabPitch=20,8,52
 for i,name in ipairs(academy.menuTabs) do
  local b=tabs[name];b.Size=UDim2.fromOffset(tabWidth,44);b.Position=UDim2.fromOffset(tabLeft+((i-1)%columns)*(tabWidth+tabGap),tabY+math.floor((i-1)/columns)*tabPitch);b.TextSize=(width<620 or b.Text=="DUELS & TRAVEL" and tabWidth<150) and 12 or 14
  local decoration=academy.tabIcons[name];academy.layoutTab(b,decoration.icon,decoration.padding,tabWidth)
 end
 local previousContentOffset=content.Size.X.Offset
 content.ScrollBarThickness=compact and 6 or 4
 if compact then
  content.Position=UDim2.fromOffset(14,micro and 48 or 54);content.Size=UDim2.new(1,-28,1,micro and -54 or -64)
 else
  content.Position=UDim2.fromOffset(20,tabY+rows*52);content.Size=UDim2.new(1,-40,1,-(tabY+rows*52+14))
 end
 for _,tab in pairs(tabs) do tab.Visible=not academy.dailyLayout and not compact end
 if academy.deck then
  local home=selected=="Home"
  local inset=(home or academy.dailyLayout) and 22 or 60
  title.Position=UDim2.fromOffset(inset,compact and 5 or 15)
  title.Size=UDim2.new(1,-inset-(compact and (width>=470 and 158 or 84) or 64),0,36)
  academy.homeButton.Position=UDim2.fromOffset(8,compact and 2 or 10)
  academy.scrollHint.Text=width>=470 and "SCROLL ↓" or "↓"
  academy.scrollHint.TextSize=width>=470 and 12 or 20
  academy.scrollHint.Size=UDim2.fromOffset(width>=470 and 86 or 18,44)
  academy.scrollHint.Position=UDim2.new(1,width>=470 and -151 or -82,0,2)
  academy.deck:Layout(width,menuHeight)
  if academy.layoutRecordsHeader then academy.layoutRecordsHeader() end
  if academy.layoutArcade then academy.layoutArcade() end
  if home then
   for _,tab in pairs(tabs) do tab.Visible=false end
   subtitle.Visible=menuHeight>=470
   subtitle.Size=UDim2.new(1,-44,0,24)
  end
 end
 if academy.dailyLayout then
  local daily=academy.DailyRewards.Metrics(viewport)
  local y=daily.header
  modal.Size=UDim2.fromOffset(width,daily.height)
  modal.Position=UDim2.new(.5,0,0,daily.top)
  if y==54 then
   subtitle.Visible=false
   modal.Close.Position=UDim2.new(1,-56,0,2)
   title.Position=UDim2.fromOffset(22,6)
  end
  content.Position=UDim2.fromOffset(14,y);content.Size=UDim2.new(1,-28,1,-y-10)
 end
 if width~=lastLayoutWidth or sidebarChanged or content.Size.X.Offset~=previousContentOffset or selected=="Rewards" or selected=="Settings" or selected=="Screams" or selected=="Map" or (selected=="Shop" and ShopUI.FeatureLayout(viewport.X,viewport.Y)~=academy.shopFeatureLayout)
  or (selected=="Quests" and academy.hallWorld) then
  lastLayoutWidth=width
  academy.shopFeatureLayout=ShopUI.FeatureLayout(viewport.X,viewport.Y)
  if modal.Visible then render() end
 end
 -- Keep desktop controls compact; smaller displays retain readable button text.
 local stackedActions=academy.layoutActions(viewport,touch,shortLandscape)
 local splitTalkLane=stackedActions and viewport.Y<205
 local miniLayout=(academy.hideMap or academy.hideHUDMap) and academy.noMiniMapLayout or CityMap.MiniLayout(viewport,touch,data.devAccess==true)
 local toolsBesideMap=not touch and NoticeLayout.DesktopTestBesideMap(viewport.X,viewport.Y,miniLayout)
 local compactTestWidth=touch and NoticeLayout.CompactTouchTestWidth(viewport.X,viewport.Y,miniLayout)
 if academy.portraitRail(viewport.X,viewport.Y,touch) or touch and viewport.X>=310 and viewport.X<356 and viewport.X>viewport.Y then compactTestWidth=64 end
 -- Leave the Rally Point sign visible at spawn. Notices retain the larger reserved lane.
 if touch and academy.hideMap and viewport.X>viewport.Y and viewport.Y<540 then compactTestWidth=48 end
 -- On tester phones stack the two launchers in one narrow column so the
 -- command list stays clear of center aim. Leave expanded maps untouched.
 local narrowTools=touch and data.devAccess==true and viewport.X>=600 and viewport.X<820
  and viewport.Y>=280 and viewport.Y<392 and not miniLayout.expanded
 if narrowTools then
  compactTestWidth=48
  if miniLayout.available then miniLayout.width=48 end
 end
 local testWidth=(splitTalkLane or toolsBesideMap) and 44 or compactTestWidth or stackedActions and 84 or viewport.X<432 and 86 or 112
 testButton.Size=UDim2.fromOffset(testWidth,44)
 testButton.TextSize=stackedActions and 12 or 14
 testButton.Text=(splitTalkLane or toolsBesideMap or compactTestWidth) and "TEST" or "TEST TOOLS"
 if miniMapButton then
  miniMapButton.Size=UDim2.fromOffset(miniLayout.width,miniLayout.height);miniMapButton.Position=UDim2.new(1,-miniLayout.width-14,0,14)
  miniMapHolder.Visible=miniLayout.expanded;miniMapAvailable=miniLayout.available
 end
 local testTop
 if toolsBesideMap then testTop=14
 elseif miniLayout.available then testTop=14+miniLayout.height+8
 elseif touch then testTop=math.clamp(viewport.Y-195-44,0,14)
 else testTop=math.clamp(viewport.Y-148,0,14) end
 local testInset=toolsBesideMap and miniLayout.width+22 or splitTalkLane and 10 or 14
 testButton.Position=UDim2.new(1,-testWidth-testInset,0,testTop)
 hud.Position=(touch or viewport.X<820) and UDim2.fromOffset(14,academy.phoneBossRail and viewport.Y>=304 and 76 or data.devAccess==true and viewport.X<356 and miniLayout.height+74 or 64) or UDim2.new(0,14,1,-108)
 -- Desktop combat starts 274px from the right, with the card inset 14px plus an 8px gap.
 local compactDesktop=not touch and viewport.X>=480 and viewport.X<820 and viewport.Y>=150
  and (viewport.Y<158 or (viewport.X<530 and viewport.Y<260))
 local touchStatusWidth=academy.phoneBossRail and 242 or academy.packedTouchActions and math.min(218,academy.touchActionRail-14)
 if touch and viewport.X>=310 and viewport.X<356 and viewport.X>viewport.Y then
  hud.Position=UDim2.fromOffset(14,64)
 end
 -- Reserve the right column for Daily (64 px, 14 px inset, 8 px gap).
 if academy.portraitRail(viewport.X,viewport.Y,touch) then
  hud.Position=UDim2.fromOffset(14,64)
  touchStatusWidth=math.min(242,viewport.X-100)
 elseif viewport.X>=310 and viewport.X<342 then
  touchStatusWidth=math.min(touchStatusWidth or 218,viewport.X-100)
 end
 academy.layoutStatusCard(touch and shortLandscape,touchStatusWidth or (compactDesktop and math.min(218,viewport.X-296) or nil))
 if academy.check and academy.check.compact then hud.Size=UDim2.fromOffset(math.min(hud.Size.X.Offset,164),hud.Size.Y.Offset) end
 academy.fold:Layout(academy.folded or academy.check and academy.check.compact,viewport,touch)
 academy.foldNext=0
 local trackerY=(touch or viewport.X<820) and math.max(data.devAccess==true and viewport.X<356 and miniLayout.height+170 or 160,data.devAccess==true and viewport.X<406 and miniLayout.height+74 or 0) or 64
 -- At 388 px the full tracker clears the right column. Below that, reserve
 -- both shortcuts below Map and Test before placing the active objective.
 if viewport.X>=310 and viewport.X<388 and viewport.Y>=530 and not academy.hideMap then
  local belowActions=math.max(184,miniLayout.height+(data.devAccess==true and 190 or 138))
  if belowActions+50<=viewport.Y-203 then trackerY=math.max(trackerY,belowActions) end
 end
 local trackerX,trackerTop,trackerWidth,trackerHeight,canShare,centerTracker=academy.layoutObjectiveNav(viewport,touch,stackedActions,academy.gamepad,trackerY)
 academy.guideMayUseTracker=canShare==true
 tracked.Position=UDim2.fromOffset(trackerX,trackerTop)
 tracked.Size=UDim2.fromOffset(trackerWidth,trackerHeight)
 tracked.TextTransparency=academy.check and academy.check.trim and 1 or 0
 if academy.check and academy.check.trim then tracked.Size=UDim2.fromOffset(90,trackerHeight) end
 tracked.TextSize=trackerHeight==56 and 12 or 13
 local meterWidth,meterHeight=academy.VoiceReactor.Layout(viewport.X,touch,viewport.Y)
 local slimMeter=centerTracker and viewport.Y>=315
 meter.RecentAmplitude.Visible=not slimMeter
 if slimMeter then
  -- Keep live power under the status card while the guide occupies the bottom center.
  meter.Size=UDim2.fromOffset(math.min(meterWidth,trackerX-22),56)
  meter.Position=UDim2.fromOffset(14,trackerY+4)
 else
  meter.Size=UDim2.fromOffset(meterWidth,meterHeight)
  meter.Position=UDim2.new(.5,-meterWidth/2,1,-meterHeight-((not touch and viewport.X<820) and 116 or 12))
 end
 local testBottom=testTop+44
 local bottomReserve=(touch and 189 or 96)+14
 local belowHeight=viewport.Y-(testBottom+8)-bottomReserve
 -- In a short side panel reserve two full 44 px commands and their gap.
 local compactList=viewport.Y-14-bottomReserve<175
 academy.sizeTestList(compactList)
 local panelWidth=viewport.X<432 and 212 or compactList and 218 or 230
 if belowHeight>=240 then
  devPanel.Position=UDim2.new(1,viewport.X<432 and -226 or -244,0,testBottom+8)
  devPanel.Size=UDim2.fromOffset(panelWidth,math.min(330,belowHeight))
 else
  local rightColWidth=narrowTools and testWidth or math.max(miniLayout.available and miniLayout.width or 0,viewport.X<432 and 86 or 112)
  local panelTop=math.clamp(viewport.Y-bottomReserve-120,4,14)
  devPanel.Position=UDim2.fromOffset(math.max(8,viewport.X-(rightColWidth+22+panelWidth)),panelTop)
  devPanel.Size=UDim2.fromOffset(panelWidth,math.clamp(viewport.Y-bottomReserve-panelTop,73,330))
 end
 end
 academy.placeActions(viewport,touch,gameplayVisible,layoutChanged)
 if modal.Visible and selected=="Home" then academy.deck:Step(os.clock(),platformReducedMotion or data.settings.reducedShake) end
 if modal.Visible and selected=="Quests" and academy.duelBeat then
  academy.duelBeat(os.clock(),platformReducedMotion or data.settings.reducedShake)
 end
 if buttonFeedback and buttonFeedback.responses then
  local available=gameplayVisible and alive and not knocked and windowFocused and not devPanel.Visible
   and sustainedControl and not voiceActive and beamFloorReady and not beamBlocked()
   and (sustainedControl.armed and data.micReady==true or sustainedControl.holdSelected and not sustainedControl.holdRestriction)
  local stamp=os.clock()
  buttonFeedback.responses:Cooldown(character,p:GetAttribute("SustainedReadyAt") or 0,voiceCooldown,available,stamp)
  buttonFeedback.responses:Step(stamp,windowFocused and not GuiService.MenuIsOpen and (modal.Visible or gameplayVisible and alive))
 end
 hud.Visible=gameplayVisible;controls.Visible=gameplayVisible
 -- Keep the fight readable without hiding a running quest deadline.
 local combatQuest=data.activeQuest=="arena" or data.activeQuest=="dodge" or data.activeQuest=="crowd" or data.activeQuest=="practice_beams" or data.activeQuest=="arena_assist"
 local showQuest=not academy.combatFocus and (not data.inWarZone or combatQuest) or (data.questTime or 0)>0
 academy.trainingMovement=(knocked or humanoid and humanoid.PlatformStand) and "KNOCKDOWN" or rolling and "FINISH DODGE" or nil
 local guideVisible=academy.guideTarget~=nil and (not academy.hideQuestHUD
  or academy.guideSelection~=nil and academy.guideSelection.kind~="quest")
 academy.compactObjective.Visible=academy.shortObjective and gameplayVisible
  and (not academy.combatFocus or (data.questTime or 0)>0)
  and not academy.folded
  and (not academy.hideQuestHUD or guideVisible)
  and (showQuest or not data.activeQuest and academy.guideTarget and academy.guideTarget.minimumLevel and academy.guide:GetStatus()=="Arrived")
  and not devPanel.Visible and (tracked.Text~="" or academy.guideTarget~=nil)
 local guideUsesTracker=false
 do
  local x,y,w,h,compact=academy.guideLayout(viewport,touch,tracked.Position.Y.Offset)
  if not data.activeQuest and academy.portraitRail(viewport.X,viewport.Y,touch) then x=nil end
  if not x and academy.guideMayUseTracker and not data.activeQuest and showQuest then
   -- The selected route takes the idle objective's lane only while it needs it.
   x,y=tracked.Position.X.Offset,tracked.Position.Y.Offset
   w,h=tracked.Size.X.Offset,tracked.Size.Y.Offset
   guideUsesTracker=true
  end
  academy.guidePanel.Visible=not academy.shortObjective and x~=nil and gameplayVisible and not devPanel.Visible and guideVisible and not academy.folded and not academy.combatFocus
  if academy.guidePanel.Visible then
   academy.guidePanel.Position=UDim2.fromOffset(x,y);academy.guidePanel.Size=UDim2.fromOffset(w,h)
   local status,distance,bearing,stepCue,leg=academy.guide:GetStatus(true)
   local selection=academy.guideSelection
   local heading=compact and "" or academy.guideTarget.label.."\n"
   if status=="Jump the chain" then
    heading="Jump the chain\n"
    status="Water kills"
    distance=nil
   elseif leg=="approach" and not compact then
    heading="Astral chain entrance\n"
   end
   local trainingCue=academy.trainingGuideCue(status,false,voiceCooldown,protectionRemaining>0)
   if trainingCue then
    status=trainingCue
    distance=nil
    if guideUsesTracker then
     heading=""
     status..="\nFighters "..((data.combatChallenges or {}).fighters or 0).."/3"
    end
   end
   if status=="Arrived" and selection.kind=="place" and selection.id=="hall_portal" then
    status=academy.portalPromptHint()
    distance=nil
   end
   if status=="Arrived" and selection.kind=="speaker" then
    status="Face ring · Menu › Beams"
    distance=nil
   end
   if status=="Arrived" then
    local interaction=academy.questGuideArrival(selection)
    if interaction then status=interaction;distance=nil end
   end
   if status=="Arrived" and academy.guideTarget.minimumLevel then
    status=academy.bossGuideArrival(selection.id,serverNow,voiceCooldown,protectionRemaining>0,voiceActive)
    distance=nil
   end
   if status=="Route unavailable" then status=stepCue or (compact and "No route" or status) end
   if status=="Follow the markers" and distance then
    status=stepCue or (bearing and "Follow markers · "..bearing) or "Follow markers"
   end
   local text=heading..status
   if academy.guideText.Text~=text then academy.guideText.Text=text end
  end
 end
 tracked.Visible=not academy.hideQuestHUD and not academy.shortObjective and gameplayVisible and tracked.Text~="" and showQuest and not Config.ResonanceLayout
  and not academy.folded
  and not (guideUsesTracker and academy.guidePanel.Visible)
  and not (academy.guidePanel.Visible and not data.activeQuest and academy.guideSelection and academy.residentStops[academy.guideSelection.kind])
 -- Reserve the timed quest after this frame's safe-area layout and visibility.
 academy.focusCounter(academy.combatFocus,serverNow,arenaActive)
 zone.Visible=gameplayVisible and (not academy.hideSafeStatus or academy.zoneWarning) and not academy.focusBanner
 academy.trainingGuideButton.Visible=tracked.Visible and not devPanel.Visible and academy.canGuideTraining()
 if (academy.folded or academy.check and academy.check.compact) and gameplayVisible and (os.clock()>=academy.foldNext or academy.foldHit~=academy.incomingHit.Visible) then
  academy.foldHit=academy.incomingHit.Visible
  academy.foldNext=os.clock()+.1
  local risk=data.testSession or data.recoveryWarning or data.savingAvailable==false or data.savingDelayed
  local objective=not academy.combatFocus or (data.questTime or 0)>0
  local speaker=academy.idleOffer=="speaker" and academy.check and academy.check.compact and tracked.Visible and not academy.check.trim
  academy.fold:Step(objective and (speaker and "Sound check" or HudFold.Objective(data,Config,academy,tracked.Text)) or nil,
   viewport.X<820 and risk and progress or nil)
 end
 local now=workspace:GetServerTimeNow();local protected=math.max(0,(p:GetAttribute("ProtectionEnds") or 0)-now)
 local castCaption
 if sustainedControl then
  -- Keep the next voice action on the toggle when the meter has no lane.
  local status
  local wideDock=dockVoice and viewport.X>=540 and viewport.Y>=300
  local roomForAccessHint=wideDock or portraitVoiceFolded or wideAccess
  if compactVoice or protectionRemaining>0 or inputMuted or eligibilityHint or not mic.ready or data.micReady~=true or sustainedControl.armed and (voiceActive or voiceCooldown>0) then
   status=captureHint
   if inputMuted then
    status=wideAccess and "Mic muted · Unmute in Roblox" or "Unmute in Roblox"
   elseif localVoiceRetry then
    status=retryOnTouchToggle and (academy.narrowTouchActions and "Mic settings" or "Open mic settings") or (wideDock or wideAccess) and "No mic access · Retry in Settings"
     or academy.narrowTouchActions and "Retry voice" or eligibilityHint
   elseif localVoiceStalled then
    status=roomForAccessHint and "Voice check stuck · Wait or rejoin" or "Voice check stuck"
   elseif eligibilityHint then
    status=data.voiceStatus=="denied" and (roomForAccessHint and "Voice required · Roblox settings" or "Check voice settings")
     or data.voiceStatus=="unavailable" and (roomForAccessHint and "Voice delayed · Auto-retrying" or "Voice check delayed") or "Checking voice"
   elseif wideDock and not academy.phoneActionDock and status=="Tap to turn on" then
    status="Tap to turn on · Voice chat unchanged"
   end
  end
  castButton.TextSize=(academy.phoneActionDock or academy.stackedTouchActions or academy.narrowTouchActions) and 12 or 13
  local inlineTitle=narrowVoiceDock and (sustainedControl.armed and "BEAMS ON · Talk can fire · Tap OFF" or "BEAMS OFF · Voice unchanged")
   or portraitVoiceFolded and "BEAMS: OFF · Voice chat unchanged"
   or castVoiceTitle(academy,castButton,viewport,touch,academy.gamepad,sustainedControl.armed)
  local showMark=not sustainedControl.holdSelected and not inlineTitle and not wideAccess and not academy.stackedTouchActions and not academy.narrowTouchActions
   and (not academy.inputShortcut or castButton.Size.X.Offset>=176)
  if academy.castVoiceMark and academy.castVoiceMark.Visible~=showMark then academy.castVoiceMark.Visible=showMark end
  castCaption=screamToggleLabel(sustainedControl.armed,touch,testFlying and "Turn Fly off" or status,academy.gamepad,academy.narrowTouchActions,inlineTitle)
  if sustainedControl.holdSelected then
   local hotkey=academy.gamepad and "RB/R1" or touch and "HOLD" or "[E]"
   local prompt=sustainedControl.holdRestriction or testFlying and "Fly off" or protected>0 and "Shielded"
    or voiceCooldown>0 and string.format("Wait %.1fs",voiceCooldown)
    or sustainedControl.attack and (voiceActive and "Release" or "Starting")
    or os.clock()<(sustainedControl.unconfirmedUntil or 0) and "Try again"
    or touch and not academy.gamepad and "to fire" or "Hold to fire"
   castCaption=(sustainedControl.voiceMastery and "100% · " or "PvE · ")..hotkey.."\n"..prompt
  end
 else
  castCaption=testFlying and "TURN FLY OFF" or protected>0 and "PROTECTED "..math.ceil(protected).."s" or os.clock()<nextCast and string.format("BEAM %.1fs",nextCast-os.clock()) or captureSource and (captureRemaining>0 and "SPEAK • RELEASE" or "RELEASE TO FIRE") or academy.gamepad and "HOLD BEAM [RB/R1]" or "HOLD BEAM [E]"
 end
 if castCaption~=academy.castCaption then
  castButton.Text=castCaption
  academy.castCaption=castCaption
 end
 -- Keep attack duration/cooldown distinct from live microphone loudness.
 voiceTimeTrack.Visible=sustainedControl~=nil and alive and protected<=0 and (voiceActive or (voiceCooldown or 0)>0)
 if voiceTimeTrack.Visible then
  local fraction
  if voiceActive then
   fraction=math.max(0,(p:GetAttribute("SustainedEndsAt") or 0)-serverNow)/sustainedRules.MaxDuration
   voiceTimeFill.BackgroundColor3=Color3.fromRGB(104,222,157)
  else
   fraction=1-voiceCooldown/sustainedRules.Cooldown
   voiceTimeFill.BackgroundColor3=muted
  end
  voiceTimeFill.Size=UDim2.fromScale(math.clamp(fraction,0,1),1)
 end
 if academy.setBeamFace then
  local armed=sustainedControl.armed and windowFocused and data.micReady==true and not beamBlocked()
  if sustainedControl.holdSelected then armed=windowFocused and not beamBlocked() end
  academy.setBeamFace(armed,voiceActive and sustainedControl.attack~=nil,voiceCooldown>0)
 else
  castButton.BackgroundColor3=protected>0 and muted or gold
 end
 local cd=math.max(0,(p:GetAttribute("DodgeReady") or 0)-now)
 local extraCD=data.movementPass and not (data.hallCard and data.hallCard.active) and math.max(0,(p:GetAttribute("ExtraDodgeReady") or 0)-now)
 local charges=extraCD and cd<=0 and extraCD<=0 and 2 or 1
 if extraCD then cd=math.min(cd,extraCD) end
 local dodgeStatus
 local dodgeWaiting=not alive or not root or root.Anchored or rolling or knocked or humanoid.PlatformStand or humanoid.Sit or humanoid.SeatPart
 local narrowActions=academy.narrowTouchActions
 if protected>0 then dodgeStatus=narrowActions and "SHIELD" or "SHIELDED"
 elseif cd<=0 then
  if dodgeWaiting then
   dodgeStatus="WAIT"
  elseif humanoid.FloorMaterial==Enum.Material.Air then dodgeStatus="LAND FIRST" end
 end
 dodgeButton.TextSize=narrowActions and 11 or dodgeStatus and 12 or 14
 local dodgeCaption
 if dodgeStatus then dodgeCaption="DODGE\n"..(narrowActions and dodgeStatus=="LAND FIRST" and "LAND" or dodgeStatus)
 elseif cd>0 then dodgeCaption=string.format(narrowActions and "DODGE\n%.1fs" or "DODGE %.1fs",cd)
 elseif extraCD then
  local hint=(touch or narrowActions) and "" or academy.gamepad and " [LB/L1]" or " [Q]"
  dodgeCaption="DODGE ×"..charges..hint
 else dodgeCaption=academy.gamepad and not narrowActions and "DODGE [LB/L1]" or touch and "DODGE" or "DODGE [Q]" end
 if dodgeCaption~=academy.dodgeCaption then
  dodgeButton.Text=dodgeCaption
  academy.dodgeCaption=dodgeCaption
 end
 local rest=p:GetAttribute("SprintCooldown") or 0;local charge=p:GetAttribute("SprintCharge") or Config.SprintDuration
 sprintButton.TextSize=narrowActions and 11 or 14
 local sprintCaption
 if p:GetAttribute("EchoBoardRiding")==true then
  sprintCaption=narrowActions and "DISMOUNT" or academy.gamepad and "DISMOUNT [L3]" or touch and "DISMOUNT" or "DISMOUNT [G]"
 elseif data.infiniteStamina==true then
  sprintCaption=narrowActions and "SPRINT\n∞" or "SPRINT ∞"..(academy.gamepad and " [L3]" or touch and "" or " [SHIFT]")
 elseif narrowActions then
  sprintCaption=string.format(rest>0 and "REST\n%.1fs" or "SPRINT\n%.1fs",rest>0 and rest or charge)
 else
  sprintCaption=rest>0 and string.format("REST %.1fs",rest) or string.format("SPRINT %.1fs",charge)..(academy.gamepad and " [L3]" or touch and "" or " [SHIFT]")
 end
 if sprintCaption~=academy.sprintCaption then
  sprintButton.Text=sprintCaption
  academy.sprintCaption=sprintCaption
 end
 academy.staminaFill.Size=UDim2.fromScale(math.clamp(charge/Config.SprintDuration,0,1),1)
 if aimVisible and (layoutChanged or academy.actionAimDirty) and aimInfo.Text~="" then
  academy.layoutAimCard(viewport,touch,topDamageLane,academy.bossAimCard,academy.trainerAimCard,academy.pvpAimCard)
 end
 if not aimVisible or not (aimInfo.Parent and aimInfo.Parent.Enabled) or academy.focusBanner then
  aimInfo.Visible=false;academy.setDesktopBossAimInset(nil,viewport,touch,topDamageLane);academy.updateAimedBossPlate()
 elseif layoutChanged then
  academy.updateAimedBossPlate(academy.hiddenBossPlate and academy.hiddenBossPlate.Parent,viewport,touch)
 end
 if screamEffectsUsed then ScreamEffects.Step() end
 if sustainedBeams then
  local now=os.clock();sustainedBeams:Expire(now,BeamVisuals.MoveMouth)
  beamFrame+=dt
  if beamFrame>=1/30 then
   beamFrame%=1/30
   local camera=workspace.CurrentCamera
   if camera then
    local attack=sustainedControl.attack
    local contactAllowed=windowFocused and not beamBlocked() and attack and attack.acknowledged and p:GetAttribute("SustainedActive")==true and p:GetAttribute("SustainedSequence")==attack.sequence
    local viewer=camera.CFrame.Position
    local avatar=alive and root and root.Position or nil
    academy.crowded=BeamVisuals.IsCrowded(sustainedBeams.entries,viewer)
    -- A committed local warning outranks even a single remote flourish.
    local warning=academy.zoneBossCue or academy.trainingWarning
    local crowded=academy.crowded or lowQuality or warning~=nil and warning~=false
    local ownTestKey="test:"..p.UserId
    for id,entry in pairs(sustainedBeams.entries) do
     local incoming=type(id)=="number" and id~=p.UserId
     entry.visual.lanePriority=warning and true or false
     BeamVisuals.Animate(entry.visual,now,viewer,data.settings.reducedShake,(contactAllowed and entry.visual.contactSequence==attack.sequence)==true,platformReducedMotion,crowded and id~=p.UserId and id~=ownTestKey,incoming,avatar,id==p.UserId or id==ownTestKey)
    end
   end
  end
 end
 -- A current local acknowledgement, not visual-packet arrival order, owns launch feedback.
 local screenAttack=sustainedControl and sustainedControl.attack
 if screenAttack and screenAttack.acknowledged and screenAttack.sequence>beamScreenFeedback.sequence
  and p:GetAttribute("SustainedActive")==true and p:GetAttribute("SustainedSequence")==screenAttack.sequence then
  local launchColor=academy.beamColor()
  beamScreenFeedback:Begin(screenAttack.sequence,os.clock(),launchColor,screenFeedbackAllowed())
  if academy.onLaunchFeedback then academy.onLaunchFeedback() end
 end
 -- Pause queue time while covered, too small, interacting, or overflow remains unseen.
 local noticeMap=not academy.hideMap and not academy.hideHUDMap and CityMap.MiniLayout(viewport,touch,data.devAccess==true) or nil
 local noticeLayout=NoticeLayout.Get(viewport.X,viewport.Y,touch,noticeMap,data.devAccess==true,talkTarget~=nil,
  hud.Visible and hud.AbsolutePosition-gui.AbsolutePosition,hud.AbsoluteSize,
  math.max(tracked.Visible and tracked.AbsolutePosition.Y+tracked.AbsoluteSize.Y or 0,
   academy.guidePanel.Visible and academy.guidePanel.AbsolutePosition.Y+academy.guidePanel.AbsoluteSize.Y or 0)-gui.AbsolutePosition.Y,
  touch and zone.AbsolutePosition.X+zone.AbsoluteSize.X-gui.AbsolutePosition.X,academy.statusBadgeArea,
  touch and talkTarget and talkTarget:GetAttribute("TrainingTier")~=nil,academy.trainerAimCard,
  notifications.active and notifications.active.key=="travel" and not devPanel.Visible
   and not aimInfo.Visible and not hitText.Visible,academy.phoneBossRail)
 local discovery=notifications.active and notifications.active.discovery
 if notifications.active and (notifications.active.key=="beamUnlock" or discovery) and not modal.Visible and not devPanel.Visible then
  local right=noticeMap and noticeMap.available and viewport.X-noticeMap.width-22 or viewport.X-14
  if data.devAccess then right=math.min(right,viewport.X-134) end
  if discovery and viewport.X<480 then
   -- The portrait header already holds HP and the save status. Use the
   -- measured space below objectives, retaining the normal Talk bounds.
   if noticeLayout.available and noticeLayout.width>=162 and noticeLayout.height>=44 then
    noticeLayout.unlock=true
    noticeLayout.width=math.min(244,noticeLayout.width)
    noticeLayout.height=44
   end
  else
   noticeLayout=NoticeLayout.Unlock(viewport.X,viewport.Y,right) or noticeLayout
  end
  noticeLayout.still=platformReducedMotion or data.settings and data.settings.reducedShake
 end
 if devPanel.Visible and noticeLayout.available then
  local corner=devPanel.AbsolutePosition-gui.AbsolutePosition
  local room=math.floor(corner.X-noticeLayout.x-8)
  if touch and academy.testAimPoint and viewport.X>viewport.Y and viewport.Y<392 then
   room=math.min(room,math.floor(viewport.X*.5-48-noticeLayout.x))
  end
  if NoticeLayout.Overlaps(noticeLayout,{x=corner.X,y=corner.Y,width=devPanel.AbsoluteSize.X,height=devPanel.AbsoluteSize.Y}) then
   -- Keep the NOTICE shortcut and pause the queue if even a narrow card would cover a command.
   if room>=120 then noticeLayout.width=room else noticeLayout.available=false end
  end
 end
 if modal.Visible then
  noticeLayout=NoticeLayout.Modal(viewport.X,viewport.Y,shortLandscape,selected=="Rewards" and modal.Position.Y.Offset)
  if academy.compactMenu then
   local w=math.min(460,(academy.menuWidth-128)*academy.appliedMenuScale)
   noticeLayout={x=(viewport.X-w)*.5,y=10,width=w,height=44,available=w>=120}
  end
  if notifications.active and notifications.active.key=="beamUnlock" and viewport.X>=300 then
   local w=math.min(370,viewport.X-152)
   noticeLayout={x=math.floor((viewport.X-w)/2),y=8,width=w,height=44,available=true,unlock=true,
    still=platformReducedMotion or data.settings and data.settings.reducedShake}
  end
 end
 local noticeVisible=(gameplayVisible or modal.Visible) and windowFocused and not GuiService.MenuIsOpen and not academy.combatFocus
 local noticeNow=os.clock()
 local noticeDeferred=academy.deferArrivalNotice(shortLandscape,arenaActive)
 if discovery and (alive==false or modal.Visible or devPanel.Visible or academy.trainingWarning
  or screenAttack or hitText.Visible or data.hallCard and data.hallCard.active) then noticeDeferred=true end
 noticeView:Update(notice,noticeLayout,noticeVisible and not noticeDeferred,noticeNow,viewport.X<820 and 14 or 16,notifications.active,academy.gamepad)
 local nextNotice=notifications:Step(dt,noticeView:CanAdvance())
 if nextNotice~=notice then
  notice=nextNotice;noticeDeferred=academy.deferArrivalNotice(shortLandscape,arenaActive)
  -- A newly promoted discovery needs its own placement and safety checks.
  if notifications.active and notifications.active.discovery then noticeDeferred=true end
  noticeView:Update(notice,noticeLayout,noticeVisible and not noticeDeferred,noticeNow,viewport.X<820 and 14 or 16,notifications.active,academy.gamepad)
 end
 local trainerRail=noticeLayout.trainerAim
 local trainerNotice=noticeView.visible and touch and viewport.X>=820 and viewport.Y>=540 and viewport.X>viewport.Y
  and noticeView.layout or nil
 if trainerRail and trainerNotice and NoticeLayout.Overlaps(trainerRail,trainerNotice) then trainerRail=nil end
 local previousTrainerRail=academy.trainerAimRail
 academy.trainerAimRail=trainerRail
 academy.trainerAimNotice=trainerNotice
 if academy.trainerAimCard and aimVisible and aimInfo.Text~="" then
  if (trainerRail and trainerRail.x)~=(previousTrainerRail and previousTrainerRail.x) then
   academy.layoutAimCard(viewport,touch,topDamageLane,academy.bossAimCard,academy.trainerAimCard,academy.pvpAimCard)
  end
  local trainerShown=aimInfo.Parent and aimInfo.Parent.Enabled and academy.trainerAimClear()
  if aimInfo.Visible~=(trainerShown==true) then aimInfo.Visible=trainerShown==true end
 end
 title.Visible=not (modal.Visible and noticeView.visible and (shortLandscape or academy.compactMenu or selected=="Rewards" and modal.Position.Y.Offset<64))
 if academy.recordsButton then
  academy.recordsButton.Visible=modal.Visible and title.Visible and academy.recordEntry==true
  academy.arcadeButton.Visible=modal.Visible and title.Visible and selected=="Home"
 end
 if academy.scrollHint then
  local scroll=selected=="Home" and academy.deck.root or content
  academy.scrollHint.Visible=modal.Visible and not academy.arcadeOpen and academy.compactMenu and title.Visible
   and scroll.AbsoluteCanvasSize.Y-scroll.CanvasPosition.Y>scroll.AbsoluteWindowSize.Y+4
 end
 shop.Visible=not GuiService.MenuIsOpen and not academy.partyOpen and not (conversationPanel and conversationPanel.Visible) and not (modal.Visible and selected=="Rewards")
  and not (modal.Visible and (noticeView.visible or shortLandscape or academy.compactMenu))
 local questShortcut=notice~="" and not (notifications.active and notifications.active.discovery)
  and (not noticeLayout.available or noticeDeferred) and gameplayVisible and windowFocused and "NOTICE" or questLauncherText()
 -- Reuse the notice slot at safe spawn. Notices and pending claims keep priority.
 if questShortcut=="QUESTS" and hallApron and Config.ResonanceTravel and gameplayVisible then questShortcut="DUELS\n& TRAVEL" end
 academy.noticeShortcut=questShortcut=="NOTICE"
 local hiddenGearReceipt=academy.noticeShortcut and notifications.active and notifications.active.key=="gearReceipt"
 local hiddenTrainingReward=questShortcut=="NOTICE" and notifications.active and notifications.active.key=="trainingReceipt"
 local hiddenKnockout=academy.noticeShortcut and notifications.active and notifications.active.key=="knockout"
 local shortcutText=hiddenKnockout and "KNOCK\nOUT" or hiddenGearReceipt and "GEAR" or hiddenTrainingReward and "REWARD" or academy.shortObjective and questShortcut~="NOTICE" and questShortcut~="QUESTS" and "REWARD" or questShortcut
 if questsToggle.Text~=shortcutText then questsToggle.Text=shortcutText end
 local shortcutVisible=shop.Visible and not modal.Visible and questShortcut~="QUESTS" and not academy.combatFocus
 if questsToggle.Visible~=shortcutVisible then questsToggle.Visible=shortcutVisible end
 academy.passesToggle.Visible=shop.Visible and gameplayVisible and not devPanel.Visible and not academy.combatFocus
 if academy.compactObjective.Visible then academy.refreshCompactObjective(questsToggle.Visible,voiceCooldown,serverNow,protectionRemaining>0,voiceActive) end
 talkButton.Visible=talkTarget~=nil and gameplayVisible
 talkButton.Size=UDim2.fromOffset(academy.stackedTouchActions and (viewport.Y<205 and 44 or 84) or noticeLayout.baseTalkWidth or 120,touch and 44 or 34)
 if academy.stackedTouchActions then
  -- The top lane is the only shared space above the stock Jump button on the shortest canvas.
  talkButton.Position=viewport.Y<205 and UDim2.new(1,-102,0,0) or UDim2.new(1,-98,0,50)
 elseif noticeView.visible and noticeLayout.moveTalk then
  talkButton.Position=UDim2.fromOffset(noticeLayout.talkX,noticeLayout.talkY)
 elseif noticeLayout.baseTalkX then
  talkButton.Position=UDim2.fromOffset(noticeLayout.baseTalkX,noticeLayout.baseTalkY)
 else
  talkButton.Position=UDim2.new(.5,-60,1,touch and -249 or -108)
 end
 academy.presentTalk(talkButton,talkTarget,touch,shortLandscape,academy.gamepad,viewport)
 for _,passive in ipairs({hud,tracked,zone,saveNotice,meter,academy.guidePanel})do
  if noticeView:Overlaps(passive,gui) or noticeView:Overlaps(passive,gui,talkButton) then passive.Visible=false end
 end
 academy.DailyRewards.Position(academy.gift,viewport,miniMapButton,testButton,academy.passesToggle.Visible and not academy.touchFlight and not (noticeView.visible and noticeView.layout.unlock),academy.gamepad,remotes,academy.hideMap and controls.Position,
  academy.invite,gui.AbsolutePosition,controls,talkButton,noticeView.root,tracked,academy.guidePanel,hud,zone,questsToggle,academy.stockJump)
 academy.refreshBoost(viewport,touch,gameplayVisible,noticeNow)
 if academy.damageReadout.phase then
  academy.stepDamageReadout(noticeNow,dt,gameplayVisible and windowFocused and alive and not devPanel.Visible)
 end
 if academy.quickSlots then
  academy.quickSlots:Step(gameplayVisible and windowFocused and alive and not devPanel.Visible and not p:GetAttribute("TestFlight"),
   touch,academy.gamepad,os.clock(),academy.nativeRegions)
 end
 beamScreenFeedback:Step(os.clock(),screenFeedbackAllowed(),data.settings.reducedShake or platformReducedMotion)
 cueContext();gameplayAudio:Step(os.clock(),dt)
 gameplayAudio:ObserveMotion(alive and windowFocused and not knocked and character or nil,humanoid,root,
  p:GetAttribute("EchoBoardRiding")==true,testFlying,os.clock())
 if Config.ResonanceLayout then
  gameplayAudio:ObserveHall(alive and windowFocused and character or nil,arenaActive,hallApron,os.clock())
 end
 -- Audio consumes frame dt; keep ducking/calibration/fades outside the slow HUD gate.
  attackAudio:Step(os.clock(),dt,mic.ready and mic.power>.12,mic.phase~=nil,gameplayAudio.bossEnabled and (academy.zoneBossCue~=nil or academy.trainingWarning==true),p:GetAttribute("HoldPvEActive")==true)
 if attackAudio.accents then attackAudio.accents:Step(os.clock()) end
 if academy.aimedBossWarning and aimVisible and aimInfo.Visible and protectionRemaining<=0 and not p:GetAttribute("TestFlight")
  and (data.testSession~=true or localFlightTools or data.testBeamDamageAvailable==true) then academy.refreshVisibleBossCue() end
 elapsed+=dt;if elapsed<.15 then return end;elapsed=0
 local hadBossRail=academy.bossAimOnRail==true and aimInfo.Visible
 local aimText,aimColor=""
 local aimedBossCore,bossCard,aimedWarning,trainerCard,pvpCard
 if aimVisible then
  local voiceCooling=(voiceCooldown or 0)>0
  local interrupted=voiceCooling and not voiceActive and academy.VoiceReactor.IsInterrupted(
   p:GetAttribute("SustainedInterruptedSequence"),p:GetAttribute("SustainedSequence"))
  local beamStats=academy.beamPreviewStats(power,voiceActive)
  local ray,hit,trainer,aimPoint,bossHit=aimRay(data.testBeamActive and academy.testAimPoint or nil);local object=trainer or hit and hit.Instance
  while object and object~=workspace and not object:GetAttribute("RequiredLevel")
   and not (object:IsA("Model") and (Players:GetPlayerFromCharacter(object) or object:GetAttribute("NpcId"))) do object=object.Parent end
  local targetPlayer=object and object~=workspace and object:IsA("Model") and Players:GetPlayerFromCharacter(object)
  if targetPlayer and targetPlayer~=p then
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   local targetRoot=object:FindFirstChild("HumanoidRootPart");local humanoid=object:FindFirstChildOfClass("Humanoid")
   if root and targetRoot and humanoid then
    local inPvp,targetInPvp=Config.InArena(root.Position),Config.InArena(targetRoot.Position)
    pvpCard=inPvp and targetInPvp
    local localShielded=protectionRemaining>0
    local canFight=inPvp and targetInPvp and not localShielded and not academy.trainingMovement
     local far,currentFar,origin=beamTargetRange(root,targetRoot,hit.Position,beamStats,true)
     local covered,offCenter
     if canFight and not far and not currentFar then covered,offCenter=targetCovered(origin,targetRoot,object,hit.Position,beamStats) end
    local voiceUnavailable=sustainedControl and (inputMuted or data.micReady~=true or beamBlocked())
    local text,available=playerTargetInfo(targetPlayer,humanoid,inPvp,targetInPvp,far,serverNow,currentFar,covered,
     localShielded,academy.trainingMovement,sustainedControl,voiceUnavailable,voiceCooling,voiceActive,os.clock(),offCenter,interrupted)
    aimText=text or "";aimColor=available and gold or white
   end
  elseif object and object~=workspace and object:IsA("Model") and object:GetAttribute("NpcId") then
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   local npcRoot=object:FindFirstChild("HumanoidRootPart")
   if root and npcRoot then
    local training=object:GetAttribute("TrainingTier")~=nil
    local stats=academy.trainingPreviewStats(beamStats,power,voiceActive,training)
    local far,currentFar,origin=beamTargetRange(root,npcRoot,aimPoint,stats,false)
     local covered,offCenter
     if not far and not currentFar then covered,offCenter=targetCovered(origin,npcRoot,object,aimPoint,stats) end
    local voiceUnavailable=training and sustainedControl and (inputMuted or data.micReady~=true or beamBlocked())
     local text,available=residentTargetInfo(object,object:FindFirstChildOfClass("Humanoid"),far,currentFar,covered,root.Position,protectionRemaining>0,data.level,sustainedControl,voiceUnavailable,voiceCooling,voiceActive,os.clock(),interrupted,offCenter)
    aimText=text or "";aimColor=available and gold or white
    trainerCard=training and text~=nil
   end
  elseif object and object~=workspace and object:GetAttribute("RequiredLevel") then
   local required=object:GetAttribute("RequiredLevel");local hp=object:GetAttribute("ObjectHealth") or 0
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   local rangeLimit=beamStats.maxRange
   local far=root and (hit.Position-root.Position).Magnitude>rangeLimit+2
   local currentFar=root and (hit.Position-root.Position).Magnitude>beamStats.range+2
   local kind=object:GetAttribute("ObjectName") or object:GetAttribute("DestructibleType") or object.Name
   aimText=string.format("%s · LEVEL %d\n%s",kind,required,data.level<required and "LOCKED" or far and "OUT OF MAX RANGE" or currentFar and "BEYOND CURRENT RANGE" or string.format("%d / %d durability",hp,object:GetAttribute("ObjectMaxHealth") or hp))
   local repairSeconds=math.max(0,math.ceil((object:GetAttribute("RepairAt") or 0)-workspace:GetServerTimeNow()))
   if hp<(object:GetAttribute("ObjectMaxHealth") or hp) then
    if object:GetAttribute("RepairBlocked")==true then
     aimText..="\nRepair waiting · clear the area"
    elseif repairSeconds>0 then
     aimText..=string.format("\nRepair in %d:%02d",math.floor(repairSeconds/60),repairSeconds%60)
    end
   end
   aimColor=(data.level<required or far or currentFar) and muted or gold
  elseif ray then
   local bossRoot=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   local bossModel,beamEdge=academy.bossAt(bossHit,bossRoot,aimPoint,beamStats)
   local bossCore=bossModel and bossModel:FindFirstChild("Core")
   if bossModel and bossCore and bossRoot then
    local spec
    for _,entry in ipairs(academy.BossCatalog.Entries) do
     if entry.id==bossModel.Name then spec=entry;break end
    end
    local reqLevel=not data.testSession and spec and spec.level
    local labelText=reqLevel and data.level<reqLevel and (spec.shortName or spec.name)
     or spec and (spec.name.." · LV "..spec.level) or bossModel.Name
    local outsideRing=not academy.bossInsideRing(bossRoot.Position,spec,bossCore.Position)
    local blocked=data.testSession==true and not localFlightTools and data.testBeamDamageAvailable~=true and "REJOIN TO FIGHT"
     or p:GetAttribute("TestFlight")==true and "TURN OFF TEST FLIGHT"
     or protectionRemaining>0 and "YOUR SPAWN SHIELD"
    local beamStatus
    if not beamEdge and not blocked and not academy.trainingMovement and not outsideRing then
     beamStatus=academy.bossBeamStatus(previewAttackOrigin(bossRoot),aimPoint,bossModel,beamStats)
    end
    local phase=academy.bossDisplayPhase(bossModel,serverNow)
    if phase=="Windup" and not academy.BossRules.WarningTargets(p.Character,bossModel.Name,bossModel:GetAttribute("BossAttackSerial")) then
     phase="UntargetedWindup"
    end
    local openingStatus
    if data.testBeamActive and not voiceActive then
     openingStatus=sustainedRules and (data.testBeamEffectivePower or 0)<sustainedRules.MinimumPower and "LOW POWER" or "TEST BEAM"
    elseif phase=="Recovery" or sustainedControl and (phase=="Idle" or phase=="Moving") then
     local now=os.clock()
     local cooling=(voiceCooldown or 0)>0 or not sustainedControl and now<nextCast
     local unavailable=inputMuted or not windowFocused or beamBlocked() or data.micReady~=true
     openingStatus=academy.bossOpeningStatus(cooling,sustainedControl,unavailable,now,voiceActive)
    end
    local dodgeCue=dodgeWaiting and "" or (cd>0 or dodgeStatus~=nil) and " · MOVE CLEAR" or " · DODGE"
    local shortInset=academy.shortAimInset(viewport,touch,topDamageLane)
    local tightWarning=phase=="Windup" and shortInset
    local shortName=academy.shortBossTopbarWidth(shortInset) and (spec and spec.shortName or bossModel.Name)
    local hint=phase=="Windup" and (academy.zoneBoss==bossModel and academy.zoneBossCue
     or academy.committedBossHint(bossModel,serverNow,bossRoot.Position)) or nil
    local text,available,replacesPlate,warningHP,warningLabel=bossTargetInfo(labelText,reqLevel,data.level,bossModel:GetAttribute("BossHealth"),
     bossModel:GetAttribute("BossMaxHealth"),phase,outsideRing,beamStatus,blocked,openingStatus,
     hint,academy.trainingMovement,dodgeCue,tightWarning,academy.compactBossReadout(viewport,touch),shortName)
    aimText=text or "";aimColor=available and gold or white
    bossCard=text~=nil
    if warningHP then
     aimedWarning={model=bossModel,serial=bossModel:GetAttribute("BossAttackSerial"),hint=hint,label=warningLabel,hpSuffix=warningHP,short=shortName~=nil}
    end
    if replacesPlate then aimedBossCore=bossCore end
   end
  end
 end
 if aimInfo.Text~=aimText then aimInfo.Text=aimText end
 if aimColor and aimInfo.TextColor3~=aimColor then aimInfo.TextColor3=aimColor end
 local hasAimCard=aimVisible and aimInfo.Text~="" and not academy.focusBanner
 academy.bossAimCard=hasAimCard and bossCard==true
 academy.trainerAimCard=hasAimCard and trainerCard==true
 academy.pvpAimCard=hasAimCard and pvpCard==true
 if hasAimCard then academy.layoutAimCard(viewport,touch,topDamageLane,academy.bossAimCard,academy.trainerAimCard,academy.pvpAimCard)
 else academy.setDesktopBossAimInset(nil,viewport,touch,topDamageLane) end
 local aimShown=hasAimCard and aimInfo.Parent and aimInfo.Parent.Enabled
 aimInfo.Visible=aimShown==true and (not academy.trainerAimCard or academy.trainerAimClear())
 academy.aimedBossWarning=aimShown and aimedWarning or nil
 academy.updateAimedBossPlate(aimShown and aimedBossCore or nil,viewport,touch)
 if academy.damageReadout.phase and hadBossRail~=(academy.bossAimOnRail==true and aimShown) then
  academy.stepDamageReadout(noticeNow,0,gameplayVisible and windowFocused and alive and not devPanel.Visible)
 end
 if (aimInfo.BackgroundTransparency<1)~=(aimShown==true) then
  local alpha=aimShown and .14 or 1
  if academy.access then academy.access:Apply(aimInfo,alpha,dark) else aimInfo.BackgroundTransparency=alpha end
 end
 local aimEdge=aimInfo:FindFirstChild("AimEdge")
 if aimEdge then aimEdge.Transparency=aimShown and .35 or 1 end
 if mapDot then CityMap.update(mapDot,root) end
 local miniVisible=miniMapAvailable and not academy.hideHUDMap and gameplayVisible and windowFocused and not modal.Visible and not (conversationPanel and conversationPanel.Visible) and not academy.testLauncherBlocked
 if miniMapButton then miniMapButton.Visible=miniVisible end
 academy.refreshTestLauncher()
 CityMap.MiniUpdate(miniMapView,root,os.clock(),miniVisible and miniMapHolder.Visible)
end)
end)()
if not clientCheckpoint() then return end
action:FireServer("Sync")

function academy.refreshHallPortal()
 academy.hallPortalPosition=workspace:GetAttribute("PvPHallPortalPosition")
 academy.hallPortalDistance=workspace:GetAttribute("PvPHallPortalDistance")
 academy.refreshGuide()
 if modal.Visible and selected=="Map" then render() end
end
connectClient(workspace:GetAttributeChangedSignal("PvPHallPortalPosition"),academy.refreshHallPortal)
connectClient(workspace:GetAttributeChangedSignal("PvPHallPortalDistance"),academy.refreshHallPortal)
academy.refreshHallPortal()
connectClient(UIS:GetPropertyChangedSignal("PreferredInput"),function()
 academy.gamepad=UIS.PreferredInput==Enum.PreferredInput.Gamepad
 academy.stockJumpDirty=true
 if Config.ResonanceLayout then academy.layoutTravelPrompts(gui.AbsoluteSize) end
 academy.refreshMenuCaption(shop.Size.X.Offset,UIS.TouchEnabled,academy.gamepad)
 if modal.Visible and selected=="Settings" then render() end
end)

-- JumpRequest supports the built-in keyboard, controller and touch jump controls.
connectClient(UIS.JumpRequest,function()
 -- Roblox can repeat JumpRequest while a key, stick button or touch is
 -- held. Spend the airborne jump only after a fresh press. The server
 -- independently enforces one use until the next grounded sample.
 local now=os.clock()
 local repeated=now-(academy.lastJumpRequest or -math.huge)<.10
 academy.lastJumpRequest=now
 if repeated then return end
 local character=p.Character;local h=character and character:FindFirstChildOfClass("Humanoid")
 if h and h.FloorMaterial==Enum.Material.Air and data.movementPass and not (data.hallCard and data.hallCard.active) and not blocked() then action:FireServer("ExtraJump") end
end)

function academy.travelRemoteChanged(child)
 if child.Name=="PortalTravelRequest" and modal.Visible and render and (selected=="Map" or selected=="Quests") then
  renderedMenuKey=nil
  render()
 end
end
connectClient(remotes.ChildAdded,academy.travelRemoteChanged)
connectClient(remotes.ChildRemoved,academy.travelRemoteChanged)
