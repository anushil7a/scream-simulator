-- Local visual animation avoids replicating every resident's joints each frame.
local Collection=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local viewer=game:GetService("Players").LocalPlayer
local gui=game:GetService("GuiService")
local rigs={}
local connections={}
local destroyed=false
local jointNames={"Left Shoulder","Right Shoulder","Left Hip","Right Hip"}
-- Root, neck, left/right shoulder, left/right hip, in the custom R6 joint basis.
local trainerPoses={
 rookie={
  guard={{-.06,.08,0},{0,-.08,0},{.49,0,-.06},{.61,0,.16},{.07,0,-.11},{-.06,0,.11}},
  windup={{.08,.24,.06},{-.06,-.24,0},{.86,0,-.11},{1.30,0,-.02},{.14,0,-.13},{-.10,0,.14}},
  release={{-.25,-.12,-.08},{.18,.12,0},{.63,0,-.05},{1.43,0,.04},{.10,0,-.14},{-.12,0,.11}},
 },
 brawler={
  guard={{-.10,-.18,-.06},{0,.18,0},{.50,0,-.26},{.72,0,.26},{.12,0,-.16},{-.10,0,.17}},
  windup={{.19,-.43,-.16},{-.12,.36,.05},{.32,0,-.39},{1.40,0,.34},{.22,0,-.19},{-.09,0,.24}},
  release={{-.31,.31,.13},{.22,-.24,-.05},{.83,0,-.27},{.94,0,.26},{.13,0,-.16},{-.14,0,.19}},
 },
 elite={
  guard={{-.02,0,0},{0,0,0},{.69,0,-.07},{.69,0,.07},{.03,0,-.15},{.03,0,.15}},
  windup={{.10,0,0},{-.16,0,0},{1.80,0,-.28},{1.80,0,.28},{.11,0,-.16},{.11,0,.16}},
  release={{-.23,0,0},{.17,0,0},{1.03,0,-.05},{1.03,0,.05},{-.06,0,-.19},{-.06,0,.19}},
 },
}
local function ease(progress)
 local t=math.clamp(progress,0,1)
 return t*t*(3-2*t)
end
local function trainerFrame(from,to,weight,index,tier)
 local a,b=from[index],to[index]
 local pitch=a[1]+(b[1]-a[1])*weight
 local yaw=a[2]+(b[2]-a[2])*weight
 local roll=a[3]+(b[3]-a[3])*weight
 local pose=trainerPoses[tier]
 if pose and from~=to then
  -- Draw the weight back before the guard opens, and let the striking
  -- shoulder follow through before both hands settle. Endpoints stay exact.
  local arc=4*weight*(1-weight)
  local load=to==pose.windup
  if index==1 then
   local shift=if tier=="brawler" then -.105 elseif tier=="elite" then 0 else .06
   local drop=(tier=="elite" and .16 or .105)*arc
   local direction=load and 1 or -.55
   return CFrame.new(shift*direction*arc,-drop,0)*CFrame.Angles(
    pitch-(load and .10 or .045)*arc,yaw+shift*arc,roll+shift*direction*arc)
  elseif index==2 then
   pitch+=arc*(load and .055 or -.048)
  elseif index==3 or index==4 then
   local lead=tier=="elite" or index==4
   pitch+=arc*(load and (lead and -.085 or .055) or lead and .11 or -.06)
   roll+=arc*(1-weight)*(index==4 and .060 or -.060)
  end
 end
 return CFrame.Angles(pitch,yaw,roll)
end
local function makePracticeBall()
 local model=Instance.new("Model");model.Name="NickPracticeVisual"
 local function piece(name,size,cf)
  local p=Instance.new("Part");p.Name=name;p.Shape=Enum.PartType.Ball;p.Size=size;p.CFrame=cf;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Transparency=1;p.Color=name=="Ball" and Color3.fromRGB(241,232,210) or Color3.fromRGB(43,54,60);p.Parent=model;return p
 end
 model.PrimaryPart=piece("Ball",Vector3.new(1.5,1.5,1.5),CFrame.identity)
 for _,axis in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.yAxis,-Vector3.yAxis,Vector3.zAxis,-Vector3.zAxis}) do
  piece("Panel",Vector3.new(.4,.035,.4),CFrame.lookAt(axis*.745,axis*2,math.abs(axis.Y)>.98 and Vector3.zAxis or Vector3.yAxis)*CFrame.Angles(math.pi/2,0,0))
 end
 model.Parent=workspace;return model
end
-- Close-up costume pass. All detail is made on this client, with the
-- original body and collision rig left intact. Hysteresis avoids churn
-- along the edge of the plaza. At most eight actors, 12 pieces apiece.
local lowQuality=false
local costumes=0
local function tailored(folder,parent,name,size,frame,tint,material,shape)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=parent.CFrame*frame
 if shape then p.Shape=shape end
 p.Material=material or Enum.Material.Fabric;p.Color=tint
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.CastShadow=false;p.Massless=true
 local weld=Instance.new("WeldConstraint")
 weld.Part0=parent;weld.Part1=p;weld.Parent=p
 p.Parent=folder
end
-- The visible SpecialMesh is narrower than the 2-stud Head. Near the
-- camera, replace the broad distance silhouettes with fitted headwear.
-- Only four nearby named characters can carry this layer (18 pieces each).
local profiles=0
local generic={
 Hair=true,CurlyHair=true,Beanie=true,BeanieBand=true,Cap=true,CapBrim=true,
 GlassesLens=true,GlassesBridge=true,HeadphoneEar=true,HeadphoneBand=true,HeadphoneYoke=true,
 SignatureHair=true,MarinaHeadphone=true,MarinaHeadband=true,SideBraid=true,
 SparksGoggle=true,GoggleGlass=true,KaiShades=true,
 GardenHatBrim=true,GardenHatCrown=true,GardenHatBand=true,
}
local function removeProfile(rig)
 if not rig.profile then return end
 rig.profile:Destroy()
 for part,original in pairs(rig.hidden) do
  if part.Parent and part.LocalTransparencyModifier==1 then part.LocalTransparencyModifier=original end
 end
 rig.profile=nil;rig.hidden=nil;rig.profileHead=nil;rig.profileKey=nil
 profiles-=1
