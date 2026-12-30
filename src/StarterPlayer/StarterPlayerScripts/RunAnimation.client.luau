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
local function resetAction(rig,keepStride)
 clearFacing(rig)
 rig.charge=0;rig.blend=0;rig.airborne=false;rig.landing=0
 rig.effort=nil;rig.elevation=nil;rig.sightPitch=nil
 rig.wasSustained=false;rig.sustainedStart=nil;rig.sustainedEnd=nil
 rig.plant=nil;rig.handoff=nil
 rig.airBlend=0;rig.jumpPitch=0;rig.drop=0;rig.impact=0
 rig.restSince=nil;rig.strideResume=nil
 rig.liftAt=nil;rig.extraAt=nil
 if not keepStride then
  rig.locomotion=nil;rig.exertionAt=nil
 end
end
local function ease(t)
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
-- Keep the speaker forward of the thigh, in the same vertical plane as
-- the grip. Only the occupied arm replaces the Animator's swing. R6 has
-- one rigid arm, while R15 can support the case on a flexed forearm.
local function carryGear(rig,pose)
 local wrist=rig.joints.RightWrist
 local articulated=wrist and wrist.Parent and rig.joints.RightElbow and rig.joints.RightElbow.Parent
 local lift=CFrame.Angles(.5,-.29,.35)
 pose("Right Shoulder",lift,false,1);pose("RightShoulder",lift,false,1)
 if articulated then
  pose("RightElbow",CFrame.Angles(.48,0,0),false,1)
  pose("RightWrist",CFrame.Angles(-.84,.025,-.28),false,1)
 end
end
local function raiseGear(rig,pose,charge)
 local wrist=rig.joints.RightWrist
 local hold=CFrame.Angles(wrist and wrist.Parent and .95 or .6,0,-.15)
 pose("Right Shoulder",hold,false,charge);pose("RightShoulder",hold,false,charge)
 if wrist and wrist.Parent then
  pose("RightElbow",CFrame.identity,false,charge)
  pose("RightWrist",CFrame.Angles(-.85,0,0),false,charge)
 end
end

-- Wait until the player has actually settled before adding a breath. Its
-- slow weight shift is separate from the fast rhythm of exertion.
-- R6 has no waist. Limit the torso contribution there, since turning the
-- chest also moves both legs. Offsets stay in joint space on either rig.
local function chest(rig,pose,pitch,yaw,roll)
 if rig.joints.Waist and rig.joints.Waist.Parent then
  pose("Waist",CFrame.Angles(pitch,yaw,roll))
 elseif rig.rootJoint then
  pose(rig.rootJoint,CFrame.Angles(pitch*.57,yaw*.42,roll*.63))
 end
end
local function rest(rig,pose,now,equipped)
 rig.restSince=rig.restSince or now
 local t=now-rig.restSince-1
 if t<=0 then return end
 local mix=ease(t/.56)
 local seed=rig.idleSeed or 0
 local winded=math.clamp(1-(now-(rig.exertionAt or -10))/5,0,1)
 local inhale=(math.sin(t*2.35+seed)+.88*winded*math.sin(t*5.1))*mix
 local sway=math.sin(t*1.04+seed)*mix
 -- Settle onto alternating supporting feet. Eyes lead a brief look over
 -- the shoulder, the ribcage follows and the raised wrist relaxes last.
 local beat=(t+seed*2)%12
 local look=ease((beat-3.2)/.42)*(1-ease((beat-4.4)/.78))
 local loosen=ease((beat-8.1)/.7)*(1-ease((beat-9.2)/.64))
 local glance=(look-.64*loosen)*mix*(1-winded)
 local settle=loosen*mix
 local shoulder=CFrame.Angles(.073*inhale+.17*settle,.045*sway,-.04*inhale-.105*settle)
 pose("Left Shoulder",shoulder);pose("LeftShoulder",shoulder)
 pose("LeftElbow",CFrame.Angles(.27*settle+.09*mix*winded,0,0))
 pose("LeftWrist",CFrame.Angles(-.12*settle,0,-.12*settle))
 if not equipped then
  local right=CFrame.Angles(-.052*inhale,.023*sway,.039*inhale)
  pose("Right Shoulder",right);pose("RightShoulder",right)
 end
 chest(rig,pose,.043*inhale-.08*winded*mix,.055*sway+.078*glance,.039*sway)
 pose("Neck",CFrame.Angles(-.026*inhale+.042*winded*mix,.23*glance-.032*sway,-.029*sway))
 pose("LeftKnee",CFrame.Angles(-.058*math.max(0,sway),0,0))
 pose("RightKnee",CFrame.Angles(-.058*math.max(0,-sway),0,0))
end

-- Resolve velocity in the character's axes, never the camera or local
-- input. The observer therefore sees the same backpedal and cross-step.
-- Direction and speed have different time constants: shoulders trail a
-- cut, while a braking foot reaches ahead of the stopping torso.
local function footwork(rig,v,speed,dt)
 local m=rig.locomotion
 if not m then
  m={forward=1,side=0,speed=0,brake=0,lean=0,bank=0}
  rig.locomotion=m
 end
 local blend=1-math.exp(-dt*15)
 local projected=rig.root.CFrame:VectorToObjectSpace(Vector3.new(v.X,0,v.Z))
 local front,side=m.forward,m.side
 local heading=rig.root.CFrame.LookVector
 local bend=0
 if speed>.6 then
  local length=math.max(.01,math.sqrt(projected.X^2+projected.Z^2))
  front,side=-projected.Z/length,projected.X/length
  local cross=side*m.forward-front*m.side
  if m.heading then cross+=(m.heading.X*heading.Z-m.heading.Z*heading.X)/math.max(.1,dt*9) end
  bend=math.clamp(cross,-1,1)*math.min(1,m.speed/11)
 end
 local change=math.clamp((speed-m.speed)/16,-1,1)
 m.speed+=(math.min(70,speed)-m.speed)*(1-math.exp(-dt*10))
 m.lean+=(change-m.lean)*blend
 m.brake+=(math.max(0,-change)-m.brake)*blend
 m.bank+=(bend-m.bank)*blend
 m.heading=heading
 if not m.started and speed>.6 then
  m.forward,m.side,m.started=front,side,true
 else
  m.forward+=(front-m.forward)*blend
  m.side+=(side-m.side)*blend
 end
 if m.speed<.3 then m.started=false end
 return m
