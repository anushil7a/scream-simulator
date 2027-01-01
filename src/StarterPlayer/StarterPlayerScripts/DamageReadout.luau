local View={};View.__index=View
local W,H=150,44
local function finite(v)
 return type(v)=="number" and v==v and v>=0 and v<math.huge
end
local function formatNumber(v)
 if v>=1e9 then return string.format("%.2g",v) end
 if v%1~=0 then return string.format("%.1f",v) end
 return tostring(math.floor(v+.5))
end
-- Match only directions actually established by the committed, camera-aware
-- cue. An unqualified warning shows a footprint, never a guessed escape.
local bearings={
 ["Move right"]=0,["Move forward-right"]=-45,["Move forward"]=-90,["Move forward-left"]=-135,
 ["Move left"]=180,["Move back-left"]=135,["Move back"]=90,["Move back-right"]=45,
 ["Gap right"]=0,["Gap ahead-right"]=-45,["Gap ahead"]=-90,["Gap ahead-left"]=-135,
 ["Gap left"]=180,["Gap back-left"]=135,["Gap behind"]=90,["Gap back-right"]=45,
}
local smallCues={
 ["Step left or right"]="LEFT / RIGHT",["Step forward or back"]="FWD / BACK",
 ["Step between beats"]="USE THE GAP",["Move between rays"]="GAP IN RAYS",
 ["Leave the slabs"]="OFF SLABS",["Sidestep the drums"]="SIDESTEP",
 ["Leave the embers"]="OFF EMBERS",["Slip between spokes"]="USE THE GAP",
 ["Leave the sweep lane"]="EXIT LANE",["Avoid the kick zone"]="EXIT ZONE",
 ["Step back or aside"]="BACK / SIDE",["Step between lanes"]="USE THE GAP",
 ["Leave the circle"]="EXIT RING",["Clear both lines"]="EXIT CROSS",
 ["Find the center gap"]="CENTER GAP",["Step off the circles"]="OFF RINGS",
 ["Move forward-left"]="FWD LEFT",["Move forward-right"]="FWD RIGHT",
 ["Move back-left"]="BACK LEFT",["Move back-right"]="BACK RIGHT",
 ["Gap ahead-left"]="FWD LEFT",["Gap ahead-right"]="FWD RIGHT",
 ["Gap back-left"]="BACK LEFT",["Gap back-right"]="BACK RIGHT",
 ["Stay in the clear"]="STAY CLEAR",
}
local shapes={
 leftRight={{0,0,15,2},{8,-3,9,3,45},{8,3,9,3,-45},{-8,-3,9,3,-45},{-8,3,9,3,45}},
 arrow={{-1,0,17,3},{5,-4,12,3,45},{5,4,12,3,-45}},
 gap={{-8,0,4,20},{8,0,4,20},{0,0,4,4,45}},
 lanes={{-9,0,4,20},{0,0,4,20},{9,0,4,20}},
 spokes={{0,0,3,23},{0,0,3,23,60},{0,0,3,23,-60}},
 slabs={{-8,5,6,7},{0,0,6,7},{8,-5,6,7}},
 fan={{0,0,3,22},{-6,0,3,20,-27},{6,0,3,20,27}},
 cross={{0,0,3,24,45},{0,0,3,24,-45}},
 clear={{-5,3,10,4,45},{4,0,17,4,-48}},
 ring={{-8,0,3,9},{8,0,3,9},{0,-8,9,3},{0,8,9,3},
  {-6,-6,6,3,-45},{6,-6,6,3,45},{-6,6,6,3,45},{6,6,6,3,-45}},
 lane={{-3,0,5,20},{5,0,2,20}},
}
function View.WarningShape(cue,style)
 if cue=="Stay in the clear" then return "clear",0 end
 if cue=="Step left or right" then return "leftRight",0 end
 if cue=="Step forward or back" then return "leftRight",90 end
 if bearings[cue] then return "arrow",bearings[cue] end
 if style=="Riptide" then return "cross",0 end
 if style=="FaultLine" or style=="TremorCross" then return "cross",45 end
 if style=="GoldenFan" then return "fan",0 end
 if style=="EclipseChord" then return "spokes",0 end
 if style=="QuarryBreak" then return "slabs",0 end
 if style=="AnthemLanes" or style=="OrganFlames" then return "lanes",0 end
 if style=="TwinSirens" or style=="Syncopation" then
  return "gap",style=="Syncopation" and 90 or 0
 end
 if style=="BellCascade" or style=="TremorSlam" or style=="WooferSlam" or style=="Backdraft"
  or style=="DrumRoll" or style=="CinderTrail" then return "ring",0 end
 return "lane",0