end
local function portrait(rig,head,torso,key)
 local folder=Instance.new("Folder")
 folder.Name="ResidentProfile"
 local v,cf,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
 local soft,round=Enum.PartType.Ball,Enum.PartType.Cylinder
 local metal,satin=Enum.Material.Metal,Enum.Material.SmoothPlastic
 local navy,cream,brass=rgb(27,39,71),rgb(255,241,203),rgb(255,183,62)
 local sea,red,hair=rgb(24,175,161),rgb(225,69,58),rgb(69,39,33)
 local function cap(name,size,frame,tint,shape,material)
  -- Full-scale fabric grain swallows the colour of sub-stud hair and trim.
  tailored(folder,head,name,size,frame,tint,material or satin,shape)
 end
 local function pin(name,size,frame,tint,shape,material)
  tailored(folder,torso,name,size,frame,tint,material or satin,shape)
 end
 local flat=turn(0,0,math.pi/2)
 local facing=turn(0,math.pi/2,0)
 local function crop(base,light)
  cap("Cropped hair",v(1.28,.51,1.19),cf(0,.39,.015),base,soft)
  cap("Nape",v(1.17,.75,.65),cf(0,.14,.345),base,soft)
  for _,side in {-1,1} do
   cap("Temple",v(.22,.52,.67),cf(side*.49,.20,0)*turn(.12,0,0),base,soft)
  end
  if light then
   cap("Swept fringe",v(.96,.34,.48),cf(-.16,.55,-.37)*turn(0,-.22,.27),light,soft)
   cap("Parting",v(.58,.38,.48),cf(.37,.51,-.29)*turn(.15,.29,-.41),base,soft)
  end
 end
 local function band(tint,y)
  cap("Headband",v(.18,1.26,1.24),cf(0,y,0)*flat,tint,round)
 end
 local function visor(tint)
  band(tint,.39)
  cap("Visor peak",v(1.28,.105,.96),cf(0,.38,-.46)*turn(-.09,0,0),tint,soft)
 end
 local function scarf(tint,z)
  for _,side in {-1,1} do
   pin("Folded collar",v(.75,.20,.15),cf(side*.30,.74,z)*turn(0,0,side*.40),tint)
  end
  pin("Scarf knot",v(.25,.23,.16),cf(0,.59,z-.07)*turn(0,0,.68),tint)
  pin("Scarf end",v(.20,.48,.10),cf(.11,.35,z-.04)*turn(0,0,.38),tint)
 end
 if key=="NPC-07" then
  local copper=rgb(156,57,32)
  crop(copper)
  -- Overlap the roots on both sides of the strap. Two flat swept locks
  -- sit in the copper crown instead of balancing on the back of the skull.
  cap("Copper crown",v(1.27,.70,1.22),cf(0,.50,.02)*turn(.15,-.07,0),copper,soft)
  cap("Sparks quiff",v(1.07,.41,.78),cf(-.095,.68,-.17)*turn(.16,-.37,.16),rgb(219,93,36),soft)
  cap("Copper crest",v(.73,.42,1.0),cf(.22,.63,.12)*turn(.26,.29,.18),rgb(190,72,29),soft)
  band(hair,.37)
  cap("Goggle bridge",v(.30,.12,.12),cf(0,.31,-.60),hair)
  for _,side in {-1,1} do
   local rim=cf(.304*side,.307,-.55)*turn(0,-side*.16,0)
   cap("Brass loupe",v(.22,.53,.53),rim*facing,brass,round,metal)
   cap("Smoked glass",v(.046,.39,.39),rim*cf(0,0,-.116)*facing,navy,round,satin)
   cap("Sky reflection",v(.16,.055,.025),rim*cf(-.06,.075,-.145)*turn(0,0,.55),rgb(103,217,225),nil,satin)
  end
  pin("Tuner dial",v(.13,.42,.42),cf(0,.25,-.55)*facing,brass,round,metal)
  pin("Meter face",v(.06,.31,.31),cf(0,.25,-.63)*facing,cream,round,satin)
  pin("Needle",v(.047,.19,.027),cf(.022,.26,-.67)*turn(0,0,-.60),red)
 elseif key=="CafeWorker" then
  crop(hair)
  cap("Espresso bun",v(.69,.67,.71),cf(.13,.56,.63),hair,soft)
  cap("Side curl",v(.33,.64,.35),cf(-.49,.08,-.25)*turn(-.18,.15,-.14),rgb(103,57,38),soft)
  cap("Swept lock",v(.85,.27,.34),cf(-.16,.47,-.43)*turn(0,-.22,.22),hair,soft)
  band(sea,.53)
  cap("Cafe beret",v(1.68,.62,1.46),cf(.075,.75,.04)*turn(.12,0,.16),cream,soft)
  cap("Beret button",v(.23,.14,.23),cf(.04,1.06,.01),sea,soft)
  cap("Cafe rosette",v(.09,.33,.33),cf(.47,.72,-.52)*turn(0,-.37,0)*facing,sea,round)
  cap("Rosette stud",v(.085,.14,.14),cf(.50,.72,-.565)*turn(0,-.37,0)*facing,brass,round,metal)
  scarf(red,-.60)
  pin("Pocket pencil",v(.085,.42,.08),cf(-.20,-.21,-.65)*turn(0,0,.14),brass)
 elseif key=="NPC-05" then
  local teal=rgb(29,104,120)
  crop(teal,rgb(58,211,211))
  cap("Mix pony",v(.72,.66,.78),cf(-.35,.83,.35),sea,soft)
  cap("Mix tail",v(.64,.88,.64),cf(-.54,.41,.61)*turn(-.40,0,-.26),teal,soft)
  cap("Monitor bridge",v(1.38,.15,.34),cf(0,.75,0),navy)
  for _,side in {-1,1} do
   cap("Monitor yoke",v(.14,.56,.26),cf(side*.61,.45,0)*turn(0,0,side*.09),navy)
   cap("Monitor cup",v(.26,.69,.69),cf(side*.63,.04,0),navy,round,satin)
   cap("Monitor ring",v(.086,.54,.54),cf(side*.77,.04,0),rgb(94,233,221),round,satin)
   cap("Monitor cone",v(.075,.31,.31),cf(side*.81,.04,0),brass,round,metal)
  end
 elseif key=="NPC-08" then
  crop(rgb(181,110,53),rgb(247,192,100))
  visor(red)
  cap("Rescue lens",v(1.16,.28,.16),cf(0,.09,-.51),navy,nil,satin)
  for _,side in {-1,1} do
   cap("Sun glint",v(.25,.055,.04),cf(side*.31,.11,-.59)*turn(0,0,.24),sea,nil,satin)
   cap("Temple arm",v(.11,.15,.60),cf(side*.56,.12,-.25),cream)
  end
 elseif key=="NPC-09" then
  local silver=rgb(164,187,202)
  crop(silver,rgb(209,224,226))
  cap("Braided bun",v(.71,.72,.71),cf(.06,.59,.57),silver,soft)
  cap("Quill",v(.15,.87,.17),cf(.39,.78,.48)*turn(0,0,-.71),brass,nil,metal)
  cap("Quill feather",v(.28,.53,.14),cf(.58,.94,.48)*turn(0,0,-.71),sea,soft)
  cap("Reading bridge",v(.21,.065,.07),cf(0,.11,-.58),brass,nil,metal)
  for _,side in {-1,1} do
   cap("Spectacle rim",v(.10,.40,.40),cf(side*.248,.10,-.525)*facing,brass,round,metal)
   cap("Reading glass",v(.045,.30,.30),cf(side*.248,.10,-.582)*facing,navy,round,satin)
  end
 elseif key=="Gardener" then
  crop(hair)
  cap("Field brim",v(.11,2.17,2.21),cf(0,.49,0)*flat,rgb(218,175,95),round)
  cap("Bound brim",v(.065,2.22,2.26),cf(0,.454,0)*flat,sea,round)
  cap("Field crown",v(.51,1.29,1.35),cf(0,.72,0)*flat,rgb(231,195,126),round)
  cap("Field ribbon",v(.17,1.34,1.40),cf(0,.66,0)*flat,sea,round)
  for i=0,4 do
   local a=i*math.pi*.4
   cap("Petal",v(.145,.24,.12),cf(.33,.69,-.61)*turn(0,0,a)*cf(0,.14,0),cream,soft)
  end
  cap("Flower center",v(.18,.18,.14),cf(.33,.69,-.68),brass,soft)
 elseif key=="Busker" then
  crop(navy,rgb(72,60,75))
  cap("Pompadour",v(1.43,.69,1.19),cf(-.07,.73,-.065)*turn(-.24,-.18,-.18),navy,soft)
  cap("Swept curl",v(.99,.32,.65),cf(-.18,.92,-.24)*turn(-.24,-.18,-.21),rgb(78,65,104),soft)
  cap("Tour bridge",v(.22,.065,.09),cf(0,.13,-.565),brass,nil,metal)
  for _,side in {-1,1} do
   cap("Tour glasses",v(.14,.46,.46),cf(.26*side,.12,-.51)*facing,brass,round,metal)
   cap("Tour lens",v(.07,.36,.36),cf(.26*side,.12,-.58)*facing,navy,round,satin)
  end
 elseif key=="Soccer" then
  crop(hair,rgb(128,77,39));band(cream,.36)
  cap("Captain stripe",v(.08,1.29,1.27),cf(0,.37,0)*flat,rgb(46,108,183),round)
  for _,side in {-1,1} do
   pin("Jersey slash",v(.14,.73,.09),cf(side*.54,.16,-.53)*turn(0,0,side*.36),cream)
  end
 elseif key=="Vendor" then
  crop(hair)
  visor(rgb(30,87,91))
  cap("Market cap",v(1.58,.63,1.50),cf(0,.59,0),sea,soft)
  cap("Delivery stamp",v(.31,.31,.08),cf(0,.60,-.743)*turn(0,0,.785),cream)
  cap("Citrus",v(.22,.22,.09),cf(0,.60,-.779),brass,soft)
  cap("Citrus leaf",v(.18,.095,.07),cf(.079,.716,-.778)*turn(0,0,.48),sea,soft)
  scarf(navy,-.615)
 elseif key=="Commuter" or key=="BeachWorker" then
  crop(hair)
  cap("Runner knot",v(.68,.58,.60),cf(0,.66,.53),hair,soft)
  cap("Runner tail",v(.53,.81,.53),cf(0,.22,.69)*turn(-.28,0,.22),hair,soft)
  visor(key=="Commuter" and sea or red)
  cap("Sun stripe",v(.067,1.29,1.27),cf(0,.42,0)*flat,cream,round)
 elseif key=="Fighter" then
  crop(navy,rgb(82,91,112));band(brass,.35)
  for _,side in {-1,1} do
   pin("Coach cord",v(.064,1,.085),cf(side*.22,.51,-.69)*turn(0,0,side*-.42),cream)
  end
  pin("Whistle",v(.26,.32,.18),cf(0,.02,-.72),brass,nil,metal)
 elseif key=="brawler" then
  crop(navy)
  band(red,.39)
  for _,side in {-1,1} do
   cap("Ear pad",v(.28,.65,.76),cf(side*.55,.12,-.04),red,soft)
   cap("Guard boss",v(.082,.36,.36),cf(side*.68,.125,-.04),navy,round,satin)
  end
  cap("Padded brow",v(1.10,.25,.26),cf(0,.37,-.56),red)
  cap("Brow badge",v(.24,.24,.09),cf(0,.39,-.69)*turn(0,0,.785),brass,nil,metal)
  cap("Guard ridge",v(.39,.45,1.27),cf(0,.56,.036),red,soft)
 elseif key=="elite" then
  crop(navy)
  cap("Crest shell",v(1.33,.76,1.38),cf(0,.43,.04),navy,soft,satin)
  for _,side in {-1,1} do
   cap("Temple wing",v(.14,.36,1.06),cf(side*.603,.42,.10)*turn(-.58,0,0),brass,nil,metal)
   cap("Temple notch",v(.14,.17,.73),cf(side*.60,.14,.16)*turn(-.47,0,0),cream)
   cap("Gold brow",v(.62,.16,.14),cf(side*.26,.36,-.54)*turn(0,-side*.32,side*.39),brass,nil,metal)
  end
  cap("Helmet plume",v(.42,.64,1.27),cf(0,.82,.11)*turn(-.33,0,0),red,soft)
 elseif key=="tide" then
  crop(navy,rgb(48,123,156));band(sea,.36)
  for _,side in {-1,1} do
   cap("Wave fin",v(.15,.48,.92),cf(side*.57,.46,.13)*turn(-.68,0,0),sea,soft)
   cap("Fin tip",v(.13,.19,.68),cf(side*.63,.26,.09)*turn(-.68,0,0),cream,soft)
  end
  cap("Foam",v(.44,.18,.14),cf(0,.37,-.59)*turn(0,0,.27),cream)
 elseif key=="rookie" then
  crop(hair,rgb(137,78,44));band(sea,.37)
  cap("Tie knot",v(.29,.30,.27),cf(.52,.32,.31)*turn(.3,0,.41),sea)
  for i=1,2 do
   cap("Tie tail",v(.23,.15,.86),cf(.49+i*.092,.10*i,.68)*turn(.42*i,0,0),i==1 and sea or cream)
  end
 else
  crop(hair)
  if key=="Sanitation" then
   visor(brass)
   cap("Safety shell",v(1.43,.86,1.35),cf(0,.58,.03),brass,soft,satin)
   cap("Helmet rib",v(.18,.77,1.42),cf(0,.66,.04),cream,soft,satin)
  else
   cap("Studio beret",v(1.57,.57,1.26),cf(.09,.62,0)*turn(0,0,.17),red,soft)
   scarf(sea,-.58)
  end
 end
 -- Layer a rank-specific emblem onto the existing two chest plates.
 -- Keep the sleeves, forearms and front hand paths clear at full windup.
 if key=="rookie" or key=="brawler" or key=="elite" or key=="tide" then
  local enamel=if key=="elite" then brass elseif key=="brawler" then red else sea
  for _,side in {-1,1} do
   local rise=if key=="elite" then .61 elseif key=="tide" then -.46 else .36
   local trim=key=="rookie" and navy or cream
   pin("Club chevron",v(.61,.14,.08),cf(side*.39,.14,-.70)*turn(0,0,side*rise),trim)
   if key=="elite" or key=="brawler" then
    pin("Rank stripe",v(.45,.085,.08),cf(side*.38,-.085,-.70)*turn(0,0,side*rise),enamel)
   end
  end
  pin("Medal bezel",v(.32,.32,.095),cf(0,.06,-.734)*turn(0,0,math.pi/4),navy,nil,satin)
  pin("Club enamel",v(.195,.195,.06),cf(0,.06,-.796)*turn(0,0,math.pi/4),enamel,nil,metal)
 end
 local hidden={}
 for _,item in rig.model:GetChildren() do
  if generic[item.Name] and item:IsA("BasePart") then
   hidden[item]=item.LocalTransparencyModifier
   item.LocalTransparencyModifier=1
  end
 end
 folder.Parent=rig.model
 rig.profile=folder;rig.profileHead=head;rig.hidden=hidden;rig.profileKey=key
 profiles+=1
