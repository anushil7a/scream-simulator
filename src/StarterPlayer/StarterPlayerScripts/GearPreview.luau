-- Meter readings remain local. Stance controls send only the requested name.
-- Keep the last useful percentage briefly for quiet menus.
local Preview={}
Preview.__index=Preview

function Preview.new(combat,rules)
 return setmetatable({combat=combat,rules=rules,rows={},input=.5,source="DEMO",nextUpdate=0},Preview)
end

-- Round for display only. A reading just shy of the cap is still below it.
local function percent(power)
 return power>=1 and 100 or math.min(99,math.floor(power*100+.5))
end

local function describe(self,multiplier,stance)
 local stats=self.combat.Stats(self.level,self.input,false,false,multiplier)
 if stance then self.combat.WithStance(stats,stance) end
 local dps=self.rules.ContactDps(stats.maxDps,stats.power)
 -- The protocol floors accumulated damage, not each tick's budget.
 local total=math.floor(dps*self.rules.MaxDuration+1e-7)
 local cap=stats.power>=1
 local power=cap and "100% CAP" or string.format("%d%%",percent(stats.power))
 return {power=power,cap=cap,total=total,range=stats.range,stat=string.format("%.1f DPS",dps)}
end

local function set(label,text)
 if label.Text~=text then label.Text=text end
end

local function paint(self,row)
 local before=self.current
 local after=describe(self,row.multiplier,row.starter and self.stance)
 local delta=after.total-before.total
 local gain=if before.cap and after.cap then "AT CAP"
  elseif delta==0 then "Same dmg"
  else string.format("%+d dmg",delta)
 if not (before.cap and after.cap) then gain..=" / "..self.rules.MaxDuration.."s" end
 local source=string.format("%d%% %s",percent(self.input),self.source)
 local join=row.stacked and "\n" or " · "
 set(row.meter,source..(row.stacked and "  ·  " or "\n")..gain)
 set(row.now,"NOW"..join..before.power)
 set(row.stats,before.stat)
 set(row.result,row.caption..join..after.power)
 local reach=if after.range>before.range then " · Farther" elseif after.range<before.range then " · Shorter" else ""
 set(row.estimate,after.stat..reach)
end

function Preview:Begin(level,multiplier,stance)
 table.clear(self.rows)
 self.demo=nil
 self.level=level
 self.multiplier=multiplier
 self.stance=stance
 self.current=describe(self,multiplier,self.stance)
end

-- A top-down diagram. All three rows share a single studs-to-pixels scale.
-- Sample the same taper and torso radius as the server, with no cosmetic
-- lightning outside the contact volume. This display never initiates a cast.
local function strip(parent,name,x,y,w,h,color)
 local object=Instance.new("Frame")
 object.Name=name;object.BorderSizePixel=0;object.BackgroundColor3=color
 object.Position=UDim2.fromOffset(x,y-h/2);object.Size=UDim2.fromOffset(w,h)
 object.Parent=parent
 return object
end

local function drawTargets(self)
 local demo=self.demo
 local far=self.far
 demo.toggle.Text=far and "Try a group" or "Try a distant target"
 local base,wide=demo.lines[1].stats,demo.lines[3].stats
 -- The outer pair straddle the Standard core. Stagger their depth to
 -- avoid overlapping bodies. The distant target needs Focus's extra reach.
 local offset=1+(base.width+wide.width)/4
 local targets=far and {Vector3.new(0,0,base.range*1.1)} or {
  Vector3.new(-offset,0,base.range*.26),Vector3.new(0,0,base.range*.42),Vector3.new(offset,0,base.range*.58),
 }
 for _,line in ipairs(demo.lines) do
  local count=0
  local stats=line.stats
  for i,marker in ipairs(line.targets) do
   local point=targets[i]
   marker.Visible=point~=nil
   if point then
    local hit=self.combat.InBeam(Vector3.zero,Vector3.zAxis,point,stats.range,stats.width,1,1.5)
    if hit then count+=1 end
    marker.BackgroundColor3=hit and Color3.fromRGB(88,245,209) or Color3.fromRGB(113,135,170)
    marker.Position=UDim2.fromOffset((point.Z-1)*demo.scale,22+(point.X-1)*demo.scale)
   end
  end
  local dps=self.rules.ContactDps(stats.maxDps,stats.power)
  if line.name~="Standard" and count>1 then dps/=count end
  local result=if count==0 then "Miss" else string.format("%d × %g DPS",count,math.floor(dps*10+.5)/10)
  local shape=line.name=="Focus" and "Long & narrow" or line.name=="Sweep" and "Short & wide" or "Balanced"
  line.caption.Text=shape.."  ·  "..result
 end
end