end
local function makeThreat(gui)
 local function panel(parent,name,kind)
  local box=Instance.new(kind or "Frame")
  box.Name=name;box.BorderSizePixel=0;box.ZIndex=24
  box.Active=false;box.Interactable=false;box.Selectable=false
  box.Parent=parent
  return box
 end
 local root=panel(gui,"CounterCue")
 root.BackgroundColor3=Color3.fromRGB(13,25,44);root.BackgroundTransparency=.03
 local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,8);round.Parent=root
 local edge=Instance.new("UIStroke");edge.Thickness=1.5;edge.Parent=root
 local function line(name,y,h,font,maximum)
  local label=panel(root,name,"TextLabel")
  label.Font=font;label.TextScaled=true;label.BackgroundTransparency=1
  label.Position=UDim2.fromOffset(34,y);label.Size=UDim2.new(1,-40,0,h)
  local limit=Instance.new("UITextSizeConstraint")
  limit.MaxTextSize=maximum;limit.MinTextSize=10;limit.Parent=label
  return label
 end
 local title=line("Boss",2,14,Enum.Font.GothamBold,12)
 local track=panel(root,"BossHealth");track.BackgroundColor3=Color3.fromRGB(54,76,99)
 track.Size=UDim2.fromOffset(46,5);track.Position=UDim2.new(1,-56,0,7)
 local health=panel(track,"Health");health.BackgroundColor3=Color3.fromRGB(104,229,215)
 local call=line("Action",15,22,Enum.Font.GothamBlack,18)
 call.TextColor3=Color3.fromRGB(251,252,255)
 local clock=panel(root,"TimeLeft");clock.Position=UDim2.fromOffset(9,39)
 local mark=panel(root,"Direction");mark.BackgroundTransparency=1
 mark.Size=UDim2.fromOffset(24,24);mark.Position=UDim2.fromOffset(6,9)
 local ink={}
 for i=1,8 do
  local part=panel(mark,"Stroke");part.AnchorPoint=Vector2.new(.5,.5);ink[i]=part
 end
 return {root=root,edge=edge,title=title,track=track,health=health,call=call,clock=clock,mark=mark,ink=ink}
