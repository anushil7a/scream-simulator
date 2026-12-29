-- Run the actual settings and readability code in an isolated Roblox tree.
-- This tests layout semantics, not text rasterization or physical inputs.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local env=table.clone(rb)
local access=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/InterfaceAccess.luau"),{environment=env})()
local function make(class,name,parent)
 local item=rb.Instance.new(class)
 item.Name=name;item.Parent=parent
 return item
end
local gui=make("ScreenGui","ScreamUI")
local stack=make("ScrollingFrame","Content",gui)
local function card(h)
 local item=make("Frame","Card",stack)
 item.Size=rb.UDim2.new(1,-8,0,h)
 return item
end
local callbacks={}
local function button(parent,name,text,size,pos,callback,color)
 local obj=make("TextButton",name,parent)
 obj.Size=size;obj.Position=pos;obj.BackgroundColor3=color;obj.Text=text
 callbacks[name]=callback
 return obj
end
local function label(parent,text,size,pos,font,color)
 local obj=make("TextLabel","Text",parent)
 obj.Text=text;obj.TextColor3=color;obj.TextSize=font;obj.Size=size;obj.Position=pos
 return obj
end
local pref=setmetatable({gui=gui,text="Auto",system=1,background="Auto",contrast=false,
 input={PreferredInput=rb.Enum.PreferredInput.Touch},styles={}},access)
for _,page in {"Audio","Controls","Access","HUD"} do
 stack:ClearAllChildren()
 pref.page=page
 local target
 for _,name in {"AudioSettings","InputCheck","BossParty","DisplaySettings","AccessSettings","RetryInput"} do
  card(56).Name=name
 end
 local selected
 pref:Mode(card,button,label,{holdSelected=true},function(hold)selected=hold end)
 callbacks.HoldPvEPreference()
 assert(selected==nil)
 callbacks.MicPreference()
 assert(selected==false)
 pref:Pages(stack,card,button,function(nextPage)target=nextPage end)
 local top=stack.SettingsPages
 assert(top.Visible and top.LayoutOrder<stack.InputMode.LayoutOrder)
 for _,tab in {"Audio","Controls","Access","HUD"} do
  local key="Show"..tab
  local control=top[key]
  assert(control.Size.Y.Offset>=44)
  assert((control:FindFirstChild("CurrentPage")~=nil)==(page==tab))
  callbacks[key]()
  assert(target==tab)
 end
 assert(stack.AudioSettings.Visible==(page=="Audio"))
 assert(stack.DisplaySettings.Visible==(page=="HUD"))
 assert(stack.AccessSettings.Visible==(page=="Access"))
 assert(stack.InputMode.Visible==(page=="Controls") and stack.InputCheck.Visible==stack.InputMode.Visible)
end
local plate=card(100)
local function frame(parent,name,size,pos)
 local f=make("Frame",name,parent)
 f.Position=pos;f.Size=size
 return f
end
pref:Example(card,label,frame,320)
assert(access.Page(stack.ReadingExample.Name)=="Access" and #stack.ReadingExample.Signal:GetChildren()==15)
plate.BackgroundTransparency=.16
plate.BackgroundColor3=rb.Color3.fromRGB(25,41,66)
local caption=label(plate,"Controller",rb.UDim2.fromOffset(180,45),rb.UDim2.new(),15,rb.Color3.fromRGB(184,190,197))
caption.BackgroundTransparency=1
caption.TextScaled=false;caption.TextWrapped=false
local original=caption.TextColor3
local neutral=plate.BackgroundColor3
local function refresh()
 pref:Apply(plate);pref:Apply(caption)
end
pref.system=.5;refresh()
assert(math.abs(plate.BackgroundTransparency-.08)<.001)
pref.contrast=true;pref.text="Largest";refresh()
assert(plate.BackgroundTransparency==0 and caption.BackgroundTransparency==1)
assert(caption.TextScaled and caption.ReadingSize.MaxTextSize==19 and caption.TextColor3~=original)
pref.text="Large";refresh()
assert(caption.ReadingSize.MaxTextSize==17 and #caption:GetChildren()==1)
pref.contrast=false;pref.text="Auto";pref.system=1;refresh()
assert(not caption.TextScaled and not caption.TextWrapped and caption.TextSize==15)
assert(not caption:FindFirstChild("ReadingSize") and caption.TextColor3==original and plate.BackgroundColor3==neutral)
pref.input.PreferredInput=rb.Enum.PreferredInput.Gamepad;refresh()
assert(caption.TextScaled and caption.ReadingSize.MaxTextSize>=17)
pref:PadKeys(card,label)
assert(#stack.GamepadKeys:GetChildren()==8)
for _,entry in {"Auto","Soft","Solid"} do
 assert(access.Transparency(entry,1,.3)==1)
end
assert(access.Next("Above",{"Auto","Beside","Above"})=="Auto")
print("PASS settings panel visibility, mode and section callbacks, controller fallback, size cycle and contrast restoration")
