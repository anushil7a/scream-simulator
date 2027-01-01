"""Whole Client startup with synchronous module doubles; no native scheduling/input claim."""
from pathlib import Path
import subprocess,tempfile,argparse,re
R=Path(__file__).resolve().parents[1]
P='src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
BASE='76ded0b'
EXPECTED_COMMON = [
 'wait:PlayerScripts/CityMap','require:CityMap','wait:ReplicatedStorage/Shared','wait:Shared/Config','require:Config',
 'wait:Shared/FirstBeamGuide','require:FirstBeamGuide','wait:Shared/InteractionRules','require:InteractionRules',
 'wait:PlayerScripts/Microphone','require:Microphone','wait:PlayerScripts/AttackAudio','require:AttackAudio','require:AttackAudioConfig',
 'wait:PlayerScripts/GameplayAudio','require:GameplayAudio','require:GameplayAudioConfig','wait:PlayerScripts/ShopUI','require:ShopUI',
 'wait:PlayerScripts/ScreamEffects','require:ScreamEffects','wait:ReplicatedStorage/ScreamRemotes','wait:ScreamRemotes/Action','wait:Player/PlayerGui',
 'wait:PlayerScripts/BeamScreenFeedback','require:BeamScreenFeedback','wait:PlayerScripts/NotificationQueue','require:NotificationQueue',
 'wait:PlayerScripts/NoticeLayout','require:NoticeLayout','wait:PlayerScripts/NoticeView','require:NoticeView']
