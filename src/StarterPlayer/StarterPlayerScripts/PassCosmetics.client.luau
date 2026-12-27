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
 for _,key in {"Encore","Afterimage","CityGlow","AuraCollection","HarborBadge","SprintRibbon"} do
  local item=Catalog.Get(key)
  if item and item.id>0 then return true end
 end
 return false
end
if not localFixture and not configured() then return end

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
 if root and humanoid and humanoid.Health>0 then return root end
end

local function clearTitle(player)
 local plate=titles[player]
 if plate then plate:Destroy();titles[player]=nil end
 removeGroup(premium[player]);premium[player]=nil
end

local function destroyTrail(record)
 record.trail:Destroy();record.bottom:Destroy();record.top:Destroy()
end

local function clearTrail(player)
 local record=trails[player]
 if not record then return end
 if record.tail then destroyTrail(record.tail) end
 removeGroup(record.forks)
 destroyTrail(record);trails[player]=nil
end

local function makeTrail(root,name,startColor,endColor,lifetime)
 local bottom=Instance.new("Attachment");bottom.Name=name.."Bottom";bottom.Position=Vector3.new(0,-.7,.55);bottom.Parent=root
 local top=Instance.new("Attachment");top.Name=name.."Top";top.Position=Vector3.new(0,.7,.55);top.Parent=root
 local trail=Instance.new("Trail");trail.Name=name.."PassTrail";trail.Attachment0=bottom;trail.Attachment1=top
 trail.Color=ColorSequence.new(startColor,endColor);trail.Lifetime=lifetime;trail.LightEmission=.45;trail.FaceCamera=true
 trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.38),NumberSequenceKeypoint.new(1,1)})
 trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,0)})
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

local function addTitle(player,head)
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
 shine.Name="GoldSweep";shine.Color=sheen;shine.Rotation=24;shine.Parent=label
 for _,side in {-1,1} do
  for i,height in {12,20,8} do
   local bar=Instance.new("Frame")
   bar.Name="Beat";bar.Size=UDim2.fromOffset(4,height)
   bar.Position=UDim2.fromOffset(50+side*(27+i*6),17-height/2)
   bar.BackgroundColor3=i==2 and amber or Color3.fromRGB(255,237,144)
   bar.BorderSizePixel=0;bar.Parent=plate;outline(bar,1)
  end
 end
 plate.Parent=gui;titles[player]=plate
end

-- A segmented gold diadem stays legible when the viewer opts out of motion.
-- Soft spotlights are translucent ribbons behind the avatar, never actual lights.
local function addPremium(player,head,root,quiet)
 local group={root=root,quiet=quiet}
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
 if quiet then return end
 for _,side in {-1,1} do
  local top=point(group,root,"StageLens",V(side*.85,3.35,.86))
  local foot=point(group,root,"StagePool",V(side*1.65,-2.65,.7))
  local beam=stroke(group,"VIPStage",top,foot,pearl,gold,.055,1.24,.82)
  beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
   NumberSequenceKeypoint.new(.28,.88),NumberSequenceKeypoint.new(.85,.71),NumberSequenceKeypoint.new(1,1)})
  beam.Segments=6
 end
end

local function dodgeVariant(player)
 local v=player:GetAttribute("KitDodge")
 return (v==1 or v==2) and v or 0
end
local function themedDodge(root,variant)
 if variant==0 then return makeTrail(root,"Afterimage",mint,violet,.18) end
 if variant==1 then
  local record=makeTrail(root,"Afterimage",pearl,ice,.14)
  record.trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,.52),
   NumberSequenceKeypoint.new(.27,.1),NumberSequenceKeypoint.new(.42,.36),NumberSequenceKeypoint.new(1,0)})
  local forks={}
  record.forks=forks
  for _,side in {-1,1} do
   local a=point(forks,root,"BoltStart",V(side*.54,.94,.5))
   local b=point(forks,root,"BoltBreak",V(side*1.34,.08,.86))
   local c=point(forks,root,"BoltKink",V(side*.93,.21,.97))
   local d=point(forks,root,"BoltTip",V(side*1.44,-.8,1.24))
   stroke(forks,"LightningFork",a,b,ice,mint,.025,.14,.12)
   stroke(forks,"LightningFork",b,c,mint,pearl,.14,.09,.12)
   stroke(forks,"LightningFork",c,d,pearl,ice,.13,.012,.12)
  end
  return record
 end
 -- Two asymmetric, ankle-height streamers peel away at different rates.
 local record=makeTrail(root,"Afterimage",gold,flame,.18)
 record.bottom.Position=V(-.54,-2,.4);record.top.Position=V(-.34,-.65,.66)
 local tail=makeTrail(root,"EmberTail",pearl,flame,.115)
 tail.bottom.Position=V(.56,-2.12,.24);tail.top.Position=V(.34,-1.21,.51)
 record.tail=tail
 return record
end

local effectConnection=effect.OnClientEvent:Connect(function(kind,origin,userId)
 if kind~="Dodge" or typeof(origin)~="Vector3" or type(userId)~="number" then return end
 if reduced() then return end
 local player=Players:GetPlayerByUserId(userId)
 if not player or player:GetAttribute("AfterimagePass")~=true then return end
 local root,viewer=livingRoot(player),livingRoot(localPlayer)
 if not root or not viewer or (viewer.Position-origin).Magnitude>55 or (viewer.Position-root.Position).Magnitude>60 then return end
 clearTrail(player)
 local variant=dodgeVariant(player)
 local record=themedDodge(root,variant);record.variant=variant
 local now=os.clock();record.stopAt=now+.25;record.endAt=now+.44;trails[player]=record
end)

