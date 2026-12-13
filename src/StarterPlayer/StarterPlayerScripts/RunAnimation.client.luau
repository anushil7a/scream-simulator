-- Additive locomotion and combat poses. Inputs never originate in this animation layer.
-- Default Roblox locomotion remains underneath; offsets are removed before each animation step.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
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
local function heading(direction)
 if direction.X^2+direction.Z^2<.0001 then return nil end
 return math.atan2(-direction.X,-direction.Z)
end
local function beamEvent(kind,_position,id,_color,direction,length)
 if kind~="SustainedBeam" and kind~="TestBeam" and kind~="SustainedBeamEnd" and kind~="TestBeamEnd" then return end
 local player=Players:GetPlayerByUserId(id)
 local rig=player and rigs[player]
 if not rig or player.Character~=rig.character then return end
 if kind=="SustainedBeamEnd" or kind=="TestBeamEnd" then
  if rig.beamMode and kind==rig.beamMode.."End" then rig.beamUntil=nil end
  return
 end
 if length<.05 then rig.beamUntil=nil;return end
 rig.beamMode=kind
 rig.beamUntil=workspace:GetServerTimeNow()+.5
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
local function clearRig(player)
 local rig=rigs[player]
 if not rig then return end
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
 for player,rig in pairs(rigs) do
  if not rig.character.Parent then continue end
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
  if rig.airborne and grounded then rig.landing=now end
  rig.airborne=not grounded
  if not rig.root.Parent or not rig.humanoid.Parent or rig.humanoid.Health<=0 or rig.humanoid.Sit or rig.humanoid.SeatPart or rig.humanoid.PlatformStand or now<(player:GetAttribute("KnockdownEnds") or 0) then
   clearFacing(rig)
   rig.charge=0;rig.blend=0;rig.airborne=false;rig.landing=0;rig.wasSustained=false;rig.sustainedStart=0;rig.sustainedEnd=0
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",-1)
   rig.character:SetAttribute("SprintAnimationBlend",0)
   continue
  end
  if now<ends and started>0 then
   clearFacing(rig)
   rig.charge=0
   local t=math.clamp((now-started)/Config.DodgeDuration,0,1);local tuck=math.sin(t*math.pi)
   local rootJoint=rootForPose(rig)
   if rootJoint then
    local side=player:GetAttribute("DodgeSide") or 1
    local front=player:GetAttribute("DodgeForward") or 0
    local roll=CFrame.new(0,-.25*tuck,0)*CFrame.Angles((-.12-.25*front)*tuck,0,-.34*side*tuck)
    local basis=rootJoint:IsA("Motor6D") and rootJoint.C0 or rootJoint.Attachment0 and rootJoint.Attachment0.CFrame or CFrame.identity
    local offset=basis:Inverse()*roll*basis
    pose(rootJoint,offset,true)
   end
   for _,name in ipairs({"Left Shoulder","Right Shoulder","LeftShoulder","RightShoulder"}) do pose(name,CFrame.Angles(-.65*tuck,0,0)) end
   for _,name in ipairs({"Left Hip","Right Hip","LeftHip","RightHip"}) do pose(name,CFrame.Angles(.3*tuck,0,0)) end
   for _,name in ipairs({"LeftKnee","RightKnee"}) do pose(name,CFrame.Angles(-.45*tuck,0,0)) end
   pose("Waist",CFrame.Angles(-.12*tuck,0,0))
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",t)
   continue
  end
  rig.character:SetAttribute("RollAnimationProgress",-1)
  rig.character:SetAttribute("DodgeAnimationProgress",-1)
  local v=rig.root.AssemblyLinearVelocity;local speed=Vector3.new(v.X,0,v.Z).Magnitude
  local sprinting=player:GetAttribute("Sprinting") and speed>3 and rig.humanoid.FloorMaterial~=Enum.Material.Air and now>=(player:GetAttribute("KnockdownEnds") or 0)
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
  local sustained=player:GetAttribute("SustainedActive")==true or (rig.beamMode=="TestBeam" and rig.beamUntil~=nil and now<rig.beamUntil)
  if sustained and not rig.wasSustained then rig.sustainedStart=now elseif not sustained and rig.wasSustained then rig.sustainedEnd=now end
  rig.wasSustained=sustained
  local charging=(player:GetAttribute("CaptureStarted") or 0)>0 or sustained
  rig.charge+=((charging and 1 or 0)-rig.charge)*math.min(dt*14,1)
  local launchAge=now-(rig.sustainedStart or -1)
  local onset=launchAge>=0 and launchAge<.18 and math.sin(launchAge/.18*math.pi) or 0
  local released=math.max(player:GetAttribute("ScreamReleased") or 0,rig.sustainedEnd or 0)
  local age=now-released
  local recoil=age>=0 and age<.36 and math.sin(age/.36*math.pi) or 0
  local charge=rig.charge
  for _,name in ipairs({"Left Shoulder","LeftShoulder"}) do pose(name,CFrame.Angles(-.65*charge-.9*recoil,0,-.32*charge)) end
  local gear=rig.character:FindFirstChild("ProgressionGear")
  local equipped=rig.character:FindFirstChild("MicroSpeakerAccessory")~=nil or (gear~=nil and gear:GetAttribute("MountKind")=="hand")
  local bracing=equipped and charge>.002
  local wrist=rig.joints.RightWrist
  local braceWrist=equipped and wrist and wrist.Parent
  for _,name in ipairs({"Right Shoulder","RightShoulder"}) do
   if equipped then
    if bracing then pose(name,CFrame.Angles(braceWrist and .95 or .6,0,-.15),false,charge) end
    if recoil>0 then pose(name,CFrame.Angles(-.3*recoil,0,0)) end
   else
    pose(name,CFrame.Angles(-.65*charge-.9*recoil,0,.32*charge))
   end
  end
  -- Brace the equipment arm against the locomotion swing while the beam holds.
  if braceWrist and bracing then
   pose("RightElbow",CFrame.identity,false,charge)
   pose("RightWrist",CFrame.Angles(-.85,0,0),false,charge)
  end
  pose("Waist",CFrame.Angles(.12*charge+.09*onset-.28*recoil,0,0))
  pose("Neck",CFrame.Angles(-.12*charge-.08*onset+.1*recoil,0,0))
  if not grounded and rig.humanoid:GetState()~=Enum.HumanoidStateType.Swimming then
   local rising=v.Y>1
   local bend=rising and .26 or -.13
   for _,name in ipairs({"Left Hip","LeftHip","Right Hip","RightHip"}) do pose(name,CFrame.Angles(bend,0,0)) end
   pose("LeftKnee",CFrame.Angles(rising and -.5 or -.15,0,0))
   pose("RightKnee",CFrame.Angles(rising and -.3 or -.2,0,0))
  elseif grounded then
   local elapsed=now-rig.landing
   local compress=elapsed>=0 and elapsed<.22 and math.sin(elapsed/.22*math.pi) or 0
   pose("Waist",CFrame.Angles(-.13*compress,0,0))
   pose("LeftKnee",CFrame.Angles(-.35*compress,0,0));pose("RightKnee",CFrame.Angles(-.35*compress,0,0))
  end
  if rig.blend<.01 then continue end
  rig.phase+=dt*13;local swing=math.sin(rig.phase)*.32*rig.blend
  local rightSwing=equipped and -swing*(1-charge) or -swing
  for _,spec in ipairs({{"Left Shoulder",swing},{"Right Shoulder",rightSwing},{"Left Hip",-swing},{"Right Hip",swing},{"LeftShoulder",swing},{"RightShoulder",rightSwing},{"LeftHip",-swing},{"RightHip",swing},{"LeftKnee",math.max(0,swing)*.7},{"RightKnee",math.max(0,-swing)*.7}}) do pose(spec[1],CFrame.Angles(spec[2],0,0)) end
  pose("Waist",CFrame.Angles(-.14*rig.blend,math.sin(rig.phase)*.04*rig.blend,0));rig.character:SetAttribute("SprintAnimationBlend",rig.blend)
 end
end))
script.Destroying:Connect(function()
 destroyed=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for player in pairs(watchers) do clearPlayer(player) end
end)
