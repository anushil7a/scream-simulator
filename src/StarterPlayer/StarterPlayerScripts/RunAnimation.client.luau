-- Additive locomotion and combat poses. Inputs never originate in this animation layer.
-- Default Roblox locomotion remains underneath; offsets are removed before each animation step.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local destroyed=false
-- Terminal startup fence before any dependency can yield.
script.Destroying:Connect(function() destroyed=true end)
local replicated=game:GetService("ReplicatedStorage")
local shared=replicated:WaitForChild("Shared");if destroyed then return end
local configModule=shared:WaitForChild("Config");if destroyed then return end
local Config=require(configModule);if destroyed then return end
local rigs,watchers,connections={},{},{}
-- Mirror accepted effect pulses on each observer. Only the animated rig turns.
local function resetTravel(rig)
 rig.travelSince=nil;rig.travelSamples=0
end
local function clearFacing(rig)
 resetTravel(rig)
 rig.beamMode=nil;rig.beamUntil=nil;rig.beamYaw=nil;rig.displayYaw=nil;rig.relativeYaw=nil
end
local function resetAction(rig)
 clearFacing(rig)
 rig.charge=0;rig.blend=0;rig.airborne=false;rig.landing=0
 rig.wasSustained=false;rig.sustainedStart=nil;rig.sustainedEnd=nil
 rig.airBlend=0;rig.jumpPitch=0;rig.drop=0;rig.impact=0
end
local function ease(t)
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
-- The server has already accepted the shot when the player draws in.
-- Repeated pulses never reset the anticipation, sweep or breathing cycle.
local function brace(pose,age,charge,quiet,equipped)
 local wind=quiet and 0 or 1-ease((age-.065)/.16)
 local extend=quiet and 0 or math.sin(math.pi*math.clamp((age-.07)/.23,0,1))
 local breath=quiet and 0 or math.sin(age*5.6)*ease((age-.18)/.18)
 local lead=CFrame.Angles(.35+.78*wind-.19*extend+.062*breath,-.12,-.88+.64*wind-.15*extend)
 pose("Left Shoulder",lead,false,charge);pose("LeftShoulder",lead,false,charge)
 pose("LeftElbow",CFrame.Angles(.45+.53*wind+.08*breath,0,0),false,charge)
 pose("LeftWrist",CFrame.Angles(-.18,0,-.16),false,charge)
 if not equipped then
  local trail=CFrame.Angles(-.8+1.24*wind-.23*extend-.07*breath,.13,.48-.27*wind+.08*extend)
  pose("Right Shoulder",trail,false,charge);pose("RightShoulder",trail,false,charge)
  pose("RightElbow",CFrame.Angles(.62+.29*wind-.13*extend,0,0),false,charge)
  pose("RightWrist",CFrame.Angles(.13,0,.12),false,charge)
 end
 -- Counter the chest's pitch and roll to keep the face on the firing line.
 local lean=(.112-.23*wind+.10*extend+.022*breath)*charge
 local bank=(.055-.10*wind+.035*extend)*charge
 pose("Waist",CFrame.Angles(lean,0,bank))
 pose("Neck",CFrame.Angles(-lean,0,-bank))
end
local function heading(direction)
 if direction.X^2+direction.Z^2<.0001 then return nil end
 return math.atan2(-direction.X,-direction.Z)
