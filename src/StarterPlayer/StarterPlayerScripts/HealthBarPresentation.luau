-- Local presentation only. Boss values are server attributes; player bars stay native.
local Presentation={}
local function finite(value)
 return type(value)=="number" and value==value and math.abs(value)<math.huge
end
function Presentation.Value(health,maximum,state)
 if not finite(health) or not finite(maximum) or maximum<=0 or health<=0 or state=="Defeated" then return nil end
 health=math.clamp(health,0,maximum)
 return health/maximum
end
local function disconnect(list)
 for _,connection in ipairs(list) do connection:Disconnect() end
 table.clear(list)
end
-- Native renderer owns actual remote health, distance, team and name occlusion.
-- Do not derive remote ratios from Humanoid.Health (API marks it Not Replicated).
function Presentation.NativePlayer(humanoid)
 local original=humanoid.HealthDisplayType
 local alive=true
 local function policy()
  return humanoid:GetState()==Enum.HumanoidStateType.Dead and Enum.HumanoidHealthDisplayType.AlwaysOff or Enum.HumanoidHealthDisplayType.AlwaysOn
 end
 local owned=policy();humanoid.HealthDisplayType=owned
 local function stateChanged()
  if not alive then return end
  local nextPolicy=policy()
  if nextPolicy~=owned then owned=nextPolicy;humanoid.HealthDisplayType=owned end
 end
 local died=humanoid.Died:Connect(stateChanged)
 local state=humanoid.StateChanged:Connect(stateChanged)
 return {Destroy=function()
  if not alive then return end;alive=false;died:Disconnect();state:Disconnect()
  -- Never restore over a later independent policy owner.
  pcall(function()if humanoid.HealthDisplayType==owned then humanoid.HealthDisplayType=original end end)
 end}
end
function Presentation.Boss(model,board,label,shortTitle)
 if board:FindFirstChild("LocalBossHealth") then return nil end
 local alive=true
 local core=board.Parent
 local originalOffset=board.SizeOffset
 local ownedOffset=originalOffset
 local originalSize=board.Size
 local originalTop,originalDistance=board.AlwaysOnTop,board.MaxDistance
 local nameplateHeight=originalSize.Y.Offset
 local ownedSize=UDim2.new(originalSize.X.Scale,originalSize.X.Offset,originalSize.Y.Scale,nameplateHeight+14)
 board.Size=ownedSize
 board.AlwaysOnTop=false;board.MaxDistance=math.min(originalDistance>0 and originalDistance or 90,90)
 local ownedDistance=board.MaxDistance
 local row=Instance.new("Frame");row.Name="LocalBossHealth";row.BackgroundTransparency=1
 row.Size=UDim2.new(1,-16,0,12);row.Position=UDim2.fromOffset(8,nameplateHeight);row.Active=false;row.Selectable=false;row.Interactable=false;row.Parent=board
 local track=Instance.new("Frame");track.Name="Track";track.BorderSizePixel=0
 track.BackgroundColor3=Color3.fromRGB(6,10,18);track.BackgroundTransparency=.12
 track.Size=UDim2.fromOffset(130,5);track.Position=UDim2.new(.5,-65,.5,-2)
 track.Active=false;track.Selectable=false;track.Interactable=false;track.Parent=row
 local fill=Instance.new("Frame");fill.Name="Fill";fill.BorderSizePixel=0
 fill.BackgroundColor3=label.TextColor3;fill.BackgroundTransparency=0
 fill.Size=UDim2.fromScale(1,1);fill.Active=false;fill.Selectable=false;fill.Interactable=false;fill.Parent=track
 local status=Instance.new("TextLabel");status.Name="LocalBossStatus";status.BackgroundTransparency=.15
 status.BackgroundColor3=track.BackgroundColor3;status.BorderSizePixel=0
 status.Size=UDim2.fromOffset(130,14);status.Position=UDim2.new(.5,-65,0,nameplateHeight)
 status.TextColor3=label.TextColor3;status.Font=Enum.Font.GothamMedium;status.TextSize=11
 status.Active=false;status.Selectable=false;status.Interactable=false;status.Visible=false;status.Parent=board
 local lastRatio,lastVisible,timer
 local function stopTimer()
  if timer then task.cancel(timer);timer=nil end
 end
 local function refresh()
  if not alive then return end
  stopTimer()
  local health,state=model:GetAttribute("BossHealth"),model:GetAttribute("BossState")
  local ratio=Presentation.Value(health,model:GetAttribute("BossMaxHealth"),state)
  local visible=ratio~=nil
  if visible~=lastVisible then row.Visible=visible;lastVisible=visible end
  if visible then
   if ratio~=lastRatio then fill.Size=UDim2.fromScale(ratio,1);lastRatio=ratio end
  end
  local defeated=health==0 or state=="Defeated"
  if status.Visible~=defeated then status.Visible=defeated end
  if defeated then
   local deadline=model:GetAttribute("BossRespawnAt")
   local remaining=finite(deadline) and deadline-workspace:GetServerTimeNow() or 0
   local text="Defeated"
   if remaining>0 then
    local seconds=math.ceil(remaining)
    text=string.format("Returns in %ds",seconds)
    timer=task.delay(math.max(.05,remaining-seconds+1),function()
     timer=nil;refresh()
    end)
   end
   if status.Text~=text then status.Text=text end
  end
 end
 local connections={}
 for _,name in ipairs({"BossHealth","BossMaxHealth","BossState","BossRespawnAt"}) do
  table.insert(connections,model:GetAttributeChangedSignal(name):Connect(refresh))
 end
 refresh()
 local height=nameplateHeight+14
 local fullTitle,fullLabelSize=label.Text,label.Size
 local ownedTitle,ownedLabelSize=fullTitle,fullLabelSize
 local compact=false
 local function fit(camera)
  if board.SizeOffset~=ownedOffset then return end
  -- A two-line title can clip on short screens even at the maximum safe drop.
  local viewport=camera.ViewportSize
  local short=shortTitle~=nil and viewport.X>viewport.Y and viewport.Y<=500
  if short~=compact and board.Size==ownedSize and label.Text==ownedTitle and label.Size==ownedLabelSize then
   compact=short
   local rowY=compact and 32 or nameplateHeight
   height=rowY+14
   ownedSize=UDim2.new(originalSize.X.Scale,originalSize.X.Offset,originalSize.Y.Scale,height)
   ownedTitle=compact and shortTitle or fullTitle
   ownedLabelSize=compact and UDim2.new(1,-16,0,24) or fullLabelSize
   label.Size=ownedLabelSize;label.Text=ownedTitle
   row.Position=UDim2.fromOffset(8,rowY);status.Position=UDim2.new(.5,-65,0,rowY)
   board.Size=ownedSize
  end
  local offset=originalOffset
  if board.Enabled and vector.magnitude(camera.CFrame.Position-core.Position)<=ownedDistance then
   local anchor=camera:WorldToViewportPoint(core.Position+board.StudsOffsetWorldSpace)
   if anchor.Z>0 and anchor.Y<height+4 then
    local body,visible=camera:WorldToViewportPoint(core.Position)
    if visible then
     -- The plate is bottom-anchored. Leave the lower half of the gap clear for the boss's head.
     local needed=height+4-anchor.Y
     local safe=(body.Y-anchor.Y)*.5
     local drop=math.min(needed,safe)
     local side=0
     if compact then
      -- Tall rigs can leave no space above the head. Keep the chosen side until there is clearance.
      local prior=ownedOffset.X-originalOffset.X
      if needed>safe or (prior~=0 and needed+10>safe) then
       local width=originalSize.X.Offset
       local left,right=anchor.X,viewport.X-anchor.X
       local shift=viewport.X>=width*2.4+8 and .7 or .6
       local room=width*(shift+.5)+4
       if right>=room and (prior>=0 or left<room) then side=shift
       elseif left>=room then side=-shift end
       if side~=0 then drop=needed end
      end
     end
     if drop>0 then offset=Vector2.new(originalOffset.X+side,originalOffset.Y-drop/height) end
    end
   end
  end
  if offset~=ownedOffset then ownedOffset=offset;board.SizeOffset=offset end
 end
 return {Fit=fit,Destroy=function()
  if not alive then return end;alive=false;stopTimer();disconnect(connections);row:Destroy();status:Destroy()
  pcall(function()
   if board.SizeOffset==ownedOffset then board.SizeOffset=originalOffset end
   if board.Size==ownedSize then board.Size=originalSize end
   if label.Text==ownedTitle then label.Text=fullTitle end
   if label.Size==ownedLabelSize then label.Size=fullLabelSize end
   if board.AlwaysOnTop==false then board.AlwaysOnTop=originalTop end
   if board.MaxDistance==ownedDistance then board.MaxDistance=originalDistance end
  end)
 end}
