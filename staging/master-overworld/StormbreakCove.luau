-- Stormbreak's cove is a single coastal profile joined to the y=0 sandstone shelf.
local cell = 4
local minX, bottom, minZ = 368, -16, 472
local maxX, top, maxZ = 468, 4, 512
local tide = -4

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end

local function shoreHeight(x,z)
	-- Native voxel meshing raises the landward surface near the part shelf.
	-- Set these samples below the shelf and ease that setback toward the tide.
	local span = smooth((x-368)/18)*smooth((468-x)/17)
	local shoulder = 3.1*math.exp(-((x-391)/11)^2)+4.0*math.exp(-((x-443)/13)^2)
	local dryRun = 13.8 + shoulder + 1.3*math.sin((x-374)/10)
	local seam = 481 + 1.4*math.sin((x-376)/9) + .65*math.sin((x-372)/3.7)
	local distance = math.max(0,z-seam)
	local setback = 1.73 - .78*smooth((z-481)/14)
	local beach = -.05 - setback - 4*(distance/dryRun)^1.36
	local edge = -6.8 - .26*distance
	return math.max(bottom,edge+(beach-edge)*span)
end

local function topMaterial(x,z)
	-- Weathered sandstone tongues follow the shelf into the sand instead of tracing its straight edge.
	local band = 484 + 2.2*math.sin((x-380)/8.7) + 1.25*math.sin((x-369)/3.15)
	return z<=band and Enum.Material.Sandstone or Enum.Material.Sand
end

return function(terrain)
	assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0,
		"Stormbreak cove requires a local zero-ID Studio place")
	local solidMaterial, solidOccupancy, liquidOccupancy = {}, {}, {}
	for x=1,(maxX-minX)/cell do
		solidMaterial[x], solidOccupancy[x], liquidOccupancy[x] = {}, {}, {}
		local worldX = minX+(x-.5)*cell
		for y=1,(top-bottom)/cell do
			solidMaterial[x][y], solidOccupancy[x][y], liquidOccupancy[x][y] = {}, {}, {}
			local baseY = bottom+(y-1)*cell
			for z=1,(maxZ-minZ)/cell do
				local worldZ = minZ+(z-.5)*cell
				local surface = shoreHeight(worldX,worldZ)
				local fill = math.clamp((surface-baseY)/cell,0,1)
				local water = math.clamp((tide-baseY)/cell,0,1)
				solidMaterial[x][y][z] = fill==0 and Enum.Material.Air
					or (baseY+cell<=surface-4 and Enum.Material.Sandstone or topMaterial(worldX,worldZ))
				solidOccupancy[x][y][z] = fill
				liquidOccupancy[x][y][z] = math.max(0,water-fill)
			end
		end
	end
	terrain:SetMaterialColor(Enum.Material.Sandstone,Color3.fromRGB(185,157,130))
	terrain:WriteVoxelChannels(Region3.new(Vector3.new(minX,bottom,minZ),Vector3.new(maxX,top,maxZ)),cell,{
		SolidMaterial=solidMaterial,
		SolidOccupancy=solidOccupancy,
		LiquidOccupancy=liquidOccupancy,
	})
end
