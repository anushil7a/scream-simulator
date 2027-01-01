-- Map10 original island builder. Compatibility module name; no compact-city geometry retained.
local Layout=require(game:GetService("ReplicatedStorage").Shared.CompactLayout)
local City={};local V=Vector3.new
local function part(parent,name,size,position,color,solid)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Color=color
 p.Anchored=true;p.Material=Enum.Material.SmoothPlastic;p.CanCollide=solid;p.CanTouch=false;p.CanQuery=solid;p.Parent=parent
 return p
end
local plantOffsets={{-4.8,-4.8},{4.8,-4.8},{0,0},{-4.8,4.7},{4.8,4.7}}
local petalOffsets={{-1.02,0},{1.02,0},{0,-1.02},{0,1.02}}
local flowerColors={Color3.fromRGB(239,141,112),Color3.fromRGB(244,194,112),Color3.fromRGB(183,137,209)}
local function plantGarden(soil,bedIndex)
 soil.Color=Color3.fromRGB(127,97,71);soil.Material=Enum.Material.Ground
 local garden=Instance.new("Model");garden.Name="GardenPlantings";garden.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local top=soil.Position.Y+soil.Size.Y/2
 for index,offset in ipairs(plantOffsets) do
  local x,z=soil.Position.X+offset[1],soil.Position.Z+offset[2]
  local function layer(name,y,size,color,dx,dz)
   local planting=part(garden,name..index,size,V(x+(dx or 0),top+y,z+(dz or 0)),color,false)
   planting.Shape=Enum.PartType.Ball;planting.CastShadow=false
  end
  layer("Leaves",.42,V(5.15,1.1,4.35),Color3.fromRGB(77,132,79))
  local color=flowerColors[bedIndex+1]
  for petal,direction in ipairs(petalOffsets) do
   local size=direction[1]~=0 and V(2.28,.68,1.77) or V(1.77,.68,2.28)
   layer("Petal"..petal.."_",1.02,size,color,direction[1],direction[2])
  end
  layer("Center",1.31,V(1.3,.63,1.3),Color3.fromRGB(253,222,151))
 end
 -- Frame the planting, keeping the trim inside the collidable bed footprint.
 local timber=Color3.fromRGB(182,143,94)
 for _,side in ipairs({-1,1}) do
  local lip=part(garden,"Planter lip",V(19.5,.42,1.12),soil.Position+V(0,.01,side*10.28),timber,false)
  lip.Material=Enum.Material.WoodPlanks
  local endcap=part(garden,"Planter end cap",V(1.12,.42,19.44),soil.Position+V(side*9.17,.01,0),timber,false)
  endcap.Material=Enum.Material.WoodPlanks
 end
 garden.Parent=soil
end
local function placeGardenStatus(marker)
 local status=Instance.new("BillboardGui")
 status.Name="GardenStatus";status.Size=UDim2.fromOffset(106,25)
 status.StudsOffsetWorldSpace=V(0,3.8,-2.4);status.MaxDistance=32;status.Enabled=false
 local caption=Instance.new("TextLabel")
 caption.Name="Caption";caption.Size=UDim2.fromScale(1,1);caption.BorderSizePixel=0
 caption.Font=Enum.Font.GothamBold;caption.TextSize=14
 caption.TextColor3=Color3.fromRGB(250,244,226);caption.Text=""
 local corners=Instance.new("UICorner");corners.CornerRadius=UDim.new(0,5);corners.Parent=caption
 caption.Parent=status;status.Parent=marker
end
local function dressBottle(marker,index)
 local model=Instance.new("Model");model.Name="BottleVisual";model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 -- This row of pickups sits on the flat Map10 beach at Y = 0.
 local frame=CFrame.new(marker.Position.X,.31,marker.Position.Z)*CFrame.Angles(0,math.rad(27+index*48),0)
 local function section(name,offset,length,diameter,color)
  local p=part(model,name,V(length,diameter,diameter),marker.Position,color,false)
  p.Shape=Enum.PartType.Cylinder;p.CFrame=frame*CFrame.new(offset,0,0);p.CastShadow=false
 end
 local blue=Color3.fromRGB(34,111,142)
 section("Body",0,.96,.66,blue)
 section("Label",-.19,.36,.68,Color3.fromRGB(244,229,174))
 section("Neck",.55,.38,.30,blue)
 section("Cap",.79,.17,.39,Color3.fromRGB(34,55,73))
 marker.Transparency=1;marker.CastShadow=false
 model.Parent=marker
