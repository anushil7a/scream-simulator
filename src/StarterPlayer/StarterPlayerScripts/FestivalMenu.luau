-- Passive artwork, native button hitboxes and one client animation clock.
local Menu={}
Menu.__index=Menu
local rgb=Color3.fromRGB
local ink=rgb(9,17,40)
local white=rgb(246,251,255)
local mint=rgb(94,248,210)
local gold=rgb(255,205,78)
local info={
 Style={"GEAR","Loadout & color",gold,rgb(149,72,29)},
 Screams={"BEAMS","Choose your style",rgb(104,241,255),rgb(17,82,161)},
 Quests={"QUESTS","Find a challenge",mint,rgb(10,105,111)},
 Map={"MAP","Explore Nexus",rgb(169,203,255),rgb(61,73,173)},
 Shop={"STORE","Passes & extras",rgb(255,157,177),rgb(162,43,100)},
 Settings={"SETTINGS","Voice & controls",rgb(217,179,255),rgb(99,57,168)},
}
local function passive(o)
 o.Active=false;o.Interactable=false;o.Selectable=false;o.BorderSizePixel=0
 return o
end
local function block(parent,x,y,w,h,color,angle,radius)
 local o=passive(Instance.new("Frame"))
 o.Name="Ink";o.BackgroundColor3=color;o.Rotation=angle or 0
 o.AnchorPoint=Vector2.new(.5,.5);o.Position=UDim2.fromScale(x,y)
 o.Size=UDim2.fromScale(w,h)
 if radius then
  local c=Instance.new("UICorner");c.CornerRadius=UDim.new(radius,0);c.Parent=o
 end
 o.Parent=parent
 return o
end
local function caption(parent,name,text,size,color)
 local o=passive(Instance.new("TextLabel"))
 o.Name=name;o.BackgroundTransparency=1;o.Text=text;o.TextSize=size;o.TextColor3=color
 o.Font=Enum.Font.GothamBlack;o.TextXAlignment=Enum.TextXAlignment.Left
 o.Size=UDim2.new(1,-24,0,size+6);o.ZIndex=3;o.Parent=parent
 return o
end
local function fit(label)
 label.TextScaled=true
 local bounds=Instance.new("UITextSizeConstraint")
 bounds.MinTextSize=11;bounds.MaxTextSize=label.TextSize;bounds.Parent=label
 return bounds
end
local function wash(parent,a,b,tilt)
 local g=Instance.new("UIGradient")
 g.Color=ColorSequence.new(a,b);g.Rotation=tilt;g.Parent=parent
end
local function illustration(parent,id,tint,hall)
 local art=block(parent,.5,.5,1,1,white)
 art.BackgroundTransparency=1;art.Name="Illustration"
 local function mark(...) return block(art,...) end
 mark(.5,.5,.87,.87,tint,0,.5).BackgroundTransparency=.81
 mark(.5,.5,.75,.75,ink,0,.5)
 if id=="Style" then -- hand megaphone
  mark(.39,.69,.115,.29,gold,-24,.16)
  mark(.36,.54,.33,.2,tint,-23,.23)
  for i=0,4 do mark(.42+i*.057,.51-i*.024,.085,.22+.069*i,tint,-23,.15) end
  mark(.69,.395,.13,.56,white,-23,.4)
  mark(.70,.39,.07,.41,ink,-23,.5)
  mark(.83,.31,.14,.042,tint,-24)
  mark(.81,.19,.11,.042,white,-51)
 elseif id=="Screams" then -- directed starburst
  for i=0,2 do mark(.43,.6+(i-1)*.12,.76-i*.06,.076,tint,-27,.5) end
  mark(.45,.59,.84,.047,white,-27,.5)
  for i=1,3 do mark(.69,.45,.07,.71-i*.05,i==1 and gold or white,12+i*55) end
 elseif id=="Quests" then
  if hall then -- Return through the portal.
   mark(.54,.50,.44,.65,tint,0,.5)
   mark(.54,.50,.34,.53,ink,0,.5)
   mark(.41,.50,.46,.074,white)
   mark(.28,.415,.24,.076,white,-45)
   mark(.28,.585,.24,.076,white,45)
  else -- Completed objective.
   mark(.5,.52,.46,.58,tint,0,.12)
   mark(.5,.52,.37,.49,ink,0,.09)
   mark(.5,.24,.24,.095,gold,0,.25)
   mark(.43,.56,.16,.06,white,45)
   mark(.565,.51,.28,.06,white,-45)
  end
 elseif id=="Map" then
  mark(.5,.5,.56,.56,tint,45,.12)
  mark(.5,.5,.42,.42,ink,45,.12)
  mark(.58,.39,.15,.5,gold,35,.26)
  mark(.42,.61,.15,.5,white,35,.26)
  mark(.5,.5,.11,.11,ink,0,.5)
 elseif id=="Shop" then
  mark(.5,.36,.34,.39,white,0,.5)
  mark(.5,.36,.24,.29,ink,0,.5)
  mark(.5,.58,.55,.45,tint,-7,.15)
  mark(.5,.57,.17,.17,ink,38,.12)
 else
  for i=1,3 do
   local x=.22+i*.14
   mark(x,.5,.035,.57,white,0,.5)
   mark(x,({.35,.63,.46})[i],.125,.11,i==2 and gold or tint,0,.28)
  end
 end
 return art
