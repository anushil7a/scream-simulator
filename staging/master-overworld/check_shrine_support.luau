-- Run on the server in an unpublished Overworld rehearsal.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0,"Run in the disposable Overworld rehearsal")
local world=workspace.ScreamSimulatorWorld
local east=world.Map10Finishing.East
local shrine=world.FloatingShrine
local seats=world.MasterOverworld["Astral Sanctuary"]
local floor=RaycastParams.new()
floor.FilterType=Enum.RaycastFilterType.Include
local slabs={shrine}
for _,part in world:GetChildren() do
	if part.Name:match("^ShrineTier%d%d$") then table.insert(slabs,part) end
end
floor.FilterDescendantsInstances=slabs
local contacts=0
local function check(name,isFoot)
	local art=isFoot and world.OverworldSkyline[name] or east[name]
	local pier=assert(seats:FindFirstChild(name.." pedestal"),name.." lacks a pedestal")
	local rim=assert(seats:FindFirstChild(name.." collar"),name.." lacks a collar")
	for _,p in {pier,rim} do
		assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,"Shrine support changes physics or spatial queries")
		local delta=p.Position-shrine.Position
		assert(Vector2.new(delta.X,delta.Z).Magnitude-p.Size.Magnitude/2>25,"Shrine support in the arena")
	end
	for _,xz in {{0,0},{-1,-1},{-1,1},{1,-1},{1,1}} do
		local bottom=pier.CFrame*Vector3.new(xz[1]*pier.Size.X/2,-pier.Size.Y/2,xz[2]*pier.Size.Z/2)
		local hit=workspace:Raycast(bottom+Vector3.yAxis*4,-Vector3.yAxis*5,floor)
		assert(hit and math.abs(hit.Position.Y-bottom.Y)<.05,name.." pedestal overhangs its step")
		contacts+=1
	end
	local top=pier.Position+Vector3.yAxis*(pier.Size.Y/2)
	assert((top-(rim.Position-Vector3.yAxis*(rim.Size.Y/2))).Magnitude<.01,name.." collar detached")
	local contact=art.CFrame:PointToObjectSpace(rim.Position+Vector3.yAxis*(rim.Size.Y/2))
	assert(math.abs(contact.X)<art.Size.X/2 and math.abs(contact.Z)<art.Size.Z/2
		and math.abs(contact.Y)<=art.Size.Y/2+.01,name.." floats above the collar")
	if isFoot then assert(math.abs(contact.Y+art.Size.Y/2)<.01,"Portal foot buried") end
end
for _,side in {-1,1} do check("EastPortalFoot"..side,true) end
for i=0,3 do
	local prefix="EastCrystal"..i.."Facet"
	check(prefix.."0",false)
	-- All blocks within one crystal share a rotated frame. Test overlap
	-- in that frame so a tilted joint cannot pass on world bounds alone.
	for j=1,4 do
		local lower,upper=east[prefix..(j-1)],east[prefix..j]
		local offset=lower.CFrame:PointToObjectSpace(upper.Position)
		local extent=(lower.Size+upper.Size)/2
		assert(lower.CFrame.UpVector:Dot(upper.CFrame.UpVector)>.9999
			and lower.CFrame.RightVector:Dot(upper.CFrame.RightVector)>.9999
			and math.abs(offset.X)<extent.X and math.abs(offset.Z)<extent.Z
			and offset.Y>0 and offset.Y<extent.Y,upper.Name.." loses its supporting facet")
	end
end
-- The flat runes are inlaid between the bases. Every corner must be
-- supported by the middle tread and must clear both portal piers.
local tread=world.ShrineTier16
for i=0,4 do
	local rune=east["EastPortalRune"..i]
	assert(rune.Anchored and not rune.CanCollide and not rune.CanTouch and not rune.CanQuery,"Shrine rune changes physics or spatial queries")
	for _,x in {-1,1} do
		for _,z in {-1,1} do
			local bottom=rune.CFrame*Vector3.new(x*rune.Size.X/2,-rune.Size.Y/2,z*rune.Size.Z/2)
			local point=tread.CFrame:PointToObjectSpace(bottom)
			assert(math.abs(point.Z)<tread.Size.Z/2 and math.abs(point.X)<tread.Size.X/2
				and math.abs(point.Y-tread.Size.Y/2)<.01,rune.Name.." not seated on the tread")
			for _,side in {-1,1} do
				local pier=seats["EastPortalFoot"..side.." pedestal"]
				local p=pier.CFrame:PointToObjectSpace(bottom)
				assert(math.abs(p.X)>pier.Size.X/2,rune.Name.." under portal pier")
			end
		end
	end
end
return {floorContacts=contacts,feet=2,crystals=4,facetJoints=16,runeCorners=20}
