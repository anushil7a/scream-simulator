-- Actual FestivalButtons, synthetic UI events and immediate tween targets.
-- No claim about native text fit, input delivery, render timing or hardware.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/FestivalButtons.luau")
local U,V,state=rb.UDim2,rb.Vector2,rb.Enum.GuiState
local nodes,pending,tweens,focus={},{},{},{}
local reduced=false
local feedback={
 reduced=function()return reduced end,
 focus=function(kind)table.insert(focus,kind)end,
}
local function signal()
 local methods={}
 function methods:Connect(fn)table.insert(self,fn)end
 function methods:Fire(...)for _,fn in ipairs(self)do fn(...)end end
 return setmetatable({},{__index=methods})
end
local function instance(kind)
 local b={ClassName=kind,Name=kind,GuiState=state.Idle,Text="",Visible=true,
  BackgroundTransparency=0,Interactable=true,Active=true,Selectable=true,Rotation=0,
  SelectionGained=signal(),SelectionLost=signal(),Activated=signal(),events={}}
 table.insert(nodes,b)
 function b:FindFirstChild(name)
  for _,child in nodes do if child.Parent==self and child.Name==name then return child end end
 end
 function b:FindFirstChildOfClass(class)
  for _,child in nodes do if child.Parent==self and child.ClassName==class then return child end end
 end
 function b:FindFirstAncestor(name)
  local p=self.Parent
  while p do if p.Name==name then return p end;p=p.Parent end
 end
 function b:GetPropertyChangedSignal(k)
  self.events[k]=self.events[k] or signal()
  return self.events[k]
 end
 function b:set(k,v)
  if self[k]==v then return end
  self[k]=v
  if self.events[k] then self.events[k]:Fire() end
 end
 function b:Destroy()
  for _,child in nodes do if child.Parent==self then child:Destroy() end end
  for _,event in self.events do table.clear(event) end
  table.clear(self.SelectionGained);table.clear(self.SelectionLost);table.clear(self.Activated)
  self.Parent=nil
 end
 return b
end
local tween={}
function tween:Create(target,info,goal)
 assert(target.ClassName=="UIStroke" or target.ClassName=="UIScale" and target.Parent.Name=="Illustration","Tween moves or resizes a hit target")
 local t={time=info.Time}
 function t:Play()self.played=true;for k,v in goal do target[k]=v end end
 function t:Cancel()self.cancelled=true end
 table.insert(tweens,t)
 return t
end
local env=table.clone(rb)
env.Instance={new=instance}
env.TweenInfo={new=function(t)return {Time=t} end}
env.game={GetService=function(_,name)assert(name=="TweenService");return tween end}
env.task={defer=function(fn,...)
 local args={...}
 table.insert(pending,function()fn(table.unpack(args))end)
end}
local Buttons=luau.load(source,{environment=env})()
local function flush()
 for _,fn in pending do fn() end
 table.clear(pending)
end
local menu=instance("Frame");menu.Name="Menu"
local backstage=instance("Frame");backstage.Name="Backstage";backstage.Parent=menu
local size,position=U.fromOffset(144,44),U.fromOffset(23,9)
local function create(name,text,parent)
 local b=instance("TextButton")
 b.Parent=parent or menu;b.Name=name;b.Text=text or ""
 b.Size=size;b.Position=position;b.AbsoluteSize=V.new(144,44)
 Buttons.Style(b,feedback)
 return b
end
local function edge(b)return assert(b:FindFirstChildOfClass("UIStroke")) end
local function face(b)
 local f=assert(b:FindFirstChild("KeyFace"))
 return f:FindFirstChild("Caption"),f:FindFirstChild("Binding"),f:FindFirstChild("ActionGlyph")
