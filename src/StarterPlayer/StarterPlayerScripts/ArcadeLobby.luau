-- Persistent buttons keep controller focus and activation stable across resizes.
local Lobby={}
Lobby.__index=Lobby
local rgb=Color3.fromRGB
local ink,white,muted,gold=rgb(8,17,37),rgb(245,250,255),rgb(184,208,235),rgb(255,208,96)
local modes={
 {"precision","Precision","Tap the lit pad",rgb(83,228,255)},
 {"chain","Chain","Repeat the pattern",rgb(194,158,255)},
 {"tempo","Tempo","Tap at the line",gold},
}
local function element(class,parent,name,color)
 local v=Instance.new(class)
 v.Name=name
 v.BorderSizePixel=0
 v.BackgroundColor3=color or ink
 v.Size=UDim2.fromScale(1,1)
 if class=="TextLabel" or class=="TextButton" then
  v.Text=""
  v.Font=Enum.Font.GothamBold
  v.TextScaled=true
 end
 if class=="TextButton" then
  v.Selectable=true
  local corner=Instance.new("UICorner")
  corner.CornerRadius=UDim.new(0,11)
  corner.Parent=v
 end
 v.Parent=parent
 return v
end
local function label(parent,name,value,color,size)
 local l=element("TextLabel",parent,name)
 l.BackgroundTransparency=1
 l.TextColor3=color;l.Text=value
 local limit=Instance.new("UITextSizeConstraint")
 limit.MinTextSize=9;limit.MaxTextSize=size;limit.Parent=l
 return l
end
local function rect(item,x,y,w,h)
 item.Position=UDim2.fromOffset(x,y)
 item.Size=UDim2.fromOffset(w,h)
end
local function motif(parent,i,tint)
 local root=element("Frame",parent,"Symbol")
 root.BackgroundTransparency=1
 local function bar(x,y,w,h,c)
  local f=element("Frame",root,"Mark",c or tint)
  f.Size=UDim2.fromScale(w/80,h/80)
  f.Position=UDim2.fromScale(x/80,y/80)
 end
 if i==1 then
  for _,x in {10,66} do
   for _,y in {10,66} do
    bar(x,y==10 and 10 or 52,4,18)
    bar(x==10 and 10 or 52,y,18,4)
   end
  end
  bar(31,31,18,18,white)
 elseif i==2 then
  for j=0,2 do
   bar(8+22*j,52-22*j,20,20,j==2 and white or tint)
   if j<2 then bar(17+22*j,39-22*j,4,11);bar(21+22*j,39-22*j,7,4) end
  end
 else
  bar(4,58,72,4,white)
  for j,y in {26,46,10,33} do bar(8+17*(j-1),y,13,10) end
 end
 return root
end

local function layout(self)
 local scale=self.host:GetAttribute("MenuScale") or 1
 local size=self.host.AbsoluteSize/scale
 local w,h=math.floor(size.X)-1,math.floor(size.Y)-1
 if w<150 or h<70 then return end
 local head=math.clamp(math.floor(h*.12),22,54)
 rect(self.reason,4,0,w-8,head-3)
 local stack=w<470 and h>=210
 local gap=math.clamp(math.floor(w/58),5,14)
 local cw=stack and w or math.floor((w-2*gap)/3)
 local ch=stack and math.floor((h-head-2*gap)/3) or h-head
 for i,card in self.cards do
  local b=card.button
  local prev=self.cards[i-1] and self.cards[i-1].button
  local after=self.cards[i+1] and self.cards[i+1].button
  b.NextSelectionLeft=not stack and prev or nil
  b.NextSelectionRight=not stack and after or nil
  b.NextSelectionDown=stack and after or nil
  b.NextSelectionUp=stack and prev or nil
  rect(b,stack and 0 or (i-1)*(cw+gap),head+(stack and (i-1)*(ch+gap) or 0),cw,ch)
  local art=stack and math.min(72,ch-12) or math.min(112,cw*.6,ch*.28)
  card.symbol.Visible=stack or ch>=158
  local side=stack and art+10 or 0
  rect(card.symbol,stack and 6 or (cw-art)/2,stack and (ch-art)/2 or ch*.09,art,art)
  local top=(not stack and card.symbol.Visible) and .42 or .04
  local zone=(1-top)*ch
  local function row(item,y,height)
   rect(item,side+4,ch*top+zone*y,cw-side-8,zone*height)
  end
  row(card.title,.01,.29);row(card.hint,.34,.23);row(card.best,.65,.23)
 end
 local bh=math.clamp(h*.16,44,60)
 local half=math.floor((w-gap)/2)
 rect(self.replay,0,h-bh,half,bh)
 rect(self.modes,half+gap,h-bh,half,bh)
 local area=h-bh-4
 local small=area<105
 self.details.Visible=not small;self.best.Visible=not small
 rect(self.status,0,0,w,area*(small and .43 or .18))
 rect(self.score,0,area*(small and .46 or .21),w,area*(small and .5 or .31))
 rect(self.details,0,area*.58,w,area*.16)
 rect(self.best,0,area*.78,w,area*.16)