function Preview:Stances(card,button,label,action,narrow,width)
 local tile=card(narrow and 408 or 374)
 tile.Name="StanceLab";tile.BackgroundColor3=Color3.fromRGB(14,32,58)
 local title=label(tile,"PvE STANCES   ·   Full power",UDim2.new(1,-24,0,28),UDim2.fromOffset(12,3),14,Color3.fromRGB(255,216,121))
 title.Font=Enum.Font.GothamBold
 local demo={tile=tile,lines={}}
 self.demo=demo
 local units=self.combat
 for _,name in ipairs({"Standard","Focus","Sweep"}) do
  local stats=units.WithStance(units.Stats(self.level,1,false,false,self.multiplier),name)
  table.insert(demo.lines,{name=name,stats=stats,targets={}})
 end
 local scale=math.min(((width or 320)-130)/(demo.lines[2].stats.range+1.5),
  40/(4+(demo.lines[1].stats.width+demo.lines[3].stats.width)/2))
 demo.scale=scale
 demo.toggle=button(tile,"StanceTargets","",UDim2.new(1,-22,0,44),UDim2.fromOffset(11,34),function()
  if self.demo==demo then self.far=not self.far;drawTargets(self) end
 end)
 demo.toggle.TextSize=narrow and 12 or 14
 for index,line in ipairs(demo.lines) do
  local y=85+(index-1)*82
  local name,stats=line.name,line.stats
  local active=self.stance==name
  local control=button(tile,"Stance"..name,string.upper(name)..(active and "\nACTIVE" or "\nUSE"),
   UDim2.fromOffset(85,60),UDim2.fromOffset(10,y+8),function()
    if not active then action:FireServer("PvEStance",name) end
   end,active and Color3.fromRGB(18,104,100) or nil)
  control.TextSize=12
  line.caption=label(tile,"",UDim2.new(1,-115,0,34),UDim2.fromOffset(104,y),narrow and 12 or 14,Color3.fromRGB(221,236,255))
  local axis=strip(tile,"Range",104,y+56,scale*demo.lines[2].stats.range,1,Color3.fromRGB(59,79,111))
  local stage=strip(axis,"BeamPlane",0,0,scale*stats.range,44,Color3.fromRGB(12,25,44))
  stage.BackgroundTransparency=1
  local gold=Color3.fromRGB(255,205,82)
  local shaft=stats.range*units.CoreEnd
  strip(stage,"Core",0,22,shaft*scale,stats.width*scale,gold)
  local step=(stats.range-shaft)/6
  for i=0,5 do
   local diameter=2*units.CoreRadius(stats.range,stats.width,shaft+step*(i+.5))
   strip(stage,"Taper",scale*(shaft+step*i),22,step*scale,diameter*scale,gold)
  end
  line.current=strip(stage,"Current",0,22,shaft*scale*.13,stats.width*scale*.72,Color3.fromRGB(255,255,245))
  line.travel=shaft*scale*.87
  for i=1,3 do
   local body=strip(stage,"Trainer",0,22,2*scale,2*scale,gold)
   strip(body,"Visor",scale*.37,scale,scale*1.26,scale*.56,Color3.fromRGB(11,26,48))
   line.targets[i]=body
  end
 end
 drawTargets(self)
 label(tile,"Gold core hits teal targets. Focus and Sweep split damage. PvP stays Standard.",
  UDim2.new(1,-24,0,narrow and 70 or 38),UDim2.fromOffset(12,332),13,Color3.fromRGB(165,200,227))
end

function Preview:Bind(row)
 table.insert(self.rows,row)
 paint(self,row)
end

function Preview:Step(now,visible,available,power,threshold,still)
 local demo=self.demo
 if demo then
  if not visible or not demo.tile.Parent then self.demo=nil
  elseif (not still or not demo.still) and (now>=(demo.nextFrame or 0) or still) then
   demo.still=still;demo.nextFrame=now+1/24
   local phase=still and .5 or (now*.78)%1
   for _,line in ipairs(demo.lines) do
    local t=line.name=="Sweep" and 1-phase or phase
    line.current.Position=UDim2.fromOffset(t*line.travel,22-line.stats.width*demo.scale*.36)
   end
  end
 end
 if not available then
  self.last=nil
  self.lastAt=nil
 elseif self.combat.IsFinite(power) and power>=threshold and power<=1 then
  self.last=power
  self.lastAt=now
 end
 if not visible and #self.rows>0 then table.clear(self.rows) end
 if available and now<self.nextUpdate then return end
 self.nextUpdate=now+.2
 local age=self.lastAt and now-self.lastAt
 if age and age>8 then self.last=nil;self.lastAt=nil end
 local input=self.last or .5
 local source=self.last and (age<.25 and "MIC" or "LAST") or "DEMO"
 if self.input==input and self.source==source then return end
 self.input=input
 self.source=source
 if visible and #self.rows>0 then
  self.current=describe(self,self.multiplier,self.stance)
  for _,row in self.rows do paint(self,row) end
 end
end

function Preview:Destroy()
 self.demo=nil
 table.clear(self.rows)
 self.last=nil
 self.lastAt=nil
end
return Preview
