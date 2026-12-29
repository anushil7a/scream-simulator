-- Hand-drawn on a 48-unit grid. A medal is a static set of color planes,
-- not a live ViewportFrame or a cloned boss rig. No assets to load.
local Portrait={}
local rgb=Color3.fromRGB
local ink=rgb(8,16,34)
local gold,bronze,light=rgb(255,202,83),rgb(171,97,32),rgb(255,246,182)
local ice,cyan,blue=rgb(203,255,255),rgb(80,238,247),rgb(49,123,200)
local plum,purple=rgb(82,43,121),rgb(176,126,255)
local steel,dusk=rgb(140,168,194),rgb(58,75,105)
local faces={}

-- Each side of a reflected stroke is measured out from the centerline.
local function mirrored(p,name,dx,y,w,h,color,angle)
 p(name,24-dx,y,w,h,color,angle)
 p(name,24+dx,y,w,h,color,-(angle or 0))
end
local function eyes(p,color,dx)
 mirrored(p,"Socket",dx,24,9,6,ink,14)
 mirrored(p,"Eyes",dx,24,6,2.5,color,14)
end

function faces.metronome(p)
 local teal=rgb(17,127,141)
 mirrored(p,"WindingKey",5,7,10,10,gold,45)
 mirrored(p,"KeyHole",5,7,5,5,ink,45)
 p("Axle",24,12,5,9,bronze)
 mirrored(p,"Case",13,26,4,29,gold,13)
 mirrored(p,"Shoulder",17,32,9,9,teal,45)
 p("Dial",24,23,21,21,bronze,0,10)
 p("Visor",24,25,17,16,ink,0,7)
 p("EyeBar",24,22,17,3,cyan)
 for i=-2,2 do p("Grille",24+i*3,29,1.6,9-math.abs(i)*2,ice) end
 p("Pendulum",23,37,2,12,teal,25)
 p("Weight",21,39,5,5,gold,45)
end

function faces.aurelia(p)
 mirrored(p,"Temple",14,28,7,17,bronze,11)
 mirrored(p,"Pauldrons",13,37,11,8,gold,16)
 mirrored(p,"Plume",7,11,4,12,blue,-32)
 p("Quill",24,8,5,13,cyan,9)
 p("Helm",24,22,26,20,gold,0,9)
 p("Jaw",24,29,14,14,rgb(196,123,84),45)
 p("Face",24,25,18,15,rgb(255,195,144))
 mirrored(p,"Lashes",5,25,7,3,ink,16)
 mirrored(p,"Brow",6,20,14,4,bronze,19)
 p("Crest",24,17,7,7,blue,45)
 p("Center",24,17,3,3,ice,45)
 p("Mouth",24,31,6,1.6,bronze)
 p("Gorget",24,39,7,7,blue,45)
end

function faces.golem(p)
 for _,x in {7,41} do
  p("Tower",x,21,9,23,dusk)
  for _,y in {16,26} do
   p("Cabinet",x,y,8,8,ink,0,4)
   p("Cone",x,y,4,4,gold,0,2)
  end
 end
 p("Skull",24,24,24,26,steel,0,5)
 p("Plate",24,15,17,10,rgb(193,209,219))
 p("Crack",24,15,2,11,dusk,24)
 mirrored(p,"Cheek",10,29,6,11,dusk,-23)
 mirrored(p,"Brow",6,20,12,5,dusk,15)
 mirrored(p,"Socket",6,24,9,7,ink)
 mirrored(p,"Eyes",6,24,4,4,gold)
 p("Jaw",24,33,15,8,ink)
 for i=-2,2 do p("Vent",24+i*3,34,1.5,7,steel) end
 p("Woofer",24,41,15,4,gold)
end

function faces.typhon(p)
 local wine=rgb(172,37,81)
 p("Plume",24,10,8,14,wine,-10)
 mirrored(p,"Fin",7,12,5,13,wine,-46)
 mirrored(p,"Drum",15,33,14,14,gold,0)
 mirrored(p,"Skin",15,33,11,11,plum,0)
 mirrored(p,"Stud",15,33,4,4,light,45)
 p("Helmet",24,24,23,22,dusk)
 p("Jaw",24,30,14,14,ink,45)
 p("Face",24,25,19,18,ink)
 mirrored(p,"Brow",6,20,12,4,gold,22)
 mirrored(p,"Eyes",5,24,6,2.5,rgb(255,111,31))
 mirrored(p,"Guard",5,31,7,9,bronze)
 p("Nose",24,28,3,11,gold)
 p("Chest",24,39,6,6,purple,45)
end

function faces.ignis(p)
 local fire=rgb(242,84,30)
 for _,side in {-1,1} do
  p("Organ",24+side*16,26,4,17,fire,side*10)
  p("Pipe",24+side*12,25,3,19,gold,side*10)
  p("Flame",24+side*17,15,6,7,cyan,45)
  p("Mantle",24+side*12,36,15,6,dusk,-side*20)
 end
 p("Fire",24,9,10,11,blue,45)
 p("Heart",24,8,6,12,ice,22)
 p("Skull",24,23,19,19,fire,45)
 p("Mask",24,26,14,14,ink,45)
 mirrored(p,"Crest",8,18,13,4,gold,30)
 eyes(p,cyan,4)
 mirrored(p,"Cheek",7,30,3,10,fire,-30)
 p("Spark",24,39,7,7,cyan,45)
end