end
-- Keep the actual prompt under QuestObjects. The counter streams as one unit.
local function marketCafe(parent,marker)
 marker.Transparency=1;marker.CastShadow=false
 local stand=Instance.new("Model");stand.Name="MarketCafe";stand.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 -- Reserve six studs for the radius-three guide to reach the service point.
 local base=marker.Position-V(0,2,6)
 local teal=Color3.fromRGB(22,90,91)
 local linen=Color3.fromRGB(255,234,186)
 local brass=Color3.fromRGB(238,169,71)
 local walnut=Color3.fromRGB(93,52,39)
 local function piece(name,size,x,y,z,color,solid)
  return part(stand,name,size,base+V(x,y,z),color,solid==true)
 end
 piece("ServiceCounter",V(6,3,2.8),0,1.5,0,teal,true)
 piece("Footrail",V(6.12,.23,2.92),0,.45,0,brass)
 piece("Worktop",V(6.5,.25,3.2),0,3.125,0,walnut)
 for _,x in {-2.83,2.83} do
  piece("CanopyPost",V(.24,3.9,.24),x,5.2,-1.15,walnut,true)
 end
 for i=-3,3 do
  local shade=piece("Canvas",V(1,.25,4),i,7.1,0,i%2==0 and teal or linen)
  shade.CFrame*=CFrame.Angles(math.rad(9),0,0)
 end
 local sign=piece("CafeFascia",V(7,1.15,.25),0,6.32,1.92,teal)
 piece("GoldEdge",V(7,.1,.28),0,5.74,1.92,brass)
 for _,face in {Enum.NormalId.Back,Enum.NormalId.Front} do
  local board=Instance.new("SurfaceGui");board.Face=face;board.CanvasSize=Vector2.new(560,92);board.MaxDistance=110
  local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1
  text.Font=Enum.Font.GothamBold;text.TextSize=64;text.TextColor3=linen;text.Text="COFFEE";text.Parent=board;board.Parent=sign
 end
 for _,x in {-1.9,-1.12,1.65} do
  local function round(name,height,diameter,y,color)
   local p=piece(name,V(height,diameter,diameter),x,y,.42,color)
   p.Shape=Enum.PartType.Cylinder;p.CFrame*=CFrame.Angles(0,0,math.pi/2)
  end
  round("Cup",.75,.56,3.625,linen)
  round("Sleeve",.32,.59,3.62,brass)
  round("Lid",.1,.64,4.05,walnut)
 end
 stand.Parent=parent
end
local markerGold=Color3.fromRGB(238,169,71)
local markerWalnut=Color3.fromRGB(93,52,39)
local markerLinen=Color3.fromRGB(255,234,186)
local function markerVisual(marker,modelName,frame)
 marker.Transparency=1;marker.CastShadow=false
 local model=Instance.new("Model");model.Name=modelName;model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 return model,function(pieceName,size,x,y,z,color)
  local cf=frame*CFrame.new(x,y,z)
  local p=part(model,pieceName,size,cf.Position,color,false)
  p.CFrame=cf;p.CastShadow=false
  return p
 end
end
local function dressTimingFlag(marker,finish)
 -- Use the north timing post itself, clear of the lane and above the countdown bands.
 local pos=marker.Position
 local model,piece=markerVisual(marker,"TimingFlag",CFrame.new(pos.X,.22,pos.Z-(finish and 10 or 7))*CFrame.Angles(0,-math.pi/2,0))
 piece("Footing",V(1.8,.52,1.8),0,.26,0,markerWalnut).Material=Enum.Material.WoodPlanks
 piece("Bollard",V(.78,6.18,.78),0,3.61,0,markerWalnut).Material=Enum.Material.WoodPlanks
 piece("BrassCap",V(.92,.22,.92),0,6.81,0,markerGold)
 piece("TimingPennant",V(3,1.5,.11),1.87,5.86,0,finish and markerLinen or markerGold)
 if finish then
  for i=0,3 do
   piece("FinishCheck",V(.75,.75,.14),.745+i*.75,5.485+(i%2)*.75,0,markerWalnut)
  end
 else
  piece("StartStripe",V(.45,1.5,.14),2.73,5.86,0,markerLinen)
 end
 model.Parent=marker
