-- Only server-confirmed hits. Project the last contact rather than tracking opponents through cover.
local DamageNumbers={}
local LIFE=1.55
local MAX_TARGETS=8
local STREAK=6.5 -- Bridge normal Beam cooldowns and boss attack intervals.
local function makeSlot(gui,personal)
 local label=Instance.new("TextLabel")
 label.Name=personal and "DamageTaken" or "DamageDealt"
 label.AnchorPoint=Vector2.new(.5,.5)
 label.Size=UDim2.fromOffset(86,34)
 label.BackgroundTransparency=1
 label.TextColor3=personal and Color3.fromRGB(255,109,103) or Color3.fromRGB(255,220,113)
 label.Font=Enum.Font.GothamBlack
 label.Visible=false;label.Interactable=false
 local outline=Instance.new("UIStroke")
 outline.Color=Color3.fromRGB(30,15,22);outline.Thickness=2;outline.Parent=label
 label.Parent=gui
 return {label=label,outline=outline,personal=personal}
end
local function makeEdges(gui)
 local edges={}
 for i,angle in ipairs({0,180,90,-90}) do
  local f=Instance.new("Frame")
  f.Name="DamageEdge";f.BackgroundColor3=Color3.fromRGB(247,32,48)
  f.Visible=false;f.Interactable=false;f.BorderSizePixel=0
  f.Size=i<=2 and UDim2.fromScale(.064,1) or UDim2.fromScale(1,.085)
  f.Position=UDim2.fromScale(i==2 and .936 or 0,i==4 and .915 or 0)
  local gradient=Instance.new("UIGradient")
  gradient.Rotation=angle
  gradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.28,.58),NumberSequenceKeypoint.new(1,1)})
  gradient.Parent=f;f.Parent=gui
  edges[i]=f
 end
 return edges
end
function DamageNumbers.new(gui)
 local numbers={}
 -- Camera viewport coordinates exclude device cutouts. The parent spans the full display.
 local layer=Instance.new("Frame")
 layer.Name="CombatNumbers";layer.BackgroundTransparency=1;layer.Interactable=false;layer.Parent=gui
 local slots={makeSlot(layer,true)}
 local edges=makeEdges(gui)
 local expires=0
 function numbers:Clear()
  for _,slot in ipairs(slots) do slot.target=nil;slot.label.Visible=false end
  for _,f in ipairs(edges) do f.Visible=false end
  expires=0
 end
 function numbers:Add(target,amount,position,character,now)
  if not target or not character or not (type(amount)=="number" and amount>0 and amount<math.huge)
   or typeof(position)~="Vector3" then return end
  local slot=slots[1]
  if target~=character then
   local oldest
   slot=nil
   for i=2,#slots do
    local other=slots[i]
    if other.target==target then slot=other;break end
    if not oldest or other.at<oldest.at then oldest=other end
   end
   if not slot then
    if #slots>MAX_TARGETS or oldest and (not oldest.target or now-oldest.at>=STREAK) then
     slot=oldest
    else
     slot=makeSlot(layer,false);table.insert(slots,slot)
    end
   end
  end
  if slot.target~=target or now-slot.at>=STREAK then slot.total=0 end
  slot.total+=amount
  slot.at=now;slot.position=position;slot.target=target
  local rounded=math.floor(slot.total+.5)
  slot.label.Text=(slot.personal and "-" or "")..(rounded==0 and "<1" or tostring(rounded))
  layer.Visible=true;expires=now+STREAK
 end
 function numbers:Step(now,camera,root,visible,reduced)
  if expires==0 then return end
  if not visible or not root or not camera then self:Clear();return end
  if now>=expires then self:Clear();return end
  if not layer.Visible then return end
  local view=camera.ViewportSize
  if layer.Size.X.Offset~=view.X or layer.Size.Y.Offset~=view.Y or layer.Position.X.Offset~=-gui.AbsolutePosition.X then
   layer.Size=UDim2.fromOffset(view.X,view.Y)
   layer.Position=UDim2.fromOffset(-gui.AbsolutePosition.X,0)
  end
  local small=view.Y<500
  local hit=slots[1]
  local age=hit.target and now-hit.at or math.huge
  local opacity=not reduced and .62*math.clamp((.82-age)/.5,0,1) or 0
  for _,f in ipairs(edges) do
   if opacity>0 then f.BackgroundTransparency=1-opacity end
   f.Visible=opacity>0
  end
  for i,slot in ipairs(slots) do
   if not slot.target then continue end
   local t=now-slot.at
   local label=slot.label
   if t>=LIFE then
    label.Visible=false
    if t>=STREAK then slot.target=nil end
    continue
   end
   local v,shown=camera:WorldToViewportPoint(slot.personal and root.Position or slot.position)
   label.Visible=shown
   if not shown then continue end
   local drift=reduced and 0 or math.min(1,t/.48)
   local side=slot.personal and not small and -1 or 1
   local offset=small and 49 or 76
   if v.X+side*offset<40 or v.X+side*offset>view.X-40 then side=-side end
   local x=math.clamp(v.X+side*offset,40,math.max(40,view.X-40))
   local y=slot.personal and v.Y+9-drift*6 or v.Y-(small and 12 or 24)-drift*12
   -- Stagger simultaneous targets whose projected numbers would cover each other.
   local line=small and 23 or 30
   y=math.clamp(y,20,math.max(20,view.Y-20))
   for j=1,i-1 do
    local prior=slots[j].label
    if prior.Visible and math.abs(x-prior.Position.X.Offset)<64 and math.abs(y-prior.Position.Y.Offset)<line then
     y=prior.Position.Y.Offset+(v.Y>view.Y*.6 and -line or line)
    end
   end
   if y<16 or y>view.Y-16 then label.Visible=false;continue end
   label.Position=UDim2.fromOffset(math.round(x),math.round(y))
   label.TextSize=small and 21 or 27
   local fade=math.clamp((t-1.18)/.37,0,1)
   label.TextTransparency=fade;slot.outline.Transparency=fade
  end
  if now>=expires-STREAK+LIFE then layer.Visible=false end
 end
 return numbers
end
return DamageNumbers
