-- Local venue lighting. The server already broadcasts accepted beam segments.
-- Neither the floor emblem nor the meter banks participate in gameplay.
local storage=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local gui=game:GetService("GuiService")
local dead=false
local connections,banks={},{}
local cabinets,pools,layoutDirty={},{ {},{},{},{},{},{} },true
local crest,shield,crossed,fill
local ring
local function restoreRing()
 if not ring then return end
 local mark=ring.mark
 if mark.Parent then
  mark.Color=ring.color
  mark.Transparency=ring.transparency
  mark.Thickness=ring.thickness
 end
 ring=nil
end
local function connect(signal,fn)
 table.insert(connections,signal:Connect(fn))
end
local function reset(bank)
 if not bank.untilAt then return end
 bank.untilAt=nil
 for bar,base in pairs(bank.strips) do
  bar.Size=base.size
  bar.Position=base.position
  bar.BackgroundColor3=base.color
 end
end
local function clearCrest(removing)
 local old=crest
 crest,shield,crossed,fill=nil,nil,nil,nil
 if not old then return end
 if removing then
  -- DescendantRemoving can run while the hierarchy is locked. Retire
  -- only this instance, even if the deck returns before the next task.
  old.Enabled=false
  task.defer(function() old:Destroy() end)
 else old:Destroy() end
end
local function close()
 if dead then return end
 dead=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for _,bank in pairs(banks) do reset(bank) end
 for _,slot in pairs(cabinets) do
  if slot.print then slot.print:Destroy() end
  for face in pairs(slot.faces) do face.Enabled=true end
 end
 for _,pool in pools do for _,print in pool do print:Destroy() end end
 table.clear(cabinets);table.clear(pools)
 clearCrest(false)
 restoreRing()
end
connect(script.Destroying,close)
local shared=storage:WaitForChild("Shared")
if dead then return end
local configModule=shared:WaitForChild("Config")
if dead then return end
local config=require(configModule)
if dead then return end
if not config.ResonanceLayout then close();return end
local world=workspace:WaitForChild("ScreamSimulatorWorld")
if dead then return end
local hall=world:WaitForChild("Hall")
if dead then return end
connect(hall.Destroying,close)

local gold=Color3.fromRGB(255,203,99)
local aqua=Color3.fromRGB(94,237,224)
local ash=Color3.fromRGB(100,129,153)
local ivory=Color3.fromRGB(255,244,207)
local function emblem(deck)
 -- One print on the existing apron, inset from the cyan edge and spawn
 -- ring. The top face runs toward -Z across the canvas and +X down it.
 local scale=16
 local surface=Instance.new("SurfaceGui")
 surface.Name="HallBoundary"
 surface.Face=Enum.NormalId.Top
 surface.Active=false
 surface.AlwaysOnTop=false
 surface.LightInfluence=0
 surface.MaxDistance=74
 surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 surface.CanvasSize=Vector2.new(deck.Size.Z,deck.Size.X)*scale
 -- The threshold ends 0.78 studs into the apron. The 11-stud spawn
 -- disc starts at 3.50. Fit the whole crest, including its stroke caps.
 local center=Vector2.new(deck.Size.Z-2.14,deck.Size.X*.5)*scale
 local function stroke(parent,x,y,u,v,width,color)
  y,v,width=y*.63,v*.63,width*.82
  local delta=Vector2.new(y-v,u-x)
  local at=center+Vector2.new(-y-v,x+u)*(scale*.5)
  local line=Instance.new("Frame")
  line.BorderSizePixel=0
  line.AnchorPoint=Vector2.new(.5,.5)
  line.Position=UDim2.fromOffset(at.X,at.Y)
  line.Size=UDim2.fromOffset((delta.Magnitude+.09)*scale,width*scale)
  line.Rotation=math.deg(math.atan2(delta.Y,delta.X))
  line.BackgroundColor3=color
  line.Parent=parent
  return line
 end
 local function group(name)
  local item=Instance.new("Frame")
  item.Name=name
  item.BackgroundTransparency=1
  item.Size=UDim2.fromScale(1,1)
  item.Visible=false
  item.Parent=surface
  return item
 end
 shield,crossed=group("Shield"),group("Crossed")
 for _,s in {-1,1} do
  stroke(shield,0,-1.73,s*1.5,-1.18,.32,aqua)
  stroke(shield,s*1.5,-1.18,s*1.21,.65,.32,aqua)
  stroke(shield,s*1.21,.65,0,1.74,.32,aqua)
  stroke(crossed,s*1.35,-1.48,-s*1.38,1.46,.35,gold)
  stroke(crossed,s*1.38,1.43,s*1.01,1.03,.32,ivory)
  stroke(crossed,s*.39,1.23,s*1.3,.4,.27,ivory)
  stroke(surface,s*3.4,0,s*5.4,0,.14,ash)
 end
 stroke(shield,0,-.98,0,.78,.32,ivory)
 -- The tall center beat fills only when the player becomes vulnerable.
 stroke(surface,2.12,-.41,2.12,.41,.26,gold)
 fill=stroke(surface,2.63,-.88,2.63,.88,.29,ash)
 fill.Name="WaveFill"
 stroke(surface,3.14,-.41,3.14,.41,.26,gold)
 for i,h in {.41,.88,.41} do
  local x=-1.61-i*.51
  stroke(surface,x,-h,x,h,.26,gold)
 end
 surface.Enabled=false
 surface.Parent=deck
 crest=surface
