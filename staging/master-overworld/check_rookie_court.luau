local RunService=game:GetService("RunService")
assert(RunService:IsStudio() and game.PlaceId==0 and game.GameId==0,
	"Rookie probe requires a disposable local Studio place")
local world=assert(workspace:FindFirstChild("ScreamSimulatorWorld"))
local court=assert(world.MasterOverworld.NexusCity:FindFirstChild("RookieCourt"))
local pad=assert(world:FindFirstChild("TrainingPad1"))
local rootPad=assert(world:FindFirstChild("TrainingPad_rookie"))
local legacy=assert(world.TrainingSign_rookie:FindFirstChildOfClass("BillboardGui"))
local board=assert(court:FindFirstChild("Rookie introduction"))
local intro=assert(board:FindFirstChild("RookieIntro"))
local surround=assert(court:FindFirstChild("Copper board surround"))
assert(not legacy.Enabled and intro:IsA("SurfaceGui") and not intro.AlwaysOnTop and not intro.Active,
	"Rookie introduction has duplicate or non-depth-tested presentation")
local rules=require(game:GetService("ReplicatedStorage").Shared.TrainingRules)
local function trainingCopy(tier)
	return {
		tier.name:upper().."  ·  RECOMMENDED LV "..tier.level,
		tier.health.." HP  ·  "..tier.xp.." base XP",
		"Hit with a beam to start sparring",
		"Move out of red rings",
	}
