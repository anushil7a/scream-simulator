-- Visit-local shortcuts. The existing Gear and EchoBoard server handlers
-- validate every action. Never send buy or use untrusted item labels as IDs.
local Slots={}
Slots.__index=Slots
local names={
 EchoBoard="BOARD",Megaphone="MEGA",MicroSpeaker="MICRO",MosaicMic="MIC",
 StreetBoombox="BOX",SonicCannon="SONIC",CelestialOrgan="ORGAN",
}
local board="EchoBoard"
local widths={88,66}
local phoneWidths={88,66,50}
local function available(self,id)
 if id==board then return not self.hall and self.data.echoBoardPass==true end
 local item=self.gear.Get(id)
 return item~=nil and self.gear.Owned(self.data,id) and (self.data.level or 1)>=item.level
end

function Slots:Sync(data)
 self.data=data
 local equipped=self.gear.Selected(data)
 self.equipped=equipped and equipped.id
 -- Accept either replication order. A late pass refresh puts the board
 -- first until the player has chosen their own ordering.
 local mask=available(self,board) and 1 or 0
 for i,item in ipairs(self.gear.Items) do
  if available(self,item.id) then mask+=2^i end
 end
 if self.mask==mask then return end
 self.mask=mask
 local choices=self.choices
 table.clear(choices)
 if available(self,board) then table.insert(choices,board) end
 for _,item in ipairs(self.gear.Items) do
  if available(self,item.id) then table.insert(choices,item.id) end
 end
 for i=1,3 do
  local id=self.ids[i]
  if not self.custom or not available(self,id) then self.ids[i]=nil end
 end
 local function add(id)
  if not id then return end
  local empty
  for i=1,3 do
   if self.ids[i]==id then return end
   if not self.ids[i] and not empty then empty=i end
  end
  if empty then self.ids[empty]=id end
 end
 if available(self,board) then add(board) end
 add(self.equipped)
 for i=#choices,1,-1 do add(choices[i]) end
 self.nextLayout=0
end

