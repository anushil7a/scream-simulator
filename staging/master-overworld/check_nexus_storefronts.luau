-- Server-side read-only probe for a disposable Master Overworld place.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0,"Run in the disposable Overworld rehearsal")
local world=assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local nexus=assert(world.MasterOverworld:FindFirstChild("NexusCity"))
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={world}
params.RespectCanCollide=true

local exchange = assert(nexus:FindFirstChild("QuestExchange"))
local sheets=0
for _,p in exchange:GetChildren() do
	if p.Name=="Dispatch sheet" then
		assert(not p.CanCollide and not p.CanQuery and p.Anchored,"Storefront trim must be anchored and nonphysical")
		sheets+=1
	end
end
assert(exchange:FindFirstChild("Dispatch frame") and sheets==5,"Quest board incomplete")
local rail = exchange.SignRail
local light = exchange.EaveLight
assert(rail.Position.Z+rail.Size.Z/2 >= exchange.Canopy.Position.Z-exchange.Canopy.Size.Z/2,
	"Quest sign floats in front of the roof")
assert(light.Position.Y+light.Size.Y/2 >= rail.Position.Y-rail.Size.Y/2,
	"Quest light strip is detached")
local desk=exchange.CounterTop
local terminal=assert(exchange.Attendant.Head:FindFirstChildOfClass("ProximityPrompt"))
assert(terminal:GetAttribute("NexusTab")=="Quests" and terminal.Enabled,"Quest terminal must open the Quests tab")
local start=desk.Position+Vector3.new(0,0,-15)
assert(workspace:Blockcast(CFrame.new(start),Vector3.new(3,3,2),Vector3.new(0,0,10),params)==nil,
	"Quest counter approach obstructed")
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
	{"BeamAtelier",-233,-215,"Screams","BEAMS & UNLOCKS","Browse beams","Gold reference beam",1},
	{"ColourHouse",-315,-193,"Style","GEAR & BEAM COLOR","Browse gear & color","Spectrum enamel sample",6},
}) do
	local name,x,z,tab,service,action,display,count=table.unpack(spec)
	local shop=assert(nexus:FindFirstChild(name))
	local desk=assert(shop:FindFirstChild("CounterTop"))
	local prompt=assert(shop.Attendant.Head:FindFirstChild(name.."Terminal"))
	assert(prompt:IsA("ProximityPrompt") and prompt.ActionText==action and prompt:GetAttribute("NexusTab")==tab,"Service desk prompt points to the wrong action or tab")
	assert(prompt.Enabled and prompt.MaxActivationDistance==9 and prompt.HoldDuration==0 and not prompt.RequiresLineOfSight,"Service desk prompt activation changed")
	assert((desk.Position-Vector3.new(x,36,z+4.6)).Magnitude<.01,"Service desk moved off its approach")
	local title=shop.SignRail:FindFirstChildOfClass("SurfaceGui")
	local expectedTitle=name=="BeamAtelier" and "BEAM ATELIER" or "COLOR HOUSE"
	assert(prompt.ObjectText==expectedTitle and title:FindFirstChildOfClass("TextLabel").Text==expectedTitle,
		name.." sign and counter must identify the same shop")
	local subtitle=shop["Service valance"]:FindFirstChildOfClass("SurfaceGui")
	assert(title.Face==Enum.NormalId.Front and not title.AlwaysOnTop and not subtitle.AlwaysOnTop,"Shop signs must face the approach and respect occlusion")
	assert(subtitle:FindFirstChildOfClass("TextLabel").Text==service,"Shop subtitle names the wrong service")
	assert(shop.SignRail.Size.X>=24 and shop.SignRail.CFrame.LookVector.Z<-.99,"Shop sign rail is too short or faces away from the approach")
	local street=Vector3.new(x,37.5,name=="BeamAtelier" and -247 or -229)
	local camera=CFrame.lookAt(street,Vector3.new(x,39.3,z-9.55))
	assert(not underStats(camera,shop.SignRail.CFrame,shop.SignRail.Size),name.." title intersects matched street stats")
	assert(underStats(camera,CFrame.new(x,41.3,z-9.55),Vector3.new(21,2.2,.5)),
		name.." former title must reproduce matched street HUD occlusion")
	if name=="BeamAtelier" then
		local crest={}
		for _,part in shop:GetChildren() do
			if part.Name=="Atelier pulse crest" or part.Name=="Atelier pulse mount" then
				assert(not part.CanQuery,"Decorative shop trim intercepts spatial queries")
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
			assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery,"Decorative frontage changes physics or spatial queries")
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
for name, spec in {BeamAtelier={-233,-215,"Screams","Beam technician"},ColourHouse={-315,-193,"Style","Color stylist"},QuestExchange={-366,-190,"Quests","Quest dispatcher"}} do
	local shop=nexus[name]
	local attendant=assert(shop.Attendant,"Service attendant missing")
	assert(attendant:GetAttribute("Role")==spec[4] and attendant.PrimaryPart==attendant.Torso,"Attendant role or pose root changed")
	local caret=attendant.Head
	local prompt=assert(caret:FindFirstChildOfClass("ProximityPrompt"))
	assert(prompt:GetAttribute("NexusTab")==spec[3] and caret.CFrame.LookVector.Z<-.99,"Service prompt tab or caret direction changed")
	assert((caret.Position-Vector3.new(spec[1],38.18,spec[2]+7.08)).Magnitude<.01,"Attendant misplaced")
	local prompts,bodyParts=0,0
	for _,node in shop:GetDescendants() do
		if node:IsA("ProximityPrompt") then prompts+=1 end
	end
	for _,node in attendant:GetChildren() do
		if node:IsA("BasePart") then
			bodyParts+=1
			assert(node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch,"Attendant obstructs shop or combat")
			if node.Name=="Boot" then assert(math.abs(node.Position.Y-node.Size.Y/2-shop.Riser.Position.Y-shop.Riser.Size.Y/2)<.01,"Attendant feet float or clip") end
		end
	end
	assert(prompts==1 and bodyParts>=25,"Shop needs exactly one detailed attendant prompt")
	local approach=Vector3.new(spec[1],35.6,spec[2]-.5)
	assert((caret.Position-approach).Magnitude<=prompt.MaxActivationDistance,"Attendant prompt out of reach from counter approach")
