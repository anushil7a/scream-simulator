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

	-- The narrow vermilion band is centered on the server radius.
	local function disc(name, r, height, y, color, material)
		local p = piece(bowl, name, v(height, 2*r, 2*r), floor*CFrame.new(0,y,0)*CFrame.Angles(0,0,math.pi/2), color, material, true)
		p.Shape = Enum.PartType.Cylinder
		p.CastShadow = false
	end
	disc("Coral combat boundary",radius+.55,.24,.12,signal,Enum.Material.Concrete)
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
	-- and speak to the coach while standing outside the combat circle.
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
		title.Text="MERIDIAN BOWL\nPvP inside ring"
		title.Parent=gui
		gui.Parent=board
	end
	bowl.Parent=parent
	return bowl
end
