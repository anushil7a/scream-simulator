-- Local display preferences. Never resize input hitboxes or touch Roblox's
-- menus. Selection treatment belongs only to this game's controller focus.
local Access={}
Access.__index=Access
local ink=Color3.fromRGB(9,21,40)
local ice=Color3.fromRGB(125,244,225)
local paper=Color3.fromRGB(247,251,255)
local dim=Color3.fromRGB(32,53,85)
local amber=Color3.fromRGB(255,210,108)
local pages={{"Controls","Input"},{"Audio","Audio"},{"HUD","HUD"},{"Access","Access"}}
local category={AudioSettings="Audio",DisplaySettings="HUD",AccessSettings="Access",ReadingExample="Access"}
local companionScreens={"BossParty","ScreamAim"}

function Access.Next(value,choices)
 local i=table.find(choices,value)
 return choices[(i or 0)%#choices+1]
end

function Access.Page(name)
 return category[name] or "Controls"
end

function Access.Transparency(mode,original,system)
 if original>=1 then return original end
 if mode=="Solid" then return 0 end
 if mode=="Soft" then return math.max(.14,original)*math.clamp(system or 1,0,1) end
 return original*math.clamp(system or 1,0,1)
end

function Access.new(gui,player,service,input,connect,invalidated,refitTabs)
 local self=setmetatable({page="Controls",background="Auto",contrast=false,text="Auto",
  gui=gui,player=player,service=service,input=input,refitTabs=refitTabs,
  styles=setmetatable({},{__mode="k"}),dead=false},Access)
 local function update()
  if self.dead then return end
  self:Refresh()
  invalidated()
 end
 for _,property in {"PreferredTransparency","PreferredTextSize"} do
  local ok,signal=pcall(service.GetPropertyChangedSignal,service,property)
  if ok then connect(signal,update) end
 end
 local function focus()
  if self.highlight then self.highlight:Destroy();self.highlight=nil end
  local target=service.SelectedObject
  if self.dead or not target or not self:Owns(target) then return end
  if input.PreferredInput~=Enum.PreferredInput.Gamepad then
   if not target:IsDescendantOf(gui) then service.SelectedObject=nil end
   return
  end
  local stroke=Instance.new("UIStroke")
  stroke.Name="ControllerFocus"
  stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  stroke.Color=paper
  stroke.Thickness=self.contrast and 4 or 3
  stroke.BorderStrokePosition=Enum.BorderStrokePosition.Inner
  stroke.Parent=target
  self.highlight=stroke
 end
 connect(service:GetPropertyChangedSignal("SelectedObject"),focus)
 connect(input:GetPropertyChangedSignal("PreferredInput"),function()
  if not self.dead then focus();self:Refresh() end
 end)
 self:Refresh()
 local function consider(child)
  if not (child:IsA("GuiButton") or child:IsA("TextLabel") or child:IsA("Frame") or child:IsA("ScrollingFrame")) then return end
  if not self:Owns(child) then return end
  -- Most UI builders finish assigning colors after setting Parent.
  task.defer(function()
   if not self.dead and child.Parent and self:Owns(child) then self:Apply(child) end
  end)
 end
 local function forget(child)
  -- The aim readout moves between two owned screens without changing its style.
  if child.Name~="TargetReadout" then self.styles[child]=nil end
 end
 connect(gui.DescendantAdded,consider)
 connect(gui.DescendantRemoving,forget)
 local function watch(screen)
  if not table.find(companionScreens,screen.Name) or not screen:IsA("ScreenGui") then return end
  connect(screen.DescendantAdded,consider)
  connect(screen.DescendantRemoving,forget)
  for _,child in screen:GetDescendants() do consider(child) end
 end
 connect(player.PlayerGui.ChildAdded,watch)
 for _,screen in player.PlayerGui:GetChildren() do watch(screen) end
 focus()
 return self
end

function Access:Owns(child)
 if child:IsDescendantOf(self.gui) then return true end
 local layer=child:FindFirstAncestorOfClass("ScreenGui")
 return layer~=nil and layer.Parent==self.player.PlayerGui
  and (layer.Name=="BossParty" or (layer.Name=="ScreamAim"
   and (child.Name=="ConfirmedDamage" or child.Name=="TargetReadout")))
end

-- Only named backplates and cards. Never turn a transparent gesture surface,
-- colored damage meter, illustration or invisible focus target into a panel.
local plates={Menu=true,Card=true,CompactHUD=true,BoostPill=true,Panel=true,AudioSettings=true,InputSettings=true,
 DisplaySettings=true,AccessSettings=true,InputMode=true,InputCheck=true,Conversation=true,
 BossParty=true,BeamStudio=true,TestPanel=true,QuestTracker=true,SettingsPages=true,ReadingExample=true,
 GamepadKeys=true,NoticeViewport=true,NoticeScrollHint=true,DailyBoard=true,ArcadeBoard=true,
 ZoneStatus=true,SaveNotice=true,SelectedGuide=true,MicPower=true,FoldHandle=true,ConfirmedDamage=true,
 TargetReadout=true,RecallVerdict=true,Verdict1=true,Verdict2=true,Verdict3=true,Verdict4=true,
 BoostStatus=true,GearComparison=true,Roster=true}
function Access:Apply(obj,alpha,color)
 local text=obj:IsA("TextLabel") or obj:IsA("TextButton")
 local parent=obj.Parent and obj.Parent.Name
 local plate=(text or obj:IsA("Frame") or obj:IsA("ScrollingFrame"))
  and (plates[obj.Name] or obj:GetAttribute("AccessBackplate")==true
   or (parent=="Backstage" and (obj.Name=="Progress" or obj:IsA("TextButton")))
   or (parent=="ArcadeLobby" and obj:IsA("TextButton"))
   or (parent=="Roster" and obj:IsA("Frame")))
 if not text and not plate then return end
 local style=self.styles[obj]
 if not style then
  style={alpha=obj.BackgroundTransparency,color=obj.BackgroundColor3}
  if text then style.text=obj.TextSize;style.ink=obj.TextColor3 end
  self.styles[obj]=style
 end
 if plate and alpha~=nil then style.alpha=alpha;style.color=color end
 if plate and (style.alpha<1 or alpha~=nil) then
  style.plate=true
  obj.BackgroundTransparency=Access.Transparency(self.contrast and "Solid" or self.background,style.alpha,self.system)
  obj.BackgroundColor3=self.contrast and style.alpha<1 and ink or style.color
 end
 if not text then return end
 -- Preserve state colors on buttons, meters and transient status text.
 if obj:IsA("TextLabel") and obj.BackgroundTransparency==1 and style.ink.R>.45 and style.ink.G>.45 and style.ink.B>.45
  and math.max(style.ink.R,style.ink.G,style.ink.B)-math.min(style.ink.R,style.ink.G,style.ink.B)<.2 then
  if self.contrast and obj.TextColor3==style.ink then obj.TextColor3=paper;style.replaced=true
  elseif not self.contrast and style.replaced and obj.TextColor3==paper then obj.TextColor3=style.ink;style.replaced=nil end
 end
 if (obj.TextScaled and not style.constraint) or style.text<10 or style.text>28 then return end
 local increase=self.text=="Large" and 2 or self.text=="Largest" and 4 or 0
 local console=self.input.PreferredInput==Enum.PreferredInput.Gamepad
 if console then increase=math.max(increase,2) end
 if increase==0 and not self.large and not style.constraint then return end
 -- The engine applies PreferredTextSize itself. Keep the original min / max
 -- authored for labels that already have their own fitting behavior.
 if not style.constraint and obj:FindFirstChildOfClass("UITextSizeConstraint") then return end
 local maximum=style.text+increase
 if self.large then maximum=math.max(maximum,style.text+3) end
 if maximum==style.text and style.constraint then
  style.constraint:Destroy();style.constraint=nil
  obj.TextScaled=false;obj.TextWrapped=style.wrap;obj.TextSize=style.text
 elseif maximum>style.text then
  if not style.constraint then
   style.wrap=obj.TextWrapped
   style.constraint=Instance.new("UITextSizeConstraint")
   style.constraint.Name="ReadingSize"
   style.constraint.MinTextSize=math.min(12,style.text)
   style.constraint.Parent=obj
  end
  style.constraint.MaxTextSize=maximum
  obj.TextScaled=true
 end
end

function Access:Refresh()
 if self.highlight then self.highlight.Thickness=self.contrast and 4 or 3 end
 local ok,alpha=pcall(function()return self.service.PreferredTransparency end)
 self.system=ok and type(alpha)=="number" and alpha or 1
 local known,size=pcall(function()return self.service.PreferredTextSize.Name end)
 self.large=known and (size=="Large" or size=="Larger" or size=="Largest") or false
 for _,obj in self.gui:GetDescendants() do self:Apply(obj) end
 if self.refitTabs then self.refitTabs() end
 for _,name in companionScreens do
  local screen=self.player.PlayerGui:FindFirstChild(name)
  if screen then for _,obj in screen:GetDescendants() do if self:Owns(obj) then self:Apply(obj) end end end
 end
end

function Access:Destroy()
 self.dead=true
 if self.highlight then self.highlight:Destroy() end
 for obj,style in self.styles do
  if obj.Parent and not obj:IsDescendantOf(self.gui) then
   if style.replaced and obj.TextColor3==paper then obj.TextColor3=style.ink end
   if style.plate then
    if obj.BackgroundColor3==ink then obj.BackgroundColor3=style.color end
    if obj.BackgroundTransparency==Access.Transparency(self.contrast and "Solid" or self.background,style.alpha,self.system) then
     obj.BackgroundTransparency=style.alpha
    end
   end
  end
  if style.constraint and obj.Parent then
   style.constraint:Destroy()
   obj.TextScaled=false;obj.TextWrapped=style.wrap;obj.TextSize=style.text
  end
 end
 table.clear(self.styles)
end

function Access:Pages(content,card,button,selectPage)
 local tabs=card(56);tabs.Name="SettingsPages";tabs.LayoutOrder=-20
 for i,page in pages do
  local current=page[1]==self.page
  local key="Show"..page[1]
  local b=button(tabs,key,page[2],UDim2.new(.25,-9,0,44),UDim2.new((i-1)*.25,6,0,6),function()
   selectPage(page[1],key)
  end,current and ice or dim)
  b.TextSize=14;b.TextColor3=current and ink or paper
  b.Font=current and Enum.Font.GothamBlack or Enum.Font.GothamBold
  if current then
   local line=Instance.new("Frame")
   line.Name="CurrentPage";line.Active=false;line.BorderSizePixel=0
   line.BackgroundColor3=ink;line.Size=UDim2.new(.36,0,0,3);line.Position=UDim2.fromScale(.32,.80);line.Parent=b
  end
 end
 for _,item in content:GetChildren() do
  if item~=tabs and item:IsA("GuiObject") then
   item.Visible=Access.Page(item.Name)==self.page
   if item.Name=="InputMode" then item.LayoutOrder=-15
   elseif item.Name=="InputCheck" then item.LayoutOrder=-14
   elseif item.Name=="InputSettings" then item.LayoutOrder=-16
   elseif item.Name=="BossParty" then item.LayoutOrder=-12
   elseif item.Name=="RetryInput" then item.LayoutOrder=-13 end
  end
 end
end

function Access:Mode(card,button,label,controls,switch)
 local row=card(90);row.Name="InputMode"
 local held=controls.holdSelected==true
 for i,_ in {"Hold","Mic"} do
  local active=(i==1)==held
  local control=button(row,i==1 and "HoldPvEPreference" or "MicPreference",
   (active and "✓  " or "")..(i==1 and "HOLD" or "MIC"),UDim2.new(.5,-14,0,44),UDim2.new((i-1)*.5,i==1 and 10 or 4,0,9),
   function() if not active then switch(i==1) end end,active and amber or dim)
  control.TextSize=15;control.TextColor3=active and ink or paper
 end
 local caption=held and (controls.voiceMastery and "Voice Mastery · Full power" or "Solo training and bosses") or "Arm Beams to use your voice"
 local desc=label(row,caption,UDim2.new(1,-16,0,26),UDim2.fromOffset(8,56),13,paper)
 desc.TextXAlignment=Enum.TextXAlignment.Center
end

-- The sample uses the same type and contrast pipeline as real HUD panels.
-- No live damage, fictitious progress or sound is generated by this card.
function Access:Example(card,label,frame,width)
 local tile=card(88)
 tile.Name="ReadingExample";tile.LayoutOrder=-18
 tile.BackgroundTransparency=.12
 tile.BackgroundColor3=Color3.fromRGB(20,61,85)
 local w=math.min(156,math.floor(width*.27))
 local name=label(tile,"PREVIEW",UDim2.new(1,-w-42,0,20),UDim2.fromOffset(14,9),12,ice)
 name.Font=Enum.Font.GothamBlack
 local sample=label(tile,"Dodge the marked strike",UDim2.new(1,-w-42,0,48),UDim2.fromOffset(14,29),16,paper)
 sample.Font=Enum.Font.GothamBold
 local signal=frame(tile,"Signal",UDim2.fromOffset(w,54),UDim2.new(1,-w-16,.5,-27))
 signal.BackgroundTransparency=1
 for i,h in {6,13,24,36,17,9,14,28,47,34,19,12,23,12,5} do
  local mark=frame(signal,"Band",UDim2.fromOffset(math.max(2,math.floor(w/31)),h),
   UDim2.fromScale((i-.5)/15,.5),i>=9 and amber or ice)
  mark.AnchorPoint=Vector2.new(.5,.5);mark.Rotation=12
 end
end

-- Mirror the actual bindings. Unknown controllers retain dual-family text.
function Access:PadKeys(card,label)
 local row=card(66);row.Name="GamepadKeys";row.LayoutOrder=-13
 for i,item in {{"Beam","ButtonR1","RB/R1"},{"Dodge","ButtonL1","LB/L1"},{"Sprint","ButtonL3","L3"},{"Menu","ButtonY","Y / △"}} do
  local mid=(i-.5)/4
  local ok,url=pcall(self.input.GetImageForKeyCode,self.input,Enum.KeyCode[item[2]])
  if ok and url and url~="" then
   local image=Instance.new("ImageLabel")
   image.Image=url;image.Name=item[2];image.Size=UDim2.fromOffset(27,27)
   image.BackgroundTransparency=1;image.Position=UDim2.new(mid,-13,0,6);image.Parent=row
  else
   label(row,item[3],UDim2.new(.25,-2,0,27),UDim2.new((i-1)/4,1,0,6),14,amber).TextXAlignment=Enum.TextXAlignment.Center
  end
  label(row,item[1],UDim2.new(.25,-2,0,23),UDim2.new((i-1)/4,1,0,35),13,paper).TextXAlignment=Enum.TextXAlignment.Center
 end
end

return Access