end
local function undress(rig)
 removeProfile(rig)
 if rig.costume then
  rig.costume:Destroy()
  rig.costume=nil
  costumes-=1
 end
end
local function dress(rig,torso,role,tier,concept,seed)
 local model=rig.model
 local left,right=model:FindFirstChild("Left Arm"),model:FindFirstChild("Right Arm")
 local leftLeg,rightLeg=model:FindFirstChild("Left Leg"),model:FindFirstChild("Right Leg")
 if not (left and right and leftLeg and rightLeg) then return end
 local pieces=Instance.new("Folder")
 pieces.Name="ResidentTailoring"
 local v,cf,turn=Vector3.new,CFrame.new,CFrame.Angles
 local metal=Enum.Material.Metal
 local function add(parent,name,size,frame,tint,material)
  tailored(pieces,parent,name,size,frame,tint,material)
 end
 local rgb=Color3.fromRGB
 local ink,linen,gold=rgb(31,48,67),rgb(241,231,202),rgb(224,163,64)
 local accent=if tier=="rookie" then rgb(71,180,168) elseif tier=="brawler" then rgb(224,89,64)
  elseif tier=="elite" then gold elseif seed%2==0 then linen else ink
 local coral,lagoon=rgb(228,72,54),rgb(19,149,144)
 for _,side in {-1,1} do
  local arm=side<0 and left or right
  local leg=side<0 and leftLeg or rightLeg
  -- Above the outsole, leaving the lowest point of the shoe unchanged.
  add(leg,"Toe stripe",v(.82,.12,.08),cf(0,-.77,-.72),accent)
  if tier then
   -- Academy fighters share a badge language, but each has its own
   -- silhouette from the side and across the back as well as head-on.
   if tier=="rookie" then
    add(arm,"Hand tape",v(1.09,.11,1.09),cf(0,-.81,0),linen)
    add(arm,"Boxing cuff",v(1.09,.15,1.09),cf(0,-.38,0),ink)
    add(arm,"Club stripe",v(.12,.86,.67),cf(side*.52,.53,0)*turn(-.38,0,0),accent)
   elseif tier=="brawler" then
    add(arm,"Glove knuckles",v(1.14,.55,.29),cf(0,-.62,-.59),ink)
    add(arm,"Glove piping",v(1.25,.12,1.21),cf(0,-.13,0),linen)
    add(arm,"Shoulder pad",v(.42,.89,1.17),cf(side*.60,.58,0)*turn(0,0,-side*.23),accent)
   else
    add(arm,"Shoulder wing",v(.38,.96,1.12),cf(side*.61,.83,0)*turn(0,0,-side*.46),gold,metal)
    add(arm,"Bracer",v(.26,.82,.88),cf(side*.51,-.41,0),ink,metal)
    add(arm,"Bracer point",v(.09,.41,.41),cf(side*.64,-.38,0)*turn(math.pi/4,0,0),gold,metal)
   end
   add(leg,"Knee inlay",v(.48,.15,.07),cf(0,0,-.68)*turn(0,0,side*.25),accent)
  else
   add(arm,"Sleeve binding",v(1.05,.115,1.05),cf(0,.18,0),accent)
  end
 end
 if tier then
  add(torso,"Academy crest",v(.78,.78,.085),cf(0,.11,.68)*turn(0,0,math.pi/4),ink)
  add(torso,"Rank enamel",v(.42,.42,.075),cf(0,.11,.75)*turn(0,0,math.pi/4),accent,metal)
 elseif concept=="NPC-05" then
  -- The DJ's gold-edged club sash sits above the mixing deck.
  for _,side in {-1,1} do
   add(torso,"Mixer lapel",v(.29,.91,.14),cf(side*.40,.44,-.568)*turn(0,0,side*.37),ink)
  end
  add(torso,"Mixer clasp",v(.35,.35,.10),cf(0,.54,-.545)*turn(0,0,.785),gold,metal)
  for i=-2,2 do
   add(torso,"Level tick",v(.23,.08,.19),cf(i*.36,-.68,-1.65),i==2 and gold or linen,metal)
  end
 elseif concept=="NPC-07" then
  for _,side in {-1,1} do
   add(torso,"Speaker cage",v(.087,1.60,.08),cf(side*.66,0,1.23),gold,metal)
   local arm=side<0 and left or right
   add(arm,"Workshop glove",v(1.025,.65,1.025),cf(0,-.685,0),rgb(99,56,37),Enum.Material.SmoothPlastic)
   add(arm,"Glove binding",v(1.04,.13,1.04),cf(0,-.37,0),rgb(211,131,53),Enum.Material.SmoothPlastic)
   add(arm,"Glove stitch",v(.62,.034,.088),cf(0,-1.012,-.21),linen,Enum.Material.SmoothPlastic)
  end
 elseif concept=="NPC-08" then
  for _,side in {-1,1} do
   add(torso,"Safety webbing",v(.10,.68,.061),cf(side*.70,.33,-.854),linen)
   add(torso,"Safety buckle",v(.24,.22,.086),cf(side*.70,.08,-.878),gold,metal)
  end
  add(torso,"Rescue band",v(.83,.36,.53),cf(0,.55,.85),linen)
  add(torso,"Rescue band",v(.83,.36,.53),cf(0,-.55,.85),linen)
 elseif concept=="NPC-09" then
  for _,side in {-1,1} do
   add(torso,"Scholar stole",v(.32,1.64,.12),cf(side*.55,.08,-.54)*turn(0,0,side*.078),ink)
   add(torso,"Stole edging",v(.30,.14,.05),cf(side*.50,-.58,-.619)*turn(0,0,side*.078),gold,metal)
  end
  add(left,"Book spine",v(.16,1.14,.36),cf(-.42,-.70,-.65),ink)
  add(left,"Page marker",v(.12,.43,.07),cf(.23,-1.16,-.72),rgb(202,71,70))
 elseif role=="Tourist" then
  add(torso,"Pack flap",v(1.48,.44,.21),cf(0,.39,1.08),rgb(166,94,69))
  add(torso,"Pack buckle",v(.25,.27,.13),cf(0,.21,1.22),gold,metal)
  for _,side in {-1,1} do
   add(torso,"Pack webbing",v(.22,1.78,.19),cf(side*.73,.08,-.54),rgb(101,66,61))
  end
 elseif role=="Commuter" then
  add(torso,"Courier strap",v(.20,1.64,.12),cf(-.38,.26,-.59)*turn(0,0,.58),rgb(86,61,47))
  add(torso,"Courier flap",v(1.22,.39,.1),cf(.4,-.23,-.91),rgb(151,96,58))
  add(torso,"Courier clasp",v(.22,.22,.08),cf(.4,-.4,-.99),gold,metal)
 elseif role=="Busker" then
  for _,side in {-1,1} do
   add(torso,"Concert collar",v(.25,.74,.13),cf(side*.39,.61,-.56)*turn(0,0,side*.56),linen)
  end
  add(torso,"Ribbon tie",v(.28,.28,.12),cf(0,.43,-.56)*turn(0,0,.785),gold,metal)
  local neck,bridge=model:FindFirstChild("GuitarNeck"),model:FindFirstChild("WorkerFinishGuitarBridge")
  if neck and bridge then
   -- Use the neck's own frame so the tuning nut and both strings follow
   -- it exactly. The saddle ends seat just inside the bridge's front face.
   local saddle=neck.CFrame:PointToObjectSpace(bridge.CFrame.Position)
   local nut=neck.Size.Y/2-.06
   local z=saddle.Z-bridge.Size.Z*.375
   add(neck,"Guitar nut",v(.37,.095,.28),cf(0,nut,-.18),linen)
   for _,side in {-1,1} do
    add(neck,"Instrument string",v(.038,nut-saddle.Y,.043),cf(side*.085,(nut+saddle.Y)/2,z),linen,metal)
   end
  end
 elseif role=="Gardener" or role=="Vendor" or role=="CafeWorker" then
  for _,side in {-1,1} do
   add(torso,"Apron strap",v(.15,.62,.12),cf(side*.58,.74,-.56)*turn(0,0,side*.18),rgb(109,75,53))
   add(torso,"Apron stud",v(.14,.14,.085),cf(side*.60,.56,-.65),gold,metal)
  end
  if role=="Gardener" then
   add(torso,"Seed pocket",v(.88,.56,.09),cf(.19,-.31,-.66),lagoon)
   for _,side in {-1,1} do
    add(torso,"Sprout",v(.14,.30,.065),cf(.19+side*.10,-.32,-.729)*turn(0,0,-side*.72),linen)
   end
  elseif role=="Vendor" then
   add(torso,"Market sash",v(1.72,.33,.12),cf(0,-.48,-.603),coral)
   add(torso,"Market knot",v(.32,.32,.16),cf(.52,-.48,-.69)*turn(0,0,.70),gold,metal)
  elseif role=="CafeWorker" then
   add(torso,"Pocket cup",v(.28,.14,.05),cf(-.035,-.516,-.727),rgb(19,96,91),Enum.Material.SmoothPlastic)
   add(torso,"Pocket handle",v(.09,.08,.055),cf(.126,-.50,-.73),gold,metal)
   add(torso,"Apron cord",v(.89,.065,.082),cf(.38,-.15,-.65)*turn(0,0,.04),linen,Enum.Material.SmoothPlastic)
  end
 elseif role=="Soccer" then
  add(torso,"Team band",v(1.81,.17,.08),cf(0,.51,.52),linen)
  add(left,"Captain band",v(1.06,.35,1.06),cf(0,.56,0),gold)
  for _,side in {-1,1} do
   local shin=side<0 and leftLeg or rightLeg
   add(shin,"Team sock",v(1.02,.64,1.02),cf(0,-.21,0),linen)
   add(shin,"Sock cuff",v(1.04,.17,1.04),cf(0,.10,0),coral)
  end
  add(torso,"Squad number",v(.93,.93,.089),cf(0,-.19,.52),linen)
  add(torso,"Squad zero",v(.42,.67,.069),cf(0,-.19,.58),ink)
  add(torso,"Number counter",v(.17,.43,.045),cf(0,-.19,.626),linen)
 elseif role=="Sanitation" then
  for _,side in {-1,1} do
   add(torso,"Hi-vis stripe",v(.19,1.48,.09),cf(side*.59,0,-.654),linen)
   add(torso,"Reflector",v(.19,1.61,.09),cf(side*.44,.08,.527)*turn(0,0,side*.34),gold)
  end
  add(torso,"Utility belt",v(1.83,.19,.12),cf(0,-.728,-.684),ink)
  add(torso,"Belt clasp",v(.42,.29,.10),cf(0,-.728,-.764),gold,metal)
 else
  local trim=if seed%3==0 then rgb(206,87,59) elseif seed%3==1 then rgb(44,116,123) else rgb(119,76,114)
  add(torso,"Raised collar",v(1.31,.20,1.12),cf(0,.90,0),trim)
  add(torso,"Neck scarf",v(.34,.85,.14),cf(.36,.53,-.60)*turn(0,0,.28),trim)
  add(torso,"Enamel brooch",v(.19,.19,.09),cf(.28,.70,-.69)*turn(0,0,math.pi/4),gold,metal)
 end
 pieces.Parent=model
 rig.costume=pieces
 costumes+=1
