-- The Academy plateau is at y=32. Its fountain, spawn spine and training
-- strip are north of these southern lots. Entrances face the spawn spine.
local Players = game:GetService("Players")
local v = Vector3.new
local rgb = Color3.fromRGB
local mat = Enum.Material
local ivory = rgb(223, 220, 197)
local ink = rgb(34, 57, 70)
local copper = rgb(177, 119, 64)
local glass = rgb(65, 105, 123)
local cedar = rgb(142, 97, 63)
local mint = rgb(114, 220, 201)

local function lot(root, name, x, z)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.Parent = root
	local function piece(name_, size, pos, color, material, solid, tilt, class)
		local part = Instance.new(class or "Part")
		part.Name = name_
		part.Anchored = true
		part.Size = size
		part.CFrame = CFrame.new(v(x,32,z) + pos) * (tilt or CFrame.identity)
		part.Color = color
		part.Material = material
		part.CanCollide = solid == true
		part.CanQuery = part.CanCollide
		part.CanTouch = class == "Seat"
		part.CastShadow = material ~= mat.Neon
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end
	return model, piece
end

local function inscription(part, words, face)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face or Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 30
	surface.MaxDistance = 115
	surface.LightInfluence = 0.24
	surface.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(.94,.87)
	text.Position = UDim2.fromScale(.03,.065)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = rgb(228,241,230)
	text.TextScaled = true
	text.Text = words
	text.Parent = surface
	return text
end

local function atelierFixtures(part)
	local gold = rgb(255,221,74)
	local brass = rgb(199,151,85)
	local instrument = rgb(83,101,98)
	local function optic(name, x, width, diameter, color, material)
		local disc = part(name,v(width,diameter,diameter),v(x,5.23,5.2),color,material)
		disc.Shape = Enum.PartType.Cylinder
	end
	-- A sample emitter, two alignment plates and a receiver share one bench rail.
	part("Calibration rail base",v(6.9,.34,1.7),v(-4.26,4.35,5.2),cedar,mat.Wood)
	part("Optical rail",v(6.46,.15,.97),v(-4.27,4.59,5.2),brass,mat.Metal)
	optic("Beam sample emitter",-6.83,1.22,1.16,instrument,mat.Metal)
	optic("Emitter bezel",-6.18,.23,.85,brass,mat.Metal)
	for index,x in ipairs({-4.92,-3.1}) do
		part("Alignment plate foot",v(.32,.38,1.08),v(x,4.83,5.2),brass,mat.Metal)
		optic("Alignment plate",x,.24,index==1 and 1.34 or 1.05,brass,mat.Metal)
		optic("Alignment optic",x,.29,index==1 and .91 or .68,rgb(148,171,159),mat.SmoothPlastic)
	end
	optic("Calibration receiver",-1.49,.47,1.25,instrument,mat.Metal)
	part("Gold reference beam",v(4.48,.25,.25),v(-3.84,5.23,5.2),gold,mat.Neon).CastShadow=false

	-- A workshop reference panel shows a measured pulse in metal and enamel.
	part("Waveform reference plate",v(6.5,2.42,.25),v(3.52,6.31,8.1),ink,mat.Metal)
	part("Reference plate rail",v(6.16,.1,.08),v(3.52,7.32,7.944),brass,mat.Metal)
	part("Pulse datum",v(5.38,.085,.08),v(3.52,5.62,7.944),brass,mat.SmoothPlastic)
	for index,height in ipairs({.34,.66,1.38,1.04,.62,.35}) do
		part("Pulse sample",v(.38,height,.075),v(3.52+(index-3.5)*.72,5.71+height/2,7.946),ivory,mat.SmoothPlastic)
	end
	part("Optics service tray",v(3.25,.13,1.8),v(5.65,4.26,4.6),brass,mat.Metal)
	for index,diameter in ipairs({.92,1.22}) do
		local housing = part("Spare brass coupler",v(.27,diameter,diameter),v(4.48+index*.76,4.45,4.6),brass,mat.Metal,
			false,CFrame.Angles(0,0,math.pi/2))
		housing.Shape = Enum.PartType.Cylinder
	end
end

local spectrum = {rgb(226,171,91),rgb(214,117,127),rgb(159,120,197),rgb(111,147,209),
	rgb(98,179,182),rgb(135,183,140)}

local function colourFixtures(part)
	local backing = rgb(46,45,65)
	part("Spectrum sample frame",v(13.5,4.25,.42),v(0,6.36,7.99),backing,mat.Metal)
	part("Spectrum sample sill",v(13.5,.28,.48),v(0,4.47,7.9),ivory,mat.Limestone)
	for i,color in ipairs(spectrum) do
		local x=(i-3.5)*1.92
		part("Spectrum enamel sample",v(1.57,2.75,.24),v(x,6.38,7.84),color,mat.SmoothPlastic,
			false,CFrame.Angles(0,0,math.rad(-8)))
	end
end

local storefronts = {
	BeamAtelier = {
		service="BEAMS & UNLOCKS",action="Browse beams",
		front=rgb(34,55,60),sign=rgb(27,41,49),signText=rgb(255,237,196),
		window=rgb(46,84,100),frame=rgb(171,122,75),stone=rgb(202,189,160),
	},
	ColourHouse = {
		service="GEAR & BEAM COLOR",action="Browse gear & color",
		front=rgb(68,54,76),sign=rgb(57,43,65),signText=rgb(250,225,204),
		window=rgb(87,75,113),frame=rgb(167,131,162),stone=rgb(218,197,183),
	},
}

local function storefront(part, name, title, theme)
	local fascia = part("SignRail",v(24,2.18,.40),v(0,14.80,-4.28),theme.sign,mat.Metal)
	inscription(fascia,title).TextColor3=theme.signText
	local service = part("Service valance",v(17.0,1.17,.35),v(0,12.81,-4.26),theme.front,mat.Metal)
	inscription(service,theme.service).TextColor3=theme.signText
	part("Gilded canopy edge",v(30.5,.22,.34),v(0,10.39,-9.26),theme.frame,mat.Metal)
	for _,side in {-1,1} do
		local x=side*11.9
		part("Recessed portal cheek",v(1.55,7.4,.52),v(x,4.84,-8.14),theme.front,mat.Metal)
		part("Portal jamb fillet",v(.20,7.45,.17),v(x-side*.62,4.84,-8.45),theme.frame,mat.Metal)
		part("Portal plinth trim",v(1.8,.33,1.1),v(x,1.16,-8.16),theme.stone,mat.Limestone)
	end
	if name=="BeamAtelier" then
		-- The pulse emblem sits on the right jamb below the title sightline.
		part("Atelier pulse mount",v(1.45,1.38,.24),v(11.96,6.78,-8.45),theme.sign,mat.Metal)
		for i,height in ipairs({.30,.63,.92,.63,.30}) do
			part("Atelier pulse crest",v(.12,height,.09),v(11.96+(i-3)*.22,6.31+height/2,-8.61),theme.frame,mat.Metal)
		end
	else
		-- Folded enamel awning wings deepen the edges and leave the central threshold open.
		for _,side in {-1,1} do
			part("Folded enamel awning wing",v(7.7,.85,4.1),v(side*10.6,9.64,-10.22),
				side<0 and rgb(149,103,146) or rgb(97,125,160),mat.SmoothPlastic,false,nil,"WedgePart")
			part("Awning fold end cap",v(7.62,.17,.18),v(side*10.6,9.26,-12.25),theme.frame,mat.Metal)
		end
	end
end

local function exchangeFixtures(part)
	-- A physical job board behind the existing counter, clear of the prompt.
	part("Dispatch frame",v(15.6,4.1,.4),v(0,6.32,8.05),copper,mat.Metal)
	part("Notice felt",v(15.12,3.68,.14),v(0,6.32,7.8),ink,mat.Fabric)
	for i,angle in {-6,4,-2,6,-4} do
		local x=(i-3)*2.83
		local sheet=part("Dispatch sheet",v(2.18,2.68,.08),v(x,6.33,7.7),ivory,mat.SmoothPlastic,false,CFrame.Angles(0,0,math.rad(angle)))
		local function printLine(y,width,height,color)
			local line=part("Dispatch ink",v(width,height,.05),v(0,0,0),color,mat.SmoothPlastic)
			line.CFrame=sheet.CFrame*CFrame.new(0,y,-.05)
		end
		printLine(.63,1.55,.82,({glass,copper,cedar,glass,copper})[i])
		printLine(-.35,1.57,.13,ink)
		printLine(-.76,1.12,.13,ink)
	end
	for _,side in {-1,1} do
		part("Counter stile",v(.45,3.22,.22),v(side*7.45,2.2,3.08),ink,mat.Metal)
		part("Sign binding",v(.42,2.25,.6),v(side*10.38,9.3,-9.4),copper,mat.Metal)
	end
end