function faces.leviathan(p)
 local sea=rgb(29,85,132)
 mirrored(p,"Horn",16,34,10,10,gold,45)
 mirrored(p,"Bell",16,34,6,6,bronze,45)
 p("Feather",36,11,5,18,ice,46)
 p("Breast",24,31,16,16,steel,45)
 p("Plumage",24,26,23,19,ice,0,5)
 p("Beard",24,34,11,11,ice,45)
 p("Tricorn",24,13,15,15,sea,45)
 mirrored(p,"Hat",10,15,18,9,sea,-17)
 mirrored(p,"Piping",10,12,21,2,gold,-17)
 p("Band",24,19,30,3,bronze)
 p("Hatpin",24,15,6,6,light,45)
 mirrored(p,"Eyes",6,25,6,4,ink,8)
 mirrored(p,"Brow",6,22,9,3,steel,18)
 p("Bill",24,30,9,9,bronze,45)
 p("Beak",24,29,8,8,gold,45)
end

function faces.conductor(p)
 mirrored(p,"Horns",10,11,4,15,gold,-20)
 mirrored(p,"Bells",17,23,7,10,purple,-8)
 mirrored(p,"Lip",16,28,10,2,gold,-8)
 mirrored(p,"Collar",10,34,7,18,plum,-46)
 mirrored(p,"Filigree",9,35,2,21,gold,-46)
 p("Mask",24,23,18,20,blue,0,5)
 p("Jaw",24,29,11,11,plum,45)
 p("Shade",28,23,8,18,dusk)
 mirrored(p,"Socket",4,22,8,5,ink,14)
 mirrored(p,"Eyes",4,22,6,2,gold,14)
 p("Diadem",24,13,7,7,purple,45)
 p("Star",24,13,4,4,ice,45)
 p("Mouth",24,29,7,2,ink)
 p("Jewel",24,39,6,6,cyan,45)
end

-- Silhouettes: clock case, sun, iron block, drum, ember, compass, eclipse.
local bezels={
 metronome={cyan,39,43,0,9},aurelia={gold,33,33,45,6},
 golem={steel,42,41,0,3},typhon={rgb(246,88,142),44,44,0,22},
 ignis={rgb(255,133,59),33,33,45,2},leviathan={ice,43,43,0,12},
 conductor={purple,41,45,0,20},
}
function Portrait.Draw(parent,id,earned,weekly,size,layer)
 local bezel=bezels[id]
 if not bezel then return end
 local root=Instance.new("Frame")
 root.Name="Portrait_"..id
 root.Size=UDim2.fromOffset(size,size);root.BackgroundTransparency=1
 root.ZIndex=layer or 1;root.Active=false;root.Selectable=false
 local function plane(name,x,y,w,h,color,angle,radius)
  local f=Instance.new("Frame")
  f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
  f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(x/48,y/48)
  f.Size=UDim2.fromScale(w/48,h/48);f.Rotation=angle or 0
  f.Active=false;f.Selectable=false;f.ZIndex=root.ZIndex
  if radius then
   local curve=Instance.new("UICorner")
   curve.CornerRadius=UDim.new(radius/math.min(w,h),0);curve.Parent=f
  end
  f.Parent=root
  return f
 end
 local hue,w,h,angle,round=table.unpack(bezel)
 local border=plane("Bezel",24,24,w,h,weekly and gold or earned and light or hue,angle,round)
 local sheen=Instance.new("UIGradient");sheen.Rotation=68
 sheen.Color=ColorSequence.new(rgb(255,255,255),rgb(138,151,204));sheen.Parent=border
 plane("Enamel",24,24,w-4,h-4,ink,angle,round)
 faces[id](plane)
 if earned then
  plane("Seal",37,39,13,12,weekly and gold or cyan,0,6)
  plane("Tick",34,39,5,2,ink,47)
  plane("Tick",39,38,8,2,ink,-47)
 end
 root.Parent=parent
 return root
end

-- Driven by the visible notice's clock. Three short glints, no loop,
-- no render connection, no motion when either accessibility switch is on.
function Portrait.Receipt(parent,id,now,still)
 local art=Portrait.Draw(parent,id,true,true,40,33)
 if not art then return end
 art.Position=UDim2.new(0,3,.5,-20)
 local sparks={}
 if not still then
  for _,point in {{.12,.65},{.52,.16},{.89,.37}} do
   local star=Instance.new("Frame")
   star.Name="Glint";star.AnchorPoint=Vector2.new(.5,.5)
   star.BackgroundTransparency=1;star.Position=UDim2.fromScale(point[1],point[2])
   star.ZIndex=34;star.Parent=art
   for i=1,2 do
    local line=Instance.new("Frame");line.BorderSizePixel=0;line.BackgroundColor3=light
    line.AnchorPoint=Vector2.new(.5,.5);line.Position=UDim2.fromScale(.5,.5)
    line.Size=i==1 and UDim2.fromScale(.2,1) or UDim2.fromScale(.8,.2)
    line.ZIndex=34;line.Parent=star
   end
   table.insert(sparks,star)
  end
 end
 local function step(at,reduce)
  for index,star in ipairs(sparks) do
   local t=(at-now-(index-1)*.13)/.39
   star.Visible=not reduce and t>0 and t<1
   if star.Visible then
    local size=13*math.sin(math.pi*t)
    star.Size=UDim2.fromOffset(size,size);star.Rotation=32*t
   end
  end
  if reduce or at-now>=.65 then
   for _,star in ipairs(sparks) do star:Destroy() end
   table.clear(sparks)
   return false
  end
  return #sparks>0
 end
 return art,step
end
return Portrait
