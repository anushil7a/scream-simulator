-- Full text stays in one scroll viewport; no copied queue or per-message jobs.
local Layout=require(script.Parent.NoticeLayout)
local TextService=game:GetService("TextService")
local GOLD=Color3.fromRGB(235,190,105)
local View={};View.__index=View
function View.new(parent,text)
 local root=Instance.new("Frame");root.Name="NoticeViewport";root.BackgroundColor3=text.BackgroundColor3;root.BackgroundTransparency=.08;root.BorderSizePixel=0;root.ZIndex=30;root.Visible=false;root.Parent=parent
 local corner=Instance.new("UICorner");corner.Name="NoticeCorner";corner.CornerRadius=UDim.new(0,6);corner.Parent=root
 local stroke=Instance.new("UIStroke");stroke.Name="NoticeStroke";stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=GOLD;stroke.Thickness=1;stroke.Transparency=.55;stroke.Parent=root
 local scroll=Instance.new("ScrollingFrame");scroll.Name="FullNotice";scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=4;scroll.ScrollingDirection=Enum.ScrollingDirection.Y;scroll.Active=true;scroll.ZIndex=31;scroll.Parent=root
 text.Parent=scroll;text.AnchorPoint=Vector2.zero;text.Position=UDim2.fromOffset(6,4);text.BackgroundTransparency=1;text.ZIndex=31;text.TextWrapped=true;text.TextYAlignment=Enum.TextYAlignment.Top
 local hint=Instance.new("TextLabel");hint.Name="NoticeScrollHint";hint.BackgroundColor3=Color3.fromRGB(48,42,28);hint.BackgroundTransparency=.15;hint.BorderSizePixel=0;hint.Active=false;hint.Selectable=false;hint.Interactable=false;hint.TextColor3=Color3.fromRGB(255,214,128);hint.Font=text.Font;hint.TextSize=12;hint.ZIndex=32;hint.TextWrapped=true;hint.TextYAlignment=Enum.TextYAlignment.Top;hint.Text="Scroll for full notice";hint.Parent=scroll
 local hintCorner=Instance.new("UICorner");hintCorner.Name="NoticeScrollHintCorner";hintCorner.CornerRadius=UDim.new(0,4);hintCorner.Parent=hint
 local hintStroke=Instance.new("UIStroke");hintStroke.Name="NoticeScrollHintStroke";hintStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;hintStroke.Color=GOLD;hintStroke.Thickness=1;hintStroke.Transparency=.65;hintStroke.Parent=hint
 local self=setmetatable({root=root,normalColor=root.BackgroundColor3,corner=corner,stroke=stroke,scroll=scroll,text=text,hint=hint,hintCorner=hintCorner,hintStroke=hintStroke,message="",connections={},hover=false,pauseUntil=0,atBottom=false,destroyed=false},View)
 local function connect(signal,fn)table.insert(self.connections,signal:Connect(fn))end
 connect(scroll.MouseEnter,function()self.hover=true end);connect(scroll.MouseLeave,function()self.hover=false end)
 connect(scroll.InputBegan,function()self.pauseUntil=os.clock()+1 end)
 connect(scroll:GetPropertyChangedSignal("CanvasPosition"),function()self.pauseUntil=os.clock()+1 end)
 return self
end
function View:PageDown(now)
 if not self.visible or not self.overflow or not self.gamepad or self.destroyed then return false end
 local position=self.scroll.CanvasPosition
 local nextY=math.min(position.Y+self.visibleHeight-16,self.contentHeight-self.visibleHeight)
 if nextY<=position.Y then return false end
 -- A parked pointer should not hold the queue after the player pages with a controller.
 self.hover=false
 self.pauseUntil=now+1
 self.canAdvance=false
 self.scroll.CanvasPosition=Vector2.new(position.X,nextY)
 return true
end
local unlocks={
 beamUnlock={kicker="B E A M   U P G R A D E",accent=Color3.fromRGB(255,218,87)},
 voiceMastery={kicker="Voice Mastery available",accent=Color3.fromRGB(122,245,210)},
 hallUnlock={kicker="TRY PVP",accent=Color3.fromRGB(98,215,255)},
 trainingTier={kicker="NEW TRAINER",accent=Color3.fromRGB(218,176,255)},
 gearReady={kicker="GEAR READY",accent=Color3.fromRGB(255,202,97)},
}
local function background(self,alpha,color)
 if self.access then
  self.access:Apply(self.root,alpha,color)
 else
  self.root.BackgroundTransparency=alpha
  self.root.BackgroundColor3=color
 end
