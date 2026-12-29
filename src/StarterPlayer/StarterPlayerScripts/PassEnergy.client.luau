-- Owner-only cosmetic layers. No input, targeting, entitlement or reward logic.
local storage=game:GetService("ReplicatedStorage")
local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local sounds=game:GetService("SoundService")
local shared=storage:WaitForChild("Shared")
local config=require(shared:WaitForChild("Config"))
local style=require(shared:WaitForChild("BeamStyle"))
local effect=storage:WaitForChild("ScreamRemotes"):WaitForChild("Effect")
local Beams=require(script.Parent:WaitForChild("SustainedBeams"))
local timeout=Beams.Timeout
local black,white=Color3.new(0,0,0),Color3.new(1,1,1)
local cast,finish={},{}
local focused=true
local seen,ended,deadline=0,0,0
local function choice(name)
 local n=player:GetAttribute(name)
 return (n==1 or n==2) and n or 0
end
local function allowed()
 return focused and player.Character and workspace.CurrentCamera
  and player:GetAttribute("BossReducedEffects")==false and not gui.ReducedMotionEnabled
end

-- Two lazy pools. One anchor each, at most 14 shaft strokes and 10 outcome strokes.
local function prepare(slot,name,tint)
 if not slot.root then
  local root=Instance.new("Part")
  root.Name=name
  root.Anchored=true
  root.CanCollide=false
  root.CanTouch=false
  root.CanQuery=false
  root.CastShadow=false
  root.Transparency=1
  root.Size=Vector3.one*.1
  slot.root=root
  slot.lines={}
 end
 if slot.tint~=tint then
  slot.tint=tint
  slot.colors={ColorSequence.new(tint),ColorSequence.new(tint:Lerp(white,.36)),ColorSequence.new(tint:Lerp(black,.39))}
  slot.refresh=true
 end
end
local opacity=NumberSequence.new(.24)
local function stroke(slot,a,b,width,shade)
 slot.used+=1
 local edge=slot.lines[slot.used]
 if not edge then
  edge=Instance.new("Beam")
  edge.Attachment0=Instance.new("Attachment")
  edge.Attachment1=Instance.new("Attachment")
  edge.Attachment0.Parent=slot.root
  edge.Attachment1.Parent=slot.root
  edge.FaceCamera=true
  edge.LightInfluence=0
  edge.LightEmission=.08
  edge.Transparency=opacity
  edge.Segments=1
  edge.Width1=0
  edge.Parent=slot.root
  slot.lines[slot.used]=edge
 end
 if slot.refresh or not edge.Enabled then
  edge.Enabled=true
  edge.Color=slot.colors[shade]
 end
 edge.Width0=width
 edge.Attachment0.Position=a
 edge.Attachment1.Position=b
end
local function draw(slot)
 for i=slot.used+1,#slot.lines do slot.lines[i].Enabled=false end
 slot.refresh=false
 slot.root.Parent=workspace
end
local function hide(slot)
 if slot.root then slot.root.Parent=nil end
 slot.born=nil
 slot.character=nil
end
-- Local -Z follows the accepted segment. Leave the mouth, taper and impact clear.
local function shaft(age)
 local length,width=cast.length,cast.width
 local function point(t,theta,r)
  local radius=config.VoiceCombat.CoreRadius(length,width,t*length)*r
  return Vector3.new(math.cos(theta)*radius,math.sin(theta)*radius,-length*t)
 end
 local weight=math.min(width*.17,length*.028)
 cast.used=0
 if cast.pattern==1 then
  -- Pulse. Two pointed wavefronts run down the core, folding in before the tip.
  for i=0,1 do
   local phase=(age*1.18+.5*i)%1
   local t=.24+.61*phase
   local size=weight*math.sin(math.pi*phase)
   for _,side in {0,math.pi} do
    local angle=side+age*1.7+i*.9
    local corner=point(t-.055,angle,.81)
    stroke(cast,corner,point(t-.11,angle,.12),size,3)
    stroke(cast,corner,point(t,angle,.06),size,2)
   end
  end
 elseif cast.pattern==2 then
  -- Helix. A twisting, broken foil seam with a darker reverse fold.
  local function coil(i) return point(.13+i*.09,age*3.8-i*1.06,.79) end
  for i=0,7 do
   stroke(cast,coil(i),coil(i+1),weight,i%2==0 and 2 or 3)
  end
 end
 if cast.kind==1 then
  -- Serrations grow and fold in staggered order along a rotating spine.
  for i=0,5 do
   local angle=age*1.55+i*.31
   local t=.215+.12*i
   local rise=.5+.5*math.sin(age*7-i*1.9)
   stroke(cast,point(t,angle,.46),point(t-.075,angle,.71+.27*rise),weight*(.7+.68*rise),i%2==0 and 3 or 1)
  end
 elseif cast.kind==2 then
  -- Twin Comet. Opposing heads race around the core, each with two split tails.
  local phase=(age*.81)%1
  local size=weight*math.sin(phase*math.pi)
  for _,angle in {age*4,age*4+math.pi} do
   local t=.31+phase*.52
   local head=point(t,angle,.69)
   stroke(cast,head,point(t+.045,angle+.1,.41),size*1.55,2)
   stroke(cast,head,point(t-.185,angle-.54,.85),size*1.1,1)
   stroke(cast,head,point(t-.12,angle+.34,.83),size*.76,3)
  end
 end
 draw(cast)