end
local function suspendRig(rig)
 undress(rig)
 rig.blend=0;rig.elapsed=0;rig.costumeArms=nil
 for _,joint in pairs(rig.joints) do if joint.Parent then joint.Transform=CFrame.identity end end
 for _,joint in pairs({rig.rootJoint,rig.neck}) do if joint.Parent then joint.Transform=CFrame.identity end end
 if rig.practiceBall then
  rig.ballVisible=false
  for _,piece in ipairs(rig.practiceBall:GetChildren()) do piece.Transparency=1 end
 end
end
local function clearRig(model)
 local rig=rigs[model];if not rig then return end
 undress(rig)
 if rig.practiceBall then rig.practiceBall:Destroy() end
 for _,joint in pairs(rig.joints) do if joint.Parent then joint.Transform=CFrame.identity end end
 for _,joint in pairs({rig.rootJoint,rig.neck}) do if joint.Parent then joint.Transform=CFrame.identity end end
 rigs[model]=nil
end
script.Destroying:Connect(function()
 destroyed=true
 for _,connection in ipairs(connections) do connection:Disconnect() end
 for model in pairs(rigs) do clearRig(model) end
end)
-- Install teardown before yielding for dependencies; a stopped client must not resume subscriptions.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
if destroyed then return end
local configModule=shared:WaitForChild("Config")
if destroyed then return end
local Config=require(configModule)
if destroyed then return end
if Config.ResonanceLayout then return end
local trainingModule=shared:WaitForChild("TrainingRules")
if destroyed then return end
local TrainingRules=require(trainingModule)
if destroyed then return end
local beamStyle=shared and shared.FindFirstChild and shared:FindFirstChild("BeamStyle")
if beamStyle then
 local ok,connection=pcall(function()
  local style=require(beamStyle)
  if destroyed then return end
  return style.WatchQuality(function(low) lowQuality=low end)
 end)
 if ok and connection then
  if destroyed then connection:Disconnect() else table.insert(connections,connection) end
 end
 if destroyed then return end