end
-- A distant cabinet can cover only a few pixels. Keep both driver rings,
-- caps, gold rails and the two lamp ladders. These prints use flat frames,
-- no strokes, gradients, animation, lights, extra parts or server messages.
-- Each cabinet can lease at most one camera-facing print. A static camera
-- does no traversal after the first pass.
local function compactFace(left,physical,wide)
 local surface=Instance.new("SurfaceGui")
 surface.Name="HallDistanceFace"
 surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 local aspect=wide and 1.6 or 4/3
 surface.CanvasSize=Vector2.new(math.round(aspect*120),120)
 surface.LightInfluence=0;surface.MaxDistance=760
 surface.Active=false;surface.AlwaysOnTop=false
 local shade=left and Color3.fromRGB(167,80,242) or Color3.fromRGB(23,195,236)
 local lamp=left and Color3.fromRGB(148,111,225) or Color3.fromRGB(66,168,211)
 local function band(x,y,w,h,color,name)
  local f=Instance.new("Frame")
  f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
  f.Size=UDim2.fromScale(w,h);f.Position=UDim2.fromScale(x,y)
  f.Active=false;f.Parent=surface
  return f
 end
 for _,side in {-1,1} do
  band(.49+side*.458,.11,.02,.82,gold,"Rail")
  for i=0,6 do
   band(.44+side*.31,.8-i*.094,.12,.052,i==6 and gold or i==5 and ash or lamp,"Lamp")
  end
 end
 if not physical then
  band(.015,.02,.97,.036,Color3.fromRGB(181,139,81),"Crown")
  for _,y in {.31,.69} do
   for i,tint in {shade,Color3.fromRGB(15,22,49),ash} do
    local height=if i==1 then .33 elseif i==2 then .20 else .10
    -- Four intersecting rectangles trace a regular octagon. Their edges
    -- meet at 22.5 degrees. Flat bands batch with the lamps and trim.
    local width=height/aspect
    local minor=height*(math.sqrt(2)-1)
    for k=0,3 do
     local name=if k~=0 then "Facet" elseif i==1 then "DriverRim" else "Cap"
     local disc=band(.5-width*.5,y-minor*.5,width,minor,tint,name)
     disc.Rotation=k*45
    end
   end
  end
 end
 return surface
end
local function releasePrint(slot)
 local print=slot.print
 if not print then return end
 slot.print=nil
 print.Parent=nil
 table.insert(slot.pool,print)
