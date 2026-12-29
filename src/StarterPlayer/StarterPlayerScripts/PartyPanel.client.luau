-- Invitation updates change a counter, never visibility. Only the menu opens this panel.
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")
local config=require(Storage:WaitForChild("Shared"):WaitForChild("Config"))
if config.ResonanceLayout or not config.CompactCity then return end
local Portrait=require(script.Parent:WaitForChild("MasteryPortrait"))
local me=Players.LocalPlayer
local playerGui=me:WaitForChild("PlayerGui")
local remote=Storage:WaitForChild("ScreamRemotes"):WaitForChild("Party")
if not script:IsDescendantOf(game) then return end

local connections={}
local retired=false
local function connect(signal,callback)
 table.insert(connections,signal:Connect(function(...)
  if not retired then callback(...) end
 end))
end

local rgb=Color3.fromRGB
local navy,card,blue=rgb(13,23,44),rgb(29,46,78),rgb(41,68,110)
local mint,gold,rose=rgb(120,243,212),rgb(255,215,123),rgb(255,168,163)
local white,soft=rgb(244,249,255),rgb(185,204,231)
local offset=UDim2.fromOffset
local function box(parent,name,size,pos,color,radius,class)
 local frame=Instance.new(class or "Frame")
 frame.Name=name;frame.Size=size;frame.Position=pos
 frame.BackgroundColor3=color;frame.BorderSizePixel=0
 if radius then
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,radius);corner.Parent=frame
 end
 frame.Parent=parent
 return frame
end
local function label(parent,name,text,size,pos,fontSize,color,bold)
 local line=box(parent,name,size,pos,navy,nil,"TextLabel")
 line.BackgroundTransparency=1;line.Text=text;line.TextColor3=color;line.TextSize=fontSize
 line.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
 line.TextXAlignment=Enum.TextXAlignment.Left;line.TextTruncate=Enum.TextTruncate.AtEnd
 return line
end
local screen=Instance.new("ScreenGui")
screen.Name="BossParty";screen.DisplayOrder=30;screen.ResetOnSpawn=false
screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Enabled=false;screen.Parent=playerGui
local veil=box(screen,"Shade",UDim2.fromScale(1,1),UDim2.new(),rgb(5,10,22))
veil.BackgroundTransparency=.24;veil.Active=true
local panel=box(veil,"Panel",UDim2.new(),UDim2.fromScale(.5,.5),navy,14)
panel.AnchorPoint=Vector2.new(.5,.5);panel.SelectionGroup=true
panel.SelectionBehaviorUp=Enum.SelectionBehavior.Stop;panel.SelectionBehaviorDown=Enum.SelectionBehavior.Stop
panel.SelectionBehaviorLeft=Enum.SelectionBehavior.Stop;panel.SelectionBehaviorRight=Enum.SelectionBehavior.Stop
local rim=Instance.new("UIStroke");rim.Color=blue;rim.Thickness=2;rim.Parent=panel
box(panel,"Signal",offset(92,4),offset(14,0),mint,2)
local title=label(panel,"Title","BOSS PARTY",offset(196,26),offset(14,10),19,white,true)
title.Font=Enum.Font.GothamBlack
local capacity=label(panel,"Capacity","Connecting",offset(196,20),offset(14,34),13,mint,true)
local seats={}
for i=1,4 do
 seats[i]=box(panel,"Seat"..i,offset(14,5),offset(100+(i-1)*18,42),blue,2)
 seats[i].Visible=false