end

-- One confirmed outcome, one pool. Use six curved segments per ribbon
-- rather than more objects or overlaid additive flashes. The grade holds a
-- dark outer edge against stone while the original beam tint marks the cut.
local lifetime=.88
local function grade(start,heart,tip)
 local k=ColorSequenceKeypoint.new
 return ColorSequence.new({k(0,start),k(.36,heart),k(1,tip)})
end
local rgb=Color3.fromRGB
local accents={
 {grade(rgb(255,214,84),rgb(253,79,21),rgb(146,21,67)),
  grade(rgb(255,248,203),rgb(255,202,53),rgb(251,89,12))},
 {grade(rgb(65,230,255),rgb(105,49,242),rgb(45,15,100)),
  grade(rgb(217,252,255),rgb(26,221,249),rgb(56,78,255))},
}
local glass=NumberSequence.new(.09,.23)
local function flourish(t)
 finish.used=0
 local scale=finish.scale
 local function at(x,y,z)
  -- Draw up from the contact. Never send the lower wings through the
  -- pavement when a short enemy falls, even with the camera angled down.
  return Vector3.new(x*scale,math.max(-.24,y)*scale,z*scale)
 end
 local function slash(a,b,width,face,axis,bow)
  stroke(finish,a,b,width*scale,1)
  local beam=finish.lines[finish.used]
  if finish.refresh then
   beam.Color=if face==3 then finish.colors[1] else accents[finish.kind][face]
   beam.Transparency=glass
   beam.Segments=6
  end
  beam.Attachment0.Axis=axis
  beam.Attachment1.Axis=axis
  beam.CurveSize0=scale*bow
  beam.CurveSize1=-scale*bow*.67
 end
 if finish.kind==1 then
  -- Starfall. The descending meteors hit at staggered offsets. A brief
  -- five-point impact star opens out into a fan of folded fire plumes.
  for i=-2,2 do
   local hit=.195+.019*math.abs(i)+i*.008
   local fall=math.min(1,t/hit)^2
   local age=math.max(0,(t-hit)/(1-hit))
   local fan=1-(1-age)^3
   local burst=math.sin(math.pi*math.min(1,age*2.55))
   local theta=1.57-i*.69+age*.31
   local dx,dy=math.cos(theta),math.sin(theta)
   local reach=.09+fan*1.46
   local x=i*.38*(1-fall)+dx*reach+.17*(1-fall)
   local y=1.04-.94*fall+dy*reach-.26*age*age
   local z=.09*math.sin(i*2)-fan*(.42+.15*i)
   local tip=at(x,y,z)
   local heat=(.58+.42*fall+.19*burst)*(1-age*age)^2
   local shaft=1-fan
   local tail=at(x+.22*shaft-dx*fan*1.24,y+.90*shaft-dy*fan*1.18,z+.16*shaft+fan*.27)
   local curl=Vector3.new(dy,math.abs(dx)*.61,.18).Unit
   slash(tip,tail,.47*heat,1,curl,.31+.32*burst)
   -- The second stroke points through the leading edge of each plume.
   local spike=at(x+dx*(.34+.29*burst)-.08*shaft,y+dy*(.34+.29*burst)-.51*shaft,z-.22)
   slash(tip,spike,.34*heat,i==0 and 3 or 2,curl,.064+.10*burst)
  end
 else
  -- Rift. An oblique tear splits into two curved crescent blades. The
  -- opposing hooks and jagged forward teeth form a broken eclipse.
  local split=1-(1-math.min(t/.40,1))^3
  local drift=math.max(0,(t-.29)/.71)
  local sweep=math.sin(drift*math.pi*.5)
  local heat=(.75+.25*split)*(1-drift*drift)^2
  for _,side in {-1,1} do
   local gap=.16+.82*split+.50*sweep
   local high=side*.20
   local curl=Vector3.new(side,.16,-side*.21).Unit
   local hinge=at(side*gap,.58+high,-side*.21)
   local upper=at(side*(gap-.69*split)+.48,1.38+high+.35*split-.22*sweep,-.34)
   local lower=at(side*(gap-.93*split)-.38,-.23+high+.21*sweep,.04)
   slash(hinge,upper,.53*heat,1,curl,.25+.46*split)
   slash(hinge,lower,.48*heat,1,curl,.48+.15*sweep)
   local cut=at(side*(gap-.18),.52+high,-side*.21-.14)
   slash(cut,upper,.28*heat,2,curl,.26+.41*split)
   slash(cut,lower,.24*heat,2,curl,.37+.31*sweep)
   local spark=math.sin(math.pi*math.min(1,t*1.73))
   slash(hinge,at(side*(gap+.52+.21*spark),.60+side*(.37+.33*split),-.65),
    heat*(.21+.21*spark),3,Vector3.yAxis,.20)
  end
 end
 draw(finish)
