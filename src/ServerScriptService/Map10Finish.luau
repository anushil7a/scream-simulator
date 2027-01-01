-- Server-owned finishing art. Only authored structural pieces take part in collision.
local Data=require(script.Parent.Map10FinishGeometry)
local BossCatalog=require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
local Finish={}
local grades={
 {"ArenaTier", "Concrete",Color3.fromRGB(213,203,181)},
 {"ArenaCover","Sandstone",Color3.fromRGB(166,153,130)},
 {"IslandCore","Sandstone",Color3.fromRGB(204,171,122)},
 {"CliffFacet","Sandstone",nil},{"SideCliff","Sandstone",nil},
 {"AcademyPlateau","Sandstone",Color3.fromRGB(200,174,132)},
 {"CentralGardenTerrace","Grass",Color3.fromRGB(115,152,85)},
 {"BeachVolleySand","Sand",Color3.fromRGB(208,174,126)},
 {"ShoreSand","Sandstone",nil},
 {"CoastalWalk","Concrete",Color3.fromRGB(212,207,189)},
 {"VolcanoPlateau","Basalt",Color3.fromRGB(65,58,63)},
 {"VolcanicRidge","Rock",Color3.fromRGB(59,52,58)},
 {"DockMain","WoodPlanks",Color3.fromRGB(156,109,69)},
 {"DockCross","WoodPlanks",Color3.fromRGB(156,109,69)},
 {"FootballLawn","Grass",Color3.fromRGB(87,146,77)},
 {"ShrineUnderFacet","Slate",nil},
}
local names={
 StadiumMarquee="COASTAL ARENA",
 NorthAcademyMarquee="ACADEMY PLAZA",
 NorthRookieDirection="←  ROOKIE TRAINING",
 NorthMusicMarquee="AMPHITHEATRE",
 CoastDockMarquee="TIMBER PIER",
 EastShrineMarquee="ECLIPSE SHRINE",
}
local approachSigns={WestGardenBeachSign="BEACH ACCESS →",WestGardenGardensSign="← GARDENS ACCESS"}
local encounterSignIds={StadiumMarquee="aurelia",NorthMusicMarquee="typhon"}
local encounters={}
for _,spec in ipairs(BossCatalog.Entries) do encounters[spec.id]=spec end
local trainingNames={
 NorthTrainingInlayRookie="ROOKIE",
 NorthTrainingInlayBrawler="BRAWLER",
 NorthTrainingInlayElite="ELITE",
}
local function starts(s,p) return string.sub(s,1,#p)==p end
local function signLine(gui,name,text,y,height,color)
 local line=Instance.new("TextLabel");line.Name=name
 line.Position=UDim2.fromScale(.065,y);line.Size=UDim2.fromScale(.87,height)
 line.Text=text;line.Font=Enum.Font.GothamBold;line.TextScaled=true
 line.TextColor3=color;line.BackgroundTransparency=1;line.Parent=gui
end
local function mark(part,title,face,encounter)
 local gui=Instance.new("SurfaceGui");gui.Name="LandmarkSign"
 gui.Face=face or Enum.NormalId.Front;gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.PixelsPerStud=30;gui.LightInfluence=0;gui.AlwaysOnTop=false
 signLine(gui,"LandmarkTitle",title,encounter and .04 or .1,encounter and .45 or .8,Color3.fromRGB(246,222,177))
 if encounter then
  local name=encounter.name:match("^[^,]+")
  local details=string.format("%s · LEVEL %d+",string.upper(name),encounter.level)
  signLine(gui,"EncounterDetail",details,.53,.45,Color3.fromRGB(table.unpack(encounter.color)))
 end
 gui.Parent=part
end
function Finish.PersistSkyline(world,root,summit)
 local skyline=Instance.new("Model");skyline.Name="OverworldSkyline"
 skyline.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 -- Persist each recognizable outline and leave its surrounding detail streamable.
 for _,p in ipairs(world:GetChildren()) do
  if p:IsA("BasePart") and (p.Name:match("^VolcanicRidge%d+$") or p.Name:match("^MusicTier4%d$")) then p.Parent=skyline end
 end
 for _,district in ipairs(root:GetChildren()) do
  for _,p in ipairs(district:GetChildren()) do
   local id=p.Name
   if starts(id,"StadiumEntry") or id=="StadiumMarquee" or starts(id,"NorthMusicMarquee") or id:match("^NorthMusicFacade%d$")
    or (starts(id,"EastPortal") and not starts(id,"EastPortalRune")) or id=="EastShrineMarquee"
    or id:match("^LandmarkBasalt[28]Long$") or id=="LandmarkBasalt11Long" then
    p.Parent=skyline
   end
  end
 end
 if summit then summit.Parent=skyline end
 skyline.Parent=world
end
function Finish.FountainArc(outlet,landing,origin,destination)
 local span=destination-origin
 local reach=Vector3.new(span.X,0,span.Z)
 local lateral=Vector3.new(reach.Z,0,-reach.X).Unit
 local tangent=reach+Vector3.yAxis*(2*span.Y)
 local start=Instance.new("Attachment");start.Name="Water outlet";start.Parent=outlet
 start.WorldCFrame=CFrame.fromMatrix(origin,reach.Unit,lateral)
 local stop=Instance.new("Attachment");stop.Name="Water landing";stop.Parent=landing
 stop.WorldCFrame=CFrame.fromMatrix(destination,tangent.Unit,lateral)
 local flow=Instance.new("Beam");flow.Name="Falling water"
 flow.Attachment0=start;flow.Attachment1=stop
 -- The two tangents describe a level spill followed by a gravity-shaped fall.
 flow.CurveSize0=reach.Magnitude/3;flow.CurveSize1=tangent.Magnitude/3
 flow.Segments=12;flow.FaceCamera=true;flow.Width0=.67;flow.Width1=.88
 flow.Texture="rbxasset://textures/particles/smoke_main.dds"
 flow.TextureMode=Enum.TextureMode.Wrap;flow.TextureLength=1.9;flow.TextureSpeed=2.3
 flow.Color=ColorSequence.new(Color3.fromRGB(223,245,241),Color3.fromRGB(171,226,222))
 flow.Transparency=NumberSequence.new(.06,.28);flow.LightInfluence=.45
 flow.Parent=outlet
end
function Finish.Build(world,staged)
 local pool=world:FindFirstChild("FountainWater")
 local bowl=world:FindFirstChild("FountainBowl")
 if pool and pool:IsA("Part") then
  pool.Material=Enum.Material.Glass;pool.Transparency=.2;pool.Reflectance=.12;pool.CastShadow=false
  if not staged and bowl and bowl:IsA("Part") then
   local top=bowl.Position+Vector3.yAxis*(bowl.Size.X/2)
   local surface=pool.Position+Vector3.yAxis*(pool.Size.X/2)
   for quarter=0,3 do
    local angle=math.rad(45+90*quarter)
    local radial=Vector3.new(math.cos(angle),0,math.sin(angle))
    Finish.FountainArc(bowl,pool,top+radial*(bowl.Size.Y/2-.04),surface+radial*13)
   end
  end
 end
 local structures={}
 for _,p in ipairs(world:GetChildren()) do
  if not p:IsA("BasePart") then continue end
  if approachSigns[p.Name] then mark(p,approachSigns[p.Name]) end
  local structure=p.Name:match("^(AcademyPavilion[0-3])") or (starts(p.Name,"DockShelter") and "DockShelter")
  if structure then
   local model=structures[structure]
   if not model then
    model=Instance.new("Model");model.Name=structure;model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    structures[structure]=model
   end
   p.Parent=model
  end
  for _,spec in ipairs(grades) do
   if starts(p.Name,spec[1]) then
    local material=Enum.Material[spec[2]]
    if p.Material~=material then
     -- Keep the old contact properties when changing a walkable or solid surface.
     if p.CanCollide and not p.CustomPhysicalProperties then
      p.CustomPhysicalProperties=p.CurrentPhysicalProperties
     end
     p.Material=material
    end
    if spec[3] then p.Color=spec[3] end
    break
   end
  end
 end
 local root=Instance.new("Folder");root.Name="Map10Finishing";root.Parent=world
 local groups={}
 for _,row in ipairs(Data) do
  local id,pos,size,color,rot,material,shape,solid=table.unpack(row)
  local key=id:match("^Stadium") or id:match("^North") or id:match("^East") or id:match("^Coast") or id:match("^Landmark")
  local district=groups[key]
  if not district then
   district=Instance.new("Folder");district.Name=key;district.Parent=root;groups[key]=district
  end
  local p=Instance.new(shape=="Wedge" and "WedgePart" or "Part");p.Name=id;p.Anchored=true
  p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=solid==true
  p.CastShadow=material~="Neon" and math.min(size.X,size.Y,size.Z)>=.6
  p.Size=size;p.Color=color;p.Material=Enum.Material[material]
  if shape~="Wedge" then p.Shape=Enum.PartType[shape] end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.CFrame=CFrame.new(pos)*CFrame.Angles(0,math.rad(rot.Y),0)*CFrame.Angles(math.rad(rot.X),0,math.rad(rot.Z))
  local pavilion=id:match("^North(Pavilion[0-3])")
  local structure=pavilion and "Academy"..pavilion or id=="CoastDeckSurfaceDockShelterPlatform" and "DockShelter"
  p.Parent=(structure and structures[structure]) or district
  if names[id] then mark(p,names[id],nil,encounters[encounterSignIds[id]])
  elseif trainingNames[id] then mark(p,trainingNames[id],Enum.NormalId.Top) end
  if material=="Neon" and (id:match("^CoastLanternGlass") or id:match("^CoastBeaconLens") or id=="NorthPylonCore" or id=="NorthTotemCrystal") then
   local glow=Instance.new("PointLight");glow.Name="WarmAccent";glow.Color=Color3.fromRGB(255,214,148)
   glow.Range=22;glow.Brightness=.75;glow.Shadows=false;glow.Parent=p
  end
 end
 -- Attach the finished columns, roofs and their trim as a single streaming unit.
 for _,model in pairs(structures) do model.Parent=world end
 if not staged then Finish.PersistSkyline(world,root) end
 return root
end
return Finish
