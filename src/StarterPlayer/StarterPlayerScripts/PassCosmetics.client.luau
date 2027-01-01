-- Pass cosmetics follow living characters in both worlds. Keep occlusion,
-- distance, motion and concurrency limits independent of PvP boundaries.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Storage=game:GetService("ReplicatedStorage")
local shared=Storage:WaitForChild("Shared")
local Config=require(shared:WaitForChild("Config"))
local city=Config.CompactCity and not Config.ResonanceLayout
if not city and not Config.ResonanceLayout then return end
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local localFixture=RunService:IsStudio() and game.PlaceId==0 and game.GameId==0 and workspace:GetAttribute("LocalSustainedPrototype")==true
local function configured()
 for _,key in {"Encore","Afterimage","CityGlow","AuraCollection","HarborBadge","SprintRibbon","VoiceMastery"} do
  local item=Catalog.Get(key)
  if item and item.id>0 then return true end
 end
 return false
end
if not localFixture and not configured() then return end

-- Presentation only. The server owns the playtest switch and actual pass cache.
local function activePass(player,key)
 return player:GetAttribute(key) == true or player:GetAttribute("TestingPasses")==true
end

local localPlayer=Players.LocalPlayer
local gui=localPlayer:WaitForChild("PlayerGui")
local effect=Storage:WaitForChild("ScreamRemotes"):WaitForChild("Effect")
local titles,trails,premium={},{},{}
local glow,harborBadge,sprintRibbon
local violet=Color3.fromRGB(179,151,255)
local mint=Color3.fromRGB(125,242,255)
local amber=Color3.fromRGB(255,191,111)
local gold=Color3.fromRGB(255,211,84)
local legacyGold=Color3.fromRGB(255,209,111)
local pearl=Color3.fromRGB(255,251,221)
local flame=Color3.fromRGB(255,94,39)
local ice=Color3.fromRGB(90,152,255)
local V=Vector3.new
local lowQuality,frameInterval=false,1/24
local qualityConnection=require(shared:WaitForChild("BeamStyle")).WatchQuality(function(low)
 lowQuality=low
 frameInterval=low and 1/12 or 1/24
end)

local function reduced()
 return GuiService.ReducedMotionEnabled or localPlayer:GetAttribute("BossReducedEffects")==true
end

-- Effects remain local, attached to streamed parts. No world lighting or geometry.
local function point(group,parent,name,position)
 local a=Instance.new("Attachment");a.Name=name;a.Position=position;a.Parent=parent
 table.insert(group,a)
 return a
end
local function stroke(group,name,a,b,c0,c1,w0,w1,alpha)
 local beam=Instance.new("Beam");beam.Name=name;beam.Attachment0=a;beam.Attachment1=b
 beam.FaceCamera=true;beam.Segments=1;beam.Width0=w0;beam.Width1=w1
 beam.Color=ColorSequence.new(c0,c1);beam.Transparency=NumberSequence.new(alpha)
 beam.LightEmission=.36;beam.Parent=a.Parent
 table.insert(group,beam)
 return beam
end
local function removeGroup(group)
 if group then for _,item in ipairs(group) do item:Destroy() end end
end

local function livingRoot(player)
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if root and humanoid and humanoid.Health>0 then return root,humanoid end
end

local function clearTitle(player)
 local title=titles[player]
 if title then title.plate:Destroy();titles[player]=nil end
 removeGroup(premium[player]);premium[player]=nil
end

local function destroyTrail(record)
 record.trail:Destroy();record.bottom:Destroy();record.top:Destroy()
end

local function destroyWake(record)
 if record.tail then destroyTrail(record.tail) end
 removeGroup(record.forks)
 destroyTrail(record)
end

local function clearTrail(player)
 if trails[player] then destroyWake(trails[player]);trails[player]=nil end
end

