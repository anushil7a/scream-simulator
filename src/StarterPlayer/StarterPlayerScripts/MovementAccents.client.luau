-- Owner-only footwork. A single short burst may be alive. No collision,
-- movement, damage, or new remote traffic. Board and dodge own their trails.
local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local up=Vector3.yAxis
local ivory=Color3.fromRGB(255,243,199)
local honey=Color3.fromRGB(255,196,88)
local mist=Color3.fromRGB(157,238,240)
local soft={[Enum.Material.Sand]=true,[Enum.Material.Grass]=true,[Enum.Material.Ground]=true}
local filter=RaycastParams.new()
filter.FilterType=Enum.RaycastFilterType.Exclude
filter.RespectCanCollide=true
filter.IgnoreWater=false
local pool={}
local anchor,motion
local used,birth,duration,nextDraw=0,0,0,0

local function clear()
 for i=1,used do pool[i].beam.Enabled=false end
 used=0
end
local function reset()
 clear()
 motion=nil
 filter.FilterDescendantsInstances={}
end
local function stroke(origin,delta,width,color,delay)
 used+=1
 local slot=pool[used]
 if not slot then
  local a,b=Instance.new("Attachment"),Instance.new("Attachment")
  a.Parent=anchor;b.Parent=anchor
  local beam=Instance.new("Beam")
  beam.Name="Footstroke"
  beam.Enabled=false
  beam.FaceCamera=true
  beam.Segments=1
  beam.LightInfluence=.12
  beam.LightEmission=.48
  beam.Transparency=NumberSequence.new(.06,.48)
  beam.Attachment0=a;beam.Attachment1=b
  beam.Parent=anchor
  slot={beam=beam,a=a,b=b}
  pool[used]=slot
 end
 slot.origin=origin;slot.delta=delta;slot.width=width;slot.delay=delay
 slot.beam.Color=ColorSequence.new(color,color:Lerp(ivory,.54))
end
local function start(position,kind,now,life)
 clear()
 if not anchor then
  anchor=Instance.new("Part")
  anchor.Name="FootworkAccents"
  anchor.Transparency=1;anchor.Anchored=true
  anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false;anchor.CastShadow=false
  anchor.Size=Vector3.new(.1,.1,.1)
  anchor.Parent=workspace
 end
 anchor.CFrame=CFrame.new(position)
 anchor:SetAttribute("Motion",kind)
 birth,duration,nextDraw=now,life,now
end
local function draw(now)
 local age=(now-birth)/duration
 if age>=1 then clear();return end
 if now<nextDraw then return end
 nextDraw=now+1/45
 for i=1,used do
  local slot=pool[i]
  local t=(age-slot.delay)/(1-slot.delay)
  if t<0 then continue end
  -- The tip races ahead. A delayed heel catches it as the line thins.
  slot.a.Position=slot.origin+slot.delta*(t*t*t)
  slot.b.Position=slot.origin+slot.delta*(1-.63*(1-t)^3)
  local width=slot.width*(1-t*t*t)
  slot.beam.Width0=width
  slot.beam.Width1=width*.035
  slot.beam.Enabled=true
 end
end

local function kick(c,root,now)
 local frame=root.CFrame
 local left=c:FindFirstChild("LeftFoot") or c:FindFirstChild("Left Leg")
 local right=c:FindFirstChild("RightFoot") or c:FindFirstChild("Right Leg")
 if not left or not right then return end
 start(root.Position,"Kick",now,.235)
 -- Opposed slashes from the actual animated soles. The second foot
 -- contributes a shorter, delayed stroke on the rising knee.
 for side,boot in {[-1]=left,[1]=right} do
  local from=boot.Position-root.Position-up*(boot.Size.Y*.37)
  local wing=frame.RightVector*side
  local aft=-frame.LookVector
  local axis=wing*.72+aft*.42-up
  local length=side<0 and 3.25 or 2.26
  local edge=from+axis*.64
  stroke(from,axis*length,.34,ivory,side<0 and 0 or .09)
  stroke(edge,(axis+wing*.78)*1.28,.16,honey,.12)
  if not input.TouchEnabled then
   stroke(from-wing*.15,(aft*.76+wing*.1-up)*(length*.65),.13,mist,.19)
  end
 end
end

-- Tangent-plane directions in forward, sideways, reach and delay. Uneven
-- spacing leaves the route ahead clear, even on the heavier landing.
local fan={{-.72,-.75,1.1,0},{.16,.99,.88,0},{.44,-.88,.66,.15},
 {-.85,.46,1,.19},{-.39,-.92,.53,.12},{-.2,.97,.64,.26},{-.99,-.21,.82,.08}}