-- The south promenade sees the backs of the counters. Carry each shop's
-- palette around the corner without suggesting a second entrance.
local function soundWall(part, name, theme, accent)
	local trim = theme and theme.frame or copper
	local frame = theme and theme.front or ink
	part("Gallery transom",v(28.1,.9,11.6),v(0,9.05,3.45),frame,mat.Metal)
	part("Gallery fascia",v(30.5,.26,.2),v(0,10.32,9.86),trim,mat.Metal)
	part("Record sleeve",v(25,6,.24),v(0,4.65,9.32),frame,mat.Metal)
	part("Display sill",v(26,.46,.76),v(0,1.42,9.58),trim,mat.Metal)
	if name=="ColourHouse" then
		for i,color in spectrum do
			local x=(i-3.5)*3.58
			part("Spectrum relief",v(2.85,5.1-math.abs(x)*.27,.16),v(x,4.65,9.52),color,
				mat.SmoothPlastic,false,CFrame.Angles(0,0,math.rad(-16)))
		end
	elseif name=="QuestExchange" then
		for i,size in {4.15,3.25,1.6} do
			part("Dispatch seal",v(size,size,.12),v(0,4.65,9.38+i*.12),i==2 and frame or ivory,
				mat.Metal,false,CFrame.Angles(0,0,math.pi/4))
		end
		for _,side in {-1,1} do
			for i=1,3 do
				local width=9-i*1.55
				part("Dispatch wing",v(width,.62,.15),v(side*(3.5+width/2),6.75-i,9.515),
					i==1 and ivory or trim,mat.Metal,false,CFrame.Angles(0,0,side*.16))
			end
		end
	else
		local face=CFrame.Angles(0,math.pi/2,0)
		local colors={trim,rgb(25,34,45),accent,ivory}
		for i,diameter in {6,5.4,2.7,1.1} do
			part("Vinyl relief",v(.12,diameter,diameter),v(0,4.65,9.38+i*.12),colors[i],mat.SmoothPlastic,false,face).Shape=Enum.PartType.Cylinder
		end
		for _,side in {-1,1} do
			for i,h in {4.4,1.8,1,3.4,2.2,.8} do
				part("Equalizer inlay",v(.83,h,.12),v(side*(3.1+i*1.4),4.65,9.5),i%3==0 and ivory or trim,mat.SmoothPlastic)
			end
		end
	end
	for _,side in {-1,1} do
		part("Side reveal",v(.16,5.8,8.8),v(side*14.08,4.6,3.25),frame,mat.Metal)
		for i=-2,2 do
			part("Side louver",v(.42,5.8,.66),v(side*14.3,4.6,3.25+i*1.57),i==0 and accent or trim,
				mat.Metal,false,CFrame.Angles(0,side*.48,0))
		end
	end
end

-- A single anchored attendant behind each desk; wardrobe and silhouette identify the service.
local attendants={
	BeamAtelier={role="Beam technician",coat=rgb(42,75,81),trim=rgb(210,161,84),skin=rgb(192,132,91),hair=rgb(53,40,35)},
	ColourHouse={role="Color stylist",coat=rgb(93,68,116),trim=rgb(222,171,190),skin=rgb(120,77,56),hair=rgb(36,29,46)},
	QuestExchange={role="Quest dispatcher",coat=rgb(78,90,73),trim=rgb(198,161,106),skin=rgb(226,174,127),hair=rgb(113,70,44)},
}
local function attendant(shop,name,x,z)
	local style=attendants[name]
	local model,part=lot(shop,"Attendant",x,z+7.08)
	model:SetAttribute("Role",style.role)
	local trousers=rgb(39,46,52)
	local boots=rgb(47,37,34)
	local function detail(label,sx,sy,sz,px,py,pz,color,material)
		return part(label,v(sx,sy,sz),v(px,py+1,pz),color,material or mat.SmoothPlastic)
	end
	-- Feet sit on a one-stud riser behind the counter. Keep the head and prompt at their original height.
	for _,side in {-1,1} do
		detail("Boot",.66,.35,1.02,side*.42,.775,-.12,boots)
		detail("Trouser leg",.60,1.65,.7,side*.42,1.775,.02,trousers)
		detail("Sleeve",.57,1.42,.72,side*1.12,3.63,0,style.coat)
		detail("Cuff",.58,.18,.74,side*1.12,2.95,0,style.trim,mat.Fabric)
		detail("Hand",.50,.47,.56,side*1.12,2.62,-.025,style.skin)
	end
	local body=detail("Torso",1.66,1.90,.91,0,3.55,0,style.coat,mat.Fabric)
	detail("Waist belt",1.68,.2,.95,0,2.70,0,trousers)
	detail("Belt clasp",.30,.23,.10,0,2.70,-.49,style.trim,mat.Metal)
	detail("Shirt front",.70,1.35,.075,0,3.74,-.48,ivory,mat.Fabric)
	for _,side in {-1,1} do
		local lapel=detail("Coat lapel",.24,.98,.08,side*.38,3.94,-.51,style.trim,mat.Fabric)
		lapel.CFrame*=CFrame.Angles(0,0,side*math.rad(19))
	end
	detail("Service badge",.33,.33,.09,.54,4.06,-.51,style.trim,mat.Metal)
	detail("Neck",.58,.33,.58,0,4.52,0,style.skin)
	local head=detail("Head",1.27,1.25,1.08,0,5.18,0,style.skin)
	local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Head;mesh.Parent=head
	local key=Instance.new("Attachment");key.Name="CounterLight";key.Position=v(0,1,-3);key.Parent=head
	local lamp=Instance.new("PointLight");lamp.Color=rgb(255,226,192);lamp.Range=8;lamp.Brightness=1.5;lamp.Shadows=false;lamp.Parent=key
	detail("Hair cap",1.30,.31,1.10,0,5.85,-.04,style.hair)
	detail("Hair back",1.25,.70,.16,0,5.43,.46,style.hair)
	for _,side in {-1,1} do
		detail("Ear",.20,.32,.28,side*.66,5.13,0,style.skin)
		detail("Eye",.13,.09,.055,side*.24,5.28,-.56,ink)
		detail("Brow",.22,.065,.06,side*.24,5.43,-.55,style.hair)
	end
	detail("Nose",.15,.17,.11,0,5.13,-.565,style.skin)
	detail("Mouth",.28,.055,.055,0,4.97,-.55,rgb(126,65,55))
	if name=="BeamAtelier" then
		-- Brass protective goggles and an illuminated earpiece signal workshop staff.
		for _,side in {-1,1} do
			detail("Goggle frame",.42,.30,.12,side*.31,5.31,-.60,style.trim,mat.Metal)
			detail("Goggle lens",.32,.21,.07,side*.31,5.31,-.68,glass,mat.Glass)
			detail("Ear defenders",.22,.65,.54,side*.73,5.23,.03,ink,mat.Metal)
			detail("Brass cap",.08,.40,.40,side*.87,5.23,.03,style.trim,mat.Metal).Shape=Enum.PartType.Cylinder
			detail("Headset yoke",.11,.79,.25,side*.71,5.72,.03,ink,mat.Metal)
		end
		detail("Headset band",1.53,.14,.25,0,6.07,.03,ink,mat.Metal)
		detail("Goggle bridge",.21,.09,.11,0,5.31,-.61,style.trim,mat.Metal)
		detail("Status diode",.10,.10,.10,.74,5.31,-.26,mint,mat.Neon)
	elseif name=="ColourHouse" then
		-- Enamel swatches form the stylist's distinctive lapel accessory.
		for i,color in ipairs(spectrum) do
			detail("Color swatch",.15,.30,.10,-.58+(i-1)*.22,3.15,-.52,color)
		end
		detail("Hair bun",.65,.64,.45,.18,5.83,.4,style.hair).Shape=Enum.PartType.Ball
		detail("Swept fringe",.95,.24,.2,-.22,5.78,-.54,style.hair).CFrame*=CFrame.Angles(0,0,.22)
		for i=-1,1 do
			local petal=detail("Enamel comb",.14,.36,.10,.45+i*.15,5.94,-.63,spectrum[4+i],mat.Metal)
			petal.CFrame*=CFrame.Angles(0,0,-i*.41)
		end
		detail("Comb clasp",.43,.1,.11,.45,5.79,-.65,style.trim,mat.Metal)
	else
		detail("Courier cap",1.38,.29,1.15,0,6.09,-.04,style.coat,mat.Fabric)
		detail("Dispatch visor",1.42,.10,.41,0,5.92,-.74,ink,mat.Fabric)
		detail("Courier pin",.2,.2,.055,0,6.09,-.63,style.trim,mat.Metal).CFrame*=CFrame.Angles(0,0,math.pi/4)
		detail("Dispatch satchel strap",.15,1.58,.11,-.23,3.51,-.53,cedar,mat.Fabric).CFrame*=CFrame.Angles(0,0,math.rad(-24))
		detail("Dispatch satchel",.75,.72,.26,.58,3.26,-.50,cedar,mat.Wood)
		detail("Satchel seal",.25,.22,.08,.58,3.34,-.66,style.trim,mat.Metal)
	end
	model.PrimaryPart=body
	return head
