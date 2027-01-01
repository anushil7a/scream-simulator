-- Client-only portal trim. The tagged prompt remains the sole travel interaction.
local tags=game:GetService("CollectionService")
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Style=require(shared:WaitForChild("BeamStyle"))
local gates={}
local cyan=Color3.fromRGB(49,227,240)
local gold=Color3.fromRGB(255,183,67)
local blue=Color3.fromRGB(79,98,245)
local navy=Color3.fromRGB(21,30,62)
local tau=2*math.pi

-- Only dim the local city ornament while the first speaker asks for aim.
-- The anchor, portal prompt and travel conditions are never modified.
local function intro(gate,quiet)
 if gate.hall or gate.quiet==quiet then return end
 gate.quiet=quiet
 if quiet then
  gate.saved={}
  for _,node in gate.model:GetDescendants() do
   if node:IsA("Beam") then
    gate.saved[node]=node.Transparency
    node.Transparency=NumberSequence.new(node.Parent==gate.hub and .91 or .48)
   elseif node.Name=="Well" or node.Name=="Inlay" then
    gate.saved[node]=node.Transparency
    node.Transparency=node.Name=="Well" and .66 or .59
   end
  end
  local gateway=gate.model.Parent and gate.model.Parent.Parent
  if gateway and gateway.Name=="HallGateway" then
   local stage=gateway.Parent and gateway.Parent:FindFirstChild("MasterOverworld")
   local city=stage and stage:FindFirstChild("NexusCity")
   if city then
    for _,tile in city:GetChildren() do
     if tile.Name=="Inlay_hall_portal" then
      for _,layer in tile:GetDescendants() do
       if layer:IsA("Frame") then
        gate.saved[layer]=layer.BackgroundColor3
        layer.BackgroundColor3=layer.BackgroundColor3:Lerp(Color3.fromRGB(176,155,118),.58)
       end
      end
     end
    end
   end
   for _,node in gateway:GetChildren() do
    if node:IsA("BasePart") and node.Material==Enum.Material.Neon then
     gate.saved[node]=node.LocalTransparencyModifier
     node.LocalTransparencyModifier=math.max(node.LocalTransparencyModifier,.67)
    end
   end
  end
 elseif gate.saved then
  for node,value in gate.saved do
   if node.Parent then
    if node:IsA("Frame") then node.BackgroundColor3=value
    elseif node.Parent.Name=="HallGateway" then node.LocalTransparencyModifier=value
    else node.Transparency=value end
   end
  end
  gate.saved=nil
 end
end

local function remove(prompt)
 local gate=gates[prompt]
 if gate then intro(gate,false);gate.model:Destroy();gates[prompt]=nil end
end

local function add(prompt)
 local anchor=prompt.Parent
 if gates[prompt] or not anchor or not anchor:IsA("BasePart") then return end
 local hall=prompt:HasTag("HallTravelPortal")
 local radius=hall and 6.3 or 3.42
 local center=anchor.CFrame*(hall and CFrame.new(0,3.3,2.6) or CFrame.new(0,.63,0)*CFrame.Angles(0,math.pi/2,0))
 local model=Instance.new("Model")
 model.Name="ResonanceIris"
 local function piece(name,cf,w,h,d,color)
  local part=Instance.new("Part")
  part.Name=name;part.CFrame=cf;part.Size=Vector3.new(w,h,d)*radius
  part.Color=color;part.Material=color==navy and Enum.Material.SmoothPlastic or Enum.Material.Neon
  part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false
  part.Parent=model
  return part
 end
 -- Four split fins leave the lettering and floor untouched.
 for _,angle in {1,3,5,7} do
  local cf=center*CFrame.Angles(0,0,angle*tau/8)
  piece("Fin",cf*CFrame.new(0,radius,0),.46,.15,.12,navy)
  piece("Inlay",cf*CFrame.new(0,radius,0),.31,.043,.13,gold)
 end
 local hub=piece("Pulse",center,.04,.04,.04,cyan)
 hub.Transparency=1
 local function arc(parent,a,b,r,width,c1,c2)
  local beam=Instance.new("Beam")
  local function point(t)
   local node=Instance.new("Attachment")
   node.CFrame=CFrame.Angles(0,0,t)*CFrame.new(0,-radius*r,0)
   node.Parent=parent
   return node
  end
  beam.Attachment0=point(a);beam.Attachment1=point(b)
  local bend=4/3*math.tan((b-a)/4)*radius*r
  beam.CurveSize0=bend;beam.CurveSize1=bend
  beam.Width0=width*radius;beam.Width1=c1==c2 and beam.Width0 or beam.Width0*.08
  beam.Color=ColorSequence.new(c1,c2);beam.Transparency=NumberSequence.new(0)
  beam.LightEmission=hall and .65 or .05;beam.LightInfluence=0;beam.FaceCamera=true;beam.Segments=12
  beam.Parent=parent
 end
 -- The pale city paving washes out additive cyan. Use an opaque blue rim there.
 local rim=hall and cyan or Color3.fromRGB(17,78,157)
 local frame=piece("Rim",center,.04,.04,.04,navy)
 frame.Transparency=1
 for i=0,3 do
  local a=i*tau/4
  arc(frame,a,a+tau/4,.96,.052,rim,rim)
  arc(frame,a+.06,a+tau/4-.06,.895,.024,blue,blue)
  arc(hub,a,a+1.24,.82,.072,i%2==0 and gold or cyan,blue)
 end
 -- A translucent well gives the spiral contrast against both sky and stone.
 local violet=Color3.fromRGB(147,93,255)
 local ice=Color3.fromRGB(174,255,255)
 local well=piece("Well",center*CFrame.Angles(0,math.pi/2,0),.012,1.72,1.72,navy)
 well.Shape=Enum.PartType.Cylinder
 well.Transparency=hall and .32 or .22
 local function spiral(angle,outer,inner,width,color)
  local function point(t,r)
   local node=Instance.new("Attachment")
   node.CFrame=CFrame.Angles(0,0,t)*CFrame.new(0,-radius*r,0)
   node.Parent=hub
   return node
  end
  local trail=Instance.new("Beam")
  trail.Name="Vortex"
  trail.Attachment0=point(angle,outer)
  trail.Attachment1=point(angle+2.45,inner)
  trail.CurveSize0=radius*outer*.83
  trail.CurveSize1=radius*inner*1.65
  trail.Width0=radius*.006
  trail.Width1=radius*width
  trail.Color=ColorSequence.new(blue,color)
  trail.Transparency=NumberSequence.new(.52,.06)
  trail.LightEmission=.42;trail.LightInfluence=0
  trail.FaceCamera=true;trail.Segments=16
  trail.Parent=hub
 end
 for i=0,2 do
  local angle=i*tau/3
  spiral(angle,.77,.29,.128,hall and cyan or violet)
  spiral(angle+.23,.71,.25,.034,ice)
  arc(hub,angle,angle+1.99,.21,.046,ice,blue)
 end
 model.Parent=anchor
 gates[prompt]={model=model,hub=hub,center=center,radius=radius,hall=hall}
