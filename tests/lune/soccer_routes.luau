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
  function obj:SetAttribute()end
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
 local services={Players={PlayerRemoving=signal()},RunService=run,ReplicatedStorage={Shared={Config="Config"}}}
 local config={CompactCity=layout~=nil,CityLayout=layout,VoiceCombat=loadScript("src/ReplicatedStorage/Shared/VoiceCombat.luau",{})}
 local modules={Config=config}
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
end
local function layoutFrom(path)
 return loadScript(path,{Vector3=rb.Vector3,Color3=rb.Color3})
end
evaluate("original",nil)
evaluate("Map10",layoutFrom("src/ReplicatedStorage/Shared/CompactLayout.luau"))
if process.args[1] then evaluate("staged",layoutFrom(process.args[1])) end