end
local function trainingPose(model,poses,now,practice)
 local windupEnds=if practice then practice:GetAttribute("PracticeWindupEnds") else model:GetAttribute("TrainingWindupEnds")
 if type(windupEnds)=="number" and now>=windupEnds-TrainingRules.Windup and now<windupEnds+.25 then
  return poses.guard,poses.windup,ease(1-(windupEnds-now)/TrainingRules.Windup)
 end
 local releasedAt=if practice then practice:GetAttribute("PracticeReleaseAt") else model:GetAttribute("TrainingReleaseAt")
 if type(releasedAt)=="number" and now>=releasedAt then
  local age=now-releasedAt
  if age<.09 then return poses.windup,poses.release,ease(age/.09) end
  if age<.38 then return poses.release,poses.guard,ease((age-.09)/.29) end
 end
 return poses.guard,poses.guard,0
end
local function reduced()
 if viewer and viewer:GetAttribute("BossReducedEffects")~=false then return true end
 if not gui then return false end
 local ok,value=pcall(function()return gui.ReducedMotionEnabled end)
 return not ok or value==true
end
-- The planted foot travels back at body speed. The returning leg lifts
-- through mid-stride. Account for the custom R6 ankle and shoe overhang
-- instead of translating the whole resident up through each step.
local function legPose(phase,blend)
 local u=phase%1
 local lift=0
 local reach
 if u<.5 then
  reach=1-4*u
 else
  local progress=(u-.5)*2
  lift=math.sin(progress*math.pi)^2
  reach=2*ease(progress)-1
 end
 local angle=math.asin(.46*blend*reach)
 local toe=if angle<0 then .71 else .51
 local rise=1.995*(math.cos(angle)-1)+toe*math.abs(math.sin(angle))
 return CFrame.new(0,rise+.24*blend*lift,0)*CFrame.Angles(angle,0,0),.24*blend*lift