end
for index=2,3 do
	local tier=rules.Tiers[index]
	local mounted=assert(world:FindFirstChild("TrainingSign_"..tier.id))
	assert(mounted:IsA("BasePart") and mounted.Anchored and mounted.CanCollide and mounted.CanQuery
		and not mounted.CanTouch and not mounted:FindFirstChildOfClass("BillboardGui"),
		tier.name.." lacks a solid world-space training board")
	local faces={}
	for _,screen in mounted:GetChildren() do
		assert(screen:IsA("SurfaceGui") and screen.Name=="TrainingIntroduction" and screen.Enabled
			and not screen.AlwaysOnTop and not screen.Active and screen.MaxDistance==85,
			tier.name.." has invalid world-space training instructions")
		assert(not faces[screen.Face],tier.name.." has duplicate training board faces")
		faces[screen.Face]=true
		local panel=assert(screen:FindFirstChildOfClass("Frame"))
		local children=panel:GetChildren()
		local expected=trainingCopy(tier)
		assert(#children==#expected,tier.name.." training board lost its four facts")
		for _,label in children do
			local entry=label:IsA("TextLabel") and table.find(expected,label.Text)
			assert(entry,tier.name.." training board copy drifted")
			table.remove(expected,entry)
		end
	end
	assert(#mounted:GetChildren()==2 and faces[Enum.NormalId.Front] and faces[Enum.NormalId.Back],
		tier.name.." training board needs both faces")
end
local info=trainingCopy(rules.Tiers[1])
assert(#intro:GetChildren()==#info,"Rookie introduction lost its four facts")
for i,line in ipairs(info) do
	assert(intro["Instruction"..i].Text==line,"Rookie introduction copy drifted")
end
assert(intro.Face==Enum.NormalId.Front and board.CFrame.LookVector.Z>.93 and board.CFrame.LookVector.X>.33,
	"Rookie introduction does not face the approach")
assert(pad.Shape==Enum.PartType.Cylinder and pad.Size.Y==2*rules.Radius and pad.Size.Z==2*rules.Radius,
	"Rookie painted footprint changed")
local originalPaintTop=pad.Position.Y+pad.Size.X/2
assert(math.abs(originalPaintTop-32.26)<.001 and rootPad.CanCollide and rootPad.Transparency==1,
	"Authoritative Rookie pad or warning datum moved")
local expectedWarningTop=originalPaintTop+.12
assert(#court:GetChildren()==18,"Unexpected Rookie architecture roster")
for _,part in court:GetChildren() do
	assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch,
		"Rookie court decoration changes physics")
	if part.Size.Y<.2 then
		assert(part.Position.Y+part.Size.Y/2<expectedWarningTop,
			"Floor trim hides the warning fill")
	else
		for _,dx in {-part.Size.X/2,part.Size.X/2} do
			for _,dz in {-part.Size.Z/2,part.Size.Z/2} do
				local corner=part.CFrame*Vector3.new(dx,0,dz)
				assert(corner.X<pad.Position.X-4.5,"Rookie board crosses the nine-stud path")
				if part.Name=="Board footing" then
					local delta=corner-pad.Position
					assert(Vector2.new(delta.X,delta.Z).Magnitude<rules.Radius,
						"Rookie board footing overhangs its intended court")
				end
			end
		end
	end
end
local ground=RaycastParams.new()
ground.FilterType=Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances={world}
ground.RespectCanCollide=true
-- The finishing models are non-query, so use their actual footprints.
local planterCount=0
for _,part in world:GetDescendants() do
	if not part:IsA("BasePart") or not part.Name:find("LandmarkPlazaGarden-400_-369",1,true) then continue end
	planterCount+=1
	local radius=part:IsA("Part") and part.Shape==Enum.PartType.Cylinder and part.Size.Y/2
		or Vector2.new(part.Size.X,part.Size.Z).Magnitude/2
	for _,structure in court:GetChildren() do
		if structure.Size.Y<.2 then continue end
		local delta=structure.Position-part.Position
		local structureRadius=Vector2.new(structure.Size.X,structure.Size.Z).Magnitude/2
		assert(Vector2.new(delta.X,delta.Z).Magnitude>radius+structureRadius+2,
			"Rookie board assembly sits in or beside the raised garden")
	end
end
assert(planterCount>0,"Rookie planter check did not examine the finish geometry")
assert(math.abs(board.Position.Y-(originalPaintTop+9.68))<.01,"Rookie sign lost its player-head clearance")
local feet,posts={},{}
for _,part in court:GetChildren() do
	if part.Name=="Board footing" then table.insert(feet,part) end
	if part.Name=="Board post" then table.insert(posts,part) end
end
assert(#feet==2 and #posts==2,"Rookie sign lost a support")
for _,post in posts do
	local top=surround.CFrame:PointToObjectSpace(post.Position+Vector3.new(0,post.Size.Y/2,0))
	assert(math.abs(top.X)<surround.Size.X/2-.2 and math.abs(top.Y)<surround.Size.Y/2-.2
		and math.abs(top.Z)<=surround.Size.Z/2,"Rookie post does not join the copper surround")
	local grounded=false
	for _,foot in feet do
		local bottom=foot.CFrame:PointToObjectSpace(post.Position-Vector3.new(0,post.Size.Y/2,0))
		if math.abs(bottom.X)<.01 and math.abs(bottom.Y)<foot.Size.Y/2 and math.abs(bottom.Z)<.02 then grounded=true end
	end
	assert(grounded,"Rookie post is detached from its footing")
end
-- Use a player-height eye and look up at each line on the raised board.
local closeEye=Vector3.new(pad.Position.X-4,36.5,pad.Position.Z+39)
local readingGround=workspace:Raycast(closeEye,Vector3.new(0,-5,0),ground)
assert(readingGround and math.abs((closeEye.Y-readingGround.Position.Y)-4.5)<.25,
	"Rookie reading spot is not supported at standing eye height")
local facePoint=board.CFrame*Vector3.new(0,0,-board.Size.Z/2)
assert(facePoint.Y>closeEye.Y+3 and board.CFrame.LookVector:Dot((closeEye-facePoint).Unit)>.9,
	"Rookie introduction is too oblique from its close reading spot")
for i=1,#info do
	local row=intro["Instruction"..i]
	local y=(.5-row.Position.Y.Scale-row.Size.Y.Scale/2)*board.Size.Y
	for _,x in {-.37,0,.37} do
		local point=board.CFrame*Vector3.new(x*board.Size.X,y,-board.Size.Z/2)
		assert(not workspace:Raycast(closeEye,point-closeEye,ground),
			"Rookie instruction line is obstructed from its close reading spot")
	end
end
for _,x in {-4,0,4} do
	for z=18,38,2 do
		local point=pad.Position+Vector3.new(x,8,z)
		local hit=workspace:Raycast(point,Vector3.new(0,-9,0),ground)
		assert(hit and math.abs(hit.Position.Y-32)<.25,"Rookie approach contains an obstacle or gap")
	end
end
print("PASS Rookie four-fact sign, 18 nonphysics pieces, warning height, planter clearance, close reading sightline and 33 route probes")
print("PASS solid Brawler and Elite replacements, four facts on both world-space faces, no floating billboards")