end
local function beamEvent(kind,_position,id,colorOrSequence,direction,length,_width,_audio,_level,sequence,sender,identified)
 if kind~="SustainedBeam" and kind~="TestBeam" and kind~="SustainedBeamEnd" and kind~="TestBeamEnd" then return end
 local player=Players:GetPlayerByUserId(id)
 local rig=player and rigs[player]
 local links=player and watchers[player]
 if not links then return end
 local ended=kind=="SustainedBeamEnd" or kind=="TestBeamEnd"
 if ended then sender=direction;identified=length end
 if identified==true and player~=sender then return end
 local mode=if ended then string.sub(kind,1,-4) else kind
 if ended then sequence=colorOrSequence end
 -- The server numbers the two attack modes independently for each player.
 -- Retain their last sequence through respawn, even while no rig is bound.
 local cast=links[mode]
 if sequence~=nil then
  if type(sequence)~="number" or sequence%1~=0 or sequence<1 then return end
  if cast and (sequence<cast.id or sequence==cast.id and cast.closed) then return end
  local now=workspace:GetServerTimeNow()
  if not cast or sequence>cast.id then
   -- Four seconds of server sustain plus one final half-second pose lease.
   cast={id=sequence,deadline=now+4.5};links[mode]=cast
  end
  if ended then cast.closed=true end
  if now>=cast.deadline then return end
 elseif cast then return end
 if not rig or player.Character~=rig.character then return end
 if ended then
  if rig.beamMode and kind==rig.beamMode.."End" then rig.beamUntil=nil end
  return
 end
 if length<.05 then rig.beamUntil=nil;return end
 rig.beamMode=kind
 rig.beamUntil=math.min(workspace:GetServerTimeNow()+.5,cast and cast.deadline or math.huge)
 rig.beamYaw=heading(direction) or rig.beamYaw
end
task.spawn(function()
 local remotes=replicated:WaitForChild("ScreamRemotes",30)
 if destroyed or not remotes then return end
 local effect=remotes:WaitForChild("Effect",30)
 if destroyed or not effect then return end
 table.insert(connections,effect.OnClientEvent:Connect(beamEvent))
end)
local function facingOffset(rig,now,dt)
 if not rig.beamYaw then return end
 if not rig.beamUntil or now>=rig.beamUntil then
  -- Recover relative to locomotion so turning cannot keep the cast pose alive.
  local remaining=(rig.relativeYaw or 0)*math.exp(-22*dt)
  if math.abs(remaining)<.005 then clearFacing(rig);return end
  rig.relativeYaw=remaining
  rig.displayYaw=nil
  return remaining
 end
 local rootYaw=heading(rig.root.CFrame.LookVector)
 if not rootYaw then clearFacing(rig);return end
 local from=rig.displayYaw or rootYaw
 -- Take the short arc across +/-pi, even when locomotion reverses under a cast.
 local delta=(rig.beamYaw-from+math.pi)%(2*math.pi)-math.pi
 rig.displayYaw=from+delta*(1-math.exp(-22*dt))
 rig.relativeYaw=(rig.displayYaw-rootYaw+math.pi)%(2*math.pi)-math.pi
 return rig.relativeYaw
end
-- Keep leg swing on the travel axis during a lateral cast. A sine envelope
-- makes the split continuous at the +/-pi seam and zero for straight travel.
local function strideTurn(yaw,speed,grounded,hasWaist)
 local side=grounded and math.sin(yaw)*math.clamp((speed-2)/8,0,1) or 0
 local waist=hasWaist and side*math.rad(45) or 0
 return yaw-waist,waist,-side*math.rad(hasWaist and 45 or 68)
end
-- The observer may lack the runway entirely. Infer only a visual stride from
-- sustained level travel, never input permissions, sprint, or landing state.
local function remoteStride(rig,player,speed,vertical,now)
 if player==Players.LocalPlayer or speed<3 or math.abs(vertical)>2 or player:GetAttribute("TestFlight") then
  resetTravel(rig);return false
 end
 local state=rig.humanoid:GetState()
 if state~=Enum.HumanoidStateType.Running and state~=Enum.HumanoidStateType.Freefall then
  resetTravel(rig);return false
 end
 local y=rig.root.Position.Y
 if not rig.travelSince or now-rig.travelLast>.15 or math.abs(y-rig.travelY)>.18 then
  rig.travelSince=now;rig.travelY=y;rig.travelSamples=0
 end
 rig.travelLast=now;rig.travelSamples+=1
 return rig.travelSamples>=4 and now-rig.travelSince>=.14
