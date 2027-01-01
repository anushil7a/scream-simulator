-- The four anchors, posts and ridge are the only solid surfaces. All trim
-- fits inside the old collision footprint, including the double-sided signs.
local v,rgb=Vector3.new,Color3.fromRGB
local mat=Enum.Material
local cream=rgb(249,230,182)
local oak=rgb(140,80,46)
local toast=rgb(197,129,65)
local brass=rgb(227,165,72)
local stalls={
 {name="CITRUS BEAT",ink=rgb(109,40,34),canvas=rgb(238,91,43)},
 {name="CAFÉ TEMPO",ink=rgb(22,64,61),canvas=rgb(34,155,137)},
 {name="HONEY BUN",ink=rgb(105,32,59),canvas=rgb(218,76,106)},
 {name="FROST POP",ink=rgb(51,39,99),canvas=rgb(99,103,211)},
}

local function nameplate(panel,name,face)
 local gui=Instance.new("SurfaceGui")
 gui.Name="MarketLettering";gui.Face=face;gui.AlwaysOnTop=false;gui.Active=false
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.PixelsPerStud=36;gui.MaxDistance=105;gui.LightInfluence=.15
 local text=Instance.new("TextLabel")
 text.Size=UDim2.fromScale(.9,.76);text.Position=UDim2.fromScale(.05,.12)
 text.BackgroundTransparency=1;text.TextColor3=cream;text.TextScaled=true
 text.Font=Enum.Font.GothamBlack;text.Text=name;text.Parent=gui
 gui.Parent=panel
end

-- Different wares, all resting on the same two low serving trays.
local function stock(make,index,x,side)
 local top=3.08
 make("ServingTray",v(4.14,.14,2.96),v(x,top-.07,0),toast,mat.Wood)
 if index==1 then
  for j=-1,1 do
   for _,row in {-1,1} do
    local fruit=(j+side*row)%3
    local color=fruit==0 and rgb(229,64,50) or fruit==1 and rgb(255,162,26) or rgb(164,202,62)
    local p=v(x+j*1.18,top+.49,row*.61)
    make("OrchardFruit",v(1.06,.98,1.06),p,color,mat.SmoothPlastic,nil,"Sphere")
    if row==side then
     make("FruitLeaf",v(.53,.13,.28),p+v(.12,.54,0),rgb(52,153,69),mat.SmoothPlastic,CFrame.Angles(.18,.39,.32))
    end
   end
  end
 elseif index==2 then
  for j=-1,1 do
   local p=v(x+j*1.14,top,(j==0 and -.48 or .48)*side)
   make("EspressoCup",v(.89,1.12,.89),p+v(0,.56,0),cream,mat.SmoothPlastic,nil,"Cylinder")
   make("CupSleeve",v(.94,.51,.94),p+v(0,.53,0),stalls[index].canvas,mat.SmoothPlastic,nil,"Cylinder")
   make("CupLid",v(1,.14,1),p+v(0,1.19,0),rgb(75,43,33),mat.SmoothPlastic,nil,"Cylinder")
  end
 elseif index==3 then
  for j=-1,1 do
   local p=v(x+j*1.26,top+.36,0)
   make("Brioche",v(1.13,.72,2.36),p,rgb(246,163,63),mat.SmoothPlastic,nil,"Sphere")
   for _,k in {-1,1} do
    make("SugarGlaze",v(.68,.085,.17),p+v(0,.33,k*.39),cream,mat.SmoothPlastic,CFrame.Angles(0,.28,0))
   end
  end
 else
  for j=-1,1 do
   local p=v(x+j*1.18,top,side*j*.28)
   local color=j==0 and rgb(85,203,203) or j==1 and rgb(248,119,156) or rgb(249,168,65)
   make("PopStick",v(.21,.42,.18),p+v(0,.21,0),cream,mat.Wood)
   make("FrozenJuice",v(.84,1.12,.48),p+v(0,.98,0),color)
   make("PopCap",v(.84,.64,.48),p+v(0,1.54,0),color,mat.SmoothPlastic,nil,"Sphere")
  end
 end
end