end

-- One non-looping voice, using the same bundled noise as BeamAccents.
-- Offset, initial and final playback speed, duration, then EQ in dB.
local textures={
 {{.066,2.44,1.03,.132,-16,-5,-1},{.20,.78,2.19,.20,-10,-4,-6}},
 {{.13,2.35,1.12,.25,-22,-8,0},{.052,1.27,.57,.195,-2,-7,-17}},
}
local sound,eq,playing
local function preload()
 if sound or choice("KitStyle")+choice("KitFinisher")==0 then return end
 sound=Instance.new("Sound")
 sound.Name="KitTransient"
 sound.Volume=0
 sound.SoundId="rbxasset://sounds/impact_explosion_03.mp3"
 eq=Instance.new("EqualizerSoundEffect")
 eq.Parent=sound
 sound.Parent=sounds
end
local function stop()
 if playing then sound.Volume=0;sound:Stop();playing=nil end
end
local function gain(slot)
 if player:GetAttribute("BossAudioEnabled")~=true or player:GetAttribute("BossAudioSuppressed")~=false then return 0 end
 local mix=player:GetAttribute("KitAttackMix")
 if slot==cast and mix~="NORMAL" and mix~="LOW" then return 0 end
 local level=slot==finish and .024 or mix=="LOW" and .011 or .019
 -- Keep the warning and strike above both premium overlays. Hold this
 -- reduction through the current flourish, even if the hint disappears.
 if player:GetAttribute("BossCombatHint")~=nil then slot.quietAt=slot.born end
 if slot.born and slot.quietAt==slot.born then level*=.2 end
 return player:GetAttribute("BossAudioVoiceActive")==false and level or level*.35
end
local function start(slot,now)
 if slot.kind==0 or not sound or not sound.IsLoaded or gain(slot)==0 then return end
 if playing and playing.slot==finish and (slot==cast or now-playing.born<.18) then return end
 stop()
 local s=textures[slot==cast and 1 or 2][slot.kind]
 playing={slot=slot,born=now,shape=s}
 eq.LowGain,eq.MidGain,eq.HighGain=s[5],s[6],s[7]
 sound.PlaybackSpeed=s[2]
 sound.TimePosition=s[1]
 sound:Play()
end
local function updateSound(now)
 if not playing then return end
 local s=playing.shape
 local u=(now-playing.born)/s[4]
 local volume=gain(playing.slot)
 if u>=1 or volume==0 or not playing.slot.born then stop();return end
 sound.PlaybackSpeed=s[2]+(s[3]-s[2])*u
 local envelope=math.min(1,12*u)*(1-u)^2
 if s==textures[1][1] then envelope*=.6+.4*math.cos(u*math.pi*6) end
 sound.Volume=volume*envelope
end

local function clear()
 hide(cast)
 hide(finish)
 stop()
end
local function visible(pos)
 local distance=(workspace.CurrentCamera.CFrame.Position-pos).Magnitude
 return distance>=5 and distance<=style.DrawDistance,distance
end
local function poseCast()
 local origin,axis,length=cast.origin,cast.axis,cast.reach
 if cast.character then
  origin,axis,length=Beams.Mouth(player,cast.character,origin,axis,length)
  if not origin then hide(cast);return false end
 end
 cast.length=length
 cast.root.CFrame=CFrame.lookAt(origin,origin+axis,math.abs(axis.Y)>.98 and Vector3.zAxis or Vector3.yAxis)
 return true