end
local function arcade(root, name, title, tab, x, z, floors, accent)
	local shop, part = lot(root, name, x, z)
	local theme=storefronts[name]
	-- Each storefront opens directly onto its own paved walk from the spawn spine.
	local thresholdZ = z-12
	local avenueEdgeZ = -247
	local walkDepth = thresholdZ-avenueEdgeZ
	local walkZ = (thresholdZ+avenueEdgeZ)/2-z
	part("ArcadeWalk",v(8,.08,walkDepth),v(0,.04,walkZ),rgb(187,170,134),mat.Limestone)
	for _,side in {-1,1} do
		part("WalkBorder",v(.38,.08,walkDepth),v(side*4.19,.04,walkZ),ivory,mat.Limestone)
	end
	-- Open six-stud shopfront. A recessed ground-floor counter sits behind the colonnade.
	part("Floor", v(30,.6,20), v(0,.3,0), ivory, mat.Concrete, true)
	part("BackWall", v(28,8,1), v(0,4.6,8.7), ivory, mat.Concrete, true)
	for _, side in {-1,1} do
		part("StairCheek",v(2,1,5),v(side*13,.5,-10),ink,mat.Slate,true)
		part("ArcadePier",v(1.25,9,1.25),v(side*12.6,5.1,-7.8),ink,mat.Metal,true)
		part("WingWall",v(1,8,11),v(side*13.5,4.6,3.2),ivory,mat.Concrete,true)
	end
	part("Threshold",v(24,.3,2),v(0,.15,-11),ivory,mat.Limestone,true)
	part("Counter", v(16,3.2,3),v(0,2.2,4.6),cedar,mat.WoodPlanks,true)
	part("CounterTop",v(17,.4,3.7),v(0,4,4.6),ink,mat.Slate,true)
	part("Riser",v(3.5,1,1.7),v(0,1.1,7.3),cedar,mat.WoodPlanks,true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name.."Terminal"
	prompt.ObjectText = title
	prompt.ActionText = theme and theme.action or "Browse quests"
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("NexusTab", tab)
	prompt.Parent = attendant(shop,name,x,z)
	if name == "BeamAtelier" then atelierFixtures(part) end
	if name == "QuestExchange" then exchangeFixtures(part) end
	if name == "ColourHouse" then colourFixtures(part) end
	part("Canopy",v(31,1,19),v(0,10,.3),theme and theme.front or ink,mat.Metal,true)
	soundWall(part,name,theme,accent)
	if theme then
		storefront(part,name,title,theme)
	else
		local fascia = part("SignRail",v(21,2.2,.5),v(0,9.3,-9.4),ink,mat.Metal)
		inscription(fascia,title)
	end
	for floor = 1,floors do
		local y = 10.5 + (floor-1)*6
		local setback = floor == floors and 2 or 0
		local width = 26-setback*2
		part("WindowReveal",v(width,5.5,12-setback),v(0,y+2.75,2+setback/2),theme and theme.window or glass,mat.SmoothPlastic,true)
		for _, side in {-1,1} do
			part("OuterJamb",v(1.2,5.5,12.4-setback),v(side*(width/2+.6),y+2.75,2+setback/2),theme and theme.stone or ivory,mat.Concrete)
		end
		for _,side in {-1,1} do
			for i=1,2 do
				part("Rear mullion",v(.48,5.5,.45),v(side*(i-.5)*width/5,y+2.75,8.22),ink,mat.Metal)
			end
			part("Return pane",v(.16,4.4,9-setback),v(side*(width/2+1.28),y+2.75,2+setback/2),
				theme and theme.window or glass,mat.SmoothPlastic)
		end
		-- Stagger the lit studios behind the bronze rail.
		local bay=((floor+floors)%5)-2
		part("Lit studio",v(width/5-.5,3.75,.12),v(bay*width/5,y+3.3,8.06),rgb(246,195,127),mat.SmoothPlastic)
		part("Gallery rail",v(width,.42,.5),v(0,y+1.2,8.69),accent,mat.Metal)
		part("Center mullion",v(.55,5.5,.32),v(0,y+2.75,-4+setback-.16),ink,mat.Metal)
		-- Leave the shop names and service line on a quiet dark reveal.
		-- The unlettered floors have two inset work lights under each ledge.
		if floor>1 or not theme then
			local front=-4+setback
			for _,side in {-1,1} do
				local warm=side==(floor%2==0 and -1 or 1)
				part("Studio light",v(width*.18,3.85,.12),v(side*width*.37,y+2.9,front-.06),
					warm and rgb(231,171,103) or rgb(105,160,164),mat.SmoothPlastic).CastShadow=false
				part("Studio pier",v(.55,5.5,.52),v(side*width*.25,y+2.75,front-.26),
					theme and theme.frame or copper,mat.Metal)
			end
			part("Studio cornice",v(width+2.5,.26,.28),v(0,y+5.75,front-2.24),
				theme and theme.frame or copper,mat.Metal)
		end
		part("Balcony",v(width+2.5,.5,15-setback),v(0,y+5.75,1.4+setback/2),
			theme and theme.stone or ivory,mat.Concrete,true)
	end
	local roofY=10.5+floors*6
	part("Crown",v(14,2.5,9),v(1,roofY+1.25,2.5),ink,mat.Metal,true)
	-- Each shop has a distinct silhouette from the plaza and the upper walk.
	-- The original rooftop cabinet supports a rack, a fan, or a dispatch seal.
	if name=="QuestExchange" then
		part("Seal socket",v(3.4,.72,2.6),v(1,roofY+2.86,-.35),copper,mat.Metal)
		for i,size in {6.3,4.9,2.7} do
			part("Roof seal",v(size,size,.8),v(1,roofY+7.28,-.8*i+1),
				i==1 and accent or i==2 and ink or copper,mat.Metal,false,CFrame.Angles(0,0,math.pi/4))
		end
	elseif name=="ColourHouse" then
		for i,color in spectrum do
			local angle=(i-3.5)*.29
			local rotation=CFrame.Angles(0,0,angle)
			local foot=v(1+(3.5-i)*1.42,roofY+2.35,2.5)
			part("Enamel fan",v(1,6.5,2.5),foot+rotation*v(0,3,0),color,mat.Metal,false,rotation)
		end
	else
		for i,h in {2.8,4.7,6.4,4.7,2.8} do
			part("AcousticFin",v(1.52,h,5.5),v(-5+2*i,roofY+2.5+h/2,2.5),accent,mat.Metal)
			part("Fin cap",v(1.52,.44,5.5),v(-5+2*i,roofY+2.72+h,2.5),ivory,mat.Limestone)
		end
	end
	if not theme then part("EaveLight",v(15,.18,.25),v(0,8.14,-9.35),mint,mat.Neon) end
end

-- The west, centre and east dojos share one joinery kit. Read rank by
-- the shape against the sky, even when the glazed tile colours disappear.
local schools={
	{tile=rgb(32,111,104),edge=rgb(97,206,169),metal=rgb(234,174,75)},
	{tile=rgb(41,74,119),edge=rgb(103,183,217),metal=rgb(234,145,76)},
	{tile=rgb(89,48,86),edge=rgb(224,111,121),metal=rgb(248,186,93)},
}
local function forkAngles(rank)
	if rank==1 then return {0} end
	if rank==2 then return {-29,29} end
	return {-41,41,0}
end

local function roofCrest(trim,ridge,rank,school)
	-- The stone saddle crosses the ridge near the front gable. Both crossed
	-- handles seat inside the socket and pass on opposite sides of the boss.
	local foot=ridge.CFrame*CFrame.new(0,ridge.Size.Y*.5,ridge.Size.Z*.5-4)
	trim("Crest saddle",v(9,1.6,6),foot*CFrame.new(0,.66,0),ink,mat.Slate)
	trim("Crest rail",v(7,.65,5.5),foot*CFrame.new(0,1.74,0),school.metal,mat.Metal)
	trim("Crest socket",v(4.8,2.9,4.8),foot*CFrame.new(0,3.25,0),school.tile,mat.Metal)
	for _,angle in forkAngles(rank) do
		local s=math.sign(angle)
		local base=foot*CFrame.new(s*.95,3,s*1.45)*CFrame.Angles(0,0,math.rad(angle))
		local tall=rank==3 and angle==0
		local neck=tall and 11.25 or rank==1 and 5.5 or 7.4
		local length=tall and 10.8 or 9.4
		local half=rank==1 and 3.3 or 2.55
		local metal=school.metal
		trim("Fork stem",v(1.65,neck,1.35),base*CFrame.new(0,neck*.5,0),metal,mat.Metal)
		trim("Fork heel",v(2*half+1.76,1.76,1.4),base*CFrame.new(0,neck,0),metal,mat.Metal)
		for _,side in {-1,1} do
			local x=side*half
			trim("Fork tine",v(1.76,length,1.4),base*CFrame.new(x,neck+.88+length*.5,0),metal,mat.Metal)
			trim("Fork enamel",v(1.85,1.8,1.48),base*CFrame.new(x,neck+length-1.32,0),school.tile,mat.Metal)
			trim("Fork glint",v(.44,length-3,.1),base*CFrame.new(x-side*.43,neck+(length-1)*.5,.74),ivory,mat.SmoothPlastic)
		end
	end
	local jewel=foot*CFrame.new(0,3.34,2.52)*CFrame.Angles(0,0,math.pi/4)
	trim("Socket bezel",v(3.2,3.2,.48),jewel,school.metal,mat.Metal)
	trim("Socket heart",v(2.17,2.17,.25),jewel*CFrame.new(0,0,.345),school.edge,mat.SmoothPlastic)
end

local function roofFinish(trim,roof,slope,side,school)
	local h=slope.Size.Y/2
	local w=slope.Size.X
	local d=slope.Size.Z
	-- Folded bronze flashing, overlapping courses of green / blue / plum
	-- ceramic and a dark fascia stepped out beneath each pitched edge.
	local glint=school.tile:Lerp(ivory,.12)
	for i=1,3 do
		local length=(w-2)/3
		local x=side*(1.25+length*(i-.5)-w*.5)
		local t=.22+.15*(4-i)
		trim("Glazed course",v(length+.16,t,d-.12),slope.CFrame*CFrame.new(x,h+t*.5-.025,0),
			i==2 and glint or school.tile,mat.Slate)
	end
	for _,edge in {-1,1} do
		local fascia=slope.CFrame*CFrame.new(0,.18,edge*(d/2+.34))
		trim("Bargeboard",v(w,2.62,.76),fascia,ink,mat.Wood)
		trim("Bronze flashing",v(w,.49,.86),fascia*CFrame.new(0,.72,0),school.metal,mat.Metal)
	end
	local edge=roof.CFrame*CFrame.new(side*(roof.Size.X/2-1.8),roof.Size.Y*.5+.19,0)
	trim("Tile gutter",v(3.6,.46,roof.Size.Z+.8),edge,school.tile,mat.Slate)
	trim("Gutter return",v(.5,.78,roof.Size.Z+.8),edge*CFrame.new(side*1.62,.06,0),school.edge,mat.Metal)
	for _,direction in {-1,1} do
		local bracket=edge*CFrame.new(0,0,direction*(roof.Size.Z/2-.75))*CFrame.Angles(0,0,side*math.rad(21))
		trim("Corner fin",v(6.6,1.28,2.35),bracket,ink,mat.Wood)
		trim("Corner cap",v(1.06,1.5,2.46),bracket*CFrame.new(side*2.75,0,0),school.metal,mat.Metal)
	end
end

local function finishPavilions(world)
	local patina=rgb(44,105,107)
	local brass=rgb(202,157,86)
	local function finish(p,color,material)
		if p.CanCollide and not p.CustomPhysicalProperties then
			p.CustomPhysicalProperties=p.CurrentPhysicalProperties
		end
		p.Color,p.Material=color,material
	end
	for index=0,3 do
		local id="AcademyPavilion"..index
		local model=world[id]
		local roof=model[id.."Roof"]
		local function trim(name,size,cf,color,material,class)
			local p=Instance.new(class or "Part")
			p.Name,p.Size,p.CFrame=name,size,cf
			p.Color,p.Material=color,material
			p.Anchored,p.CastShadow=true,false
			p.CanCollide,p.CanQuery,p.CanTouch=false,false,false
			p.Parent=model
			return p
		end
		finish(model[id.."Plinth"],ivory,mat.Limestone)
		finish(roof,ink,mat.WoodPlanks)
		local ridge=model["NorthPavilion"..index.."Ridge"]
		finish(ridge,brass,mat.Metal)
		local school=schools[index+1]
		if school then roofCrest(trim,ridge,index+1,school) end
		-- End grain and diagonal timber brackets tie the tall columns to
		-- the canopy without narrowing the walking or sparring lanes.
		for _,column in model:GetChildren() do
			if not column.Name:match("^"..id.."Column") then continue end
			finish(column,ivory,mat.Limestone)
			local cf=column.CFrame
			local sign=math.sign(roof.CFrame.Position.X-cf.Position.X)
			local a=cf*v(sign*column.Size.X/2,column.Size.Y/2-5.5,0)
			local b=cf*v(sign*(column.Size.X/2+5.5),column.Size.Y/2,0)
			trim("Timber bracket",v(1,.86,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),cedar,mat.Wood)
			trim("Bracket ferrule",v(3.4,.78,3.4),cf*CFrame.new(0,column.Size.Y/2-5.5,0),patina,mat.Metal)
			if school then
				local front=math.sign(cf.Position.Z-roof.CFrame.Position.Z)
				local outward=cf*CFrame.new(0,-.6,front*(column.Size.Z*.5+.1))
				trim("Lacquered flute",v(1.5,14.6,.23),outward,school.tile,mat.Wood)
				trim("Column key",v(.26,13.2,.1),outward*CFrame.new(0,0,front*.15),school.metal,mat.Metal)
				trim("Column shoe",v(3.4,1.52,3.4),cf*CFrame.new(0,-10.5,0),school.tile,mat.Slate)
				trim("Column braid",v(3.53,.35,3.53),cf*CFrame.new(0,-9.64,0),school.metal,mat.Metal)
			end
		end
		local face=roof.Size.Z/2
		local deck=roof.CFrame.Position+v(0,roof.Size.Y/2,0)
		local base=CFrame.new(deck)
		-- Intersect the lower plane of the pitched roof with the ridge axis.
		-- All four halls have the same pitch but three different spans.
		for _,side in {-1,1} do
			local slope=model[id.."RoofSlope"..side]
			finish(slope,school and school.tile or patina,mat.Slate)
			if school then roofFinish(trim,roof,slope,side,school) end
			local n=slope.CFrame.UpVector
			local rise=((slope.CFrame.Position-deck):Dot(n)-slope.Size.Y/2)/n.Y
			local run=rise*n.Y/math.abs(n.X)
			for _,direction in {-1,1} do
				local center=deck+v(side*run/2,rise/2,direction*(face-.5))
				local cf=CFrame.fromMatrix(center,v(0,0,side),v(0,1,0),v(-side,0,0))
				trim("Gable",v(1,rise,run),cf,school and school.tile or patina,mat.WoodPlanks,"WedgePart")
			end
			local endFrame=base*CFrame.new(0,0,side*face)*CFrame.Angles(0,side<0 and math.pi or 0,0)
			local eye=endFrame*CFrame.new(0,rise*.45,0)*CFrame.Angles(0,math.pi/2,0)
			trim("Oculus",v(.25,rise*.74,rise*.74),eye*CFrame.new(-.125,0,0),brass,mat.Metal).Shape=Enum.PartType.Cylinder
			trim("Enamel disc",v(.12,rise*.57,rise*.57),eye*CFrame.new(-.31,0,0),ink,mat.Metal).Shape=Enum.PartType.Cylinder
			trim("Oculus hub",v(.12,rise*.22,rise*.22),eye*CFrame.new(-.43,0,0),mint,mat.SmoothPlastic).Shape=Enum.PartType.Cylinder
			trim("Eave band",v(roof.Size.X,.56,.34),endFrame*CFrame.new(0,-1.08,.17),brass,mat.Metal)
			trim("Eave return",v(.34,.56,roof.Size.Z),base*CFrame.new(side*(face+.17),-1.08,0),brass,mat.Metal)
		end
	end
end

-- Frame the fountain and keep both routes visible from spawn.
local function plazaDetails(root, world)
	local stage = root.Parent
	local landmark = world.Map10Finishing.Landmark
	local north = world.Map10Finishing.North
	local spine = world.AcademySpine
	local brass, jade, coral = rgb(231,168,76),rgb(13,104,109),rgb(207,67,58)
	local saffron, leaf = rgb(255,186,74),rgb(34,113,86)
	local _,tile = lot(root,"Plaza paving",-300,-300)
	local function floor(name,size,position,tint,material,cf)
		local p=tile(name,size,position,tint,material,false,cf)
		p.CastShadow=false
		return p
	end
	local function round(name,x,z,d,top,tint,material)
		local p=floor(name,v(.055,d,d),v(x,top-.0275,z),tint,material,CFrame.Angles(0,0,math.pi/2))
		p.Shape=Enum.PartType.Cylinder
	end
	-- Retain the original plate and all walkable heights. Underlay only:
	-- the marble and brass stop below the existing mosaic and training paint.
	world.AcademyPlateau0.Color=rgb(165,158,142)
	-- The shop promenade meets the same limestone paving as the east link.
	spine.Color,spine.Material=world.GardenNorth.Color,world.GardenNorth.Material
	landmark.LandmarkMosaicField.Color=rgb(56,111,112)
	landmark.LandmarkMosaicBedding.Color=brass
	round("Plaza outer rim",0,0,72.2,.108,ink,mat.Slate)
	round("Plaza band",0,0,71,.153,jade,mat.SmoothPlastic)
	for i=0,15 do
		landmark["LandmarkMosaicBorder"..i].Color=brass
		if i%2==1 then
			local turn=CFrame.Angles(0,i*math.pi/8,0)
			floor("Beat stone",v(1.48,.048,1.48),turn*v(0,.302,26.8),ivory,mat.Marble,
				turn*CFrame.Angles(0,math.pi/4,0))
		end
	end
	-- Leave open seams at both alleys, the Rookie turn and Hall threshold.
	for _,span in {{-157,-53,1},{-45,-13,1},{15,142,1},{-157,-40,-1},{40,142,-1}} do
		local x,w,side=(span[1]+span[2])/2,span[2]-span[1],span[3]
		floor("Promenade edging",v(w,.04,1.2),v(x,.244,40+side*12.36),jade,mat.Slate)
		floor("Promenade brass",v(w,.04,.24),v(x,.243,40+side*11.43),brass,mat.Metal)
	end
	for _,side in {-1,1} do
		local name=side<0 and "West" or "East"
		local garden=stage[name.." listening garden"]
		local soil=garden.Underplanting
		local x,z=soil.Position.X,soil.Position.Z
		local y=soil.Position.Y+soil.Size.Y/2-32
		local _,part=lot(root,name.." garden planting",x,z)
		round("Garden apron",x+300,z+300,29,.046,ink,mat.Slate)
		round("Apron band",x+300,z+300,27.8,.091,brass,mat.Metal)
		round("Garden paving",x+300,z+300,26.8,.137,rgb(184,160,128),mat.Limestone)
		-- Accent the planted corners, leaving the bench and tree trunk clear.
		for _,sign in {-1,1} do
			local cluster=v(side*2.7,y,sign*5.7)
			for j=0,4 do
				local turn=CFrame.Angles(0,j*2.4+sign,0)
				local h=1.54+(j%3)*.48
				local axis=turn*CFrame.Angles(.53,0,0)
				local base=cluster+turn*v(0,-.16,.34)
				part("Agave blade",v(.79,h,.57),base+axis*v(0,h/2,0),j%2==0 and leaf or rgb(114,152,70),
					mat.SmoothPlastic,false,axis,"WedgePart")
				if j%2==0 then
					part("Fire lily",v(.82,.96,.82),base+axis*v(0,h-.12,0),j==2 and saffron or coral,
						mat.SmoothPlastic,false,axis*CFrame.Angles(0,.7,.72))
				end
			end
		end
	end
	local _,light=lot(root,"Plaza lantern",north.NorthPylonCore.Position.X,north.NorthPylonCore.Position.Z)
	local cy=north.NorthPylonCore.Position.Y-32
	north.NorthPylonCore.Color=rgb(255,178,81)
	north.NorthPylonShaft.Color=jade
	north.NorthPylonFin.Color=coral
	for _,sign in {-1,1} do
		light("Lamp bezel",v(1.46,.20,1.46),v(0,cy+sign*.76,0),brass,mat.Metal,false)
		for _,other in {-1,1} do
			light("Lamp guard",v(.13,1.62,.13),v(sign*.51,cy,other*.51),ink,mat.Metal,false)
		end
	end
	light("Lantern hood",v(2,.23,2),v(0,cy+1.2,0),jade,mat.Metal,false)
	light("Lantern jewel",v(.66,.66,.66),v(0,cy+1.57,0),brass,mat.Metal,false,CFrame.Angles(0,0,math.pi/4))
end

local function fountainCrown(root, world)
	local basin = world:FindFirstChild("FountainBasin")
	local pedestal = world:FindFirstChild("FountainPedestal")
	local bowl = world:FindFirstChild("FountainBowl")
	if not (basin and basin:IsA("Part") and basin.Shape==Enum.PartType.Cylinder and pedestal and bowl) then return end
	local bronze = rgb(158,102,63)
	local teal = rgb(55,113,113)
	local _, part = lot(root,"AcademyResonator",basin.Position.X,basin.Position.Z)
	-- Fit a small equalizer into each existing ray, leaving the approach clear.
	local finish = world:FindFirstChild("Map10Finishing")
	local landmark = finish and finish:FindFirstChild("Landmark")
	for index = 0,14,2 do
		local ray = landmark and landmark:FindFirstChild("LandmarkMosaicRay"..index)
		if not ray then continue end
		local major = index%4==0
		ray.Color = major and rgb(245,187,87) or ivory
		ray.Material = mat.SmoothPlastic
		ray.Size = v(.92,.07,major and 7.6 or 4.8)
		for _,side in {-1,1} do
			for column = 1,major and 2 or 1 do
				local length = major and (column==1 and 4.8 or 2.25) or 2.3
				local bar = part("Wave inlay",v(.72,.07,length),v(0,0,0),
					column==1 and ivory or rgb(229,119,74),mat.SmoothPlastic,false)
				bar.CFrame = ray.CFrame*CFrame.new(side*column*1.4,0,0)
				bar.CastShadow = false
			end
		end
	end
	local function band(name,y,depth,diameter,tint,material)
		local p = part(name,v(depth,diameter,diameter),v(0,y,0),tint,material,false,CFrame.Angles(0,0,math.pi/2))
		p.Shape = Enum.PartType.Cylinder
	end
	-- Recessed teal drums, limestone lips and bronze seams carry the kiosk palette.
	basin.Color = teal
	pedestal.Color = ink
	bowl.Color = teal
	band("Pool footing",.51,.50,38.7,ink,mat.Slate)
	band("Pool piping",1.58,.16,38.28,bronze,mat.Metal)
	band("Pool lip",1.82,.32,38.58,ivory,mat.Limestone)
	band("Pedestal foot",2.57,.82,8.8,teal,mat.SmoothPlastic)
	band("Pedestal trim",3.06,.18,7.9,bronze,mat.Metal)
	band("Bowl skirt",6.92,.35,14.6,ink,mat.Slate)
	band("Bowl piping",7.14,.24,18.16,bronze,mat.Metal)
	band("Bowl crown",8.90,.32,18.36,ivory,mat.Limestone)
	local rim = part("Limestone coping",v(.16,basin.Size.Y,basin.Size.Z),
		v(0,basin.Position.Y+basin.Size.X/2-32+.025,0),ivory,mat.Limestone,false,CFrame.Angles(0,0,math.pi/2))
	rim.Shape = Enum.PartType.Cylinder
	rim.CastShadow = false
	local diagonal = CFrame.Angles(0,math.rad(45),0)
	part("Bronze socket",v(4.9,1.25,4.9),v(0,9.65,0),bronze,mat.Metal,false,diagonal)
	-- Open gaps frame the crystal on both main approaches.
	local rise = CFrame.Angles(0,0,math.rad(-33))
	for quarter = 0,3 do
		local turn = CFrame.Angles(0,math.rad(45+quarter*90),0)
		part("Resonator arm",v(1.28,7.1,1.65),turn*v(3.95,12.2,0),bronze,mat.Metal,false,turn*rise)
		part("Enamel arm tip",v(1.34,1.48,1.73),turn*v(5.58,14.71,0),teal,mat.SmoothPlastic,false,turn*rise)
	end
	local crystal = rgb(77,190,195)
	part("Resonator crystal",v(3.6,4.8,3.6),v(0,12.6,0),crystal,mat.SmoothPlastic,false,diagonal)
	-- Each corner wedge places its upper inner corner at the same point.
	for quarter = 0,3 do
		local turn = diagonal*CFrame.Angles(0,quarter*math.pi/2,0)
		part("Crystal facet",v(1.8,3,1.8),turn*v(-.9,16.5,.9),quarter%2==0 and mint or crystal,mat.SmoothPlastic,false,turn,"CornerWedgePart")
	end
end

local function fillBasin(pool, part)
	-- Two voxel layers sealed inside the existing solid Academy foundation.
	-- The collision deck stays at y=34, well above the lethal sea at -4.
	-- Keep the full 4-stud cells under the coping, even on the diagonals.
	local center = v(pool.Position.X,32,pool.Position.Z)
	local terrain = workspace.Terrain
	local region = Region3.new(center-v(16,4,16),center+v(16,4,16))
	local cells = terrain:ReadVoxelChannels(region,4,{"SolidMaterial","SolidOccupancy","LiquidOccupancy"})
	for x = 1,8 do
		for z = 1,8 do
			if (4*x-18)^2+(4*z-18)^2 <= 16^2 then
				cells.LiquidOccupancy[x][1][z] = 1
				cells.LiquidOccupancy[x][2][z] = .8
			end
		end
	end
	terrain:WriteVoxelChannels(region,4,{LiquidOccupancy=cells.LiquidOccupancy,
		SolidMaterial=cells.SolidMaterial,SolidOccupancy=cells.SolidOccupancy})
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = {terrain}
	filter.IgnoreWater = false
	local hit = workspace:Raycast(center+v(8,8,8),v(0,-8,0),filter)
	local surface = hit and hit.Material == mat.Water and hit.Position.Y-32 or 3.2
	-- Keep the old disc solely as the positional audio anchor.
	pool.Transparency = 1
	pool.CastShadow = false
	local top = math.max(2.45,surface+.23)
	for i = 0,31 do
		local turn = CFrame.Angles(0,i*math.pi/16,0)
		-- Small differences in block height keep the radial joints distinct.
		local height = top-2+i%2*.018
		local edge = part("Basin coping",v(3.73,height,4.5),
			turn*v(0,2+height/2,16.55),i%4==0 and rgb(202,190,151) or ivory,mat.Limestone,true,turn)
		edge.CastShadow = false
	end
	return surface
end

local function fillBowl(upper, part)
	upper.Transparency = 1
	upper.CastShadow = false
	local center = v(upper.Position.X,40,upper.Position.Z)
	local terrain = workspace.Terrain
	local region = Region3.new(center-v(8,4,8),center+v(8,4,8))
	local cells = terrain:ReadVoxelChannels(region,4,{"SolidMaterial","SolidOccupancy","LiquidOccupancy"})
	for x = 1,4 do
		for z = 1,4 do
			-- Only the diagonal outlets connect the two pools. The central
			-- cross stays dry under the stone bowl and around the pedestal.
			if (x==1 or x==4) and (z==1 or z==4) then
				cells.LiquidOccupancy[x][1][z] = 1
			end
			cells.LiquidOccupancy[x][2][z] = .65
		end
	end
	terrain:WriteVoxelChannels(region,4,{LiquidOccupancy=cells.LiquidOccupancy,
		SolidMaterial=cells.SolidMaterial,SolidOccupancy=cells.SolidOccupancy})
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = {terrain}
	filter.IgnoreWater = false
	local hit = workspace:Raycast(center+v(4,6,0),v(0,-6,0),filter)
	local surface = hit and hit.Material == mat.Water and hit.Position.Y-32 or 10.6
	-- Cap the cardinal sides of the upper bowl. Open diagonal bays allow
	-- the four broad native currents to clear the rim without intersection.
	for quarter = 0,3 do
		for i = -1,1 do
			local turn = CFrame.Angles(0,quarter*math.pi/2+i*math.pi/12,0)
			local height = math.max(.25,surface-9+.16+math.abs(i)*.018)
			local cap = part("Upper coping",v(2.38,height,3.65),
				turn*v(0,9+height/2,7.21),i==0 and rgb(202,190,151) or ivory,mat.Limestone,true,turn)
			cap.CastShadow = false
		end
	end
	return surface
end

local function fountainWater(root, world)
	local finishing = world:FindFirstChild("Map10Finishing")
	local north = finishing and finishing:FindFirstChild("North")
	local upper = north and north:FindFirstChild("NorthFountainUpperWater")
	local pool = world:FindFirstChild("FountainWater")
	local rim = world:FindFirstChild("FountainBowl")
	if not (upper and upper:IsA("BasePart") and not upper.CanCollide
		and pool and pool:IsA("BasePart") and not pool.CanCollide and rim and rim:IsA("BasePart")) then return end

	local waterworks, part = lot(root,"AcademySpillways",pool.Position.X,pool.Position.Z)
	local poolY = fillBasin(pool, part)
	local upperY = fillBowl(upper, part)
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Include
	probe.FilterDescendantsInstances = {workspace.Terrain}
	probe.IgnoreWater = false
	local function waterHeight(at, fallback)
		local wet = workspace:Raycast(at+v(0,46,0),v(0,-14,0),probe)
		return wet and wet.Material==mat.Water and wet.Position.Y-32 or fallback
	end
	local rimRadius = rim.Size.Y/2
	for quarter = 0,3 do
		local turn = CFrame.Angles(0,math.rad(45+quarter*90),0)
		local radial = turn.ZVector
		local center = v(pool.Position.X,0,pool.Position.Z)
		local outletY = waterHeight(center+radial*rimRadius,upperY-1.5)
		-- The diagonal voxels curve down before the rim. During the first
		-- frame the terrain ray can still miss. At radius 13 the four
		-- contacts are 0.38–0.42 studs below the centre surface.
		local splashY = waterHeight(center+radial*13,poolY-.4)
		local outlet = part("Limestone spillway",v(2.28,.24,2.05),
			radial*(rimRadius-.58)+v(0,8.93,0),ivory,mat.Limestone,false,turn)
		for _,side in {-1,1} do
			part("Bronze flume rail",v(.21,.28,2.09),
				radial*(rimRadius-.58)+turn.XVector*(side*.94)+v(0,9.17,0),
				copper,mat.Metal,false,turn)
		end
		local landing = part("Water landing ripple",v(.024,.65,.65),
			radial*13+v(0,splashY+.03,0),ivory,mat.SmoothPlastic,false,
			CFrame.Angles(0,0,math.pi/2))
		landing.Shape = Enum.PartType.Cylinder
		landing.Transparency = 1
		landing.CastShadow = false

		local lip = Instance.new("Attachment")
		lip.Name = "Water outlet"
		lip.Parent = outlet
		lip.WorldCFrame = CFrame.fromMatrix(center+radial*rimRadius+v(0,32+outletY+.035,0),radial,turn.XVector)
		local splash = Instance.new("Attachment")
		splash.Name = "Water landing"
		splash.Parent = landing
		-- Parameterize the sheet by flight time. Both control handles are
		-- derivatives of the same parabola as the gravity-driven droplets.
		local span = landing.Position-lip.WorldPosition
		local reach, drop = span:Dot(radial), -span.Y
		local tangent = radial*reach-Vector3.yAxis*(2*drop)
		splash.WorldCFrame = CFrame.fromMatrix(landing.Position,tangent.Unit,turn.XVector)

		local flow = Instance.new("Beam")
		flow.Name = "Falling water"
		flow.Attachment0, flow.Attachment1 = lip, splash
		flow.Width0, flow.Width1 = 1.64, 1.28
		flow.CurveSize0, flow.CurveSize1 = reach/3,tangent.Magnitude/3
		flow.Segments, flow.FaceCamera = 14, false
		-- The volume is Terrain water. Only the light foam moves over it.
		flow.Color = ColorSequence.new(rgb(224,243,240))
		flow.Transparency = NumberSequence.new(.83,.94)
		flow.LightInfluence = .45
		flow.Parent = outlet

		-- Catch light at a grazing view, where the sheet is edge-on.
		local stream = flow:Clone()
		stream.Name = "Aerated current"
		stream.FaceCamera = true
		stream.Width0,stream.Width1 = .56,.89
		stream.Texture = "rbxasset://textures/particles/smoke_main.dds"
		stream.TextureMode = Enum.TextureMode.Wrap
		stream.TextureLength,stream.TextureSpeed = 1.9,4.7
		stream.Color = ColorSequence.new(rgb(231,255,255))
		stream.Transparency = NumberSequence.new(.06,.28)
		stream.Parent = outlet

		local flight = .62
		local drops = Instance.new("ParticleEmitter")
		drops.Name = "Spillway droplets"
		drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		drops.Color = ColorSequence.new(rgb(205,250,255))
		drops.EmissionDirection = Enum.NormalId.Right
		drops.SpreadAngle = Vector2.new(5,8)
		drops.Speed = NumberRange.new(reach/flight*.94,reach/flight*1.06)
		drops.Acceleration = v(0,-2*drop/flight^2,0)
		drops.Lifetime = NumberRange.new(flight*.92,flight)
		drops.Rate = 12
		drops.Size = NumberSequence.new(.22,.46)
		drops.LightInfluence = .3
		drops.Parent = lip

		-- Emission along the cylinder's upward axis keeps the expanding foam parallel to the pool.
		local foam = Instance.new("ParticleEmitter")
		foam.Name = "Water landing foam"
		foam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		foam.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		foam.EmissionDirection = Enum.NormalId.Right
		foam.Speed = NumberRange.new(.07,.12)
		foam.Rate = 2
		foam.Lifetime = NumberRange.new(.65,.95)
		foam.Rotation = NumberRange.new(0,360)
		foam.Size = NumberSequence.new(.45,2.65)
		foam.Color = ColorSequence.new(rgb(197,230,222))
		foam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0,.72),
			NumberSequenceKeypoint.new(.2,.50),
			NumberSequenceKeypoint.new(1,1),
		})
		foam.LightInfluence = .62
		foam.Parent = landing
		local spray = drops:Clone()
		spray.Name = "Pool spray"
		spray.EmissionDirection = Enum.NormalId.Right
		spray.SpreadAngle = Vector2.new(50,50)
		spray.Speed = NumberRange.new(4,8)
		spray.Rate = 15
		spray.Lifetime = NumberRange.new(.22,.38)
		spray.Size = NumberSequence.new(.47,.08)
		spray.Parent = landing
	end
	waterworks:AddTag("NexusWater")