end
local status=label(panel,"Status","",UDim2.new(1,-28,0,44),UDim2.new(0,14,1,-48),13,soft,false)
status.TextWrapped=true
local list=box(panel,"Roster",UDim2.new(1,-18,1,-116),offset(10,64),navy,nil,"ScrollingFrame")
list.ScrollBarThickness=4;list.ScrollBarImageColor3=mint;list.ClipsDescendants=true
list.CanvasSize=UDim2.new();list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.ScrollingDirection=Enum.ScrollingDirection.Y
local layout=Instance.new("UIListLayout")
layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Padding=UDim.new(0,8);layout.Parent=list
local opener=Instance.new("BindableEvent");opener.Name="OpenParty"
local view,confirmation,showMedals,backToParty
local gameInvitation={}
local focused=true
connect(Input.WindowFocusReleased,function()focused=false end)
connect(Input.WindowFocused,function()focused=true end)
local revision=0
local clocks={}
local hint,feedback,feedbackUntil
-- A delayed block-list read or unrelated hidden offer must never disclose
-- its participants. Keep only these identity-free action results in that case.
local privateSafe={
 ["Everyone must land outside PvP before joining."]=true,
 ["Wait 10 seconds after combat."]=true,
 ["Finish your current action first."]=true,
 ["Finish the boss fight or disengage for 20 seconds."]=true,
 ["Finish the fight or stop attacking for 20s, then leave."]=true,
 ["Stop attacking bosses for 20 seconds before leaving."]=true,
 ["Left the party."]=true,
 ["Wait before inviting again."]=true,
 ["Invite unavailable."]=true,
}
local function refreshStatus()
 if not screen.Enabled or not view then return end
 if feedback and os.clock()>=feedbackUntil then feedback=nil end
 local notice=feedback
 if me:GetAttribute("PartyExitLock")==true and (not notice or notice=="Left the party.") then
  notice="PvE only. Stop firing and land outside PvP to fight players."
 end
 status.Text=notice or hint
 status.TextColor3=notice and gold or soft
end
local function button(parent,name,text,width,pos,bg,fg,callback)
 local b=box(parent,name,offset(width,44),pos,bg,9,"TextButton")
 b.Text=text;b.TextSize=13;b.Font=Enum.Font.GothamBold;b.TextColor3=fg
 b.Activated:Connect(function()
  if not retired and screen.Enabled and not Gui.MenuIsOpen and b:IsDescendantOf(panel) then callback(b) end
 end)
 return b
end
local function cancel()
 if confirmation then confirmation.button.Text=confirmation.text;confirmation=nil end
end
local function close()
 if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(panel) then Gui.SelectedObject=nil end
 screen.Enabled=false;playerGui:SetAttribute("PartyOpen",false)
 feedback=nil
 table.clear(clocks)
 cancel()
end
local function send(b,verb,arg,confirm)
 if confirm and (not confirmation or confirmation.button~=b or os.clock()>=confirmation.untilTime) then
  cancel()
  confirmation={button=b,text=b.Text,untilTime=os.clock()+4}
  b.Text="Confirm"
  return
 end
 cancel()
 if verb=="leave" then remote:FireServer(verb) else remote:FireServer(verb,arg) end
end
local exit=button(panel,"Close","Close",64,UDim2.new(1,-74,0,10),blue,white,close)
local toggle=button(panel,"ToggleInvites","Invites",98,UDim2.new(1,-180,0,10),blue,white,function(b)
 if view then send(b,"invites",not view.invites) end
end)
local function focus(target)
 if screen.Enabled and not Gui.MenuIsOpen and Input.PreferredInput==Enum.PreferredInput.Gamepad then
  Gui.SelectedObject=target or exit
 end
end
local platformBlocks
local function visible(id)
 -- Negative IDs are local Studio actors. Never guess the real player's privacy state.
 return type(id)=="number" and id%1==0 and (id<0 or platformBlocks~=nil and not platformBlocks[id])
end
local function teamed(peer)
 -- Public roster size is a display hint. The server still checks private
 -- opt-outs, blocks, membership and room on every invite and acceptance.
 return (peer:GetAttribute("PartySize") or 1)>1
end
local function active(request,incoming)
 if request.expiresAt<=workspace:GetServerTimeNow() or not visible(request.userId) then return false end
 if incoming then
  -- Incoming invitations identify the entire party. Keep the block list local,
  -- including when a newly admitted teammate changes a previously visible offer.
  local ids=request.memberIds
  if type(ids)~="table" or ids[1]~=request.userId then return false end
  for _,id in pairs(ids) do if not visible(id) then return false end end
 end
 return true
end
local choosing,following=false,nil
local function ballot()
 if not view or not view.rally or view.rally.expiresAt<=workspace:GetServerTimeNow() then return end
 local mine,ready=nil,0
 for _,member in ipairs(view.members) do
  if member.userId~=me.UserId and not visible(member.userId) then return end
  if member.userId==me.UserId then mine=member end
  if member.reply=="Ready" then ready+=1 end
 end
 for _,boss in ipairs(view.destinations or {}) do
  if mine and boss.id==view.rally.boss then return view.rally,boss,mine,ready end
 end