end
for name, floors in {BeamAtelier=3,ColourHouse=2,QuestExchange=1} do
	local mullions, slabs = 0, 0
	for _,part in nexus[name]:GetChildren() do
		if part.Name=="Center mullion" then
			mullions+=1
			assert(not part.CanCollide and not part.CanQuery and not part.CanTouch,"Decorative mullion changes physics or spatial queries")
		elseif part.Name=="Balcony" then
			slabs+=1
			assert(part.CanCollide and part.Size.Y==.5,"Balcony slab lost its walkable section")
		end
		assert(part.Name~="BalconyLip" and part.Name~="Mullion","Retired balcony trim returned")
	end
	assert(mullions==floors and slabs==floors,"Balcony floors, mullions and slabs disagree")
end
print("PASS both storefront services, prompt contracts, merchandise, approach clearances and matched sign sightlines")
local finish=world.Map10Finishing.North
for _,part in finish:GetChildren() do
	assert(not part.Name:match("^NorthFountainRim"),"Superseded segmented basin trim")
	assert(not part.Name:match("^NorthMosaicDiamond"),"Superseded fountain paving chips")
	assert(not part.Name:match("^NorthFountainPavingSpoke"),"Superseded paving spokes")
	assert(part.Name~="NorthFountainCrown","Superseded fountain crown")
end

local sculpture=assert(nexus:FindFirstChild("AcademyResonator"))
local spokes=0
for _,part in sculpture:GetChildren() do
	assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery,"Resonator spoke changes physics or spatial queries")
	if part.Name=="Resonator arm" then spokes+=1 end
