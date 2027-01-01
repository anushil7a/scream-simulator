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
 assert(selected==nil,"Current mode triggered a switch")
 callbacks.MicPreference()
 assert(selected==false,"Mic choice did not switch away from Hold")
 pref:Pages(stack,card,button,function(nextPage)target=nextPage end)
 local top=stack.SettingsPages
 assert(top.Visible and top.LayoutOrder<stack.InputMode.LayoutOrder,"Settings tabs no longer lead the page")
 for _,tab in {"Audio","Controls","Access","HUD"} do
  local key="Show"..tab
  local control=top[key]
  assert(control.Size.Y.Offset>=44,"Settings tab touch target shrank")
  assert((control:FindFirstChild("CurrentPage")~=nil)==(page==tab),"Current-page marker is wrong")
  callbacks[key]()
  assert(target==tab,"Settings tab requested the wrong page")
 end
 assert(stack.AudioSettings.Visible==(page=="Audio"),"Audio card is on the wrong page")
 assert(stack.DisplaySettings.Visible==(page=="HUD"),"Display card is on the wrong page")
 assert(stack.AccessSettings.Visible==(page=="Access"),"Accessibility card is on the wrong page")
 assert(stack.InputMode.Visible==(page=="Controls") and stack.InputCheck.Visible==stack.InputMode.Visible,"Input cards are separated")
end
local plate=card(100)
local function frame(parent,name,size,pos)
 local f=make("Frame",name,parent)
 f.Position=pos;f.Size=size
 return f
