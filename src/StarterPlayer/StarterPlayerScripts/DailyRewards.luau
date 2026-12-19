-- Client presentation only. Both claim routes resolve the date and reward on the server.
local Daily={}
local rgb=Color3.fromRGB
local dark,white,gold,mint=rgb(22,26,47),rgb(255,251,237),rgb(255,207,83),rgb(111,241,212)
local violet,sky=rgb(105,56,146),rgb(133,208,255)
local function center(l)
 l.TextXAlignment=Enum.TextXAlignment.Center;l.Font=Enum.Font.GothamBold
 return l
end
local function block(parent,name,x,y,w,h,color,radius)
 local f=Instance.new("Frame")
 f.Name=name;f.AnchorPoint=Vector2.new(.5,.5);f.BorderSizePixel=0;f.BackgroundColor3=color
 f.Size=UDim2.fromOffset(w,h);f.Position=UDim2.new(.5,x,.5,y)
 if radius then local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,radius);c.Parent=f end
 f.Parent=parent;return f
end
local function stroke(f,color,size)
 local s=Instance.new("UIStroke");s.Color=color;s.Thickness=size;s.Parent=f
end
local function chest(parent,y,gift)
 block(parent,"Case",0,y+2,32,22,dark,4)
 block(parent,"Box",0,y+4,27,13,gift and rgb(235,71,112) or violet,2)
 block(parent,"Lid",0,y-5,32,8,gold,3)
 block(parent,"Stripe",0,y+1,6,20,gold)
 block(parent,"Clasp",0,y+1,7,7,dark,2)
 block(parent,"Jewel",0,y+1,4,4,mint).Rotation=45
 if gift then
  for _,side in {-1,1} do block(parent,"Bow",side*5,y-11,11,6,gold,3).Rotation=side*-30 end
 end
end
function Daily.Launcher(gui,button,frame,label,open)
 local gift=button(gui,"DailyGift","",UDim2.fromOffset(64,52),UDim2.new(),open,violet)
 gift.Visible=false
 stroke(gift,gold,2);chest(gift,-7,true)
 local text=center(label(gift,"DAILY",UDim2.new(1,0,0,16),UDim2.new(0,0,1,-18),12,white));text.Name="Caption"
 return gift
end
function Daily.Position(gift,size,map,test,visible,pad,remotes,hallActions)
 local mode=remotes:GetAttribute("DailySignalMode")
 gift.Visible=visible and size.X>=310 and (mode=="local" or mode=="QA")
 if not gift.Visible then return end
 local edge,bottom=14,70
 for _,control in {map,test} do
  if control and control.Visible then
   bottom=math.max(bottom,control.Position.Y.Offset+control.Size.Y.Offset+10)
   if control.Position.Y.Offset<64 then edge=math.max(edge,-control.Position.X.Offset+9) end
  end
 end
 local x=size.X-edge-64
 local y=12
 -- Beside Test, the gift hides the Rally Point directions on landscape phones.
 -- The stock Jump dock can disappear, moving Cast back into the right column.
 local actionTop=hallActions and size.Y*hallActions.Y.Scale+hallActions.Y.Offset
 if x<272 or (actionTop and size.X>size.Y and size.Y<540 and bottom+52+8<=actionTop) then
  x=size.X-78;y=bottom
 end
 if y+52>size.Y then gift.Visible=false;return end
 gift.Position=UDim2.fromOffset(x,y)
 gift.Caption.Text=pad and "UP DAILY" or "DAILY"