end
function View:Celebrate(message,layout,now,fresh)
 local kind=self.entry.key
 local style=unlocks[kind]
 local beam=kind=="beamUnlock"
 if not self.banner then
  local function line(name,color)
   local label=Instance.new("TextLabel");label.Name=name;label.BackgroundTransparency=1
   label.TextColor3=color;label.Font=Enum.Font.GothamBlack;label.ZIndex=33;label.Parent=self.root
   return label
  end
  self.banner=line("UnlockTitle",Color3.fromRGB(255,251,220))
  self.subtitle=line("UnlockKicker",unlocks.beamUnlock.accent)
  self.action=line("UnlockAction",Color3.fromRGB(213,236,255))
  self.action.TextScaled=true
  self.sparks={}
  for _,side in {-1,1} do
   local jewel=Instance.new("Frame")
   jewel.Name="Spark";jewel.Rotation=45;jewel.BorderSizePixel=0;jewel.ZIndex=34
   jewel.Size=UDim2.fromOffset(6,6);jewel.Position=UDim2.new(.5,side*75-3,.5,-3)
   jewel.BackgroundColor3=self.subtitle.TextColor3;jewel.Parent=self.subtitle
   table.insert(self.sparks,jewel)
  end
  self.wash=Instance.new("UIGradient")
  self.beamWash=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(12,133,163)),
   ColorSequenceKeypoint.new(.42,Color3.fromRGB(30,35,102)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(133,40,181))})
  self.navyWash=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(18,52,83)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(11,23,48))})
  self.wash.Parent=self.root
 end
 if fresh then
  self.revealAt=now
  self.wash.Color=beam and self.beamWash or self.navyWash
  self.subtitle.TextColor3=style.accent
  self.action.Visible=not beam
  for _,spark in ipairs(self.sparks) do spark.Visible=beam end
 end
 local compact=layout.height<60
 local scale=layout.still and 1 or 1-.16*(1-math.clamp((now-self.revealAt)/.23,0,1))^3
 local width=math.floor(layout.width*scale+.5)
 if not beam then width=math.max(width,math.min(162,layout.width)) end
 self.canAdvance=not fresh;self.overflow=false
 if not fresh and self.lastWidth==width and self.lastX==layout.x and self.lastY==layout.y and self.lastHeight==layout.height then return end
 self.lastWidth,self.lastX,self.lastY,self.lastHeight=width,layout.x,layout.y,layout.height
 self.root.Size=UDim2.fromOffset(width,layout.height)
 self.root.Position=UDim2.fromOffset(layout.x+math.floor((layout.width-width)/2),layout.y)
 background(self,0,Color3.fromRGB(255,255,255))
 self.stroke.Color=beam and Color3.fromRGB(255,214,83) or style.accent;self.stroke.Thickness=2;self.stroke.Transparency=.08
 self.wash.Enabled=true;self.scroll.Visible=false
 self.banner.Visible=true;self.banner.TextScaled=true
 self.subtitle.Visible=true;self.subtitle.Text=style.kicker
 if not beam then
  local title,action=message:match("^([^\n]+)\n(.+)$")
  title=title or message
  local head,foot=compact and 13 or 19,compact and 14 or 22
  self.subtitle.TextSize=compact and 12 or 13
  self.subtitle.Size=UDim2.new(1,0,0,head)
  self.banner.Text=title
  self.banner.Position=UDim2.fromOffset(5,head)
  self.banner.Size=UDim2.new(1,-10,0,layout.height-head-foot)
  self.action.Text=action or ""
  self.action.Position=UDim2.fromOffset(5,layout.height-foot)
  self.action.Size=UDim2.new(1,-10,0,foot-1)
  return
 end
 self.subtitle.TextSize=compact and 10 or 13
 self.subtitle.Size=UDim2.new(1,0,0,compact and 18 or 30)
 self.banner.Text=message
 self.banner.Position=UDim2.fromOffset(8,compact and 17 or 26)
 self.banner.Size=UDim2.new(1,-16,0,compact and 22 or 36)
