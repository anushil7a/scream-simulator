-- Actual local renderer with real Lune Instances, simulated packets and clock.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/LevelAccents.client.luau")
local function signal()
 local s={}
 function s:Connect(cb)
  assert(not s.cb,"Duplicate listener")
  s.cb=cb
  return {Disconnect=function()s.cb=nil end}
 end
 return s
end
local function folder(children)
 function children:WaitForChild(name)return assert(self[name],name)end
 return children
end
local function run(hall)
 local clock=10
 local packet,beat,closing=signal(),signal(),signal()
 local gui={ReducedMotionEnabled=false,MenuIsOpen=false}
 local config={CompactCity=not hall,ResonanceLayout=hall and {},MaxLevel=100,
  InArena=function(position)return position.X>10 end}
 local storage=folder({Shared=folder({Config=config}),ScreamRemotes=folder({State={OnClientEvent=packet}})})
 local player=rb.Instance.new("Folder")
 local screen=rb.Instance.new("Folder")
 screen.Name="PlayerGui";screen.Parent=player
 local hud=rb.Instance.new("ScreenGui")
 hud.Name="ScreamUI";hud.Enabled=true;hud.Parent=screen
 for _,name in {"Menu","TestPanel","Conversation"} do
  local panel=rb.Instance.new("Frame")
  panel.Name=name;panel.Visible=false;panel.Parent=hud
 end
 player:SetAttribute("BossReducedEffects",false)
 local services={GuiService=gui,ReplicatedStorage=storage,RunService={Heartbeat=beat},Players={LocalPlayer=player}}
 local env=table.clone(rb)
 env.game={GetService=function(_,name)return assert(services[name])end}
 env.script={Destroying=closing}
 env.workspace={GetServerTimeNow=function()return clock end,CurrentCamera={CFrame=rb.CFrame.new(0,6,15)}}
 env.os={clock=function()return clock end}
 env.require=function(value)assert(value==config);return config end
 local current,root,humanoid
 local function spawn()
  if current then current.Parent=nil end
  current=rb.Instance.new("Model");current.Name="Character";current.Parent=player
  root=rb.Instance.new("Part");root.Name="HumanoidRootPart";root.Position=rb.Vector3.zero;root.Parent=current
  humanoid=rb.Instance.new("Humanoid");humanoid.Health=100;humanoid.Parent=current
 end
 spawn()
 luau.load(source,{environment=env})()
 local function step(dt)clock+=dt;if beat.cb then beat.cb() end end
 local function state(level,source,test,delayed)
  if not delayed then player:SetAttribute("ScreamLevel",level) end
  packet.cb({level=level,messageKey=source,testSession=test==true,settings={reducedShake=false}})
 end
 local function empty()
  assert(#root:GetChildren()==0,"Stale or premature strokes")
 end
 local function idle()empty();assert(not beat.cb,"Heartbeat leak")end
 local function check(count)
  local edges=0
  for _,obj in root:GetChildren() do
   if obj:IsA("Beam") then
    edges+=1;assert(obj.Attachment0.Parent==root and obj.Attachment1.Parent==root)
    assert(obj.LightEmission<=.12 and obj.Width0*obj.Width1==0 and obj.Segments==1)
   else
    assert(obj:IsA("Attachment") and math.abs(obj.Position.X)>1 and math.abs(obj.Position.X)<3.5)
    assert(obj.Position.Y> -2.5 and obj.Position.Y<4)
   end
  end
  assert(edges==count and #root:GetChildren()==count*2.5,"Wrong effect budget "..edges)
 end
 state(9,"levelStats");idle()
 state(11,"welcome");idle()
 state(12,"levelStats",true);idle()
 state(13,"levelStats");idle()
 state(14,"levelStats",false,true);step(.3);empty()
 player:SetAttribute("ScreamLevel",14);step(.05);step(.15);check(4)
 local tip=root:FindFirstChild("MasteryEchoRise")
 assert(not tip)
 local first=root:FindFirstChild("LevelRise")
 local position=first.Attachment1.Position
 step(.13)
 assert(first.Attachment1.Position~=position,"Stuck fold")
 check(4)
 step(.65);idle()
 state(14,"levelStats");idle()
 state(15,"levelStats");step(.20)
 local old=root
 spawn();step(.06);assert(#old:GetChildren()==0);idle()
 state(16,"levelStats");idle()
 state(17,"levelStats");humanoid.Health=0;step(.22);idle();humanoid.Health=100
 gui.ReducedMotionEnabled=true;state(18,"levelStats");idle()
 gui.ReducedMotionEnabled=false;player:SetAttribute("BossReducedEffects",true)
 state(19,"levelStats");idle();player:SetAttribute("BossReducedEffects",false)
 player:SetAttribute("SustainedActive",true)
 state(20,"levelStats");step(.8);empty()
 state(21,"levelStats");step(.2);empty()
 player:SetAttribute("SustainedActive",false);step(.13);empty();step(.15);step(.25);check(12)
 player:SetAttribute("BossCombatHint","Move");step(.01);idle()
 state(22,"levelStats");step(4);empty();step(2);idle()
 player:SetAttribute("BossCombatHint",nil)
 root.Position=rb.Vector3.new(11,2,0)
 state(23,"levelStats");step(.25);empty();step(5.3);idle()
 root.Position=rb.Vector3.zero
 current:SetAttribute("TrainingStrikeAt",clock+.7)
 state(24,"levelStats");step(.3);empty()
 state(25,"resync");idle()
 step(1)
 state(26,"levelStats");step(.2);check(4)
 gui.ReducedMotionEnabled=true;step(.01);idle()
 gui.ReducedMotionEnabled=false
 state(27,"levelStats");step(.2)
 state(28,"levelStats",true);idle()
 state(29,"levelStats");idle()
 for index,name in {"Menu","TestPanel","Conversation","PartyOpen"} do
  if name=="PartyOpen" then screen:SetAttribute(name,true) else hud[name].Visible=true end
  state(29+index,"levelStats");step(.4);empty()
  if name=="PartyOpen" then screen:SetAttribute(name,false) else hud[name].Visible=false end
  step(.25);check(index==1 and 12 or 4)
  hud.Menu.Visible=true;step(.01);idle();hud.Menu.Visible=false
 end
 player:SetAttribute("BossReducedEffects",nil)
 state(34,"levelStats");step(.4);empty()
 player:SetAttribute("BossReducedEffects",false);step(.25);check(4)
 player:SetAttribute("BossReducedEffects",nil);step(.01);idle()
 state(35,"levelStats");step(5.4);idle()
 player:SetAttribute("BossReducedEffects",false)
 gui.ReducedMotionEnabled=nil
 setmetatable(gui,{__index=function(_,k)if k=="ReducedMotionEnabled" then error("Unavailable") end end})
 state(36,"levelStats");step(.4);empty();step(5);idle()
 setmetatable(gui,nil);state(37,"levelStats");step(.4);empty()
 gui.ReducedMotionEnabled=false;step(.25);check(4);step(1);idle()
 hud.Menu.Visible=true;state(38,"levelStats");step(2);empty();step(4);idle();hud.Menu.Visible=false
 print("PASS level-up UI deferral, absent and unavailable motion preferences, bounded wait")
 for level=10,100,10 do
  state(level-1,"welcome");idle()
  state(level,"levelStats");step(.17);step(.5)
  local major=level==50 or level==100
  check(major and 16 or 12)
  assert((root:FindFirstChild("MasteryEchoRise")~=nil)==major)
  step(1.4);idle()
 end
 state(47,"welcome");state(52,"levelStats");step(.2);step(.55);check(16)
 closing.cb();idle();assert(not packet.cb)
 print("PASS LevelAccents",hall and "Hall" or "Overworld","10 unlocks, 2 major accents, normal gain, delayed replication, duplicate, respawn, test mode, combat and cleanup")
end
run(false)
run(true)