end
local previousView,nextView=nil,0
local function cabinetsAtDistance(now)
 local camera=workspace.CurrentCamera
 if not camera or now<nextView then return end
 nextView=now+.12
 local view=camera.CFrame
 local size=camera.ViewportSize
 if previousView and previousView.frame==view and previousView.size==size and previousView.fov==camera.FieldOfView and not layoutDirty then return end
 previousView={frame=view,size=size,fov=camera.FieldOfView}
 layoutDirty=false
 for body,slot in pairs(cabinets) do
  local offset=view.Position-body.Position
  local distance=offset.Magnitude
  local face=offset.Z>0 and Enum.NormalId.Back or Enum.NormalId.Front
  -- The small overlap prevents repeated switches when the camera bobs.
  local detailed=distance<=(slot.print and 88 or 96)
  local visible=not detailed and distance<750 and math.abs(offset.Z)>body.Size.Z*.5
  if visible then
   local point=camera:WorldToViewportPoint(body.Position)
   local pad=math.max(size.Y*.12,size.Y*14/math.max(1,point.Z))
   visible=point.Z>0 and point.X>=-pad and point.X<=size.X+pad and point.Y>=-pad and point.Y<=size.Y+pad
  end
  local compact=visible
  for panel in pairs(slot.faces) do
   -- Enable both directions at local combat distances. The renderer
   -- backface-culls the opposite panel during fast camera turns.
   if panel.Enabled~=detailed then panel.Enabled=detailed end
  end
  local physical=slot.physical==face
  if not compact or slot.face~=face then releasePrint(slot) end
  if compact and not slot.print then
   local wide=body.Name=="StageAmplifier"
   local key=(body.Position.X<0 and 1 or 2)+(physical and 2 or wide and 4 or 0)
   local pool=pools[key]
   local print=table.remove(pool) or compactFace(body.Position.X<0,physical,wide)
   slot.print,slot.face,slot.pool=print,face,pool
   print.Face=face;print.Parent=body
  end
 end
end
local function cabinetPanel(item)
 if not item:IsA("SurfaceGui") or item.Name=="HallDistanceFace" then return end
 local body=item.Parent
 if not body or (body.Name~="SpeakerCover" and body.Name~="StageAmplifier" and body.Name~="DuelBaffle") then return end
 local slot=cabinets[body] or {faces={}}
 cabinets[body]=slot;slot.faces[item]=true
 if body.Name=="SpeakerCover" and not item:GetAttribute("BayCode") then slot.physical=item.Face end
 layoutDirty=true
end
local function add(item)
 cabinetPanel(item)
 if item.Name=="TrainingPortalDeck" and not crest
  and (item.Parent==hall or item.Parent==hall:FindFirstChild("HallShell")) then
  emblem(item)
 elseif item.Name=="SpectrumBar" or item.Name=="MeterSegment" then
  local surface=item.Parent
  local owner=surface and surface.Parent
  if not owner or not item:IsA("Frame") or not surface:IsA("SurfaceGui") or not owner:IsA("BasePart") then return end
  local bank=banks[owner] or {strips={}}
  banks[owner]=bank
  bank.strips[item]={position=item.Position,size=item.Size,color=item.BackgroundColor3,
   phase=item.Position.X.Scale*19+item.Position.Y.Scale*8,segment=item.Name=="MeterSegment"}
 end
end
local function remove(item)
 local slot=cabinets[item]
 if slot then
  cabinets[item]=nil
  for face in pairs(slot.faces) do face.Enabled=true end
  local old=slot.print
  if old then old.Enabled=false;task.defer(function() old:Destroy() end) end
 elseif item.Parent and cabinets[item.Parent] then
  local current=cabinets[item.Parent]
  if current.faces[item] then current.faces[item]=nil;layoutDirty=true end
 end
 if crest and (item==crest.Parent or item==crest) then clearCrest(true) end
 if banks[item] then reset(banks[item]);banks[item]=nil end
 if item.Name=="SpectrumBar" or item.Name=="MeterSegment" then
  local owner=item.Parent and item.Parent.Parent
  local bank=banks[owner]
  if bank then
   bank.strips[item]=nil
   if not next(bank.strips) then banks[owner]=nil end
  end
 end
end
for _,item in ipairs(hall:GetDescendants()) do add(item) end
connect(hall.DescendantAdded,add)
connect(hall.DescendantRemoving,remove)

