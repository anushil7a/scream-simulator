-- Presentation only. Each control keeps its native hit area, callbacks, input
-- bindings and authoritative label. Listeners die with their owning button.
local Buttons={}
local Tween=game:GetService("TweenService")
local rgb=Color3.fromRGB
local white=rgb(250,253,255)
local cyan=rgb(102,231,255)
local gold=rgb(255,211,110)
local ink=rgb(13,27,54)
local subdued=rgb(166,187,210)
local palette={
 ShopToggle={rgb(255,202,97),ink}, PassesToggle={rgb(79,56,31),gold},
 GuideTraining={rgb(22,78,98),rgb(117,250,219)},
 Dodge={rgb(32,68,129),cyan},Sprint={rgb(25,60,105),rgb(99,245,212)},
 DailyGift={rgb(109,57,149),gold},InviteFriend={rgb(21,77,97),rgb(113,246,220)},
 Talk={rgb(36,65,95),gold},QuestsToggle={rgb(35,64,111),rgb(173,211,255)},
 MiniMap={rgb(26,47,71),rgb(129,225,248)},TestToggle={rgb(34,46,63),subdued},
}
local destinations={Style=true,Quests=true,Screams=true,Shop=true,Map=true,Settings=true}
local pressTime=TweenInfo.new(.065,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local releaseTime=TweenInfo.new(.13,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local function passive(o)
 o.Active=false;o.Interactable=false;o.Selectable=false;o.BorderSizePixel=0
 return o
end

-- Artwork is fitted inside an existing face. At small widths the action and
-- key take priority. Neither the stamina rail nor the meter is reparented.
local function symbol(root,kind,tint)
 local icon=passive(Instance.new("Frame"))
 icon.Name="ActionGlyph";icon.BackgroundTransparency=1
 icon.Size=UDim2.fromOffset(20,20);icon.AnchorPoint=Vector2.new(.5,.5);icon.Parent=root
 local function line(x,y,w,h,a,c)
  local f=passive(Instance.new("Frame"))
  f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromOffset(x,y)
  f.Size=UDim2.fromOffset(w,h);f.Rotation=a or 0;f.BackgroundColor3=c or tint
  f.Name="Stroke";f.Parent=icon
 end
 if kind=="Dodge" then
  for i,x in {7,14} do
   local color=i==1 and tint or white
   line(x,6,11,3,46,color);line(x,14,11,3,-46,color)
  end
 elseif kind=="Sprint" then
  line(12,5,5,11,32);line(10,10,12,3,-7,white);line(9,15,5,11,32,white)
  line(3,6,5,2);line(2,10,4,2)
 elseif kind=="GuideTraining" then
  line(10,10,17,3,-45)
  line(12,4,10,3,0);line(16,8,3,10,0)
 elseif kind=="ShopToggle" then
  for i,h in {6,12,18,10,5} do line(i*4-2,10,2,h,10) end
 elseif kind=="PassesToggle" then
  line(10,10,18,11,-12);line(14,9,2,11,-12,rgb(108,73,29))
  line(8,10,5,5,33,ink)
 end
 return icon
end

local function actionFace(b,kind,colors)
 local root=passive(Instance.new("Frame"))
 root.Name="KeyFace";root.BackgroundTransparency=1;root.Size=UDim2.fromScale(1,1);root.Parent=b
 local icon=symbol(root,kind,colors[2])
 local text=passive(Instance.new("TextLabel"))
 text.Name="Caption";text.BackgroundTransparency=1;text.Font=Enum.Font.GothamBold
 text.TextColor3=kind=="ShopToggle" and ink or kind=="PassesToggle" and gold or white
 text.TextScaled=true;text.Parent=root
 local limit=Instance.new("UITextSizeConstraint")
 limit.MinTextSize=9;limit.MaxTextSize=14;limit.Parent=text
 local key=passive(Instance.new("TextLabel"))
 key.Name="Binding";key.BackgroundColor3=ink;key.BackgroundTransparency=.12
 key.TextColor3=colors[2];key.TextSize=10;key.Font=Enum.Font.GothamBold
 key.Visible=false;key.Parent=root
 local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,4);round.Parent=key
 local function layout()
  local w,h=b.AbsoluteSize.X,b.AbsoluteSize.Y
  if w<1 or h<1 then return end
  local sprint=kind=="Sprint"
  local label=b.Text
  local binding=label:match("%[([^%]]+)%]$")
  local main=label:gsub("%s*%[[^%]]+%]$","")
  local cap=binding and (binding=="SHIFT" and 37 or #binding>2 and 34 or 18) or 0
  local top=kind=="ShopToggle" or kind=="PassesToggle"
  if w<62 and label=="DISMOUNT" then label="GET\nOFF" end
  if w<62 then label=label:gsub("^DODGE ×","DODGE\n×") end
  local status=label:find("\n",1,true)~=nil
  local showKey=binding and not top and not status and w>=cap+70
  local inset=showKey and cap+10 or 4
  -- The jump/landing prompts and dismount binding must stay intact.
  local canDraw=not status and (not top or h>=43 and not binding)
   and (top or (w-inset>=(sprint and 92 or 66) and main~="DISMOUNT"))
  local stack=top and canDraw
  local left=canDraw and not stack and 28 or 4
  local y=stack and 22 or 1
  local usable=h-y-(sprint and 8 or 3)
  icon.Visible=canDraw
  icon.Position=stack and UDim2.new(.5,0,0,12) or UDim2.new(0,16,.5,sprint and -3 or -1)
  key.Visible=showKey==true
  if showKey then
   key.Size=UDim2.fromOffset(cap,17)
   key.Position=UDim2.new(1,-cap-6,.5,sprint and -12 or -9)
   key.Text=binding
  end
  limit.MaxTextSize=status and 12 or top and 13 or 14
  text.Position=UDim2.fromOffset(left,y)
  text.Size=UDim2.fromOffset(math.max(1,w-left-inset),math.max(1,usable))
  text.Text=showKey and main or label
  b.TextTransparency=1
 end
 b:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 b:GetPropertyChangedSignal("Text"):Connect(layout)
 layout()
 return icon
end

local function mount(b,feedback)
 if not b.Parent then return end
 local kind=b.Name
 local home=b.Parent.Name=="Backstage"
 local tab=b.Parent.Name=="Menu" and destinations[kind]
 local nav=tab or home and destinations[kind:sub(5)]
 local handle=kind=="HudSize" and b:FindFirstChild("FoldHandle")
 local target=handle or b
 if not handle and (b.BackgroundTransparency==1 or not b.Interactable) then return end
 local colors=palette[kind]
 local accent=colors and colors[2] or cyan
 local icon
 if colors then
  b.BackgroundColor3=colors[1]
  if kind=="ShopToggle" or kind=="PassesToggle" or kind=="Dodge" or kind=="Sprint" or kind=="GuideTraining" then
   local old=b:FindFirstChild("StoreSignal")
   if old then old.Visible=false end
   icon=actionFace(b,kind,colors)
  end
 end
 if kind=="ShopToggle" then accent=gold end
 local edge=target:FindFirstChildOfClass("UIStroke")
 local cast=kind=="Cast"
 if not edge then
  edge=Instance.new("UIStroke")
  edge.Name="ButtonEdge";edge.Parent=target
 end
 edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 if not cast then edge.Color=accent end
 local base=cast and .16 or colors and .32 or nav and .65 or .79
 local weight=cast and 1.5 or colors and 1.3 or 1
 if not home and not handle then
  local shade=b:FindFirstChildOfClass("UIGradient")
  if not shade then
   shade=Instance.new("UIGradient")
   shade.Name="FaceShade";shade.Parent=b
  end
  if colors or cast or tab or shade.Name=="FaceShade" then
   local stop=ColorSequenceKeypoint.new
   shade.Color=ColorSequence.new({stop(0,white),stop(.55,rgb(242,245,253)),
    stop(.89,rgb(206,219,246)),stop(.9,rgb(162,179,210)),stop(1,rgb(137,161,202))})
   shade.Rotation=90
  end
 end
 local selected=false
 local animation
 local scale
 local artTween
 local illustration=home and b:FindFirstChild("Illustration")
 if illustration then
  scale=Instance.new("UIScale")
  scale.Scale=1;scale.Parent=illustration
 end
 local last="idle"
 edge.Transparency=base;edge.Thickness=weight
 local function change()
  local state=b.GuiState
  local blocked=not b.Active or not b.Interactable or not b.Visible
  local mode=blocked and "disabled" or state==Enum.GuiState.Press and "down"
   or selected and "focus" or state==Enum.GuiState.Hover and "hover" or "idle"
  if mode==last then return end
  local prior=last;last=mode
  local down=mode=="down"
  local lit=down or mode=="hover" or mode=="focus"
  local thickness=down and 2.5 or lit and 2 or weight
  local alpha=blocked and .96 or lit and 0 or base
  if not cast then edge.Color=down and gold or mode=="focus" and white or accent end
  if animation then animation:Cancel();animation=nil end
  local still=feedback.reduced()
  if still or blocked then
   edge.Thickness=thickness;edge.Transparency=alpha
  else
   animation=Tween:Create(edge,down and pressTime or releaseTime,{Thickness=thickness,Transparency=alpha})
   animation:Play()
  end
  if icon then icon.Rotation=not still and down and -9 or 0 end
  -- Enlarge only the artwork. Moving the hitbox under a stationary cursor
  -- can cause repeated hover sounds and interfere with scrolling on touch.
  if scale then
   if artTween then artTween:Cancel();artTween=nil end
   if still or blocked then scale.Scale=1
   else
    artTween=Tween:Create(scale,down and pressTime or releaseTime,{Scale=down and .91 or lit and 1.08 or 1})
    artTween:Play()
   end
  end
  if nav and (mode=="hover" or mode=="focus") and prior=="idle" then
   local menu=b:FindFirstAncestor("Menu")
   if menu and menu.Visible and b.Parent.Visible then feedback.focus(kind) end
  end
 end
 b:GetPropertyChangedSignal("GuiState"):Connect(change)
 b:GetPropertyChangedSignal("Active"):Connect(change)
 b:GetPropertyChangedSignal("Interactable"):Connect(change)
 b:GetPropertyChangedSignal("Visible"):Connect(change)
 b.SelectionGained:Connect(function() selected=true;change() end)
 b.SelectionLost:Connect(function() selected=false;change() end)
 change()
end

function Buttons.Style(b,feedback)
 -- Let the factory finish installing the individual art and state owners first.
 task.defer(mount,b,feedback)
end
return Buttons
