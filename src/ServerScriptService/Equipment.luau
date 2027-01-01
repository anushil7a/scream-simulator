-- Original gear visuals; gameplay power remains server-calculated in VoiceCombat.
local Equipment={}
local function piece(model,torso,name,size,offset,color,shape)
 local part=Instance.new("Part");part.Name=name;part.Size=size;part.Color=color;part.Material=Enum.Material.SmoothPlastic
 part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true;part.CastShadow=false;part.CFrame=torso.CFrame*offset
 if shape then part.Shape=shape end
 part.Parent=model
 local weld=Instance.new("WeldConstraint");weld.Part0=torso;weld.Part1=part;weld.Parent=part
 return part
end
local function syncAccessory(player,equipped,modelName,build)
 local character=player.Character;if not character then return end
 local existing=character:FindFirstChild(modelName)
 if not equipped then if existing then existing:Destroy() end;return end
 if existing then return end
 local hand=character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm");if not hand then return end
 local model=Instance.new("Model");model.Name=modelName
 -- R15 grips at the palm; R6 grips at the end of its full-length arm.
 local grip=CFrame.new(0,-hand.Size.Y/2+.15,-.25)
 local function add(name,size,offset,color,shape) return piece(model,hand,name,size,grip*offset,color,shape) end
 build(add,hand)
 model.Parent=character
