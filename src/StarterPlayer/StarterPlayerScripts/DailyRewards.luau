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
function Daily.Launcher(gui,button,_frame,label,open,inviteFriend)
 local gift=button(gui,"DailyGift","",UDim2.fromOffset(64,52),UDim2.new(),open,violet)
 gift.Visible=false
 stroke(gift,gold,2);chest(gift,-7,true)
 local text=center(label(gift,"DAILY",UDim2.new(1,0,0,16),UDim2.new(0,0,1,-18),12,white));text.Name="Caption"
 if not inviteFriend then return gift end
 local invite=button(gui,"InviteFriend","",UDim2.fromOffset(64,48),UDim2.new(),inviteFriend,rgb(22,73,90))
 invite.Visible=false
 stroke(invite,mint,2)
 -- Draw the friend glyph locally so it stays legible while textures load.
 block(invite,"Head",-5,-12,10,10,white,5)
 block(invite,"Shoulders",-5,-1,20,9,white,5)
 block(invite,"AddHorizontal",10,-9,11,3,mint,1)
 block(invite,"AddVertical",10,-9,3,11,mint,1)
 local caption=center(label(invite,"INVITE",UDim2.new(1,-2,0,16),UDim2.new(0,1,1,-18),12,white))
 caption.Name="Caption"
 local badge=Instance.new("TextLabel")
 badge.Name="ReviewBadge";badge.Size=UDim2.fromOffset(17,17)
 badge.Position=UDim2.new(1,-18,0,1);badge.ZIndex=invite.ZIndex or 1
 badge.BorderSizePixel=0;badge.BackgroundColor3=gold;badge.TextColor3=dark
 badge.Font=Enum.Font.GothamBold;badge.TextSize=12;badge.Visible=false
 local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=badge
 badge.Parent=invite
 return gift,invite
end
-- The permission check yields. Never surprise a player with a prompt after
-- leaving the HUD. Roblox alone displays recipients and sends invitations.
function Daily.Invite(state,player,social,ready,notify)
 local now=os.clock()
 if state.pending or now<(state.retry or 0) or not ready() then return end
 state.pending=true
 local ok,allowed=pcall(function() return social:CanSendGameInviteAsync(player) end)
 state.pending=false
 state.retry=os.clock()+2
 if not ready() or os.clock()-now>8 then return end
 if ok and allowed==true then
  local opened=pcall(function() social:PromptGameInvite(player) end)
  if opened then return end
 end
 notify("Friend invites are unavailable right now.",false,"friendInvite")
end
local function free(x,y,size,origin,avoid)
 if x<8 or y<6 or x+64>size.X-8 or y+48>size.Y-8 then return false end
 for _,item in avoid do
  if item.Visible then
   local a=item.AbsolutePosition
   local sx,sy=a.X-origin.X,a.Y-origin.Y
   local dims=item.AbsoluteSize
   if dims.X>0 and dims.Y>0 and sx<x+68 and x<sx+dims.X+4 and sy<y+52 and y<sy+dims.Y+4 then return false end
  end
 end
 return true
end
function Daily.Position(gift,size,map,test,visible,pad,remotes,hallActions,invite,origin,...)
 local mode=remotes:GetAttribute("DailySignalMode")
 gift.Visible=visible and size.X>=310 and (mode=="local" or mode=="QA" or mode=="Public")
 if not visible or size.X<310 then
  if invite then invite.Visible=false end
  return
 end
 local edge,bottom=14,70
 for _,control in {map,test} do
  if control and control.Visible then
   bottom=math.max(bottom,control.Position.Y.Offset+control.Size.Y.Offset+10)
   if control.Position.Y.Offset<64 then edge=math.max(edge,-control.Position.X.Offset+9) end
  end
 end
 local x=size.X-edge-64
 local y=size.X>size.Y and size.Y<=318 and 8 or 12
 -- Beside Test, the gift hides the Rally Point directions on landscape phones.
 -- The stock Jump dock can disappear, moving Cast back into the right column.
 local actionTop=hallActions and size.Y*hallActions.Y.Scale+hallActions.Y.Offset
 if x<272 or (actionTop and size.X>size.Y and size.Y<540 and bottom+52+8<=actionTop) then
  x=size.X-78;y=bottom
 end
 -- In a very short landscape viewport the command cluster can move up
 -- beside the health card. Never put a reward shortcut over a combat input.
 local avoid={map,test,...}
 if y+52>size.Y or (origin and size.X<448 and size.X>size.Y and not free(x,y,size,origin,avoid)) then
  gift.Visible=false
 end
 if gift.Visible then
  gift.Position=UDim2.fromOffset(x,y)
  gift.Caption.Text=pad and "UP DAILY" or "DAILY"
 end
 if not invite then return end
 local ix,iy=x,gift.Visible and y+60 or y
 if not free(ix,iy,size,origin,avoid) then
  -- On short screens a second row can cover Jump or Cast. Keep the
  -- social action in the top rail instead of taking a combat input.
  ix,iy=math.min(x-72,size.X-edge-64),12
  if ix<272 or not free(ix,iy,size,origin,avoid) then invite.Visible=false;return end
 end
 invite.Visible=true
 invite.Position=UDim2.fromOffset(ix,iy)
 local review=invite.ReviewBadge and invite.ReviewBadge.Visible
 invite.Caption.Text=(pad and "↓ " or "")..(review and "REVIEW" or "INVITE")
