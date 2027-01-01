-- The original island, pier, three slipways and water remain the physical map.
local V, at, turn = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local timber, endGrain, soaked = rgb(113,76,52), rgb(183,132,84), rgb(65,59,54)
local iron, enamel, ivory = rgb(37,59,65), rgb(33,111,119), rgb(242,222,178)
local buoyRed, brass = rgb(202,71,47), rgb(218,154,65)

local function piece(parent,name,cf,size,color,material,shape)
	local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
	p.Name,p.Anchored=name,true
	p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
	p.CastShadow=size.X>.6 and size.Y>.6 and size.Z>.6
	p.CFrame,p.Size,p.Color,p.Material=cf,size,color,material
	if shape=="cylinder" then p.Shape=Enum.PartType.Cylinder end
	p.Parent=parent
end

-- An open timber bent. The upper face of the cap touches the deck underside.
-- The outside piles continue past the cap and carry the edge fenders.
local function bent(parent,frame,width,pilots)
	piece(parent,"Crosshead",frame*at(0,-4.55,0),V(width+1,1.3,1.85),timber,mat.Wood)
	for _,side in {-1,1} do
		local raised=pilots=="both" or (pilots=="north" and side==1)
		local top=raised and 2.35 or -.14
		local post=frame*at(side*width/2,0,0)
		piece(parent,"Tarred pile",post*at(0,(top-16)/2,0),V(1.8,16+top,1.8),soaked,mat.Wood)
		piece(parent,"Pile head",post*at(0,(top-2.3)/2,0),V(1.94,top+2.3,1.94),timber,mat.Wood)
		piece(parent,"Iron strap",post*at(0,top-.54,0),V(2.04,.36,2.04),iron,mat.Metal)
		if raised then
			piece(parent,"End grain",post*at(0,top+.1,0),V(2.06,.2,2.06),endGrain,mat.Wood)
			piece(parent,"Pilot stripe",post*at(0,top-1.15,0),V(1.99,.52,1.99),ivory,mat.Wood)
		end
	end
end

local function fascia(parent,frame,length)
	piece(parent,"Rubbing strake",frame*at(0,-.6,0),V(.55,.84,length),timber,mat.Wood)
	piece(parent,"Wet wale",frame*at(0,-3.28,0),V(.48,1.34,length),soaked,mat.Wood)
	piece(parent,"Painted edge",frame*at(0,.04,0),V(.68,.26,length),enamel,mat.Wood)
end

local function pier(parent,world)
	local main,cross,shelter=world.DockMain,world.DockCross,world.DockShelter.DockShelterPlatform
	local approach=main.Position.X
	local turnZ=cross.Position.Z
	local startZ=world.PierLanding.Position.Z+world.PierLanding.Size.Z/2
	local threshold=at(approach,0,startZ)
	-- A shallow fan of sleepers inset into the existing stone-to-timber joint.
	for i=0,2 do
		piece(parent,"Landing timber",threshold*at(0,.155,.74+1.6*i),
			V(main.Size.X+5-2.5*i,.2,1.51),i==0 and timber or endGrain,mat.Wood)
	end
	for _,side in {-1,1} do
		local wing=threshold*at(side*17.5,0,16)*turn(0,-side*.095,0)
		piece(parent,"Timber abutment",wing*at(0,-.75,0),V(2.2,2,32),timber,mat.WoodPlanks)
		piece(parent,"Shoulder cap",wing*at(0,.31,0),V(2.48,.24,32),endGrain,mat.Wood)
		for _,z in {-12,0,12} do
			piece(parent,"Iron tie",wing*at(0,.39,z),V(2.58,.23,.75),iron,mat.Metal)
		end
	end
	for _,offset in {34,64,106,146} do
		bent(parent,at(approach,0,startZ+offset),main.Size.X,(offset==34 or offset==146) and "both")
	end
	-- Return around the shelter platform. No piling or trim through the entry.
	local west=approach-main.Size.X/2
	fascia(parent,at(west,0,startZ+54.5),43)
	fascia(parent,at(west,0,startZ+136.5),39)
	fascia(parent,at(approach+main.Size.X/2,0,startZ+94),122)
	for _,dz in {-16,16} do
		bent(parent,at(shelter.Position.X,0,shelter.Position.Z+dz),shelter.Size.X-2)
	end
	-- The long arm has submerged centre piles at 35-stud intervals. Pair
	-- every second one with a broad bent, aligned with the existing caps.
	local function along(x,z) return at(x,0,z)*turn(0,math.pi/2,0) end
	for i=0,10,2 do
		bent(parent,along(world["DockPile"..i].Position.X,turnZ),cross.Size.Z,i>0 and "north")
	end
	-- Leave the beach slip on the north edge and all the south exits open.
	local corner=approach+main.Size.X/2
	local north=turnZ-cross.Size.Z/2
	local bellEnd=cross.Position.X+cross.Size.X/2
	local slip=parent.Parent["Beach slip"].Slipway.Position.X
	for _,segment in {{corner,slip-9},{slip+9,bellEnd}} do
		local a,b=segment[1],segment[2]
		fascia(parent,along((a+b)/2,north),b-a)
	end
	fascia(parent,along((corner+14)/2,turnZ+cross.Size.Z/2),14-corner)
