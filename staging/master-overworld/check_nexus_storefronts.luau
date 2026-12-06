-- Server-side read-only probe for a disposable Master Overworld place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0)
local world=assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local nexus=assert(world.MasterOverworld:FindFirstChild("NexusCity"))
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={world}
params.RespectCanCollide=true

-- Matched compact desktop capture in build/nexus-storefront-native. Coordinates
-- use its 813 x 429 screenshot and vertical 70-degree camera field of view.
local function frontPoint(frame,size,x,y)
	return frame:PointToWorldSpace(Vector3.new(size.X*x,size.Y*y,-size.Z/2))
end

local function underStats(camera,frame,size)
	local scale=429/(2*math.tan(math.rad(70)/2))
	-- Sample the title glyph band, excluding the blank margins of the backing.
	for _,x in {-.30,-.20,-.10,0,.10,.20,.30} do
		for _,y in {-.24,0,.24} do
			local point=camera:PointToObjectSpace(frontPoint(frame,size,x,y))
			assert(point.Z<0,"Storefront title behind matched camera")
			local screenX=813/2-point.X*scale/point.Z
			local screenY=429/2+point.Y*scale/point.Z
			if screenX>20 and screenX<368 and screenY>175 and screenY<311 then
				return true
			end
		end
	end
	return false
end

local function intersectsSegment(frame,size,origin,target)
	local start=frame:PointToObjectSpace(origin)
	local direction=frame:VectorToObjectSpace(target-origin)
	local entry,exit=0,.999
	for _,axis in {"X","Y","Z"} do
		local half=size[axis]/2
		if math.abs(direction[axis])<1e-6 then
			if math.abs(start[axis])>half then return false end
		else
			local first=(-half-start[axis])/direction[axis]
			local last=(half-start[axis])/direction[axis]
			entry=math.max(entry,math.min(first,last))
			exit=math.min(exit,math.max(first,last))
			if entry>exit then return false end
		end
	end
	return true
end

local function crestBlocksService(eye,board,boxes)
	-- Rendered trim can occlude SurfaceGui text even while CanQuery is false.
	for _,box in boxes do
		for column=-7,7 do
			for _,y in {-.24,0,.24} do
				local target=frontPoint(board.CFrame,board.Size,column*.04,y)
				if intersectsSegment(box.CFrame,box.Size,eye,target) then return true end
			end
		end
	end
	return false
end

for _,spec in ipairs({
	{"BeamAtelier",-233,-215,"Style","GEAR & BEAM COLOR","Browse gear & color","Gold reference beam",1},
	{"ColourHouse",-315,-193,"Shop","PASSES & TIMED BOOSTS","Browse passes","Spectrum enamel sample",6},
}) do
	local name,x,z,tab,service,action,display,count=table.unpack(spec)
	local shop=assert(nexus:FindFirstChild(name))
	local desk=assert(shop:FindFirstChild("CounterTop"))
	local prompt=assert(desk:FindFirstChild(name.."Terminal"))
	assert(prompt:IsA("ProximityPrompt") and prompt.ActionText==action and prompt:GetAttribute("NexusTab")==tab)
	assert(prompt.Enabled and prompt.MaxActivationDistance==9 and prompt.HoldDuration==0 and not prompt.RequiresLineOfSight)
	assert((desk.Position-Vector3.new(x,36,z+4.6)).Magnitude<.01)
	local title=shop.SignRail:FindFirstChildOfClass("SurfaceGui")
	local expectedTitle=name=="BeamAtelier" and "BEAM ATELIER" or "COLOR HOUSE"
	assert(prompt.ObjectText==expectedTitle and title:FindFirstChildOfClass("TextLabel").Text==expectedTitle,
		name.." sign and counter must identify the same shop")
	local subtitle=shop["Service valance"]:FindFirstChildOfClass("SurfaceGui")
	assert(title.Face==Enum.NormalId.Front and not title.AlwaysOnTop and not subtitle.AlwaysOnTop)
	assert(subtitle:FindFirstChildOfClass("TextLabel").Text==service)
	assert(shop.SignRail.Size.X>=24 and shop.SignRail.CFrame.LookVector.Z<-.99)
	local street=Vector3.new(x,37.5,name=="BeamAtelier" and -247 or -229)
	local camera=CFrame.lookAt(street,Vector3.new(x,39.3,z-9.55))
	assert(not underStats(camera,shop.SignRail.CFrame,shop.SignRail.Size),name.." title intersects matched street stats")
	assert(underStats(camera,CFrame.new(x,41.3,z-9.55),Vector3.new(21,2.2,.5)),
		name.." former title must reproduce matched street HUD occlusion")
	if name=="BeamAtelier" then
		local crest={}
		for _,part in shop:GetChildren() do
			if part.Name=="Atelier pulse crest" or part.Name=="Atelier pulse mount" then
				assert(not part.CanQuery)
				table.insert(crest,part)
			end
		end
		assert(#crest==6,"Physical pulse display missing")
		local formerCrest={}
		for index,height in {.56,.94,1.45,.94,.56} do
			table.insert(formerCrest,{
				CFrame=CFrame.new(x+(index-3)*1.64,32+10.49+height/2,z-8.78),
				Size=Vector3.new(.65,height,.49),
			})
		end
		for _,eye in {street,Vector3.new(-245,37.5,-245)} do
			local serviceBoard=shop["Service valance"]
			assert(not crestBlocksService(eye,serviceBoard,crest),"Atelier pulse display occludes service lettering")
			assert(crestBlocksService(eye,serviceBoard,formerCrest),"Former crest must reproduce service occlusion")
		end
	end

	local displays=0
	for _,part in ipairs(shop:GetChildren()) do
		if part.Name==display then
			displays+=1
			assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
		end
	end
	assert(displays==count,"Meaningful display fixture missing")
	for _,h in {33,35,37.1,38.5} do
		local from=Vector3.new(x,h,z-12)
		assert(not workspace:Raycast(from,Vector3.new(0,0,14.6),params),"Storefront center walk is obstructed")
	end
	for _,point in {{-16,32},{-11,32.3},{-2,32.6}} do
		local hit=workspace:Raycast(Vector3.new(x,38,z+point[1]),Vector3.new(0,-8,0),params)
		assert(hit and math.abs(hit.Position.Y-point[2])<.11,"Storefront approach or floor moved")
	end
end
print("PASS both storefront services, prompt contracts, merchandise, approach clearances and matched sign sightlines")