local function makeTrail(root,name,startColor,endColor,lifetime)
 local bottom=Instance.new("Attachment");bottom.Name=name.."Bottom";bottom.Position=Vector3.new(0,-.7,.55);bottom.Parent=root
 local top=Instance.new("Attachment");top.Name=name.."Top";top.Position=Vector3.new(0,.7,.55);top.Parent=root
 local trail=Instance.new("Trail");trail.Name=name.."PassTrail";trail.Attachment0=bottom;trail.Attachment1=top
 trail.Color=ColorSequence.new(startColor,endColor);trail.Lifetime=lifetime;trail.LightEmission=.64;trail.FaceCamera=true
 trail.MinLength=.12;trail.MaxLength=12
 trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.16),NumberSequenceKeypoint.new(.5,.38),NumberSequenceKeypoint.new(1,1)})
 trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(.14,1),NumberSequenceKeypoint.new(1,0)})
 trail.Parent=root
 return {trail=trail,top=top,bottom=bottom,root=root}
end

local ink=Color3.fromRGB(26,17,46)
local sheen=ColorSequence.new({
 ColorSequenceKeypoint.new(0,Color3.fromRGB(255,166,42)),
 ColorSequenceKeypoint.new(.34,amber),
 ColorSequenceKeypoint.new(.5,Color3.fromRGB(255,255,228)),
 ColorSequenceKeypoint.new(.66,amber),
 ColorSequenceKeypoint.new(1,Color3.fromRGB(255,166,42)),
})
local function outline(node,width)
 local edge=Instance.new("UIStroke")
 edge.Color=ink;edge.Thickness=width;edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Parent=node
end

local sweepX=0
local function addTitle(player,head,root,humanoid)
 local plate=Instance.new("BillboardGui")
 plate.Name="EncorePassTitle";plate.Adornee=head;plate.Size=UDim2.fromOffset(104,34)
 plate.StudsOffsetWorldSpace=Vector3.new(0,1.8,0);plate.MaxDistance=42;plate.AlwaysOnTop=false
 local label=Instance.new("TextLabel")
 label.Name="Title";label.Size=UDim2.fromOffset(56,24);label.Position=UDim2.fromOffset(24,5)
 label.BackgroundColor3=Color3.fromRGB(255,255,255);label.BorderSizePixel=0
 label.Text="VIP";label.TextColor3=ink;label.TextSize=18;label.Font=Enum.Font.GothamBlack;label.Parent=plate
 local corners=Instance.new("UICorner");corners.CornerRadius=UDim.new(0,6);corners.Parent=label
 outline(label,2)
 local shine=Instance.new("UIGradient")
 shine.Name="GoldSweep";shine.Color=sheen;shine.Rotation=24
 shine.Offset=Vector2.new(sweepX,0);shine.Parent=label
 for _,side in {-1,1} do
  for i,height in {12,20,8} do
   local bar=Instance.new("Frame")
   bar.Name="Beat";bar.Size=UDim2.fromOffset(4,height)
   bar.Position=UDim2.fromOffset(50+side*(27+i*6),17-height/2)
   bar.BackgroundColor3=i==2 and amber or Color3.fromRGB(255,237,144)
   bar.BorderSizePixel=0;bar.Parent=plate;outline(bar,1)
  end
 end
 plate.Parent=gui
 titles[player]={plate=plate,shine=shine,root=root,humanoid=humanoid,head=head}
end

-- A segmented gold diadem stays legible when the viewer opts out of motion.
local function addPremium(player,head,root)
 local group={root=root}
 premium[player]=group
 local first,last
 local y=head.Size.Y*.5+.36
 for i=0,5 do
  local t=i*math.pi/3
  local x,z=.61*math.sin(t),-.61*math.cos(t)
  local base=point(group,head,"CrownBand",V(x,y,z))
  local tip=point(group,head,"CrownPeak",V(x*1.18,y+(i%2==0 and .45 or .28),z*1.18))
  stroke(group,"VIPCrown",base,tip,gold,pearl,.36,.025,.05)
  if last then stroke(group,"VIPBand",last,base,amber,gold,.13,.13,.06) else first=base end
  last=base
 end
 stroke(group,"VIPBand",last,first,amber,gold,.13,.13,.06)
end

local function dodgeVariant(player)
 local v=player:GetAttribute("KitDodge")
 return (v==1 or v==2) and v or 0
