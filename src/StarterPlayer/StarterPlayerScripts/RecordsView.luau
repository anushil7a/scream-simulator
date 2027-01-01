-- Read the owner's server snapshot. A missing best or time is not a zero score.
local RecordsView={}
local rgb=Color3.fromRGB
local ink,deep,blue=rgb(12,25,48),rgb(16,46,72),rgb(38,59,92)
local gold,cyan,light,muted=rgb(255,211,111),rgb(104,239,231),rgb(248,250,255),rgb(187,209,232)
local missing="—"
local offset=UDim2.fromOffset

local function number(n)
 if not n or n==0 then return "0" end
 if n<.1 then return "<0.1" end
 if n>=100000 then
  for _,unit in ipairs({{1e12,"T"},{1e9,"B"},{1e6,"M"},{1e3,"K"}}) do
   if n>=unit[1] then return (("%.1f"):format(n/unit[1]):gsub("%.0$",""))..unit[2] end
  end
 end
 local text=("%.1f"):format(n):gsub("%.0$","")
 return (text:gsub("^(%d+)(%d%d%d)","%1,%2"))
end

local function time(ms)
 if not ms then return missing end
 if ms>=1e8 then return number(ms/1000).." s" end
 return ("%.3f s"):format(ms/1000)
end

local function target(s,hall,paused)
 if paused then return "Return to normal play to set records." end
 if not s.connects then
  return hall and "Hit a rival past the cyan line." or "Deal damage to a Rookie in training."
 end
 if not hall and not s.trainerWins then return "Defeat a Rookie at the training court." end
 if not s.dodges then return "Dodge an incoming attack." end
 if s.best then return "Beat "..number(s.best).." damage in one cast." end
 return "Keep a beam on a moving target."
end