end

-- Advance the same gait phase across a dodge. The step gets shorter as
-- the player accelerates. Carrying a prop keeps that arm out of the swing.
local function stride(rig,pose,dt,speed,weight,free,equipped)
 local rate=math.clamp(speed/35,.44,1.55)
 rig.phase=(rig.phase+dt*(7.6+6.5*rate))%(math.pi*2)
 if weight<.002 then return end
 local swing=math.sin(rig.phase)
 local contact=math.cos(rig.phase)
 -- A quicker heel return and a delayed forearm swing break up the
 -- straight-arm pendulum without driving feet independently of Animate.
 local m=rig.locomotion
 local side,forward=m and m.side or 0,m and m.forward or 1
 local drive,turn=m and m.lean or 0,m and m.bank or 0
 local brake=m and m.brake or 0
 local reverse=math.max(0,-forward)
 local step=(swing*.31+.042*math.sin(3*rig.phase))*weight
 local elbow=.16*swing-.082*contact
 local arm=(step*forward+.09*side*contact*weight)*free
 local balance=(.11+.16*math.abs(side)+.13*brake)*weight*free
 local guard=(.28*reverse+.17*brake)*weight*free
 local left=CFrame.Angles(arm+guard,-.14*side*weight*free,-balance)
 pose("Left Shoulder",left);pose("LeftShoulder",left)
 pose("LeftElbow",CFrame.Angles((.43+elbow)*weight*free,0,0))
 if not equipped then
  local right=CFrame.Angles(-arm+guard,-.14*side*weight*free,balance)
  pose("Right Shoulder",right);pose("RightShoulder",right)
  pose("RightElbow",CFrame.Angles((.43-elbow)*weight*free,0,0))
 end
 local plant=(.065*math.abs(side)+.14*brake)*weight
 local reach=step*forward*(1-.34*reverse)
 local cross=side*step
 local l=CFrame.Angles(plant-reach,-side*.16*weight,-cross-.125*math.abs(side)*weight)
 local r=CFrame.Angles(plant+reach,-side*.16*weight,cross+.125*math.abs(side)*weight)
 pose("Left Hip",l);pose("LeftHip",l);pose("Right Hip",r);pose("RightHip",r)
 pose("LeftKnee",CFrame.Angles(-.36*math.max(0,contact)*weight-plant,0,0))
 pose("RightKnee",CFrame.Angles(-.36*math.max(0,-contact)*weight-plant,0,0))
 pose("LeftAnkle",CFrame.Angles(.14*math.max(0,contact)*weight,0,0))
 pose("RightAnkle",CFrame.Angles(.14*math.max(0,-contact)*weight,0,0))
 local lean=((.158+.033*math.cos(rig.phase*2))*forward+.34*drive*forward+.085*math.abs(side))*weight*free
 local bank=(contact*.043-.21*side-.33*turn)*weight*free
 local twist=(swing*.105*forward-.12*side-.10*turn)*weight*free
 chest(rig,pose,-lean,twist,bank)
 pose("Neck",CFrame.Angles(lean*.72,-twist*.74,-bank*.55))
end
-- The server has already accepted the shot when the player draws in.
-- Repeated pulses never reset the anticipation, sweep or breathing cycle.
-- Layer only above the animated expression. Restore our own values before
-- Animator runs again so an emote or live face never inherits a fixed jaw.
local function releaseFace(rig)
 local face=rig.face
 if not face or not rig.faceBase then return end
 -- Parent can already be nil when a streamed head detaches.
 for key,base in rig.faceBase do
  if math.abs(face[key]-rig.faceWritten[key])<.0001 then face[key]=base end
 end
 table.clear(rig.faceBase)
end
local function expression(rig,amount,age,quiet)
 local face=rig.face
 if not face or not face.Parent or amount<=.002 then return end
 if not rig.faceBase then rig.faceBase={};rig.faceWritten={} end
 -- Keep higher existing values from facial animation. The shoulders and
 -- chest carry the same action on static heads and classic rigs.
 local effort=rig.effort or .68
 local accent=quiet and 0 or (1-ease((age-.09)/.24))*.1+math.sin(age*7)*.028
 local jaw=amount*(.52+.35*effort+accent)
 local strain=amount*(.26+.46*effort)
 local function blend(key,minimum)
  local before=face[key]
  if before<minimum then
   rig.faceBase[key]=before
   rig.faceWritten[key]=minimum
   face[key]=minimum
  end
 end
 blend("JawDrop",jaw)
 blend("LeftBrowLowerer",strain)
 blend("RightBrowLowerer",strain*.87)
 blend("LeftCheekRaiser",strain*.6)
 blend("RightCheekRaiser",strain*.68)
 blend("LeftLipStretcher",strain*.54)
 blend("RightLipStretcher",strain*.46)
 blend("LeftLipCornerDown",strain*.91)
 blend("RightLipCornerDown",strain*.94)