end
local function counters()
 local count=0
 if view then
  for _,request in ipairs(view.incoming) do if active(request,true) then count+=1 end end
 end
 if playerGui:GetAttribute("PartyInviteCount")~=count then playerGui:SetAttribute("PartyInviteCount",count) end
 local completed=view and view.mastery and view.mastery.completed
 if playerGui:GetAttribute("MasteryWeekly")~=completed then playerGui:SetAttribute("MasteryWeekly",completed) end
 local vote,boss,mine=ballot()
 if following and (not vote or following~=vote.id or mine.reply=="Pass") then
  following=nil
  playerGui:SetAttribute("PartyGuide",nil)
 end
 local signal=vote and mine.reply=="Waiting" and view.leaderId~=me.UserId and boss.name or nil
 if playerGui:GetAttribute("RallyRequest")~=signal then playerGui:SetAttribute("RallyRequest",signal) end
 if vote or not view or #view.members<2 then choosing=false end
end
local function reward(entry,level)
 local lock=math.ceil((entry.lock or 0)-workspace:GetServerTimeNow())
 if not entry.eligible then return "Needs Lv "..level end
 return lock>0 and ("Locked "..lock.."s") or "Eligible"
end
local function draw(message)
 if not screen.Enabled then return end
 local selected=Gui.SelectedObject
 local target=selected and selected:IsDescendantOf(list) and selected.Name
 if target then focus(exit) end
 local scroll=list.CanvasPosition
 revision+=1
 local version=revision
 confirmation=nil;table.clear(clocks)
 for _,child in ipairs(list:GetChildren()) do if child~=layout then child:Destroy() end end
 local width=math.min(608,screen.AbsoluteSize.X-16)
 local height=math.min(568,screen.AbsoluteSize.Y-16)
 local narrow=width<452
 panel.Size=offset(width,height)
 title.Text=width<352 and "SOCIAL" or "BOSS PARTY"
 title.Size=offset(width-202,26);capacity.Size=offset(width-202,20)
 toggle.Visible=view~=nil
 if backToParty then backToParty.Visible=false end
 if not view then status.Text="Checking party status…";return end
 local leader=view.leaderId==me.UserId
 local members=#view.members
 capacity.Text=(members==1 and "Solo" or leader and "Leader" or "Team").."  "..members.."/"..view.max
 for i,seat in ipairs(seats) do
  seat.Visible=width>=380
  seat.BackgroundColor3=i<=members and (i==1 and gold or mint) or blue
 end
 toggle.Text=view.invites and "Invites on" or "Invites off"
 toggle.BackgroundColor3=view.invites and mint or blue;toggle.TextColor3=view.invites and navy or white
 hint=members==1 and "Invite up to three players. Join outside PvP." or "PvE only. Parties stay in this server when you travel."
 -- BossRooms follows direct responses with a server-wide refresh. Keep the
 -- action result readable without replaying it after closing the panel.
 if message then feedback=message;feedbackUntil=os.clock()+4 end
 if feedback and not privateSafe[feedback] then
  for _,invite in ipairs(view.incoming) do
   if not active(invite,true) then feedback=nil;break end
  end
 end
 local order=0
 local function row(name,h)
  order+=1
  local holder=box(list,name,UDim2.new(1,-8,0,h),UDim2.new(),card,10)
  holder.LayoutOrder=order
  return holder
 end
 local function heading(text,color)
  local holder=row("Heading",24);holder.BackgroundTransparency=1
  label(holder,"Section",text,UDim2.new(1,-8,1,0),offset(4,0),13,color,true)
 end
 local function medalButton()
  local holder=row("MedalBook",60)
  local page=view.mastery
  local text="Boss mastery  ·  "..page.earned.."/7  ·  Week "..page.completed.."/3"
  local b=button(holder,"ShowMedals",text,124,offset(8,8),blue,white,function()
   showMedals=true
   list.CanvasPosition=Vector2.zero
   draw()
   focus(backToParty)
  end)
  b.Size=UDim2.new(1,-16,0,44)
 end
 if showMedals and view.mastery then
  local page=view.mastery
  title.Text=width<352 and "MEDALS" or "BOSS MASTERY"
  capacity.Text=page.earned.."/7 medals"
  toggle.Visible=false
  for _,seat in ipairs(seats) do seat.Visible=false end
  if not backToParty then
   backToParty=button(panel,"BackToParty","Boss Party",98,UDim2.new(1,-180,0,10),blue,white,function()
    if not showMedals then return end
    showMedals=false;list.CanvasPosition=Vector2.zero
    draw();focus(exit)
   end)
  end
  backToParty.Visible=true
  local compact=height<368
  local summary=row("WeeklyTrio",compact and (width<552 and 32 or 48) or narrow and 90 or 66)
  label(summary,"Crown","WEEKLY TRIO   "..page.completed.."/3    ·    "..page.crowns.." crowns",
   UDim2.new(1,-74,0,24),offset(10,4),13,gold,true)
  for i=1,3 do
   box(summary,"WeeklyMark"..i,offset(12,6),UDim2.new(1,-70+i*16,0,13),i<=page.completed and gold or blue,3)
  end
  local rules="Match the level, deal 5% damage and counter on your next cast. Clear all three for a crown."
  if not compact or width>=552 then
   if compact then rules="Meet the level and deal 5%. Counter on your next cast. Three marks earn a crown." end
   local details=label(summary,"HowTo",rules,UDim2.new(1,-20,1,-30),offset(10,26),compact and 12 or 13,white,false)
   details.TextWrapped=true
  end
  summary.Selectable=true
  for _,weekly in ipairs({true,false}) do
   if not weekly or not compact then heading(weekly and "THIS WEEK" or "COLLECTION",weekly and gold or mint) end
   for _,dest in ipairs(view.destinations) do
    local slot=page.slots[dest.id]
    if not slot or (slot.weekly==true)~=weekly then continue end
    local holder=row("Medal"..dest.id,narrow and 116 or 94)
    local accent=slot.done and gold or slot.earned and mint or blue
    local portrait=Portrait.Draw(holder,dest.id,slot.earned,slot.done,44)
    if portrait then portrait.Position=offset(5,4) end
    label(holder,"Title",slot.title,UDim2.new(1,-132,0,22),offset(54,6),15,slot.earned and accent or white,true)
    label(holder,"Boss",dest.name.."  ·  Lv "..dest.level,UDim2.new(1,-122,0,20),offset(54,28),12,soft,true)
    local progress=slot.done and "Earned this week" or slot.earned and (weekly and "Earned · Attempt weekly" or "Earned")
     or not dest.eligible and "Locked until level "..dest.level or "Attempt · Eligible"
    local state=label(holder,"Progress",progress,UDim2.new(1,-24,0,18),offset(12,50),12,dest.eligible and mint or gold,true)
    local function refresh()
     local lock=math.ceil((dest.lock or 0)-workspace:GetServerTimeNow())
     state.Text=progress..(lock>0 and "  ·  Loot "..lock.."s" or "")
     return true
    end
    refresh();table.insert(clocks,refresh)
    local help=label(holder,"Drill",slot.hint,UDim2.new(1,-24,1,-74),offset(12,68),13,white,false)
    help.TextWrapped=true
    if not narrow then
     -- Give long counter names the whole line on compact landscape.
     local fit=Instance.new("UITextSizeConstraint");fit.MinTextSize=12;fit.MaxTextSize=15;fit.Parent=help
     help.TextScaled=true
    end
    local route=button(holder,"GuideMedal"..dest.id,"",68,UDim2.new(),navy,white,function()
     if revision~=version or not showMedals then return end
     playerGui:SetAttribute("MasteryHint",slot.hint)
     playerGui:SetAttribute("MasteryGuide",dest.id)
     close()
    end)
    route.Size=UDim2.fromScale(1,1);route.BackgroundTransparency=1
    local tag=label(route,"Guide","GUIDE  ›",offset(65,32),UDim2.new(1,-76,0,10),12,navy,true)
    tag.BackgroundTransparency=0;tag.BackgroundColor3=mint;tag.TextXAlignment=Enum.TextXAlignment.Center
    local shape=Instance.new("UICorner");shape.CornerRadius=UDim.new(0,8);shape.Parent=tag
    route.SelectionGained:Connect(function()
     tag.BackgroundColor3=gold;tag.Text="› GUIDE ‹"
    end)
    route.SelectionLost:Connect(function()
     tag.BackgroundColor3=mint;tag.Text="GUIDE  ›"
    end)
   end
  end
  if compact and width<552 then
   local terms=row("WeeklyRules",76)
   local text=label(terms,"HowTo",rules,UDim2.new(1,-20,1,-8),offset(10,4),13,white,false)
   text.TextWrapped=true;terms.Selectable=true
  end
  local function countdown()
   local remaining=page.endsAt-workspace:GetServerTimeNow()
   if remaining<=0 then
    if (page.retryAt or 0)<=os.clock() then page.retryAt=os.clock()+3;remote:FireServer("Sync") end
    hint="Updating weekly trio…"
   else
    hint=page.practice and "Practice · test sessions do not earn medals."
     or string.format("%s  ·  New trio in %dd %dh %dm",page.temporary and "Medals won't save" or "Cosmetic only",
      remaining//86400,(remaining//3600)%24,(remaining//60)%60)
   end
   return true
  end
  countdown();table.insert(clocks,countdown)
  feedback=nil;refreshStatus();list.CanvasPosition=scroll
  if target then focus(list:FindFirstChild(target,true)) end
  return
 end
 local function terms()
  local notice=row("PartyRules",narrow and 78 or 52)
  local rules="Boss loot needs the listed level and 5% damage.\nFor PvP, leave the party and exit the zone."
  local text=label(notice,"Terms",rules,UDim2.new(1,-24,1,0),offset(12,0),13,white,false)
  text.TextWrapped=true;notice.Selectable=true
 end
 local function person(entry,role,actions,request,peer)
  local stacked=narrow and #actions>0
  local teammate=role=="Leader" or role=="Member"
  local rowHeight=(stacked and 114 or 64)+(teammate and 20 or 0)
  local holder=row("Player"..entry.userId,rowHeight)
  local space=stacked and 0 or 92*#actions
  local tone=role=="Leader" and gold or mint
  box(holder,"Stripe",offset(3,34),offset(6,15),tone,2)
  local name=entry.displayName
  if entry.userId==me.UserId then name="You" end
  if role=="Leader" and entry.reply then name..="  ·  Leader" end
  label(holder,"Name",name,UDim2.new(1,-26-space,0,23),offset(16,10),16,white,true)
  local sub=label(holder,"Account",role.."  ·  @"..entry.name,UDim2.new(1,-26-space,0,19),offset(16,33),13,soft,false)
  if teammate then
   local bar=box(holder,"Health",UDim2.new(1,-110-space,0,6),offset(16,61),navy,3)
   local fill=box(bar,"Fill",UDim2.new(),UDim2.new(),mint,3)
   local text=label(holder,"HP","",offset(76,20),UDim2.new(1,-86-space,0,54),12,soft,true)
   local function health()
    local value=entry.hp or 0
    fill.Size=UDim2.fromScale(value*.01,1)
    fill.BackgroundColor3=value>40 and mint or value>20 and gold or rose
    text.Text=value>0 and (value.."% HP") or "Respawning"
    return true
   end
   health();table.insert(clocks,health)
  end
  if entry.reply then
   local vote,boss=ballot()
   if vote then
    local function showReply()
     sub.Text=entry.reply.."  ·  "..reward(entry,boss.level)
     sub.TextColor3=entry.reply=="Ready" and mint or soft
     return true
    end
    showReply();table.insert(clocks,showReply)
   end
  end
  if request then
   local function countdown()
    local remaining=math.ceil(request.expiresAt-workspace:GetServerTimeNow())
    sub.Text=remaining.."s  ·  @"..entry.name
    return remaining>0
   end
   countdown();table.insert(clocks,countdown)
  end
  if #actions==0 then holder.Selectable=true end
  for i,action in ipairs(actions) do
   local verb,arg,text,tint,confirm=table.unpack(action)
   local x=-10-84-92*(#actions-i)
   button(holder,verb..arg,text,84,UDim2.new(1,x,0,(stacked and 60 or 10)+(teammate and (stacked and 20 or 10) or 0)),tint or blue,tint and navy or white,function(b)
    if revision~=version or request and not active(request,role=="Incoming") then return end
    if verb=="invite" and (not visible(arg) or not peer or teamed(peer)) then return end
    send(b,verb,arg,confirm)
   end)
  end
 end
 local incoming=false
 local grouped={}
 for _,invite in ipairs(view.incoming) do
  if invite.expiresAt>workspace:GetServerTimeNow() then
   grouped[invite.userId]=true
   if type(invite.memberIds)=="table" then
    for _,id in ipairs(invite.memberIds) do grouped[id]=true end
   end
  end
  if active(invite,true) then
   if not incoming then
    heading("REVIEW  ·  BOSS PARTY INVITES",gold);incoming=true
    terms()
   end
   if #invite.memberIds>1 then
    local names={}
    for _,id in ipairs(invite.memberIds) do
     for _,peer in ipairs(Players:GetPlayers()) do
      if peer.UserId==id then table.insert(names,"@"..peer.Name);break end
     end
    end
    local preview=row("InvitingParty"..invite.id,narrow and 74 or 50)
    local roster=label(preview,"Preview","Joining "..table.concat(names,", "),UDim2.new(1,-24,1,0),offset(12,0),13,soft,false)
    roster.TextWrapped=true;preview.Selectable=true
   end
   person(invite,"Incoming",{{"decline",invite.id,"Decline"},{"accept",invite.id,"Join",mint}},invite)
  end
 end
 local vote,boss,mine,ready=ballot()
 if vote then
  local holder=row("Rally",116)
  local titleLine=label(holder,"Destination",boss.name.."  ·  Lv "..boss.level,UDim2.new(1,leader and -104 or -20,0,24),offset(10,5),16,gold,true)
  local detail=label(holder,"RallyTime","",titleLine.Size,offset(10,28),13,soft,false)
  local function countdown()
   local remaining=math.ceil(vote.expiresAt-workspace:GetServerTimeNow())
   detail.Text=ready.."/"..members.." ready  ·  "..remaining.."s"
   return remaining>0
  end
  countdown();table.insert(clocks,countdown)
  if leader then
   button(holder,"EndRally","End rally",82,UDim2.new(1,-90,0,8),blue,white,function(b)send(b,"endVote",vote.id)end)
  end
  local w=math.floor((width-58)/3)
  local function action(index,name,text,tint,callback)
   button(holder,name,text,w,offset(8+(w+8)*(index-1),62),tint,tint==blue and white or navy,function(b)
    if revision==version and ballot()==vote then callback(b) end
   end)
  end
  local isReady=mine.reply=="Ready"
  local declined=mine.reply=="Pass"
  action(1,"RallyGuide",declined and "Rejoin" or "Follow",mint,function(b)
   if declined then send(b,"wait",vote.id);return end
   following=vote.id
   playerGui:SetAttribute("PartyGuide",boss.id)
   playerGui:SetAttribute("PartyGuidePress",revision)
   close()
  end)
  action(2,"RallyReady",isReady and "Unready" or "Ready",isReady and blue or gold,function(b)
   send(b,isReady and "wait" or "ready",vote.id)
  end)
  action(3,"RallyPass",declined and "Passed" or "Decline",declined and rose or blue,function(b)
   if not declined then send(b,"pass",vote.id) end
  end)
  hint="Follow sets a guide. Ready signals your party. No teleport."
 elseif leader and members>1 and view.destinations and #view.destinations>0 then
  local holder=row("Proposals",60)
  local choose=button(holder,"ChooseBoss",choosing and "Close boss list" or "Propose a boss",124,offset(8,8),mint,navy,function()
   choosing=not choosing;draw()
  end)
  choose.Size=UDim2.new(1,-16,0,44)
  if choosing then
   for _,dest in ipairs(view.destinations) do
    local item=row("Boss"..dest.id,62)
    label(item,"Boss",dest.name.."  ·  Lv "..dest.level,UDim2.new(1,-108,0,22),offset(10,8),14,white,true)
    local state=label(item,"Lock","",UDim2.new(1,-108,0,20),offset(10,31),13,soft,false)
    local function refresh()
     local respawn=math.ceil((dest.respawn or 0)-workspace:GetServerTimeNow())
     state.Text=reward(dest,dest.level)..(respawn>0 and " · Back "..respawn.."s" or "")
     return true
    end
    refresh();table.insert(clocks,refresh)
    button(item,"Propose"..dest.id,"Propose",82,UDim2.new(1,-90,0,9),blue,white,function(b)
     if revision==version then send(b,"propose",dest.id) end
    end)
   end
  end
 end
 local function inviteToGame()
  local rowBox=row("InviteActions",60)
  button(rowBox,"InviteToGame","Invite to game",126,offset(8,8),mint,navy,function(b)
   local function ready()
    return not retired and focused and screen.Enabled and not showMedals and not Gui.MenuIsOpen
     and not Input:GetFocusedTextBox() and revision==version and b:IsDescendantOf(panel)
   end
   if not ready() then return end
   local daily=require(script.Parent:WaitForChild("DailyRewards"))
   daily.Invite(gameInvitation,me,game:GetService("SocialService"),ready,function(reason)
    if ready() then feedback=reason;feedbackUntil=os.clock()+4;refreshStatus() end
   end)
  end)
  local copy=label(rowBox,"Explanation",narrow and "Roblox friends" or "Bring a friend here, then invite them to your party.",
   UDim2.new(1,-157,0,44),offset(145,8),13,soft,false)
  copy.TextWrapped=true
 end
 if members==1 and not incoming then inviteToGame() end
 if members>1 then heading("YOUR BOSS PARTY",mint) end
 local excluded={}
 for _,member in ipairs(view.members) do
  local id=member.userId
  excluded[id]=true
  -- The header already shows Solo 1/4. Reserve the first row for a teammate.
  if members==1 and id==me.UserId then continue end
  -- Native blocks are private. A teammate can join via another leader
  -- or be blocked after joining. Never auto-kick or transmit a block list.
  if id~=me.UserId and not visible(id) then
   hint=platformBlocks and "Someone you blocked is in this party. Select Leave to exit." or "Checking party privacy…"
   if not message and not privateSafe[feedback] then feedback=nil end
   continue
  end
  local actions={}
  if id==me.UserId and members>1 then
   actions={{"leave",id,"Leave",rose,true}}
  elseif leader and id~=me.UserId then
   actions={{"kick",id,"Remove",rose,true}}
  end
  person(member,id==view.leaderId and "Leader" or "Member",actions)
 end
 local pending=0
 for _,invite in ipairs(view.outgoing) do
  if active(invite,false) then
   excluded[invite.userId]=true
   if pending==0 then heading("WAITING FOR REPLIES",gold) end
   pending+=1
   person(invite,"Pending",{{"cancel",invite.id,"Cancel"}},invite)
  end
 end
 local peers={}
 local origin=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
 for _,peer in ipairs(Players:GetPlayers()) do
  local id=peer.UserId
  if id==me.UserId or excluded[id] or not visible(id) then continue end
  local busy=teamed(peer)
  local muted=table.find(view.blocked,id)~=nil
  local canInvite=leader and members+pending<view.max and not muted and not grouped[id] and not busy
  local root=peer.Character and peer.Character:FindFirstChild("HumanoidRootPart")
  local distance=origin and root and (root.Position-origin.Position).Magnitude or math.huge
  table.insert(peers,{peer=peer,busy=busy,muted=muted,invite=canInvite,distance=distance})
  -- The replicated attribute may arrive after a roster refresh.
  table.insert(clocks,function() return busy==teamed(peer) end)
 end
 table.sort(peers,function(a,b)
  if a.invite~=b.invite then return a.invite end
  if a.distance~=b.distance then return a.distance<b.distance end
  return a.peer.Name<b.peer.Name
 end)
 if members>1 or incoming then inviteToGame() end
 if #peers>0 then heading(members==1 and "BOSS PARTY  ·  INVITE PLAYERS HERE" or "IN THIS SERVER",soft) end
 for _,entry in ipairs(peers) do
  local peer,muted=entry.peer,entry.muted
  local id=peer.UserId
  local actions={muted and {"unblock",id,"Unmute"} or {"block",id,"Mute"}}
  if entry.invite then table.insert(actions,{"invite",id,"Invite",mint}) end
  local role=muted and "Muted" or entry.busy and "In a party" or entry.distance<=100 and "Nearby" or "Online"
  person({name=peer.Name,displayName=peer.DisplayName,userId=id},role,actions,nil,peer)
 end
 if not incoming and pending==0 and members==1 and not (peers[1] and peers[1].invite) then
  hint=platformBlocks and "Invite to game opens Roblox friends. Add them here after they join." or "Checking invite privacy…"
 end
 if not incoming then terms() end
 if view.mastery then medalButton() end
 refreshStatus()
 list.CanvasPosition=scroll
 if target then focus(list:FindFirstChild(target,true)) end
end
-- GetCore can yield before CoreScripts finish starting. Keep block data local and
-- never apply a stale read over a later platform block or unblock.
local blockVersion=0
local hooks={}
local function refreshBlocks()
 blockVersion+=1
 local attempt=blockVersion
 local ok,ids=pcall(StarterGui.GetCore,StarterGui,"GetBlockedUserIds")
 if retired or attempt~=blockVersion then return end
 if ok and type(ids)=="table" then
  local updated={}
  for _,id in ipairs(ids) do updated[id]=true end
  platformBlocks=updated
  counters();draw()
 end
end
local function bindPrivacy()
 if retired then return end
 for _,name in ipairs({"PlayerBlockedEvent","PlayerUnblockedEvent"}) do
  if hooks[name] then continue end
  local ok,event=pcall(StarterGui.GetCore,StarterGui,name)
  if retired then return end
  if ok and event then
   hooks[name]=true
   connect(event.Event,function(peer)
    local id=typeof(peer)=="Instance" and peer.UserId or peer
    if name=="PlayerBlockedEvent" then
     blockVersion+=1
     if platformBlocks and type(id)=="number" then
      platformBlocks[id]=true
      counters();draw()
      return
     end
     platformBlocks=nil
     counters();draw()
    end
    refreshBlocks()
   end)
  end
 end
 refreshBlocks()
 if not retired and not (platformBlocks and hooks.PlayerBlockedEvent and hooks.PlayerUnblockedEvent) then
  task.delay(3,bindPrivacy)
 end
end
-- Only the menu can request an open. Sync also repairs a snapshot missed during startup.
connect(opener.Event,function(medals)
 if screen.Enabled then close();return end
 if Gui.MenuIsOpen or Input:GetFocusedTextBox() then return end
 showMedals=medals==true
 screen.Enabled=true;playerGui:SetAttribute("PartyOpen",true)
 list.CanvasPosition=Vector2.zero
 draw();focus(exit);remote:FireServer("Sync")
end)
connect(remote.OnClientEvent,function(snapshot,message,vitals)
 if vitals and view then
  for _,member in ipairs(view.members) do member.hp=vitals[tostring(member.userId)] or member.hp end
  return
 end
 if type(snapshot)=="table" then
  -- Compact membership updates omit the unchanged local collection.
  local award=snapshot.mastery and snapshot.mastery.award
  local sameBook=showMedals and not snapshot.mastery and not snapshot.destinations
  if view and view.mastery then
   snapshot.mastery=snapshot.mastery or view.mastery
   snapshot.destinations=snapshot.destinations or view.destinations
  end
  view=snapshot
  if award then
   playerGui:SetAttribute("BossMedalId",snapshot.mastery.awardId)
   playerGui:SetAttribute("BossMedal",award)
  end
  if sameBook then counters();return end
 end
 counters();draw(message)
end)
connect(Input.InputBegan,function(input,processed)
 if not screen.Enabled or Input:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.Escape or not Gui.MenuIsOpen and not processed and input.KeyCode==Enum.KeyCode.ButtonB then close() end
end)
connect(Input:GetPropertyChangedSignal("PreferredInput"),function()
 if Input.PreferredInput~=Enum.PreferredInput.Gamepad and Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(panel) then
  Gui.SelectedObject=nil
 end
 focus(exit)
end)
connect(Gui.MenuClosed,function() focus(exit) end)
connect(me.CharacterRemoving,close)
connect(screen:GetPropertyChangedSignal("AbsoluteSize"),function() draw() end)
connect(Players.PlayerAdded,function() draw() end)
connect(Players.PlayerRemoving,function() task.defer(function() if not retired then draw() end end) end)
connect(script.Destroying,function()
 retired=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 close();playerGui:SetAttribute("PartyInviteCount",nil)
 playerGui:SetAttribute("RallyRequest",nil);playerGui:SetAttribute("PartyGuide",nil)
 playerGui:SetAttribute("MasteryWeekly",nil);playerGui:SetAttribute("MasteryGuide",nil);playerGui:SetAttribute("MasteryHint",nil)
 playerGui:SetAttribute("BossMedalId",nil)
 opener:Destroy();screen:Destroy()
end)
opener.Parent=playerGui
task.spawn(bindPrivacy)
remote:FireServer("Sync")
-- Advance visible countdowns in place so a press never loses its target on a clock tick.
local function tick()
 if retired then return end
 counters()
 if screen.Enabled then
  refreshStatus()
  if confirmation and os.clock()>=confirmation.untilTime then cancel() end
  for _,update in ipairs(clocks) do if not update() then draw();break end end
 end
 task.delay(1,tick)
end
tick()