end
-- One 44px strip in the released utility row. Clamp against real safe-area
-- bounds; if the row is unavailable the normal zone warning stays in use.
function View:Threat(gui,boss,cue,now,menu,map,test,shortCue,tag,objective)
 local card=self.threat
 if not boss or not cue then
  if card and card.root.Visible then card.root.Visible=false end
  return false
 end
 local left,right=8,gui.AbsoluteSize.X-8
 local origin=gui.AbsolutePosition
 if menu and menu.Visible then left=math.max(left,menu.AbsolutePosition.X-origin.X+menu.AbsoluteSize.X+6) end
 if objective and objective.Visible then
  -- Hiding the notice shortcut expands the timed objective from 52 to
  -- 104 px later this frame. Reserve its expanded footprint immediately.
  left=math.max(left,objective.AbsolutePosition.X-origin.X+math.max(104,objective.AbsoluteSize.X)+8)
 end
 local function reserve(item)
  if item and item.Visible and item.AbsolutePosition.Y-origin.Y<54 then
   right=math.min(right,item.AbsolutePosition.X-origin.X-6)
  end
 end
 reserve(map);reserve(test)
 local width=math.min(268,math.floor(right-left))
 if width<124 then
  if card then card.root.Visible=false end
  return false
 end
 if not card then card=makeThreat(gui);self.threat=card end
 local x=math.clamp(math.floor((gui.AbsoluteSize.X-width)*.5),left,right-width)
 if card.x~=x or card.width~=width then
  card.x=x;card.width=width
  card.root.Size=UDim2.fromOffset(width,44);card.root.Position=UDim2.fromOffset(x,4)
 end
 local kind,rotation=View.WarningShape(cue,boss:GetAttribute("BossAttackStyle"))
 if card.kind~=kind or card.mark.Rotation~=rotation then
  card.kind=kind;card.mark.Rotation=rotation
  local tint=kind=="clear" and Color3.fromRGB(110,252,203) or Color3.fromRGB(255,155,103)
  card.edge.Color=tint;card.clock.BackgroundColor3=tint;card.title.TextColor3=tint
  for i,part in ipairs(card.ink) do
   local stroke=shapes[kind][i]
   part.Visible=stroke~=nil
   if stroke then
    part.BackgroundColor3=tint
    part.Size=UDim2.fromOffset(stroke[3],stroke[4])
    part.Position=UDim2.new(.5,stroke[1],.5,stroke[2]);part.Rotation=stroke[5] or 0
   end
  end
 end
 local hp,max=boss:GetAttribute("BossHealth"),boss:GetAttribute("BossMaxHealth")
 local known=finite(hp) and finite(max) and max>0
 local title=tag
 if known then
  if width<154 then title=string.format("%s %d",tag=="PARTY • PvE" and "PvE" or tag,math.ceil(hp))
  else title=string.format("%s   %d/%d",tag,math.ceil(hp),math.ceil(max)) end
 end
 local bar=known and width>=246
 if card.bar~=bar then
  card.bar=bar;card.track.Visible=bar
  card.title.Size=UDim2.new(1,bar and -94 or -40,0,14)
 end
 if bar and card.ratio~=hp/max then
  card.ratio=hp/max;card.health.Size=UDim2.fromScale(math.clamp(card.ratio,0,1),1)
 end
 if card.title.Text~=title then card.title.Text=title end
 local message=width<166 and smallCues[cue] or width<205 and shortCue or string.upper(cue)
 if card.call.Text~=message then card.call.Text=message end
 local start,deadline=boss:GetAttribute("BossAttackStartAt"),boss:GetAttribute("BossAttackAt")
 local valid=finite(start) and finite(deadline) and start<=now and now<deadline and deadline-start<=4
  and boss:GetAttribute("BossStateAt")==start and boss:GetAttribute("BossWindupUntil")==deadline
 card.clock.Visible=valid
 if valid then
  local length=math.max(1,math.floor((width-18)*(deadline-now)/(deadline-start)+.5))
  if card.length~=length then card.length=length;card.clock.Size=UDim2.fromOffset(length,3) end
 end
 card.root.Visible=true
 return true
end
function View.new(gui,frame,label,surface,gold,muted)
 local root=frame(gui,"DamageReadout",UDim2.fromOffset(W,H),UDim2.new())
 root.BackgroundTransparency=.05
 root.Active=false;root.Selectable=false;root.Interactable=false;root.Visible=false
 surface(root,gold)
 local header=label(root,"",UDim2.new(1,-20,0,15),UDim2.fromOffset(10,4),11,muted)
 local value=label(root,"",UDim2.new(1,-20,0,19),UDim2.fromOffset(10,19),14,gold)
 header.Name="Caption";value.Name="DamageValue";value.Font=Enum.Font.GothamBold
 for _,text in ipairs({header,value}) do
  text.TextWrapped=false;text.TextScaled=true;text.Active=false;text.Selectable=false;text.Interactable=false
  local size=Instance.new("UITextSizeConstraint");size.MinTextSize=10;size.MaxTextSize=text==header and 11 or 14;size.Parent=text
 end
 return setmetatable({root=root,header=header,value=value,enabled=true,phase=nil},View)
end
function View:Clear()
 self.phase=nil;self.root.Visible=false
 self.contact=nil;self.finished=nil;self.total=nil;self.dps=nil
end
function View:SetEnabled(enabled)
 self.enabled=enabled==true
 if not self.enabled then self:Clear() end
end
-- BeamEnd can precede the last confirmed damage pulse on a full cast.
-- Match by sequence instead of reading the previous beam's running total.
function View:Contact(sequence,amount,now)
 if not self.enabled or not finite(amount) or amount==0 then return end
 self.contact={sequence=sequence,amount=amount,at=now}
end
function View:Release(sequence)
 if self.enabled then self.finished=sequence end