end
-- Local -Z is the acoustic axis. All housing dimensions are relative to
-- the forward face of the palm. Only the common grip crosses that plane.
local function stageHead(id,add,housing)
 local ink=Color3.fromRGB(24,30,53)
 local brass=Color3.fromRGB(249,177,58)
 local sea=Color3.fromRGB(14,135,140)
 local persimmon=Color3.fromRGB(238,74,46)
 local light=Color3.fromRGB(101,236,222)
 local ivory=Color3.fromRGB(245,226,177)
 local violet=Color3.fromRGB(94,58,171)
 local blue=Color3.fromRGB(70,190,255)
 local metal=Enum.Material.Metal
 local neon=Enum.Material.Neon
 local function block(name,x,y,z,w,h,d,color,roll,material)
  local pose=housing(x,y,z)
  if roll then pose=pose*CFrame.Angles(0,0,roll) end
  local part=add(name,Vector3.new(w,h,d),pose,color)
  if material then part.Material=material end
 end
 local function disc(name,x,y,z,diameter,depth,color,material)
  local pose=housing(x,y,z)*CFrame.Angles(0,math.pi/2,0)
  local part=add(name,Vector3.new(depth,diameter,diameter),pose,color,Enum.PartType.Cylinder)
  part.Material=material or metal
 end
 if id=="MosaicMic" then
  -- Broadcast capsule, suspended on a fork with a ceramic tile on each face.
  block("Enclosure",0,.662,-.21,.436,.624,.32,sea)
  disc("CapsuleCrown",0,.943,-.21,.432,.288,brass)
  disc("CrownScreen",0,.946,-.355,.327,.048,ink,Enum.Material.SmoothPlastic)
  block("CrownArc",0,1.022,-.386,.213,.034,.027,ivory)
  block("YokeBridge",0,.28,-.17,.55,.09,.14,brass,nil,metal)
  block("WovenScreen",0,.665,-.378,.40,.52,.052,ink)
  for _,side in {-1,1} do
   block("TuningFork",side*.275,.465,-.17,.077,.41,.15,brass,-side*.16,metal)
   block("Pivot",side*.269,.641,-.19,.145,.114,.116,ivory,math.pi/4)
   -- Enamel wings rake back from the pivot around an open crown.
   block("MosaicWing",side*.345,.821,-.187,.129,.51,.179,sea,-side*.40)
   block("WingEdge",side*.369,.867,-.28,.075,.45,.046,brass,-side*.40,metal)
   block("WingTip",side*.437,1.025,-.193,.133,.135,.153,ivory,math.pi/4)
  end
  for i=-2,2 do
   block("RibbonGrille",0,.663+i*.088,-.411,.422-math.abs(i)*.035,.035,.03,ivory)
  end
  block("MicKeel",0,.665,-.434,.048,.498,.03,brass,nil,metal)
  block("TileSocket",0,.62,-.459,.151,.151,.043,sea,math.pi/4)
  block("MosaicTile",0,.62,-.489,.091,.091,.024,light,math.pi/4,neon)
  block("RearInlay",0,.74,-.044,.208,.208,.045,brass,math.pi/4,metal)
  block("RearTile",0,.74,-.018,.122,.122,.027,light,math.pi/4,neon)
 elseif id=="StreetBoombox" then
  -- Offset the handle and twin drivers toward the outer edge of the hand.
  local center=.196
  block("Enclosure",center,.464,-.222,1.18,.612,.386,ink)
  block("TapeDeck",center,.47,-.42,1.11,.53,.064,sea)
  block("TopRail",center,.76,-.236,1.12,.078,.31,brass,nil,metal)
  block("CarryBar",center,1.049,-.22,.868,.114,.137,ink)
  block("CarryWrap",center,1.049,-.22,.52,.134,.147,persimmon)
  block("TapeStripe",center,.272,-.037,1.07,.074,.056,brass,nil,metal)
  for _,side in {-1,1} do
   local x=center+side*.314
   block("HandlePost",center+side*.418,.901,-.22,.085,.302,.119,brass,side*.26,metal)
   block("SideGuard",center+side*.586,.466,-.225,.093,.57,.335,persimmon)
   disc("WooferBezel",x,.468,-.472,.448,.067,brass)
   disc("WooferCone",x,.468,-.508,.363,.04,ink,Enum.Material.SmoothPlastic)
   disc("VoiceCoil",x,.468,-.532,.226,.035,light,neon)
   disc("DustCap",x,.468,-.555,.109,.034,ink)
  end
  for i=-1,1 do
   local h=i==0 and .22 or i<0 and .12 or .16
   block("VUBar",center+i*.055,.37+h/2,-.461,.034,h,.039,light,nil,neon)
  end
  block("RearPanel",center,.487,-.038,.82,.27,.047,sea)
  block("TapeWindow",center,.487,-.019,.52,.14,.041,ink)
  block("TapeLabel",center,.487,-.008,.29,.065,.033,ivory)
  for i=-1,1 do
   block("TransportKey",center+i*.097,.812,-.331,.077,.058,.101,i==1 and light or ink)
  end
 elseif id=="SonicCannon" then
  -- Eight flared sectors form a hollow bell around the stepped emitter.
  local x,y=.072,.457
  block("Enclosure",x,y,-.32,.44,.43,.55,ink)
  disc("PowerDrum",x,y,-.355,.511,.41,violet)
  disc("FluxRing",x,y,-.41,.532,.064,light,neon)
  disc("BellSocket",x,y,-.568,.565,.104,brass)
  disc("Waveguide",x,y,-.755,.265,.34,ink)
  disc("EmitterRing",x,y,-.933,.303,.092,brass)
  disc("EmitterLens",x,y,-.985,.19,.035,blue,neon)
  block("RearIris",x,y,-.04,.248,.248,.042,violet,math.pi/4)
  block("ChargeIndex",x,y,-.014,.136,.136,.032,blue,math.pi/4,neon)
  for i=0,7 do
   local base=housing(x,y,-.835)*CFrame.Angles(0,0,i*math.pi/4)
   local leaf=base*CFrame.new(0,.354,0)*CFrame.Angles(.435,0,0)
   -- Four longer vanes around shorter gold-capped petals give a star
   -- silhouette. Grow toward the muzzle, leaving the socket seated.
   local long=i%2==0
   add("DishPetal",Vector3.new(.267,.083,long and .815 or .634),leaf*CFrame.new(0,0,long and -.09 or 0),long and violet or ink)
   if i%2==0 then
    add("PrismRail",Vector3.new(.094,.046,.69),leaf*CFrame.new(0,.053,-.095),blue).Material=neon
    if i%4==0 then
     add("DorsalFin",Vector3.new(.093,.19,.44),leaf*CFrame.new(0,.115,-.12)*CFrame.Angles(.21,0,0),brass).Material=metal
    end
   else
    add("RimClasp",Vector3.new(.272,.102,.072),leaf*CFrame.new(0,0,-.298),brass).Material=metal
   end
  end
 end
