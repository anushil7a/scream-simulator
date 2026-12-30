-- Stormbreak and Nexus share the same tide and meet the y=0 sandstone shelf.
local cell = 4
local bottom = -16
local tide = -4

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end

local function shoreHeight(x,z)
	x,z=x+180,z+128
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
	x,z=x+180,z+128
	-- Weathered sandstone tongues follow the shelf into the sand instead of tracing its straight edge.
	local band = 484 + 2.2*math.sin((x-380)/8.7) + 1.25*math.sin((x-369)/3.15)
	return z<=band and Enum.Material.Sandstone or Enum.Material.Sand
end

-- The eastern shelf meets the water at x=280. Shallow coves in the
-- volcanic rock give way to sand behind the pitch and lighthouse.
local function eastShore(x,z)
	local d=x-280
	local headland=smooth((z+256)/22)
	local weather=math.noise(x/37,z/48,1.4)
	local beach=smooth((z-87)/88)
	local width=15+5*beach+4*math.sin(z/24)+3*math.cos(z/13)+6*weather
	local grade=-1.82+.34*weather-.62*smooth((-d-1)/7)
	local h=grade-2.4*(math.max(0,d)/math.clamp(width,9,27))^1.8
	h=bottom+(h-bottom)*headland
	-- Ease the cove's existing northmost profile into these last five rows.
	-- Both regions stop at the same voxel boundary and are written only once.
	local join=smooth((z-324)/20)
	if join>0 then
		local cove=shoreHeight(x,346)-.025*math.max(0,x-288)^2
		h+=(cove-h)*join
	end
	local material
	if join>.75 then
		material=topMaterial(x,346)
	elseif d<4+6*weather then
		material=Enum.Material.Sandstone
	elseif beach+weather<.13 then
		material=Enum.Material.Rock
	else
		material=Enum.Material.Sand
	end
	-- Native terrain lifted the former high edge to Y=-.25 at (282,-234).
	-- Compress only the emerged fraction of the top voxel. Preserve the
	-- waterline, submerged shelf and runout, with a 2.5-stud meshing margin.
	if h>tide then h=tide+(h-tide)*.4 end
	return math.clamp(h,bottom,-3),material
end

-- Leave a flat return under the workshop and recess the two headlands.
local function westShore(x,z)
	local d=-550-x+44*smooth((z-128)/16)+30*smooth((-z-384)/16)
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

-- Blend the stepped 326 / 341 / 352 shelves into a beach inside the long pier.
local function harborBeach(x,z)
	local shelf=326+15*smooth((x+120)/20)+11*smooth((x-126)/20)
	local inside=326+15*smooth((x+110)/16)+11*smooth((x-136)/16)
	-- Taper the dune before the eastern swim return. Voxel meshing lifts
	-- neighboring samples into the flat runout between the boat and planter.
	local shoulder=smooth((150-x)/16)
	-- Keep the dune variation independent of the shelf joints.
	x=-204+(x+252)*(568/440)
	local span=smooth((x+204)/22)*smooth((364-x)/28)
	local d=z-shelf
	local width=34+5*math.cos(x/18)+2*math.sin(x/9)
	local crest=5*math.exp(-((x+155)/14)^2)+5.5*math.exp(-((x+55)/23)^2)
		+4*math.exp(-((x-26)/16)^2)+5*math.exp(-((x-129)/17)^2)
		+5.5*math.exp(-((x-264)/30)^2)+5*math.exp(-((x-305)/12)^2)
	local dune=shoulder*crest*math.exp(-((d-10-5*math.sin(x/14))/15)^2)
	local toe=5+3*math.sin(x/12)+2*math.cos(x/6)
	local grade=-1.55-3*smooth((inside-z-toe)/10)-4.2*(math.max(0,d)/width)^1.6
	local y=grade+dune*(1+.2*math.noise(x/11,z/9,.3))
	local material=d>1+2*math.cos(x/8) and Enum.Material.Sand or Enum.Material.Sandstone
	return math.max(bottom,-10+(y+10)*span),dune>4.4 and Enum.Material.Rock or material
end

-- The lower edge of the beach is darker where the last waves reached.
-- Colour the apron by elevation, so it wraps the dunes and their gullies
-- without moving the playable bed, the return paths or the lethal tide.
local function strand(x,z,surface,material)
	if material~=Enum.Material.Sand then return material end
	-- The east beach has a compressed top voxel, so its exposed strip is narrower.
	local reach=(1.5+.85*math.noise(x/18,z/11,.8)+.32*math.sin((x+z)/7))
		*(1-.65*smooth((x-262)/12))
	if surface<=tide+reach then return Enum.Material.Sandstone end
	return material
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
			material = strand(worldX,worldZ,surface,material or topMaterial(worldX,worldZ))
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
	writeShore(terrain,188,344,288,384,4,shoreHeight)
	writeShore(terrain,-592,-444,-492,272,20,westShore)
	writeShore(terrain,-252,312,188,424,16,harborBeach)
	writeShore(terrain,272,-256,328,344,4,eastShore)
end