function Slots:Cycle(index)
 if #self.choices==0 then return end
 local id=self.ids[index]
 local n=id and table.find(self.choices,id) or 0
 local nextId=self.choices[n%#self.choices+1]
 for i=1,3 do
  if self.ids[i]==nextId then self.ids[i]=id end
 end
 self.ids[index]=nextId
 self.custom=true
 self.nextLayout=0
end

function Slots:Use(index,fromGear)
 local id=self.ids[index]
 if not id or not available(self,id) or not self.allowed(fromGear) then return false end
 if id==board then
  self.action:FireServer("EchoBoard")
 else
  self.action:FireServer("Gear",{id=id,intent=self.equipped==id and "unequip" or "equip"})
 end
 return true
end

local function clear(w,h,x,y,width,boxes)
 if x<6 or y<4 or x+width>w-6 or y+48>h-4 then return false end
 for _,r in boxes do
  if x<r.x+r.w+4 and x+width+4>r.x and y<r.y+r.h+4 and y+52>r.y then return false end
 end
 return true
end

-- Reserve stock mobile controls independently of custom buttons. Prefer one
-- stable bottom row, then a side rail. The Gear menu remains usable even
-- when a short phone has no free 48px lane.
function Slots.Layout(w,h,touch,boxes,count)
 if count==0 then return end
 local mid=math.floor(w*.5)
 for visible=count,1,-1 do
  for _,cell in ipairs(touch and phoneWidths or widths) do
   local width=visible*(cell+6)-6
   local center=mid-math.floor(width*.5)
   for _,x in {center,center-162,center+162} do
    if clear(w,h,x,h-62,width,boxes) then return x,h-62,cell,visible end
   end
   if clear(w,h,center,h-120,width,boxes) then return center,h-120,cell,visible end
   -- Use remaining lower edges on short screens. Do not cover the player
   -- at center or the lower-left movement pad.
   local edge=touch and math.ceil(.4*w)+8 or 12
   for _,x in {edge,w-width-12,12,center} do
    for _,y in {h-62,h-120,h-182,h-244,8,66,124,182,240} do
     if clear(w,h,x,y,width,boxes) then return x,y,cell,visible end
    end
   end
  end
 end
end

local function paint(self,i,cell)
 local id=self.ids[i]
 local control=self.buttons[i]
 local on=id==board and self.player:GetAttribute("EchoBoardRiding")==true or self.equipped==id
 local caption=id==board and (on and "STOW" or "RIDE") or on and "ON" or self.gear.PowerLabel(self.gear.Get(id))
 local marker=cell==50 and "" or tostring(i).."  "
 local title=marker..(names[id] or "GEAR")
 if control.title.Text~=title then control.title.Text=title end
 if control.caption.Text~=caption then control.caption.Text=caption end
 local bg=on and self.active or self.base
 if control.button.BackgroundColor3~=bg then control.button.BackgroundColor3=bg end
 local width=UDim2.fromOffset(cell,48)
 if control.button.Size~=width then control.button.Size=width end
end

function Slots:Hide()
 local focus=self.service.SelectedObject
 for _,entry in self.buttons do
  if focus==entry.button then self.service.SelectedObject=nil end
  if entry.button.Visible then entry.button.Visible=false end
 end
 self.nextLayout=0
end

function Slots:Step(show,touch,gamepad,now,nativeRegions)
 if not show or #self.choices==0 then
  if self.shown then self:Hide();self.shown=false end
  return
 end
 local view=self.gui.AbsoluteSize
 local w,h=view.X,view.Y
 self.shown=true
 if self.nextLayout>now and self.view==view and self.touch==touch and self.gamepad==gamepad and self.nativeRegions==nativeRegions then return end
 self.nativeRegions=nativeRegions
 self.view=view;self.touch=touch;self.gamepad=gamepad;self.nextLayout=now+.12
 local origin=self.gui.AbsolutePosition
 local boxes=self.boxes
 table.clear(boxes)
 for _,object in self.gui:GetChildren() do
  if object:IsA("GuiObject") and object.Visible and not self.own[object] then
   local pos=object.AbsolutePosition-origin
   local size=object.AbsoluteSize
   if size.X>0 and size.Y>0 and (size.X<w or size.Y<h) then
    table.insert(boxes,{x=pos.X,y=pos.Y,w=size.X,h=size.Y})
   end
  end
 end
 local cross=self.aim.AbsolutePosition+self.aim.AbsoluteSize*.5-origin
 table.insert(boxes,{x=cross.X-34,y=cross.Y-28,w=68,h=56})
 if touch then
  if nativeRegions then
   for _,r in nativeRegions do
    table.insert(boxes,{x=r.x-4,y=r.y-4,w=r.w+8,h=r.h+8})
   end
  end
  table.insert(boxes,{x=0,y=h-math.min(180,h*.45),w=w*.4,h=180})
  table.insert(boxes,{x=w-128,y=h-174,w=128,h=174})
 end
 local order=self.order
 table.clear(order)
 for i=1,3 do
  if self.ids[i] then
   if self.ids[i]==board then table.insert(order,1,i) else table.insert(order,i) end
  end
 end
 local x,y,cell,n=Slots.Layout(w,h,touch,boxes,#order)
 -- Keep slot numbers in order on the full bar. If space runs out, the
 -- board stays accessible even when the player moved it to their last slot.
 if n==#order then table.sort(order) end
 local prior
 self.first=nil
 for j,i in order do
  if j>(n or 0) then break end
  local b=self.buttons[i].button
  b.Position=UDim2.fromOffset(x+(j-1)*(cell+6),y)
  paint(self,i,cell)
  b.Visible=true
  b.NextSelectionLeft=prior or b
  b.NextSelectionRight=b
  if prior then prior.NextSelectionRight=b else self.first=b end
  prior=b
 end
 for i,entry in self.buttons do
  if not self.ids[i] or (table.find(order,i) or 4)>(n or 0) then
   if self.service.SelectedObject==entry.button then self.service.SelectedObject=nil end
   entry.button.Visible=false
  end
 end
end

function Slots:Input(key)
 if #self.choices==0 then return false end
 if key==Enum.KeyCode.DPadLeft and not self.service.SelectedObject and self.first and self.first.Visible and self.allowed(false) then
  self.service.SelectedObject=self.first
  return true
 end
 local index=key==Enum.KeyCode.One and 1 or key==Enum.KeyCode.Two and 2 or key==Enum.KeyCode.Three and 3
 if index then return self:Use(index,false) end
 return false
end

function Slots:Draw(card,button,label)
 if #self.choices==0 then return end
 local panel=card(216)
 panel.Name="Inventory"
 label(panel,"QUICK SLOTS",UDim2.new(1,-24,0,18),UDim2.fromOffset(12,6),14,self.gold).Font=Enum.Font.GothamBold
 label(panel,"Tap a name to cycle items for this visit. Use 1–3 or select with D-pad left.",UDim2.new(1,-24,0,42),UDim2.fromOffset(12,24),12)
 local rows={}
 local function refresh()
  for i,row in ipairs(rows) do
   local id=self.ids[i]
   local item=self.gear.Get(id)
   local title=id==board and "Echo Board" or item and item.name or "Assign"
   row.pick.Text=tostring(i).."   "..title
   row.use.Text=id==board and "RIDE / OFF" or id and self.equipped==id and "UNEQUIP" or "EQUIP"
   row.use.Visible=id~=nil
  end
 end
 for i=1,3 do
  local y=66+(i-1)*49
  local pick=button(panel,"PickSlot"..i,"",UDim2.new(1,-104,0,44),UDim2.fromOffset(10,y),function()
   self:Cycle(i)
   refresh()
  end,self.base)
  local use=button(panel,"UseSlot"..i,"",UDim2.fromOffset(78,44),UDim2.new(1,-88,0,y),function()
   self:Use(i,true)
  end,self.active)
  pick.TextWrapped=true;pick.TextSize=12;use.TextSize=11
  rows[i]={pick=pick,use=use}
 end
 refresh()
end

function Slots.new(gui,aim,player,gear,hall,service,action,allowed,button,label,surface,gold)
 local self=setmetatable({gui=gui,aim=aim,service=service,player=player,action=action,gear=gear,hall=hall,
  data={},allowed=allowed,buttons={},own={},ids={},choices={},boxes={},order={},nextLayout=0,gold=gold,
  base=Color3.fromRGB(14,31,58),active=Color3.fromRGB(11,91,91)},Slots)
 for i=1,3 do
  local b=button(gui,"QuickSlot"..i,"",UDim2.fromOffset(88,48),UDim2.new(),function()
   if self:Use(i,false) and service.SelectedObject==self.buttons[i].button then service.SelectedObject=nil end
  end,self.base)
  b.Visible=false
  surface(b,Color3.fromRGB(110,207,244))
  local title=label(b,"",UDim2.new(1,-2,0,20),UDim2.fromOffset(1,4),11,gold)
  local caption=label(b,"",UDim2.new(1,-2,0,20),UDim2.fromOffset(1,23),12)
  title.Font=Enum.Font.GothamBold;title.TextXAlignment=Enum.TextXAlignment.Center
  caption.Font=Enum.Font.GothamBold;caption.TextXAlignment=Enum.TextXAlignment.Center
  title.TextWrapped=false;caption.TextWrapped=false
  self.buttons[i]={button=b,title=title,caption=caption}
  self.own[b]=true
 end
 return self
end

function Slots:Destroy()
 self:Hide()
 for _,entry in self.buttons do entry.button:Destroy() end
end
return Slots