end

local function brace(pose,age,charge,quiet,equipped,plant,waist,sightPitch)
 -- Open the leading arm first. The rear shoulder and wrists trail the
 -- sternum, then settle into a smaller, slower pulse under sustained load.
 -- Pull the elbows in during the inhale, spread them on release. All
 -- timings are cosmetic. No tier, input option or damage window changes.
 local wind=quiet and 0 or 1-ease((age-.055)/.15)
 local inhale=wind*charge
 local heave=quiet and 0 or ease(age/.095)*(1-ease((age-.095)/.22))*charge
 local draw=quiet and 0 or 1-ease((age-.115)/.175)
 local extend=quiet and 0 or ease((age-.072)/.11)*(1-ease((age-.182)/.18))
 local snap=quiet and 0 or ease((age-.138)/.12)*(1-ease((age-.258)/.17))
 local breath=quiet and 0 or math.sin(age*5.6)*ease((age-.24)/.24)
 local lead=CFrame.Angles(.41+.86*wind-.19*extend+.088*breath,-.12+.18*wind,-.94+.73*wind-.16*extend)
 pose("Left Shoulder",lead,false,charge);pose("LeftShoulder",lead,false,charge)
 pose("LeftElbow",CFrame.Angles(.49+.58*draw-.19*snap+.11*breath,0,0),false,charge)
 pose("LeftWrist",CFrame.Angles(-.18+.38*draw-.21*snap,0,-.16-.19*snap),false,charge)
 if not equipped then
  local trail=CFrame.Angles(-.83+1.43*draw-.20*snap-.085*breath,.13,.55-.36*draw+.11*snap)
  pose("Right Shoulder",trail,false,charge);pose("RightShoulder",trail,false,charge)
  pose("RightElbow",CFrame.Angles(.72+.30*draw-.23*snap,0,0),false,charge)
  pose("RightWrist",CFrame.Angles(.13-.19*draw+.27*snap,0,.12),false,charge)
 end
 -- Counter the chest's pitch and roll to keep the face on the firing line.
 local aim=(sightPitch or 0)*charge
 local lean=(.112-.23*wind+.10*extend+.022*breath)*charge+.14*inhale-.17*heave
 local bank=(.055-.10*wind+.035*extend)*charge
 if waist and waist.Parent then
  local turn=(.115-.238*wind+.09*extend+.032*breath)*charge
  local chest=CFrame.Angles(lean+.34*aim,turn,bank)
  pose("Waist",chest)
  pose("Neck",chest:Inverse()*CFrame.Angles(aim,0,0))
 elseif math.abs(aim)>.001 then
  pose("Neck",CFrame.Angles(aim*.78,0,0))
 end
 if not quiet then
  local drawBack=CFrame.Angles(-.55*inhale+.19*heave,-.22*inhale,.16*inhale-.18*heave)
  pose("Left Shoulder",drawBack);pose("LeftShoulder",drawBack)
  pose("LeftElbow",CFrame.Angles(.48*inhale-.18*heave,0,0))
  if not equipped then
   local rear=CFrame.Angles(-.49*inhale+.32*heave,.18*inhale,-.19*inhale+.12*heave)
   pose("Right Shoulder",rear);pose("RightShoulder",rear)
   pose("RightElbow",CFrame.Angles(.35*inhale,0,0))
  end
 end
 if plant>.002 then
  -- Load the back leg, settle into the blast and brace against recoil.
  charge*=plant
  local pressure=(.16+.11*wind+.10*extend+.024*breath)*charge
  local forward=CFrame.Angles(pressure,.04*charge,-pressure*.51)
  local back=CFrame.Angles(-.42*pressure,-.12*charge,pressure*.66)
  pose("Left Hip",forward);pose("LeftHip",forward)
  pose("Right Hip",back);pose("RightHip",back)
  pose("LeftKnee",CFrame.Angles(-pressure*1.3,0,0))
  pose("RightKnee",CFrame.Angles(-pressure*.74,0,0))
  pose("LeftAnkle",CFrame.Angles(pressure*.30,0,pressure*.51))
  pose("RightAnkle",CFrame.Angles(pressure*1.16,0,-pressure*.66))
 end
end
local function heading(direction)
 if direction.X^2+direction.Z^2<.0001 then return nil end
 return math.atan2(-direction.X,-direction.Z)
end
local function beamEvent(kind,_position,id,colorOrSequence,direction,length,_width,_audio,_level,sequence,sender,identified,castCharacter,effort)
 if kind~="SustainedBeam" and kind~="TestBeam" and kind~="SustainedBeamEnd" and kind~="TestBeamEnd" then return end
 local player=Players:GetPlayerByUserId(id)
 local rig=player and rigs[player]
 local links=player and watchers[player]
 if not links then return end
 local ended=kind=="SustainedBeamEnd" or kind=="TestBeamEnd"
 if ended then sender=direction;identified=length end
 if identified==true and player~=sender then return end
 if identified==true and not ended and (not castCharacter or castCharacter~=player.Character) then return end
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
 rig.elevation=math.asin(math.clamp(direction.Y,-.7,.7))
 rig.effort=if type(effort)=="number" and effort>=0 and effort<=3 then effort/3 else .68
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
 local panels={}
 local ink,teal,ice,gold=Color3.fromRGB(19,29,56),Color3.fromRGB(21,103,125),Color3.fromRGB(86,240,241),Color3.fromRGB(255,183,67)
 local function panel(name,color,size,frame,glow)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=frame;p.Color=color
  p.Material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.Anchored=true;p.CastShadow=false;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.Parent=model
  table.insert(panels,p)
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
 local bands={.27,.54,.82,.42,.31}
 for i,length in bands do
  meters[i]=panel("Meter",i==3 and gold or ice,Vector3.new(.17,.034,length),
   CFrame.new(0,.132,2.35)*CFrame.Angles(-.08,0,0)*CFrame.new((i-3)*.28,0,0),true)
 end
 local filter=RaycastParams.new()
 filter.FilterType=Enum.RaycastFilterType.Exclude;filter.RespectCanCollide=true;filter.IgnoreWater=true
 return {model=model,wake=wake,meters=meters,bands=bands,filter=filter,panels=panels}