end
-- Local, nonphysical board. The server handles speed and publishes riding state.
-- A split tail and a five-band meter frame the rider, leaving the centre clear.
local function makeBoard()
 local model=Instance.new("Model");model.Name="EchoBoard"
 local ink,teal,ice,gold=Color3.fromRGB(19,29,56),Color3.fromRGB(21,103,125),Color3.fromRGB(86,240,241),Color3.fromRGB(255,183,67)
 local function panel(name,color,size,frame,glow)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=frame;p.Color=color
  p.Material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.Anchored=true;p.CastShadow=false;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.Parent=model
  return p
 end
 local deck=panel("Deck",ink,Vector3.new(2.54,.19,4.12),CFrame.identity)
 model.PrimaryPart=deck
 panel("Keel",teal,Vector3.new(2.26,.10,4.32),CFrame.new(0,-.127,0))
 panel("Kick",teal,Vector3.new(2.08,.15,1.32),CFrame.new(0,.14,-2.60)*CFrame.Angles(.22,0,0))
 panel("Beak",gold,Vector3.new(1.36,.11,.46),CFrame.new(0,.31,-3.34)*CFrame.Angles(.28,0,0),true)
 panel("Monitor",ink,Vector3.new(1.57,.18,1.17),CFrame.new(0,.024,2.32)*CFrame.Angles(-.08,0,0))
 local wake={}
 for _,side in {-1,1} do
  panel("Rail",ice,Vector3.new(.13,.14,3.94),CFrame.new(1.30*side,.018,-.14),true)
  panel("Tip",ice,Vector3.new(.15,.14,1.56),CFrame.new(1.07*side,.14,-2.64)*CFrame.Angles(.21,.36*side,0),true)
  local sweep=CFrame.new(1.17*side,.16,2.42)*CFrame.Angles(-.19,.30*side,0)
  panel("Sweep",teal,Vector3.new(.64,.20,2.14),sweep)
  panel("Stripe",gold,Vector3.new(.14,.042,1.97),sweep*CFrame.new(.16*side,.116,.05),true)
  panel("Jet",ice,Vector3.new(.46,.13,.26),sweep*CFrame.new(0,0,1.12),true)
  panel("Split",ice,Vector3.new(.12,.04,1.21),CFrame.new(.49*side,.117,-1.55)*CFrame.Angles(0,.99*side,0),true)
  local a,b=Instance.new("Attachment"),Instance.new("Attachment")
  a.Position=sweep*Vector3.new(.21*side,0,1.18);b.Position=sweep*Vector3.new(-.21*side,0,1.18)
  a.Parent=deck;b.Parent=deck
  local ribbon=Instance.new("Trail");ribbon.Name="Wake";ribbon.Enabled=false
  ribbon.Attachment0=a;ribbon.Attachment1=b;ribbon.Lifetime=.15
  ribbon.Color=ColorSequence.new(ice,teal);ribbon.Transparency=NumberSequence.new(.25,1)
  ribbon.WidthScale=NumberSequence.new(1,0);ribbon.FaceCamera=true;ribbon.Parent=deck
  table.insert(wake,ribbon)
 end
 local meters={}
 for i,length in {.27,.54,.82,.42,.31} do
  meters[i]=panel("Meter",i==3 and gold or ice,Vector3.new(.17,.034,length),
   CFrame.new(0,.132,2.35)*CFrame.Angles(-.08,0,0)*CFrame.new((i-3)*.28,0,0),true)
 end
 local filter=RaycastParams.new()
 filter.FilterType=Enum.RaycastFilterType.Exclude;filter.RespectCanCollide=true;filter.IgnoreWater=true
 return {model=model,wake=wake,meters=meters,filter=filter}
end
local function stow(rig)
 if rig.board then rig.board.model:Destroy();rig.board=nil end