end
-- Two narrow, separated wakes keep the torso and floor visible. Small
-- chevrons at the leading edge read even on the first frame/late replication,
-- before Trail has any motion history. Neither wake projects past the avatar.
local function driftWake(record,now)
 local position=record.root.Position
 if record.last and (position-record.last).Magnitude>14 then
  record.trail:Clear();record.tail.trail:Clear()
 end
 record.last=position
 if record.lastFrame and now<record.lastFrame+frameInterval then return end
 record.lastFrame=now
 local fire=record.variant==2
 local t=now*(fire and 7 or 11)
 local wave=math.sin(t)
 local reach=record.sprint and .78 or 1
 local y=fire and -1.55 or -.56
 local rise=fire and .35 or .17
 local span=fire and .6 or .36
 local x=reach*(1.04+.16*wave)
 record.bottom.Position=V(-x,y-rise*wave-span,.47)
 record.top.Position=V(-x-.18,y-rise*wave+span,.66)
 local offset=math.sin(t+2)
 x=reach*(1.02+.14*offset)
 record.tail.bottom.Position=V(x,y-rise*offset-span,.48)
 record.tail.top.Position=V(x+.23,y-rise*offset+span,.71)
end
local function makeWake(root,variant,sprint,now)
 local bolt,fire=variant==1,variant==2
 local first=fire and gold or bolt and pearl or mint
 local last=fire and flame or bolt and ice or violet
 local record=makeTrail(root,sprint and "SprintRibbon" or "Afterimage",first,last,sprint and .27 or .23)
 local tail=makeTrail(root,fire and "EmberTail" or "EchoTail",fire and pearl or mint,last,sprint and .19 or .17)
 record.tail=tail;record.sprint=sprint;record.variant=variant
 driftWake(record,now)
 if bolt then
  local arc=NumberSequence.new({NumberSequenceKeypoint.new(0,.68),NumberSequenceKeypoint.new(.16,1),
   NumberSequenceKeypoint.new(.31,.16),NumberSequenceKeypoint.new(.51,.64),NumberSequenceKeypoint.new(1,0)})
  record.trail.WidthScale=arc;tail.trail.WidthScale=arc
 end
 local forks={}
 record.forks=forks
 for _,side in {-1,1} do
  local y=fire and -1.58 or -.54
  local x=side*(sprint and .8 or 1.06)
  local a=point(forks,root,"WakeStart",V(x*.74,y-.24,.24))
  local b=point(forks,root,"WakeBreak",V(x*1.52,y+.14,.72))
  local c=point(forks,root,"WakeKink",V(x*.95,y+.12,1.14))
  local d=point(forks,root,"WakeTip",V(x*1.47,y+(bolt and -.47 or fire and 1.09 or .47),1.75))
  local name=bolt and "LightningFork" or fire and "EmberTongue" or "EchoWing"
  stroke(forks,name,a,b,last,first,.03,.19,.16)
  stroke(forks,name,b,c,first,pearl,.17,.1,.1)
  stroke(forks,name,c,d,first,last,.17,.012,.18)
 end
 return record
end

local effectConnection=effect.OnClientEvent:Connect(function(kind,origin,userId)
 if kind~="Dodge" or typeof(origin)~="Vector3" or type(userId)~="number" then return end
 if reduced() then return end
 local player=Players:GetPlayerByUserId(userId)
 if not player or not activePass(player,"AfterimagePass") then return end
 local root,viewer=livingRoot(player),livingRoot(localPlayer)
 if not root or not viewer or (viewer.Position-origin).Magnitude>55 or (viewer.Position-root.Position).Magnitude>60 then return end
 clearTrail(player)
 if player~=localPlayer then
  local nearby=0
  for other in pairs(trails) do if other~=localPlayer then nearby+=1 end end
  if nearby>=3 then return end
 elseif sprintRibbon then
  destroyWake(sprintRibbon);sprintRibbon=nil
 end
 local now=os.clock()
 local record=makeWake(root,dodgeVariant(player),false,now)
 record.stopAt=now+Config.DodgeDuration
 record.endAt=record.stopAt+record.trail.Lifetime
 trails[player]=record
end)