end
local function stow(rig)
 if rig.board then
  rig.board.follow:Disconnect()
  for _,trail in rig.board.wake do trail.Enabled=false;trail:Clear() end
  rig.board.model:Destroy();rig.board=nil
 end
end
-- Filter heading and speed changes separately. Replication can deliver a
-- turn in a single frame, so retain the turn across several visual samples.
-- These values never affect the root, velocity, raycast or control inputs.
local function boardMotion(board,yaw,speed,quiet,dt,warp)
 if quiet or warp or not yaw or not board.yaw or dt<=0 or dt>.16 then
  board.bank=0;board.pitch=0;board.speed=speed;board.counter=0
  board.yaw=if quiet then nil else yaw
  return
 end
 local delta=(yaw-board.yaw+math.pi)%(2*math.pi)-math.pi
 local throttle=1-math.exp(-dt*7)
 local spring=1-math.exp(-dt*14)
 local steer=math.clamp(delta*throttle/(dt*3.4),-1,1)
 board.yaw=yaw-delta*(1-throttle)
 board.speed+=(speed-board.speed)*throttle
 board.bank+=(steer*speed-board.bank)*spring
 board.pitch+=((speed-board.speed)-board.pitch)*spring
 board.counter+=(board.bank-board.counter)*(1-math.exp(-dt*8))
end
-- Riding is a server decision. A jump dismount can visually carry the deck
-- through one short arc, but never grants movement, airtime or immunity.
local function boardActive(rig,player,grounded,quiet,now,ends)
 local board=rig.board
 local mounted=player:GetAttribute("EchoBoardRiding")==true
 if not mounted and not board then return false end
 if now<ends or rig.root.Anchored or player:GetAttribute("TestFlight") or player:GetAttribute("SustainedActive")
  or (player:GetAttribute("CaptureStarted") or 0)>0 or (rig.beamUntil or 0)>now then return false end
 if not board then return mounted and (grounded or player~=Players.LocalPlayer) end
 if board.previous and (rig.root.Position-board.previous).Magnitude>24 then return mounted and grounded end
 if quiet or board.quiet then
  board.airAt=nil;board.landedAt=nil;board.exitAt=nil
  return mounted and (grounded or player~=Players.LocalPlayer)
 end
 local vertical=rig.root.AssemblyLinearVelocity.Y
 if not grounded and not board.airAt and vertical>8 and not board.landedAt then
  board.airAt=now;board.exitAt=nil
  board.airSide=board.bank<-.08 and -1 or 1
 end
 if board.airAt then
  local age=now-board.airAt
  if age>.68 then return false end
  if grounded and age<=.55 then
   board.airAt=nil;board.landedAt=now;board.exitAt=now+.09
  else return true end
 end
 if mounted and not board.landedAt then board.exitAt=nil;return true end
 if mounted and board.landedAt and now-board.landedAt>.26 then
  board.landedAt=nil;board.exitAt=nil;return true
 end
 board.exitAt=board.exitAt or now
 return now-board.exitAt<.18