end
pref:Example(card,label,frame,320)
assert(access.Page(stack.ReadingExample.Name)=="Access" and #stack.ReadingExample.Signal:GetChildren()==15,"Access preview lost its sample")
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
assert(math.abs(plate.BackgroundTransparency-.08)<.001,"Automatic mode ignored system transparency")
pref.contrast=true;pref.text="Largest";refresh()
assert(plate.BackgroundTransparency==0 and caption.BackgroundTransparency==1,"High Contrast did not isolate the background")
assert(caption.TextScaled and caption.ReadingSize.MaxTextSize==19 and caption.TextColor3~=original,"Largest text or contrast was ignored")
pref.text="Large";refresh()
assert(caption.ReadingSize.MaxTextSize==17 and #caption:GetChildren()==1,"Changing text size did not reuse the constraint")
pref.contrast=false;pref.text="Auto";pref.system=1;refresh()
assert(not caption.TextScaled and not caption.TextWrapped and caption.TextSize==15,"Auto did not restore the original text layout")
assert(not caption:FindFirstChild("ReadingSize") and caption.TextColor3==original and plate.BackgroundColor3==neutral,"Auto did not restore original colors and sizing")
pref.input.PreferredInput=rb.Enum.PreferredInput.Gamepad;refresh()
assert(caption.TextScaled and caption.ReadingSize.MaxTextSize>=17,"Gamepad input lost the minimum reading size")
pref:PadKeys(card,label)
assert(#stack.GamepadKeys:GetChildren()==8,"Gamepad fallback bindings are incomplete")
for _,entry in {"Auto","Soft","Solid"} do
 assert(access.Transparency(entry,1,.3)==1,"Preference changed a transparent surface")
end

local function surface(class,name,parent,alpha)
 local item=make(class,name,parent)
 item.BackgroundTransparency=alpha
 item.BackgroundColor3=neutral
 return item
end
local playerGui=make("Folder","PlayerGui")
local party=make("ScreenGui","BossParty",playerGui)
local aim=make("ScreenGui","ScreamAim",playerGui)
local aimFeedback=surface("TextLabel","ConfirmedDamage",aim,.08)
local crosshair=surface("TextLabel","Crosshair",aim,1)
local unrelated=make("ScreenGui","OtherUI",playerGui)
local foreignPanel=surface("Frame","Panel",unrelated,.08)
pref.player={PlayerGui=playerGui}
pref.service={PreferredTransparency=.5}
pref.input.PreferredInput=rb.Enum.PreferredInput.Touch

local notice=surface("Frame","NoticeViewport",gui,.08)
local scroll=surface("ScrollingFrame","FullNotice",notice,1)
scroll.Active=true
local lobby=surface("Frame","ArcadeLobby",gui,1)
local mode=surface("TextButton","ArcadePrecision",lobby,.08)
local records=surface("Frame","RecordsDamage",stack,0)
records:SetAttribute("AccessBackplate",true)
local roster=surface("ScrollingFrame","Roster",party,0)
local arcade=surface("Frame","ArcadeBoard",gui,0)
local targetReadout=surface("TextLabel","TargetReadout",gui,1)
local plates={notice,mode,records,aimFeedback,roster,
 surface("Frame","Player42",roster,.08),
 surface("TextLabel","NoticeScrollHint",scroll,.08),
 surface("Frame","DailyBoard",stack,0),
 arcade,
 surface("TextLabel","BoostPill",gui,.08),
 surface("TextLabel","QuestTracker",gui,.08),
 surface("TextLabel","SaveNotice",gui,.08)}
for _,name in {"RecallVerdict","Verdict1","Verdict2","Verdict3","Verdict4"} do
 table.insert(plates,surface("TextLabel",name,arcade,.06))
end
local transparentPlate=surface("Frame","Panel",gui,1)
local meter=surface("Frame","Fill",make("Frame","HealthTrack",gui),.25)
local backdrop=surface("ScrollingFrame","Backstage",gui,1)
local artwork=surface("Frame","Illustration",backdrop,.31)
local untouched={{scroll,1},{lobby,1},{crosshair,1},{transparentPlate,1},{backdrop,1},{meter,.25},{artwork,.31},{foreignPanel,.08},{targetReadout,1}}
local authored={}
for _,item in plates do authored[item]=item.BackgroundTransparency end
for _,modeName in {"Auto","Soft","Solid","High Contrast","Auto"} do
 pref.background=modeName=="High Contrast" and "Soft" or modeName
 pref.contrast=modeName=="High Contrast"
 pref:Refresh()
 for _,item in plates do
  local alpha=authored[item]
  local expected=modeName=="Auto" and alpha*.5 or modeName=="Soft" and .07 or 0
  assert(math.abs(item.BackgroundTransparency-expected)<.001,item.Name.." "..modeName)
  assert((item.BackgroundColor3==neutral)==not pref.contrast,item.Name.." "..modeName)
 end
 for _,entry in untouched do
  assert(math.abs(entry[1].BackgroundTransparency-entry[2])<.001 and entry[1].BackgroundColor3==neutral,entry[1].Name)
 end
 assert(scroll.Active and scroll.Parent==notice,"Display preferences disrupted notice gestures")
end

local warning=rb.Color3.fromRGB(85,31,38)
local zone=surface("TextLabel","ZoneStatus",gui,.08)
pref.contrast=true;pref:Refresh()
pref:Apply(zone,.02,warning)
pref:Apply(notice,0,rb.Color3.fromRGB(255,255,255))
assert(zone.BackgroundTransparency==0 and zone.BackgroundColor3~=warning,"A zone update overwrote High Contrast")
pref:Apply(notice,.08,neutral)
pref.contrast=false;pref:Refresh()
assert(math.abs(zone.BackgroundTransparency-.01)<.001 and zone.BackgroundColor3==warning,"Zone warning style did not restore")
assert(math.abs(notice.BackgroundTransparency-.04)<.001 and notice.BackgroundColor3==neutral,"Notice style did not restore after celebration")
pref:Apply(targetReadout,.14,neutral)
assert(math.abs(targetReadout.BackgroundTransparency-.07)<.001,"Visible aim readout ignored system transparency")
targetReadout.Parent=aim
assert(pref:Owns(targetReadout),"Aim readout left accessibility ownership when moved")
pref.contrast=true;pref:Refresh()
assert(targetReadout.BackgroundTransparency==0 and targetReadout.BackgroundColor3~=neutral,"Aim screen lost High Contrast")
pref:Apply(targetReadout,1,neutral)
pref:Refresh()
assert(targetReadout.BackgroundTransparency==1,"Hidden aim readout became opaque in High Contrast")
targetReadout.Parent=gui
pref.contrast=false;pref:Apply(targetReadout,.14,neutral)
assert(math.abs(targetReadout.BackgroundTransparency-.07)<.001 and targetReadout.BackgroundColor3==neutral,"Aim readout did not restore after moving back")
pref.contrast=true;pref:Refresh();pref:Destroy()
assert(math.abs(aimFeedback.BackgroundTransparency-.08)<.001 and aimFeedback.BackgroundColor3==neutral,"Aim plate kept the retired theme")
assert(roster.BackgroundTransparency==0 and roster.BackgroundColor3==neutral,"Party roster kept the retired theme")

assert(access.Next("Above",{"Auto","Beside","Above"})=="Auto","Preference cycle does not wrap")
print("PASS settings navigation, controller fallback, text sizing, HUD and modal plates, and transparent surfaces")