-- One owner-only effect. Refresh attachment positions at 24 Hz, without
-- allocating per-frame effects or sending anything over the network.
local aura,glowVariant
-- Reuse short gradients across every orbit. The hot edge travels up the
-- flame and catches the ice facets in sequence, never a full-screen pulse.
local solarRamp,frostRamp={},{}
for phase=0,15 do
 local u=(.5+.5*math.cos(phase*math.pi/8))^2
 local v=(.5+.5*math.cos((phase-2)*math.pi/8))^2
 solarRamp[phase]=ColorSequence.new(Color3.fromRGB(255,48+154*u,18+23*u),Color3.fromRGB(255,95+138*v,12+86*v))
 frostRamp[phase]=ColorSequence.new(Color3.fromRGB(34+34*u,80+152*u,255),Color3.fromRGB(42+180*v,191+62*v,255))
end
local scarlet=Color3.fromRGB(224,39,25)
local cobalt=Color3.fromRGB(44,48,188)
local function makeAura(root,variant)
 local group={root=root,variant=variant,shapes={}}
 local solar=variant==1
 -- Three sweeping fire ribbons or six cut crystals. Exactly 24 strokes
 -- in either silhouette, built once and carried by the moving root.
 for _=1,(solar and 3 or 6) do
  local shape={edges={}}
  table.insert(group.shapes,shape)
  for j=1,(solar and 9 or 4) do
   shape[j]=point(group,root,"AuraPoint",V(0,0,0))
  end
  if solar then
   -- A broad tapered curl with a brighter folded edge and a loose ember.
   local widths={.01,.18,.34,.45,.25,.012}
   for j=1,5 do
    local beam=stroke(group,j==4 and "SolarFlare" or "SolarSpiral",shape[j],shape[j+1],
     scarlet,gold,widths[j],widths[j+1],.16)
    beam.LightEmission=.13
    shape.edges[j]=beam
   end
   stroke(group,"SolarHeart",shape[2],shape[7],gold,pearl,.015,.14,.08)
   stroke(group,"SolarRim",shape[7],shape[5],pearl,gold,.13,.01,.14)
   stroke(group,"SolarEmber",shape[8],shape[9],gold,flame,.15,.01,.14)
  else
   shape.edges[1]=stroke(group,"FrostFacet",shape[1],shape[2],ice,mint,.018,.36,.15)
   shape.edges[2]=stroke(group,"FrostSpire",shape[2],shape[3],mint,pearl,.30,.012,.05)
   stroke(group,"FrostShadow",shape[1],shape[4],cobalt,ice,.02,.28,.25).LightEmission=.06
   stroke(group,"FrostEdge",shape[4],shape[3],cobalt,mint,.20,.018,.10).LightEmission=.14
  end
 end
 return group
end
local function drift(group,now)
 if group.lastFrame and now<group.lastFrame+frameInterval then return end
 group.lastFrame=now
 local solar=group.variant==1
 local phase=math.floor(now*8)%16
 local palette=solar and solarRamp or frostRamp
 for i,shape in ipairs(group.shapes) do
  if phase~=group.phase then
   for j,beam in ipairs(shape.edges) do
    beam.Color=palette[(phase+i*5-j*2)%16]
   end
  end
  local t=i*math.pi*2/#group.shapes+now*(solar and 1.55 or -.34)
  local pulse=math.sin(now*3+i*2.3)
  if solar then
   -- Overlapping turns climb from ankle to shoulder height. Shorten
   -- the turns crossing the centreline, keeping the aim and face clear.
   local turn=2.24+.24*pulse
   local rise=2.59+1.35*math.abs(math.sin(t))+.27*pulse
   for j=1,6 do
    local f=(j-1)/5
    local theta=t-turn*(1-f)
    local radius=1.32+.76*math.sin(f*2.38)
    shape[j].Position=V(radius*math.sin(theta),-2.42+rise*f^1.45,radius*math.cos(theta))
   end
   shape[7].Position=V(2.32*math.sin(t-turn*.46),-1.92+rise*.48,2.32*math.cos(t-turn*.46))
   local spark=(now*1.26+i*.37)%1
   local r=2.12+.36*spark
   local x,z=math.sin(t-.37),math.cos(t-.37)
   shape[8].Position=V(r*x,-1.76+2.64*spark,r*z)
   shape[9].Position=V(r*x+.15*z,-1.42+2.64*spark,r*z-.15*x)
  else
   local x,z=math.sin(t),math.cos(t)
   local y=-1.04+.22*pulse
   local height=.13+.86*(i%2)+.72*math.abs(x)+.25*pulse
   shape[1].Position=V(1.27*x,-2.33,1.27*z)
   shape[2].Position=V(1.72*x-.36*z,y,1.72*z+.36*x)
   shape[3].Position=V(2.39*x+.15*z,height,2.39*z-.15*x)
   shape[4].Position=V(2.09*x+.36*z,y+.41,2.09*z-.36*x)
  end
 end
 group.phase=phase