end
function Equipment.Sync(player,equipped,id)
 syncAccessory(player,equipped,"MicroSpeakerAccessory",function(add,hand)
  -- The rearmost trim starts .24 studs ahead of the palm center.
  -- Leave .04 studs of clearance and bridge the extra reach with the collar.
  local forward=math.max(0,hand.Size.Z/2-.20)
  local function housing(x,y,z) return CFrame.new(x,y,z-forward) end
  add("Grip",Vector3.new(.25,.6,.25),CFrame.new(0,0,0),Color3.fromRGB(46,57,64))
  local special=id=="MosaicMic" or id=="StreetBoombox" or id=="SonicCannon"
  if special then
   stageHead(id,add,housing)
  else
   add("Enclosure",Vector3.new(.72,.78,.5),housing(0,.42,-.28),Color3.fromRGB(38,56,62))
   add("GoldTrim",Vector3.new(.64,.7,.06),housing(0,.42,-.56),Color3.fromRGB(232,186,92))
   add("SpeakerGrille",Vector3.new(.54,.58,.06),housing(0,.42,-.6),Color3.fromRGB(36,42,47))
   for i=-2,2 do add("GrilleSlot",Vector3.new(.43,.025,.02),housing(0,.42+i*.1,-.64),Color3.fromRGB(98,117,120)) end
   add("StatusLight",Vector3.new(.08,.08,.04),housing(.23,.7,-.65),Color3.fromRGB(119,233,182),Enum.PartType.Ball).Material=Enum.Material.Neon
  end
  add("PommelCap",Vector3.new(.29,.08,.29),CFrame.new(0,-.32,0),Color3.fromRGB(232,186,92))
  add("GuardCollar",Vector3.new(.34,.08,.32+forward),CFrame.new(0,.22,-.08-forward/2),Color3.fromRGB(238,230,207))
  if special then return end
  add("AcousticCone",Vector3.new(.24,.24,.075),housing(0,.42,-.66),Color3.fromRGB(232,186,92),Enum.PartType.Ball)
  -- The radio steps from case to spine to dial to needle at local
  -- Z = -.030, -.017, -.003, +.010. Keep the plain speaker unchanged.
  local spineZ=id=="MicroSpeaker" and -.047 or -.02
  add("TelemetrySpine",Vector3.new(.22,.56,.06),housing(0,.42,spineZ),Color3.fromRGB(238,230,207))
  if id=="MicroSpeaker" then
   local copper=Color3.fromRGB(214,137,63)
   -- Folded guards wrap the grille, leaving the station dial readable
   -- from the back as the player carries the radio around town.
   add("DialFace",Vector3.new(.319,.319,.088),housing(0,.573,-.047)*CFrame.Angles(0,0,math.pi/4),copper).Material=Enum.Material.Metal
   add("SignalNeedle",Vector3.new(.052,.249,.028),housing(0,.573,-.004)*CFrame.Angles(0,0,-.58),Color3.fromRGB(24,39,63))
   for _,side in {-1,1} do
    add("FoldedEar",Vector3.new(.126,.34,.32),housing(side*.402,.651,-.311)*CFrame.Angles(0,0,-side*.47),Color3.fromRGB(34,142,138))
    add("ReedGuard",Vector3.new(.085,.6,.47),housing(side*.363,.42,-.312),copper).Material=Enum.Material.Metal
    for _,up in {-1,1} do
     add("CornerShoe",Vector3.new(.09,.208,.423),housing(side*.335,.42+up*.321,-.299)*CFrame.Angles(0,0,side*up*.59),Color3.fromRGB(27,35,60))
    end
   end
   add("TuningWheel",Vector3.new(.074,.169,.169),housing(-.162,.833,-.266)*CFrame.Angles(0,0,math.pi/2),copper,Enum.PartType.Cylinder).Material=Enum.Material.Metal
   add("SignalMeter",Vector3.new(.26,.043,.134),housing(.091,.823,-.297),Color3.fromRGB(86,224,198)).Material=Enum.Material.Neon
   add("AntennaBase",Vector3.new(.114,.125,.114),housing(.28,.839,-.133),copper).Material=Enum.Material.Metal
   add("Antenna",Vector3.new(.046,.252,.046),housing(.298,.998,-.133)*CFrame.Angles(0,0,-.157),Color3.fromRGB(27,35,60))
   add("TunerTip",Vector3.new(.07,.07,.07),housing(.318,1.127,-.133)*CFrame.Angles(0,0,math.pi/4),copper)
  end
 end)