end
local function dressCafeDropoff(marker)
 local pos=marker.Position
 -- Inland paths reach the first two pedestals. The cross-pier approach is from the west.
 local frame=CFrame.new(pos.X,.22,pos.Z+6)
 if marker.Name=="LookoutDelivery" then
  frame=CFrame.new(pos.X+6,.14,pos.Z)
 elseif marker.Name=="PierDelivery" then
  frame=CFrame.new(pos.X+7,.14,pos.Z)*CFrame.Angles(0,math.pi/2,0)
 end
 local model,piece=markerVisual(marker,"CafeDropoff",frame)
 local teal=Color3.fromRGB(22,90,91)
 piece("Plinth",V(1.8,.22,1.5),0,.11,0,markerWalnut).Material=Enum.Material.WoodPlanks
 piece("Pedestal",V(1.2,2.58,1),0,1.5,0,teal)
 piece("Tray",V(2.65,.22,1.65),0,2.9,0,markerWalnut).Material=Enum.Material.WoodPlanks
 piece("BrassFascia",V(2.25,.13,.08),0,2.9,-.83,markerGold)
 for _,x in {-.66,.42} do
  local cup=piece("Cup",V(.69,.56,.56),x,3.355,-.05,markerLinen)
  local sleeve=piece("Sleeve",V(.26,.59,.59),x,3.31,-.05,markerGold)
  local lid=piece("Lid",V(.1,.63,.63),x,3.75,-.05,teal)
  for _,round in {cup,sleeve,lid} do
   round.Shape=Enum.PartType.Cylinder;round.CFrame*=CFrame.Angles(0,0,math.pi/2)
  end
 end
 model.Parent=marker
end
local function prompt(p,action,text,object)
 p:SetAttribute("QuestAction",action)
 local pr=Instance.new("ProximityPrompt");pr.ActionText=text;pr.ObjectText=object or p.Name
 pr.KeyboardKeyCode=Enum.KeyCode.F;pr.MaxActivationDistance=10;pr.HoldDuration=action=="Garden" and 1.5 or .25;pr.RequiresLineOfSight=false;pr.Parent=p
 return pr
end
local function volleyCourt(parent,v)
 local sea=Color3.fromRGB(26,77,86)
 local tape=Color3.fromRGB(208,102,45)
 local center=(v.netMinX+v.netMaxX)/2
 local width=v.netMaxX-v.netMinX
 local function trim(name,x,y,z,w,h,d,color)
  part(parent,name,V(w,h,d),V(x,y,z),color,false).CastShadow=false
 end
 local net=part(parent,"VolleyNet",V(width,4,.2),V(center,6,v.netZ),sea,false)
 net.Transparency=.91;net.CastShadow=false
 for _,x in {v.netMinX-1,v.netMaxX+1} do
  part(parent,"VolleyPost",V(.5,9,.5),V(x,4.5,v.netZ),sea,true)
 end
 -- Bind to both posts while leaving the playable top exactly eight studs high.
 trim("VolleyTape",center,7.87,v.netZ,width+2,.26,.25,tape)
 trim("VolleyCord",center,4.07,v.netZ,width+2,.14,.23,sea)
 for i=1,3 do trim("VolleyCord",center,4+i,v.netZ,width,.06,.08,sea) end
 for i=0,20 do trim("VolleyMesh",v.netMinX+width*i/20,6,v.netZ,.075,3.86,.09,sea) end
 -- The paint follows ball scoring bounds. Players may step farther out to serve.
 for _,x in {v.min.X,v.max.X} do
  trim("VolleyBoundary",x,.16,(v.min.Z+v.max.Z)/2,.38,.08,v.max.Z-v.min.Z,sea)
 end
 for _,z in {v.min.Z,v.max.Z} do
  trim("VolleyBoundary",(v.min.X+v.max.X)/2,.16,z,v.max.X-v.min.X-.38,.08,.38,sea)
 end