end
assert(spokes==4,"Expected four resonator spokes")
local crystal=assert(sculpture:FindFirstChild("Resonator crystal"))
local facets=0
local coveredQuadrants={}
for _,part in sculpture:GetChildren() do
	if part.Name=="Crystal facet" then
		facets+=1
		assert(part:IsA("CornerWedgePart"))
		local tip=part.CFrame*Vector3.new(part.Size.X/2,part.Size.Y/2,-part.Size.Z/2)
		assert((tip-Vector3.new(crystal.Position.X,50,crystal.Position.Z)).Magnitude<.001,"Crystal facets no longer meet at the apex")
		assert(math.abs(part.Position.Y-part.Size.Y/2-(crystal.Position.Y+crystal.Size.Y/2))<.001,"Crystal facet detached from the body")
		assert(part.Size.X*2==crystal.Size.X and part.Size.Z*2==crystal.Size.Z,"Crystal facet extends beyond its quadrant")
		local localCenter=crystal.CFrame:PointToObjectSpace(part.Position)
		assert(math.abs(math.abs(localCenter.X)-crystal.Size.X/4)<.001,"Crystal facet misses its quarter-width seat")
		assert(math.abs(math.abs(localCenter.Z)-crystal.Size.Z/4)<.001,"Crystal facet misses its quarter-depth seat")
		assert(math.abs(part.CFrame.RightVector:Dot(crystal.CFrame.RightVector))>.999
			or math.abs(part.CFrame.RightVector:Dot(crystal.CFrame.ZVector))>.999,"Crystal facet facing changed")
		local quadrant=(localCenter.X>0 and 2 or 0)+(localCenter.Z>0 and 1 or 0)
		assert(not coveredQuadrants[quadrant],"Crystal facet footprints must not overlap")
		coveredQuadrants[quadrant]=true
	end
end
assert(facets==4,"Four crystal facets must meet at the point")
local basin=world.FountainBasin
local coping=sculpture["Limestone coping"]
assert(coping.Shape==Enum.PartType.Cylinder and not coping.CastShadow and coping.Size.Y==basin.Size.Y,"Limestone coping shape, shade or diameter changed")
assert(coping.Position.X==basin.Position.X and coping.Position.Z==basin.Position.Z,"Limestone coping moved away from the basin")
local mosaic=world.Map10Finishing.Landmark.LandmarkMosaicField
assert(mosaic.Position.X==basin.Position.X and mosaic.Position.Z==basin.Position.Z and mosaic.Size.Y>basin.Size.Y,"Court mosaic no longer surrounds the basin")
local fieldY=mosaic.Position.Y+mosaic.Size.X/2
local inlays=0
for _,p in sculpture:GetChildren() do
	if p.Name=="Wave inlay" then
		inlays+=1
		local radius=(p.Position-mosaic.Position).Magnitude
		assert(math.abs(p.Position.Y-p.Size.Y/2-fieldY)<.01 and radius-p.Size.Z/2>basin.Size.Y/2
			and radius+p.Size.Z/2<mosaic.Size.Y/2,"Inlay outside fountain paving")
	end
end
assert(inlays==24,"Missing equalizer inlays")
local crown=sculpture["Bowl crown"]
local bowl=world.FountainBowl
local water=world.Map10Finishing.North.NorthFountainUpperWater
local top=crown.Position.Y+crown.Size.X/2
assert(top>bowl.Position.Y+bowl.Size.X/2+.04 and top-crown.Size.X<bowl.Position.Y+bowl.Size.X/2,
	"Bowl crown must meet the original stonework")
assert(water.Transparency==1 and not water.CastShadow and not water.CanCollide,"Visible substitute upper water disc")
local foot=sculpture["Pool footing"]
assert(math.abs(foot.Position.Y-foot.Size.X/2-fieldY)<.03 and foot.Size.Y>basin.Size.Y,"Detached fountain footing")
assert(not nexus:FindFirstChild("Medallion border",true) and not nexus:FindFirstChild("Medallion paving",true),
	"Extra discs would sit underneath the existing mosaic")