end
-- Compensate for lean and stance using the lowest corner of the actual shoe.
-- Apply after easing so a quick transfer of weight cannot bury either sole.
local function plant(stance,hip,side,lift)
 local shoe=stance*CFrame.new(side*.5,-1,0)*hip*CFrame.new(0,-1.78,-.1)
 local bottom=shoe.Position.Y-.525*math.abs(shoe.RightVector.Y)-.215*math.abs(shoe.UpVector.Y)-.61*math.abs(shoe.LookVector.Y)
 return hip+stance:VectorToObjectSpace(Vector3.new(0,-3-bottom+(lift or 0),0))
end
-- A deliberate reach with an asymmetric return and a short hold. The
-- pause between actions keeps idle workers from pumping their arms.
local function reach(t)
 return ease(t/.27)*(1-ease((t-.41)/.43))
end
local function supportArms(concept,time,side,working,talking,quiet)
 local left=side==1
 local beat=quiet and .3 or reach((time/3.7)%1)
 if concept=="NPC-05" then
  -- Marina holds above the pads, tapping alternate accents.
  local tap=working and not quiet and reach((time*.88+side*.23)%1) or 0
  return 1.39-.115*tap+(talking and not left and .42 or 0),side*(.26+.035*tap)
 elseif concept=="NPC-07" then
  -- One hand stays by the tool belt while the other checks the dial.
  if talking then return left and 1.1+.23*beat or .17,-side*.12 end
  if not working then return left and .10 or .24+.085*math.sin(time*2),-side*.10 end
  if left then return .14+.26*beat,-.13 end
  return .29+1.02*beat+.08*beat*math.sin(time*9),.14-.15*beat
 elseif concept=="NPC-08" then
  -- Shade the eyes while surveying the horizon.
  if not working then return left and .10 or (talking and 1.12 or .27),-side*.14,.07 end
  return left and .10 or 2.24+.12*math.sin(time*1.8),left and -.15 or .14,.07
 elseif concept=="NPC-09" then
  -- Lyra raises the book, pauses, then marks a page.
  local page=working and beat or 0
  return left and .80+.16*page or (talking and 1.32 or .26+.94*page),left and -.06 or .14-.11*page
 end
end
local function workerArm(role,left,beat,echo,carriage,time)
 -- Keep the carrying wrist level throughout an approach, including the
 -- stop before a pour. The tray has an authored -.8 radian grip.
 if role=="CafeWorker" then
  if left then return carriage and .8 or .14+.32*echo,carriage and 0 or -.12 end
  return carriage and .12+.19*beat or .22+.99*beat,.15-.12*beat
 elseif role=="Vendor" then
  if left then return .25+.36*echo,-.13 end
  return .17+.90*beat,.10-.10*beat
 elseif role=="Busker" then
  -- The left hand frets while the free hand sweeps across the sound hole.
  if left then return 1.57+.10*echo,.33 end
  -- The R6 hand extends half a stud inward. Keep the strum on the
  -- outside lip of the soundboard, with the wrist clear of the chest.
  return .48+.19*math.sin(time*8)+.15*beat,.018+.012*math.sin(time*8)
 elseif role=="Fighter" then
  if left then return .29+.31*echo,-.14 end
  return .33+1.17*beat,.29-.22*beat
 end
end
local practiceGoal=Config.CompactCity and Config.CityLayout.Soccer.practiceGoal or Vector3.new(628,2.05,586)
local function register(model)
 if destroyed or rigs[model] then return end
 rigs[model]={model=model,joints={},phase=((model:GetAttribute("AnimationSeed") or 1)*.17)%1,blend=0,elapsed=0}
 if model:GetAttribute("DisplayName")=="Nick Booty" then rigs[model].practiceBall=makePracticeBall() end