end
function Daily.Draw(content,frame,label,button,rules,day,p,remotes,action,data,maxLevel,size)
 local tier,index,claimed=rules.Status(day,p:GetAttribute("StagedDailySignalDay"),p:GetAttribute("DailySignalStreak"))
 local mode=remotes:GetAttribute("DailySignalMode")
 local capped=data.level>=maxLevel
 local coins,xp=rules.Reward(tier,index,capped)
 local status
 if mode~="local" and mode~="QA" then status="Daily claims are unavailable here."
 elseif claimed then status="Collected today! Next reward at 00:00 UTC."
 elseif data.testSession then status="Exit test mode to claim."
 elseif mode=="QA" and (not data.savingAvailable or data.savingDelayed) then status="Waiting for an active save."
 elseif xp==0 and coins>0 and data.coins>=1000000000 then status="Make room in your coin wallet." end
 local narrow=size.X<530
 local compact=size.Y<410 and not narrow
 local board=frame(content,"DailyBoard",UDim2.new(1,-8,0,narrow and 420 or compact and 116 or 264),UDim2.new(),dark)
 local columns=narrow and 2 or compact and 8 or 4
 local row=compact and 82 or narrow and 94 or 110
 local heading=center(label(board,"TIER "..tier.."   /   DAY "..index.." OF 7",UDim2.new(1,0,0,32),UDim2.new(),16,mint))
 heading.Name="Streak"
 for i=1,7 do
  local c,x=rules.Reward(tier,i,capped)
  local taken=i<index or i==index and claimed
  local active=i==index and not claimed
  local prize=i==7
  local cell=frame(board,"Day"..i,UDim2.new((prize and 2 or 1)/columns,-10,0,row-10),
   UDim2.new(((i-1)%columns)/columns,5,0,34+math.floor((i-1)/columns)*row),
   taken and rgb(38,76,79) or prize and violet or active and rgb(43,94,125) or rgb(47,48,80))
  if active or prize then stroke(cell,active and mint or gold,2) end
  center(label(cell,taken and "GOT IT" or prize and "DAY 7 CHEST" or "DAY "..i,UDim2.new(1,0,0,21),UDim2.new(),compact and 11 or 13,taken and mint or white))
  if prize then chest(cell,0,false)
  elseif x>0 then
   local gem=block(cell,"Gem",0,0,21,21,rgb(104,103,226),4);gem.Rotation=45;stroke(gem,sky,2)
   center(label(cell,"XP",UDim2.new(1,0,0,22),UDim2.new(0,0,.5,-11),12,white))
  else
   local coin=block(cell,"Coin",0,0,26,26,gold,18);stroke(coin,rgb(217,128,28),2)
   block(coin,"Stamp",0,0,10,10,rgb(224,138,28),2).Rotation=45
  end
  local value=c>0 and "+"..c..(x>0 and (compact and " C / +" or " coins  +")..x.." XP" or "") or "+"..x.." XP"
  center(label(cell,value,UDim2.new(1,-2,0,22),UDim2.new(0,1,1,-24),compact and 11 or 15,x>0 and c==0 and sky or gold))
 end
 if status then
  center(label(content,status,UDim2.new(1,-8,0,44),UDim2.new(),15,mint))
 else
  local grant=math.min(coins,1000000000-data.coins)
  local amount=grant>0 and grant.." COINS" or ""
  if xp>0 then amount..=(grant>0 and " + " or "")..xp.." XP" end
  local claim=button(content,"ClaimDailySignal","CLAIM  "..amount,UDim2.new(1,-8,0,46),UDim2.new(),function()
   action:FireServer("ClaimDailySignal")
  end,gold)
  claim.TextColor3=dark
 end
 if compact then
  center(label(content,"Claim daily by 00:00 UTC. Miss a day and restart Tier 1.",UDim2.new(1,-8,0,18),UDim2.new(),12,white))
  return
 end
 local note=tier==4 and "Max tier! Keep your streak to repeat Tier 4." or "Claim 7 days in a row to reach Tier "..(tier+1).."."
 if mode=="local" then note..=" Local session only." end
 center(label(content,note.."\nResets at 00:00 UTC. A missed day restarts Tier 1.",UDim2.new(1,-8,0,narrow and 86 or 48),UDim2.new(),13,white))
end
return Daily
