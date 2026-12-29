-- A low grass bowl inset between the existing garden promenade and its northern walk.
local layout = require(game:GetService("ReplicatedStorage").Shared.CompactLayout)
local v = Vector3.new
local basalt = Color3.fromRGB(72, 81, 88)
local slate = Color3.fromRGB(108, 117, 119)
local limestone = Color3.fromRGB(194, 185, 155)
local bronze = Color3.fromRGB(158, 115, 71)
local signal = Color3.fromRGB(213, 95, 73)
local canopy = Color3.fromRGB(48, 66, 72)

return function(parent)
	local center = layout.MasterArenaCenter
	local radius = layout.MasterArenaRadius
	local floor = CFrame.new(center)
	local bowl = Instance.new("Model")
	bowl.Name = "Meridian Bowl"
	local function piece(group, name, size, cf, color, material, solid, kind)
		local p = Instance.new(kind or "Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.CanCollide = solid
		p.CanQuery = solid
		p.CanTouch = false
		p.CastShadow = size.Y >= .6
		p.Parent = group
		return p
	end

	-- A bronze rim frames the field inside the larger Garden combat area.
	local function disc(name, r, height, y, color, material)
		local p = piece(bowl, name, v(height, 2*r, 2*r), floor*CFrame.new(0,y,0)*CFrame.Angles(0,0,math.pi/2), color, material, true)
		p.Shape = Enum.PartType.Cylinder
		p.CastShadow = false
	end
	disc("Bronze field rim",radius+.55,.24,.12,bronze,Enum.Material.Concrete)
	disc("Field turf",radius-.55,.16,.26,Color3.fromRGB(92,132,80),Enum.Material.Grass)

	-- Low inlays keep the two crossing lanes unobstructed. Only coral marks PvP.
	local ivory = Color3.fromRGB(243,224,166)
	local gold = Color3.fromRGB(216,158,75)
	local jade = Color3.fromRGB(27,99,100)
	local ink = Color3.fromRGB(29,57,66)
	local function inlay(name,r,y,tint,material)
		local p=piece(bowl,name,v(.08,2*r,2*r),floor*CFrame.new(0,y-.04,0)*CFrame.Angles(0,0,math.pi/2),tint,material,false)
		p.Shape=Enum.PartType.Cylinder
	end
	inlay("Mown outer lane",radius-3,.38,Color3.fromRGB(101,149,87),Enum.Material.Grass)
	inlay("Inner pitch",radius-9,.42,Color3.fromRGB(87,135,82),Enum.Material.Grass)
	inlay("Medallion border",13,.46,gold,Enum.Material.SmoothPlastic)
	inlay("Medallion face",12.1,.50,ink,Enum.Material.SmoothPlastic)
	inlay("Medallion inset",9.8,.54,jade,Enum.Material.SmoothPlastic)
	for i,h in ipairs({3,7,12,6,15,9,5,7,3}) do
		piece(bowl,"Sound wave",v(1.02,.08,h),floor*CFrame.new((i-5)*1.82,.54,0),i==5 and gold or ivory,Enum.Material.SmoothPlastic,false)
	end
	for i=1,4 do
		local axis=floor*CFrame.Angles(0,i*math.pi/2,0)
		piece(bowl,"Field key",v(.42,.07,28),axis*CFrame.new(0,.42,31.5),ivory,Enum.Material.SmoothPlastic,false)
		piece(bowl,"Field diamond",v(2.7,.07,2.7),axis*CFrame.new(0,.42,15)*CFrame.Angles(0,math.pi/4,0),gold,Enum.Material.SmoothPlastic,false)
		for j=-1,1 do
			piece(bowl,"Lane index",v(.7,.08,j==0 and 4.6 or 2.5),axis*CFrame.new(j*2.1,.38,52),ivory,Enum.Material.SmoothPlastic,false)
		end
	end

	for i=1,4 do
		local angle = math.rad(45+(i-1)*90)
		-- Local negative Z points toward the field. Each gallery has its own
		-- walk-up steps, retaining ends, and a flag visible above the rim.
		local face = floor*CFrame.Angles(0,angle,0)
		local gallery = Instance.new("Model")
		gallery.Name = "Spectator terrace "..i
		gallery.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local accent = i%2==0 and Color3.fromRGB(172,79,55) or jade
		-- Pave from the field lip around the seating, clear of the public promenade.
		piece(gallery,"Terrace apron",v(28,.14,20),face*CFrame.new(0,.01,radius+10.35),slate,Enum.Material.Pavement,false)
		-- Finish below the painted PvP edge where the connector meets each walk.
		local sx,sz=math.sign(math.sin(angle)),math.sign(math.cos(angle))
		local walk=sz<0 and 66 or 75
		local link=floor*CFrame.new(sx*35.5,0,sz*(walk+53)/2)
		piece(gallery,"Terrace link",v(7,.1,walk-53),link,slate,Enum.Material.Pavement,false)
		for _,side in {-1,1} do
			piece(gallery,"Apron key",v(.35,.08,19.6),face*CFrame.new(side*13.38,.08,radius+10.35),gold,Enum.Material.SmoothPlastic,false)
		end
		for step=1,6 do
			local h=step*.85
			local r=radius+1.5+step*1.9
			piece(gallery,"Limestone tread",v(23,h,1.9),face*CFrame.new(0,h/2,r),limestone,Enum.Material.Limestone,true)
			piece(gallery,"Bronze nosing",v(22,.12,.14),face*CFrame.new(0,h-.13,r-.98),bronze,Enum.Material.Metal,false)
		end
		local rear = radius+16.25
		piece(gallery,"Viewing deck",v(24,5.1,4.8),face*CFrame.new(0,2.55,rear),slate,Enum.Material.Slate,true)
		piece(gallery,"Rear parapet",v(24,2.7,1),face*CFrame.new(0,6.45,rear+2),limestone,Enum.Material.Limestone,true)
		-- The folded roof lifts at the corners, with ribs seated on the existing parapet.
		for _, side in {-1,1} do
			local wing = face*CFrame.new(side*6,12.6,rear-.8)*CFrame.Angles(0,0,math.rad(side*11))
			piece(gallery,"Folded acoustic canopy",v(12.3,.56,7.2),wing,canopy,Enum.Material.Metal,false)
			local soffit = wing*CFrame.new(0,-.54,-3.33)
			piece(gallery,"Acoustic fascia",v(12.16,.78,.48),soffit,accent,Enum.Material.Metal,false)
			piece(gallery,"Eave reveal",v(12.1,.13,.54),soffit*CFrame.new(0,-.31,0),ivory,Enum.Material.SmoothPlastic,false)
			piece(gallery,"Standing seam",v(.22,.26,7.16),wing*CFrame.new(side*5.9,.31,0),gold,Enum.Material.Metal,false)
			-- Painted seat blocks frame the limestone stair aisle.
			for step=2,6 do
				local row=face*CFrame.new(side*7.05,step*.85,radius+1.5+step*1.9)
				piece(gallery,"Seat row",v(8.15,.13,1.59),row*CFrame.new(0,.025,0),accent,Enum.Material.SmoothPlastic,false)
			end
			local brace=face*CFrame.new(side*11.54,2.52,radius+7.72)*CFrame.Angles(-math.atan(.85/1.9),0,0)
			piece(gallery,"Stair stringer",v(.44,.68,12.5),brace,canopy,Enum.Material.Metal,false)
			piece(gallery,"Stringer cap",v(.48,.13,12.46),brace*CFrame.new(0,.35,0),gold,Enum.Material.Metal,false)
			local rib = face*CFrame.new(side*9,10.45,rear+.72)*CFrame.Angles(math.rad(-23),0,0)
			piece(gallery,"Bronze cantilever rib",v(.8,6.45,1.05),rib,bronze,Enum.Material.Metal,false)
		end
		-- Keep the original solid support. A hooded stadium light faces the field.
		local mast=face*CFrame.new(9,12.6,rear+1)
		piece(gallery,"Floodlight mast",v(.45,15,.45),mast,bronze,Enum.Material.Metal,true)
		local head=mast*CFrame.new(0,7.82,0)*CFrame.Angles(math.rad(-22),0,0)
		piece(gallery,"Floodlight hood",v(3.2,1.28,1.14),head,ink,Enum.Material.Metal,false)
		piece(gallery,"Floodlight lens",v(2.83,.91,.09),head*CFrame.new(0,0,-.59),ivory,Enum.Material.SmoothPlastic,false)

		-- The same stand number faces the seats and the approach.
		local board=piece(gallery,"Gallery crest",v(6,3.28,.42),face*CFrame.new(0,12.65,rear-4.38),ink,Enum.Material.Metal,false)
		for _,side in {-1,1} do
			piece(gallery,"Crest border",v(.24,3.24,.5),board.CFrame*CFrame.new(side*2.92,0,0),gold,Enum.Material.Metal,false)
		end
		local sign=Instance.new("SurfaceGui")
		sign.CanvasSize=Vector2.new(240,132)
		sign.Face=Enum.NormalId.Front
		sign.MaxDistance=145
		local number=Instance.new("TextLabel")
		number.Size=UDim2.fromScale(1,1)
		number.BackgroundTransparency=1
		number.Text="0"..i
		number.Font=Enum.Font.GothamBlack
		number.TextSize=104
		number.TextColor3=ivory
		number.Parent=sign
		sign.Parent=board
		local panel=piece(gallery,"Stand livery",v(18,3.8,.18),face*CFrame.new(0,2.72,rear+2.43),accent,Enum.Material.Metal,false)
		local back=sign:Clone()
		back.Face=Enum.NormalId.Back
		back.CanvasSize=Vector2.new(660,140)
		back.TextLabel.Text="MERIDIAN   /   0"..i
		back.TextLabel.TextSize=74
		back.Parent=panel
		gallery.Parent=bowl
	end

	-- Flank cover leaves two broad crossing corridors and a clear overhead volume.
	for i,entry in ipairs({{-32,-17,34},{29,19,211}}) do
		local cf=floor*CFrame.new(entry[1],.34,entry[2])*CFrame.Angles(0,math.rad(entry[3]),0)
		local model=Instance.new("Model")
		model.Name="Split escarpment "..i
		model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
		-- Dress each existing wedge as a stage monitor, flush against its high face.
		local function monitor(name,w,h,d,base)
			local granite=Color3.fromRGB(58,72,78)
			piece(model,name,v(w,h,d),base*CFrame.new(0,h/2,0),granite,Enum.Material.Slate,true,"WedgePart")
			local panel=base*CFrame.new(0,h/2,d/2)
			piece(model,"Monitor bezel",v(w-.32,h-.36,.14),panel,bronze,Enum.Material.Metal,false)
			piece(model,"Monitor cloth",v(w-.62,h-.66,.14),panel*CFrame.new(0,0,.12),ink,Enum.Material.Fabric,false)
			for j=-1,1 do
				piece(model,"Monitor vent",v(w-1.24,.15,.12),panel*CFrame.new(0,j*.55,.21),slate,Enum.Material.Metal,false)
			end
			local ramp=base*CFrame.new(0,h/2,0)*CFrame.Angles(-math.atan(h/d),0,0)
			for _,side in {-1,1} do
				piece(model,"Monitor rail",v(.38,.12,math.sqrt(h*h+d*d)-.06),ramp*CFrame.new(side*(w/2-.38),0,0),gold,Enum.Material.Metal,false)
			end
		end
		monitor("Folded ledge",10,4,9,cf)
		monitor("Fault face",5.6,5.4,8,cf*CFrame.new(8.1,0,.45)*CFrame.Angles(0,math.pi,0))
		model.Parent=bowl
	end
	-- North entrance faces the Academy approach. Players can read the rule
	-- and speak to the coach from the safe promenade.
	-- The crosscourt cap clears the existing 0.24-stud promenade surface.
	local threshold = layout.MeridianThreshold
	piece(bowl,"Limestone promenade threshold",threshold.size,CFrame.new(threshold.position),limestone,Enum.Material.Pavement,false)
	local approach = layout.MeridianApproach
	local apron = CFrame.new(approach.position)
	piece(bowl,"North approach paving",approach.size,apron,limestone,Enum.Material.Pavement,false)
	for _,side in {-1,1} do
		piece(bowl,"Bronze approach edge",v(.24,.035,6.55),apron*CFrame.new(side*4.72,.07,0),bronze,Enum.Material.SmoothPlastic,false)
		-- The meters bracket the coach and tablet, leaving a broad path down the middle.
		local meter = floor*CFrame.new(side*28,0,-68)
		local lean = CFrame.Angles(0,0,math.rad(side*9))
		piece(bowl,"Meter footing",v(5.4,.72,4.6),meter*CFrame.new(0,.36,0),basalt,Enum.Material.Slate,false)
		piece(bowl,"Limestone meter pier",v(3.55,11.48,3.7),meter*CFrame.new(-side*.62,5.6,0)*lean,limestone,Enum.Material.Limestone,true)
		piece(bowl,"Folded meter crown",v(3.92,1.15,4.1),meter*CFrame.new(-side*1.56,11.58,0)*lean,canopy,Enum.Material.Metal,false)
		for _,face in {-1,1} do
			local grille = meter*CFrame.new(-side*.87,7.2,face*1.9)*lean
			piece(bowl,"Recessed meter face",v(2.53,4.8,.19),grille,canopy,Enum.Material.Metal,false)
			for index=1,3 do
				local height = 1.35 + index*.72
				piece(bowl,"Coral meter index",v(.29,height,.12),grille*CFrame.new((index-2)*.53,(height-3.55)/2,face*.12),signal,Enum.Material.SmoothPlastic,false)
			end
		end
	end
	local entry = floor*CFrame.new(13,0,-68)
	piece(bowl,"North entrance plinth",v(10,.5,2.4),entry*CFrame.new(0,.25,0),limestone,Enum.Material.Limestone,true)
	local board=piece(bowl,"Meridian Bowl gate tablet",v(9,5,.8),entry*CFrame.new(0,3,0),basalt,Enum.Material.Slate,true)
	for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
		local gui=Instance.new("SurfaceGui")
		gui.Face=face
		gui.CanvasSize=Vector2.new(540,300)
		local title=Instance.new("TextLabel")
		title.Size=UDim2.fromScale(1,1)
		title.BackgroundTransparency=1
		title.TextColor3=Color3.fromRGB(245,224,175)
		title.Font=Enum.Font.GothamBold
		title.TextSize=51
		title.Text="MERIDIAN BOWL\nSAFE PROMENADE\nCross coral for PvP"
		title.Parent=gui
		gui.Parent=board
	end
	bowl.Parent=parent
	return bowl
end