end
function Equipment.SyncMegaphone(player,equipped,academy)
 syncAccessory(player,equipped,"AcademyMegaphoneAccessory",function(add,hand)
  local cream,gold,brass=Color3.fromRGB(255,235,196),Color3.fromRGB(246,177,68),Color3.fromRGB(201,123,49)
  local leather,stitch,cavity=Color3.fromRGB(122,74,42),Color3.fromRGB(214,186,140),Color3.fromRGB(48,38,28)
  local rot=CFrame.Angles(0,math.pi/2,0)
  -- Leave .04 studs between the rear collar and the palm while keeping the handle in the grip.
  local forward=math.max(0,hand.Size.Z/2-.02)
  local function horn(z) return CFrame.new(0,.38,z-forward)*rot end
  add("Grip",Vector3.new(.22,.56,.22),CFrame.new(0,0,0),leather)
  add("GripStitch",Vector3.new(.23,.36,.04),CFrame.new(0,0,.09),stitch)
  add("PommelCap",Vector3.new(.26,.08,.26),CFrame.new(0,-.3,0),gold)
  add("WristLoop",Vector3.new(.06,.34,.18),CFrame.new(0,-.46,.04),leather)
  add("MountBracket",Vector3.new(.16,.18,.24+forward),CFrame.new(0,.24,-.04-forward/2),gold)
  add("MouthpieceCollar",Vector3.new(.14,.32,.32),horn(.12),gold,Enum.PartType.Cylinder)
  add("RearCone",Vector3.new(.22,.44,.44),horn(-.04),cream,Enum.PartType.Cylinder)
  add("MidBand",Vector3.new(.06,.58,.58),horn(-.16),gold,Enum.PartType.Cylinder)
  add("MidCone",Vector3.new(.26,.64,.64),horn(-.3),cream,Enum.PartType.Cylinder)
  add("FrontCone",Vector3.new(.28,.86,.86),horn(-.54),cream,Enum.PartType.Cylinder)
  add("BellRim",Vector3.new(.09,.96,.96),horn(-.7),gold,Enum.PartType.Cylinder)
  add("BellCavity",Vector3.new(.04,.76,.76),horn(-.73),cavity,Enum.PartType.Cylinder)
  add("AcousticNose",Vector3.new(.22,.22,.22),horn(-.68),brass,Enum.PartType.Ball)
  if academy then
   local enamel=Color3.fromRGB(23,93,126)
   add("SchoolBand",Vector3.new(.115,.876,.876),horn(-.548),enamel,Enum.PartType.Cylinder)
   add("BellLining",Vector3.new(.055,.607,.607),horn(-.733),enamel,Enum.PartType.Cylinder)
   add("HornDriver",Vector3.new(.055,.448,.448),horn(-.746),cavity,Enum.PartType.Cylinder)
   -- A pair of swept fan badges outlines the horn from either side.
   for _,side in {-1,1} do
    local badge=CFrame.new(side*.407,.38,-.51-forward)
    add("AcademyFan",Vector3.new(.088,.309,.309),badge*CFrame.Angles(math.pi/4,0,0),enamel)
    add("FanBoss",Vector3.new(.062,.198,.198),badge*CFrame.new(side*.06,0,0),gold,Enum.PartType.Cylinder).Material=Enum.Material.Metal
   end
   for i=0,5 do
    local base=CFrame.new(0,.38,-.376-forward)*CFrame.Angles(0,0,i*math.pi/3)
    local rib=base*CFrame.new(0,.399,0)*CFrame.Angles(.349,0,0)
    add("BellRib",Vector3.new(.06,.063,.556),rib,brass).Material=Enum.Material.Metal
   end
   add("SchoolSeal",Vector3.new(.046,.122,.122),horn(-.79),enamel,Enum.PartType.Cylinder)
  end
 end)