end
function View:Update(message,layout,visible,now,textSize,entry,gamepad)
 if self.destroyed then return end
 local fresh=false
 if message~=self.message or entry~=self.entry then self.entry=entry;self.message=message;fresh=true;self.text.Text=message;self.scroll.CanvasPosition=Vector2.zero;self.atBottom=false;self.key=nil;self.renderedHeight=nil;self.renderedHintHeight=nil end
 self.layout=layout;self.visible=visible==true and layout.available and message~=""
 self.root.Visible=self.visible;self.text.Visible=message~=""
 if not self.visible then self.hover=false;return end
 -- The same guarded queue controls the portrait and its text. Combat,
 -- save warnings and level-ups can preempt it without an orphaned popup.
 local medal=self.medalId and entry and entry.key=="bossMastery" and layout.width>=148 and layout.height>=44
 if medal then
  local still=not self.medalStill or self.medalStill()
  if self.medalEntry~=entry then
   if self.medal then self.medal:Destroy() end
   self.medal,self.glint=require(script.Parent.MasteryPortrait).Receipt(self.root,self.medalId,now,still)
   self.medalEntry=entry
  end
  if self.glint and not self.glint(now,still) then self.glint=nil end
 end
 if self.medal then self.medal.Visible=medal==true end
 if layout.unlock and entry and unlocks[entry.key] then
  self.key=nil
  -- A promoted entry may have spent its first frame hidden behind combat.
  self:Celebrate(message,layout,now,fresh or self.celebratedEntry~=entry or not self.banner.Visible)
  self.celebratedEntry=entry
  return
 end
 if self.banner and self.banner.Visible then
  self.banner.Visible=false;self.subtitle.Visible=false;self.action.Visible=false;self.wash.Enabled=false;self.scroll.Visible=true
  background(self,.08,self.normalColor)
  self.stroke.Color=GOLD;self.stroke.Thickness=1;self.stroke.Transparency=.55
 end
 if self.gamepad~=(gamepad==true) then
  self.gamepad=gamepad==true
  self.hint.Text=self.gamepad and "RT / R2: scroll" or "Scroll for full notice"
  self.renderedHintHeight=nil;self.key=nil
  fresh=true
 end
 self.root.Position=UDim2.fromOffset(layout.x,layout.y)
 local rendered=self.text.TextBounds
 if not fresh and rendered and self.measuredHeight and rendered.Y>self.measuredHeight then self.renderedHeight=rendered.Y;self.key=nil end
 local hintBounds=self.hint.TextBounds
 if not fresh and self.overflow and hintBounds and self.measuredHintHeight and hintBounds.Y>self.measuredHintHeight then self.renderedHintHeight=hintBounds.Y;self.key=nil end
 local inset=medal and self.medal and 44 or 0
 local key=tostring(layout.width)..":"..layout.height..":"..textSize..":"..inset
 if key~=self.key then
  self.key=key;self.atBottom=false;fresh=true
  self.root.Position=UDim2.fromOffset(layout.x,layout.y);self.root.Size=UDim2.fromOffset(layout.width,layout.height)
  self.text.TextSize=textSize
  local width=layout.width-16-inset
  local measured=TextService:GetTextSize(message,textSize,self.text.Font,Vector2.new(width,100000)).Y
  -- UDim offsets use whole pixels; round up so fractional text metrics never clip.
  measured=math.ceil(math.max(measured,self.renderedHeight or 0));self.measuredHeight=measured
  self.textHeight=measured+8;self.panelHeight=math.min(layout.height,math.max(44,self.textHeight));self.overflow=self.textHeight>self.panelHeight
  self.root.Size=UDim2.fromOffset(layout.width,self.panelHeight)
  -- A measured header scrolls with the body; it never covers the last line.
  local hintHeight=TextService:GetTextSize(self.hint.Text,self.hint.TextSize,self.hint.Font,Vector2.new(width,100000)).Y
  self.measuredHintHeight=math.ceil(math.max(hintHeight,self.renderedHintHeight or 0))
  self.headerHeight=self.overflow and self.measuredHintHeight+8 or 0
  self.visibleHeight=self.panelHeight;self.contentHeight=self.textHeight+self.headerHeight
  self.scroll.Size=UDim2.new(1,0,0,self.visibleHeight);self.scroll.CanvasSize=UDim2.fromOffset(0,self.contentHeight)
  self.text.Position=UDim2.fromOffset(6+inset,4+self.headerHeight);self.text.Size=UDim2.fromOffset(width,measured)
  self.hint.Position=UDim2.fromOffset(6+inset,4);self.hint.Size=UDim2.fromOffset(width,self.measuredHintHeight);self.hint.Visible=self.overflow
 end
 self.layout={x=layout.x,y=layout.y,width=layout.width,height=self.panelHeight}
 if not self.overflow or self.scroll.CanvasPosition.Y+self.visibleHeight>=self.contentHeight-1 then self.atBottom=true end
 self.canAdvance=not fresh and self.atBottom and not self.hover and now>=self.pauseUntil
end
function View:CanAdvance()return not self.destroyed and self.visible==true and self.canAdvance==true end
function View:Overlaps(object,gui,other)
 if not self.visible or not object.Visible then return false end
 local p=object.AbsolutePosition-gui.AbsolutePosition;local s=object.AbsoluteSize
 local area=self.layout
 if other then
  if not other.Visible then return false end
  local op,os=other.AbsolutePosition-gui.AbsolutePosition,other.AbsoluteSize
  area={x=op.X,y=op.Y,width=os.X,height=os.Y}
 end
 return Layout.Overlaps(area,{x=p.X,y=p.Y,width=s.X,height=s.Y})
end
function View:Destroy()
 if self.destroyed then return end;self.destroyed=true
 for _,c in ipairs(self.connections)do c:Disconnect()end;self.connections={};self.root:Destroy()
end
return View
