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

return Emblems