end

local function updateGlow(viewer,now,quiet)
 local legacy=viewer and localPlayer:GetAttribute("CityGlowPass")==true
 local choice=localPlayer:GetAttribute("KitAura")
 local variant=(choice==1 or choice==2) and choice or 0
 local character=viewer and (legacy or (variant>0 and activePass(localPlayer,"AuraCollectionPass"))) and localPlayer.Character
 local active=character and variant>0 and not quiet
 if aura and (not active or aura.root~=viewer or aura.variant~=variant) then removeGroup(aura);aura=nil end
 if active then
  aura=aura or makeAura(viewer,variant)
  drift(aura,now)
 end
 if glow and glow.Adornee~=character then glow:Destroy();glow=nil end
 if not character then return end
 if glow then
  if glowVariant~=variant then
   glow.OutlineColor=variant==1 and flame or variant==2 and mint or legacyGold
   glowVariant=variant
  end
  return
 end
 glow=Instance.new("Highlight")
 glow.Name="CityGlowPassOutline"
 glow.Adornee=character
 glow.DepthMode=Enum.HighlightDepthMode.Occluded
 glow.FillTransparency=1
 glowVariant=variant
 glow.OutlineColor=variant==1 and flame or variant==2 and mint or legacyGold
 glow.OutlineTransparency=.48
 glow.Parent=character
end

local function updatePersonalExtras(viewer)
 local head=viewer and localPlayer:GetAttribute("HarborBadgePass")==true and localPlayer.Character:FindFirstChild("Head")
 if harborBadge and harborBadge.Adornee~=head then harborBadge:Destroy();harborBadge=nil end
 if head and not harborBadge then
  local plate=Instance.new("BillboardGui")
  plate.Name="HarborBadgePassIcon";plate.Adornee=head;plate.Size=UDim2.fromOffset(58,17)
  plate.StudsOffsetWorldSpace=Vector3.new(0,3.35,0);plate.MaxDistance=26;plate.AlwaysOnTop=false
  local label=Instance.new("TextLabel")
  label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(16,41,52)
  label.BackgroundTransparency=.12;label.Text="HARBOR";label.TextColor3=amber
  label.TextSize=10;label.Font=Enum.Font.GothamBold;label.Parent=plate
  local corners=Instance.new("UICorner");corners.CornerRadius=UDim.new(0,8);corners.Parent=label
  plate.Parent=gui;harborBadge=plate
 end
 -- The current offer is Afterimage. Preserve old Sprint Ribbon access
 -- separately without unlocking those players' paid dodge effects.
 local afterimage=activePass(localPlayer,"AfterimagePass")
 local variant=afterimage and dodgeVariant(localPlayer) or 0
 local ribbonRoot=viewer and not reduced() and not trails[localPlayer]
  and (afterimage or localPlayer:GetAttribute("SprintRibbonPass")==true) and localPlayer:GetAttribute("Sprinting")==true and viewer
 if sprintRibbon and (sprintRibbon.root~=ribbonRoot or sprintRibbon.variant~=variant) then
  destroyWake(sprintRibbon);sprintRibbon=nil
 end
 if ribbonRoot then
  local now=os.clock()
  sprintRibbon=sprintRibbon or makeWake(ribbonRoot,variant,true,now)
  driftWake(sprintRibbon,now)
 end
end

-- A pair of folded wakes gathers from the ribs toward the mouth on an
-- accepted cast. Nothing is drawn downrange or at a target. Use the same
-- head-local lip plane as SustainedBeams.Mouth, leaving its centre open.
local duration=require(shared:WaitForChild("SustainedAttack")).MaxDuration
local charge,retired=nil,0
local function clearCharge(finished)
 if not charge then return end
 if finished then retired=math.max(retired,charge.sequence) end
 removeGroup(charge)
 charge=nil