end
table.insert(connections,Collection:GetInstanceAddedSignal("CityResident"):Connect(register))
table.insert(connections,Collection:GetInstanceRemovedSignal("CityResident"):Connect(clearRig))
for _,model in ipairs(Collection:GetTagged("CityResident")) do register(model) end
table.insert(connections,Run.PreSimulation:Connect(function(dt)
 local camera=workspace.CurrentCamera;if not camera then return end
 local maxCostumes=lowQuality and 4 or 8
 local maxProfiles=lowQuality and 2 or 4
 if costumes>maxCostumes or profiles>maxProfiles then
  local eye=camera.CFrame.Position
  local dressedRigs={}
  for model,rig in pairs(rigs) do
   if rig.costume then
    local root=model:FindFirstChild("HumanoidRootPart")
    local distance=root and (root.Position-eye).Magnitude or math.huge
    table.insert(dressedRigs,{rig=rig,distance=distance})
   end
  end
  table.sort(dressedRigs,function(a,b) return a.distance>b.distance end)
  -- Undressing also removes the portrait, so trim that layer second.
  for _,entry in ipairs(dressedRigs) do
   if costumes<=maxCostumes then break end
   undress(entry.rig)
  end
  for _,entry in ipairs(dressedRigs) do
   if profiles<=maxProfiles then break end
   removeProfile(entry.rig)
  end
 end
 local now,quiet
 local dressed=false
 local fitted=false
 for model,rig in pairs(rigs) do
  if not model:IsDescendantOf(workspace) or model:GetAttribute("ResidentActive")==false then
   if not rig.suspended then suspendRig(rig);rig.suspended=true end
   continue
  end
  local root=model:FindFirstChild("HumanoidRootPart");local torso=model:FindFirstChild("Torso")
  local humanoid=model:FindFirstChildOfClass("Humanoid")
  if not root or not torso or not humanoid then
   -- Partial streaming must not leave a detached local practice prop visible.
   if not rig.suspended then suspendRig(rig);rig.suspended=true end
   continue
  end
  rig.suspended=false
  local distance=(root.Position-camera.CFrame.Position).Magnitude
  rig.elapsed+=dt
  local interval=distance<70 and (lowQuality and 1/30 or 0) or distance<160 and 1/20 or 1/5
  if rig.elapsed<interval then continue end
  local elapsed=math.min(rig.elapsed,.2);rig.elapsed=0
  local poseAlpha=1-math.exp(-elapsed*14)
  local velocity=root.AssemblyLinearVelocity
  local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
  local seated=humanoid.SeatPart~=nil
  local alive=humanoid.Health>0
  local moving=not seated and alive and speed>.4 and humanoid.FloorMaterial~=Enum.Material.Air
  if quiet==nil then quiet=reduced() end
  rig.blend+=((moving and 1 or 0)-rig.blend)*math.min(elapsed*10,1)
  if moving then rig.phase=(rig.phase+elapsed*math.min(speed,15)/3.68)%1 end
  local cycle=rig.phase*math.pi*2
  local swing=math.cos(cycle-.20)*.42*rig.blend
  now=now or workspace:GetServerTimeNow()
  local role=model:GetAttribute("Role")
  local tier=role=="Fighter" and model:GetAttribute("TrainingTier")
  local concept=model:GetAttribute("SupportConcept")
  local workRequested=model:GetAttribute("Working")
  local working=workRequested and alive and not moving
  local closeIdle=distance<180 and not moving
  local gesturing=closeIdle and model:GetAttribute("Gesturing")
  local reading=seated and model:GetAttribute("Reading")
  local applauding=alive and not moving and not seated and model:GetAttribute("Applauding")
  local animationSeed=model:GetAttribute("AnimationSeed") or 1
  if not alive or distance>110 or rig.costume and rig.costume.Parent~=model then
   undress(rig)
  elseif not rig.costume and not dressed and distance<88 and costumes<maxCostumes and torso.Parent then
   dress(rig,torso,role,tier,concept,animationSeed)
   dressed=true
  end
  if rig.profile and (distance>74 or rig.profile.Parent~=model or rig.profileHead.Parent~=model
   or concept and concept~=rig.profileKey) then removeProfile(rig) end
  if not fitted and not rig.profile and rig.costume and profiles<maxProfiles and distance<56
   and (concept or tier or model:GetAttribute("WorkUniform")) then
   local head=model:FindFirstChild("Head")
   if head then
    local key=concept or tier or role
    if tier=="rookie" and model:GetAttribute("DisplayName")=="Tidekeeper apprentice · Lv 1" then key="tide" end
    portrait(rig,head,torso,key)
    fitted=true
   end
  end
  local workStart=model:GetAttribute("WorkStarted")
  local workAge=(now-(workStart or now))%(role=="Soccer" and 6.5 or 5)
  local time=quiet and 0 or now
  local talking=gesturing and not seated and alive
  local balance=quiet and 0 or math.sin(cycle)*rig.blend
  local gaitYaw=quiet and 0 or math.cos(cycle)*rig.blend*.085
  local carriage=alive and not seated and role=="CafeWorker" and model:GetAttribute("WorkStep")==2
  local acting=working and closeIdle and not seated and not talking
  local period=if role=="Fighter" then 2.35 elseif role=="CafeWorker" then 3.95 else 3.26
  local clock=(now-(workStart or 0))/period+animationSeed*.37
  local beat=quiet and .32 or reach(clock%1)
  local echo=quiet and .24 or reach((clock-.23)%1)
  -- Let the eyes arrive first. Idle focus holds for a moment before the
  -- shoulders follow, with a longer pause between shifts than during speech.
  local listening=not quiet and alive and closeIdle and not (seated or working or talking or applauding or carriage or tier)
  local focus=if listening and distance<100 then (now/7.3+animationSeed*.17)%1 else nil
  local glanceLead=focus and reach(focus*2) or 0
  local follow=focus and reach((focus-.047)*2) or 0
  local facing=animationSeed%2==0 and -1 or 1
  local rest=if quiet or not closeIdle or not alive or seated then 0 else math.sin(now*1.56+animationSeed)
  local guardPulse=if quiet or not tier then 0 else math.sin(now*2.5+animationSeed)
  local routine=model:GetAttribute("PracticeRoutine") or "Miss"
  local from,to,weight
  local localCharacter=tier and viewer and viewer.Character
  local practice=localCharacter and localCharacter:GetAttribute("PracticeTrainer")==model.Name
   and (localCharacter:GetAttribute("PracticeWindupEnds") or now-(localCharacter:GetAttribute("PracticeReleaseAt") or -1)<.38)
  if (closeIdle or practice) and alive and not seated and role=="Fighter" then
   local poses=trainerPoses[tier]
   if poses then from,to,weight=trainingPose(model,poses,now,practice and localCharacter) end
  end
  rig.rootJoint=rig.rootJoint and rig.rootJoint.Parent and rig.rootJoint or torso:FindFirstChild("RootJoint")
  if rig.rootJoint then
   local stumble=working and role=="Soccer" and routine=="Trip" and workAge>=1.3 and workAge<4.3 and math.sin((workAge-1.3)/3*math.pi) or 0
   local breath=quiet and 0 or math.sin(now*1.7+animationSeed)*.012*(1-rig.blend)
   local workLean=if acting and (role=="Gardener" or role=="Sanitation") then .09
    elseif acting and role~="Soccer" then .026+.075*beat else 0
   local turn=if carriage then 0 elseif talking and not quiet then -.13+.09*beat
    elseif acting and role=="Busker" then .08*math.sin(time*3)
    elseif acting and role~="Soccer" then .11*(beat-echo) else gaitYaw+.035*rest+.12*facing*follow
   local lean=if carriage then 0 else -.65*stumble-workLean-.045*rig.blend
   local shift=if acting and role~="Soccer" then .065*(beat-echo) else -.058*balance+.021*rest-.078*facing*follow
   local dip=quiet and 0 or .076*rig.blend*math.abs(math.cos(cycle))
   local roll=if carriage or quiet then 0 else math.sin(workAge*8)*.12*stumble-.027*balance+.022*rest
   local pose=CFrame.new(shift,breath-dip,0)*CFrame.Angles(lean,turn,roll)
   if from then
    -- Settle into a fighter's weight-bearing side between strikes only.
    pose=trainerFrame(from,to,weight,1,not quiet and tier)
    if from==to and guardPulse~=0 then
     local swayShift=guardPulse*(tier=="brawler" and .115 or .055)
     pose=CFrame.new(swayShift,breath,0)*pose
    end
   end
   rig.rootJoint.Transform=rig.rootJoint.Transform:Lerp(pose,carriage and 1 or poseAlpha)
  end
  rig.neck=rig.neck and rig.neck.Parent and rig.neck or torso:FindFirstChild("Neck")
  if rig.neck then
   local idle=not moving and not working and not seated and not gesturing
   local glance=idle and (.32*facing*glanceLead-.075*facing*follow) or 0
   local gaze=reading==true and -.22 or working and -.06 or 0
   if talking and not quiet then gaze=-.035-.15*beat+.085*echo;glance=.11+.075*(beat-echo)
   elseif acting and concept=="NPC-08" then glance=math.sin(time*1.25)*.48;gaze=.06
   elseif acting and concept=="NPC-09" then gaze=-.26;glance=.16
   elseif acting and (concept=="NPC-07" or role=="CafeWorker" or role=="Vendor") then
    gaze=-.08-.15*beat;glance=.19*(echo-beat)
   end
   local pose=from and trainerFrame(from,to,weight,2,not quiet and tier) or CFrame.Angles(gaze,quiet and 0 or glance-gaitYaw,.027*rest)
   rig.neck.Transform=rig.neck.Transform:Lerp(pose,poseAlpha)
  end
  if rig.practiceBall then
   local visible=working and distance<180
   if rig.ballVisible~=visible then
    rig.ballVisible=visible
    for _,piece in ipairs(rig.practiceBall:GetChildren()) do piece.Transparency=visible and 0 or 1 end
   end
   if visible then
    local forward=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if forward.Magnitude>.01 then forward=forward.Unit end
    local position=root.Position-Vector3.new(0,1.9,0)+forward*1.65
    local spin=0
    if routine=="OwnGoal" then
     local t=math.clamp((workAge-1.2)/2.5,0,1)
     -- This local prop rolls through the existing goal; it never scores quest progress.
     position=position:Lerp(practiceGoal,1-(1-t)^2);spin=t*math.pi*10
    elseif routine=="Trip" then
     local t=math.clamp((workAge-1.3)/1.5,0,1)
     position+=forward*t*2.2;spin=t*3
    end
    rig.practiceBall:PivotTo(CFrame.new(position)*CFrame.Angles(spin,0,0))
   end
  end
  for i,name in ipairs(jointNames) do
   local joint=rig.joints[i]
   if not joint or not joint.Parent then joint=torso:FindFirstChild(name);rig.joints[i]=joint end
   if not joint then continue end
   local angle=(i==1 or i==4) and swing or -swing
   if closeIdle then
    if workRequested then
     if role=="Sanitation" and i==2 then angle=model:GetAttribute("Repairing") and (-.9+math.sin(time*5)*.4) or (-.15+math.sin(time*2)*.3)
     elseif role=="BeachWorker" and i==2 then angle=-.7+math.sin(time*2.5)*.2
     elseif role=="Soccer" then
      if workAge<1 and i==4 then angle=.6*math.sin(workAge*math.pi/2)
      elseif workAge<1.5 and i==4 then angle=-1.1*math.sin((workAge-1)*math.pi*2)
      elseif routine=="Trip" and workAge>=1.3 and workAge<4.3 then
       local flail=math.sin((workAge-1.3)/3*math.pi)
       if i<=2 then angle=(-1.7+math.sin(workAge*9+i)*.3)*flail
       else angle=(i==3 and .5 or -.8)*flail end
      elseif ((routine=="OwnGoal" and workAge>=3.7 and workAge<5.1) or (routine=="Miss" and workAge>=1.5 and workAge<3)) and i<=2 then angle=-2.5
      elseif ((routine=="OwnGoal" and workAge>=5.1) or (routine=="Miss" and workAge>=3 and workAge<4.8)) and i==2 then angle=-2.1 end
     elseif role=="Gardener" and i==2 then angle=-1.54+math.sin(time*1.6)*.04
     elseif role=="Artist" and i==2 then angle=-1.04-.43*beat-.12*beat*math.sin(time*7)
     elseif role=="Artist" and i==1 then angle=-.64-.14*echo end
    end
   end
   if seated then
    if i>=3 then angle=-math.pi/2 elseif reading and i==1 then angle=-1.15 else angle=-.15 end
   end
   -- These custom R6 joints have no rotated basis: positive X bends toward -Z.
   if not alive then
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(0,0,0),poseAlpha)
   elseif from then
    local pose=joint.Transform:Lerp(trainerFrame(from,to,weight,i+2,not quiet and tier),poseAlpha)
    if i>=3 and rig.rootJoint and joint.Part1 then
     pose=plant(rig.rootJoint.Transform,pose,i==3 and -1 or 1)
    end
    joint.Transform=pose
   elseif i>=3 and not seated and (moving or rig.blend>.01 and not working) then
    -- The blend already eases in and out. A second filter would lag the
    -- planted leg and pull its toe through the floor on faster strides.
    local pose,lift=legPose(rig.phase+(i==4 and .5 or 0),rig.blend)
    if rig.rootJoint and joint.Part1 then pose=plant(rig.rootJoint.Transform,pose,i==3 and -1 or 1,lift) end
    joint.Transform=pose
   elseif i<=2 and moving and trainerPoses[tier] then
    local guard=trainerPoses[tier].guard[i+2]
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(guard[1]-.45*angle,0,guard[3]),poseAlpha)
   elseif i<=2 and concept and not seated then
    -- Props stay welded while their owner pauses. Start over the pads
    -- rather than sweeping an arm up through the deck on stream-in.
    local side=i==1 and 1 or -1
    local pitch,roll,offset=supportArms(concept,time,side,acting,talking,quiet)
    local pose=CFrame.Angles(pitch or -angle,0,roll or 0)
    if offset then pose=CFrame.new(-side*offset,0,0)*pose end
    joint.Transform=if quiet or not rig.costumeArms then pose else joint.Transform:Lerp(pose,poseAlpha)
    if i==2 then rig.costumeArms=true end
   elseif i<=2 and not seated and (carriage or role=="Busker" or acting and (role=="CafeWorker" or role=="Vendor" or role=="Fighter")) then
    local pitch,roll=workerArm(role,i==1,beat,echo,carriage,time)
    -- Eric carries the guitar even while interrupted. Keep a firm grip
    -- on the neck instead of blending the fret hand through his chest.
    if role=="Busker" and i==2 and not acting then
     pitch=talking and .29+.28*beat or .13
     roll=.12
    end
    if carriage and i==2 and moving then pitch=.06-angle*.66 end
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(pitch,0,roll),(carriage or role=="Busker") and i==1 and 1 or poseAlpha)
   elseif applauding and i<=2 then
    -- Bring both hands together in front of the chest; phase offsets keep
    -- several spectators from clapping in perfect synchronization.
    local inward=.55+(quiet and 0 or math.sin(now*9+animationSeed)*.2)
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(1.15,0,(i==1 and 1 or -1)*inward),poseAlpha)
   elseif i<=2 and talking then
    local lead=(i==1)==(animationSeed%2==0)
    local pitch=lead and .78+.51*beat or .19+.18*echo
    local roll=(i==1 and -1 or 1)*(lead and .14+.17*echo or .09)
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(pitch,0,roll),poseAlpha)
   elseif i<=2 and not seated and not working then
    -- A relaxed asymmetrical stance flows into the opposite arm swing.
    local side=i==1 and -1 or 1
    local shoulder=(side*animationSeed)%3==1 and .14 or .065
    local settle=if side==facing then .16*follow else -.058*follow
    local pose=CFrame.Angles(-angle+shoulder*(1-rig.blend)+rest*side*.055+settle,-side*gaitYaw,side*(.074+.035*follow))
    joint.Transform=joint.Transform:Lerp(pose,poseAlpha)
   elseif i>=3 and not seated and rig.rootJoint and joint.Part1 and distance<110 and not (working and role=="Soccer") then
    -- Root lean while pouring, tuning or chatting must not lift a boot.
    -- The football routine deliberately kicks and falls away from its stance.
    local pose=joint.Transform:Lerp(CFrame.Angles(-angle,0,0),poseAlpha)
    joint.Transform=plant(rig.rootJoint.Transform,pose,i==3 and -1 or 1)
   else
    joint.Transform=joint.Transform:Lerp(CFrame.Angles(-angle,0,0),poseAlpha)
   end
  end
 end
end))