end
local function ride(rig,pose,quiet,equipped,body,phase)
 local root,h=rig.root,rig.humanoid
 local camera=workspace.CurrentCamera
 if not camera or (camera.CFrame.Position-root.Position).Magnitude>210 then stow(rig);return end
 if not rig.board then
  rig.board=makeBoard()
  rig.board.filter.FilterDescendantsInstances={rig.character}
 end
 local board=rig.board
 local v=root.AssemblyLinearVelocity
 local speed=math.clamp(Vector3.new(v.X,0,v.Z).Magnitude/Config.EchoBoardSpeed,0,1)
 local height=h.HipHeight+root.Size.Y*.5
 if h.RigType==Enum.HumanoidRigType.R6 then
  local leg=rig.character:FindFirstChild("Left Leg")
  height+=leg and leg.Size.Y or 2
 end
 -- Paving and painted surfaces can sit above the collision shell. Hover over
 -- the ground plane, not the nominal avatar stance or a light's decal.
 local down=Vector3.new(0,-2.85,0)
 local base=root.Position-Vector3.new(0,height,0)
 local hit=workspace:Raycast(base+Vector3.new(0,1.2,0),down,board.filter)
 local normal=Vector3.new(0,1,0)
 if hit and hit.Normal.Y>=.70 and math.abs(hit.Position.Y-base.Y)<.92 then
  normal=hit.Normal
  base=Vector3.new(root.Position.X,hit.Position.Y,root.Position.Z)
 end
 local heading=root.CFrame.LookVector
 local forward=heading-normal*heading:Dot(normal)
 if forward.Magnitude<.01 then stow(rig);return end
 local center=base+Vector3.new(0,.66,0)
 local deckFrame=CFrame.lookAt(center,center+forward.Unit,normal)
 board.model:PivotTo(deckFrame)
 if not board.model.Parent then board.model.Parent=workspace end
 if board.previous and (root.Position-board.previous).Magnitude>24 then
  for _,trail in board.wake do trail:Clear() end
 end
 board.previous=root.Position
 local moving=speed>.12 and not quiet
 if not board.nextMeter or phase>=board.nextMeter or board.moving~=moving then
  board.nextMeter=phase+.07
  for i,bar in board.meters do
   bar.Transparency=moving and (.25+.23*math.sin(phase*9-i*1.2)) or 0
  end
 end
 if board.moving~=moving then
  for _,ribbon in board.wake do ribbon.Enabled=moving;if not moving then ribbon:Clear() end end
  board.moving=moving
 end
 -- Suppress the running cycle while riding, leaving the gear arm free.
 local lean=quiet and .06 or .07+.16*speed
 -- Give the animated skeleton (never the physics root) the same clearance.
 -- A slope needs asymmetric hip offsets so neither boot cuts through a rail.
 local relative=root.CFrame:ToObjectSpace(deckFrame)
 local up=relative.UpVector
 local tilt=relative.Rotation
 if body then pose(body,CFrame.new(0,height+relative.Y+.10,0),false,1) end
 local rise=(.52*up.X+.33*up.Z)/math.max(.65,up.Y)
 for _,name in {"Left Hip","LeftHip"} do pose(name,CFrame.new(0,rise,-.33)*CFrame.Angles(.04,.23,-.07),false,1) end
 for _,name in {"Right Hip","RightHip"} do pose(name,CFrame.new(0,-rise,.33)*CFrame.Angles(.04,.23,.07),false,1) end
 for _,name in {"LeftKnee","RightKnee"} do pose(name,CFrame.identity,false,1) end
 for _,name in {"LeftAnkle","RightAnkle"} do pose(name,tilt,false,1) end
 for _,name in {"Left Shoulder","LeftShoulder"} do pose(name,CFrame.Angles(.18,0,-.68),false,1) end
 if not equipped then
  for _,name in {"Right Shoulder","RightShoulder"} do pose(name,CFrame.Angles(-.26,0,.54),false,1) end
 end
 pose("Waist",CFrame.Angles(-lean,.22,.04),false,1)
 pose("Neck",CFrame.Angles(lean,-.22,-.04),false,1)
end
local function clearRig(player)
 local rig=rigs[player]
 if not rig then return end
 local links=watchers[player]
 if links then
  if links.SustainedBeam then links.SustainedBeam.closed=true end
  if links.TestBeam then links.TestBeam.closed=true end
 end
 stow(rig)
 for _,connection in ipairs(rig.connections) do connection:Disconnect() end
 for joint,offset in pairs(rig.offsets) do
  if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
 end
 rigs[player]=nil
