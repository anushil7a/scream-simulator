-- Local wayfinding and previous-run trace. Server owns every split, time and trajectory.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local config=require(shared:WaitForChild("Config"))
if not config.CompactCity or config.ResonanceLayout or not config.CityLayout.Volley then return end
local rules=require(shared:WaitForChild("CoastRules"))
local player=game:GetService("Players").LocalPlayer
local start,finish=rules.Course(config.CityLayout)
local court=config.CityLayout.Volley
local span=finish.X-start.X
local V=Vector3.new
local mint,gold,night=Color3.fromRGB(80,240,215),Color3.fromRGB(255,192,81),Color3.fromRGB(14,34,56)
local localArt=Instance.new("Folder")
localArt.Name="CoastalActivities";localArt.Parent=workspace
local function stripe(parent,name,pos,size,color,angle)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Size=size
 p.CFrame=CFrame.new(pos)*CFrame.Angles(0,angle or 0,0);p.Parent=parent
 return p
end
local function board(parent,name,pos,color,range)
 local p=stripe(parent,name,pos,V(.2,.2,.2),color)
 p.Transparency=1
 local ui=Instance.new("BillboardGui")
 ui.Name="CourseCue";ui.Size=UDim2.fromOffset(178,43);ui.LightInfluence=0;ui.MaxDistance=range
 ui.Active=false;ui.Enabled=false;ui.Parent=p
 local function line(y,size,font,tint)
  local l=Instance.new("TextLabel")
  l.TextColor3=tint;l.BackgroundTransparency=1;l.TextSize=size;l.Text=""
  l.Size=UDim2.new(1,-10,0,19);l.Position=UDim2.fromOffset(5,y);l.Font=font
  return l
 end
 local box=Instance.new("Frame");box.Size=UDim2.fromScale(1,1);box.BorderSizePixel=0;box.BackgroundColor3=night;box.Parent=ui
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=box
 local a=line(2,14,Enum.Font.GothamBold,color);a.Parent=box
 local b=line(21,12,Enum.Font.GothamMedium,Color3.fromRGB(235,244,255));b.Parent=box
 return function(enabled,title,detail,at)
  if ui.Enabled~=enabled then ui.Enabled=enabled end
  if not enabled then return end
  if at and p.Position~=at then p.Position=at end
  if a.Text~=title then a.Text=title end
  if b.Text~=detail then b.Text=detail end
 end
end
-- Frame the line itself, leaving the actual starting lane and sightline open.
local dash=board(localArt,"WestPost",start+V(0,6,0),gold,100)
local lights={}
for _,side in {-1,1} do
 local foot=V(start.X,.26,start.Z+side*7)
 -- The north post belongs to the server's atomic flag. Keep the countdown local.
 if side==1 then
  stripe(localArt,"StartingBlock",foot+V(0,.24,0),V(1.8,.48,1.8),night)
  stripe(localArt,"TimingPost",foot+V(0,2.5,0),V(.78,4.55,.78),night)
 end
 for n=1,3 do
  local band=stripe(localArt,"CountIn",foot+V(0,3+n*.5,0),V(.83,.32,.83),gold)
  table.insert(lights,{band,n,side})
 end
 for i=1,4 do
  stripe(localArt,"StartingLine",V(start.X,.33,start.Z+side*(i-.5)*1.52),V(.58,.06,1.48),i%2==1 and night or gold)
 end
end
local volley=board(localArt,"DuoReady",court.serve+V(0,4,0),mint,62)
local timer=board(localArt,"Pace",start,mint,165)
local course,loadedAt,loadedTrail
local function clear()
 if course then course:Destroy();course=nil;loadedAt=nil;loadedTrail=nil end
 timer(false)
