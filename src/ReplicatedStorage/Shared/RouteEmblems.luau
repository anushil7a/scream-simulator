-- One stencil for the Nexus paving, quick routes and the detailed map.
-- The silhouettes and negative spaces carry the meaning in grayscale.
local Emblems = {}
local ink = Color3.fromRGB(21, 39, 50)
local ivory = Color3.fromRGB(255, 248, 224)
local colors = {
	training = Color3.fromRGB(255, 198, 91),
	hall_portal = Color3.fromRGB(99, 229, 223),
}

local function shape(parent, name, x, y, w, h, color, radius)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = UDim2.fromScale(x / 32, y / 32)
	f.Size = UDim2.fromScale(w / 32, h / 32)
	f.ZIndex = parent.ZIndex
	f.Active, f.Selectable, f.Interactable = false, false, false
	if radius then
		local edge = Instance.new("UICorner")
		edge.CornerRadius = UDim.new(radius, 0)
		edge.Parent = f
	end
	f.Parent = parent
	return f
end

local function emblem(parent, id, position, size, z)
	local accent = assert(colors[id], "Unknown Nexus route")
	local tile = Instance.new("Frame")
	tile.Name = "Route_" .. id
	tile.AnchorPoint = Vector2.new(.5, .5)
	tile.Size, tile.Position = size, position
	tile.BackgroundColor3, tile.BorderSizePixel = accent, 0
	tile.Active, tile.Selectable, tile.Interactable = false, false, false
	tile.ZIndex = z
	local rim = Instance.new("UICorner")
	rim.CornerRadius = UDim.new(.28, 0)
	rim.Parent = tile
	shape(tile, "Enamel", 1.8, 1.8, 28.4, 28.4, ink, .24)
	if id == "training" then
		shape(tile, "Knuckles", 10, 5, 15, 15, ivory, .43)
		shape(tile, "Palm", 11, 13, 13, 8, ivory, .26)
		shape(tile, "Thumb", 6, 12, 6, 10, ivory, .49).Rotation = -30
		shape(tile, "Wrist", 10, 17, 12, 5, ivory, .22)
		-- Separate the folded thumb even on the 17px map pin.
		shape(tile, "ThumbSeam", 10, 11, 2, 7, ink, .45).Rotation = -27
		shape(tile, "KnuckleSeam", 16, 4, 2, 4.5, ink, .4)
		shape(tile, "Cuff", 10, 23.5, 12, 4, accent, .2)
	else
		-- Two continuous, nested gates with open feet.
		for i, arch in {{5, 5, 22, ivory}, {8, 8, 16, ink}, {11, 11, 10, accent}, {14, 14, 4, ink}} do
			local x, y, width, color = table.unpack(arch)
			shape(tile, "Arch" .. i, x, y, width, width, color, .5)
			shape(tile, "Posts" .. i, x, 16, width, 11, color)
		end
	end
	tile.Parent = parent
	return tile
end

Emblems.icon = emblem

function Emblems.card(card, label, id)
	emblem(card, id, UDim2.fromOffset(25, 30), UDim2.fromOffset(28, 28), label.ZIndex)
	label.Position += UDim2.fromOffset(32, 0)
	label.Size -= UDim2.fromOffset(32, 0)
	local size = Instance.new("UITextSizeConstraint")
	size.MinTextSize, size.MaxTextSize = 10, label.TextSize
	size.Parent = label
	label.TextScaled = true
end

function Emblems.map(view, cityMap, portal, training)
	-- Keep the numbered Nexus pin, boss badges and player arrow legible.
	-- A short leader connects the offset badge to the projected ground point.
	local function pin(id, target, offset)
		local start = cityMap.Project(target.X, target.Z)
		local line = shape(view.map, "Leader_" .. id, 0, 0, 0, 0, ink)
		line.Size = UDim2.fromOffset(offset, 2)
		line.Position = start + UDim2.fromOffset(0, -1)
		line.ZIndex = 2
		emblem(view.map, id, start + UDim2.fromOffset(offset, 0), UDim2.fromOffset(17, 17), 4)
	end
	if training and training.position then pin("training", training.position, 12) end
	if typeof(portal) == "Vector3" then pin("hall_portal", portal, 19) end
end

function Emblems.inlay(parent, id, point, heading, width, turn)
	-- Local +Z faces skyward. Local +Y points along the walk.
	local stone = Instance.new("Part")
	stone.Name = "Inlay_" .. id
	stone.Anchored, stone.CastShadow = true, false
	stone.CanCollide, stone.CanTouch, stone.CanQuery = false, false, false
	stone.Transparency = 1
	local aspect = turn and 1.8 or 1
	stone.Size = Vector3.new(width*aspect, width, .05)
	stone.CFrame = CFrame.fromMatrix(point, heading:Cross(Vector3.yAxis), heading, Vector3.yAxis)
	local face = Instance.new("SurfaceGui")
	face.Name, face.Face = "RouteEnamel", Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(192*aspect, 192)
	face.LightInfluence, face.MaxDistance = .45, 85
	face.AlwaysOnTop, face.Active = false, false
	emblem(face, id, UDim2.fromScale(.5, .5), UDim2.fromScale(1/aspect, 1), 1)
	if turn then
		-- Both fork symbols face the player at spawn. Point outwards using
		-- dark chevrons against the cream avenue, independent of hue.
		for _, side in {-1, 1} do
			local stroke = Instance.new("Frame")
			stroke.Name = "Turn"
			stroke.BorderSizePixel = 0
			stroke.BackgroundColor3 = ink
			stroke.AnchorPoint = Vector2.new(.5, .5)
			stroke.Position = UDim2.fromOffset(96*aspect+turn*134, 96+side*20)
			stroke.Size = UDim2.fromOffset(62, 18)
			stroke.Rotation = -turn*side*45
			stroke.Active, stroke.Interactable, stroke.Selectable = false, false, false
			stroke.Parent = face
		end
	end
	face.Parent = stone
	stone.Parent = parent