end
local function ride(rig,pose,quiet,equipped,body,phase,dt)
 local root,h=rig.root,rig.humanoid
 local camera=workspace.CurrentCamera
 if not camera or (camera.CFrame.Position-root.Position).Magnitude>210 then stow(rig);return end
 if not rig.board then
  rig.board=makeBoard()
  rig.board.filter.FilterDescendantsInstances={rig.character}
  local deck=rig.board
  -- Joint offsets are prepared before physics. Move the cosmetic deck once
  -- after physics, using the new rider frame, including on a fast descent.
  deck.follow=Run.PostSimulation:Connect(function()
   if rig.board~=deck or not deck.relative or not root.Parent then return end
   deck.model:PivotTo(root.CFrame*deck.relative)
   if not deck.model.Parent then deck.model.Parent=workspace end
  end)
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
 local hit=not board.airAt and workspace:Raycast(base+Vector3.new(0,1.2,0),down,board.filter)
 local normal=Vector3.new(0,1,0)
 if hit and hit.Normal.Y>=.70 and math.abs(hit.Position.Y-base.Y)<.92 then
  normal=hit.Normal
  base=Vector3.new(root.Position.X,hit.Position.Y,root.Position.Z)
 end
 local look=root.CFrame.LookVector
 local forward=look-normal*look:Dot(normal)
 if forward.Magnitude<.01 then stow(rig);return end
 local warp=board.previous and (root.Position-board.previous).Magnitude>24
 if warp then board.airAt=nil;board.landedAt=nil;board.exitAt=nil end
 board.quiet=quiet
 board.mountAt=board.mountAt or phase
 local age=phase-board.mountAt
 local mount=quiet and 1 or ease(age/.21)
 local pop=quiet and 0 or math.sin(math.pi*math.min(1,age/.235))
 local air=board.airAt and phase-board.airAt or 0
 local exit=board.exitAt and ease((phase-board.exitAt)/.18) or ease((air-.48)/.20)
 local weight=mount*(1-exit)
 -- Plant the feet before the deck materializes; release the shoulders
 -- first on the way out. The same 22 pieces stay pooled throughout.
 local plant=quiet and 1 or ease(age/.115)*(1-ease((exit-.30)/.70))
 local fade=math.max(1-ease((age-.045)/.11),ease(exit*2.2))
 if quiet then fade=0 end
 if board.fade~=fade then
  board.fade=fade
  for _,piece in board.panels do piece.LocalTransparencyModifier=fade end
 end
 local tuck=ease(air/.21)*(1-ease((air-.235)/.22))
 local impact=board.landedAt and math.sin(math.pi*math.min(1,(phase-board.landedAt)/.22)) or 0
 local whip=(board.airSide or 1)*tuck*.51
 -- Follow actual travel through a carve even with the camera locked to
 -- the body. At very low speed the velocity direction is mostly noise.
 boardMotion(board,heading(speed>.12 and v or look),speed,quiet,dt,warp)
 local bank,pitch=board.bank,board.pitch
 local pulse=quiet and 0 or math.sin(phase*4.9+.45*math.sin(phase*2.45))
 local hover=quiet and 0 or (.075-.026*board.speed)*(1+pulse)
 -- Lift the centre on a carve so the lower rail and kick stay above paving.
 local lift=.66+hover+.16*math.abs(bank)+.13*math.abs(pitch)+.105*pop+.12*tuck
 local center=base+Vector3.new(0,lift,0)
 local tip=.097*pitch+.07*pop+.13*tuck-.044*impact
 local deckFrame=CFrame.lookAt(center,center+forward.Unit,normal)*CFrame.Angles(tip,whip,bank*.174+.28*whip)
 board.relative=root.CFrame:ToObjectSpace(deckFrame)
 if warp then
  for _,trail in board.wake do trail:Clear() end
 end
 board.previous=root.Position
 local moving=speed>(board.moving and .09 or .14) and not quiet and mount>.42 and exit<.03
 if not board.nextMeter or moving and phase>=board.nextMeter or board.moving~=moving then
  board.nextMeter=phase+.07
  for i,bar in board.meters do
   local beat=moving and (.5+.5*math.sin(phase*10-i*1.17+bank)) or 0
   bar.Transparency=moving and .43*(1-beat) or 0
   bar.Size=Vector3.new(.17,.034,board.bands[i]*(moving and .44+.6*beat or 1))
  end
  if moving then
   for i,ribbon in board.wake do
    ribbon.Lifetime=.089+.096*board.speed+(i==1 and -.035 or .035)*bank
   end
  end
 end
 if board.moving~=moving then
  for _,ribbon in board.wake do ribbon.Enabled=moving;if not moving then ribbon:Clear() end end
  board.moving=moving
 end
 -- Suppress the running cycle while riding, leaving the gear arm free.
 local compress=.14*pop+.17*tuck+.19*impact
 local lean=quiet and .06 or .07+.20*board.speed+.085*pitch-.025*pulse+compress
 local carve=bank*.23+.18*(bank-board.counter)
 local brake=math.max(0,-pitch)
 local bend=quiet and .08 or math.min(.50,.09+.11*board.speed+.12*math.abs(bank)-.035*pulse+.18*brake+compress)
 -- Give the animated skeleton (never the physics root) the same clearance.
 -- A slope needs asymmetric hip offsets so neither boot cuts through a rail.
 local relative=board.relative
 local up=relative.UpVector
 local tilt=relative.Rotation
 if body then pose(body,CFrame.new(0,height+relative.Y+.145,0),false,plant,false,true) end
 local stance=CFrame.Angles(0,whip,0)*Vector3.new(.52,0,.33)
 local rise=(stance.X*up.X+stance.Z*up.Z)/math.max(.65,up.Y)
 -- On R15 bend both knees in opposition to the hips, absorbing the lost
 -- vertical reach at the hip sockets. Keep rigid R6 legs in a split stance.
 local flex=rig.joints.LeftKnee and rig.joints.RightKnee and bend or 0
 local drop=2*(1-math.cos(flex))
 for _,name in {"Left Hip","LeftHip"} do pose(name,CFrame.new(.52-stance.X,rise-drop,-stance.Z)*CFrame.Angles(.04+flex,.23+whip,-.07),false,plant) end
 for _,name in {"Right Hip","RightHip"} do pose(name,CFrame.new(stance.X-.52,-rise-drop,stance.Z)*CFrame.Angles(.04+flex,.23+whip,.07),false,plant) end
 for _,name in {"LeftKnee","RightKnee"} do pose(name,CFrame.Angles(-2*flex,0,0),false,plant) end
 for _,name in {"LeftAnkle","RightAnkle"} do pose(name,CFrame.Angles(flex,-whip,0)*tilt,false,plant) end
 -- Hands lag the bank through direction changes. Open both arms to
 -- catch a hard stop, then ease them down at cruising speed.
 local balance=.08*pulse+.29*board.counter+.24*whip
 local reach=quiet and 0 or .23*board.speed+.45*pitch
 local lead=CFrame.Angles(.18+carve-reach+.52*tuck+.28*pop-.26*impact,.08*bank,-.68+balance-.28*brake)
 pose("Left Shoulder",lead,false,weight);pose("LeftShoulder",lead,false,weight)
 pose("LeftElbow",CFrame.Angles(.23+.12*bank+.32*brake+.27*tuck,0,0),false,weight)
 pose("LeftWrist",CFrame.Angles(-.18*board.counter,0,.18*reach),false,weight)
 if not equipped then
  local rear=CFrame.Angles(-.26-carve-.82*reach-.29*tuck+.31*impact,-.08*bank,.54+balance+.28*brake)
  pose("Right Shoulder",rear,false,weight);pose("RightShoulder",rear,false,weight)
  pose("RightElbow",CFrame.Angles(.23-.12*bank,0,0),false,weight)
  pose("RightWrist",CFrame.Angles(.18*board.counter,0,-.18*reach),false,weight)
 end
 pose("Waist",CFrame.Angles(-lean,.22+carve*.4-.46*whip,.04+carve),false,weight)
 pose("Neck",CFrame.Angles(lean,-.22+.32*whip,-.04-carve*.83),false,weight)