end
-- Tapered shoals follow the authored shelf ends, including the re-cut Nexus headlands.
local function shoal(ocean,x,y,z,length,yaw)
 local edge=CFrame.new(x,y,z)*CFrame.Angles(0,yaw,0)
 local function ribbon(name,along,out,dy,width,depth,angle,tint,fade)
  local cf=edge*CFrame.new(along,dy,-out)*CFrame.Angles(0,angle,0)
  local p=part(ocean,name,V(width,.16,depth),V(x,y+dy,z),tint,false)
  p.CFrame=cf;p.CastShadow=false;p.Transparency=fade
  local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
 end
 local foam=Color3.fromRGB(201,241,228)
 ribbon("TidalShallow",0,5,.13,length*1.18,43,.035,Color3.fromRGB(61,184,179),.75)
 ribbon("SurfFoam",-length*.18,18,.26,length*.44,2.1,.09,foam,.4)
 ribbon("SurfFoam",length*.21,22,.31,length*.24,1.35,-.065,foam,.4)
end
function City.Build(parent,withMap10Finish)
 local ocean,waterline
 for _,spec in ipairs(Layout.PartSpecs) do
  -- The finishing pass supplies crystals, lava channels and layered speaker drivers.
  local id=spec.id
  if withMap10Finish and not spec.collidable
   and (id:match("^Crystal%d+$") or id:match("^LavaFissure%d+$") or id:match("^BranchLava%d+$") or id:match("^Speaker[0-2]%d%d$")) then continue end
  local oceanTile=id=="Sea" or id:match("^SeaHorizon")
  if oceanTile and not ocean then
   ocean=Instance.new("Model")
   ocean.Name="OceanBackdrop";ocean.ModelStreamingMode=Enum.ModelStreamingMode.Persistent;ocean.Parent=parent
  end
  local p=part(oceanTile and ocean or parent,spec.id,spec.size,spec.position,spec.color,spec.collidable)
  if oceanTile then
   p.CastShadow=false
   -- Ridgelines fills the paired world's Terrain up to -4 above the deep sea tiles.
   if id=="Sea" then waterline=Layout.MasterArenaCenter and -4 or spec.position.Y+spec.size.Y/2 end
   if id:match("^SeaHorizon") then p.Transparency=.14 end
  elseif withMap10Finish and waterline then
   local pos,size=spec.position,spec.size
   if id:match("^IslandCore[1-6]$") or id==(Layout.MasterArenaCenter and "IslandCoreAcademy" or "IslandCore0") then
    shoal(ocean,pos.X,waterline,pos.Z-size.Z/2,size.X*.97,0)
   elseif id:match("^SideCliff%-540_[159]$") then
    shoal(ocean,pos.X-size.X/2,waterline,pos.Z,128,math.pi/2)
   elseif id=="IslandCoreTitan" or id=="IslandCoreBoardwalk" then
    shoal(ocean,pos.X,waterline,pos.Z+size.Z/2,size.X*.94,math.pi)
   end
  end
  local r=spec.rotation or Vector3.zero;p.CFrame=CFrame.new(spec.position)*CFrame.Angles(0,math.rad(r.Y),0)*CFrame.Angles(math.rad(r.X),0,math.rad(r.Z))
  if spec.shape then p.Shape=Enum.PartType[spec.shape] end
  if spec.material then p.Material=Enum.Material[spec.material] end
  if spec.collidable then p:SetAttribute("GroundSurface",true) end
  local gardenIndex=withMap10Finish and id:match("^Flowers([0-2])$")
  if gardenIndex then plantGarden(p,tonumber(gardenIndex)) end
 end
 -- Offset a narrow line just inside confirmed green, so even at a cut
 -- corner the decoration neither floats over a notch nor paints a ramp.
 if Layout.MapId=="Map10" and Layout.GardenPvpEdges then
  local boundaries=Instance.new("Folder");boundaries.Name="GardenPvPBoundary";boundaries.Parent=parent
  local width=.65
  for i,e in ipairs(Layout.GardenPvpEdges) do
   local xLen,zLen=math.abs(e.x2-e.x1),math.abs(e.z2-e.z1)
   local position=V((e.x1+e.x2)/2+e.inX*.48,Layout.GardenPvpMinY+.09,(e.z1+e.z2)/2+e.inZ*.48)
   local size=V(xLen>0 and xLen-.9 or width,.05,zLen>0 and zLen-.9 or width)
   local stripe=part(boundaries,"GardenPvP" .. i,size,position,Color3.fromRGB(195,88,73),false)
   stripe.Transparency=.18;stripe.CastShadow=false
  end
 end
 local quests=Instance.new("Folder");quests.Name="QuestObjects";quests.Parent=parent
 for index,spec in ipairs(Layout.QuestMarkers) do
  local p=part(quests,spec.id,V(1,1.6,1),spec.position,Color3.fromRGB(226,181,83),false)
  if withMap10Finish and spec.action=="Garden" then
   p.Transparency=1;p.CastShadow=false
   placeGardenStatus(p)
  end
  local bottle=withMap10Finish and spec.action=="Litter"
  if bottle then dressBottle(p,index) end
  local pickup=withMap10Finish and spec.action=="Pickup"
  if pickup then marketCafe(parent,p) end
  if withMap10Finish and (spec.action=="RaceStart" or spec.action=="RaceFinish") then dressTimingFlag(p,spec.action=="RaceFinish") end
  local pr=prompt(p,spec.action,pickup and "Pick up" or spec.text,pickup and "Coffee" or spec.action=="Garden" and "Community garden" or bottle and "Beach cleanup" or nil)
  if pickup then pr.UIOffset=Vector2.new(0,104) end
 end
 for _,stop in ipairs(Layout.DeliveryStops) do
  local p=part(quests,stop.id,V(1,1.6,1),stop.position,Color3.fromRGB(226,181,83),false)
  if withMap10Finish then dressCafeDropoff(p) end
  p:SetAttribute("DeliveryStop",stop.id);prompt(p,"Dropoff","Deliver coffee",stop.name)
 end
 volleyCourt(parent,Layout.Volley)
 local g=Layout.Soccer.practiceGoal
 for _,spec in ipairs({{name="NickPracticeGoalLeft",size=V(.35,7,.35),position=V(g.X-8,3.5,g.Z-1)},{name="NickPracticeGoalRight",size=V(.35,7,.35),position=V(g.X+8,3.5,g.Z-1)},{name="NickPracticeGoalCrossbar",size=V(16,.35,.35),position=V(g.X,7,g.Z-1)}}) do
  part(parent,spec.name,spec.size,spec.position,Color3.fromRGB(235,235,220),false).CastShadow=false
 end
 local walk,activities={},{}
 for _,point in ipairs(Layout.Walk) do table.insert(walk,point);table.insert(activities,{position=point,kind="Stroll"}) end
 local function station(x,y,z,lx,lz,action)return {position=V(x,y+3,z),lookAt=V(lx or x,y+3,lz or z-5),action=action} end
 local gardenStations={}
 for _,marker in ipairs(Layout.QuestMarkers) do
  if marker.action=="Garden" then
   local approach,bed=marker.apronPosition,marker.bedPosition
   -- Keep Mar to one side of the prompt, facing across the near bed edge.
   table.insert(gardenStations,station(approach.X+5.5,approach.Y,approach.Z-1,bed.X,bed.Z,"Watering flowers"))
  end
 end
 local jobs={
  {role="Gardener",name="Mar Soler",quests={"garden","beach"},stations=gardenStations},
  {role="Vendor",name="Pau Vidal",quests={"delivery"},stations={station(-55,16,116,-55,150,"Arranging produce")}},
  {role="CafeWorker",name="Julia Ferrer",stations={station(-25,16,116,-32,150,"Preparing coffee")}},
  {role="Soccer",name="Nick Booty",quests={"nick"},stations={station(264,0,335.5,g.X,g.Z-1,"Practicing missed kicks")}},
  {role="Busker",name="Eric Sol",quests={"crowd"},stations={station(-350,32,-230,-300,-260,"Playing for the courtyard")}},
  {role="Commuter",name="Boardwalk runner",quests={"sprint"},stations={station(-220,0,405,-220,420,"Waiting by the promenade")}},
  {role="Fighter",name="Arena coach",quests={"dodge","arena"},stations={station(-225,0,140,-330,120,"Watching the arena")}},
 }
 return {walk=walk,activities=activities,spawn=CFrame.new(Layout.Spawn),jobs=jobs,
  seeds={{-345,-250,role="Local",y=32},{-355,-250,role="Local",y=32},{-365,-250,role="Local",y=32},{-60,110,role="Tourist",y=16}},traffic=false,compact=true}
end
return City