end

-- Quest stamps share the road signs' 32-unit grid and passive hit behavior.
-- Keep the mission visible under a small status mark in the lower corner.
local mint=Color3.fromRGB(111,236,201)
local amber=colors.training
local rose=Color3.fromRGB(255,142,130)
local sky=Color3.fromRGB(128,201,255)
local blue=Color3.fromRGB(13,30,53)

function Emblems.quest(parent,id,state,x,y,size)
	if id=="training" then
		return emblem(parent,id,UDim2.fromOffset(x,y),UDim2.fromOffset(size,size),parent.ZIndex)
	end
	local tile=shape(parent,"QuestIcon_"..id,0,0,32,32,blue,.29)
	tile.AnchorPoint=Vector2.new(.5,.5)
	tile.Position=UDim2.fromOffset(x,y)
	tile.Size=UDim2.fromOffset(size,size)
	local function mark(name,cx,cy,w,h,tint,tilt,round)
		local p=shape(tile,name,cx-w/2,cy-h/2,w,h,tint,round or .18)
		p.Rotation=tilt or 0
	end
	local function disk(name,cx,cy,d,tint) mark(name,cx,cy,d,d,tint,0,.5) end
	local function figure(cx,cy,tint)
		mark("Shoulders",cx,cy+4,9,6,tint,0,.4)
		disk("Head",cx,cy-3,6,tint)
	end
	if id=="garden" then
		mark("Stem",15,20,2,12,mint,6)
		mark("Leaf",19,22,9,4,mint,-33,.48)
		for i=1,5 do
			local a=math.pi*2*i/5
			disk("Petal",15+5*math.sin(a),13-5*math.cos(a),7,rose)
		end
		disk("Pollen",15,13,6,amber)
	elseif id=="beach" then
		for i=1,2 do
			local cx,cy=7*i+5,i==1 and 18 or 12
			mark("Sole",cx,cy,6,8,ivory,18,.47)
			disk("Heel",cx-2,cy+6,4,ivory)
		end
		mark("Surf",21,22,11,2,sky,-27)
		mark("Foam",20,25,6,2,mint,-27)
	elseif id=="delivery" then
		mark("Handle",21,17,9,8,ivory,0,.48)
		mark("Inset",21,17,5,4,blue)
		mark("Cup",14,18,14,11,ivory,0,.35)
		mark("Coffee",14,14,12,3,amber)
		mark("Saucer",15,25,19,2,sky)
		for i=1,2 do mark("Steam",7+5*i,8,2,6,ivory,16) end
	elseif id=="sprint" then
		mark("Pole",8,16,2,21,amber)
		for i=0,3 do
			for j=0,2 do
				mark("Check",11+4*i,8+4*j,4,4,(i+j)%2==0 and ivory or sky,0,0)
			end
		end
		mark("Dash",17,22,9,2,mint,-10)
	elseif id=="nick" then
		disk("Ball",15,15,21,ivory)
		mark("Panel",15,15,7,7,ink,30,.3)
		for i=1,4 do
			local a=math.pi*.5*i
			disk("Stud",15+8*math.cos(a),15+8*math.sin(a),4,ink)
		end
	elseif id=="crowd" or id=="arena_assist" then
		figure(9,14,sky);figure(21,14,id=="crowd" and sky or mint)
		if id=="crowd" then figure(15,18,ivory)
		else mark("Link",15,23,13,3,amber,-15) end
	elseif id=="dodge" then
		for i=0,1 do
			for side=-1,1,2 do mark("Dash",10+9*i,15+4*side,12,4,i==0 and sky or ivory,-side*46) end
		end
	elseif id=="arena" then
		for side=-1,1,2 do
			mark("Blade",15+side*3,13,4,19,side>0 and ivory or sky,side*42)
			mark("Guard",15-side*4,21,9,3,amber,side*42)
		end
	else
		for i=0,2 do mark("Beam",14,10+5*i,18,3,i==1 and ivory or amber,-25) end
	end
	if state then
		disk("Status",26,26,12,state=="locked" and Color3.fromRGB(157,176,200) or state=="ready" and amber or mint)
		if state=="locked" then
			disk("Handle",26,25,5,ink);disk("Slot",26,25,2,ivory)
			mark("Lock",26,27,6,4,ink)
		elseif state=="active" then
			mark("Pointer",26,26,5,5,ink,45)
		else
			mark("Check",24,27,4,2,ink,45);mark("Check",28,26,6,2,ink,-50)
		end
	end
	return tile
end

function Emblems.fitTitle(label)
	local clamp=Instance.new("UITextSizeConstraint")
	clamp.MinTextSize=12;clamp.MaxTextSize=label.TextSize;clamp.Parent=label
	label.TextScaled=true
end

function Emblems.reward(label,coins)
	label.Font=Enum.Font.GothamBold
	label.TextXAlignment=Enum.TextXAlignment.Center
	label.BackgroundTransparency=.07
	label.BackgroundColor3=coins and Color3.fromRGB(74,52,33) or Color3.fromRGB(15,63,78)
	label.TextColor3=coins and amber or mint
	local edge=Instance.new("UICorner");edge.CornerRadius=UDim.new(0,7);edge.Parent=label
end

return Emblems
