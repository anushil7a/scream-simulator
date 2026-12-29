-- Run from the checkout with lune run tests/lune/route_emblems.luau.
-- Real stencils and projection inputs with Lune datatypes. No GUI rendering.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local emblems = luau.load(fs.readFile("src/ReplicatedStorage/Shared/RouteEmblems.luau"), {environment=rb})()
local v, u = rb.Vector3.new, rb.UDim2
local map = rb.Instance.new("Frame")
map.ZIndex = 1
local function project(x,z)
	return u.fromScale((x+600)/968, (z+536)/1072)
end
local training, gate = v(-420,35,-400), v(-286,35,-260)
emblems.map({map=map}, {Project=project}, gate, {position=training})
for _, spec in {{"training",training,12}, {"hall_portal",gate,19}} do
	local id, point, offset = table.unpack(spec)
	local name = "Route_" .. id
	local pin = map[name]
	assert(pin.Position == project(point.X,point.Z)+u.fromOffset(offset,0))
	assert(pin.ZIndex < 5 and pin.Size == u.fromOffset(17,17))
	local card = rb.Instance.new("Frame")
	local label = rb.Instance.new("TextLabel")
	label.Position, label.Size = u.fromOffset(14,8), u.new(1,-160,0,44)
	label.TextSize, label.ZIndex = 14, 1
	emblems.card(card,label,id)
	assert(label.Position.X.Offset==46 and label.Size.X.Offset==-192)
	assert(label.TextScaled and label:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize==10)
	local world = rb.Instance.new("Folder")
	local heading = id=="training" and v(-1,0,0) or v(1,0,0)
	emblems.inlay(world,id,point,heading,5.2)
	local stone = world["Inlay_"..id]
	assert(stone.Anchored and not stone.CanCollide and not stone.CanTouch and not stone.CanQuery)
	assert(stone.CFrame.UpVector==heading and -stone.CFrame.LookVector==rb.Vector3.yAxis)
	local face = stone.RouteEnamel
	assert(not face.Active and not face.AlwaysOnTop and face.Face==rb.Enum.NormalId.Back)
	local glyph = face[name]
	if id=="training" then assert(glyph.ThumbSeam.Rotation==-27 and glyph.KnuckleSeam.BackgroundColor3==glyph.Enamel.BackgroundColor3) end
	assert(glyph:FindFirstChild(id=="training" and "Thumb" or "Arch4"))
	local fork = rb.Instance.new("Folder")
	emblems.inlay(fork,id,point,v(0,0,-1),5.2,heading.X)
	local surface = fork["Inlay_"..id].RouteEnamel
	local turns = 0
	for _,stroke in surface:GetChildren() do
		if stroke.Name=="Turn" then
			turns += 1
			local dx = stroke.Position.X.Offset-surface.CanvasSize.X/2
			assert(dx*heading.X>0 and math.abs(stroke.Rotation)==45)
		end
	end
	assert(turns==2)
	for _,copy in {card[name],pin, glyph} do
		assert(not copy.Active and not copy.Interactable and not copy.Selectable)
		for _,shape in glyph:GetChildren() do
			if shape:IsA("Frame") then
				local match = copy[shape.Name]
				assert(match.Size==shape.Size and match.Position==shape.Position)
				assert(match.BackgroundColor3==shape.BackgroundColor3)
			end
		end
	end
end
local solo = rb.Instance.new("Frame")
solo.ZIndex=1
emblems.map({map=solo},{Project=project},nil,{position=training})
assert(solo.Route_training and not solo:FindFirstChild("Route_hall_portal"))
local signatures={}
for _,id in {"training","garden","beach","delivery","sprint","arena","arena_assist","nick","crowd","dodge","practice_beams"} do
	for _,state in {"locked","active","ready","done"} do
		local stamp=emblems.quest(solo,id,state,27,20,28)
		assert(stamp.Position==u.fromOffset(27,20) and stamp.Size==u.fromOffset(28,28))
		local signature=""
		for _,part in stamp:GetDescendants() do
			if part:IsA("Frame") then
				assert(not part.Active and not part.Interactable and not part.Selectable)
				signature..=part.Name
			end
		end
		if id~="training" then
			assert(stamp.Status and (stamp:FindFirstChild("Lock")~=nil)==(state=="locked"))
		end
		if state=="active" then assert(not signatures[signature]);signatures[signature]=id end
		stamp:Destroy()
	end
end
local xp,coins=rb.Instance.new("TextLabel"),rb.Instance.new("TextLabel")
emblems.reward(xp,false);emblems.reward(coins,true)
assert(xp.BackgroundColor3~=coins.BackgroundColor3 and xp.TextColor3~=coins.TextColor3)
xp.TextSize=16;emblems.fitTitle(xp)
assert(xp.TextScaled and xp:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize==12)
print("PASS 11 passive quest stamps, four states, XP/coin contrast and bounded title size")
print("PASS upright, nonblocking training and Hall inlays, card stencils, projected map pins and solo fallback")