end
local function clearPlayer(player)
 local links=watchers[player]
 if links then for _,connection in ipairs(links) do connection:Disconnect() end end
 watchers[player]=nil;clearRig(player)
end
-- A replacement may enter the model before its endpoints replicate. Keep the
-- working joint until it detaches, then retry the current bindings at pose time.
local function rootLink(joint,root)
 if not joint or not joint.Parent then return nil end
 if joint:IsA("Motor6D") then
  if joint.Part0==root and joint.Part1 then return joint end
 elseif joint:IsA("AnimationConstraint") then
  local a,b=joint.Attachment0,joint.Attachment1
  if a and a.Parent==root and b and b.Parent then return joint end
 end
 return nil
end
local function rootForPose(rig)
 local joints,root=rig.joints,rig.root
 local cached=rig.rootJoint
 local joint=rootLink(cached,root)
 if joint then return joint end
 joint=rootLink(cached and joints[cached.Name],root) or rootLink(joints.RootJoint,root)
  or rootLink(joints.Root,root) or rootLink(joints.RootMotor,root)
 if joint then rig.rootJoint=joint end
 return joint
end
local function watch(player)
 if destroyed or watchers[player] then return end
 local links={};watchers[player]=links
 local function added(character)
  local humanoid=character:WaitForChild("Humanoid",10);local root=character:WaitForChild("HumanoidRootPart",10)
  if destroyed or watchers[player]~=links or not humanoid or not root or player.Character~=character then return end
  clearRig(player)
  local rig={character=character,humanoid=humanoid,root=root,joints={},offsets={},phase=0,blend=0,airborne=false,landing=0,charge=0,connections={}};rigs[player]=rig
  local function collect(item)
   if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
    rig.joints[item.Name]=item
    if rootLink(item,root) then rig.rootJoint=item end
   end
  end
  for _,item in ipairs(character:GetDescendants()) do collect(item) end
  table.insert(rig.connections,character.DescendantAdded:Connect(collect))
 end
 table.insert(links,player.CharacterRemoving:Connect(function(character)
  local rig=rigs[player];if rig and rig.character==character then
   clearRig(player)
  end
 end))
 table.insert(links,player.CharacterAdded:Connect(added));if player.Character then task.spawn(added,player.Character) end
