-- A visit-local layout. The existing health, damage and progress owners
-- keep running, so a collapse never creates a second source of combat state.
local Fold={}
Fold.__index=Fold
local names={
 garden="Garden",beach="Beach",delivery="Coffee",sprint="Dash",arena="Underdog",
 crowd="Crowd",dodge="Evade",arena_assist="Assist",practice_beams="Practice",
}
function Fold.Objective(data,config,academy,trackedText)
 if config.ResonanceLayout then return nil end
 local guide=academy.guideSelection
 local showRoute=guide and academy.guideTarget and (not academy.hideQuestHUD or guide.kind~="quest")
 local q=not academy.hideQuestHUD and data.activeQuest and config.GetQuest(data.activeQuest)
 if showRoute and academy.guide:GetStatus(true)=="Jump the chain" then
  local timer=data.questTime or 0
  return timer>0 and string.format("Water kills · %ds",math.ceil(timer)) or "Chain · Water kills"
 end
 if q then
  local progress=(data.quests or {})[q.id]
  local time=data.questTime or 0
  local clock=time>0 and string.format("   %ds",math.ceil(time)) or ""
  if q.id=="delivery" and data.questStep then
   local stop=data.questStep:match("^Deliver to the (.+)")
   if stop then
    local short=stop=="end of the timber pier" and "Pier end" or stop=="coastal music stop" and "Music stop" or stop
    return short..clock
   end
  end
  if q.id=="nick" and data.questStep and data.questStep~="" then
   local step=data.questStep:gsub("^Find balls","Balls"):gsub("^Dribble gates","Gates"):gsub("^Moving targets","Targets")
   return step..clock
  end
  return string.format("%s   %d/%d%s",names[q.id] or "Quest",progress and progress.progress or 0,q.goal,clock)
 end
 if showRoute then
  local status,_,bearing,step=academy.guide:GetStatus(true)
  if status=="Arrived" then return "Guide · Arrived" end
  if status=="Route unavailable" then return step or "Route unavailable" end
  if status=="Follow the markers" then return step or (bearing and "Guide · "..bearing) or "Follow markers" end
  return status~="" and status or "Guide"
 end
 if academy.hideQuestHUD or data.inWarZone or not trackedText or trackedText=="" then return nil end
 if academy.idleOffer=="retry" then return "Retry Nick" end
 if academy.walkupCue then return academy.walkupCue end
 if academy.idleOffer then return trackedText:match("[^\n]+$") end
 return string.format("%s · %d/3 fighters",data.training or "Rookie",(data.combatChallenges or {}).fighters or 0)
end

local function ink(parent,name,x,y,w,h,color)
 local f=Instance.new("Frame")
 f.Name=name;f.BackgroundColor3=color;f.BorderSizePixel=0
 f.Size=UDim2.fromOffset(w,h);f.Position=UDim2.fromOffset(x,y)
 f.Active=false;f.Interactable=false;f.Selectable=false
 f.Parent=parent
 return f
end
function Fold.new(hud,button,toggle)
 local self=setmetatable({hud=hud},Fold)
 local tap=button(hud,"HudSize","",UDim2.fromScale(1,1),UDim2.new(),toggle)
 tap.BackgroundTransparency=1;tap.AutoButtonColor=false;tap.ZIndex=3
 self.button=tap
 local plate=ink(tap,"FoldHandle",0,0,26,22,Color3.fromRGB(30,68,100))
 plate.Position=UDim2.new(1,-33,0,6)
 local rounding=Instance.new("UICorner");rounding.CornerRadius=UDim.new(0,7);rounding.Parent=plate
 self.plate=plate
 for _,side in {-1,1} do
  local bar=ink(plate,"Chevron",side<0 and 5 or 12,10,9,3,Color3.fromRGB(121,246,250))
  bar.Rotation=side*37
 end
 local line=Instance.new("TextLabel")
 line.Name="ObjectiveSummary";line.BackgroundTransparency=1;line.Text=""
 line.TextColor3=Color3.fromRGB(255,222,144);line.TextXAlignment=Enum.TextXAlignment.Left
 line.TextWrapped=false;line.TextTruncate=Enum.TextTruncate.AtEnd
 line.TextSize=12;line.Font=Enum.Font.GothamBold
 line.Position=UDim2.fromOffset(10,28);line.Size=UDim2.new(1,-52,0,15)
 line.Visible=false;line.Active=false;line.Interactable=false;line.Selectable=false
 line.Parent=hud;self.summary=line
 local warning=Instance.new("TextLabel")
 warning.Name="SaveWarning";warning.BackgroundTransparency=1;warning.Text=""
 warning.TextColor3=Color3.fromRGB(255,183,141);warning.TextXAlignment=Enum.TextXAlignment.Left
 warning.Font=Enum.Font.GothamBold;warning.TextScaled=true
 warning.Position=UDim2.fromOffset(10,43);warning.Size=UDim2.new(1,-20,0,14)
 warning.Visible=false;warning.Active=false;warning.Interactable=false;warning.Selectable=false
 warning.Parent=hud;self.warning=warning
 return self