end
local function payable(rules,tier,index,data,maxLevel)
 local coins,xp=rules.Reward(tier,index,data.level>=maxLevel)
 -- Show the server's split amount for a final-level crossing, including the
 -- same four-to-one overflow exchange and wallet ceiling as DailySignalClaim.
 if data.level==maxLevel-1 and data.xpNext and data.xp then
  local earned=math.clamp(data.xpNext-data.xp,0,xp)
  coins+=math.floor((xp-earned)/4)
  xp=earned
 end
 return math.min(coins,1000000000-data.coins),xp
end
-- Size the scrolling window from the same rows used by Draw. The dedicated
-- reward screen has no tabs and does not need the other menus' reserved row.
function Daily.Metrics(size)
 local narrow=size.X<530
 local compact=not narrow and size.Y<500
 -- The safe canvas of a 317×568 phone can be only 510 px high.
 -- Keep all seven days and the reset time visible without shrinking taps.
 local portrait=narrow and size.Y<648
 local header=(compact or portrait) and 54 or size.Y<550 and 58 or size.X<644 and 102 or 88
 local row=compact and math.clamp(size.Y-252,82,110) or portrait and math.clamp(math.floor((size.Y-218)/4),73,88) or narrow and 88 or 110
 local board=34+row*(compact and 1 or narrow and 4 or 2)
 local note=compact and 18 or portrait and 38 or narrow and 68 or 48
 local content=board+46+20+note -- action, two UIListLayout gaps, footer
 local height=math.min(size.Y-16,header+content+10)
 return {narrow=narrow,compact=compact,portrait=portrait,overflow=header+content+10>height,row=row,board=board,note=note,header=header,
  top=math.clamp(size.Y-height-12,8,64),height=height}