-- One owner-only effect. Refresh attachment positions at 24 Hz, without
-- allocating per-frame effects or sending anything over the network.
local aura,glowVariant
local function makeAura(root,variant)
 local group={root=root,variant=variant,nextFrame=0,shapes={}}
 local solar=variant==1
 for i=1,(solar and 3 or 5) do
  local a=point(group,root,"AuraBase",V(0,0,0))
  local b=point(group,root,"AuraCore",V(0,0,0))
  local c=point(group,root,"AuraTip",V(0,0,0))
  table.insert(group.shapes,{a,b,c})
  if solar then
   stroke(group,"SolarTail",a,b,flame,gold,.015,.17,.25)
   stroke(group,"SolarFlare",b,c,gold,pearl,.2,.025,.1)
  else
   stroke(group,"FrostFacet",a,b,ice,mint,.012,.21,.28)
   stroke(group,"FrostSpire",b,c,mint,pearl,.21,.006,.12)
  end
 end
 return group
end
local function drift(group,now)
 if now<group.nextFrame then return end
 group.nextFrame=now+1/24
 local solar=group.variant==1
 for i,shape in ipairs(group.shapes) do
  local t=i*math.pi*2/#group.shapes+now*(solar and 1.58 or -.42)
  local y=-1.1+math.sin(t*2+now)*.36
  local x,z=math.sin(t),math.cos(t)
  if solar then
   shape[1].Position=V(1.52*math.sin(t-.96),y-.42,1.52*math.cos(t-.96))
   shape[2].Position=V(1.72*x,y,1.72*z)
   shape[3].Position=V(1.84*math.sin(t+.26),y+.57,1.84*math.cos(t+.26))
  else
   shape[1].Position=V(1.47*x,y-.44,1.47*z)
   shape[2].Position=V(1.61*x,y-.1,1.61*z)
   shape[3].Position=V(1.79*x,y+.48+(i%2)*.31,1.79*z)
  end
 end
end

local function updateGlow(viewer,now,quiet)
 local legacy=viewer and localPlayer:GetAttribute("CityGlowPass")==true
 local choice=localPlayer:GetAttribute("KitAura")
 local variant=(choice==1 or choice==2) and choice or 0
 local character=viewer and (legacy or (variant>0 and localPlayer:GetAttribute("AuraCollectionPass")==true)) and localPlayer.Character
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
 local ribbonRoot=viewer and not reduced()
  and localPlayer:GetAttribute("SprintRibbonPass")==true and localPlayer:GetAttribute("Sprinting")==true and viewer
 if sprintRibbon and sprintRibbon.root~=ribbonRoot then destroyTrail(sprintRibbon);sprintRibbon=nil end
 if ribbonRoot and not sprintRibbon then sprintRibbon=makeTrail(ribbonRoot,"SprintRibbon",amber,mint,.24) end
end

local nextTitleUpdate,nextShine=0,0
local heartbeat=RunService.Heartbeat:Connect(function()
 local now=os.clock()
 local quiet=reduced()
 local titleViewer=livingRoot(localPlayer)
 local viewer=titleViewer
 updateGlow(viewer,now,quiet);updatePersonalExtras(viewer)
 for player,record in pairs(trails) do
  if not viewer or quiet or livingRoot(player)~=record.root or player:GetAttribute("AfterimagePass")~=true
    or record.variant~=dodgeVariant(player) or now>=record.endAt then clearTrail(player)
  elseif now>=record.stopAt and record.trail.Enabled then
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
 for player,plate in pairs(titles) do
  local root=player:GetAttribute("EncorePass")==true and livingRoot(player)
  local group=premium[player]
  if not root or player.Character:FindFirstChild("Head")~=plate.Adornee then clearTitle(player)
  elseif group then
   if not viewer or group.quiet~=quiet or group.root~=root
    or player:GetAttribute("KitVIP")~=true or (viewer.Position-root.Position).Magnitude>34 then
    removeGroup(group);premium[player]=nil
   elseif player~=localPlayer then premiumCount+=1 end
  end
 end
 -- One shared sweep with a long rest. No per-player loops or tweens.
 if now>=nextShine and next(titles) then
  local phase=now%4
  local moving=not quiet and phase<1
  local offset=Vector2.new(moving and (phase*2-1) or (quiet and 0 or 1),0)
  for _,plate in pairs(titles) do plate.Title.GoldSweep.Offset=offset end
  nextShine=now+(moving and 1/30 or .1)
 end
 if now<nextTitleUpdate then return end
 nextTitleUpdate=now+.15
 for _,player in ipairs(Players:GetPlayers()) do
  local root=player:GetAttribute("EncorePass")==true and livingRoot(player)
  local head=root and (root.Position-titleViewer.Position).Magnitude<=42 and player.Character:FindFirstChild("Head")
  if not head then clearTitle(player)
  elseif not titles[player] or titles[player].Adornee~=head then clearTitle(player);addTitle(player,head) end
  if viewer and head and not premium[player] and (player==localPlayer or premiumCount<3)
    and player:GetAttribute("KitVIP")==true
    and (viewer.Position-root.Position).Magnitude<=32 then
   addPremium(player,head,root,quiet)
   if player~=localPlayer then premiumCount+=1 end
  end
 end
end)
local removing=Players.PlayerRemoving:Connect(function(player) clearTitle(player);clearTrail(player) end)
script.Destroying:Connect(function()
 effectConnection:Disconnect();heartbeat:Disconnect();removing:Disconnect()
 updateGlow(nil);updatePersonalExtras(nil)
 for player in pairs(titles) do clearTitle(player) end
 for player in pairs(trails) do clearTrail(player) end
end)