end

-- Called after the ordinary responsive layout, including when restoring it.
function Fold:Layout(folded,viewport,touch)
 local h=self.hud
 for _,v in {h.LevelBadge,h.CoinValue,h.XPTrack,h.Experience,h.AcademyIcon_progress} do v.Visible=not folded end
 self.plate.Rotation=folded and 180 or 0
 h.AcademyIcon_health.Visible=true
 self.summary.Visible=folded
 self.warning.Visible=false
 if not folded then
  self.plate.Position=UDim2.new(1,-33,0,5)
  h.CoinValue.Size=UDim2.new(1,-h.CoinValue.Position.X.Offset-40,0,h.CoinValue.Size.Y.Offset)
  h.CoinValue.TextScaled=true
  h.HealthValue.TextSize=14
  return
 end
 local width=math.min(h.Size.X.Offset,218)
 -- Leave the reticle in a clear vertical lane on short split-screen views.
 local tiny=touch and viewport and viewport.X<448 and viewport.X>viewport.Y
 self.tiny=tiny==true
 if tiny then width=math.min(width,math.floor(viewport.X*.5)-34) end
 local bottom=h.Position.Y.Scale==1
 h.Size=UDim2.fromOffset(width,48)
 if bottom then h.Position=UDim2.new(0,h.Position.X.Offset,1,-62) end
 self.plate.Position=UDim2.new(1,-33,0,tiny and 2 or 13)
 self.summary.Position=UDim2.fromOffset(10,28)
 self.summary.Size=UDim2.new(1,tiny and -18 or -52,0,15)
 self.summary.TextScaled=self.tiny
 self.warning.Position=UDim2.fromOffset(10,43)
 h.AcademyIcon_health.Position=UDim2.fromOffset(9,9)
 local narrow=width<210
 local start=narrow and 8 or 23
 h.AcademyIcon_health.Visible=not narrow
 h.HealthValue.Position=UDim2.fromOffset(start,5)
 h.HealthValue.Size=UDim2.fromOffset(56,18);h.HealthValue.TextSize=12
 h.IncomingBeamHit.Position=UDim2.fromOffset(start+58,5)
 h.IncomingBeamHit.Size=UDim2.new(1,-(start+95),0,18);h.IncomingBeamHit.TextSize=11
 h.HealthTrack.Position=UDim2.fromOffset(10,23)
 h.HealthTrack.Size=UDim2.new(1,-50,0,5)
 if tiny then
  h.IncomingBeamHit.Position=UDim2.fromOffset(8,28)
  h.IncomingBeamHit.Size=UDim2.new(1,-16,0,14)
 end
end
function Fold:Step(text,warning)
 local value=text or ""
 if value~=self.summary.Text then self.summary.Text=value end
 local show=warning~=nil and warning~=""
 local h=self.hud
 local offset=self.tiny and h.IncomingBeamHit.Visible and 14 or 0
 if self.tiny and self.summary.Position.Y.Offset~=28+offset then
  self.summary.Position=UDim2.fromOffset(10,28+offset)
  self.warning.Position=UDim2.fromOffset(10,43+offset)
 end
 if self.tiny and show then
  warning=warning:match("^[^ ·]+") or warning
  if warning=="SAVE" then warning="SAVE DELAYED" end
 end
 if self.warning.Visible~=show then self.warning.Visible=show end
 local height=(show and 60 or 48)+offset
 if h.Size.Y.Offset~=height then
  h.Size=UDim2.fromOffset(h.Size.X.Offset,height)
 end
 if show and self.warning.Text~=warning then self.warning.Text=warning end
end
return Fold