local function dress(stage,index,theme)
 local world=stage.Parent
 local id=index-1
 local counter=world["StallCounter"..id]
 local roof=world["StallCanopy"..id]
 local origin=counter.CFrame*CFrame.new(0,-counter.Size.Y/2,0)
 local model=Instance.new("Model")
 model.Name=theme.name;model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local function make(name,size,offset,color,material,angle,mesh)
  local part=Instance.new("Part")
  part.Name=name;part.Anchored=true
  part.Size=size;part.Color=color;part.Material=material or mat.SmoothPlastic
  part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
  part.CastShadow=math.min(size.X,size.Y,size.Z)>.48 or name=="Canvas"
  part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
  part.CFrame=origin*CFrame.new(offset)*(angle or CFrame.identity)
  if mesh=="Cylinder" then
   -- The native cylinder runs along local X. Keep each cup, sleeve and
   -- lid coaxial, with their circular faces horizontal.
   part.Shape=Enum.PartType.Cylinder
   part.Size=v(size.Y,size.X,size.Z)
   part.CFrame*=CFrame.Angles(0,0,math.pi/2)
  elseif mesh then
   local shape=Instance.new("SpecialMesh")
   shape.MeshType=Enum.MeshType[mesh];shape.Parent=part
  end
  part.Parent=model
  return part
 end
 counter.Material=mat.WoodPlanks;counter.Color=oak
 roof.Material=mat.Wood;roof.Color=theme.ink
 make("Plinth",v(11.42,.32,4.75),v(0,.16,0),theme.ink,mat.Wood)
 make("BrassLip",v(11.58,.11,4.94),v(0,2.645,0),brass,mat.Metal)
 make("Worktop",v(11.78,.24,5.12),v(0,2.82,0),cream,mat.Marble)
 -- The sign reads from both the promenade and the Garden side.
 for _,side in {-1,1} do
  make("SignFrame",v(8.42,1.68,.11),v(0,1.49,2.35*side),brass,mat.Metal)
  local sign=make("Menu",v(8.14,1.43,.08),v(0,1.49,2.44*side),theme.ink,mat.Wood)
  nameplate(sign,theme.name,side<0 and Enum.NormalId.Front or Enum.NormalId.Back)
  local post=world["StallPost"..id..tostring(12*side)]
  post.Color=theme.ink;post.Material=mat.Wood
  local x=post.Position.X-counter.Position.X
  make("PostFoot",v(.82,.56,.82),v(x,.28,0),oak,mat.Wood)
  make("PostCollar",v(.72,.17,.72),v(x,3.29,0),brass,mat.Metal)
  make("Outrigger",v(.32,.27,7.82),v(x,7.48,0),theme.ink,mat.Wood)
  for _,z in {-1,1} do
   make("Brace",v(.26,.24,2.23),v(x,6.72,z*1.17),oak,mat.Wood,CFrame.Angles(-z*.68,0,0))
  end
  stock(make,index,side*2.76,side)
 end
 -- Each pair of pitches meets below the ridge cap. Hang the scallops
 -- from a continuous dark hem so the awning reads from the far road.
 local run,fall=4,1.16
 local slope=math.atan2(fall,run)
 local length=math.sqrt(run*run+fall*fall)
 local bay=roof.Size.X/7
 make("RidgeCap",v(roof.Size.X+.16,.21,.40),v(0,8.78,0),theme.ink,mat.Wood)
 for _,z in {-1,1} do
  make("Hem",v(roof.Size.X,.28,.18),v(0,7.36,z*run),theme.ink)
  for j=-3,3 do
   local color=j%2==0 and cream or theme.canvas
   make("Canvas",v(bay,.16,length),v(j*bay,8.68-fall*.5,z*run*.5),color,mat.SmoothPlastic,CFrame.Angles(z*slope,0,0))
   make("Scallop",v(bay-.015,1.04,.18),v(j*bay,7.0,z*(run+.10)),color,mat.SmoothPlastic,nil,"Sphere")
  end
 end
 model.Parent=stage
end

return function(stage)
 for index,theme in ipairs(stalls) do dress(stage,index,theme) end
end
