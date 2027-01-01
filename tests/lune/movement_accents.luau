-- Production LocalScript, real vector and color math; mocked contacts,
-- server stamps, GUI and signals. No renderer, input or physics claims.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/MovementAccents.client.luau")
local V,Material=rb.Vector3.new,rb.Enum.Material
local function signal()
 local event={}
 function event:Connect(fn)
  assert(not self.cb);self.cb=fn
  return {Disconnect=function()self.cb=nil end}
 end
 return event
end
local function item(data)
 function data:GetAttribute(key)return self[key]end
 function data:FindFirstChild(name)return self[name]end
 data.FindFirstChildOfClass=data.FindFirstChild
 return data
end
local function run(touch)
 local now,rays,cost=40,0,0
 local heartbeat,destroying,removing=signal(),signal(),signal()
 local root=item({Position=V(0,3,0),Size=V(2,2,1),CFrame=rb.CFrame.new(0,3,0),AssemblyLinearVelocity=V(0,0,-25)})
 local h={FloorMaterial=Material.Concrete,HipHeight=2,Health=100}
 local c=item({Parent=true,Humanoid=h,HumanoidRootPart=root})
 local left,right=if touch then "Left Leg" else "LeftFoot",if touch then "Right Leg" else "RightFoot"
 c[left]={Position=V(-.5,1,0),Size=V(1,1,1)}
 c[right]={Position=V(.5,1,0),Size=V(1,1,1)}
 local menu={Visible=false}
 local gui={MenuIsOpen=false,ReducedMotionEnabled=false}
 local screen=item({ScreamUI=item({Enabled=true,Menu=menu})})
 local player=item({Character=c,CharacterRemoving=removing,PlayerGui=screen})
 local services={Players={LocalPlayer=player},GuiService=gui,UserInputService={TouchEnabled=touch},RunService={Heartbeat=heartbeat}}
 local earth={Color=rb.Color3.fromRGB(107,88,64)}
 local normal=V(.25,1,.12).Unit
 local hit={Material=Material.Concrete,Instance=earth,Position=V(0,0,0),Normal=normal}
 local world={Terrain={GetMaterialColor=function(_,material)assert(material==Material.Sand);return earth.Color end}}
 function world:GetServerTimeNow()return now end
 function world:Raycast(from,delta,params)
  rays+=1
  assert(from==root.Position and delta.Y<0 and params.RespectCanCollide and not params.IgnoreWater)
  assert(params.FilterDescendantsInstances[1]==c)
  return hit
 end
 local beams,bursts,anchor={},{},nil
 local function new(class)
  cost+=1
  local obj={}
  if class=="Part" then
   assert(not anchor);anchor=obj
   function obj:Destroy()self.destroyed=true end
   function obj:SetAttribute(name,value)assert(name=="Motion");table.insert(bursts,value)end
  elseif class=="Beam" then table.insert(beams,obj)
  else assert(class=="Attachment") end
  return obj
 end
 local env=table.clone(rb)
 env.script={Destroying=destroying}
 env.game={GetService=function(_,name)return assert(services[name])end}
 env.workspace=world
 env.Instance={new=new}
 env.RaycastParams={new=function()return {}end}
 luau.load(source,{environment=env})()
 local function tick(n,dt)
  for _=1,n do now+=dt or 1/60;heartbeat.cb() end
 end
 local function visible()
  local count=0
  for _,beam in beams do
   if beam.Enabled then
    count+=1
    local maximum=bursts[#bursts]=="Kick" and .34 or .2
    assert(beam.Width0>beam.Width1 and beam.Width0<=maximum and beam.FaceCamera and beam.Segments==1)
    assert(beam.Attachment0~=beam.Attachment1 and beam.Attachment1.Parent==anchor)
   end
  end
  return count
 end
 local function fall(speed)
  h.FloorMaterial=Material.Air;root.AssemblyLinearVelocity=V(5,-speed,-4)
  tick(13)
  h.FloorMaterial=hit and hit.Material or Material.Concrete
  root.AssemblyLinearVelocity=V(0,0,-25)
  tick(6)
 end
 tick(15)
 assert(cost==0 and rays==0,"Unknown preference lit effects")
 player.BossReducedEffects=false;tick(4)
 assert(cost==0 and rays==0,"Velocity alone caused a sprint burst")
 player.Sprinting=true;tick(4)
 assert(bursts[1]=="Sprint" and visible()==(touch and 3 or 4))
 assert(anchor.Anchored and not anchor.CanCollide and not anchor.CanQuery and not anchor.CanTouch and anchor.Transparency==1)
 tick(40)
 assert(#bursts==1 and rays==1 and visible()==0,"Continuous sprint repeated effects")
 player.Sprinting=false
 h.FloorMaterial=Material.Air;root.AssemblyLinearVelocity=V(0,32,0)
 player.ExtraJumpAt=now;tick(3)
 root.ExtraJumpAt=now-1;tick(2)
 assert(#bursts==1,"Stale or wrong-owner confirmation")
 root.ExtraJumpAt=now;tick(5)
 assert(bursts[2]=="Kick" and visible()==(touch and 4 or 6))
 assert(beams[1].Width0>.28,"Kick lost its main silhouette")
 for _,b in beams do
  if b.Enabled then assert(b.Attachment1.Position.Y<b.Attachment0.Position.Y) end
 end
 tick(20)
 assert(visible()==0 and #bursts==2 and rays==1)
 root.AssemblyLinearVelocity=V(0,-67,0);tick(5)
 -- The trailing accent starts at 26% of the hard landing.
 h.FloorMaterial=Material.Concrete;tick(7)
 assert(bursts[3]=="Landing" and visible()==(touch and 4 or 7))
 local strength=beams[1].Width0
 for _,b in beams do
  if b.Enabled then assert(b.Attachment0.Position:Dot(normal)>.065,"Stroke below ramp") end
 end
 local allocated=cost
 assert(allocated==(touch and 13 or 22),"Pool budget exceeded")
 tick(20)
 hit.Instance=world.Terrain;hit.Material=Material.Sand
 fall(28)
 assert(#bursts==4 and beams[1].Width0<strength,"Soft arrival lacked weight difference")
 player.BossCombatHint="Move left";tick(1)
 assert(visible()==0,"Streak obscured boss tell")
 player.BossCombatHint=nil;tick(3)
 fall(16)
 local saved=hit
 hit=nil;fall(67)
 hit=saved;hit.Material=Material.Water;fall(67)
 hit.Material=Material.Concrete;hit.Instance=earth;tick(2)
 assert(#bursts==4,"Unverified or shallow landing triggered")
 for _,case in {{player,"EchoBoardRiding"},{player,"TestFlight"},{player,"BossReducedEffects"},
  {player,"SustainedActive"},{player,"ArenaBossCombatHint"},{gui,"ReducedMotionEnabled"},
  {menu,"Visible"},{screen,"PartyOpen"},{h,"PlatformStand"},{h,"Sit"},{root,"Anchored"},
  {player,"DodgeEnds",math.huge},{c,"TrainingStrikeAt",math.huge}} do
  local obj,key,value=table.unpack(case)
  local before=obj[key]
  obj[key]=value or true;fall(72)
  obj[key]=before;tick(2)
  assert(#bursts==4 and visible()==0,"Blocked state: "..key)
 end
 h.FloorMaterial=Material.Air;root.AssemblyLinearVelocity=V(0,-65,0);tick(16)
 root.Position=V(100,3,0);h.FloorMaterial=Material.Concrete;tick(1)
 assert(#bursts==4,"Warp triggered stale landing")
 fall(75)
 assert(visible()>0 and cost==allocated,"Pool was not reused")
 local function slowStart()
  player.Sprinting=false;root.AssemblyLinearVelocity=V(0,0,-2);tick(36)
  player.Sprinting=true;tick(4)
  assert(visible()==0,"A slow footstep emitted a sprint accent")
 end
 local function accelerate()
  root.AssemblyLinearVelocity=V(0,0,-14);tick(4)
 end
 slowStart();accelerate()
 assert(#bursts==6 and bursts[6]=="Sprint" and visible()>0,"Missed sprint while gaining speed")
 for _,cancel in {"release","air","pause","timeout","Menu","Conversation","TestPanel"} do
  slowStart()
  if cancel=="release" then player.Sprinting=false
  elseif cancel=="air" then h.FloorMaterial=Material.Air;tick(2);h.FloorMaterial=Material.Concrete
  elseif cancel=="pause" then gui.MenuIsOpen=true;tick(1);gui.MenuIsOpen=false
  elseif cancel=="timeout" then tick(18)
  else
   screen.ScreamUI[cancel]={Visible=true};tick(1);screen.ScreamUI[cancel].Visible=false
  end
  accelerate()
  assert(#bursts==6 and visible()==0,"Late sprint after "..cancel)
 end
 slowStart();accelerate()
 assert(#bursts==7 and visible()>0,"Fresh sprint did not recover")
 removing.cb();assert(visible()==0)
 destroying.cb()
 assert(not removing.cb and not heartbeat.cb and anchor.destroyed and root.Position==V(100,3,0))
 print("PASS "..(touch and "touch R6" or "desktop R15").." burst triggers, contact, comfort, priority and teardown. Peak local instances "..cost)
end
run(true)
run(false)