end
local function buildCharge(root,head,sequence,variant,quiet)
 local group={root=root,head=head,sequence=sequence,variant=variant,quiet=quiet,wings={}}
 -- Choose accents from the already-authorized, visible aura only. A saved
 -- style number by itself never grants a second pass's appearance.
 local tint=variant==1 and flame or variant==2 and mint or amber
 local shadow=variant==1 and scarlet or variant==2 and ice or violet
 for _,side in {-1,1} do
  local wing={side=side}
  table.insert(group.wings,wing)
  for i=1,quiet and 3 or 6 do
   wing[i]=point(group,(quiet or i==4) and head or root,"MasteryFold",V(0,0,0))
  end
  local function fold(name,i,j,first,last,a,b)
   local seam=stroke(group,name,wing[i],wing[j],first,last,a,b,quiet and .46 or .21)
   seam.LightEmission=.08;seam.LightInfluence=0
  end
  if quiet then
   -- A small fixed insignia at each cheek. No orbit, flash or flicker.
   fold("MasteryMark",1,2,tint,gold,.01,.13)
   fold("MasteryMark",2,3,gold,pearl,.13,0)
  else
   fold("MasteryMantle",1,2,shadow,tint,.01,.26)
   fold("MasteryPleat",2,3,tint,gold,.23,.08)
   fold("MasteryCharge",3,4,gold,pearl,.115,0)
   fold("MasteryEcho",5,2,shadow,tint,0,.09)
   fold("MasteryEcho",2,6,pearl,gold,.12,0)
  end
 end
 return group
end
local function poseCharge(group,age)
 local size=group.head.Size
 local y,z=-size.Y*.15,-size.Z*.48
 for _,wing in group.wings do
  local side=wing.side
  local cheek=side*size.X*.5
  if group.quiet then
   wing[1].Position=V(cheek*1.05,y-.23,z+.28)
   wing[2].Position=V(cheek*1.26,y+.04,z+.12)
   wing[3].Position=V(cheek*.85,y+.17,z)
  else
   -- A delayed answering fold runs up the opposite shoulder. The leading
   -- edge tightens once, then breathes gently inside the avatar silhouette.
   local gather=1-(1-math.clamp((age-(side>0 and .075 or 0))/.48,0,1))^3
   local phase=age*5.2+side*.93
   local beat=math.sin(phase)
   local curl=math.cos(phase)
   local reach=2.20-.44*gather+.14*beat
   local lift=-.35+1.13*gather+.18*curl
   wing[1].Position=V(side*1.12,-1.43+.28*gather,.57+.26*curl)
   wing[2].Position=V(side*reach,lift,.16+.53*curl)
   wing[3].Position=V(side*(1.37+.11*curl),lift+.42,-.22+.27*beat)
   wing[4].Position=V(cheek*(.78-.42*gather),y,z)
   wing[5].Position=V(side*(reach+.41),lift-.79+.31*beat,.78)
   wing[6].Position=V(side*(reach+.53-.21*gather),lift+.47+.28*beat,.29-.21*curl)
  end
 end
end
local function updateCharge(root,now,quiet)
 if not root or localPlayer:GetAttribute("VoiceMasteryCosmetic")~=true
  or localPlayer:GetAttribute("SustainedActive")~=true then clearCharge(true);return end
 local seq=localPlayer:GetAttribute("SustainedSequence")
 local deadline=localPlayer:GetAttribute("SustainedEndsAt")
 local head=localPlayer.Character:FindFirstChild("Head")
 if type(seq)~="number" or seq%1~=0 or seq<=retired or seq>2^31
  or type(deadline)~="number" or not head or not head:IsA("BasePart")
  or charge and (charge.root~=root or charge.head~=head) then clearCharge(true);return end
 local remaining=deadline-workspace:GetServerTimeNow()
 if not (remaining>0 and remaining<=duration+.25) then clearCharge(true);return end
 local camera=workspace.CurrentCamera
 local distance=camera and (camera.CFrame.Position-head.Position).Magnitude
 if not distance or distance<3.5 or distance>72 or head.LocalTransparencyModifier>.75 then clearCharge(false);return end
 if charge and charge.sequence~=seq then clearCharge(true);if seq<=retired then return end end
 local variant=aura and aura.variant or 0
 if charge and (charge.quiet~=quiet or charge.variant~=variant) then clearCharge(false) end
 charge=charge or buildCharge(root,head,seq,variant,quiet)
 if not charge.lastFrame or (not quiet and now>=charge.lastFrame+frameInterval) then
  poseCharge(charge,math.max(0,duration-remaining))
  charge.lastFrame=now
 end