assert(basin.CanCollide and basin.Position==Vector3.new(-300,33,-300) and basin.Size==Vector3.new(2,38,38),"Original basin geometry or collision changed")
assert(not world.FountainWater.CanCollide and world.FountainWater.Size==Vector3.new(.2,32,32),"Water anchor size or collision changed")
do
	local probe=RaycastParams.new()
	probe.FilterType=Enum.RaycastFilterType.Include
	probe.FilterDescendantsInstances={workspace.Terrain}
	probe.IgnoreWater=false
	local function sample(position)
		local from=Vector3.new(position.X,38,position.Z)
		return workspace:Raycast(from,Vector3.new(0,-6,0),probe)
	end
	local caps=0
	for _,p in nexus.AcademySpillways:GetChildren() do
		if p.Name~="Upper coping" then continue end
		caps+=1
		local radial=Vector3.new(p.Position.X+300,0,p.Position.Z+300).Unit
		local hit=workspace:Raycast(bowl.Position+radial*4+Vector3.new(0,6,0),Vector3.new(0,-6,0),probe)
		assert(hit and hit.Material==Enum.Material.Water and hit.Position.Y>top+.18
			and hit.Position.Y<p.Position.Y+p.Size.Y/2+.04,"Missing upper water or overtopped rim")
		assert(p.CanCollide and p.CanQuery and not p.CanTouch and math.abs(p.Position.Y-p.Size.Y/2-41)<.01,
			"Upper coping detached")
		assert(not workspace:Raycast(bowl.Position+radial*10+Vector3.new(0,6,0),Vector3.new(0,-8,0),probe),
			"Leak outside upper spillways")
	end
	assert(caps==12,"Missing upper pool stonework")
	local air=workspace.Terrain:ReadVoxelChannels(Region3.new(Vector3.new(-308,36,-308),
		Vector3.new(-292,40,-292)),4,{"LiquidOccupancy"}).LiquidOccupancy
	for x=1,4 do
		for z=1,4 do
			if x==2 or x==3 or z==2 or z==3 then
				assert(air[x][1][z]==0,"Upper water merged into basin through pedestal")
			else
				assert(air[x][1][z]>.95,"Spillway missing native liquid column")
			end
		end
	end
	local lining=world.FountainWater
	assert(lining.Material==Enum.Material.Glass and math.abs(lining.Transparency-.2)<.0001
		and math.abs(lining.Reflectance-.12)<.0001 and not lining.CastShadow and not lining.CanQuery and not lining.CanTouch
		and not nexus.AcademySpillways:FindFirstChild("Wetted spillway channel"),"Wrong basin lining")
	local streams=0
	for _,arc in nexus.AcademySpillways:GetDescendants() do
		if not arc:IsA("Beam") then continue end
		assert(arc.Attachment0.Parent.Name=="Limestone spillway" and arc.Attachment1.Parent.Name=="Water landing ripple"
			and arc.CurveSize0>0 and arc.CurveSize1>0 and arc.Segments==12 and arc.FaceCamera,"Detached or straight fountain arc")
		streams+=1
	end
	assert(streams==4 and not bowl:FindFirstChildOfClass("Beam"),"Expected four working arcs without duplicate streams")
	local floorY=lining.Position.Y+lining.Size.X/2
	local landings,blocks=0,0
	for _,p in nexus.AcademySpillways:GetChildren() do
		if p.Name=="Water landing ripple" then
			local hit=sample(p.Position)
			assert(hit and hit.Material==Enum.Material.Water and hit.Position.Y>floorY+.15
				and hit.Position.Y<=36.1,"Spillway must reach shallow exposed terrain water")
			assert(math.abs(hit.Position.Y-p.Position.Y)<.18,"Detached splash")
			landings+=1
		elseif p.Name=="Basin coping" then
			assert(p.CanCollide and not p.CanTouch and p.CanQuery,"Feet sink into the raised rim")
			assert(p.Position.Y+p.Size.Y/2<36 and math.abs(p.Position.Y-p.Size.Y/2-34)<.01,"Basin rim must sit flush on its foundation")
			local radial=Vector3.new(p.Position.X+300,0,p.Position.Z+300).Unit
			local inner=sample(basin.Position+radial*13)
			assert(inner and inner.Material==Enum.Material.Water and inner.Position.Y>floorY+.15
				and inner.Position.Y<p.Position.Y+p.Size.Y/2,"Basin empty or overtopped")
			assert(not sample(basin.Position+radial*19.2),"Fountain leaked onto plaza")
			blocks+=1
		end
	end
	assert(blocks==32 and landings==4,"Broken basin enclosure")
end
print("PASS resonator silhouette, decor collision flags and fountain basin and water extents")