end

local function rankings(root)
	local model, part = lot(root,"NexusForum",-270,-211)
	for _, side in {-1,1} do
		part("Standard",v(1.25,13,1.25),v(side*8,6.5,0),ink,mat.Metal,true)
		part("StandardFoot",v(2.5,.6,2.5),v(side*8,.3,0),ivory,mat.Limestone,true)
	end
	local board = part("RankingBoard",v(15,9,1),v(0,8,0),ink,mat.Metal,true)
	local header = part("Header",v(18,2,1.4),v(0,13.6,0),copper,mat.Metal,true)
	inscription(header,"NEXUS  /  SERVER RANKS")
	local readout = inscription(board,"Waiting for levels")
	inscription(header,"NEXUS  /  SERVER RANKS",Enum.NormalId.Back)
	local reverse = inscription(board,"Waiting for levels",Enum.NormalId.Back)
	local function refresh(exclude)
		local rows = {}
		for _, player in Players:GetPlayers() do
			local level = player:GetAttribute("ScreamLevel")
			if player ~= exclude and type(level) == "number" then
				table.insert(rows, {name=player.DisplayName, id=player.UserId, level=level})
			end
		end
		table.sort(rows,function(a,b)
			if a.level == b.level then return a.id < b.id end
			return a.level > b.level
		end)
		local lines = {}
		for i=1,math.min(4,#rows) do
			local row = rows[i]
			lines[i] = string.format("%d    %s    Lv %d",i,row.name,row.level)
		end
		readout.Text = #lines > 0 and table.concat(lines,"\n") or "Waiting for levels"
		reverse.Text = readout.Text
	end
	local listeners = {}
	local function watch(player)
		if listeners[player] then return end
		listeners[player] = player:GetAttributeChangedSignal("ScreamLevel"):Connect(refresh)
		refresh()
	end
	local joined = Players.PlayerAdded:Connect(watch)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		if listeners[player] then listeners[player]:Disconnect(); listeners[player] = nil end
		refresh(player)
	end)
	for _, player in Players:GetPlayers() do watch(player) end
	model.Destroying:Connect(function()
		joined:Disconnect()
		leaving:Disconnect()
		for _, signal in listeners do signal:Disconnect() end
	end)
	for _, side in {-1,1} do
		local seatX=side*10
		local turn=CFrame.Angles(0,math.pi,0)
		part("BenchBase",v(4,.8,2),v(seatX,.4,-11),ink,mat.Metal,true)
		part("ForumSeat",v(4,.55,2.4),v(seatX,1.075,-11),cedar,mat.Wood,true,turn,"Seat")
		part("BenchBack",v(4,1.5,.35),v(seatX,1.65,-12.35),cedar,mat.Wood,true)
	end
