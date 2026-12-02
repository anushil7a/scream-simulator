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

	for i=1,4 do
		local angle = math.rad(45+(i-1)*90)
		-- Local negative Z points toward the field. Each gallery has its own
		-- walk-up steps, retaining ends, and a flag visible above the rim.
		local face = floor*CFrame.Angles(0,angle,0)
		local gallery = Instance.new("Model")
		gallery.Name = "Spectator terrace "..i
		gallery.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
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
			piece(gallery,"Coral canopy fascia",v(12.3,.28,.16),wing*CFrame.new(0,.04,-3.64),signal,Enum.Material.SmoothPlastic,false)
			local rib = face*CFrame.new(side*9,10.45,rear+.72)*CFrame.Angles(math.rad(-23),0,0)
			piece(gallery,"Bronze cantilever rib",v(.8,6.45,1.05),rib,bronze,Enum.Material.Metal,false)
		end
		piece(gallery,"Broadcast standard",v(.45,15,.45),face*CFrame.new(9,12.6,rear+1),bronze,Enum.Material.Metal,true)
		piece(gallery,"Woven pennant",v(4.5,3,.16),face*CFrame.new(6.53,18.4,rear+1),i%2==0 and signal or basalt,Enum.Material.Fabric,false)
		gallery.Parent=bowl
	end

	-- Flank cover leaves two broad crossing corridors and a clear overhead volume.
	for i,entry in ipairs({{-32,-17,34},{29,19,211}}) do
		local cf=floor*CFrame.new(entry[1],.34,entry[2])*CFrame.Angles(0,math.rad(entry[3]),0)
		local model=Instance.new("Model")
		model.Name="Split escarpment "..i
		model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
		piece(model,"Folded ledge",v(10,4,9),cf*CFrame.new(0,2,0),slate,Enum.Material.Rock,true,"WedgePart")
		piece(model,"Fault face",v(5.6,5.4,8),cf*CFrame.new(8.1,2.7,.45)*CFrame.Angles(0,math.pi,0),basalt,Enum.Material.Slate,true,"WedgePart")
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