end
table.insert(connections,Players.PlayerAdded:Connect(watch))
table.insert(connections,Players.PlayerRemoving:Connect(clearPlayer))
for _,p in ipairs(Players:GetPlayers()) do watch(p) end
table.insert(connections,Run.PreAnimation:Connect(function()
 for _,rig in pairs(rigs) do for joint,offset in pairs(rig.offsets) do if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end end;table.clear(rig.offsets) end
end))
table.insert(connections,Run.PreSimulation:Connect(function(dt)
 -- Comfort is the viewer's preference, including when observing other players.
 local quiet=Players.LocalPlayer:GetAttribute("BossReducedEffects")~=false or Gui.ReducedMotionEnabled
 for player,rig in pairs(rigs) do
  if not rig.character.Parent then stow(rig);continue end
  local function pose(name,offset,jointSpace,weight,prepend)
   local j=if type(name)=="string" then rig.joints[name] else name
   if j and j.Parent then
    if not jointSpace then
     -- R6 joint bases include quarter turns. Express body motions in the
     -- parent part's axes so forward motion stays forward on both rig types.
     local basis=j:IsA("Motor6D") and j.C0 or j.Attachment0 and j.Attachment0.CFrame or CFrame.identity
     -- R6 hips pivot at opposite outer edges. Turn both around the torso centre.
     if not prepend or (name~="Left Hip" and name~="Right Hip") then basis=basis.Rotation end
     offset=basis:Inverse()*offset*basis
    end
    -- Apply the turn before the animated swing, retaining the reversible offset.
    if prepend then
     local animated=j.Transform
     offset=animated:ToObjectSpace(offset*animated)
    end
    if weight then
     local animated=j.Transform
     offset=animated:ToObjectSpace(animated:Lerp(CFrame.new(animated.Position)*offset,weight))
    end
    j.Transform=j.Transform*offset;rig.offsets[j]=(rig.offsets[j] or CFrame.identity)*offset
   end
  end
  local now=workspace:GetServerTimeNow();local ends=player:GetAttribute("DodgeEnds") or 0;local started=player:GetAttribute("DodgeStarted") or 0
  local grounded=rig.humanoid.FloorMaterial~=Enum.Material.Air
  if not rig.root.Parent or not rig.humanoid.Parent or rig.humanoid.Health<=0 or rig.humanoid.Sit or rig.humanoid.SeatPart or rig.humanoid.PlatformStand or now<(player:GetAttribute("KnockdownEnds") or 0) then
   stow(rig)
   resetAction(rig)
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",-1)
   rig.character:SetAttribute("SprintAnimationBlend",0)
   continue
  end
  local gear=rig.character:FindFirstChild("ProgressionGear")
  local equipped=(gear~=nil and gear:GetAttribute("MountKind")=="hand")
   or rig.character:FindFirstChild("MicroSpeakerAccessory")~=nil
   or rig.character:FindFirstChild("AcademyMegaphoneAccessory")~=nil
  if equipped then
   -- Angle the carrying arm away from the hip in torso space, even on
   -- dodge exit. The weighted firing pose below replaces this at full draw.
   -- Turn the speaker outward as well. A lateral lift alone leaves the
   -- enclosure crossing the upper torso during the idle wrist swing.
   local carry=CFrame.Angles(0,-.26,.33)
   pose("Right Shoulder",carry,false,nil,true);pose("RightShoulder",carry,false,nil,true)
  end
  if (grounded or player~=Players.LocalPlayer) and now>=ends and player:GetAttribute("EchoBoardRiding")==true then
   resetAction(rig)
   ride(rig,pose,quiet,equipped,rootForPose(rig),now)
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",-1)
   rig.character:SetAttribute("SprintAnimationBlend",0)
   continue
  end
  stow(rig)
  if now<ends and started>0 then
   resetAction(rig)
   local t=math.clamp((now-started)/Config.DodgeDuration,0,1)
   local tuck=math.sin(t*math.pi)*(quiet and .48 or 1)
   local side=player:GetAttribute("DodgeSide") or 1
   local front=player:GetAttribute("DodgeForward") or 0
   local rootJoint=rootForPose(rig)
   if rootJoint then
    local roll=CFrame.new(0,-.25*tuck,0)*CFrame.Angles((-.12-.25*front)*tuck,0,-.34*side*tuck)
    local basis=rootJoint:IsA("Motor6D") and rootJoint.C0 or rootJoint.Attachment0 and rootJoint.Attachment0.CFrame or CFrame.identity
    local offset=basis:Inverse()*roll*basis
    pose(rootJoint,offset,true)
   end
   local drive=side-.75*front
   local left=CFrame.Angles((-.31+.62*drive)*tuck,0,-.22*tuck)
   local right=CFrame.Angles((-.31-.62*drive)*tuck,0,.22*tuck)
   pose("Left Shoulder",left);pose("LeftShoulder",left)
   pose("Right Shoulder",right);pose("RightShoulder",right)
   pose("LeftElbow",CFrame.Angles(.74*tuck,0,0))
   pose("RightElbow",CFrame.Angles(.74*tuck,0,0))
   pose("Neck",CFrame.Angles(.12*tuck,0,.17*side*tuck))
   for _,name in ipairs({"Left Hip","Right Hip","LeftHip","RightHip"}) do pose(name,CFrame.Angles(.3*tuck,0,0)) end
   for _,name in ipairs({"LeftKnee","RightKnee"}) do pose(name,CFrame.Angles(-.45*tuck,0,0)) end
   pose("Waist",CFrame.Angles(-.12*tuck,0,0))
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",t)
   rig.character:SetAttribute("SprintAnimationBlend",0)
   continue
  end
  rig.character:SetAttribute("RollAnimationProgress",-1)
  rig.character:SetAttribute("DodgeAnimationProgress",-1)
  local v=rig.root.AssemblyLinearVelocity;local speed=Vector3.new(v.X,0,v.Z).Magnitude
  local sprinting=player:GetAttribute("Sprinting") and speed>3 and rig.humanoid.FloorMaterial~=Enum.Material.Air and now>=(player:GetAttribute("KnockdownEnds") or 0)
  local lastBlend=rig.blend
  rig.blend+=((sprinting and 1 or 0)-rig.blend)*math.min(dt*12,1)
  -- Both attack modes use accepted server state; movement input never fires attacks.
  -- Sustained attacks hold the existing braced scream pose until cancellation,
  -- then blend back into the default Animator instead of snapping to idle.
  local yaw=facingOffset(rig,now,dt)
  if grounded and rig.travelSince then resetTravel(rig) end
  if yaw then
   -- A streamed joint can be discovered before its attachments arrive.
   local joint=rootForPose(rig)
   if joint then
    local waist=rig.joints.Waist
    local ready=waist and waist.Parent and (waist:IsA("Motor6D") and waist.Part0 and waist.Part1
     or waist:IsA("AnimationConstraint") and waist.Attachment0 and waist.Attachment1)
    -- Anchored assemblies can carry conveyor velocity without moving.
    local walking=not rig.root.Anchored and (grounded or remoteStride(rig,player,speed,v.Y,now))
    local pelvis,twist,hips=strideTurn(yaw,speed,walking,ready)
    pose(joint,CFrame.Angles(0,pelvis,0))
    if twist~=0 then pose("Waist",CFrame.Angles(0,twist,0),false,nil,true) end
    if hips~=0 then
     local turn=CFrame.Angles(0,hips,0)
     pose("LeftHip",turn,false,nil,true);pose("RightHip",turn,false,nil,true)
     pose("Left Hip",turn,false,nil,true);pose("Right Hip",turn,false,nil,true)
    end
   end
  end
  local sustained=player:GetAttribute("SustainedActive")==true
  if sustained then
   -- Active and EndsAt replicate independently. An expired server deadline
   -- must release the brace even before the inactive flag reaches an observer.
   local untilTime=player:GetAttribute("SustainedEndsAt")
   if type(untilTime)=="number" and now>=untilTime then sustained=false end
  end
  if rig.beamMode=="TestBeam" and rig.beamUntil and now<rig.beamUntil then sustained=true end
  if sustained and not rig.wasSustained then
   rig.sustainedStart=now;rig.sustainedEnd=nil
  elseif not sustained and rig.wasSustained then
   rig.sustainedEnd=now
  end
  rig.wasSustained=sustained
  local capturing=(player:GetAttribute("CaptureStarted") or 0)>0
  local charging=capturing or sustained
  rig.charge+=((charging and 1 or 0)-rig.charge)*(1-math.exp(-dt*14))
  if not charging and rig.charge<.002 then rig.charge=0;rig.sustainedStart=nil end
  local released=math.max(player:GetAttribute("ScreamReleased") or 0,rig.sustainedEnd or 0)
  local age=now-released
  local recoil=not charging and age>=0 and age<.36 and math.sin(age/.36*math.pi)*(quiet and .25 or 1) or 0
  local charge=rig.charge
  if charge>0 then
   if rig.sustainedStart and not capturing then
    -- Freeze the last phase during release as the Animator regains control.
    brace(pose,(rig.sustainedEnd or now)-rig.sustainedStart,charge,quiet,equipped)
   else
    local ready=CFrame.Angles(-.65*charge,0,-.32*charge)
    pose("Left Shoulder",ready);pose("LeftShoulder",ready)
    if not equipped then
     local back=CFrame.Angles(-.65*charge,0,.32*charge)
     pose("Right Shoulder",back);pose("RightShoulder",back)
    end
    pose("Waist",CFrame.Angles(.12*charge,0,0))
    pose("Neck",CFrame.Angles(-.12*charge,0,0))
   end
   -- Keep the existing hand gear level even while the legs sprint.
   if equipped then
    local wrist=rig.joints.RightWrist
    local hold=CFrame.Angles(wrist and wrist.Parent and .95 or .6,0,-.15)
    pose("Right Shoulder",hold,false,charge);pose("RightShoulder",hold,false,charge)
    if wrist and wrist.Parent then
     pose("RightElbow",CFrame.identity,false,charge)
     pose("RightWrist",CFrame.Angles(-.85,0,0),false,charge)
    end
   end
  end
  if recoil>0 then
   local catch=CFrame.Angles(-.44*recoil,0,-.14*recoil)
   local recover=CFrame.Angles((equipped and -.3 or .27)*recoil,0,.18*recoil)
   pose("Left Shoulder",catch);pose("LeftShoulder",catch)
   pose("Right Shoulder",recover);pose("RightShoulder",recover)
   pose("Waist",CFrame.Angles(-.22*recoil,0,0))
   pose("Neck",CFrame.Angles(.11*recoil,0,0))
  end
  -- Smooth through the apex. A stronger landing needs an actual downward
  -- velocity, so terrain seams and streamed-out floors cannot fake a jolt.
  local state=not grounded and rig.humanoid:GetState()
  local jumping=(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall)
   and not player:GetAttribute("TestFlight")
  if rig.airborne and grounded then rig.landing=now;rig.impact=rig.drop end
  rig.airborne=jumping
  rig.drop=jumping and math.max(rig.drop or 0,math.clamp((-v.Y-7)/34,0,1)) or 0
  local mix=1-math.exp(-dt*22)
  rig.airBlend=(rig.airBlend or 0)*(1-mix)+(jumping and mix or 0)
  local air=rig.airBlend*(quiet and .34 or 1)
  local elapsed=now-rig.landing
  local land=grounded and elapsed>=0 and elapsed<.24 and math.sin(elapsed/.24*math.pi)*(rig.impact or 0)*(quiet and .32 or 1) or 0
  if air>.002 or land>0 then
   rig.jumpPitch=(rig.jumpPitch or 0)*(1-mix)+math.clamp(v.Y/24,-1,1)*mix
   local pitch=rig.jumpPitch
   local lead=CFrame.Angles(air*(.23+.26*pitch)+.15*land,0,0)
   local rear=CFrame.Angles(air*(-.15-.12*pitch)+.08*land,0,0)
   pose("Left Hip",lead);pose("LeftHip",lead)
   pose("Right Hip",rear);pose("RightHip",rear)
   pose("LeftKnee",CFrame.Angles(-air*(.31+.16*pitch)-.42*land,0,0))
   pose("RightKnee",CFrame.Angles(-air*(.39-.12*pitch)-.31*land,0,0))
   pose("Waist",CFrame.Angles(-.15*land,0,0))
   local spread=(air*.32+land*.27)*(1-charge)
   local left=CFrame.Angles(.23*pitch*spread,0,-spread)
   local right=CFrame.Angles(-.31*pitch*spread,0,spread)
   pose("Left Shoulder",left);pose("LeftShoulder",left)
   pose("Right Shoulder",right);pose("RightShoulder",right)
  else
   rig.jumpPitch=0
  end
  if rig.blend<.01 then
   if lastBlend>=.01 then rig.character:SetAttribute("SprintAnimationBlend",0) end
   if not sprinting then rig.blend=0 end
   continue
  end
  rig.phase+=dt*13
  local lean=rig.blend*(quiet and .45 or 1)
  local swing=math.sin(rig.phase)*.32*lean
  local arm=swing*(1-charge)
  for _,spec in ipairs({{"Left Shoulder",arm},{"Right Shoulder",-arm},{"Left Hip",-swing},{"Right Hip",swing},{"LeftShoulder",arm},{"RightShoulder",-arm},{"LeftHip",-swing},{"RightHip",swing},{"LeftKnee",math.max(0,swing)*.7},{"RightKnee",math.max(0,-swing)*.7}}) do pose(spec[1],CFrame.Angles(spec[2],0,0)) end
  pose("Waist",CFrame.Angles(-.14*lean,math.sin(rig.phase)*.04*lean,0));rig.character:SetAttribute("SprintAnimationBlend",rig.blend)
 end
end))
script.Destroying:Connect(function()
 destroyed=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for player in pairs(watchers) do clearPlayer(player) end
end)