function RecordsView.Draw(data,ui)
 local career=ui.scope=="career"
 local records=data.records
 local s=records and records[career and "career" or "visit"]
 local width=math.floor(ui.width)-8 -- matches the scrolling card's right gutter
 local wide=width>=520
 local small=width<360
 local function text(parent,name,value,x,y,w,h,size,color,align)
  local t=ui.label(parent,value,offset(w,h),offset(x,y),size,color)
  t.Name=name
  t.TextXAlignment=align or Enum.TextXAlignment.Center
  t.Font=Enum.Font.GothamBold
  t.TextWrapped=false
  t.TextScaled=true
  local fit=Instance.new("UITextSizeConstraint")
  fit.MinTextSize=12
  fit.MaxTextSize=size
  fit.Parent=t
  return t
 end
 local function bar(parent,name,x,y,w,h,color)
  return ui.frame(parent,name,offset(w,h),offset(x,y),color)
 end
 local status=data.testSession and "Test mode · Tracking paused"
  or data.savingAvailable==false and "Local only · Not saved"
  or data.savingDelayed and "Save delayed · Retrying"
  or "Only visible to you"
 local tabs=ui.card(wide and 54 or 76)
 tabs.Name="RecordsScopes"
 tabs.LayoutOrder=1
 tabs.BackgroundColor3=ink
 local tabWidth=wide and math.min(160,math.floor(width*.23)) or math.floor((width-20)/2)
 local function tab(name,title,scope,x,selected)
  local b=ui.button(tabs,name,title,offset(tabWidth,44),offset(x,5),function()
   ui.choose(scope)
  end,selected and rgb(14,103,111) or blue)
  b.TextSize=wide and 16 or 14
  if selected then bar(b,"SelectedScope",12,37,tabWidth-24,3,gold) end
  return b
 end
 local visit=tab("RecordsVisit","This visit","visit",6,not career)
 local history=tab("RecordsCareer","Career","career",14+tabWidth,career)
 visit.NextSelectionRight=history
 history.NextSelectionLeft=visit
 local first=career and history or visit
 local inset=wide and 2*tabWidth+22 or 6
 text(tabs,"RecordsStatus",status,inset,wide and 14 or 51,width-inset-6,wide and 26 or 20,wide and 14 or 12,
  (data.testSession or data.savingAvailable==false or data.savingDelayed) and gold or muted)

 -- Real, selectable sections let a controller scroll without fake buttons.
 local previous=first
 local order=1
 local function section(name,height,color)
  order+=1
  local box=ui.card(height)
  box.Name="Records"..name
  box.LayoutOrder=order
  box.BackgroundColor3=color
  box.Selectable=true
  box.NextSelectionUp=previous
  if previous==first then
   visit.NextSelectionDown=box
   history.NextSelectionDown=box
  else
   previous.NextSelectionDown=box
  end
  previous=box
  return box
 end
 if not s then
  text(section("Loading",56,deep),"Pending","Waiting for your records…",8,8,width-16,40,15,light)
  return first
 end

 local hero=section("Damage",wide and 80 or 68,deep)
 local mid=math.floor(width/2)
 local function headline(key,title,value,x,color)
  text(hero,key.."Title",title,x,6,mid-26,21,wide and 15 or 12,muted)
  text(hero,key,value and number(value) or missing,x,27,mid-26,wide and 46 or 34,wide and 34 or 24,color)
 end
 headline("BestCast",small and "BEST DAMAGE" or "BEST CAST DAMAGE",s.best,5,gold)
 headline("TotalDamage","TOTAL DAMAGE",s.damage,mid+21,cyan)
 -- A fixed tuning mark separates the two values. It never represents a score.
 for i,h in ipairs({8,18,32,18,8}) do
  bar(hero,"Pulse"..i,mid-2+(i-3)*6,(hero.Size.Y.Offset-h)/2,4,h,i==3 and gold or cyan)
 end

 local casts,connected=s.casts or 0,s.connects or 0
 local ratio=casts>0 and connected/casts or 0
 local percent=missing
 if casts>0 then
  percent=ratio>0 and ratio<.01 and "<1%" or ratio<1 and ratio>.99 and ">99%" or math.round(100*ratio).."%"
 end
 local contact=section("Contact",76,ink)
 local detail=casts>0 and (number(connected).." of "..number(casts).." casts") or "No casts yet"
 text(contact,"ContactTitle","CASTS WITH DAMAGE",12,7,width-94,20,wide and 15 or 12,cyan,Enum.TextXAlignment.Left)
 text(contact,"ContactCount",detail,12,29,width-24,19,wide and 15 or 13,light,Enum.TextXAlignment.Left)
 text(contact,"ContactRate",percent,width-80,6,68,22,18,gold,Enum.TextXAlignment.Right)
 local rail=bar(contact,"ContactTrack",12,56,width-24,7,blue)
 if ratio>0 then bar(rail,"ContactFill",0,0,math.max(1,(width-24)*ratio),7,cyan) end

 local function metric(box,key,title,value,index,columns,y,color)
  local cell=math.floor((width-12)/columns)
  local x=6+cell*index
  text(box,key.."Title",title,x+2,y,cell-4,19,small and 12 or 14,muted)
  text(box,key,value,x+2,y+19,cell-4,27,wide and 22 or 18,color or light)
 end
 local single=width>=660
 local combat=section("Combat",single and 62 or 118,deep)
 local counters={{"dodges","Dodges"},{"trainerWins","Trainer wins"},{"bossWins","Boss wins"},
  {"pvpWins","PvP wins"},{"assists","Assists"},{"duels","Duels"}}
 for i,entry in ipairs(counters) do
  local key=entry[1]
  metric(combat,key,entry[2],s[key] and number(s[key]) or missing,
   single and i-1 or (i-1)%3,single and 6 or 3,single and 8 or i<=3 and 7 or 63)
 end
 if not single then bar(combat,"Rule",16,58,width-32,1,blue) end

 local arcade=section("Arcade",84,ink)
 text(arcade,"ArcadeTitle","BEAM ARCADE  ·  High scores",8,5,width-16,20,14,cyan)
 for i,gameMode in ipairs({{"precision","Precision"},{"chain","Chain"},{"tempo","Tempo"}}) do
  local score=s[gameMode[1]]
  metric(arcade,gameMode[1],gameMode[2],score and number(score) or missing,i-1,3,29,gold)
 end

 local duels=section("Duels",84,deep)
 text(duels,"DuelTitle",s.duels and "HALL DUELS" or "HALL DUELS  ·  No matches yet",8,5,width-16,20,14,cyan)
 local wins,draws=s.duelWins or 0,s.duelDraws or 0
 metric(duels,"DuelWins","Wins",s.duels and number(wins) or missing,0,3,29,gold)
 metric(duels,"DuelDraws","Draws",s.duels and number(draws) or missing,1,3,29)
 metric(duels,"DuelLosses","Losses",s.duels and number(s.duels-wins-draws) or missing,2,3,29)

 local dash=section("Dash",84,ink)
 local dashTitle=(s.dashStandard or s.dashBoosted) and "BOARDWALK DASH  ·  Best times" or "BOARDWALK DASH  ·  No finishes yet"
 text(dash,"DashTitle",dashTitle,8,5,width-16,20,small and 12 or 14,cyan)
 metric(dash,"dashStandard","Standard",time(s.dashStandard),0,2,29,gold)
 metric(dash,"dashBoosted","Boosted",time(s.dashBoosted),1,2,29,gold)

 local goal=section("Next",career and 110 or 86,deep)
 text(goal,"NextTitle",data.testSession and "REAL RECORDS ONLY" or "NEXT TARGET",10,6,width-20,19,13,gold)
 text(goal,"NextTarget",target(s,ui.hall,data.testSession),8,26,width-16,30,wide and 17 or 14,light)
 text(goal,"WinNote",small and "Only credited KOs count as wins." or "Only credited KOs count toward trainer, boss and PvP wins.",6,56,width-12,22,13,muted)
 if career then
  text(goal,"CareerNote","Career tracking starts with this update.",6,79,width-12,24,13,muted)
 end
 return first
end

return RecordsView