end
local function describe(self,now)
 local amount=formatNumber(self.total)
 local header,value
 if self.phase=="recap" then
  header="FIGHT RECAP";value=amount.." TOTAL DAMAGE"
 elseif self.contact and self.finished==self.contact.sequence and now>=self.contact.at+1.55 then
  -- Once the projected target totals have faded, recap the cast. Do not
  -- print the same number a second time if this was the only beam.
  header="LAST BEAM"
  value=formatNumber(self.contact.amount).." DMG"
  if self.total>self.contact.amount then value..="  /  "..amount.." FIGHT" end
 else
  header="LAST 3 SECONDS";value=formatNumber(self.dps).." DPS"
 end
 if self.header.Text~=header then self.header.Text=header end
 if self.value.Text~=value then self.value.Text=value end
end
function View:Receive(phase,dps,total,now)
 if phase=="clear" then self:Clear();return end
 if not self.enabled or (phase~="active" and phase~="recap") or not finite(dps) or not finite(total) or total==0 then return end
 -- Let the recap finish only while it can be read, with a cap on stale popups.
 self.phase=phase;self.expires=now+(phase=="recap" and 12 or 13);self.left=5
 self.dps=dps;self.total=total
 if phase=="recap" then self.contact=nil;self.finished=nil end
 describe(self,now)
end
local function fits(x,y,v,origin,blocked)
 if x<8 or y<8 or x+W>v.X-8 or y+H>v.Y-8 then return false end
 for _,obstacle in ipairs(blocked) do
  if obstacle.Visible then
   local a=obstacle.AbsolutePosition-origin;local s=obstacle.AbsoluteSize
   if s.X>0 and s.Y>0 and x<a.X+s.X+5 and x+W+5>a.X and y<a.Y+s.Y+5 and y+H+5>a.Y then return false end
  end
 end
 return true
end
function View:Step(now,dt,available,gui:GuiBase2d,hud:GuiObject,tracked:GuiObject,guide:GuiObject,bossCard,...)
 if not self.phase then return end
 if now>=self.expires or (self.phase=="recap" and self.left<=0) then self:Clear();return end
 if not available then self.root.Visible=false;return end
 if self.contact and self.finished==self.contact.sequence and now>=self.contact.at+1.55 and self.header.Text~="LAST BEAM" then
  describe(self,now)
 end
 local v,origin=gui.AbsoluteSize,gui.AbsolutePosition
 local healthY=hud.AbsolutePosition.Y-origin.Y
 local questBottom=if tracked.Visible then tracked.AbsolutePosition.Y-origin.Y+tracked.AbsoluteSize.Y else 0
 local railBottom=if tracked.Visible then questBottom else healthY+hud.AbsoluteSize.Y
 local guideBottom=if guide.Visible then guide.AbsolutePosition.Y-origin.Y+guide.AbsoluteSize.Y else 0
 local blocked={hud,tracked,guide,...}
 local x,y
 local landscape=v.Y<=v.X and not (v.X>=820 and healthY>=v.Y*.45)
 if bossCard and bossCard.Visible then
  -- Position uses this frame's authored GUI coordinates, before absolute bounds settle.
  local position,size=bossCard.Position,bossCard.Size
  x=position.X.Scale*v.X+position.X.Offset+size.X.Offset+8
  y=position.Y.Scale*v.Y+position.Y.Offset+(size.Y.Offset-H)*.5
 elseif v.X>=820 and healthY>=v.Y*.45 then
  x,y=14,healthY-H-8
 elseif v.Y>v.X then
  x,y=14,math.max(160,railBottom,guideBottom)+8
 else
  -- Landscape touch controls occupy the right column unusually high on a
  -- short safe area. Use the lane beside player HP, above aim/hit feedback.
  x,y=hud.AbsolutePosition.X-origin.X+hud.AbsoluteSize.X+10,74
 end
 if landscape and not fits(x,y,v,origin,blocked) then
  -- An optional guide or Talk prompt may occupy the left-center lane.
  x=math.floor(v.X*.5+68)
 end
 if not fits(x,y,v,origin,blocked) then
  -- Full notices and other gameplay UI are always higher priority.
  x,y=v.X-W-14,math.max(80,math.min(railBottom+8,140))
  if not fits(x,y,v,origin,blocked) then self.root.Visible=false;return end
 end
 local position=UDim2.fromOffset(x,y)
 if self.root.Position~=position then self.root.Position=position end
 self.root.Visible=true
 if self.phase=="recap" then self.left-=dt end
end
return View
