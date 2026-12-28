-- Offline route regression. Use actual soccer/beam rules, scripted actors,
-- a deterministic clock and mocked Roblox services. No network or live players.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local process=require("@lune/process")
local function loadScript(path,env)
 return luau.load(fs.readFile(path),{debugName=path,environment=env})()
end
local function evaluate(label,layout)
 local clock,step,cones=0,nil,{}
 local function signal()
  return {Connect=function()end}
 end
 local function actor(class)
  local obj={ClassName=class,Name=class,Health=100,Position=rb.Vector3.zero,Triggered=signal()}
  function obj:SetAttribute(k,v)self[k]=v end
  function obj:FindFirstChild(name)return self[name]end
  function obj:FindFirstChildOfClass(name)return self[name]end
  function obj:PivotTo(cf)self.HumanoidRootPart.Position=cf.Position end
  function obj:Destroy()
   if self.Parent then self.Parent[self.Name]=nil end
  end
  function obj:ClearAllChildren()end
  return setmetatable(obj,{__newindex=function(self,k,v)
   if k=="Parent" then
    v[self.Name]=self
    if self.Name=="TrainingCone" then table.insert(cones,self) end
   elseif k=="CFrame" then self.Position=v.Position;return end
   rawset(self,k,v)
  end})
 end
 local workspace={ScreamSimulatorWorld=actor("Model"),SetAttribute=function()end}
 local run={IsStudio=function()return true end,Heartbeat={Connect=function(_,fn)step=fn end}}
 local services={Players={PlayerRemoving=signal()},RunService=run,ReplicatedStorage={Shared={Config="Config",SoccerShot="SoccerShot"}}}
 local config={CompactCity=layout~=nil,CityLayout=layout,VoiceCombat=loadScript("src/ReplicatedStorage/Shared/VoiceCombat.luau",{})}
 local modules={Config=config,SoccerShot=loadScript("src/ReplicatedStorage/Shared/SoccerShot.luau",{Vector3=rb.Vector3})}
 local env={workspace=workspace,Instance={new=actor},Enum=rb.Enum,Vector3=rb.Vector3,UDim=rb.UDim,UDim2=rb.UDim2,
  CFrame=rb.CFrame,Color3=rb.Color3,script={Parent={CombatRules="Rules"}},os={clock=function()return clock end},
  game={PlaceId=0,GameId=0,GetService=function(_,key)return services[key] end},
  require=function(key)return assert(modules[key])end,task={wait=function(seconds)
   local frames=math.ceil(seconds*60)
   for _=1,frames do clock+=seconds/frames;step(seconds/frames) end
  end}}
 modules.Rules=loadScript("src/ServerScriptService/CombatRules.luau",env)
 local soccer=loadScript("src/ServerScriptService/SoccerChallenge.luau",env)
 local audit=loadScript("tests/StudioSoccerAudit.luau",env)(soccer)
 assert(audit.passed and audit.checks>=11 and audit.completed==0)
 local surface=1.2
 if layout then
  for _,part in layout.PartSpecs do
   if part.id=="FootballLawn" then surface=part.position.Y+part.size.Y/2 end
  end
  assert(surface~=1.2,"No pitch support")
  for _,point in layout.Soccer.lost do assert((point-layout.Soccer.center).Magnitude<150,"Pickup cancels attempt") end
 end
 assert(#cones==12,"Expected four three-part cones")
 for i,cone in cones do
  local expected=surface+((i-1)%3)*.7
  assert(math.abs(cone.Position.Y-cone.Size.X/2-expected)<.001,"Detached cone section")
 end
 local result=loadScript("tests/StudioSoccerCompletion.luau",env)(soccer)
 assert(result.passed,result.error)
 assert(result.completed==1 and result.failed==0 and result.shots>=9)
 print("PASS",label,audit.checks,"audit checks",result.shots,"synthetic shots",clock,"simulated seconds")
 if not layout then return end
 local shot=modules.SoccerShot
 local gate=loadScript("src/ReplicatedStorage/Shared/VoiceActivation.luau",{})
 -- Exercise the real client guide with Lune instances, including ownership,
 -- lifecycle, docked meters, scoring radii, and malformed streaming states.
 local scene=rb.Instance.new("Workspace")
 local parent=rb.Instance.new("Folder");parent.Name="ScreamSimulatorWorld";parent.Parent=scene
 local holder=rb.Instance.new("Model");holder.Name="SoccerAttempt_985";holder.Parent=parent
 holder:SetAttribute("OwnerUserId",992);holder:SetAttribute("Phase","Dribble")
 holder:SetAttribute("PitchSurface",surface);holder:SetAttribute("Stage",1)
 local cue=rb.Instance.new("Part");cue.Name="ChallengeBall";cue.Position=layout.Soccer.origin;cue.Parent=holder
 local caption=rb.Instance.new("BillboardGui");caption.Name="ChallengeCaption";caption.Parent=cue
 local text=rb.Instance.new("TextLabel");text.Text="Original";text.Parent=caption
 local target=rb.Instance.new("Part");target.Name="Target";target.Position=layout.Soccer.gates[1];target.Parent=holder
 target.LocalTransparencyModifier=.22
 local track=rb.Instance.new("Frame");track.Name="Track";track.ZIndex=2
 local guideEnv=table.clone(rb)
 guideEnv.workspace=scene;guideEnv.game=env.game;guideEnv.require=env.require
 local guide=loadScript("src/StarterPlayer/StarterPlayerScripts/SoccerGuide.luau",guideEnv).new({UserId=985},track,config)
 local data={activeQuest="nick",gearMultiplier=1}
 local function render()
  guide:Step(.06,data,.41,true,gate.OnPower)
  return scene:FindFirstChild("NickShotGuide")
 end
 assert(not render(),"Another player's attempt lit the pitch")
 holder:SetAttribute("OwnerUserId",985);holder:SetAttribute("Phase","Find")
 assert(not render(),"Pickup phase revealed the first gate")
 holder:SetAttribute("Phase","Dribble")
 local overlay=assert(render())
 assert(#overlay:GetChildren()==25 and target.LocalTransparencyModifier==1)
 assert(overlay.ActiveGate.GateInfo.Instruction.Text:find("GATE 1/4") and track.SoftShot and track.SuggestedShot.Visible)
 assert(overlay.ActiveGate.GateInfo.Instruction.Text:find("Match mic to") and text.Text=="Aim ball along gold arrows")
 for _,piece in overlay:GetChildren() do
  assert(piece.Anchored and not piece.CanCollide and not piece.CanTouch and not piece.CanQuery)
  assert(math.abs(piece.CFrame.Position.Y-surface)<.13 and piece.CFrame.Position.Y>surface)
  if piece.Name=="ScoringArc" then
   local horizontal=(piece.CFrame.Position-target.Position)*rb.Vector3.new(1,0,1)
   assert(math.abs(horizontal.Magnitude-4.5)<.001,"Guide disagrees with the gate radius")
  end
 end
 local startWidth=track.SoftShot.Size.X.Scale
 data.gearMultiplier=1.32;track.Parent=rb.Instance.new("TextButton")
 assert(render()==overlay and track.SoftShot.Size.X.Scale<startWidth,"Docking or gear adjustment failed")
 holder:SetAttribute("Phase","Targets");holder:SetAttribute("Stage",4)
 target.Position=layout.Soccer.goals[4]
 assert(render()==overlay and overlay.ActiveGate.GateInfo.Instruction.Text:find("TARGET 4/5"))
 local offset=(overlay.ScoringArc.CFrame.Position-target.Position)*rb.Vector3.new(1,0,1)
 assert(math.abs(offset.Magnitude-3.5)<.001,"Moving target guide does not shrink")
 guide:Step(.06,data,.41,false,gate.OnPower)
 assert(not scene:FindFirstChild("NickShotGuide") and math.abs(target.LocalTransparencyModifier-.22)<.001 and text.Text=="Original")
 assert(render())
 target.Parent=nil;assert(not render() and #track:GetChildren()==0,"Streamed target leaked guidance")
 target.Parent=holder;assert(render());guide:Destroy()
 assert(not render() and #track:GetChildren()==0 and text.Text=="Original"
  and math.abs(target.LocalTransparencyModifier-.22)<.001,"Guide survived teardown")
 print("PASS",label,"owner-local guidance, meter band, footprint, streaming and retirement")
 for _,gain in {1,1.06,1.12,1.32} do
  local character=actor("Model");character.HumanoidRootPart=actor("Part");character.Humanoid=actor("Humanoid")
  local player={UserId=985,DisplayName="Practice",Character=character}
  soccer.Start(player,function(message)
   assert(not message:find("Cone clipped") and not message:find("Out of bounds"),message)
  end,error,error)
  for i,point in layout.Soccer.lost do
   character.HumanoidRootPart.Position=point
   assert(soccer.Collect(player,i))
  end
  local attempt=workspace.ScreamSimulatorWorld.SoccerAttempt_985
  assert(attempt.Stage==1 and attempt.Phase=="Dribble" and attempt.PitchSurface==surface)
  local turns=0
  while attempt.Phase=="Dribble" do
   turns+=1
   assert(turns<=16,"Guidance did not reach four gates")
   local ball,target=attempt.ChallengeBall.Position,attempt.Target.Position
   local low,high,aim,power,bend=shot.Guide(layout.Soccer,"Dribble",attempt.Stage,ball,target,gate.OnPower,gain)
   assert(low>=gate.OnPower and low<high and high<=1 and aim and power>=low and power<=1,"Unusable shot suggestion")
   assert(shot.Reach(high*gain)<=28.01 and shot.Reach((high+.01)*gain)>28,"Uncalibrated soft band")
   assert(not bend or power<=high,"Setup shot too strong")
   local origin=ball-aim.Unit*5
   character.HumanoidRootPart.Position=origin
   local stats=config.VoiceCombat.Stats(7,power,false,false,gain)
   assert(soccer.Hit(player,origin,aim.Unit,stats.range,stats.width,stats.power))
   env.task.wait(5.5)
  end
  assert(attempt.Phase=="Targets" and attempt.Stage==1 and turns*5.5<90)
  print("PASS",label,"guided gates",gain,turns,"synthetic shots at 5.5s intervals")
  soccer.Cancel(player)
 end
end
local function layoutFrom(path)
 return loadScript(path,{Vector3=rb.Vector3,Color3=rb.Color3})
end
evaluate("original",nil)
evaluate("Map10",layoutFrom("src/ReplicatedStorage/Shared/CompactLayout.luau"))
if process.args[1] then evaluate("staged",layoutFrom(process.args[1])) end