end
-- Event-driven binding: no WaitForChild task may install a stale respawn observer.
function Presentation.Players(players,localPlayer,world)
 local records,connections={},{}
 local stopped=false
 local function remove(player)
  local record=records[player];if not record then return end
  if record.native then record.native:Destroy() end
  disconnect(record.characterConnections);disconnect(record.connections);records[player]=nil
 end
 local function add(player)
  if stopped or player==localPlayer or records[player] then return end
  local record={connections={},characterConnections={}};records[player]=record
  local function character(character)
   if record.native then record.native:Destroy();record.native=nil end
   disconnect(record.characterConnections);record.character=character;record.humanoid=nil
   if not character then return end
   local function reconcile()
    if stopped or record.character~=character then return end
    local humanoid=character:IsDescendantOf(world) and character:FindFirstChildOfClass("Humanoid") or nil
    if humanoid==record.humanoid then return end
    if record.native then record.native:Destroy();record.native=nil end
    record.humanoid=humanoid
    if humanoid then record.native=Presentation.NativePlayer(humanoid) end
   end
   for _,signal in ipairs({character.ChildAdded,character.ChildRemoved,character.AncestryChanged}) do
    table.insert(record.characterConnections,signal:Connect(reconcile))
   end
   reconcile()
  end
  table.insert(record.connections,player.CharacterAdded:Connect(character))
  table.insert(record.connections,player.CharacterRemoving:Connect(function(c)if record.character==c then character(nil) end end))
  character(player.Character)
 end
 table.insert(connections,players.PlayerAdded:Connect(add))
 table.insert(connections,players.PlayerRemoving:Connect(remove))
 for _,player in ipairs(players:GetPlayers()) do add(player) end
 return {Destroy=function()
  if stopped then return end;stopped=true;disconnect(connections)
  local pending={};for player in pairs(records) do table.insert(pending,player) end
  for _,player in ipairs(pending) do remove(player) end
 end}
end
return Presentation