end

local function rookieCourt(root, world)
	local rules = require(game:GetService("ReplicatedStorage").Shared.TrainingRules)
	local tier = rules.Tiers[1]
	local pad = world:FindFirstChild("TrainingPad1")
	local legacy = world:FindFirstChild("TrainingSign_rookie")
	local floating = legacy and legacy:FindFirstChildOfClass("BillboardGui")
	assert(tier.id=="rookie" and pad and pad.Shape==Enum.PartType.Cylinder and not pad.CanCollide
		and math.abs(pad.Size.Y/2-rules.Radius)<.01 and floating,"Missing Rookie court geometry")
	-- World.Build has already installed the legacy introduction and combat pad.
	floating.Enabled = false
	local x, z = pad.Position.X, pad.Position.Z
	local _, part = lot(root,"RookieCourt",x,z)
	pad.Color = rgb(112,151,143)
	pad.Material = mat.Slate
	local floor = pad.Position.Y + pad.Size.X/2 - 32
	local teal = rgb(84,126,120)
	-- Wide, interrupted apron trim keeps all existing approaches and floor labels open.
	for _, bearing in {29,54,126,151,209,234,306,331} do
		local angle = math.rad(bearing)
		local turn = CFrame.Angles(0,angle,0)
		local center = v(math.sin(angle)*30.9, floor+.025, math.cos(angle)*30.9)
		part("Dressed court edging",v(10.4,.05,1.25),center,teal,mat.SmoothPlastic,false,turn).CastShadow=false
	end
	for _, side in {-1,1} do
		part("Entry edge inlay",v(.48,.055,7),v(side*5.2,floor+.047,25),copper,mat.SmoothPlastic).CastShadow=false
		part("Court threshold stone",v(2.8,.13,1.3),v(side*6.1,floor+.04,30),ivory,mat.Limestone).CastShadow=false
	end

	-- The left shoulder is open. Turn the board toward arrivals on the center walk.
	local towardApproach = CFrame.Angles(0,math.rad(20),0)
	local mount = CFrame.new(-11.4,floor,26)*towardApproach
	for _, side in {-1,1} do
		part("Board footing",v(1.6,.36,1.65),mount*v(side*3.55,.10,-.24),ivory,mat.Limestone,false,towardApproach)
		part("Board post",v(.46,10.15,.52),mount*v(side*3.55,5.125,-.25),cedar,mat.Wood,false,towardApproach)
	end
	local face = towardApproach*CFrame.Angles(0,math.pi,0)
	part("Copper board surround",v(10.1,4.46,.55),mount*v(0,9.68,0),copper,mat.Metal,false,face)
	local board = part("Rookie introduction",v(9.78,4.17,.20),mount*v(0,9.68,.27),ink,mat.SmoothPlastic,false,face)
	local readable = Instance.new("SurfaceGui")
	readable.Name = "RookieIntro"
	readable.Face = Enum.NormalId.Front
	readable.CanvasSize = Vector2.new(560,240)
	readable.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	readable.MaxDistance = 85
	readable.LightInfluence = .15
	readable.AlwaysOnTop = false
	readable.Active = false
	readable.Parent = board
	local copy=rules.Board(tier)
	local rows = {
		{copy[1],.075,.28,mint},
		{copy[2],.38,.21,ivory},
		{copy[3],.68,.22,rgb(234,185,151)},
	}
	for index, row in ipairs(rows) do
		local words = Instance.new("TextLabel")
		words.Name = "Instruction"..index
		words.Size = UDim2.fromScale(.9,row[3])
		words.Position = UDim2.fromScale(.05,row[2])
		words.BackgroundTransparency = 1
		words.Font = index==1 and Enum.Font.GothamBold or Enum.Font.GothamMedium
		words.TextColor3 = row[4]
		words.TextScaled = true
		words.Text = row[1]
		words.Parent = readable
	end