end
local function buildOrganPack(model,mount)
 local gold=Color3.fromRGB(221,175,80)
 local violet=Color3.fromRGB(105,60,163)
 local case=Color3.fromRGB(39,31,55)
 local back=mount.Size.Z/2
 -- Keep the shoulder-height housing inside the elbow sweep on release.
 -- The wider foot at belt height supports all five original pipes.
 piece(model,mount,"OrganCase",Vector3.new(1.10,1.04,.28),CFrame.new(0,-.13,back+.14),case)
 piece(model,mount,"OrganFoot",Vector3.new(1.46,.18,.46),CFrame.new(0,-.57,back+.24),violet)
 for i=-2,2 do
  local height=1.62-math.abs(i)*.352
  local x=i*.25
  local pipe=CFrame.new(x,-.48+height/2,back+.41)*CFrame.Angles(0,0,math.pi/2)
  local cap=CFrame.new(x,-.48+height,back+.41)*CFrame.Angles(0,0,math.pi/2)
  piece(model,mount,"OrganPipe"..(i+3),Vector3.new(height,.19,.19),pipe,gold,Enum.PartType.Cylinder).Material=Enum.Material.Metal
  piece(model,mount,"OrganCollar"..(i+3),Vector3.new(.16,.246,.246),cap,violet,Enum.PartType.Cylinder)
  piece(model,mount,"PipeThroat",Vector3.new(.023,.172,.172),cap*CFrame.new(.083,0,0),case,Enum.PartType.Cylinder)
  piece(model,mount,"PipeWindow",Vector3.new(.097,.11,.029),CFrame.new(x,-.646+height,back+.502),case)
 end
 piece(model,mount,"OrganRail",Vector3.new(1.36,.13,.13),CFrame.new(0,-.23,back+.53),case)
 local star=CFrame.new(0,-.23,back+.612)*CFrame.Angles(0,0,math.pi/4)
 piece(model,mount,"StarHousing",Vector3.new(.302,.302,.096),star,gold).Material=Enum.Material.Metal
 piece(model,mount,"StarInset",Vector3.new(.21,.21,.046),star*CFrame.new(0,0,.06),violet)
 piece(model,mount,"CelestialCore",Vector3.new(.116,.116,.04),star*CFrame.new(0,0,.09),Color3.fromRGB(159,230,255)).Material=Enum.Material.Neon
 for _,side in {-1,1} do
  local wing=CFrame.new(side*.408,-.002,back+.562)*CFrame.Angles(0,0,side*.665)
  piece(model,mount,"StarWing",Vector3.new(.707,.134,.092),wing,gold).Material=Enum.Material.Metal
  piece(model,mount,"WingInlay",Vector3.new(.58,.058,.034),wing*CFrame.new(0,0,.047),Color3.fromRGB(168,136,255)).Material=Enum.Material.Neon
 end
end
-- Authored templates are local imported Models in ServerStorage/GearTemplates.
-- No asset IDs, uploads or fake mesh claims. Fallback is explicitly marked.
function Equipment.SyncGear(player,item)
 local character=player.Character;if not character then return end
 local id=item and item.id
 local current=character:FindFirstChild("ProgressionGear")
 Equipment.Sync(player,false);Equipment.SyncMegaphone(player,false)
 local back=item and item.mount=="back"
 local mount=item and (if back then (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
  else (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")))
 if current then
  local fitted=current:FindFirstChild("EquippedMount")
  if mount and current:GetAttribute("GearId")==id and fitted and fitted:IsA("ObjectValue") and fitted.Value==mount then return end
  current:Destroy()
 end
 if not mount then return end
 local templates=game:GetService("ServerStorage"):FindFirstChild("GearTemplates")
 local template=templates and templates:FindFirstChild(item.template)
 local model
 if template and template:IsA("Model") and template:FindFirstChildWhichIsA("BasePart",true) then
  model=template:Clone();model.Name="ProgressionGear";model:SetAttribute("GearId",id);model:SetAttribute("MountKind",back and "back" or "hand")
  local palmDepth=template:GetAttribute("PalmSurfaceGrip")==true and (-mount.Size.Z/2+.06) or -.25
  local offset=back and CFrame.new(0,0,.8) or CFrame.new(0,-mount.Size.Y/2+.15,palmDepth)
  model:PivotTo(mount.CFrame*offset)
  for _,part in ipairs(model:GetDescendants()) do
   if part:IsA("BasePart") then
    part.Anchored=false;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true;part.CastShadow=false
    local weld=Instance.new("WeldConstraint");weld.Part0=mount;weld.Part1=part;weld.Parent=part
   end
  end
  model.Parent=character
 elseif back then
  model=Instance.new("Model");model.Name="ProgressionGear"
  model:SetAttribute("GearId",id);model:SetAttribute("FallbackVisual",true);model:SetAttribute("MountKind","back")
  buildOrganPack(model,mount)
  model.Parent=character
 else
  -- The native kits share a grip, never a gameplay collider.
  if id=="Megaphone" then Equipment.SyncMegaphone(player,true,true) else Equipment.Sync(player,true,id) end
  model=character:FindFirstChild(id=="Megaphone" and "AcademyMegaphoneAccessory" or "MicroSpeakerAccessory")
  if model then model.Name="ProgressionGear";model:SetAttribute("GearId",id);model:SetAttribute("FallbackVisual",true);model:SetAttribute("MountKind","hand") end
 end
 if model then
  -- Record the avatar part chosen by this builder, independent of authored internal welds.
  local fitted=Instance.new("ObjectValue");fitted.Name="EquippedMount";fitted.Value=mount;fitted.Parent=model
 end
end
return Equipment