end

function Menu.Grid(width,height,count)
 local cols=width>=462 and 3 or 2
 local rows=math.ceil(count/cols)
 local gap=width>=462 and 12 or 8
 local hero=height>=rows*82+88 and math.clamp(math.floor(height*.28),76,140) or 0
 local top=hero>0 and hero+gap or 0
 local tile=math.max(48,math.floor((height-top-(rows-1)*gap)/rows))
 return cols,rows,gap,hero,top,tile
end

function Menu.new(modal,button,open,hall)
 local self=setmetatable({cards={},bars={},clock=0,hall=hall},Menu)
 local root=Instance.new("ScrollingFrame")
 root.Name="Backstage";root.BackgroundTransparency=1;root.BorderSizePixel=0;root.Visible=false
 root.ScrollBarThickness=3;root.ScrollBarImageColor3=mint;root.Parent=modal
 self.root=root
 local hero=block(root,0,0,1,1,white,0,.09)
 hero.Name="Progress";hero.AnchorPoint=Vector2.zero
 wash(hero,rgb(31,91,120),rgb(20,37,79),22)
 self.hero=hero
 self.level=caption(hero,"Level","",13,mint)
 self.song=caption(hero,"Equipped","",26,white)
 self.next=caption(hero,"NextBeam","",14,white);self.next.Font=Enum.Font.GothamMedium
 self.levelFit=fit(self.level);self.songFit=fit(self.song);self.nextFit=fit(self.next)
 local rail=block(hero,.5,.91,.9,.04,ink,0,.5)
 self.fill=block(rail,0,.5,1,1,gold,0,.5);self.fill.AnchorPoint=Vector2.new(0,.5)
 for i=1,23 do
  local bar=block(hero,.63+i*.013,.46,.007,.16,i<=14 and mint or gold,10,.5)
  self.bars[i]=bar
 end
 for _,id in ipairs(hall and {"Screams","Quests","Style","Settings","Shop"} or {"Screams","Quests","Style","Map","Settings","Shop"}) do
  local item=info[id]
  local b=button(root,"Open"..id,"",UDim2.fromOffset(100,60),UDim2.new(),function()
   if modal.Visible and root.Visible then open(id,true) end
  end,Color3.new(1,1,1))
  wash(b,item[4],ink,113)
  local stripe=block(b,.09,.02,.12,.027,item[3],0,.5)
  local art=illustration(b,id,item[3],hall)
  local name=caption(b,"Section",hall and id=="Quests" and "DUELS & TRAVEL" or item[1],18,white)
  local detail=caption(b,"Hint",hall and id=="Quests" and "Duels & return" or item[2],13,item[3])
  detail.Font=Enum.Font.GothamBold
  local row={id=id,button=b,art=art,name=name,detail=detail,stripe=stripe,nameFit=fit(name),detailFit=fit(detail)}
  local function light(on)
   row.stripe.Size=UDim2.fromScale(on and .27 or .12,.027)
   row.stripe.Position=UDim2.fromScale(on and .165 or .09,.02)
   row.name.TextColor3=on and item[3] or white
  end
  local hovered,focused=false,false
  b.MouseEnter:Connect(function() hovered=true;light(true) end)
  b.MouseLeave:Connect(function() hovered=false;light(focused) end)
  b.SelectionGained:Connect(function() focused=true;light(true) end)
  b.SelectionLost:Connect(function() focused=false;light(hovered) end)
  table.insert(self.cards,row)
 end
 self.first=self.cards[1].button
 return self
end