end

local connections={}
local wakeRadius,sleepRadius=135,160
local qualityConnection=Style.WatchQuality(function(low)
 wakeRadius,sleepRadius=135,160
 if low then wakeRadius,sleepRadius=75,90 end
end)
if qualityConnection then table.insert(connections,qualityConnection) end
for _,tag in {"HallTravelPortal","CityTravelPortal"} do
 table.insert(connections,tags:GetInstanceAddedSignal(tag):Connect(add))
 table.insert(connections,tags:GetInstanceRemovedSignal(tag):Connect(remove))
 for _,prompt in tags:GetTagged(tag) do add(prompt) end
end
-- A camera beyond the near fade can still look through the iris at the player.
local function blocksFocus(gate,camera)
 local eye=gate.center:PointToObjectSpace(camera.CFrame.Position)
 local target=gate.center:PointToObjectSpace(camera.Focus.Position)
 if eye.Z*target.Z>=0 then return false end
 local crossing=eye:Lerp(target,eye.Z/(eye.Z-target.Z))
 return crossing.Magnitude<gate.radius+(gate.hidden and 1.5 or 1)
end

local elapsed=0
table.insert(connections,run.Heartbeat:Connect(function(dt)
 elapsed+=dt
 if elapsed<1/30 then return end
 elapsed=0
 local camera=workspace.CurrentCamera
 if not camera then return end
 local motion=not gui.ReducedMotionEnabled and player:GetAttribute("BossReducedEffects")~=true
 for _,gate in gates do
  intro(gate,not gate.hall and player:GetAttribute("PlazaSoundCheck")==true)
  local distance=(camera.CFrame.Position-gate.center.Position).Magnitude
  -- Clear the lens when backing into a portal, including in reduced motion.
  local hidden=distance<gate.radius*(gate.hidden and 1.45 or 1.25) or blocksFocus(gate,camera)
  if hidden~=gate.hidden then
   gate.hidden=hidden
   for _,node in gate.model:GetDescendants() do
    if node:IsA("Beam") then node.Enabled=not hidden
    elseif node:IsA("BasePart") then node.LocalTransparencyModifier=hidden and 1 or 0 end
   end
  end
  if distance>sleepRadius then gate.awake=false elseif distance<wakeRadius then gate.awake=true end
  local _,visible=camera:WorldToViewportPoint(gate.center.Position)
  if motion and gate.awake and visible and not hidden and not gate.quiet then
   gate.hub.CFrame=gate.center*CFrame.Angles(0,0,-os.clock()*.92)
  end
 end
end))
script.Destroying:Connect(function()
 for _,connection in connections do connection:Disconnect() end
 for prompt in gates do remove(prompt) end
end)