end

-- The two paths turn past one another at the edge of the Academy. Cover
-- their full widths with a record set into the limestone. All detail is
-- paint or facing, so walking, aiming and the NPC graph use the same deck.
local function tempoLanding(root, world)
	local spine, bridge = world.AcademySpine, world.AcademyAmphitheatre
	local x = spine.Position.X + spine.Size.X/2
	local north = bridge.Position.Z - bridge.Size.X/2
	local south = spine.Position.Z + spine.Size.Z/2
	local _, part = lot(root, "TempoLanding", x, (north+south)/2)
	local diameter = south-north+4
	local function disc(name, width, top, thickness, color, material)
		local p = part(name,v(thickness,width,width),v(0,top-thickness/2,0),
			color,material,false,CFrame.Angles(0,0,math.pi/2))
		p.Shape = Enum.PartType.Cylinder
		p.CastShadow = false
	end
	disc("Rim",diameter,.31,.31,ink,mat.Slate)
	disc("Band",diameter-1.6,.38,.07,copper,mat.Metal)
	disc("Paving",diameter-2.8,.45,.07,rgb(188,176,146),mat.Limestone)
	disc("Vinyl",26,.52,.07,ink,mat.Slate)
	disc("Label",22,.59,.07,rgb(39,101,105),mat.SmoothPlastic)
	local heading = math.atan2(spine.Position.Z-bridge.Position.Z,diameter)
	for i, height in {2.2,5.5,9,4,12,7,3,5,2.2} do
		local bar = part("Pulse",v(1.05,.07,height),v(0,0,0),
			i==5 and rgb(251,190,89) or mint,mat.SmoothPlastic,false)
		bar.CFrame = CFrame.new(x,32.625,(north+south)/2)*CFrame.Angles(0,heading,0)*CFrame.new((i-5)*2,0,0)
		bar.CastShadow = false
	end