end

-- Two opposed speaker cones face the approach and the bell. This is a
-- visual navigation mark outside the deck, never an extra audio emitter.
local function buoy(parent,world)
	local cross=world.DockCross
	local origin=at((world.DockMain.Position.X+world.QuestObjects.PierDelivery.Position.X)/2,
		0,cross.Position.Z-cross.Size.Z/2-11)
	local function drum(name,y,width,height,color,material)
		piece(parent,name,origin*at(0,y,0)*turn(0,0,math.pi/2),
			V(height,width,width),color,material or mat.Metal,"cylinder")
	end
	drum("Buoy float",-3.65,10.4,3.4,buoyRed)
	drum("Rubber fender",-3.45,10.9,.72,iron,mat.Rubber)
	drum("Waterline stripe",-2.42,10.52,.57,ivory)
	drum("Bell pedestal",-.65,6.5,2.6,buoyRed)
	drum("Brass foot",.75,6.94,.36,brass)
	for _,side in {-1,1} do
		piece(parent,"Raked upright",origin*at(0,4.05,side*2.1)*turn(-side*.15,0,0),
			V(1,6.85,.84),buoyRed,mat.Metal)
	end
	local axis=origin*at(0,7.9,0)
	piece(parent,"Sound drum",axis,V(4.4,6.4,6.4),iron,mat.Metal,"cylinder")
	for _,side in {-1,1} do
		for _,layer in {{2.22,6,ivory},{2.46,5.3,enamel},{2.7,4,iron},{2.94,1.8,brass}} do
			piece(parent,"Speaker cone",axis*at(side*layer[1],0,0),V(.32,layer[2],layer[2]),layer[3],mat.Metal,"cylinder")
		end
	end
	drum("Lantern foot",11.13,2.6,.52,buoyRed)
	drum("Pilot light",12,1.62,1.24,rgb(255,194,109),mat.Neon)
	drum("Lantern hood",12.78,2.36,.36,iron)
end

-- Bed the square return faces into low, overlapping strata. Only the
-- weathered faces protrude, so there is no invitation to jump to an island.
local function outcrop(parent,x,z,angle,length,height)
	local bank=at(x,0,z)*turn(0,angle,0)
	for i,layer in {{0,-1.7,.97,7.6,soaked},{-.11,-.5,.89,6.7,rgb(152,119,88)},
		{.16,.8,.62,5.5,rgb(193,155,109)}} do
		local cf=bank*at(layer[1]*length,-4.3+i*.88,layer[2])*turn(.18,i*.09-.2,.08-i*.034)
		piece(parent,"Eroded ledge",cf,V(layer[3]*length,layer[4]*height,7-i*.73),layer[5],
			i==1 and mat.Rock or mat.Sandstone)
	end
end