end
local function onEffect(kind,pos,id,tint,dir,length,width,_,level,sequence,sender,identified,castCharacter)
 if kind=="SustainedBeamEnd" and length==true and dir~=player then return end
 if kind=="SustainedBeam" and identified==true and sender~=player then return end
 if kind=="SustainedBeam" and identified==true and (not castCharacter or castCharacter~=player.Character) then return end
 if kind=="SustainedBeam" or kind=="SustainedBeamEnd" then
  local seq=if kind=="SustainedBeamEnd" then tint else sequence
  if type(seq)~="number" or seq<1 or seq>2^31 or seq%1~=0 then return end
 end
 if kind=="SustainedBeamEnd" and id==player.UserId and type(tint)=="number" then
  ended=math.max(ended,tint)
  if seen<=ended then
   hide(cast)
   if playing and playing.slot==cast then stop() end
  end
  return
 end
 if kind=="BeamVictory" then
  local variant=choice("KitFinisher")
  if variant==0 or dir~=player.Character or typeof(pos)~="Vector3" or not allowed() then return end
  local ok,distance=visible(pos)
  if not ok then return end
  local camera=workspace.CurrentCamera.CFrame
  prepare(finish,"KitFinisher",typeof(tint)=="Color3" and tint or config.Auras.Gold)
  finish.root.CFrame=CFrame.lookAt(pos,camera.Position,camera.UpVector)
  finish.scale=math.min(2.2+style.Tier(id)*.16,distance*.115)
  finish.position=pos
  finish.kind=variant
  finish.refresh=true
  finish.born=os.clock()
  finish.nextFrame=finish.born+style.Step
  flourish(0)
  start(finish,finish.born)
  return
 end
 if kind~="SustainedBeam" or id~=player.UserId or type(sequence)~="number"
  or sequence<=ended or sequence<seen then return end
 local first=sequence~=seen
 local now=os.clock()
 if first then deadline=now+4.5 end
 if now>=deadline then return end
 seen=sequence
 local pattern,variant=choice("KitPattern"),choice("KitStyle")
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if pattern+variant==0 or not allowed() or not root or typeof(pos)~="Vector3" or typeof(dir)~="Vector3"
  or (root.Position-pos).Magnitude>style.DrawDistance or dir.Magnitude<.01
  or type(length)~="number" or length<.05 or type(width)~="number" or width<=0 then
  hide(cast)
  return
 end
 prepare(cast,"KitEnergy",typeof(tint)=="Color3" and tint or config.Auras.Gold)
 if first or not cast.born then cast.born=now end
 if cast.pattern~=pattern or cast.kind~=variant then cast.refresh=true end
 cast.pattern,cast.kind=pattern,variant
 cast.reach,cast.width=math.min(length,110),math.clamp(width,.01,7)
 cast.origin,cast.axis,cast.character=pos,dir.Unit,castCharacter
 if not poseCast() then return end
 cast.expires=math.min(now+timeout,deadline)
 cast.nextFrame=now+style.Step
 shaft(now-cast.born)
 if first then start(cast,now) end
end
local function step()
 if not cast.born and not finish.born and not playing then return end
 if not allowed() then clear();return end
 local now=os.clock()
 if cast.born then
  if now>=cast.expires or cast.kind~=choice("KitStyle") or cast.pattern~=choice("KitPattern") then
   hide(cast)
  elseif now>=cast.nextFrame and poseCast() then
   shaft(now-cast.born)
   cast.nextFrame=now+style.Step
  end
 end
 if finish.born then
  local t=(now-finish.born)/lifetime
  if t>=1 or not visible(finish.position) or finish.kind~=choice("KitFinisher") then
   hide(finish)
  elseif now>=finish.nextFrame then
   flourish(t)
   finish.nextFrame=now+style.Step
  end
 end
 updateSound(now)
end

local connections={
 effect.OnClientEvent:Connect(onEffect),
 run.Heartbeat:Connect(step),
 player:GetAttributeChangedSignal("KitStyle"):Connect(preload),
 player:GetAttributeChangedSignal("KitFinisher"):Connect(preload),
 player.CharacterRemoving:Connect(function() ended=math.max(ended,seen);clear() end),
 input.WindowFocusReleased:Connect(function() focused=false;clear() end),
 input.WindowFocused:Connect(function() focused=true end),
}
preload()
script.Destroying:Connect(function()
 for _,connection in connections do connection:Disconnect() end
 clear()
 if sound then sound:Destroy() end
 if cast.root then cast.root:Destroy() end
 if finish.root then finish.root:Destroy() end
end)