end

-- A flush medallion at a decision point. Local up is the outgoing direction.
-- Keep the enamel on a single face so there are no colliders or glowing lanes.
local function compass(parent,kind,point,direction,diameter,rank)
	local forward=direction.Unit
	local disk=Instance.new("Part")
	disk.Name="Junction_"..kind..(rank or "")
	disk.Anchored=true;disk.CanCollide=false;disk.CanQuery=false;disk.CanTouch=false;disk.CastShadow=false
	disk.Size=v(diameter,diameter,.05)
	disk.CFrame=CFrame.fromMatrix(point+v(0,.025,0),forward:Cross(v(0,1,0)),forward,v(0,1,0))
	disk.Transparency=1
	local face=Instance.new("SurfaceGui")
	face.Name="RouteDial";face.Face=Enum.NormalId.Back;face.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize=Vector2.new(200,200);face.LightInfluence=.56;face.MaxDistance=104
	face.AlwaysOnTop=false;face.Active=false
	local metal=rank and schools[rank].metal or rgb(210,162,97)
	local accent=rank and schools[rank].edge or kind=="Drum" and rgb(201,163,241) or mint
	local function shape(name,x,y,w,h,tint,angle,round)
		local f=Instance.new("Frame")
		f.Name=name;f.Position=UDim2.fromOffset(x,y);f.AnchorPoint=Vector2.new(.5,.5)
		f.Size=UDim2.fromOffset(w,h);f.BackgroundColor3=tint;f.BorderSizePixel=0
		f.Rotation=angle or 0;f.Active=false;f.Interactable=false;f.Selectable=false
		if round then
			local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=f
		end
		f.Parent=face
	end
	shape("Stone",100,110,177,177,ink,0,true)
	shape("Bezel",100,110,164,164,metal,0,true)
	shape("Field",100,110,151,151,ink,0,true)
	for _,s in {-1,1} do
		shape("Turn",100+s*26,26,71,26,ink,s*30)
		shape("Direction",100+s*25,26,65,13,ivory,s*30)
	end
	if kind=="Fork" then
		for _,degrees in forkAngles(rank) do
			local angle=math.rad(degrees)
			local scale=rank==1 and 1.16 or rank==3 and degrees~=0 and .83 or 1
			local function cut(name,x,y,w,h,tint)
				local dx,dy=x*scale,y*scale
				shape(name,100+dx*math.cos(angle)+dy*math.sin(angle),156+dx*math.sin(angle)-dy*math.cos(angle),
					w*scale,h*scale,tint,degrees)
			end
			cut("Handle",0,21,10,50,metal)
			cut("Heel",0,43,39,11,ivory)
			for _,s in {-1,1} do cut("Tine",s*14.5,65,10,41,ivory) end
		end
		shape("Gem",100,155,18,18,accent,45)
	elseif kind=="Drum" then
		shape("Shell",100,127,82,42,accent)
		for _,s in {-1,1} do
			shape("Lace",100+s*16,127,7,44,ink,s*34)
			shape("Stick",100+s*14,83,8,59,ivory,s*51)
			shape("Tip",100-s*7,65,15,15,ivory,0,true)
			shape("Hoop",100,127+s*23,96,10,metal)
		end
	else
		-- Diamond fountain crown and two falling jets match the plaza.
		shape("Crown",100,80,35,35,accent,45)
		for _,s in {-1,1} do
			shape("Jet",100+s*32,103,45,11,accent,s*24)
			shape("Cascade",100+s*48,122,10,26,accent)
			shape("Bowl",100+s*17,124,49,11,ivory,-s*22)
		end
		shape("Pedestal",100,141,12,24,ivory)
		shape("Pool",100,155,77,11,metal)
	end
	face.Parent=disk;disk.Parent=parent