-- Each rib faces local +Z out to sea. Set the high end just inside the
-- sandstone, with a steeper split face above a darker, wider tidal foot.
local stone={rgb(109,108,103),rgb(122,113,99),rgb(102,104,100),rgb(138,123,104)}
local function breakwater(parent)
	-- X, Z, outward yaw, length along bank, crown height, runout.
	for i,rib in {
		{-360,335,1.5,24,1.4,6},{-360,316,1.62,22,1.2,5},{-360,303,1.46,14,1.9,7},
		{-351,299,.09,20,1.2,5},{-336,299,-.07,16,2,7},{-322,299,.12,16,1.3,6},
		{-316,305,-1.64,16,1.5,7},{-316,318,-1.47,16,1.8,6},
		{-315,325,-.74,13,2.1,7},{-308,326,.09,14,1.6,6},{-298,326,-.13,12,1.3,5},
		{-289.5,326,.07,11,1.8,6},{-246.5,326,.1,12,1.3,6},{-236,326,-.08,15,1.6,5},
	} do
		local x,z,yaw,length,h,run=table.unpack(rib)
		local bank=at(x,0,z)*turn(0,yaw,0)
		local lean=i%2==0 and .09 or -.08
		local function slope(name,cf,w,depth,crest,tint)
			piece(parent,name,cf*at(0,(crest-6)/2,depth/2)*turn(0,math.pi,0),
				V(w,6+crest,depth),tint,mat.Rock,"wedge")
		end
		-- Vary the strike between strata. The exposed wet rock reaches
		-- below Y=-4, even at the seams between adjacent ribs.
		slope("Wet basalt",bank*at(0,0,.1)*turn(0,lean,0),length*1.04,run+3.4,-.76,
			i%2==0 and rgb(61,72,74) or rgb(74,76,76))
		slope("Split shore",bank*at(0,0,-.92),length,run+1.12,h+.19,stone[i%4+1])
		local crown=bank*at(lean*length,-.48,-.85)*turn(.22+i%3*.06,-lean*2,-lean)
		piece(parent,"Weathered crest",crown,V(length*.64,1.4+h,3.9),
			stone[(i+1)%4+1],mat.Slate)
	end
	-- Sparse clumps tucked into the top of the bank, off the walking line.
	for _,site in {{-358,310,.7},{-336,297,-.2},{-314,321,1},{-298,324,-.58},{-241,324,.3}} do
		local root=at(site[1],.45,site[2])*turn(0,site[3],0)
		for j=-2,2 do
			local leaf=root*turn(.24*math.sin(j*5),0,.52*j)*at(0,1,0)
			piece(parent,"Salt grass",leaf,V(.58,3.1-.4*math.abs(j),.64),
				j%2==0 and rgb(112,142,78) or rgb(153,162,82),mat.Grass,"wedge")
		end
	end
end

local function promenade(parent,world)
	local road=world.CoastalWalk
	local y=road.Position.Y+road.Size.Y/2
	local edge=road.Position.Z+road.Size.Z/2
	-- Lay tapered fans on their sides. The tips skim across the paving
	-- while the wide roots merge with the sand behind the path.
	for i,x in {-226,-196,-147,-104,-82,-24,13,55,107,143,175} do
		local length=22+7*math.sin(i*4)
		local cf=at(x,y-.12,edge+.44)*turn(0,.046*math.cos(i*7),0)
		local depth=2.9+.48*(i%4)
		for _,side in {-1,1} do
			local run=length*(side==-1 and .62 or .38)
			local fan=cf*at(side*run/2,side*.009,0)*turn(0,-side*math.pi/2,0)*turn(0,0,side*math.pi/2)
			piece(parent,"Sand drift",fan,V(.34,depth,run),rgb(206,177,133),mat.Sand,"wedge")
		end
		if i%2==0 then
			for j=-1,1 do
				local tuft=cf*at(j*.55,.6,2.84)*turn(.28*j,0,-.51*j)
				piece(parent,"Beach rye",tuft,V(.6,2.6-.64*math.abs(j),.42),
					j==0 and rgb(143,158,74) or rgb(101,135,78),mat.Grass)
			end
		end
	end
end

return function(stage)
	local folder=Instance.new("Folder")
	folder.Name,folder.Parent="Coastal detail",stage
	local world=stage.Parent
	pier(folder,world)
	buoy(folder,world)
	promenade(folder,world)
	breakwater(folder)
	for _,shelf in {{-113,329,1.42,16,.82},{-103,340,.23,16,.86},
		{136,346,1.3,15,.91}} do
		outcrop(folder,table.unpack(shelf))
	end
end