function Menu:Layout(width,height)
 local margin=width<430 and 12 or 20
 local w=width-margin*2
 local y=height<300 and 48 or height<470 and 61 or 86
 local h=height-y-12
 local cols,rows,gap,hero,top,th=Menu.Grid(w,h,#self.cards)
 local root=self.root
 root.Position=UDim2.fromOffset(margin,y)
 root.Size=UDim2.fromOffset(w,h)
 root.CanvasSize=UDim2.fromOffset(0,top+rows*(th+gap)-gap)
 self.hero.Visible=hero>0;self.hero.Size=UDim2.fromOffset(w,hero)
 local small=hero<105 or w<420
 local large=hero>=122 and w>=590
 local labelWidth=w>=420 and .56 or .9
 self.level.Position=UDim2.fromScale(.05,.06)
 self.levelFit.MaxTextSize=large and 17 or 13
 self.level.Size=UDim2.new(labelWidth,0,0,large and 23 or 19)
 self.song.Position=UDim2.fromScale(.05,.31);self.songFit.MaxTextSize=small and 17 or large and 30 or 25
 self.song.Size=UDim2.new(labelWidth,0,0,self.songFit.MaxTextSize+4)
 self.next.Position=UDim2.fromScale(.05,.60);self.nextFit.MaxTextSize=small and 12 or large and 18 or 14
 self.next.Size=UDim2.new(labelWidth,0,0,self.nextFit.MaxTextSize+4)
 for _,bar in ipairs(self.bars) do bar.Visible=w>=420 end
 for i,row in ipairs(self.cards) do
  local line=math.floor((i-1)/cols)
  local n=math.min(cols,#self.cards-line*cols)
  local tw=math.floor((w-(n-1)*gap)/n)
  row.button.Size=UDim2.fromOffset(tw,th)
  row.button.Position=UDim2.fromOffset((i-1)%cols*(tw+gap),top+line*(th+gap))
  local tall=th>=91
  local room=th>=144 and tw>=196
  local footer=room and 66 or 46
  local size=tall and math.min(th-footer-4,tw*.54) or math.min(th-10,tw*.27)
  local travel=self.hall and row.id=="Quests"
  row.art.Visible=tall or tw>=(travel and 206 or 176)
  local left=tall and 6 or 9
  local area=tw-left-(tall and 6 or row.art.Visible and size+9 or 8)
  row.art.Size=UDim2.fromOffset(size,size)
  row.art.Position=tall and UDim2.new(.5,0,0,(th-footer+4)*.5) or UDim2.new(1,-size*.5-6,.5,0)
  row.nameFit.MaxTextSize=room and 25 or 18
  row.name.TextXAlignment=tall and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
  row.name.Position=tall and UDim2.new(0,left,1,-footer) or UDim2.new(0,left,.5,-21)
  row.name.Size=UDim2.fromOffset(area,room and 30 or 22)
  row.detail.Visible=true
  row.detailFit.MaxTextSize=room and 18 or 14
  row.detail.TextXAlignment=row.name.TextXAlignment
  row.detail.Size=UDim2.fromOffset(area,room and 23 or 17)
  row.detail.Position=tall and UDim2.new(0,left,1,room and -34 or -23) or UDim2.new(0,left,.5,2)
  row.compact=area<148
  row.detail.Text=row.compact and row.short or row.full or row.detail.Text
 end
end

function Menu:Progress(data,config,hold)
 local level=data.level or 1
 local style=config.GetSound(data.sound) or config.Sounds[1]
 local nextStyle
 for _,s in ipairs(config.Sounds) do if s.level>level then nextStyle=s;break end end
 self.level.Text="LEVEL "..level.."   /   "..(data.coins or 0).." COINS"
 self.song.Text=style.name
 self.next.Text=nextStyle and ("Next at "..nextStyle.level.."   /   "..nextStyle.name) or "All beam tiers unlocked"
 self.fill.Size=UDim2.fromScale(not nextStyle and 1 or math.clamp((data.xp or 0)/math.max(data.xpNext or 1,1),0,1),1)
 local claim=false
 for _,quest in ipairs(config.Quests or {}) do
  local state=data.quests and data.quests[quest.id]
  if state and not state.claimed and (state.progress or 0)>=quest.goal then claim=true;break end
 end
 for _,row in self.cards do
  local id=row.id
  local full,short=info[id][2],nil
  if id=="Screams" then
   full=nextStyle and "Next · "..nextStyle.name or "All beams open"
   short=nextStyle and (#nextStyle.name<=9 and full or "Next · Lv "..nextStyle.level)
  elseif id=="Style" then
   if not self.hall and (data.pveStance=="Focus" or data.pveStance=="Sweep") then
    full=data.pveStance.." equipped"
   elseif config.Gear and config.Gear.Selected then
    local gear=config.Gear.Selected(data)
    if gear then full=gear.name;short=#gear.name>15 and "Gear equipped" or gear.name end
   end
  elseif id=="Quests" then
   if self.hall then full=data.hallCard and data.hallCard.active and "Duel in progress" or "Duel or return"
   elseif claim then full="Claim reward"
   elseif data.activeQuest then full="Continue task" end
   row.detail.TextColor3=claim and not self.hall and gold or mint
  elseif id=="Map" and data.activeQuest then full="Find objective"
  elseif id=="Settings" and hold~=nil then full=hold and "Hold controls" or "Mic controls" end
  row.full=full;row.short=short or full
  row.detail.Text=row.compact and row.short or row.full
 end
end

function Menu:Step(t,still)
 if not self.root.Visible or not self.hero.Visible or not self.bars[1].Visible then return end
 if still and self.static or not still and t<self.clock then return end
 self.clock=t+.075;self.static=still
 local phase=still and 0 or t*3.2
 for i,b in ipairs(self.bars) do
  local wave=math.abs(math.sin(phase+i*.65)*math.cos(phase*.6+i*.2))
  b.Size=UDim2.fromScale(.007,.07+.52*wave)
 end
end
return Menu