end

local function junctions(root,world)
	local spine=world.AcademySpine
	local deck=spine.CFrame.Position+v(0,spine.Size.Y/2,0)
	local east=v(1,0,0)
	local north=v(0,0,-1)
	-- The eastern shop walk and two branches of the vinyl crossing.
	compass(root,"Fountain",deck+v(61,0,1),-east,7)
	compass(root,"Drum",deck+v(73,0,1),east,7)
	local paving=root.TempoLanding.Paving
	local center=paving.CFrame.Position+v(0,paving.Size.X/2,0)
	compass(root,"Fountain",center+v(-27,0,26),v(-1,0,.27),8)
	compass(root,"Drum",center+v(28,0,-24),v(1,0,-.18),8)
	-- West alley to Rookie, plus homeward answers on the two return walks.
	compass(root,"Fork",deck+v(-44,0,-3),v(-.34,0,-1),7,1)
	compass(root,"Fountain",deck+v(-36,0,4),east,6)
	local middle=world:FindFirstChild("NorthRookiePathStone1",true)
	if middle then
		local back=middle.CFrame.LookVector
		compass(root,"Fountain",middle.CFrame.Position+back*15+v(0,middle.Size.Y/2,0),back,6.3)
	end
	local home=world.AcademyTraining
	local walk=home.CFrame.Position+v(0,home.Size.Y/2,0)
	compass(root,"Fountain",walk+v(55,0,6),v(-.46,0,1),6.5)
	for rank=1,3 do
		local pad=world["TrainingPad"..rank]
		local top=pad.CFrame.Position+v(0,pad.Size.X/2,0)
		-- Seat the crest on the threshold between the legacy glove and
		-- sparring space. The centre is reserved for damage indicators.
		local opening=top+v(10,0,24.5)
		compass(root,"Fork",opening,north,6.4,rank)
		if rank>1 then
			pad.Material=mat.Slate
			pad.Color=rank==2 and rgb(115,141,164) or rgb(151,122,148)
			local _,piece=lot(root,"Academy threshold "..rank,top.X,top.Z)
			for _,bearing in {44,70,110,136,224,250,290,316} do
				local turn=CFrame.Angles(0,math.rad(bearing),0)
				local pos=turn*v(0,top.Y-32+.023,30.74)
				piece("Border stone",v(10.4,.048,1.26),pos,schools[rank].tile,mat.Slate,false,turn).CastShadow=false
			end
		end
	end
end

-- Follow the original rookie paving around the fountain. Use the live portal
-- threshold so a standalone city never advertises an unavailable transfer.
local function routeInlays(root, world)
	local emblems = require(game:GetService("ReplicatedStorage").Shared.RouteEmblems)
	local spine = world.AcademySpine
	local floor = spine.Position.Y + spine.Size.Y/2
	local fork = v(spine.Position.X, floor+.025, spine.Position.Z)
	local gateway = world:FindFirstChild("HallGateway")
	if gateway then
		local threshold = gateway.Threshold
		local entry = threshold.Position + v(0, threshold.Size.Y/2+.025, 0)
		emblems.inlay(root, "hall_portal", fork + v((entry.X-fork.X)/2, 0, 0), v(0,0,-1), 5.2, 1)
		emblems.inlay(root, "hall_portal", entry, v(1,0,0), 1.94)
	end
	emblems.inlay(root, "training", fork + v(-9,0,0), v(0,0,-1), 5.2, -1)
	-- The last two stones have painted chevrons in the middle. Set the
	-- glove toward the court end of the third stone, clear of its arrow.
	for _, index in {0, 2} do
		local stone = world:FindFirstChild("NorthRookiePathStone"..index, true)
		if stone then
			local heading = -stone.CFrame.LookVector
			local point = stone.Position + heading*(stone.Size.Z/2-5) + v(0, stone.Size.Y/2+.025, 0)
			emblems.inlay(root, "training", point, heading, 5.6)
		end
	end
	for i = 2, 3 do
		local pad = world["TrainingPad"..i]
		local ground = world.AcademyPlateau0
		local front = v(pad.Position.X, ground.Position.Y+ground.Size.Y/2+.025, pad.Position.Z+pad.Size.Z/2+4)
		emblems.inlay(root, "training", front, v(0,0,-1), 5.6)
	end
end

return function(parent)
	local root = Instance.new("Folder")
	root.Name = "NexusCity"
	root.Parent = parent
	finishPavilions(parent.Parent)
	rookieCourt(root,parent.Parent)
	tempoLanding(root,parent.Parent)
	junctions(root,parent.Parent)
	routeInlays(root,parent.Parent)
	fountainCrown(root,parent.Parent)
	fountainWater(root,parent.Parent)
	plazaDetails(root,parent.Parent)
	arcade(root,"BeamAtelier","BEAM ATELIER","Screams",-233,-215,3,copper)
	arcade(root,"ColourHouse","COLOR HOUSE","Style",-315,-193,2,rgb(112,151,140))
	arcade(root,"QuestExchange","QUEST EXCHANGE","Quests",-366,-190,1,rgb(162,100,73))
	rankings(root)
	return root
end