end

local nextTitleUpdate,nextShine=0,0
local heartbeat=RunService.Heartbeat:Connect(function()
 local now=os.clock()
 local quiet=reduced()
 local titleViewer=livingRoot(localPlayer)
 local viewer=titleViewer
 updateGlow(viewer,now,quiet);updatePersonalExtras(viewer)
 updateCharge(viewer,now,quiet)
 for player,record in pairs(trails) do
  if not viewer or quiet or livingRoot(player)~=record.root or (viewer.Position-record.root.Position).Magnitude>60 or not activePass(player,"AfterimagePass")
    or record.variant~=dodgeVariant(player) or now>=record.endAt then clearTrail(player)
  elseif now<record.stopAt then
   driftWake(record,now)
  elseif record.trail.Enabled then
   record.trail.Enabled=false
   if record.tail then record.tail.trail.Enabled=false end
   removeGroup(record.forks);record.forks=nil
  end
 end
 if not titleViewer then
  for player in pairs(titles) do clearTitle(player) end
  return
 end
 local premiumCount=0
 -- The roster sweep below discovers replacement parts. Between sweeps use
 -- the existing rig references so a death, stream-out or revocation still
 -- clears its title immediately without searching every avatar every frame.
 for player,title in pairs(titles) do
  local character,root=player.Character,title.root
  local group=premium[player]
  if not character or root.Parent~=character or title.head.Parent~=character
   or title.humanoid.Parent~=character or title.humanoid.Health<=0
   or not activePass(player,"EncorePass") then clearTitle(player)
  elseif group then
   if not viewer or group.root~=root or (lowQuality and player~=localPlayer)
    or player:GetAttribute("KitVIP")~=true or (viewer.Position-root.Position).Magnitude>34 then
    removeGroup(group);premium[player]=nil
   elseif player~=localPlayer then premiumCount+=1 end
  end
 end
 -- One shared sweep with a long rest. No per-player loops or tweens.
 if now>=nextShine and next(titles) then
  local phase=now%4
  local moving=not quiet and phase<1
  local x=moving and (phase*2-1) or (quiet and 0 or 1)
  if x~=sweepX then
   sweepX=x
   local offset=Vector2.new(x,0)
   for _,title in pairs(titles) do title.shine.Offset=offset end
  end
  nextShine=now+(moving and 1/30 or .1)
 end
 if now<nextTitleUpdate then return end
 nextTitleUpdate=now+.15
 for _,player in ipairs(Players:GetPlayers()) do
  local root,humanoid
  if activePass(player,"EncorePass") then root,humanoid=livingRoot(player) end
  local head=root and (root.Position-titleViewer.Position).Magnitude<=42 and player.Character:FindFirstChild("Head")
  local title=titles[player]
  if not head then clearTitle(player)
  elseif not title or title.head~=head or title.root~=root or title.humanoid~=humanoid then
   clearTitle(player);addTitle(player,head,root,humanoid)
  end
  if viewer and head and not premium[player] and (player==localPlayer or (not lowQuality and premiumCount<3))
    and player:GetAttribute("KitVIP")==true
    and (viewer.Position-root.Position).Magnitude<=32 then
   addPremium(player,head,root)
   if player~=localPlayer then premiumCount+=1 end
  end
 end
end)
local removing=Players.PlayerRemoving:Connect(function(player) clearTitle(player);clearTrail(player) end)
script.Destroying:Connect(function()
 effectConnection:Disconnect();heartbeat:Disconnect();removing:Disconnect()
 if qualityConnection then qualityConnection:Disconnect() end
 updateGlow(nil);updatePersonalExtras(nil)
 clearCharge(true)
 for player in pairs(titles) do clearTitle(player) end
 for player in pairs(trails) do clearTrail(player) end
end)