local function boundary(root)
 if not crest then return end
 local active=false
 if root then
  local position=root.Position
  active=config.InArena(position) and workspace:GetServerTimeNow()>=(player:GetAttribute("ProtectionEnds") or 0)
 end
 if root and (not crest.Enabled or crossed.Visible~=active) then
  shield.Visible=not active
  crossed.Visible=active
  fill.BackgroundColor3=active and gold or ash
 end
 if crest.Enabled~=(root~=nil) then crest.Enabled=root~=nil end
end
local function reduced()
 return player:GetAttribute("BossReducedEffects")~=false or gui.ReducedMotionEnabled
end
-- Locally brighten the existing outer groove. No replicated geometry,
-- always-on-top masks or extra transparent planes on the combat floor.
local warning=Color3.fromRGB(255,128,93)
local function showRing(root)
 local centre=root and player:GetAttribute("DuelCentre")
 if ring and (centre~=ring.centre or not ring.mark:IsDescendantOf(hall)) then restoreRing() end
 if not centre then return end
 if not ring then
  local shell=hall:FindFirstChild("HallShell") or hall
  local floor=shell:FindFirstChild("ArenaFloor")
  local printFace=floor and floor:FindFirstChild("VinylInlays")
  local rim=printFace and printFace:FindFirstChild(("DuelRing_%d_%d"):format(centre.X,centre.Z))
  local mark=rim and rim:FindFirstChildOfClass("UIStroke")
  if not mark then return end
  ring={centre=centre,mark=mark,color=mark.Color,thickness=mark.Thickness,transparency=mark.Transparency}
 end
 local delta=root.Position-centre
 local near=delta.X^2+delta.Z^2>(config.ResonanceLayout.OuterGroove-14)^2
 if ring.near~=near then
  ring.near=near
  ring.mark.Color=near and warning or gold
  ring.mark.Thickness=near and 3 or 2
  ring.mark.Transparency=.06
 end
end
local function viewer()
 local character=player.Character
 return character and character:FindFirstChild("HumanoidRootPart")
end
local awake=false
local function pulse(kind,origin,_,_color,_direction,length,width)
 if kind~="SustainedBeam" or reduced() or length<.05 then return end
 local root=viewer()
 if not root or (origin-root.Position).Magnitude>180 then return end
 local now=os.clock()
 for owner,bank in pairs(banks) do
  local position=owner.Position
  local distance=(position-origin).Magnitude
  if distance<144 and (position-root.Position).Magnitude<160 then
   local drive=math.clamp(width/7,.55,1)*(1-.55*distance/144)
   bank.peak=math.max(drive,bank.untilAt and bank.peak*.88 or 0)
   bank.untilAt=now+.6
   awake=true
  end
 end
end
local function update(now,root)
 local freeze=not root or reduced()
 awake=false
 for owner,bank in pairs(banks) do
  if not bank.untilAt then continue end
  if freeze or now>=bank.untilAt or (owner.Position-root.Position).Magnitude>=160 then
   reset(bank)
   continue
  end
  awake=true
  local strength=bank.peak*math.min(1,(bank.untilAt-now)/.5)
  for bar,base in pairs(bank.strips) do
   local beat=strength*(.64+.36*math.sin(now*8+base.phase))
   bar.BackgroundColor3=base.color:Lerp(base.segment and gold or ivory,beat*.78)
   if not base.segment then
    local height=base.size.Y.Scale
    local lift=(.91-height)*beat
    bar.Size=UDim2.fromScale(base.size.X.Scale,height+lift)
    bar.Position=UDim2.fromScale(base.position.X.Scale,base.position.Y.Scale-lift*.5)
   end
  end
 end
end
local nextFloor,nextMeters=0,0
connect(run.Heartbeat,function()
 local now=os.clock()
 if now<nextFloor then return end
 nextFloor=now+.05
 local root=viewer()
 boundary(root)
 showRing(root)
 cabinetsAtDistance(now)
 if awake and now>=nextMeters then
  nextMeters=now+.1
  update(now,root)
 end
end)
local remotes=storage:WaitForChild("ScreamRemotes")
if dead then return end
local effect=remotes:WaitForChild("Effect")
if not dead then connect(effect.OnClientEvent,pulse) end