EXPECTED_AUTO = ['wait:Shared/SustainedAttack','require:SustainedAttack','wait:Shared/VoiceActivation','require:VoiceActivation','wait:PlayerScripts/SustainedControls','require:SustainedControls']
EXPECTED_TAIL = ['wait:PlayerScripts/VoiceReactor','require:VoiceReactor','wait:PlayerScripts/HitFeedback','require:HitFeedback','wait:PlayerScripts/DamageNumbers','require:DamageNumbers','wait:Shared/NavigationCatalog','require:NavigationCatalog','wait:Shared/TrainingRules','require:TrainingRules','wait:Shared/BossCatalog','require:BossCatalog','wait:Shared/BossRules','require:BossRules','wait:PlayerScripts/NavigationGuide','require:NavigationGuide','wait:PlayerScripts/BeamVisuals','require:BeamVisuals']
SETUP=r'''
local RealControls=require("../src/StarterPlayer/StarterPlayerScripts/SustainedControls")
local RealTestBeamTools=require("../src/StarterPlayer/StarterPlayerScripts/TestBeamTools")
local variant=VARIANT
local warnings=0;local function warn(message)assert(message=="ScreamSimulator Client cleanup failed");warnings+=1 end
local singletonClears={};local cleanupOrder={};local renders=0;local jobs={};local terminalShopClears=0
local automatic=AUTO
local expectFixed=FIXED
local pauseAt=PAUSE
local boundaries,signals,objects,owned,commands={},{},{},{},{}
local function boundary(name)
 table.insert(boundaries,name)
 if #boundaries==pauseAt then coroutine.yield(name) end
end
local function signal(name)
 local s={name=name,connections={}}
 function s:Connect(fn)local c={Connected=true,fn=fn};function c:Disconnect()self.Connected=false end;table.insert(self.connections,c);return c end
 function s:Wait()coroutine.yield()end
 function s:Fire(...) local copy=table.clone(self.connections);for _,c in ipairs(copy)do if c.Connected then c.fn(...)end end end
 function s:Count()local n=0;for _,c in ipairs(self.connections)do if c.Connected then n+=1 end end;return n end
 table.insert(signals,s);return s
end
local methods={}
local mt={__index=function(t,k)
 if methods[k] then return methods[k] end
 if k=="Parent" or k=="dead" then return nil end
 if k=='Destroying' or k=='ChildAdded' or k=='ChildRemoved' or k=='AncestryChanged' or k=='Activated' or k=='InputBegan' or k=='InputChanged' or k=='InputEnded' or k=='OnClientEvent' or k=='CharacterAdded' or k=='CharacterRemoving' or k=='PlayerRemoving' or k=='Heartbeat' or k=='RenderStepped' or k=='GamepadDisconnected' or k=='JumpRequest' or k=='WindowFocusReleased' or k=='WindowFocused' or k=='MenuOpened' or k=='MenuClosed' then local s=signal(t.Name..'.'..k);rawset(t,k,s);return s end
 for _,o in ipairs(objects)do if rawget(o,"Parent")==t and rawget(o,"Name")==k then return o end end
 return nil
end}
local function object(name,parent)
 local o=setmetatable({Name=name,Parent=parent,Visible=true,Active=true,Interactable=true,ZIndex=1,attrs={},AbsoluteSize={X=640,Y=360},AbsolutePosition={X=0,Y=0}},mt);table.insert(objects,o);return o
end
function methods:IsDescendantOf(root)local n=self;while n do if n==root then return true end;n=n.Parent end;return false end
function methods:GetChildren()local a={};for _,o in ipairs(objects)do if o.Parent==self then table.insert(a,o)end end;return a end
function methods:GetDescendants()local a={};for _,o in ipairs(objects)do if o~=self and o:IsDescendantOf(self)then table.insert(a,o)end end;return a end
function methods:Destroy()if self.dead then return end;self.dead=true;self.Destroying:Fire();for _,o in ipairs(self:GetChildren())do o:Destroy()end;for _,v in pairs(self)do if type(v)=='table' and v.connections then for _,c in ipairs(v.connections)do c:Disconnect()end end end;self.Parent=nil end
function methods:JSONEncode()return 'fixture' end
function methods:GetTextSize(text,size)return {X=#text*size*.55,Y=30}end
function methods:IsStudio()return true end
function methods:IsA(c)return c==self.ClassName or c=='GuiObject' end
function methods:WaitForChild(n)boundary('wait:'..self.Name..'/'..n);assert(self[n],'Missing mock child '..n);return self[n] end
function methods:FindFirstChild(n,recursive)
 if self[n] then return self[n] end
 if recursive then for _,child in ipairs(self:GetDescendants()) do if child.Name==n then return child end end end
end
function methods:GetAttribute(n)return self.attrs[n]end
function methods:SetAttribute(n,v)self.attrs[n]=v end
function methods:GetPropertyChangedSignal(n)local k='property:'..n;if not rawget(self,k)then rawset(self,k,signal(self.Name..'.'..k))end;return self[k]end
methods.GetAttributeChangedSignal=methods.GetPropertyChangedSignal
function methods:FireServer(verb,...)table.insert(commands,verb)end
local game=object('game');local workspace=object('Workspace',game)
workspace.DescendantAdded=signal('Workspace.DescendantAdded')
workspace.CurrentCamera=object('Camera',workspace);workspace.CurrentCamera.ViewportSize={X=640,Y=360}
function workspace:GetServerTimeNow()return 100 end
local services={};function game:GetService(n)assert(services[n],'Missing service '..n);return services[n] end
for _,n in ipairs({'Players','ReplicatedStorage','UserInputService','RunService','TweenService','Debris','TextService','GuiService','HttpService','CollectionService','ProximityPromptService'})do services[n]=object(n,game)end
function services.UserInputService:GetFocusedTextBox()return nil end
function services.CollectionService:GetTagged(_)return {} end
function services.CollectionService:GetInstanceAddedSignal(tag)return self:GetPropertyChangedSignal('added:'..tag)end
function services.CollectionService:GetInstanceRemovedSignal(tag)return self:GetPropertyChangedSignal('removed:'..tag)end
services.ProximityPromptService.PromptShown=signal('PromptShown')
local player=object('Player',services.Players);services.Players.LocalPlayer=player
player.CameraMode='original';player.CameraMinZoomDistance=.5;player.CameraMaxZoomDistance=12
player.PlayerGui=object('PlayerGui',player);player.Character=nil
player.PlayerGui.ChildAdded=signal('PlayerGui.ChildAdded')
player.PlayerGui.ChildRemoved=signal('PlayerGui.ChildRemoved')
services.GuiService.TouchControlsEnabled=true;services.GuiService.ReducedMotionEnabled=false
local scriptParent=object('PlayerScripts',player);local script=object('Client',scriptParent)
local shared=object('Shared',services.ReplicatedStorage);services.ReplicatedStorage.Shared=shared
local remotes=object('ScreamRemotes',services.ReplicatedStorage);services.ReplicatedStorage.ScreamRemotes=remotes;remotes.attrs.AutomaticVoice=automatic
for _,n in ipairs({'Action','State','Effect'})do remotes[n]=object(n,remotes)end
local function enum(t)return setmetatable(t or {},{__index=function(self,k)local v=enum({Name=k});rawset(self,k,v);return v end})end
local Enum=enum()
local Vector2={new=function(x,y)return {X=x,Y=y}end};Vector2.zero=Vector2.new(0,0)
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local UDim={new=function(s,o)return {Scale=s or 0,Offset=o or 0}end}
local UDim2={new=function(a,b,c,d)return {X=UDim.new(a,b),Y=UDim.new(c,d)}end}
UDim2.fromOffset=function(x,y)return UDim2.new(0,x,0,y)end;UDim2.fromScale=function(x,y)return UDim2.new(x,0,y,0)end
local Color3={new=function(...)return {}end,fromRGB=function(...)return {}end}
local ColorSequence={new=function(...)return {}end};local NumberSequence={new=function(...)return {}end}
local Instance={new=function(class)local o=object(class);o.ClassName=class;if class=='ScreenGui' and variant=='late-gui' then script.Destroying:Fire()end;return o end}
local task={spawn=function(fn)table.insert(jobs,fn)end,defer=function()error('Unexpected startup task.defer')end}
local modules={}
local function resource(name)
 local o={name=name,destroyed=0,ready=false,power=0,gate={OnPower=.5},sequence=0}
 function o:Destroy()self.destroyed+=1;table.insert(cleanupOrder,name);if variant=="cleanup-error" and name=="Microphone" then error("fixture cleanup error")end end
 function o:Clear()end
 if name=='GearPreview' then
  function o:Begin()end
  function o:Bind()end
  function o:Step()end
 end
 if name=='QuickSlots' then
  function o:Sync()end
  function o:Draw()end
  function o:Input()return false end
  function o:Step()end
 end
 function o:Remove()end
 function o:Cancel()end
 if name=='AttackAudio' then function o:PrepareLocal()end end
 function o:Pulse()end
 if name=="HapticFeedback" then
  function o:Stop()end
  function o:Step()end
 end
 if name~='NotificationQueue' and name~='HitFeedback' and name~='DamageNumbers' and name~='VoiceActivation' then table.insert(owned,o)end;if variant=="late-"..name then script.Destroying:Fire()end;return o
end
for _,n in ipairs({'RouteEmblems','AimFeedback','BeamAccents','BeamFinisher','CombatAccents','MenuFeedback','HapticFeedback','QuickSlots','GearPreview','SoccerGuide','BossRewardFeedback','DodgeVisuals','CityMap','Config','DamageReadout','FirstBeamGuide','InteractionRules','Microphone','AttackAudio','AttackAudioConfig','GameplayAudio','GameplayAudioConfig','ShopUI','ScreamEffects','BeamScreenFeedback','NotificationQueue','NoticeLayout','NoticeView','SustainedAttack','VoiceActivation','SustainedControls','HitFeedback','DamageNumbers','BeamVisuals','SustainedBeams','VoiceReactor','NavigationCatalog','BeamCollection','DailyRewards','DailySignalAmount','TrainingRules','BossCatalog','BossRules','NavigationGuide','TestBeamTools'})do
 local node=object(n,shared);shared[n]=node;scriptParent[n]=node
 modules[n]={new=function(...)return resource(n)end,Clear=function()singletonClears[n]=(singletonClears[n] or 0)+1;table.insert(cleanupOrder,n)end}
end
-- Both UI helpers live under the existing GUI. Use the production factory
-- and its actual Activated callback so teardown checks include the HUD control.
local styled,foldButton,afterFoldTeardown={},nil,nil
scriptParent.SoundCheckView=object("SoundCheckView",scriptParent)
scriptParent.RecordsView=object("RecordsView",scriptParent)
modules.RecordsView={}
scriptParent.Arcade=object("Arcade",scriptParent)
modules.Arcade={new=function(host)
 local controller=resource("Arcade")
 controller.host=host;controller.opens=0;controller.closes=0
 controller.first=object("ArcadeChoice",host);controller.first.Selectable=true
 function controller:Focus()return self.first end
 function controller:Open(data)
  assert(not self.open and data.level and host.Visible)
  self.opens+=1;self.open=true
 end
 function controller:Playing()return self.playing==true end
 function controller:Back()
  if not self.playing then return false end
  self.playing=false;return true
 end
 function controller:Close()
  assert(self.open,"Arcade closed twice")
  self.open=false;self.playing=false;self.closes+=1
 end
 function controller:Sync(data)self.last=data end
 return controller
end}
scriptParent.RouteBoard=object("RouteBoard",scriptParent)
modules.RouteBoard={}
modules.SoundCheckView={Destroy=function()end}
scriptParent.InterfaceAccess=object("InterfaceAccess",scriptParent)
modules.InterfaceAccess={new=function() return {Destroy=function()end} end}
scriptParent.FestivalButtons=object("FestivalButtons",scriptParent)
modules.FestivalButtons={Style=function(b)
 assert(b.ClassName=="TextButton" and not b.dead,"Unexpected button style target")
 styled[b]=true
end}
scriptParent.HudFold=object("HudFold",scriptParent)
modules.HudFold={
 Objective=function()return nil end,
 new=function(hud,button,toggle)
  assert(not foldButton and hud.Name=="CompactHUD" and type(toggle)=="function","Unexpected HUD constructor")
  foldButton=button(hud,"HudSize","",UDim2.fromScale(1,1),UDim2.new(),toggle)
  assert(styled[foldButton] and foldButton.Parent==hud,"HUD bypassed styled button factory")
  if variant=="late-HudFold" then script.Destroying:Fire() end
  return {hud=hud,button=foldButton,Layout=function()end,Step=function()end}
 end,
}
-- The deck is owned by the modal, not a separately retired service.
-- Exercise its launcher through a real registered client button. The full
-- menu artwork, routes and callbacks are covered by lune/festival_menu.
scriptParent.FestivalMenu=object("FestivalMenu",scriptParent)
modules.FestivalMenu={new=function(modal,button,open)
 local root=object("Backstage",modal)
 root.Visible=false
 local gear=button(root,"OpenStyle","GEAR",UDim2.new(),UDim2.new(),function()
  if modal.Visible and root.Visible then open("Style",true) end
 end)
 return {root=root,first=gear,cards={{button=gear}},Progress=function()end}
end}
modules.DailyRewards.Launcher=function()return {}end
modules.TestBeamTools=RealTestBeamTools
modules.DodgeVisuals={Destroy=function()singletonClears.DodgeVisuals=(singletonClears.DodgeVisuals or 0)+1 end,Play=function()end}
modules.Config={Gear=require("../src/ReplicatedStorage/Shared/GearCatalog"),VoiceCombat=require("../src/ReplicatedStorage/Shared/VoiceCombat"),MaxLevel=100,MicroSpeakerPrice=200,MovementPassId=0,XPToNext=function()return 100 end,Auras={Gold={}}}
modules.SustainedAttack=require("../src/ReplicatedStorage/Shared/SustainedAttack")
modules.Config.Quests={}
function modules.Config.GetQuest(id) for _,quest in ipairs(modules.Config.Quests) do if quest.id==id then return quest end end end
modules.DamageReadout.new=function(parent) return {root=object("DamageReadout",parent),Clear=function()end} end
modules.VoiceReactor.new=function(parent)
 local root=object('MicPower',parent)
 return {root=root,text=object('Status',root),fill=object('Fill',root),track=object('Track',root)}
end
modules.CityMap.create=function()return {}end
modules.CityMap.MiniUpdate=function()end
modules.Config.GetSound=function()return {effect='fixture',level=1}end
modules.NavigationCatalog.Resolve=function()return nil end
modules.TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')
modules.AttackAudioConfig.Range=100
modules.ShopUI.Render=function()renders+=1 end;modules.ShopUI.ColorMixer=function()renders+=1 end
-- This lifecycle fixture only checks the desktop port, not Shop layout.
modules.ShopUI.FeatureLayout=function()return nil end
modules.ShopUI.PulseFrame=function()return {Visible=false} end
modules.ScreamEffects.Render=function()renders+=1 end
modules.BeamVisuals.WatchQuality=function(set) set(false);return signal("SavedQualityLevel"):Connect(set) end
modules.BeamVisuals.Create=function()renders+=1;return {}end
modules.SustainedBeams.new=function(create)
 local o=resource('SustainedBeams');o.Update=function()create()end;return o
end
modules.SustainedControls.new=function(gate,send,getAim,changed)
 local o=RealControls.new(gate,send,getAim,changed);o.name='SustainedControls';o.destroyCount=0
 local destroy=o.Destroy
 o.Destroy=function(self)self.destroyCount+=1;destroy(self)end
 table.insert(owned,o)
 if variant=='active-stop' or variant=='late-SustainedControls' then o.attack={sequence=7};o.sequence=7 end
 if variant=='late-SustainedControls' then script.Destroying:Fire()end
 return o
end
local function require(node)boundary('require:'..node.Name);assert(modules[node.Name]);return modules[node.Name]end
local function assertRetired()
 if foldButton then assert(foldButton.dead and not foldButton.Parent,"HUD button not retired") end
 if table.find(boundaries,"wait:PlayerScripts/FestivalButtons") then
  assert(singletonClears.DodgeVisuals==1,"Singleton cleanup ownership wrong: DodgeVisuals")
 end
 for _,o in ipairs(owned)do assert((o.destroyCount or o.destroyed)==1,'Owned resource not retired exactly once: '..o.name..' '..tostring(o.destroyCount or o.destroyed))end
 for _,o in ipairs(objects)do if o.ClassName=='ScreenGui' then assert(o.dead and not o.Parent,'GUI not retired')end end
 for _,sig in ipairs(signals)do if not string.find(sig.name,'Client.',1,true)then assert(sig:Count()==0,'Connection survived: '..sig.name)end end
 for _,n in ipairs({'ShopUI','ScreamEffects','BeamVisuals'})do local expected=((variant=='used-shop' or variant=='used-style' or variant=='used-shop-switch') and n=='ShopUI') or (variant=='used-effects' and n=='ScreamEffects') or (variant=='used-beams' and n=='BeamVisuals');assert((singletonClears[n] or 0)==(expected and (n=='ShopUI' and terminalShopClears+1 or 1) or 0),'Singleton cleanup ownership wrong: '..n)end
 if variant=='replacement' then assert(player.CameraMode=='replacement' and player.CameraMinZoomDistance==9 and player.CameraMaxZoomDistance==25,'Replacement camera overwritten')else assert(player.CameraMode=='original' and player.CameraMinZoomDistance==.5 and player.CameraMaxZoomDistance==12,'Camera not restored')end
 assert(services.GuiService.TouchControlsEnabled==(variant~='replacement' and variant~='touch-replacement'),'Touch control replacement/restoration incorrect')
end
local co=coroutine.create(function()
'''
TAIL=r'''
end)
local ok,err=coroutine.resume(co);assert(ok,err)
if pauseAt>0 then
 assert(coroutine.status(co)=='suspended','Boundary not reached')
 local mode=INVALIDATE
 if mode=='destroy' then script.Destroying:Fire()
 elseif mode=='unparent' then script.Parent=nil
 elseif mode=='ancestor' then scriptParent.Parent=nil
 elseif mode=='reparent' then local replacement=object('Replacement',player);scriptParent.Parent=replacement end
 local beforeObjects,beforeResources,beforeCommands=#objects,#owned,#commands
 ok,err=coroutine.resume(co);if expectFixed or mode=="reparent" then assert(ok,err)elseif not ok then print("BASELINE_ERROR "..tostring(err))end
 if expectFixed and mode~='reparent' then
  assert(#boundaries==pauseAt,'Post-terminal dependency work')
  assert(#objects==beforeObjects and #owned==beforeResources,'Post-terminal construction')
  assert(#commands==beforeCommands,'Post-terminal command')
  assertRetired()
 end
 print('OBS '..tostring(automatic)..' '..pauseAt..' '..mode..' '..(#objects-beforeObjects)..' '..(#owned-beforeResources)..' '..(#commands-beforeCommands)..' '..tostring(player.CameraMode=='original'))
end
assert(coroutine.status(co)=='dead','Unexpected second suspension')
for i,n in ipairs(boundaries)do print('BOUNDARY '..i..' '..n)end
local frames=services.RunService.RenderStepped:Count()
local sync=0;for _,verb in ipairs(commands)do if verb=='Sync'then sync+=1 end end
if (pauseAt==0 and not string.find(variant,'late-',1,true)) or INVALIDATE=='reparent' then
 assert(frames==1 and sync==1,'Normal startup did not reach EOF exactly once')
 if expectFixed then
  assert(foldButton and foldButton:IsDescendantOf(player.PlayerGui) and foldButton.Activated:Count()==1,
   'HUD control missing or registered twice')
 end
 if variant=='used-shop' or variant=='used-style' or variant=='used-shop-switch' then
  local modal,launcher
  for _,o in ipairs(objects)do
   if o.Name=='Menu' then modal=o elseif o.Name=='ShopToggle' then launcher=o end
  end
  assert(modal and launcher)
  if variant=='used-style' then
   launcher.Activated:Fire()
   assert(modal.Backstage.Visible and renders==0,'Home either failed to open or rendered Store early')
   modal.Backstage.OpenStyle.Activated:Fire()
  else modal.Visible=true;modal.Shop.Activated:Fire() end
  assert(renders==1,'Actual registered tab did not use Shop module')
  if variant=='used-shop-switch' then modal.Style.Activated:Fire();assert(renders==2 and singletonClears.ShopUI==1,'Ordinary render Clear changed')end
  terminalShopClears=singletonClears.ShopUI or 0
 end
 if variant=='used-effects' or variant=='used-beams' then
  local pos=setmetatable({},{__sub=function()return {Magnitude=0}end})
  player.Character=object('Character',player);player.Character.HumanoidRootPart=object('HumanoidRootPart',player.Character);player.Character.HumanoidRootPart.Position=pos
  services.Players.GetPlayerByUserId=function()return player end
  remotes.Effect.OnClientEvent:Fire(variant=='used-effects' and 'Beam' or 'SustainedBeam',pos,1,'Gold',{},10,4,'style',1)
  assert(renders==1,'Actual registered effect did not use module')
 end
 if variant=='replacement' then player.CameraMode='replacement';player.CameraMinZoomDistance=9;player.CameraMaxZoomDistance=25;services.GuiService.TouchControlsEnabled=false end
 script.Destroying:Fire();if expectFixed then assertRetired();script.Destroying:Fire();assertRetired()end
 if afterFoldTeardown then afterFoldTeardown() end
 for _,fn in ipairs(jobs)do local thread=coroutine.create(fn);assert(coroutine.resume(thread));if coroutine.status(thread)=='suspended'then assert(coroutine.resume(thread))end end
elseif expectFixed then assert(frames==0 and sync==0,'Terminal startup reached Sync/frame');assertRetired()end
if expectFixed then
 if variant=='used-beams' then local manager,pool;for i,name in ipairs(cleanupOrder)do if name=='SustainedBeams'then manager=i elseif name=='BeamVisuals'then pool=i end end;assert(manager and pool and manager<pool,'Pool cleared before owned manager')end
 if variant=='cleanup-error' then assert(warnings==1,'Cleanup failure diagnostic missing')else assert(warnings==0,'Unexpected cleanup error')end
 if variant=='active-stop' or variant=='late-SustainedControls' then local stops=0;for _,verb in ipairs(commands)do if verb=='SustainedStop'then stops+=1 else assert(verb=='Sync','Unexpected attack command')end end;assert(stops==1,'Actual Controls Stop not exactly once')end
end
print('END frames='..frames..' sync='..sync..' objects='..#objects..' resources='..#owned)
'''
def run(source,automatic=True,pause=0,mode='destroy',fixed=False,variant='normal'):
 if variant=='used-arcade':
  route=source[source.index(" if academy.arcadeOpen then academy.arcade:Sync(data)"):source.index("\nend)\nacademy.noticeTriggerDown=")]
  source+='\n;(function()\nlocal function receive()\n'+route+'\nend\n'+"""
academy.gamepad=true
local controller,entry=academy.arcade,academy.arcadeButton
local host,back=controller.host,academy.homeButton
local function pad(code)
 UIS.InputBegan:Fire({KeyCode=code,UserInputType=Enum.UserInputType.Gamepad1},false)
end
for _,hall in {false,true} do
 Config.ResonanceLayout=hall and {} or nil
 for _,width in {260,296,356,470,620,840} do
  academy.menuWidth=width;academy.compactMenu=width<620
  toggleTab("Home",true)
  local records=academy.recordsButton
  assert(entry.Visible and records.Visible and entry.NextSelectionRight==records and records.NextSelectionLeft==entry)
  assert(width+entry.Position.X.Offset>=10 and entry.Size.X.Offset>=44 and entry.Size.Y.Offset>=44)
  assert(entry.Position.X.Offset+entry.Size.X.Offset+6<=records.Position.X.Offset)
  assert(academy.homeTitleHidden or width+entry.Position.X.Offset>=22+width+title.Size.X.Offset)
  academy.deck.root.CanvasPosition=Vector2.new(0,47)
  entry.Activated:Fire()
  assert(selected=="Arcade" and controller.open and host.Visible and host.Parent==modal)
  assert(not entry.Visible and not records.Visible and not content.Visible and not academy.deck.root.Visible)
  assert(host.Size.X.Offset==-24 and host.Size.Y.Offset==(academy.compactMenu and -58 or -68))
  for _,tab in pairs(tabs)do assert(not tab.Visible,"Arcade mixed with navigation") end
  GuiService.SelectedObject=nil
  academy.updateControllerFocus();assert(GuiService.SelectedObject==controller.first)
  controller.playing=true
  academy.updateControllerFocus();assert(not GuiService.SelectedObject and back.Text=="EXIT")
  local opens=controller.opens
  local oldInput=academy.quickSlots.Input
  academy.quickSlots.Input=function()error("Arcade key reached hot slots")end
  for _,key in {Enum.KeyCode.DPadRight,Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadUp,Enum.KeyCode.DPadDown,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four} do pad(key) end
  academy.quickSlots.Input=oldInput
  controller.last=nil;receive();assert(controller.last==data)
  academy.compactMenu=not academy.compactMenu;academy.layoutArcade()
  renderedMenuKey=nil;render()
  assert(controller.opens==opens and controller.host==host and controller.playing and host.Visible)
  pad(Enum.KeyCode.ButtonB)
  assert(not controller.playing and controller.open and selected=="Arcade")
  back.Activated:Fire()
  assert(not controller.open and not host.Visible and selected=="Home")
  assert(GuiService.SelectedObject==entry and academy.deck.root.CanvasPosition.Y==47)
  entry.Activated:Fire();controller.playing=true
  toggleTab("Home",true);assert(not controller.open and not host.Visible)
  entry.Activated:Fire();controller.playing=true
  closeMenu()
  assert(controller.opens==controller.closes and not host.Visible)
  entry.Activated:Fire();assert(not controller.open)
 end
end
toggleTab("Home",true);entry.Activated:Fire();controller.playing=true
end)()
"""
 if variant=='used-records':
  view=(R/'src/StarterPlayer/StarterPlayerScripts/RecordsView.luau').read_text(encoding='utf8')
  source+='\n;(function()\nacademy.RecordsView=(function()\n'+view+'\nend)()\n'+"""
academy.gamepad=true
local entry,back=academy.recordsButton,academy.homeButton
for _,hall in {false,true} do
 Config.ResonanceLayout=hall and {} or nil
 for _,width in {296,356,620,840} do
  academy.menuWidth=width;academy.compactMenu=width<500
  data.records=nil
  toggleTab("Home",true)
  assert(entry.Visible and entry.Size.Y.Offset>=44 and academy.deck.first.NextSelectionUp.NextSelectionRight==entry)
  assert(entry.Position.X.Offset+entry.Size.X.Offset<=-64 and width+entry.Position.X.Offset>22)
  academy.deck.root.CanvasPosition=Vector2.new(0,72)
  entry.Activated:Fire()
  assert(selected=="Records" and not entry.Visible and back.Visible and content.RecordsLoading)
  assert(GuiService.SelectedObject==content.RecordsScopes.RecordsVisit)
  data.records={revision=1,visit={casts=4,connects=3},career={casts=6,connects=3}}
  renderedMenuKey=nil;render()
  local scopes=content.RecordsScopes
  assert(back.NextSelectionDown==scopes.RecordsVisit and scopes.RecordsCareer.NextSelectionUp==back)
  local stale=scopes.RecordsVisit.Activated.connections[1].fn
  scopes.RecordsCareer.Activated:Fire()
  assert(academy.recordScope=="career" and GuiService.SelectedObject==content.RecordsScopes.RecordsCareer)
  assert(content.CanvasPosition.Y==0 and content.RecordsContact.ContactRate.Text=="50%")
  stale()
  assert(academy.recordScope=="career","Retired scope callback changed records")
  GuiService.SelectedObject=content.RecordsContact
  renderedMenuKey=nil;render()
  assert(GuiService.SelectedObject==content.RecordsContact,"Reading focus lost on redraw")
  back.Activated:Fire()
  assert(selected=="Home" and GuiService.SelectedObject==entry and academy.deck.root.CanvasPosition.Y==72)
  closeMenu()
  assert(not academy.recordReturn and not academy.recordScope)
  entry.Activated:Fire()
  assert(not modal.Visible,"Hidden record shortcut reopened menu")
 end
end
end)()
"""
 if variant=='used-hud':
  source+="""
assert(academy.fold.button==foldButton and not academy.folded,'HUD did not start expanded')
hud.Visible=true;modal.Visible=false
local activate=foldButton.Activated.connections[1].fn
GuiService.SelectedObject=foldButton
foldButton.Activated:Fire({UserInputType=Enum.UserInputType.Gamepad1})
assert(academy.folded,'Live HUD button did not toggle')
assert(GuiService.SelectedObject==nil,'HUD toggle trapped controller focus')
modal.Visible=true;foldButton.Activated:Fire()
assert(academy.folded,'HUD button toggled under modal')
modal.Visible=false
afterFoldTeardown=function()
 activate()
 assert(academy.folded,'Post-terminal HUD callback')
end
"""
 # Exercise the production touch helper before retiring the client.
 if variant in ('touch-owned','touch-replacement'):
  source+='\nupdateTouchControls(true)\n'
  if variant=='touch-replacement':
   source+='GuiService.TouchControlsEnabled=true\nupdateTouchControls(true)\nGuiService.TouchControlsEnabled=false\n'
 text=SETUP.replace('VARIANT',repr(variant)).replace('FIXED',str(fixed).lower()).replace('AUTO',str(automatic).lower()).replace('PAUSE',str(pause))+source+TAIL.replace('INVALIDATE',repr(mode))
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:f.write(text);path=Path(f.name)
 try:return subprocess.run(['luau',str(path)],capture_output=True,text=True,timeout=15)
 finally:path.unlink()
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--baseline',action='store_true');a.add_argument('--negative-controls',action='store_true');args=a.parse_args()
 source=subprocess.check_output(['git','show',BASE+':'+P],cwd=R).decode() if args.baseline else (R/P).read_text()
 total=0
 for auto in [False,True]:
  r=run(source,auto,fixed=not args.baseline);assert r.returncode==0,r.stdout+r.stderr
  boundaries=re.findall(r'^BOUNDARY (\d+) (.+)$',r.stdout,re.M)
  # Pinned 76ded0b predates DamageNumbers as well as the other HUD helpers.
  tail=['wait:PlayerScripts/HitFeedback','require:HitFeedback','wait:PlayerScripts/BeamVisuals','require:BeamVisuals'] if args.baseline else EXPECTED_TAIL
  expected=([name for name in EXPECTED_COMMON if args.baseline or name not in ('wait:Shared/FirstBeamGuide','require:FirstBeamGuide')])+(EXPECTED_AUTO if auto else [])+tail+(['wait:PlayerScripts/SustainedBeams','require:SustainedBeams'] if auto else [])
  if not args.baseline:
   expected[2:2]=[label for n in ('DodgeVisuals','FestivalButtons','HudFold') for label in ('wait:PlayerScripts/'+n,'require:'+n)]
   remote_boundary=expected.index('wait:Player/PlayerGui')
   expected[remote_boundary:remote_boundary]=['wait:ScreamRemotes/State','wait:ScreamRemotes/Effect']
  if not args.baseline:
   insert=expected.index('require:VoiceReactor')+1
   expected[insert:insert]=[label for n in ('SoccerGuide','AimFeedback','BossRewardFeedback','BeamAccents','BeamFinisher','CombatAccents','MenuFeedback','HapticFeedback','FestivalMenu','QuickSlots','GearPreview') for label in ('wait:PlayerScripts/'+n,'require:'+n)]
   insert=expected.index('require:NavigationCatalog')+1;expected[insert:insert]=['wait:Shared/RouteEmblems','require:RouteEmblems','wait:PlayerScripts/BeamCollection','require:BeamCollection','wait:PlayerScripts/DailyRewards','require:DailyRewards','wait:Shared/DailySignalAmount','require:DailySignalAmount']
   insert=expected.index('require:BeamCollection')+1;expected[insert:insert]=['wait:PlayerScripts/SoundCheckView','require:SoundCheckView']
   insert=expected.index('require:RouteEmblems')+1;expected[insert:insert]=['wait:PlayerScripts/RouteBoard','require:RouteBoard']
   insert=expected.index('require:SoundCheckView')+1;expected[insert:insert]=['wait:PlayerScripts/RecordsView','require:RecordsView','wait:PlayerScripts/InterfaceAccess','require:InterfaceAccess']
   insert=expected.index('require:RecordsView')+1;expected[insert:insert]=['wait:PlayerScripts/Arcade','require:Arcade']
   insert=expected.index('require:NoticeView')+1;expected[insert:insert]=['wait:PlayerScripts/DamageReadout','require:DamageReadout']
   insert=expected.index('require:DamageNumbers')+1;expected[insert:insert]=['wait:PlayerScripts/TestBeamTools','require:TestBeamTools']
  assert [name for _,name in boundaries]==expected,'Startup dependency boundary coverage changed'
  print(('automatic' if auto else 'legacy')+' boundaries='+str(len(boundaries)))
  for i,name in boundaries:
   for mode in ['destroy','unparent','ancestor','reparent']:
    result=run(source,auto,int(i),mode,fixed=not args.baseline)
    assert result.returncode==0,f'{auto} {name} {mode}\n'+result.stdout+result.stderr
    if args.baseline and mode!='reparent':
     match=re.search(r'OBS \S+ \d+ \S+ (\d+) (\d+) (\d+) (\S+)',result.stdout)
     assert match and (int(match[1])+int(match[2])+int(match[3])>0 or match[4]=='false' or 'BASELINE_ERROR' in result.stdout),'Baseline did not reproduce continuation'
    total+=1
 print(f'PASS {total} whole-script boundary scenarios; '+('historical continuation reproduced' if args.baseline else 'terminal cleanup and in-DataModel reparent controls'))

 if not args.baseline:
  for variant in ['touch-owned','touch-replacement','used-shop','used-style','used-shop-switch','used-effects','used-beams','active-stop','cleanup-error','replacement','late-gui','late-Microphone','late-AttackAudio','late-GameplayAudio','late-BeamScreenFeedback','late-DamageNumbers','late-NoticeView','late-SustainedControls','late-SustainedBeams','late-NavigationGuide','late-AimFeedback','late-BossRewardFeedback','late-BeamAccents','late-BeamFinisher','late-CombatAccents','late-MenuFeedback','late-HapticFeedback','late-QuickSlots','late-GearPreview','late-SoccerGuide','late-HudFold','used-hud']:
   r=run(source,True,fixed=True,variant=variant);assert r.returncode==0,variant+'\n'+r.stdout+r.stderr
  print('PASS actual ownership/late-constructor/Controls cancellation scenarios')
  r=run(source,True,fixed=True,variant="used-records");assert r.returncode==0,r.stdout+r.stderr
  print('PASS records entry, scope switch, stale click, focus and back across both menu variants')
  for variant in ('late-Arcade','used-arcade'):
   r=run(source,True,fixed=True,variant=variant);assert r.returncode==0,r.stdout+r.stderr
  print('PASS Arcade host, layout, focus, key isolation, back and lifecycle with a simulated controller')
  if args.negative_controls:
   mutations=[('table.insert(clientConnections,script.Destroying:Connect(retireClient))','',1,'destroy','normal'),('if not clientDestroyed and not script:IsDescendantOf(game) then retireClient() end','',1,'ancestor','normal'),('if clientDestroyed then attemptClientCleanup(cleanup) else table.insert(clientCleanups,cleanup) end','if not clientDestroyed then table.insert(clientCleanups,cleanup) end',0,'destroy','late-Microphone'),('if shopUsed then ShopUI.Clear() end','ShopUI.Clear()',0,'destroy','normal'),('if screamEffectsUsed then ScreamEffects.Clear() end','ScreamEffects.Clear()',0,'destroy','normal'),('if beamVisualsUsed then BeamVisuals.Clear() end','BeamVisuals.Clear()',0,'destroy','normal')]
   mutations += [('screamEffectsUsed=true;ScreamEffects.Render(', 'ScreamEffects.Render(',0,'destroy','used-effects'),('if verb=="SustainedStop" or not clientDestroyed then','if not clientDestroyed then',0,'destroy','active-stop'),('local ok=pcall(callback)','callback();local ok=true',0,'destroy','cleanup-error')]
   mutations += [('ownClient(function() modal.Visible=false;renderedMenuKey=nil;renderRevision+=1 end)','ownClient(function() closeMenu() end)',0,'destroy','used-shop-switch')]
   release='ownClient(function() updateTouchControls(false) end)'
   revoke='elseif touchControlsClaim and GuiService.TouchControlsEnabled then\n   touchControlsClaim=false'
   mutations += [(release,'',0,'destroy','touch-owned'),
                 (revoke,'elseif false then',0,'destroy','touch-replacement')]
   mutations += [('ownClient(function() DodgeVisuals.Destroy() end)','',expected.index('require:HudFold')+1,'destroy','normal'),
                 ('FestivalButtons.Style(b,buttonFeedback)','',0,'destroy','normal')]
   for old,new,pause,mode,variant in mutations:
    assert source.count(old)==1,old
    r=run(source.replace(old,new),True,pause,mode,True,variant)
    assert r.returncode and any(x in r.stderr for x in ['Post-terminal','Owned resource not retired','Singleton cleanup ownership wrong','Actual Controls Stop not exactly once','fixture cleanup error','Touch control replacement/restoration incorrect','HUD bypassed styled button factory']),r.stdout+r.stderr
   print(f'PASS {len(mutations)} ownership/startup negative controls')