local function ground(root,h,v,now,impact)
 local floor=h.FloorMaterial
 if floor==Enum.Material.Air or floor==Enum.Material.Water then return end
 local hit=workspace:Raycast(root.Position,-up*math.max(5,h.HipHeight+root.Size.Y*.5+2),filter)
 if not hit or hit.Material~=floor or hit.Normal.Y<.55 then return end
 local n=hit.Normal
 local heading=Vector3.new(v.X,0,v.Z)
 if heading.Magnitude<2 then heading=root.CFrame.LookVector end
 local f=heading-n*heading:Dot(n)
 if f.Magnitude<.01 then return end
 f=f.Unit
 local across=f:Cross(n)
 local surface=hit.Instance==workspace.Terrain and workspace.Terrain:GetMaterialColor(floor) or hit.Instance.Color
 local grain=surface:Lerp(ivory,soft[floor] and .42 or .62)
 local mobile=input.TouchEnabled
 if impact then
  local power=math.clamp((impact-27)/42,0,1)
  local reach=(1.32+1.12*power)*(soft[floor] and .84 or 1)
  start(hit.Position,"Landing",now,.175+.09*power)
  for i=1,mobile and 4 or power>.5 and 7 or 5 do
   local row=fan[i]
   local dir=f*row[1]+across*row[2]
   local lift=i%2==1 and .075 or (soft[floor] and .52 or .27)*(.65+power)
   stroke(dir*.36+n*.08,dir*(row[3]*reach)+n*lift,.13+.066*power,i==1 and ivory or grain,row[4])
  end
 else
  start(hit.Position,"Sprint",now,.165)
  local heel=across*.44+n*.12
  stroke(heel,-f*2.44+across*.39+n*.22,.14,ivory,0)
  stroke(-across*.48+n*.10,-f*1.79-across*.57+n*.36,.13,grain,.13)
  stroke(heel-f*.37,-f*1.32+across*.84+n*.35,.085,honey,.19)
  if not mobile then stroke(-across*.22+n*.16,-f*2.9+n*.56,.076,grain,.09) end
 end
end
local function comfort()return gui.ReducedMotionEnabled end
local function blocked(c,now)
 if player:GetAttribute("BossReducedEffects")~=false or player:GetAttribute("TestFlight")
  or player:GetAttribute("EchoBoardRiding") or player:GetAttribute("SustainedActive")
  or player:GetAttribute("BossCombatHint") or player:GetAttribute("ArenaBossCombatHint")
  or now<(c:GetAttribute("TrainingStrikeAt") or 0) or now<(player:GetAttribute("DodgeEnds") or 0)
  or now<(player:GetAttribute("KnockdownEnds") or 0) or gui.MenuIsOpen then return true end
 local ok,reduced=pcall(comfort)
 if not ok or reduced~=false then return true end
 local screen=player:FindFirstChildOfClass("PlayerGui")
 local ui=screen and screen:FindFirstChild("ScreamUI")
 if not ui or not ui.Enabled or screen:GetAttribute("PartyOpen") then return true end
 for _,name in {"Menu","Conversation","TestPanel"} do
  local panel=ui:FindFirstChild(name)
  if panel and panel.Visible then return true end
 end
 return false
end

local function step()
 local c=player.Character
 local root=c and c:FindFirstChild("HumanoidRootPart")
 local h=c and c:FindFirstChildOfClass("Humanoid")
 local now=workspace:GetServerTimeNow()
 if not root or not h or not c.Parent or h.Health<=0 or root.Anchored or h.Sit or h.SeatPart or h.PlatformStand
  or blocked(c,now) then
  if motion then reset() end
  return
 end
 local air=h.FloorMaterial==Enum.Material.Air
 -- DodgeDrive writes this root stamp only after accepting the local impulse.
 local extra=root:GetAttribute("ExtraJumpAt")
 local sprint=player:GetAttribute("Sprinting")==true
 local m=motion
 if not m or m.root~=root or now-m.time>.25 or (root.Position-m.position).Magnitude>24 then
  clear()
  filter.FilterDescendantsInstances={c}
  motion={root=root,position=root.Position,time=now,air=air,extra=extra,sprint=sprint}
  return
 end
 m.time=now;m.position=root.Position
 local v=root.AssemblyLinearVelocity
 -- A sprint can replicate before the avatar has accelerated. Remember
 -- that edge briefly, but never spend it after a jump, pause or release.
 if not sprint or air or m.air or (m.pushUntil and now>=m.pushUntil) then
  m.pushUntil=nil
 elseif not m.sprint and now>=(m.nextPush or 0) then
  m.pushUntil=now+.22
 end
 if air then
  if not m.air then m.start=now;m.fall=0 end
  if extra~=m.extra and type(extra)=="number" and now>=extra and now-extra<=.35 and v.Y>0 then
   m.start=now;m.fall=0
   kick(c,root,now)
  end
  if m.start then m.fall=math.max(m.fall,-v.Y) end
 elseif m.air then
  -- Match CueAudioMix's airborne duration and downward speed thresholds.
  if m.start and now-m.start>=.16 and m.fall>=27 then ground(root,h,v,now,m.fall) end
  m.start=nil
 elseif m.pushUntil and v.X*v.X+v.Z*v.Z>36 then
  m.pushUntil=nil
  m.nextPush=now+.55
  ground(root,h,v,now)
 end
 m.air=air;m.extra=extra;m.sprint=sprint
 if used>0 then draw(now) end
end
local heartbeat=run.Heartbeat:Connect(step)
local removing=player.CharacterRemoving:Connect(reset)
script.Destroying:Connect(function()
 heartbeat:Disconnect();removing:Disconnect()
 reset()
 if anchor then anchor:Destroy() end
 table.clear(pool)
end)
