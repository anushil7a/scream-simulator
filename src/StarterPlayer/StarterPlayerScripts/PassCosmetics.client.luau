-- VIP titles travel across worlds. Other effects stay in Overworld safe areas.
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
if not localFixture and Catalog.Get("Encore").id<=0 and Catalog.Get("Afterimage").id<=0 and Catalog.Get("CityGlow").id<=0 and Catalog.Get("HarborBadge").id<=0 and Catalog.Get("SprintRibbon").id<=0 then return end

local localPlayer=Players.LocalPlayer
local gui=localPlayer:WaitForChild("PlayerGui")
local effect=Storage:WaitForChild("ScreamRemotes"):WaitForChild("Effect")
local titles,trails={},{}
local glow,harborBadge,sprintRibbon
local violet=Color3.fromRGB(179,151,255)
local mint=Color3.fromRGB(125,242,255)
local amber=Color3.fromRGB(255,191,111)

local function livingRoot(player)
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if root and humanoid and humanoid.Health>0 then return root end
end

local function safeRoot(player)
 local root=city and livingRoot(player)
 if root and not Config.InArena(root.Position) then return root end
end

local function clearTitle(player)
 local plate=titles[player]
 if plate then plate:Destroy();titles[player]=nil end
end

local function destroyTrail(record)
 record.trail:Destroy();record.bottom:Destroy();record.top:Destroy()
end

local function clearTrail(player)
 local record=trails[player]
 if not record then return end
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

local effectConnection=effect.OnClientEvent:Connect(function(kind,origin,userId)
 if not city or kind~="Dodge" or typeof(origin)~="Vector3" or type(userId)~="number" or Config.InArena(origin) then return end
 if GuiService.ReducedMotionEnabled then return end
 local player=Players:GetPlayerByUserId(userId)
 if not player or player:GetAttribute("AfterimagePass")~=true then return end
 local root,viewer=safeRoot(player),safeRoot(localPlayer)
 if not root or not viewer or (viewer.Position-origin).Magnitude>55 then return end
 clearTrail(player)
 local record=makeTrail(root,"Afterimage",mint,violet,.18)
 local now=os.clock();record.stopAt=now+.25;record.endAt=now+.44;trails[player]=record
end)

local function updateGlow(viewer)
 local character=viewer and localPlayer:GetAttribute("CityGlowPass")==true and localPlayer.Character
 if glow and glow.Adornee~=character then glow:Destroy();glow=nil end
 if not character or glow then return end
 glow=Instance.new("Highlight")
 glow.Name="CityGlowPassOutline"
 glow.Adornee=character
 glow.DepthMode=Enum.HighlightDepthMode.Occluded
 glow.FillTransparency=1
 glow.OutlineColor=Color3.fromRGB(255,209,111)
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
 local ribbonRoot=viewer and not GuiService.ReducedMotionEnabled
  and localPlayer:GetAttribute("SprintRibbonPass")==true and localPlayer:GetAttribute("Sprinting")==true and viewer
 if sprintRibbon and sprintRibbon.root~=ribbonRoot then destroyTrail(sprintRibbon);sprintRibbon=nil end
 if ribbonRoot and not sprintRibbon then sprintRibbon=makeTrail(ribbonRoot,"SprintRibbon",amber,mint,.24) end
end

local nextTitleUpdate,nextShine=0,0
local heartbeat=RunService.Heartbeat:Connect(function()
 local now=os.clock()
 local titleViewer=livingRoot(localPlayer)
 local viewer=city and titleViewer and not Config.InArena(titleViewer.Position) and titleViewer
 updateGlow(viewer);updatePersonalExtras(viewer)
 for player,record in pairs(trails) do
  if not viewer or GuiService.ReducedMotionEnabled or safeRoot(player)~=record.root or player:GetAttribute("AfterimagePass")~=true or now>=record.endAt then clearTrail(player)
  elseif now>=record.stopAt then record.trail.Enabled=false end
 end
 if not titleViewer then
  for player in pairs(titles) do clearTitle(player) end
  return
 end
 for player,plate in pairs(titles) do
  local root=player:GetAttribute("EncorePass")==true and livingRoot(player)
  if not root or player.Character:FindFirstChild("Head")~=plate.Adornee then clearTitle(player) end
 end
 -- One shared sweep with a long rest. No per-player loops or tweens.
 if now>=nextShine and next(titles) then
  local phase=now%4
  local moving=not GuiService.ReducedMotionEnabled and phase<1
  local offset=Vector2.new(moving and (phase*2-1) or (GuiService.ReducedMotionEnabled and 0 or 1),0)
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
 end
end)
local removing=Players.PlayerRemoving:Connect(function(player) clearTitle(player);clearTrail(player) end)
script.Destroying:Connect(function()
 effectConnection:Disconnect();heartbeat:Disconnect();removing:Disconnect()
 updateGlow(nil);updatePersonalExtras(nil)
 for player in pairs(titles) do clearTitle(player) end
 for player in pairs(trails) do clearTrail(player) end
end)
