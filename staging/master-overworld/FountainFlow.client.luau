-- Animate the four individual currents on the viewer's machine only. The
-- server supplies Terrain water, foam endpoints and walkable stone rims.
local tags=game:GetService("CollectionService")
local player=game:GetService("Players").LocalPlayer
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local tag="NexusWater"
local active={}
local up=Vector3.yAxis

local function ribbon(parent,name)
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Name,b.Name=name.." start",name.." end"
 a.Parent,b.Parent=parent,parent
 local line=Instance.new("Beam")
 line.Name=name
 line.Attachment0,line.Attachment1=a,b
 line.Color=ColorSequence.new(Color3.fromRGB(222,255,251))
 line.LightInfluence=.34
 line.Transparency=NumberSequence.new(.22,.53)
 line.Segments=8
 line.Enabled=false
 line.Parent=parent
 return line
end

local function bind(model)
 if active[model] then return end
 local outlets={}
 for _,flow in model:GetDescendants() do
  if flow.Name~="Falling water" or not flow:IsA("Beam") then continue end
  local lip,splash=flow.Attachment0,flow.Attachment1
  if not lip or not splash then continue end
  local span=splash.WorldPosition-lip.WorldPosition
  local reach=Vector3.new(span.X,0,span.Z)
  local pivot=splash.Parent
  local curl=ribbon(pivot,"Travelling crest")
  curl.FaceCamera=true
  local rings={ribbon(pivot,"Impact wake"),ribbon(pivot,"Outer wake")}
  table.insert(outlets,{
   point=splash.WorldPosition,source=lip.WorldPosition,fall=up*span.Y,
   reach=reach,side=up:Cross(reach.Unit),curl=curl,rings=rings,
   current=flow.Parent:FindFirstChild("Aerated current"),
   drops=lip:FindFirstChild("Spillway droplets"),spray=pivot:FindFirstChild("Pool spray"),
   foam=pivot:FindFirstChild("Water landing foam"),
  })
 end
 if #outlets>0 then active[model]=outlets end
end

local function setDetail(o,on)
 if o.on==on then return end
 o.on=on
 o.curl.Enabled=on
 for _,line in o.rings do line.Enabled=on end
 for _,fx in {o.current,o.drops,o.spray,o.foam} do fx.Enabled=on end
end

local function unbind(model)
 local outlets=active[model]
 if not outlets then return end
 active[model]=nil
 local function dispose(line)
  local a,b=line.Attachment0,line.Attachment1
  line:Destroy()
  if a then a:Destroy() end
  if b then b:Destroy() end
 end
 for _,o in outlets do
  setDetail(o,true)
  dispose(o.curl)
  for _,line in o.rings do dispose(line) end
 end
end

-- Short ribbons follow the same ballistic arc as the main sheet. Only
-- their highlights move. No new parts, raycasts or server motion updates.
local function update(o,t)
 local phase=t/.62%1
 local tail,head=math.max(0,phase*1.25-.25),math.min(1,phase*1.25)
 local offset=o.side*(.42*math.sin(4*t))
 local line=o.curl
 line.Attachment0.WorldPosition=o.source+offset+o.reach*tail+o.fall*(tail*tail)
 line.Attachment1.WorldPosition=o.source+offset+o.reach*head+o.fall*(head*head)
 line.Width0=.04
 line.Width1=.17*math.sin(phase*math.pi)
 -- Two offset semicircles rise from each landing and taper into the pool.
 for index,arc in o.rings do
  local u=(t*.82+index*.5)%1
  local radius=.24+u*2.4
  local side=index==1 and o.side or -o.side
  local tangent=up:Cross(side)
  local center=o.point+up*.045
  arc.Attachment0.WorldCFrame=CFrame.fromMatrix(center-side*radius,tangent,side)
  arc.Attachment1.WorldCFrame=CFrame.fromMatrix(center+side*radius,-tangent,-side)
  arc.CurveSize0=radius*1.31
  arc.CurveSize1=arc.CurveSize0
  arc.Width0=.15*math.sin(u*math.pi)
  arc.Width1=arc.Width0*.3
 end
end

local added=tags:GetInstanceAddedSignal(tag):Connect(bind)
local removed=tags:GetInstanceRemovedSignal(tag):Connect(unbind)
for _,m in tags:GetTagged(tag) do bind(m) end
local elapsed=0
local clock=run.Heartbeat:Connect(function(dt)
 elapsed+=dt
 if elapsed<1/24 then return end
 elapsed%=1/24
 local camera=workspace.CurrentCamera
 local animate=camera~=nil and not gui.ReducedMotionEnabled and player:GetAttribute("BossReducedEffects")~=true
 for _,outlets in active do
  local on=animate and (camera.CFrame.Position-outlets[1].point).Magnitude<135
  for i,o in outlets do
   setDetail(o,on)
   if on then update(o,os.clock()+i*.33) end
  end
 end
end)
script.Destroying:Connect(function()
 clock:Disconnect()
 added:Disconnect()
 removed:Disconnect()
 for model in active do unbind(model) end
end)
