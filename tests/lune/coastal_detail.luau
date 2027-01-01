-- Run from the checkout using the kit's lune run tests/lune/coastal_detail.luau.
-- These are geometry and voxel checks. Native meshing and play remain Studio checks.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local root="staging/master-overworld/"
local V,cf=rb.Vector3.new,rb.CFrame.new
local env=table.clone(rb)
env.Region3={new=function(low,high) return {low,high} end}
local function module(name)
	return luau.load(fs.readFile(root..name..".luau"),{environment=env,debugName=name})()
end

local world=rb.Instance.new("Folder")
local function add(parent,name,class)
	local obj=rb.Instance.new(class or "Folder")
	obj.Name,obj.Parent=name,parent
	return obj
end
local stage=add(world,"MasterOverworld")
local function part(folder,name,x,y,z,w,h,d)
	local p=add(folder,name,"Part")
	p.Position,p.Size=V(x,y,z),V(w,h,d)
	return p
end
-- The paired build translates all compact dock rows by (-48,0,-144).
local layout=luau.load(fs.readFile("src/ReplicatedStorage/Shared/CompactLayout.luau"),{environment=env})()
local shelter=add(world,"DockShelter")
for _,row in layout.PartSpecs do
	if row.id:match("^Dock") then
		local p=add(row.id:match("^DockShelter") and shelter or world,row.id,"Part")
		p.Position,p.Size=row.position-V(48,0,144),row.size
	end
end
part(world,"PierLanding",-273,.12,280,22,.2,28)
part(world,"CoastalWalk",-33,.12,276,458,.2,36)
part(add(stage,"Beach slip"),"Slipway",110,-4.9,438,14,10,24)
part(add(world,"QuestObjects"),"PierDelivery",132,4,466,1,1,1)
module("CoastalDetail")(stage)
local pieces=stage["Coastal detail"]:GetChildren()
local counts={}
local function check(p)
	assert(p:IsA("BasePart") and p.Anchored and not (p.CanCollide or p.CanQuery or p.CanTouch),p.Name)
	local half=p.Size*.5
	local frame=p.CFrame
	local function extent(dir)
		local axis=frame:VectorToObjectSpace(dir)
		return math.abs(axis.X)*half.X + math.abs(axis.Y)*half.Y + math.abs(axis.Z)*half.Z
	end
	local point=frame.Position
	local top=point.Y+extent(V(0,1,0))
	local function clear(x,z,width,depth)
		return math.abs(point.X-x)>=width/2+extent(V(1,0,0)) or math.abs(point.Z-z)>=depth/2+extent(V(0,0,1))
	end
	assert(clear(-48,276,456,20),"Race lane covered by "..p.Name)
	if top>.28 then
		assert(clear(-268,373,24,154) and clear(-67,466,414,21),"Pier blocked by "..p.Name)
		assert(clear(132,466,16,16) and clear(110,438,14,24) and clear(26,494,14,24)
			and clear(168,466,24,14),"Delivery or slip obstruction")
	end
	if p.Name=="Speaker cone" then
		assert(math.abs(point.X+68)<4 and point.Z<444 and point.Y>7,"Off-centre buoy")
	elseif p.Name=="Crosshead" then
		assert(math.abs(top+3.9)<.01,"Separated bent")
	elseif p.Name=="Tarred pile" then
		assert(point.Y-half.Y<=-15.9 and top>=-.15,"Short pile")
	elseif p.Name=="Sand drift" then
		assert(p:IsA("WedgePart") and math.abs(frame.RightVector.Y)>.99 and top<.29,"Raised sand lip")
	elseif p.Name=="Wet basalt" or p.Name=="Split shore" then
		assert(p:IsA("WedgePart") and point.Y-half.Y< -5.9 and top> -1,"Detached tidal face")
	end
	counts[p.Name]=(counts[p.Name] or 0)+1
end
for _,p in pieces do check(p) end
assert(#pieces<=274 and counts["Crosshead"]==12 and counts["Tarred pile"]==24)
assert(counts["Speaker cone"]==8 and counts["Salt grass"]==25 and counts["Sand drift"]==22)
-- Sample the sloping west return at the original sandstone plane. A point
-- inside the bounding box alone can fall outside the wedge's sloping face.
local function covered(x,y,z)
	for _,p in pieces do
		if p.Name=="Split shore" then
			local a=p.CFrame:PointToObjectSpace(V(x,y,z))
			local half=p.Size*.5
			if math.abs(a.X)<=half.X and math.abs(a.Z)<=half.Z
				and a.Y>=-half.Y and a.Y<=half.Y*a.Z/half.Z then return true end
		end
	end
	return false
end
for _,edge in {
	{-315,326,1,0,30,0,1},{-358,299,1,0,38,0,1},{-316,300,0,1,24,-1,0},
	{-251,326,1,0,18,0,1},{-360,300,0,1,44,1,0},
} do
	local x,z,dx,dz,n,ox,oz=table.unpack(edge)
	for i=0,n do
		local a,b=x+i*dx,z+i*dz
		assert(covered(a+ox*.1,-.5,b+oz*.1) and covered(a+ox*1.5,-3.5,b+oz*1.5),
			("Exposed pier edge at %d,%d"):format(a,b))
	end
end
local probe=stage["Coastal detail"]["Sound drum"]
probe.CFrame=cf(-100,3,276)
assert(not pcall(check,probe),"Race obstruction escaped check")

local terrain={}
local hashes,wet,dry={},0,0
function terrain:SetMaterialColor(material)
	assert(material==rb.Enum.Material.Sandstone)
end
function terrain:WriteVoxelChannels(region,step,channels)
	local lo,hi=region[1],region[2]
	assert(step==4 and lo.Y==-16)
	local bytes={tostring(lo),tostring(hi)}
	for i,column in channels.SolidOccupancy do
		for k=1,#column[1] do
			local surface,material=lo.Y,nil
			for j,row in column do
				local solid,liquid=row[k],channels.LiquidOccupancy[i][j][k]
				assert(solid>=0 and solid<=1 and liquid>=0 and solid+liquid<=1.000001)
				table.insert(bytes,string.pack("ff",solid,liquid))
				if solid>0 then
					surface+=step*solid
					material=channels.SolidMaterial[i][j][k]
				end
			end
			if lo.X==-252 and surface> -4 then
				if surface< -3 and material==rb.Enum.Material.Sandstone then wet+=1 end
				if surface> -2 and material==rb.Enum.Material.Sand then dry+=1 end
			end
		end
	end
	table.insert(hashes,serde.hash("sha256",table.concat(bytes)))
end
module("StormbreakCove")(terrain)
-- Reference is the four production occupancy grids at 222c4a4, independently
-- sampled before the material pass. Any physical change needs a fresh review.
local digest=serde.hash("sha256",table.concat(hashes))
assert(digest=="8b7301c7e62008c4c8077cb35a2a375f87f811cfcf0b76588219e829201c82d7",digest)
assert(#hashes==4 and wet>80 and dry>150,"Wet/dry strand lost")
print(("PASS coast: %d nonphysical parts, 12 bents, %d low sandstone and %d dry sand samples."):format(#pieces,wet,dry))