end
local function load(at,raw)
 clear()
 course=Instance.new("Folder")
 course.Name="DashCourse";course.Parent=localArt;loadedAt=at
 for i=1,rules.Splits do
  local center=V(start.X+span*i/rules.Splits,.31,start.Z)
  local tint=i==rules.Splits and gold or mint
  -- Raised trim outside the scoring lane, no collider or camera occlusion.
  stripe(course,"Stripe",center,V(.62,.06,2*rules.GateRadius),tint)
  for _,side in {-1,1} do
   local edge=center+V(0,0,side*rules.GateRadius)
   if i~=rules.Splits or side==1 then
    stripe(course,"Marker",edge+V(0,2,0),V(.43,4,.43),night)
    stripe(course,"Cap",edge+V(0,4.6,0),V(.48,1.2,.48),tint)
   end
   for j=1,2 do stripe(course,"Arrow",center+V(-4-j*2,0,side*.72),V(2.4,.06,.55),tint,side*.72) end
  end
 end
 loadedTrail=raw
 if not raw then return end
 local record=game:GetService("HttpService"):JSONDecode(raw)
 for i,z in ipairs(record.line) do
  local pos=V(start.X+span*i/rules.Samples,.38,start.Z+z/10)
  local prev=V(pos.X-span/rules.Samples,.38,start.Z+(record.line[i-1] or 0)/10)
  local delta=pos-prev
  local dashMark=stripe(course,"BestLine",(prev+pos)/2,V(.28,.08,delta.Magnitude*.77),gold)
  dashMark.CFrame=CFrame.lookAt((prev+pos)/2,pos)
 end
end
local function step()
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local now=workspace:GetServerTimeNow()
 local armed=(player.Character and player.Character:GetAttribute("VolleyDuoUntil") or 0)-now
 volley(root~=nil and armed>0,"DUO   /   "..math.ceil(armed).."s to serve","Trade 3 returns together")
 local at=player:GetAttribute("DashStarts")
 local post=workspace:FindFirstChild("ScreamSimulatorWorld")
 local markers=post and post:FindFirstChild("QuestObjects")
 local origin=markers and markers:FindFirstChild("BoardwalkStart")
 local flagLoaded=origin and origin:FindFirstChild("TimingFlag")
 local prompt=origin and origin:FindFirstChildOfClass("ProximityPrompt")
 local replay=prompt and prompt:GetAttribute("VisitRematch")
 local binding=prompt and prompt.KeyboardKeyCode.Name or "F"
 local input=game:GetService("UserInputService").PreferredInput
 if input==Enum.PreferredInput.Gamepad and prompt then binding=prompt.GamepadKeyCode.Name:gsub("Button","") end
 local hint=input==Enum.PreferredInput.Touch and "Hold prompt" or "Hold "..binding
 dash(root~=nil and not at,"BOARDWALK DASH",replay and hint.." west of line" or "25s east · replay after claim")
 for _,entry in lights do
  if entry[3]==-1 then entry[1].Transparency=flagLoaded and 0 or 1 end
  local lit=at and at-now<=4-entry[2]
  local color=if not at then gold elseif lit then mint else night
  if entry[1].Color~=color then entry[1].Color=color end
 end
 if not root or not at then clear();return end
 local raw=player:GetAttribute("DashTrail")
 if loadedAt~=at or loadedTrail~=raw then load(at,raw) end
 local delta=now-at
 local class=player:GetAttribute("DashClass") or ""
 if delta<0 then
  timer(true,string.format("%s   /   %.1f",class,-delta),"Hold here · sprint east →",start+V(3,5,0))
 else
  local gate=math.clamp(player:GetAttribute("DashGate") or 1,1,rules.Splits)
  local label=gate==rules.Splits and "FINISH" or "GATE "..gate.."/"..rules.Splits
  local split=player:GetAttribute("DashSplit")
  timer(true,string.format("%s    %.1fs",label,delta),
   (split and split~="") and split or class.." · Go east →",V(start.X+span*gate/rules.Splits,7,start.Z))
 end
end
local last=0
local heartbeat=game:GetService("RunService").Heartbeat:Connect(function()
 local now=os.clock()
 if now>=last then
  step();last=now+(course and .1 or .35)
 end
end)
script.Destroying:Connect(function() heartbeat:Disconnect();localArt:Destroy() end)
