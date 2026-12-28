-- Invitation updates change a counter, never visibility. Only the menu opens this panel.
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")
local config=require(Storage:WaitForChild("Shared"):WaitForChild("Config"))
if config.ResonanceLayout or not config.CompactCity then return end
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
local view,confirmation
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
local function counters()
 local count=0
 if view then
  for _,request in ipairs(view.incoming) do if active(request,true) then count+=1 end end
 end
 if playerGui:GetAttribute("PartyInviteCount")~=count then playerGui:SetAttribute("PartyInviteCount",count) end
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
 title.Text=width<352 and "PARTY" or "BOSS PARTY"
 title.Size=offset(width-202,26);capacity.Size=offset(width-202,20)
 toggle.Visible=view~=nil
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
 local function terms()
  local notice=row("PartyRules",narrow and 104 or 64)
  local rules="Boss rewards require the listed level and 5% damage.\nFor PvP, leave the party and exit the zone first."
  local text=label(notice,"Terms",rules,UDim2.new(1,-24,1,0),offset(12,0),13,white,false)
  text.TextWrapped=true;notice.Selectable=true
 end
 local function person(entry,role,actions,request,peer)
  local stacked=narrow and #actions>0
  local rowHeight=stacked and 114 or 64
  local holder=row("Player"..entry.userId,rowHeight)
  local space=stacked and 0 or 92*#actions
  local tone=role=="Leader" and gold or mint
  box(holder,"Stripe",offset(3,34),offset(6,15),tone,2)
  local name=entry.displayName
  if entry.userId==me.UserId then name="You" end
  label(holder,"Name",name,UDim2.new(1,-26-space,0,23),offset(16,10),16,white,true)
  local sub=label(holder,"Account",role.."  ·  @"..entry.name,UDim2.new(1,-26-space,0,19),offset(16,33),13,soft,false)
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
   button(holder,verb..arg,text,84,UDim2.new(1,x,0,stacked and 60 or 10),tint or blue,tint and navy or white,function(b)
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
    heading("INVITATIONS",gold);incoming=true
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
 if members>1 then heading("YOUR PARTY",mint) end
 if not incoming then terms() end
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
 for _,peer in ipairs(Players:GetPlayers()) do
  local id=peer.UserId
  if id==me.UserId or excluded[id] or not visible(id) then continue end
  local busy=teamed(peer)
  local muted=table.find(view.blocked,id)~=nil
  local canInvite=leader and members+pending<view.max and not muted and not grouped[id] and not busy
  table.insert(peers,{peer=peer,busy=busy,muted=muted,invite=canInvite})
  -- The replicated attribute may arrive after a roster refresh.
  table.insert(clocks,function() return busy==teamed(peer) end)
 end
 table.sort(peers,function(a,b)
  if a.invite~=b.invite then return a.invite end
  return a.peer.Name<b.peer.Name
 end)
 if #peers>0 then heading("IN THIS SERVER  ·  MUTE INVITES",soft) end
 for _,entry in ipairs(peers) do
  local peer,muted=entry.peer,entry.muted
  local id=peer.UserId
  local actions={muted and {"unblock",id,"Unmute"} or {"block",id,"Mute"}}
  if entry.invite then table.insert(actions,{"invite",id,"Invite",mint}) end
  person({name=peer.Name,displayName=peer.DisplayName,userId=id},muted and "Muted" or entry.busy and "In a party" or "Online",actions,nil,peer)
 end
 if not incoming and pending==0 and members==1 and not (peers[1] and peers[1].invite) then
  hint=platformBlocks and "Solo is fine. Close and use Invite to ask a friend to play." or "Checking invite privacy…"
 end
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
connect(opener.Event,function()
 if screen.Enabled then close();return end
 if Gui.MenuIsOpen or Input:GetFocusedTextBox() then return end
 screen.Enabled=true;playerGui:SetAttribute("PartyOpen",true)
 list.CanvasPosition=Vector2.zero
 draw();focus(exit);remote:FireServer("Sync")
end)
connect(remote.OnClientEvent,function(snapshot,message)
 if type(snapshot)=="table" then view=snapshot end
 counters();draw(message)
end)
connect(Input.InputBegan,function(input,processed)
 if not screen.Enabled or Input:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.Escape or not Gui.MenuIsOpen and not processed and input.KeyCode==Enum.KeyCode.ButtonB then close() end
end)
connect(Input:GetPropertyChangedSignal("PreferredInput"),function() focus(exit) end)
connect(Gui.MenuClosed,function() focus(exit) end)
connect(me.CharacterRemoving,close)
connect(screen:GetPropertyChangedSignal("AbsoluteSize"),function() draw() end)
connect(Players.PlayerAdded,function() draw() end)
connect(Players.PlayerRemoving,function() task.defer(function() if not retired then draw() end end) end)
connect(script.Destroying,function()
 retired=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 close();playerGui:SetAttribute("PartyInviteCount",nil)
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
