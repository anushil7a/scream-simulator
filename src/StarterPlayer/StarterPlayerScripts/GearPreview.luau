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
 return {power=power,cap=cap,total=total,stat=string.format("%.1f DPS · %.2f studs",dps,stats.range)}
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
 set(row.estimate,after.stat)
end

function Preview:Begin(level,multiplier,stance)
 table.clear(self.rows)
 self.level=level
 self.multiplier=multiplier
 self.stance=stance
 self.current=describe(self,multiplier,self.stance)
end

-- A choice for this visit only. Use the existing scroll stack and the
-- panel's own activation guard so an old card can't send a stale choice.
function Preview:Stances(card,button,label,action,narrow)
 local tile=card(narrow and 178 or 142)
 local title=label(tile,"PvE STANCE  ·  "..string.upper(self.stance),UDim2.new(1,-22,0,28),UDim2.fromOffset(11,4),14,Color3.fromRGB(250,208,104))
 title.Font=Enum.Font.GothamBold
 local help="Focus reaches 24% farther with a thin core. Sweep is 24% shorter with a wide core. Both split damage across targets. PvP stays standard."
 label(tile,help,UDim2.new(1,-22,0,narrow and 90 or 54),UDim2.fromOffset(11,30),narrow and 12 or 14)
 for index,name in ipairs({"Standard","Focus","Sweep"}) do
  local current=self.stance==name
  local control=button(tile,"Stance"..name,string.upper(name),UDim2.new(1/3,-10,0,44),
   UDim2.new((index-1)/3,5,1,-52),function()
    if not current then action:FireServer("PvEStance",name) end
   end,current and Color3.fromRGB(18,104,100) or nil)
  control.TextSize=narrow and 11 or 13
 end
end

function Preview:Bind(row)
 table.insert(self.rows,row)
 paint(self,row)
end

function Preview:Step(now,visible,available,power,threshold)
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
 table.clear(self.rows)
 self.last=nil
 self.lastAt=nil
end
return Preview