end

function Lobby.new(host,selectMode,goHome)
 local self=setmetatable({host=host,cards={}},Lobby)
 self.root=element("Frame",host,"ArcadeLobby")
 self.results=element("Frame",host,"ArcadeResults")
 self.root.BackgroundTransparency=1;self.results.BackgroundTransparency=1
 self.reason=label(self.root,"ArcadeReason","",muted,17)
 for i,def in modes do
  local key,name,hint,tint=table.unpack(def)
  local button=element("TextButton",self.root,"Arcade"..name,white)
  local gradient=Instance.new("UIGradient")
  gradient.Color=ColorSequence.new(ink:Lerp(tint,.23),rgb(17,31,58))
  gradient.Rotation=78;gradient.Parent=button
  self.cards[i]={button=button,symbol=motif(button,i,tint),
   title=label(button,"Mode",name,white,29),
   hint=label(button,"How",hint,muted,17),
   best=label(button,"Best","",tint,16)}
  button.Activated:Connect(function()selectMode(key)end)
 end
 self.status=label(self.results,"ArcadeStatus","",gold,24)
 self.score=label(self.results,"ArcadeScore","",white,58)
 self.details=label(self.results,"ArcadeDetails","",muted,20)
 self.best=label(self.results,"ArcadeBest","",gold,19)
 self.replay=element("TextButton",self.results,"ArcadeReplay",gold)
 self.modes=element("TextButton",self.results,"ArcadeModes",rgb(39,68,104))
 label(self.replay,"Caption","Play again",ink,19)
 label(self.modes,"Caption","Change mode",white,19)
 self.replay.NextSelectionRight=self.modes;self.modes.NextSelectionLeft=self.replay
 self.replay.Activated:Connect(function()selectMode(self.mode)end)
 self.modes.Activated:Connect(goHome)
 local function resize()layout(self)end
 self.resize=host:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 if host.GetAttributeChangedSignal then self.scale=host:GetAttributeChangedSignal("MenuScale"):Connect(resize) end
 self:Hide();resize()
 return self
end

local function saveWarning(data)
 if data.savingAvailable==false then return "Not saved" end
 if data.savingDelayed then return "Save delayed" end
end
function Lobby:Show(data,reason)
 self.results.Visible=false;self.root.Visible=true
 local warning=saveWarning(data)
 self.reason.Text=reason or (data.testSession and "Practice  ·  Records paused" or warning and "Choose a game  ·  "..warning or "Choose a game")
 self.reason.TextColor3=(reason or warning) and gold or muted
 local career=data.records and data.records.career or {}
 for i,def in modes do
  local n=career[def[1]] or 0
  self.cards[i].best.Text=data.testSession and "Practice" or (n>0 and "Best "..n.."  ·  Play ›" or "Play  ›")
 end
 layout(self)
end
function Lobby:UpdateStatus(result,data)
 local name=self.mode
 for _,def in modes do if def[1]==self.mode then name=def[2] end end
 local summary=result.newBest and "New best!" or "Complete"
 local warning=saveWarning(data)
 if warning then summary=result.newBest and "New best · "..warning or warning end
 self.status.Text=name.."  ·  "..(result.practice and "Practice" or summary)
end
function Lobby:Results(mode,result,chart,data)
 self.mode=mode
 self.root.Visible=false;self.results.Visible=true
 self:UpdateStatus(result,data)
 self.score.Text=result.score.." / "..chart.maxScore
 self.details.Text=string.format("%d/%d hits   ·   %d perfect   ·   Best streak %d",result.hits,#chart.notes,result.perfect,result.bestStreak)
 self.best.Text=result.practice and "Records paused" or "Personal best   "..result.best
 layout(self)
end
function Lobby:Focus()
 return self.results.Visible and self.replay or self.cards[1].button
end
function Lobby:Hide()
 self.root.Visible=false;self.results.Visible=false
end
function Lobby:Destroy()
 self.resize:Disconnect()
 if self.scale then self.scale:Disconnect() end
 self.root:Destroy();self.results:Destroy()
end
return Lobby