end
local function clearRig(player)
 local rig=rigs[player]
 if not rig then return end
 local links=watchers[player]
 if links then
  if links.SustainedBeam then links.SustainedBeam.closed=true end
  if links.TestBeam then links.TestBeam.closed=true end
 end
 releaseFace(rig)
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
  rig.idleSeed=((player.UserId or 0)%37)*.157
  local function collect(item)
   if item:IsA("FaceControls") and item.Parent and item.Parent.Name=="Head" then
    releaseFace(rig)
    rig.face=item
   end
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
 for _,rig in pairs(rigs) do releaseFace(rig);for joint,offset in pairs(rig.offsets) do if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end end;table.clear(rig.offsets) end
end))
table.insert(connections,Run.PreSimulation:Connect(function(dt)
 -- Comfort is the viewer's preference, including when observing other players.
 local quiet=Players.LocalPlayer:GetAttribute("BossReducedEffects")~=false or Gui.ReducedMotionEnabled
 for player,rig in pairs(rigs) do
  if not rig.character.Parent then stow(rig);continue end
  local function pose(name,offset,jointSpace,weight,prepend,deckRoot)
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
     -- The default jump can drop the pelvis by almost a stud at takeoff.
     -- Blend out that translation only while the board supplies the root pose.
     local target=if deckRoot then offset else CFrame.new(animated.Position)*offset
     offset=animated:ToObjectSpace(animated:Lerp(target,weight))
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
  if equipped then carryGear(rig,pose) end
  if boardActive(rig,player,grounded,quiet,now,ends) then
   resetAction(rig)
   ride(rig,pose,quiet,equipped,rootForPose(rig),now,dt)
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",-1)
   rig.character:SetAttribute("SprintAnimationBlend",0)
   continue
  end
  stow(rig)
  local v=rig.root.AssemblyLinearVelocity;local speed=Vector3.new(v.X,0,v.Z).Magnitude
  if now<ends and started>0 then
   local incoming=rig.blend
   -- A dodge cancels charging immediately. For the first few frames
   -- carry the shape of the last accepted brace into the push-off.
   local handoff=rig.handoff
   if rig.sustainedStart and rig.charge>.01 then
    handoff={start=started,age=(rig.sustainedEnd or now)-rig.sustainedStart,
     strength=rig.charge,plant=rig.plant or 0}
   end
   resetAction(rig,true)
   rig.blend=incoming;rig.exertionAt=now
   if incoming>.35 then rig.strideResume=ends+.13 end
   local t=math.clamp((now-started)/Config.DodgeDuration,0,1)
   local strength=quiet and .43 or 1
   local load=ease(t/.14)*(1-ease((t-.14)/.19))*strength
   local push=ease(t/.255)*(1-ease((t-.48)/.52))*strength
   local catch=ease((t-.58)/.18)*(1-ease((t-.76)/.24))*strength
   local tuck=load*.57+push+catch*.49
   local side=player:GetAttribute("DodgeSide") or 1
   local front=player:GetAttribute("DodgeForward") or 0
   -- A forward burst drives the arms behind the chest. A retreat pulls
   -- the guard up and tucks a knee. Lateral cuts lead with the near elbow.
   local dash=math.max(0,front)*push
   local retreat=math.max(0,-front)*push
   local slash=math.abs(side)*push
   local guard=.57*retreat-.48*dash
   local drive=side-.75*front
   -- Compress, plant the leading foot, then catch the weight on the
   -- trailing foot. Never rotate through the floor or move the root.
   local transfer=push-.32*load-.54*catch
   local rootJoint=rootForPose(rig)
   if rootJoint then
    local slip=CFrame.new(side*.16*transfer,-.16*tuck+.085*retreat,-front*.14*transfer)
     *CFrame.Angles(-.11*tuck-.23*front*transfer+.08*retreat,.095*drive*transfer,-.33*side*transfer)
    local basis=rootJoint:IsA("Motor6D") and rootJoint.C0 or rootJoint.Attachment0 and rootJoint.Attachment0.CFrame or CFrame.identity
    local offset=basis:Inverse()*slip*basis
    pose(rootJoint,offset,true)
   end
   local left=CFrame.Angles(-.27*tuck+.72*drive*transfer+guard,.19*retreat,-.31*tuck-.22*slash)
   pose("Left Shoulder",left);pose("LeftShoulder",left)
   pose("LeftElbow",CFrame.Angles(.62*tuck+.19*load+.35*retreat-.18*dash,0,0))
   pose("LeftWrist",CFrame.Angles(.16*catch-.16*retreat,0,.18*side*push))
   if not equipped then
    local right=CFrame.Angles(-.27*tuck-.72*drive*transfer+guard,-.19*retreat,.31*tuck+.22*slash)
    pose("Right Shoulder",right);pose("RightShoulder",right)
    pose("RightElbow",CFrame.Angles(.62*tuck+.19*catch+.35*retreat-.18*dash,0,0))
    pose("RightWrist",CFrame.Angles(.16*catch-.16*retreat,0,.18*side*push))
   end
   pose("Neck",CFrame.Angles(.14*tuck,-.17*drive*transfer,.22*side*transfer))
   -- Reach with the foot on the travel side, then fold that knee as
   -- weight arrives. A backwards slide reverses the sagittal split.
   local split=side*(.28*push-.12*catch)
   local lead=CFrame.Angles(.21*tuck-.44*front*transfer+.16*retreat,-.12*side*push,-.21*tuck+split)
   local trail=CFrame.Angles(.21*tuck+.44*front*transfer+.16*dash,-.12*side*push,.21*tuck+split)
   pose("Left Hip",lead);pose("LeftHip",lead)
   pose("Right Hip",trail);pose("RightHip",trail)
   local fold=.15*drive*transfer-.17*side*catch+.14*(retreat-dash)
   pose("LeftKnee",CFrame.Angles(-.42*tuck-fold,0,0))
   pose("RightKnee",CFrame.Angles(-.42*tuck+fold,0,0))
   pose("LeftAnkle",CFrame.Angles(.2*tuck+.5*fold,0,-split))
   pose("RightAnkle",CFrame.Angles(.2*tuck-.5*fold,0,-split))
   pose("Waist",CFrame.Angles(-.11*tuck-.09*dash+.13*retreat,.16*drive*transfer,-.09*side*transfer))
   if incoming>.01 then stride(rig,pose,dt,speed,incoming*(1-math.min(1,tuck))*(quiet and .3 or 1),1,equipped) end
   if handoff and handoff.start==started and now-started<.115 then
    rig.handoff=handoff
    local weight=handoff.strength*(1-ease((now-started)/.115))
    brace(pose,handoff.age,weight,quiet,equipped,handoff.plant,rig.joints.Waist)
    if equipped then raiseGear(rig,pose,weight) end
   end
   rig.character:SetAttribute("RollAnimationProgress",-1)
   rig.character:SetAttribute("DodgeAnimationProgress",t)
   rig.character:SetAttribute("SprintAnimationBlend",incoming)
   continue
  end
  rig.character:SetAttribute("RollAnimationProgress",-1)
  rig.character:SetAttribute("DodgeAnimationProgress",-1)
  rig.handoff=nil
  -- Streaming can remove a remote runner's floor. Sustained level travel
  -- permits a visual stride only, never a landing impulse or input.
  if grounded and rig.travelSince then resetTravel(rig) end
  local movingFloor=grounded or remoteStride(rig,player,speed,v.Y,now)
  local sprinting=(player:GetAttribute("Sprinting") or now<(rig.strideResume or 0)) and speed>3 and movingFloor
  local motion=footwork(rig,v,speed,dt)
  local lastBlend=rig.blend
  rig.blend+=((sprinting and 1 or 0)-rig.blend)*(1-math.exp(-dt*12))
  -- Both attack modes use accepted server state; movement input never fires attacks.
  -- Sustained attacks hold the existing braced scream pose until cancellation,
  -- then blend back into the default Animator instead of snapping to idle.
  local yaw=facingOffset(rig,now,dt)
  if yaw then
   -- A streamed joint can be discovered before its attachments arrive.
   local joint=rootForPose(rig)
   if joint then
    local waist=rig.joints.Waist
    local ready=waist and waist.Parent and (waist:IsA("Motor6D") and waist.Part0 and waist.Part1
     or waist:IsA("AnimationConstraint") and waist.Attachment0 and waist.Attachment1)
    -- Anchored assemblies can carry conveyor velocity without moving.
    local walking=not rig.root.Anchored and movingFloor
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
  if charging then rig.exertionAt=now end
  rig.charge+=((charging and 1 or 0)-rig.charge)*(1-math.exp(-dt*14))
  if not charging and rig.charge<.002 then
   rig.charge=0;rig.sustainedStart=nil;rig.plant=nil
   rig.sightPitch=nil;rig.effort=nil;rig.elevation=nil
  end
  local released=math.max(player:GetAttribute("ScreamReleased") or 0,rig.sustainedEnd or 0)
  local age=now-released
  local recoil=not charging and age>=0 and age<.36 and ease(age/.115)*(1-ease((age-.115)/.245))*(quiet and .25 or 1) or 0
  local charge=rig.charge
  if charge>0 then
   if rig.sustainedStart and not capturing then
    -- Freeze the last phase during release as the Animator regains control.
    local planted=grounded and 1-ease((speed-.6)/5) or 0
    rig.plant=planted+((rig.plant or planted)-planted)*math.exp(-dt*22)
    local aim=if rig.beamUntil and now<rig.beamUntil then rig.elevation or 0 else 0
    rig.sightPitch=aim+((rig.sightPitch or 0)-aim)*math.exp(-dt*19)
    local castAge=(rig.sustainedEnd or now)-rig.sustainedStart
    expression(rig,charge,castAge,quiet)
    brace(pose,castAge,charge,quiet,equipped,rig.plant,rig.joints.Waist,rig.sightPitch)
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
   if equipped then raiseGear(rig,pose,charge) end
  end
  if recoil>0 then
   local settle=quiet and 0 or ease((age-.08)/.115)*(1-ease((age-.195)/.165))
   local catch=CFrame.Angles(-.44*recoil+.18*settle,0,-.22*recoil)
   local recover=CFrame.Angles((equipped and -.13 or .27)*recoil,0,.18*recoil)
   pose("Left Shoulder",catch);pose("LeftShoulder",catch)
   pose("LeftElbow",CFrame.Angles(.29*settle,0,0))
   pose("LeftWrist",CFrame.Angles(-.24*settle,0,0))
   pose("Right Shoulder",recover);pose("RightShoulder",recover)
   pose("Waist",CFrame.Angles(-.22*recoil,0,0))
   pose("Neck",CFrame.Angles(.11*recoil,0,0))
  end
  -- Smooth through the apex. A stronger landing needs an actual downward
  -- velocity, so terrain seams and streamed-out floors cannot fake a jolt.
  local state=not movingFloor and rig.humanoid:GetState()
  local jumping=(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall)
   and not player:GetAttribute("TestFlight")
  if jumping and not rig.airborne then
   rig.liftAt=v.Y>5 and now or nil
   rig.extraAt=nil
  end
  if jumping then
   -- Only the owner knows whether a late grant actually applied an impulse.
   local at=if player==Players.LocalPlayer then rig.root:GetAttribute("ExtraJumpAt") else player:GetAttribute("ExtraJumpAt")
   if type(at)=="number" and now>=at and now-at<.37 and at>(rig.lastExtraAt or 0) then
    rig.lastExtraAt=at;rig.extraAt=at;rig.drop=0
   end
  elseif rig.airborne and grounded then
   rig.lastExtraAt=now
   rig.landing=now;rig.impact=rig.drop;rig.extraAt=nil
  end
  rig.airborne=jumping
  rig.drop=jumping and math.max(rig.drop or 0,math.clamp((-v.Y-7)/34,0,1)) or 0
  local mix=1-math.exp(-dt*22)
  rig.airBlend=(rig.airBlend or 0)*(1-mix)+(jumping and mix or 0)
  local air=rig.airBlend*(quiet and .34 or 1)
  local elapsed=now-rig.landing
  -- A quick weight catch and a longer stand-up, only after real contact.
  local land=grounded and elapsed>=0 and elapsed<.37 and ease(elapsed/.074)*(1-ease((elapsed-.074)/.296))
   *(rig.impact or 0)*(quiet and .32 or 1) or 0
  if air>.002 or land>0 then
   rig.jumpPitch=(rig.jumpPitch or 0)*(1-mix)+math.clamp(v.Y/24,-1,1)*mix
   local pitch=rig.jumpPitch
   local apex=air*(1-pitch*pitch)
   local lift=air*(1-ease((now-(rig.liftAt or -1))/.21))
   local extra=now-(rig.extraAt or -1)
   local kick=air*ease(extra/.085)*(1-ease((extra-.12)/.245))
   local lead=CFrame.Angles(air*(.27+.31*pitch)+.28*apex+.32*land-.44*kick,0,-.105*air-.11*kick)
   local rear=CFrame.Angles(air*(-.15-.20*pitch)+.23*land+1.04*kick,0,.11*air+.12*kick)
   pose("Left Hip",lead);pose("LeftHip",lead)
   pose("Right Hip",rear);pose("RightHip",rear)
   pose("LeftKnee",CFrame.Angles(-air*(.36+.20*pitch)-.32*apex-.64*land-.18*kick,0,0))
   pose("RightKnee",CFrame.Angles(-air*(.46-.12*pitch)-.52*land+.25*kick,0,0))
   pose("LeftAnkle",CFrame.Angles(.24*apex+.22*land-.19*lift,0,0))
   pose("RightAnkle",CFrame.Angles(.19*air+.21*land-.36*kick,0,0))
   local bow=(-.27*land-.12*air*pitch+.09*kick)*(1-charge)
   chest(rig,pose,bow,.19*kick*(1-charge),-.08*air*motion.side*(1-charge))
   pose("Neck",CFrame.Angles(-bow*.79,-.14*kick*(1-charge),0))
   local spread=(air*(.36-.16*pitch)+land*.29)*(1-charge)
   local reach=(.58*lift+.2*apex-.31*land)*(1-charge)
   local left=CFrame.Angles(reach+.27*kick*(1-charge),0,-spread)
   local right=CFrame.Angles(reach-.32*kick*(1-charge),0,spread)
   pose("Left Shoulder",left);pose("LeftShoulder",left)
   if not equipped then pose("Right Shoulder",right);pose("RightShoulder",right) end
  else
   rig.jumpPitch=0
  end
  if not quiet and grounded and speed<.6 and not charging and charge==0 and land<=0 and not rig.beamYaw
   and not player:GetAttribute("TestFlight") then
   rest(rig,pose,now,equipped)
  else
   rig.restSince=nil
  end
  if rig.blend<.01 then
   if lastBlend>=.01 then rig.character:SetAttribute("SprintAnimationBlend",0) end
   if not sprinting then rig.blend=0 end
  else
   rig.character:SetAttribute("SprintAnimationBlend",rig.blend)
  end
  local walk=movingFloor and math.max(ease((motion.speed-.5)/14)*.52,motion.brake*.82) or 0
  local gait=(walk+(1-walk)*rig.blend)*(quiet and .30 or 1)*(1-air)
  if gait>.002 then stride(rig,pose,dt,motion.speed,gait,1-charge,equipped) end
 end
end))
script.Destroying:Connect(function()
 destroyed=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for player in pairs(watchers) do clearPlayer(player) end
end)
