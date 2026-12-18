-- Stormbreak and Nexus share the same tide and meet the y=0 sandstone shelf.
local cell = 4
local bottom = -16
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

-- Along the west retaining wall, keep a flat return at x=-550, then
-- widen the dry run over the old cliff corners and taper into open water.
local function westShore(x,z)
	local d=-550-x
	local span=smooth((z+444)/46)*smooth((272-z)/36)
	local width=27+5*math.sin(z/29)+2.4*math.cos(z/12)
	local crest=8*math.exp(-((z+104)/31)^2)+5*math.exp(-((z+21)/17)^2)
		+10*math.exp(-((z-148)/26)^2)+7*math.exp(-((z-207)/34)^2)
		+12*math.exp(-((z+306)/43)^2)+5*math.exp(-((z+221)/20)^2)
	local knoll=crest*math.exp(-((d-10-3*math.sin(z/8))/11)^2)
	-- Ease the rock below the Chronos workshop shelf before voxel meshing.
	local apron=smooth((z+375)/24)*smooth((-z-222)/24)*(1-smooth((d-2)/10))
	knoll=knoll*(1-apron)-.65*apron
	local slope=-1.42-2.8*smooth((-d-1)/9)-4*(math.max(0,d)/width)^1.64
	local y=slope+knoll*(1+.19*math.noise(x/12,z/14,.2))
	local sand=d>2+3*math.sin(z/7) and Enum.Material.Sand or Enum.Material.Sandstone
	return math.max(bottom,-9+(y+9)*span),knoll>2.2 and Enum.Material.Rock or sand
end

-- Blend the stepped 510 / 525 / 480 shelves into a beach inside the long pier.
local function harborBeach(x,z)
	local span=smooth((x+204)/22)*smooth((364-x)/28)
	local shelf=510+15*smooth((x+184)/34)*smooth((110-x)/30)-30*smooth((x-300)/34)
	local d=z-shelf
	local width=34+5*math.cos(x/18)+2*math.sin(x/9)
	local crest=6*math.exp(-((x+155)/14)^2)+8*math.exp(-((x+55)/23)^2)
		+4*math.exp(-((x-26)/16)^2)+5*math.exp(-((x-129)/17)^2)
		+7*math.exp(-((x-264)/30)^2)+5*math.exp(-((x-305)/12)^2)
	local dune=crest*math.exp(-((d-10-5*math.sin(x/14))/12)^2)
	local toe=5+3*math.sin(x/12)+2*math.cos(x/6)
	-- On an inside corner, start the sand on the shorter of the two shelves.
	local inside=510+15*smooth((x+150)/20)*smooth((80-x)/20)-30*smooth((x-280)/20)
	local grade=-1.55-3*smooth((inside-z-toe)/10)-4.2*(math.max(0,d)/width)^1.6
	local y=grade+dune*(1+.2*math.noise(x/11,z/9,.3))
	local material=d>1+2*math.cos(x/8) and Enum.Material.Sand or Enum.Material.Sandstone
	return math.max(bottom,-10+(y+10)*span),dune>4.4 and Enum.Material.Rock or material
end

local function writeShore(terrain,minX,minZ,maxX,maxZ,top,profile)
	local solidMaterial, solidOccupancy, liquidOccupancy = {}, {}, {}
	for x=1,(maxX-minX)/cell do
		solidMaterial[x], solidOccupancy[x], liquidOccupancy[x] = {}, {}, {}
		local worldX = minX+(x-.5)*cell
		for y=1,(top-bottom)/cell do
			solidMaterial[x][y], solidOccupancy[x][y], liquidOccupancy[x][y] = {}, {}, {}
		end
		for z=1,(maxZ-minZ)/cell do
			local worldZ = minZ+(z-.5)*cell
			local surface,material = profile(worldX,worldZ)
			material = material or topMaterial(worldX,worldZ)
			for y=1,(top-bottom)/cell do
				local baseY = bottom+(y-1)*cell
				local fill = math.clamp((surface-baseY)/cell,0,1)
				local water = math.clamp((tide-baseY)/cell,0,1)
				solidMaterial[x][y][z] = fill==0 and Enum.Material.Air
					or (baseY+cell<=surface-4 and Enum.Material.Sandstone or material)
				solidOccupancy[x][y][z] = fill
				liquidOccupancy[x][y][z] = math.max(0,water-fill)
			end
		end
	end
	terrain:WriteVoxelChannels(Region3.new(Vector3.new(minX,bottom,minZ),Vector3.new(maxX,top,maxZ)),cell,{
		SolidMaterial=solidMaterial,
		SolidOccupancy=solidOccupancy,
		LiquidOccupancy=liquidOccupancy,
	})
end

return function(terrain)
	terrain:SetMaterialColor(Enum.Material.Sandstone,Color3.fromRGB(185,157,130))
	writeShore(terrain,368,472,468,512,4,shoreHeight)
	writeShore(terrain,-592,-444,-536,272,20,westShore)
	writeShore(terrain,-204,464,364,584,16,harborBeach)
end