end
local stale=create("Dodge","DODGE")
local allocated=#nodes
stale:Destroy();flush()
assert(#nodes==allocated and next(stale.events)==nil,"Deferred styling revived a destroyed button")
local dodge=create("Dodge","DODGE [Q]")
local sprint=create("Sprint","SPRINT 10.0s [SHIFT]")
local casts=create("Cast","BEAMS OFF")
local original=instance("UIStroke");original.Parent=casts;original.Color=rb.Color3.fromRGB(120,213,157)
local originalColor=original.Color
local fold=create("HudSize");fold.BackgroundTransparency=1
local handle=instance("Frame");handle.Name="FoldHandle";handle.Parent=fold
local passes=create("PassesToggle","PASSES")
local old=instance("Frame");old.Parent=passes;old.Name="StoreSignal"
local tab=create("Shop","STORE")
local card=create("OpenStyle","",backstage)
local illustration=instance("Frame")
illustration.Name="Illustration";illustration.Parent=card
local clicks=0
dodge.Activated:Connect(function()clicks+=1 end)
flush()
assert(not fold:FindFirstChildOfClass("UIStroke") and edge(handle),"Fold decoration covers the whole HUD")
assert(not old.Visible,"Old store ornament obscures the new caption")
local caption,key,icon=face(dodge)
assert(caption.Text=="DODGE" and key.Visible and key.Text=="Q" and icon.Visible)
local line,shift,bolt=face(sprint)
assert(shift.Text=="SHIFT" and line.Text=="SPRINT 10.0s" and bolt.Visible)
assert(line.Position.X.Offset+line.Size.X.Offset<=144+shift.Position.X.Offset,"Caption overlaps shift key")
for _,child in nodes do
 if child:FindFirstAncestor("KeyFace") or child.Name=="KeyFace" then
  if child.ClassName=="TextLabel" or child.ClassName=="Frame" then
   assert(not (child.Interactable or child.Active or child.Selectable),"Interactive artwork")
  end
 end
end
local outline=edge(dodge)
local idle=outline.Thickness
dodge:set("GuiState",state.Hover)
local hover=tweens[#tweens]
assert(hover.played and outline.Thickness>idle and outline.Transparency==0)
dodge.SelectionGained:Fire();dodge:set("GuiState",state.Press)
local press=tweens[#tweens]
assert(hover.cancelled and press.played and press.time<hover.time and icon.Rotation~=0)
assert(outline.Thickness>2 and #focus==0,"Gameplay controls fired navigation audio")
dodge:set("GuiState",state.Idle)
assert(press.cancelled and icon.Rotation==0 and outline.Thickness>idle,"Release lost selection")
dodge.SelectionLost:Fire()
assert(outline.Thickness==idle)
for _,keyName in {"Visible","Active","Interactable"} do
 dodge:set("GuiState",state.Press)
 local count=#tweens
 dodge:set(keyName,false)
 assert(tweens[count].cancelled and #tweens==count and icon.Rotation==0,"Inactive press survived "..keyName)
 assert(outline.Transparency>.9 and outline.Thickness==idle)
 dodge:set("GuiState",state.Idle);dodge:set(keyName,true)
 assert(outline.Transparency<.9 and outline.Thickness==idle)
end
dodge.Activated:Fire()
assert(clicks==1 and #dodge.Activated==1 and dodge.Size==size and dodge.Position==position and dodge.Text=="DODGE [Q]")
assert(dodge.Active and dodge.Selectable and dodge.Interactable and dodge.TextTransparency==1)
casts:set("GuiState",state.Press)
assert(edge(casts)==original and original.Color==originalColor and casts.Text=="BEAMS OFF","Cast indicator overwritten")
for _,status in {"DODGE\nLAND FIRST","DODGE\nSHIELD","DODGE\n3.0s"} do
 dodge:set("Text",status)
 assert(caption.Text==status and not key.Visible and not icon.Visible,"Status crowded by decoration")
end
dodge:set("AbsoluteSize",V.new(76,38));dodge:set("Text","DODGE [LB/L1]")
assert(not key.Visible and caption.Text==dodge.Text,"Narrow label lost its binding")
dodge:set("AbsoluteSize",V.new(144,44))
assert(key.Visible and key.Text=="LB/L1" and caption.Text=="DODGE")
sprint:set("Text","DISMOUNT [L3]")
assert(not bolt.Visible and line.Text=="DISMOUNT" and shift.Visible and shift.Text=="L3")
sprint:set("Text","REST\n3.1s")
assert(not bolt.Visible and not shift.Visible and line.Text==sprint.Text)
sprint:set("AbsoluteSize",V.new(44,44));sprint:set("Text","DISMOUNT")
assert(line.Text=="GET\nOFF" and sprint.Text=="DISMOUNT" and not bolt.Visible)
dodge:set("AbsoluteSize",V.new(44,44));dodge:set("Text","DODGE ×2")
assert(caption.Text=="DODGE\n×2" and not icon.Visible)
local scale=assert(illustration:FindFirstChildOfClass("UIScale"))
card:set("GuiState",state.Hover);assert(scale.Scale>1 and card.Size==size)
card:set("GuiState",state.Press);assert(scale.Scale<1 and card.Size==size)
card:set("GuiState",state.Idle);assert(scale.Scale==1 and #focus==1)
table.clear(focus)
reduced=true
local count=#tweens
dodge:set("GuiState",state.Press)
assert(#tweens==count and icon.Rotation==0 and outline.Thickness>idle and outline.Transparency==0)
dodge:set("GuiState",state.Idle)
assert(#tweens==count and outline.Thickness==idle)
tab:set("GuiState",state.Hover);tab.SelectionGained:Fire();tab:set("GuiState",state.Idle)
assert(#focus==1 and focus[1]=="Shop" and edge(tab).Transparency==0,"Duplicate or missing navigation reaction")
tab.SelectionLost:Fire()
menu.Visible=false;card.SelectionGained:Fire();card.SelectionLost:Fire()
menu.Visible=true;backstage.Visible=false;card.SelectionGained:Fire();card.SelectionLost:Fire()
assert(#focus==1,"Hidden menu played focus feedback")
backstage.Visible=true;card.SelectionGained:Fire()
assert(#focus==2 and focus[2]=="OpenStyle" and #tweens==count)
assert(scale.Scale==1,"Reduced motion scaled a menu tile")
menu:Destroy()
card.SelectionLost:Fire();card.SelectionGained:Fire();dodge.Activated:Fire();flush()
assert(#focus==2 and clicks==1 and #tweens==count,"Callbacks survived synthetic GUI teardown")
print("PASS FestivalButtons press, focus, interruption, labels, hit areas, reduced motion and lifecycle (synthetic signals)")