end
function Daily.Draw(content,frame,label,button,rules,day,p,remotes,action,data,maxLevel,size)
 local tier,index,claimed=rules.Status(day,p:GetAttribute("StagedDailySignalDay"),p:GetAttribute("DailySignalStreak"))
 local mode=remotes:GetAttribute("DailySignalMode")
 local capped=data.level>=maxLevel
 local coins,xp=payable(rules,tier,index,data,maxLevel)
 local status
 if mode~="local" and mode~="QA" and mode~="Public" then status="Daily claims are unavailable here."
 elseif claimed then
  if p:GetAttribute("StagedDailySignalDay")==day then
   local nextTier,nextIndex=rules.Status(day+1,day,(tier-1)*7+index)
   local c,x=payable(rules,nextTier,nextIndex,data,maxLevel)
   local nextAmount=(c>0 and c.." coins" or "")..(c>0 and x>0 and " + " or "")..(x>0 and x.." XP" or "")
   status="Collected! Next at 00:00 UTC\n"..(nextAmount~="" and nextAmount or "Make room in your coin wallet.")
  else status="Already collected. Waiting for the next daily reset." end
 elseif data.testSession then status="Rejoin without using Test Tools to claim."
 elseif (mode=="QA" or mode=="Public") and (not data.savingAvailable or data.savingDelayed) then status="Waiting for an active save."
 elseif xp==0 and coins==0 then status="Make room in your coin wallet." end
 local layout=Daily.Metrics(size)
 local narrow,compact=layout.narrow,layout.compact
 local board=frame(content,"DailyBoard",UDim2.new(1,-8,0,layout.board),UDim2.new(),dark)
 local columns=narrow and 2 or compact and 8 or 4
 local row=layout.row
 local tight=row<82
 local rows={}
 local done=claimed and index or index-1
 local heading=center(label(board,"TIER "..tier.."    /    "..done.." OF 7 CLAIMED",UDim2.new(1,0,0,32),UDim2.new(),16,mint))
 heading.Name="Streak"
 for i=1,7 do
  local c,x=rules.Reward(tier,i,capped)
  local taken=i<index or i==index and claimed
  local active=i==index and not claimed
  if active or (claimed and i==index+1) then
   c,x=payable(rules,tier,i,data,maxLevel)
  end
  local prize=i==7
  local cell=frame(board,"Day"..i,UDim2.new((prize and 2 or 1)/columns,-10,0,row-10),
   UDim2.new(((i-1)%columns)/columns,5,0,34+math.floor((i-1)/columns)*row),
   taken and rgb(27,58,64) or prize and violet or active and rgb(30,79,111) or rgb(45,47,72))
  if active or prize then stroke(cell,(active or taken) and mint or gold,2) end
  if layout.overflow and (i-1)%columns==0 then table.insert(rows,cell) end
  local caption=taken and "DONE" or active and (prize and "TODAY'S CHEST" or "TODAY") or prize and "DAY 7 CHEST" or "DAY "..i
  center(label(cell,caption,UDim2.new(1,0,0,tight and 18 or 21),UDim2.new(),compact and 11 or tight and 12 or 13,(taken or active) and mint or white))
  local full=c==0 and x==0
  if not prize and c>0 and x>0 then
   center(label(cell,"+"..c..(compact and " C" or " coins"),UDim2.new(1,0,0,22),UDim2.new(0,0,.5,-11),compact and 11 or 14,gold))
   c=0 -- XP occupies the lower line of a split, single-width card.
  elseif prize then chest(cell,0,false)
  elseif x>0 then
   local edge=tight and 17 or 21
   local gem=block(cell,"Gem",0,0,edge,edge,rgb(104,103,226),4);gem.Rotation=45;stroke(gem,sky,2)
   center(label(cell,"XP",UDim2.new(1,0,0,22),UDim2.new(0,0,.5,-11),12,white))
  else
   local edge=tight and 22 or 26
   local coin=block(cell,"Coin",0,0,edge,edge,gold,18);stroke(coin,rgb(217,128,28),2)
   block(coin,"Stamp",0,0,10,10,rgb(224,138,28),2).Rotation=45
  end
  local value=c>0 and "+"..c..(x>0 and (compact and " C / +" or " coins  +")..x.." XP" or "") or "+"..x.." XP"
  center(label(cell,full and "FULL" or value,UDim2.new(1,-2,0,tight and 18 or 22),UDim2.new(0,1,1,tight and -18 or -24),compact and 11 or tight and 13 or 15,taken and mint or x>0 and c==0 and sky or gold))
 end
 local primary
 if status then
  primary=center(label(content,status,UDim2.new(1,-8,0,44),UDim2.new(),15,mint))
 else
  local amount=coins>0 and coins.." COINS" or ""
  if xp>0 then amount..=(coins>0 and " + " or "")..xp.." XP" end
  local claim=button(content,"ClaimDailySignal","CLAIM  "..amount,UDim2.new(1,-8,0,46),UDim2.new(),function()
   action:FireServer("ClaimDailySignal")
  end,gold)
  claim.TextColor3=dark
  primary=claim
 end
 if narrow or size.Y<500 then primary.LayoutOrder=-1 end
 local note=tier==4 and "Tier 4 repeats after each chest." or "The chest unlocks Tier "..(tier+1).."."
 local schedule=mode=="local" and "This session only · New reward at 00:00 UTC" or "New reward at 00:00 UTC. Missed days keep your place."
 local concise=compact or layout.portrait
 local footer=center(label(content,concise and schedule or note.."\n"..schedule,UDim2.new(1,-8,0,layout.note),UDim2.new(),concise and 12 or 13,white))
 footer.Name="DailySchedule"
 if layout.overflow then
  -- Reading stops let the controller scroll even after the claim button retires.
  table.insert(rows,footer)
  primary.Selectable=true
  for _,nextRow in rows do
   nextRow.Selectable=true
   primary.NextSelectionDown=nextRow
   nextRow.NextSelectionUp=primary
   primary=nextRow
  end
 end
end
return Daily