-- The two listening gardens sit outside the mosaic and leave the training and arrival lanes open.
local V=Vector3.new
local stage=world.MasterOverworld
-- Leave a clear skyline and retain the original nonphysical plaza finishes.
do
	local excluded={
		["Festival garland"]=true,["Festival mast"]=true,["Festival pennant"]=true,
		["Tension line"]=true,["Banner spar"]=true,["Woven panel"]=true,["Banner hem"]=true,
		["Rhythm embroidery"]=true,["Court valance"]=true,["Gilt hem"]=true,["Festival rail"]=true,
		Bunting=true,["Woven pennant"]=true,["Anthem standard"]=true,["Pennant point"]=true,
		["Pitch fork"]=true,["Fork bridge"]=true,FestivalString=true,FestivalPennant=true,
	}
	local masts,lenses=0,0
	for _,p in world:GetDescendants() do
		assert(not excluded[p.Name],"Unexpected hanging decoration: "..p:GetFullName())
		if p.Name=="Floodlight mast" then
			assert(p.Anchored and p.CanCollide and p.CanQuery,"Floodlight mast lost physical support or query flags")
			masts+=1
		elseif p.Name=="Floodlight lens" then
			assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,"Floodlight lens changes physics or spatial queries")
			lenses+=1
		end
	end
	assert(masts==4 and lenses==4,"Arena light mounts missing")
	local count,flowers,beats=0,0,0
	for _,name in {"Plaza paving","West garden planting","East garden planting","Plaza lantern"} do
		local model=assert(nexus:FindFirstChild(name),name)
		assert(model.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,"Plaza sections must stream together")
		for _,p in model:GetChildren() do
			assert(p:IsA("BasePart") and p.Anchored and not (p.CanCollide or p.CanTouch or p.CanQuery),
				"Interactive plaza decoration: "..p.Name)
			assert(p.Material~=Enum.Material.Neon and #p:GetChildren()==0,"Unexpected plaza effect")
			count+=1
			local at=p.CFrame.Position
			if name=="Plaza paving" then
				assert(at.Y>32 and at.Y<32.35 and not p.CastShadow,"Paving above guide markings")
				if p.Name=="Beat stone" then
					assert(math.abs((at-V(-300,at.Y,-300)).Magnitude-26.8)<.02 and at.Y>32.28,"Beat stone left the raised plaza ring")
					beats+=1
				end
			elseif p.Name=="Fire lily" then
				local soil=stage[name:match("^(%w+)").." listening garden"].Underplanting
				local offset=soil.CFrame:PointToObjectSpace(at)
				assert(math.abs(offset.X)<soil.Size.X/2 and math.abs(offset.Z)<soil.Size.Z/2,"Flower outside bed")
				flowers+=1
			end
		end
	end
	assert(flowers==12 and beats==8 and count<=72,"Plaza detail or budget regression")
	print("PASS plaza sightlines, planting and nonphysical art budget",count)
end
local forum=nexus.NexusForum
for _,board in {forum.Header,forum.RankingBoard} do
	local sides={}
	for _,gui in board:GetChildren() do
		if gui:IsA("SurfaceGui") then sides[gui.Face]=gui.TextLabel.Text end
	end
	assert(sides[Enum.NormalId.Front] and sides[Enum.NormalId.Front]==sides[Enum.NormalId.Back],"South forum readout missing or stale")
end
for shop,detail in {QuestExchange="Dispatch seal",ColourHouse="Spectrum relief",BeamAtelier="Vinyl relief"} do
	local lot=nexus[shop]
	local cap=lot["Gallery transom"]
	assert(math.abs(cap.Position.Y-cap.Size.Y/2-lot.BackWall.Position.Y-lot.BackWall.Size.Y/2)<.01
		and math.abs(cap.Position.Y+cap.Size.Y/2-lot.Canopy.Position.Y+lot.Canopy.Size.Y/2)<.01,"Open canopy seam")
	assert(lot:FindFirstChild(detail),"South display missing")
	for _,item in lot:GetChildren() do
		if item.Name==detail or item==cap or item.Name=="Side louver" or item.Name=="Gallery rail" then
			assert(item.Anchored and not item.CanCollide and not item.CanQuery and not item.CanTouch,"Interactive gallery trim")
		end
	end
end
local fixed={}
for _,p in world:GetDescendants() do
	if p:IsA("BasePart") and p.Anchored and p.CanCollide and math.abs(p.Position.X+300)<120
		and math.abs(p.Position.Z+300)<175 and p.Position.Y>=32 then table.insert(fixed,p) end
end
local lanes=RaycastParams.new()
lanes.FilterType=Enum.RaycastFilterType.Include
lanes.FilterDescendantsInstances=fixed
lanes.RespectCanCollide=true
local starts=OverlapParams.new()
starts.FilterType=Enum.RaycastFilterType.Include
starts.FilterDescendantsInstances=fixed
starts.RespectCanCollide=true
local function checkFans(garden,soil)
	local leaves=0
	for _,item in garden:GetChildren() do
		if item.Name=="Sword leaf" then
			leaves+=1
			local root=soil.CFrame:PointToObjectSpace(item.CFrame*V(0,-item.Size.Y/2,item.Size.Z/2))
			assert(root.Y<soil.Size.Y/2 and root.Y>-.2 and math.abs(root.X)+item.Size.Z<soil.Size.X/2
				and math.abs(root.Z)+item.Size.Z<soil.Size.Z/2 and not item.CanCollide,"Leaf outside bed")
		end
	end
	assert(leaves==14,"Garden underplanting incomplete")
end
local plateau=world.AcademyPlateau0
local ground=RaycastParams.new()
ground.FilterType=Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances={plateau}
for _,strip in stage["Nexus record walk"]:GetChildren() do
	assert(strip.Anchored and not strip.CanCollide and not strip.CanQuery and not strip.CanTouch,"Listening garden strip changes physics or spatial queries")
	assert(math.abs(strip.Position.Y-strip.Size.Y/2-32)<.01,"Promenade above plateau")
end
for _,side in {"West","East","West promenade","Center promenade","East promenade"} do
	local garden=assert(stage:FindFirstChild(side.." listening garden"),side.." garden missing")
	local bed=assert(garden:FindFirstChild("Jade bed"))
	local soil=assert(garden:FindFirstChild("Underplanting"))
	local tree=assert(garden:FindFirstChild("Shade tree"))
	assert(tree:FindFirstChild("Pine trunk base").CanCollide and tree:FindFirstChild("Crown"),"Pine needs a solid trunk base and a crown")
	local sink=soil.Position.Y+soil.Size.Y/2-tree:GetPivot().Y
	assert(sink>.25 and sink<.5,"Tree root not bedded")
	checkFans(garden,soil)
	for _,foot in {bed,garden["Seat plinth"]} do
		assert(foot.CanCollide and foot.CanQuery,"Garden bed or seat footing lost collision or query")
		for _,x in {-1,1} do for _,z in {-1,1} do
			local corner=foot.CFrame*V(x*foot.Size.X/2,-foot.Size.Y/2,z*foot.Size.Z/2)
			local hit=workspace:Raycast(corner+V(0,1,0),V(0,-2,0),ground)
			assert(hit and (corner-hit.Position).Magnitude<.02,"Garden not grounded")
			assert((corner-V(-300,32,-300)).Magnitude>35,"Garden overlaps mosaic")
		end end
	end
	local seat=garden["Cedar bench"]
	assert(seat.CanCollide and math.abs(seat.Position.Y-seat.Size.Y/2-32-garden["Seat plinth"].Size.Y)<.01,"Seat unsupported")
	local outward=(seat.Position.X>bed.Position.X) and 1 or -1
	assert(not workspace:Blockcast(seat.CFrame*CFrame.new(0,2,outward*8),V(3,3,1),
		seat.CFrame.ZVector*(-outward*6),lanes),"Seat approach blocked")
end
for _,line in {
	{-390,-161,-210,-161}, {-341,-161,-341,-253}, {-291,-161,-291,-253},
	{-365,-260,-278,-260}, {-300,-260,-359,-294},
	{-337,-290,-337,-352}, {-263,-290,-263,-352}, {-334,-300,-375,-300}, {-266,-300,-225,-300},
} do
	local a,b=V(line[1],35,line[2]),V(line[3],35,line[4])
	local size=V(3,4,3)
	assert(#workspace:GetPartBoundsInBox(CFrame.new(a),size,starts)==0,"Nexus lane start blocked")
	local hit=workspace:Blockcast(CFrame.new(a),size,b-a,lanes)
	assert(not hit,"Nexus lane blocked by "..tostring(hit and hit.Instance))
end
print("PASS listening gardens, planted roots, seats, foundations and nine lanes")

-- Both sloped routes join the deck and the old western stands, outside garden combat.
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local terrace=assert(stage:FindFirstChild("Nexus cascade terrace"))
local function floorAt(x,y,z)
	local hit=workspace:Raycast(V(x,y+6,z),V(0,-8,0),params)
	assert(hit and math.abs(hit.Position.Y-y)<.05,("Route grade or headroom changed at %g,%g"):format(x,z))
end
for _,side in {-1,1} do
	for _,z in {-91,-86,-81} do
		for offset=0,88 do
			local x=-341+side*offset
			local run=side==1 and 56 or 66
			floorAt(x,32*math.clamp((20+run-offset)/run,0,1),z)
			assert(not layout.InGardenPvpXZ(x,z),"Promenade entered PvP")
		end
	end
end
local roads=stage["Nexus record walk"]
for _,road in layout.NexusWalks do
	local match=false
	for _,part in roads:GetChildren() do
		if (part.Position-V(road.x,32.04,road.z)).Magnitude<.01 and (part.Size-V(road.width,.08,road.depth)).Magnitude<.01 then
			match=true
			break
		end
	end
	assert(match and table.find(layout.MapRoads,road),"Unmapped paving: "..road.name)
	for _,dx in {-.48,0,.48} do for _,dz in {-.48,0,.48} do
		floorAt(road.x+dx*road.width,32,road.z+dz*road.depth)
	end end
end
local groves=0
for _,grove in stage:GetChildren() do
	if grove.Name~="Promenade grove" then continue end
	groves+=1
	local bed=grove["Grove bed"]
	local soil=grove["Grove soil"]
	for _,sx in {-1,1} do for _,sz in {-1,1} do
		local corner=bed.CFrame*V(sx*bed.Size.X/2,-bed.Size.Y/2,sz*bed.Size.Z/2)
		local hit=workspace:Raycast(corner+V(0,1,0),V(0,-2,0),ground)
		assert(hit and (corner-hit.Position).Magnitude<.02,"Grove overhang")
	end end
	for _,plant in {grove["Promenade pine"],grove.CivicShrubs} do
		local sink=soil.Position.Y+soil.Size.Y/2-plant:GetPivot().Y
		assert(sink>0 and sink<.2,"Floating promenade planting")
	end
end
assert(groves==6,"Expected six planted groves")
local flows=0
for _,piece in terrace:GetChildren() do
	if piece.Name=="Foaming lip" then
		flows+=1
		local drops=piece:FindFirstChildOfClass("ParticleEmitter")
		assert(drops and drops.Enabled and drops.EmissionDirection==Enum.NormalId.Bottom,"Listening garden droplets must fall downward")
		local t=drops.Lifetime.Max
		local stop=piece.Position.Y-drops.Speed.Max*t+drops.Acceleration.Y*t*t/2
		assert(math.abs(stop-1.68)<.02,"Water falls past catch pool")
	end
end
assert(flows==3,"Expected three listening garden flows")
print("PASS terrace grade, promenade paving, groves and foam")

-- Ground-level roads share the exact rectangles used by both maps.
local walk=stage["Anthem walk"]
assert(#layout.CourtWalks==6,"Expected six configured court walks")
for _,road in layout.CourtWalks do
	local p=walk[road.name]
	assert(table.find(layout.MapRoads,road) and p.Anchored and not p.CanCollide and not p.CanQuery
		and (p.Position-V(road.x,.05,road.z)).Magnitude<.01
		and (p.Size-V(road.width,.1,road.depth)).Magnitude<.01,"Court map drift: "..road.name)
	-- Sweep along the long dimension, including the whole turning pocket.
	local alongX=road.width>road.depth
	local delta=alongX and V(road.width-.4,0,0) or V(0,0,road.depth-.4)
	local size=alongX and V(.2,9,road.depth-.4) or V(road.width-.4,9,.2)
	for _,dir in {-1,1} do
		local hit=workspace:Blockcast(CFrame.new(road.x,5,road.z)-delta*(dir/2),size,delta*dir,params)
		assert(not hit,road.name.." blocked by "..tostring(hit and hit.Instance))
	end
	for _,dx in {-.47,0,.47} do for _,dz in {-.47,0,.47} do
		local x,z=road.x+dx*road.width,road.z+dz*road.depth
		floorAt(x,0,z)
		assert(not layout.InGardenPvpXZ(x,z),"Court entered PvP")
	end end
end
local beds=0
local overlap=OverlapParams.new()
overlap.RespectCanCollide=true
for _,g in stage:GetChildren() do
	if g.Name~="Anthem grove" then continue end
	beds+=1
	local bed=g.Bed
	overlap.FilterDescendantsInstances={g}
	for _,p in workspace:GetPartBoundsInBox(bed.CFrame,bed.Size-V(.05,.05,.05),overlap) do
		assert(not p:IsDescendantOf(world),"Bed overlaps "..p.Name)
	end
	assert(math.abs(bed.Position.Y-bed.Size.Y/2)<.01,"Floating bed")
	local depth=g.Soil.Position.Y+g.Soil.Size.Y/2-g["Court pine"]:GetPivot().Y
	assert(depth>0 and depth<.2,"Floating court planting")
	checkFans(g,g.Soil)
end
assert(beds==6 and stage["Harbor bandstand"].Stage.CanCollide,"Missing planted beds or bandstand collision")
print("PASS six mapped court lanes, 54 grade points and six planted beds")

-- Default Nexus arrival in the 1179 x 819 tablet viewport with the map expanded.
local spawnEye=Vector3.new(-299.8766,40.5376,-247.9584)
local camera=CFrame.lookAt(spawnEye,spawnEye+Vector3.new(0,-.258819,-.965926))
local function rightEdge(frame,size)
	local right=-math.huge
	for _,x in {-1,1} do
		for _,y in {-1,1} do
			for _,z in {-1,1} do
				local point=camera:PointToObjectSpace(frame*Vector3.new(x*size.X/2,y*size.Y/2,z*size.Z/2))
				assert(point.Z<0,"Target sign corner sits behind the camera")
				right=math.max(right,1179/2+point.X*819/(-2*point.Z*math.tan(math.rad(35))))
			end
		end
	end
	return right
end
local rookie=finish.NorthRookieDirection
local city=finish.NorthAcademyMarquee
assert(rightEdge(rookie.CFrame,rookie.Size)<=1005-6,"Training direction no longer clears the expanded map")
local previous=CFrame.new(-285.2,40.72,-277)*rookie.CFrame.Rotation
assert(rightEdge(previous,rookie.Size)>1005,"Old board should reproduce the covered direction")
-- The standalone art stage has the same directory but no linked Hall.
if game:GetService("ServerScriptService"):FindFirstChild("CityPortal") then
	local portal=assert(world:FindFirstChild("HallGateway"))
	assert(not portal:FindFirstChild("ArenaDirection") and not portal:FindFirstChild("Destination"),
		"Portal duplicates directions on the training sign")
	assert(portal.HallPortalAnchor:FindFirstChildOfClass("ProximityPrompt").ObjectText=="Resonance Hall","Hall portal prompt names the wrong destination")
	assert(math.abs(finish.NorthAcademyMarqueePostL.Position.Y+finish.NorthAcademyMarqueePostL.Size.Y/2
		-(rookie.Position.Y+rookie.Size.Y/2))<.3,"Post protrudes above training blade")
end
assert(rookie.Position.Y-rookie.Size.Y/2>city.Position.Y+city.Size.Y/2,"Rookie sign overlaps the city marquee")
for _,post in {finish.NorthAcademyMarqueePostL,finish.NorthAcademyMarqueePostR} do
	local foot=post.Position-Vector3.yAxis*post.Size.Y/2
	local hit=workspace:Raycast(foot+Vector3.yAxis*2+Vector3.zAxis,Vector3.yAxis*-4,params)
	assert(post.CanCollide and hit and hit.Instance.Name:match("^AcademyPlateau") and math.abs(hit.Position.Y-foot.Y)<.3,"Sign support does not meet the Academy ground")
end
print("PASS tablet directory map clearance, old occlusion control, grounded posts and stacked directions")
