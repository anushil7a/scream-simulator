-- Hand-built perimeter landmarks. All offsets use the corresponding live boss home.
local Catalog = require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local stone, metal, glow = Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Neon
local pale, basalt, bronze = Color3.fromRGB(200,192,174), Color3.fromRGB(54,49,65), Color3.fromRGB(173,128,69)
local purple, blue, ember = Color3.fromRGB(153,101,220), Color3.fromRGB(48,80,118), Color3.fromRGB(255,122,46)

local function piece(model,name,size,frame,color,material,solid,kind)
	local p = Instance.new(kind == "Wedge" and "WedgePart" or "Part")
	p.Name, p.Size, p.CFrame = name,size,frame
	p.Color, p.Material, p.Anchored = color,material,true
	p.CanCollide, p.CanQuery, p.CanTouch = solid == true,solid == true,false
	p.CastShadow = material ~= glow and math.min(size.X,size.Y,size.Z) > .35
	if kind == "Disc" then p.Shape = Enum.PartType.Cylinder end
	p.Parent = model
	return p
end

local function rod(model,name,origin,a,b,width,color,material)
	local line = b-a
	return piece(model,name,V(width,width,line.Magnitude),origin*CFrame.lookAt((a+b)/2,b),color,material,false)
end

local function dial(model,origin)
	piece(model,"Dial surround",V(.65,11,11),origin*A(0,pi/2,0),bronze,metal,false,"Disc")
	piece(model,"Porcelain dial",V(.32,9.9,9.9),origin*CF(0,0,-.45)*A(0,pi/2,0),pale,Enum.Material.Marble,false,"Disc")
	for i=1,12 do
		local a=i*pi/6
		piece(model,"Applied index",V(.29,i%3==0 and 1.4 or .8,.25),origin*CF(4*sin(a),4*cos(a),-.67)*A(0,0,-a),blue,metal,false)
	end
	rod(model,"Minute hand",origin,V(0,0,-1),V(2.5,2.9,-1),.32,basalt,metal)
	rod(model,"Hour hand",origin,V(0,0,-.92),V(-2,1.2,-.92),.45,basalt,metal)
end

local function chronos(m,o)
	piece(m,"Tower footing",V(17,2,15),o*CF(0,1,0),basalt,stone,true)
	piece(m,"Clockhouse",V(13,27,11),o*CF(0,15.5,0),pale,Enum.Material.Limestone,true)
	-- A ground dial repeats the tower's hour indices and meets the Academy Training walk to the north.
	for _,layer in {{.06,32.6,.065,blue},{.055,29.2,.085,Color3.fromRGB(174,171,156)}} do
		piece(m,"Horology court paving",V(layer[1],layer[2],layer[2]),o*CF(0,layer[3],0)*A(0,0,pi/2),layer[4],Enum.Material.Pavement,false,"Disc")
	end
	for hour=1,12 do
		local mark = o*A(0,hour*pi/6,0)*CF(0,.126,-15)
		piece(m,"Court hour index",V(hour%3==0 and .9 or .42,.035,1.45),mark,bronze,Enum.Material.SmoothPlastic,false)
	end
	local approach = o*A(0,-pi/8,0)
	piece(m,"Court approach paving",V(5.8,.09,17.3),approach*CF(0,.095,24.05),pale,Enum.Material.Pavement,false)
	piece(m,"Walk threshold",V(6.8,.12,1.75),o*CF(-12.2,.205,29.07),blue,Enum.Material.Pavement,false)
	piece(m,"Threshold brass rule",V(5.9,.026,.16),o*CF(-12.2,.269,29.65),bronze,Enum.Material.SmoothPlastic,false)
	for _,side in {-1,1} do
		piece(m,"Approach edge",V(.28,.036,17.3),approach*CF(side*2.76,.142,24.05),blue,Enum.Material.Pavement,false)
		-- Low regulator cheeks broaden the entrance while staying on the tower footing.
		piece(m,"Regulator cheek",V(2.25,3.5,2.35),o*CF(side*7.33,3.74,-6.2)*A(0,pi,0),blue,metal,false,"Wedge")
		piece(m,"Cheek brass shoe",V(2.32,.24,2.52),o*CF(side*7.33,2.13,-6.2),bronze,Enum.Material.SmoothPlastic,false)
	end
	for _,x in {-5,5} do
		piece(m,"Blue ceramic fluting",V(1.5,19,1),o*CF(x,12,-5.9),blue,metal,false)
	end
	for _,y in {4,16,29} do piece(m,"Cornice",V(15.6,1,13),o*CF(0,y,0),bronze,metal,true) end
	dial(m,o*CF(0,23,-5.85))
	local access=piece(m,"Escapement window",V(6.6,7,.58),o*CF(0,11,-5.72),basalt,metal,false)
	local face=Instance.new("SurfaceGui"); face.Name="Clockwork"; face.Face=Enum.NormalId.Front
	face.CanvasSize=Vector2.new(160,160); face.LightInfluence=.75; face.Parent=access
	local wheel=Instance.new("Frame"); wheel.Name="EscapementWheel"; wheel.Size=UDim2.fromScale(.76,.76)
	wheel.Position=UDim2.fromScale(.5,.5); wheel.AnchorPoint=Vector2.new(.5,.5); wheel.BackgroundTransparency=1
	wheel.Parent=face
	local rimGold=Color3.fromRGB(217,166,83)
	local spokeBronze=Color3.fromRGB(164,112,64)
	local function wheelPiece(name,x,y,w,h,color,z)
		local f=Instance.new("Frame"); f.Name=name; f.AnchorPoint=Vector2.new(.5,.5)
		f.Position=UDim2.fromScale(x,y); f.Size=UDim2.fromScale(w,h)
		f.BackgroundColor3=color; f.BorderSizePixel=0; f.ZIndex=z; f.Parent=wheel
		return f
	end
	local function circular(frame)
		local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(.5,0); corner.Parent=frame
	end
	for spoke=0,2 do
		local arm=wheelPiece("Spoke",.5,.5,.78,.068,spokeBronze,1)
		arm.Rotation=60*spoke
	end
	local rim=wheelPiece("Open rim",.5,.5,.78,.78,rimGold,2)
	rim.BackgroundTransparency=1; circular(rim)
	local stroke=Instance.new("UIStroke"); stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	stroke.Color=rimGold; stroke.Thickness=8; stroke.Parent=rim
	for tooth=0,11 do
		local angle=tooth*pi/6
		local lug=wheelPiece("Rim tooth",.5+.444*cos(angle),.5+.444*sin(angle),.10,.073,rimGold,2)
		lug.Rotation=30*tooth+10
	end
	circular(wheelPiece("Bearing",.5,.5,.24,.24,bronze,3))
	circular(wheelPiece("Axle pin",.5,.5,.108,.108,pale,4))
	circular(wheelPiece("Balance weight",.282,.5,.117,.117,rimGold,3))
	game:GetService("CollectionService"):AddTag(wheel,"MasterOverworldClockWheel")
	for _,side in {-1,1} do
		-- The wedge's high end faces the centerline, above the full depth of the cornice.
		piece(m,"Blue metal roof",V(14,6,8.4),o*CF(side*4.18,32.5,0)*A(0,-side*pi/2,0),blue,metal,true,"Wedge")
	end
	piece(m,"Folded ridge cap",V(.84,.50,14.2),o*CF(0,35.42,0),Color3.fromRGB(58,87,120),metal,false)
	piece(m,"Finial socket",V(.58,1.02,1.02),o*CF(0,35.87,0)*A(0,0,pi/2),bronze,metal,false,"Disc")
	rod(m,"Lightning finial",o,V(0,36.03,0),V(0,41,0),.44,bronze,metal)
end

local function crystal(m,o,h,color)
	for n=0,3 do
		local a=n*pi/2
		piece(m,"Cut crystal facet",V(h*.29,h,h*.29),o*A(0,a,0)*CF(0,h/2,h*.14),color,glow,false,"Wedge")
	end
end

local function carvedPier(m,o,h)
	piece(m,"Dressed stone plinth",V(5,1.4,5),o*CF(0,.7,0),basalt,stone,true)
	piece(m,"Broken fluted shaft",V(3.6,h,3.6),o*CF(0,1.4+h/2,0),pale,Enum.Material.Sandstone,true)
	piece(m,"Residual copper collar",V(4.2,.75,4.2),o*CF(0,h+1.65,0),bronze,metal,false)
end

local function titan(m,o)
	-- The ruin precinct stands behind the west galleries on the island shelf.
	carvedPier(m,o*CF(33,0,-5),5.5)
	carvedPier(m,o*CF(-27,0,-8),8.2)
	piece(m,"Ruined inscription beam",V(13,2.5,3.5),o*CF(-19,1.25,-8)*A(0,.17,0),basalt,stone,true)
	for index=-2,2 do
		local a=index*.30
		local bay=o*CF(55*sin(a),0,55*(1-cos(a)))*A(0,-a,0)
		local h=index==-2 and 8 or (index==1 and 13 or 17)
		piece(m,"Stepped plinth",V(7,2,8),bay*CF(0,1,0),basalt,stone,true)
		piece(m,"Violet sandstone pier",V(4.8,h,5.4),bay*CF(0,2+h/2,0),Color3.fromRGB(99,77,126),Enum.Material.Sandstone,true)
		piece(m,"Fractured capital",V(6.4,1.2,6.5),bay*CF(0,2.6+h,0),bronze,metal,true)
		piece(m,"Engraved energy seam",V(.33,h*.71,.16),bay*CF(0,2+h/2,-2.74),purple,glow,false)
		if index%2==0 then crystal(m,bay*CF(0,h+5,0),5.5,purple) end
		if index<2 then
			local b=(index+1)*.30
			rod(m,"Terrace coping",o,V(55*sin(a),3,55*(1-cos(a))),V(55*sin(b),3,55*(1-cos(b))),2.4,basalt,stone)
		end
	end
end

local function basaltFaces(summit,peak,solid)
	return function(name,a,b,c,color,hot)
		-- Two halves share an altitude. Only the climbable summit owns collision.
		local ab,ac,bc=b-a,c-a,c-b
		if ab.Magnitude>=ac.Magnitude and ab.Magnitude>=bc.Magnitude then a,c=c,a
		elseif ac.Magnitude>=bc.Magnitude then a,b=b,a end
		ab,ac,bc=b-a,c-a,c-b
		local normal=ac:Cross(ab).Unit
		local back=bc.Unit
		local up=back:Cross(normal)
		local height=math.abs(ab:Dot(up))
		for _,half in {{b,normal,back},{c,-normal,-back}} do
			local corner=half[1]
			local length=math.abs((corner-a):Dot(back))
			if length>.025 then
				piece(summit,name,V(hot and .10 or .5,height,length),peak*CFrame.fromMatrix((a+corner)/2,half[2],up,half[3]),
					color,hot and glow or Enum.Material.Basalt,solid and not hot,"Wedge")
			end
		end
	end
end

-- Preserve the authored cover and walkable ramp cutout. The near caldera
-- used to read as a row of unbroken rectangles from the market and pitch.
-- Quarter turns put each broken face toward its principal approach.
local function calderaShoulders(parent)
	local world=parent.Parent
	local landmark=world.Map10Finishing.Landmark
	local ash=Color3.fromRGB(93,83,85)
	local iron=Color3.fromRGB(121,84,68)
	local cooled=Color3.fromRGB(71,65,74)
	local mica=Color3.fromRGB(103,87,84)
	for _,spec in {
		-- ridge, turn, left and right crest rises, seam offset, dip
		{0,3,7,4,  4,-.16}, {1,2,4,9,-5,.22}, {2,3,9,5, 1,-.12}, {3,2,4,6, 3,.17},
		{6,2,8,3, -3,.21}, {7,1,5,9, 4,-.19}, {8,0,6,4, -6,.14}, {9,0,3,7, 1,-.25},
	} do
		local id,turn,riseA,riseB,offset,dip=table.unpack(spec)
		local ridge=world["VolcanicRidge"..id]
		local outcrop=Instance.new("Model")
		outcrop.Name="Cinder shoulder "..id
		outcrop.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
		local frame=ridge.CFrame*A(0,turn*pi/2,0)
		local face=basaltFaces(outcrop,frame,false)
		local h=ridge.Size.Y/2
		local a,b=V(-19.9,h-.31,-19.9),V(19.9,h-.31,-19.9)
		local c,d=V(19.9,h-.31,19.9),V(-19.9,h-.31,19.9)
		local left,right=V(-11+offset,h+riseA,offset-4),V(9+offset,h+riseB,offset+4)
		face("Crown",a,b,left,cooled)
		face("Crown",b,right,left,ash)
		face("Crown",b,c,right,mica)
		face("Crown",c,d,right,cooled)
		face("Crown",d,left,right,iron)
		face("Crown",d,a,left,ash)
		-- Recover the existing two embedded wedges as opposing, shallow
		-- layers. Both broad bases sit in the cliff and project <3 studs.
		local fault=frame*CF(0,h*.45,20)*A(0,0,dip)
		for _,side in {-1,1} do
			local long=side==-1
			local wedge=landmark["LandmarkBasalt"..id..(long and "Long" or "Cut")]
			wedge.Size=V(long and 15 or 11,long and 3 or 2,h*(long and .88 or .70))
			wedge.CFrame=fault*CF(side*(wedge.Size.X/2+.92),0,wedge.Size.Y/2-.31)
				*A(pi/2,long and 0 or pi,0)
			wedge.Color=long and ash or mica
		end
		-- Warm cores shrink toward the foot of the cooling fracture. No
		-- lights, decorative floor hazards, extra colliders or exposed ends.
		local joint=V(.34,1,-.09)
		rod(outcrop,"Iron seam",fault,V(-.29,h*.38,-.09),joint,.96,Color3.fromRGB(226,108,45),glow)
		rod(outcrop,"Iron seam",fault,joint,V(-.52,-h*.28,-.09),.62,Color3.fromRGB(160,74,43),glow)
		outcrop.Parent=parent
	end
end

local function calderaSummit(region,peak)
	local summit=Instance.new("Model")
	summit.Name="Caldera summit"
	local face=basaltFaces(summit,peak,true)

	-- A breached southern lip and staggered spurs give the mountain an
	-- asymmetric profile without horizontal steps. All neighbors share vertices.
	-- Cut the western toe back from the over-shoulder view on the chain
	-- approach. All adjoining wedges share the same, newly seated vertices.
	local outer={V(28,-.7,0),V(23,-.7,17),V(9,-.7,28),V(-9,-.7,26),V(-17,-.7,17),
		V(-21,-.7,0),V(-16,-.7,-15),V(-8,-.7,-28),V(10,-.7,-26),V(24,-.7,-16)}
	local rim={V(10,39,-1),V(8,37,4),V(4,34,6),V(-1,36,6),V(-5,39,4),
		V(-7,41,-1),V(-4,43,-6),V(0,42,-8),V(5,40,-8),V(9,40,-5)}
	local spurs={[1]=V(21,16,2),[2]=V(18,12,14),[4]=V(-8,18,16),[5]=V(-12,14,11),[8]=V(-6,21,-18)}
	local palette={Color3.fromRGB(72,65,68),Color3.fromRGB(87,76,75),Color3.fromRGB(64,59,65),
		Color3.fromRGB(79,70,72),Color3.fromRGB(92,81,77)}
	local inner=Color3.fromRGB(56,44,47)
	local low=V(2,28,-1)
	-- Barycentric patches lie against individual rock faces. Their inner skin
	-- penetrates the basalt; exposed faces clear the rock by only .07 studs.
	local function exposure(a,b,c,patch,color)
		local normal=(b-a):Cross(c-a).Unit
		if normal.Y<0 then normal=-normal end
		local function onFace(uv)
			return a+(b-a)*uv.X+(c-a)*uv.Y+normal*.27
		end
		face("Breach exposure",onFace(patch[1]),onFace(patch[2]),onFace(patch[3]),color,true)
	end
	local uv=Vector2.new
	local amber,red=Color3.fromRGB(250,120,43),Color3.fromRGB(204,67,36)
	for i=1,#rim do
		local j=i%#rim+1
		local shade=palette[(i-1)%#palette+1]
		if spurs[i] then
			face("Eroded flank",outer[i],outer[j],spurs[i],shade)
			face("Eroded flank",spurs[i],outer[j],rim[i],shade:Lerp(inner,.14))
		else
			face("Eroded flank",outer[i],outer[j],rim[i],shade)
		end
		if spurs[j] then
			face("Eroded flank",outer[j],spurs[j],rim[i],shade)
			face("Eroded flank",spurs[j],rim[j],rim[i],shade)
		else
			face("Eroded flank",outer[j],rim[j],rim[i],shade)
		end
		face("Crater wall",rim[i],rim[j],low,inner)
		-- The broken lip runs around the low southern breach. A separate
		-- eastern cleft catches the side approach; most of the rim stays cold.
		local shoulder=spurs[j] or outer[j]
		if i==3 then
			exposure(rim[i],rim[j],shoulder,{uv(.35,.02),uv(.94,.015),uv(.28,.57)},red)
			exposure(rim[i],rim[j],shoulder,{uv(.03,.025),uv(.28,.02),uv(.17,.34)},amber)
			exposure(rim[i],rim[j],shoulder,{uv(.19,.65),uv(.27,.62),uv(.13,.81)},red)
			exposure(rim[i],rim[j],low,{uv(.06,.02),uv(.66,.02),uv(.22,.28)},red)
		elseif i==2 then
			exposure(rim[i],rim[j],shoulder,{uv(.38,.01),uv(.91,.01),uv(.46,.21)},amber)
		elseif i==1 then
			exposure(rim[i],rim[j],shoulder,{uv(.21,.01),uv(.78,.04),uv(.23,.62)},red)
			exposure(rim[i],rim[j],shoulder,{uv(.22,.67),uv(.29,.63),uv(.18,.78)},amber)
		end
	end
	piece(summit,"Summit vent",V(.22,4.6,4.6),peak*CF(2,31,-1)*A(0,0,pi/2),
		Color3.fromRGB(241,103,37),glow,false,"Disc")
	summit.Parent=region
end

local function groundCalderaRim(world)
	local plateau=world.VolcanoPlateau0
	local surface=plateau.Position.Y+plateau.Size.Y/2
	local east=world.Map10Finishing.East
	for i=0,10 do
		local shard=east["EastRimShard"..i]
		local cf,size=shard.CFrame,shard.Size
		-- Extend the tilted base below the plateau without moving the crown or its mineral seams.
		local rise=(math.abs(cf.RightVector.Y)*size.X+math.abs(cf.LookVector.Y)*size.Z)/2
		local extension=(cf.Position.Y+rise-surface+.25)/cf.UpVector.Y-size.Y/2
		if extension>0 then
			shard.Size=size+V(0,extension,0)
			shard.CFrame=cf*CF(0,-extension/2,0)
		end
	end
end

local function caldera(m,o)
	local rock=Color3.fromRGB(68,53,57)
	calderaSummit(m,o*CF(-40,0,-35))
	for i=0,7 do
		local angle=i*pi/4
		local slope=o*A(0,angle,0)
		piece(m,"Basalt vent apron",V(7.9,11,11),slope*CF(0,5.5,8)*A(0,pi,0),i%2==0 and rock or basalt,Enum.Material.Basalt,true,"Wedge")
		piece(m,"Inner caldera rim",V(4.5,3,4.5),slope*CF(0,10,3.9),basalt,stone,true)
	end
	piece(m,"Incandescent throat",V(.55,7,7),o*CF(0,9.4,0)*A(0,0,pi/2),ember,glow,false,"Disc")
	crystal(m,o*CF(11,0,-4)*A(0,0,-.23),6.5,ember)
	crystal(m,o*CF(13,0,-3)*A(.24,0,.14),3.8,Color3.fromRGB(199,62,51))
	-- Lava issues from the rim, then branches across the outer flank.
	local lava=Color3.fromRGB(222,83,42)
	for _,path in ipairs({
		{V(0,9.6,3),V(0,6.4,8.7),V(1.3,.28,15),V(3,.28,20),V(11,.28,29)},
		{V(3,.28,20),V(-1,.28,24),V(-5,.28,27)},
	}) do
		for i=2,#path do
			local a,b=path[i-1],path[i]
			local incline=CFrame.lookAt((a+b)/2,b)
			piece(m,"Cooled lava shoulder",V(2.2,.22,(b-a).Magnitude+.3),o*incline,basalt,stone,false)
			piece(m,"Molten tributary",V(.85,.12,(b-a).Magnitude+.12),o*incline*CF(0,.16,0),lava,glow,false)
		end
	end
	local vent=Instance.new("Attachment")
	vent.Parent=m:FindFirstChild("Incandescent throat")
	local sparks=Instance.new("ParticleEmitter")
	sparks.Name="Vent cinders"; sparks.Rate=1.5; sparks.Lifetime=NumberRange.new(1,1.6)
	sparks.Speed=NumberRange.new(2,4); sparks.Acceleration=V(.5,4,0); sparks.SpreadAngle=Vector2.new(20,20)
	sparks.Size=NumberSequence.new(.23,0); sparks.Color=ColorSequence.new(ember); sparks.LightEmission=.6
	sparks.Parent=vent
end

-- The west tether is a vertical chain, never a second walkable route.
-- Reuse all four forged rails of each authored link on both chains.
local function chainCrossing(parent)
	local world=parent.Parent
	local layout=require(game:GetService("ReplicatedStorage").Shared.CompactLayout)
	local crossing=Instance.new("Model")
	crossing.Name="Astral Chains"
	crossing.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	crossing:SetAttribute("Shore",layout.ShrineStart+V(0,0,7))
	local gold=Color3.fromRGB(240,184,84)
	local steel=Color3.fromRGB(94,94,135)
	local rail=Color3.fromRGB(54,51,82)
	local ivory=Color3.fromRGB(255,244,199)
	local aqua=Color3.fromRGB(102,233,227)
	local function forge(chain,i,pose,width,depth)
		for _,side in {-1,1} do
			local prefix="Chain"..chain.."_"..i
			local a,b=world[prefix.."A"..side],world[prefix.."B"..side]
			a.Size=V(.78,.84,depth-1.56)
			b.Size=V(width,.84,.78)
			a.CFrame=pose*CF(side*(width-.78)/2,0,0)
			b.CFrame=pose*CF(0,0,side*(depth-.78)/2)
			a.Color,b.Color=steel,rail
			a.Material,b.Material=metal,metal
			a.CanCollide,a.CanTouch,a.CanQuery=false,false,false
			b.CanCollide,b.CanTouch,b.CanQuery=false,false,false
			a.Parent,b.Parent=crossing,crossing
		end
	end
	local westStart=world.Map10Finishing.East.EastTetherAnchor2.Position
	local westEnd=world.Map10Finishing.East.EastTetherAnchor0.Position
	local function point(t)
		return westStart:Lerp(westEnd,t)-V(0,13*sin(pi*t),0)
	end
	for i=0,15 do
		local t=i/15
		local frame=CFrame.lookAt(point(t),point(t+.01))*A(0,0,i%2*pi/2)
		forge(0,i,frame,4.5,12.8)
	end

	-- The gold-capped plates are the only collision on the crossing.
	-- Gap, direction and climb vary. Every jump can be made at walk speed.
	local start=layout.ShrineStart+V(0,1.18,-3)
	local finish=layout.ShrineEnd+V(0,.9,4)
	local along=V(finish.X-start.X,0,finish.Z-start.Z).Unit
	local across=along:Cross(V(0,1,0))
	local drift={0,0,1,3.6,5,4,1,-1,-4,-5,-3.4,-.4,1.6,3,1,0}
	local rise={0,1.5,3.2,5.4,7.6,9.3,12.1,14.3,16,18.6,21,22.7,25.3,27.9,29.6,31.72}
	-- The two sockets are recessed behind the jump line. No rail, cable,
	-- touch trigger or invisible safety floor spans the gaps between links.
	for _,i in {1,3} do
		local top=if i==1 then finish else start
		local frame=CFrame.lookAt(top,top+along)
		local east=world.Map10Finishing.East
		local cap,foot=east["EastTetherClamp"..i],east["EastTetherAnchor"..i]
		local shift=if i==1 then -3.5 else 3.5
		cap.Size=V(9,.72,10)
		cap.CFrame=frame*CF(0,-.8,shift)
		foot.Size=V(7,4,9)
		foot.CFrame=frame*CF(0,-3.16,shift)
	end
	for i=0,15 do
		local pointAt=start:Lerp(finish,i/15)+across*drift[i+1]
		local top=V(pointAt.X,start.Y+rise[i+1],pointAt.Z)
		local pose=CFrame.lookAt(top,top+along)
		local rest=i%5==0
		local width=rest and 8.4 or (i%3==0 and 5.4 or 6.2)
		local depth=if i==0 or i==15 then 6 elseif rest then 5.2 elseif i%2==0 then 4 else 4.4
		forge(1,i,pose*CF(0,-.78,0),width,depth)
		local pad=piece(crossing,"Beat"..i,V(width,.36,depth),pose*CF(0,-.18,0),
			rest and Color3.fromRGB(102,85,141) or steel,Enum.Material.DiamondPlate,true)
		pad:SetAttribute("GroundSurface",true)
		pad:SetAttribute("BeatIndex",i)
		for _,side in {-1,1} do
			-- A folded gold lip is visible from below the next landing. The
			-- visible face stays inside the original depth of the jump plate.
			piece(crossing,"Strike edge",V(width,.085,.41),pose*CF(0,.0425,side*(depth/2-.205)),gold,metal,false).CastShadow=false
			if rest then
				piece(crossing,"Rest cuff",V(.32,1.18,depth-.08),pose*CF(side*(width/2+.16),-.53,0),
					Color3.fromRGB(54,177,176),metal,false).CastShadow=false
			end
			piece(crossing,"Chevron",V(.38,.055,1.57),pose*CF(side*.59,.027,0)*A(0,side*.85,0),
				rest and aqua or ivory,Enum.Material.SmoothPlastic,false).CastShadow=false
		end
	end

	-- A single low hazard marker. The plates communicate direction and rest
	-- points through their edges and shape, without a tutorial placard.
	local face=CF(layout.ShrineStart+V(-8,0,2))*A(0,rad(-15),0)
	piece(crossing,"Post",V(.56,3,.56),face*CF(0,1.5,0),bronze,metal,false)
	local board=piece(crossing,"Water hazard",V(7.4,1.9,.55),face*CF(0,3.25,-.08),basalt,stone,false)
	local gui=Instance.new("SurfaceGui")
	gui.Face=Enum.NormalId.Back
	gui.CanvasSize=Vector2.new(370,95)
	gui.Active=false
	gui.MaxDistance=55
	gui.LightInfluence=.23
	gui.Parent=board
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundTransparency=1
	label.Font=Enum.Font.GothamBold
	label.TextColor3=Color3.fromRGB(255,162,122)
	label.TextSize=40
	label.Text="DEADLY WATER"
	label.Parent=gui
	crossing.Parent=parent
end

local function fallingLight(m,o,frame,wide)
	local crown=Color3.fromRGB(139,123,174)
	local fracture=Color3.fromRGB(100,91,144)
	local silver=Color3.fromRGB(190,175,151)
	local channel=Color3.fromRGB(101,145,173)
	local f=o*frame
	local width=wide and 12 or 8.5
	local depth=wide and 7 or 8.5
	piece(m,"Amethyst shelf",V(width,1.8,depth),f*A(0,0,wide and .09 or -.1),crown,stone,false)
	piece(m,"Fractured shoulder",V(wide and 5.3 or 4.5,2.8,depth-.5),
		f*CF(width*.36,-.72,-1)*A(0,pi*.62,.16),fracture,stone,false,"Wedge")
	piece(m,"Outer fracture",V(wide and 3.7 or 4.6,2.3,5),
		f*CF(-width*.42,-.88,wide and -1.1 or 1.5)*A(0,-pi*.64,-.16),crown,stone,false,"Wedge")
	piece(m,"Sheltered fault",V(width-1.5,3.1,depth-1.05),f*CF(.1,-1.78,-.3)*A(0,.16,-.13),fracture,stone,false)
	piece(m,"Tapered keel",V(wide and 6.65 or 5.65,wide and 5 or 7.2,depth-1.2),
		f*CF(wide and 1.05 or -1.0,wide and -3.7 or -4.7,0)*A(pi,wide and .44 or -.24,0),blue,stone,false,"Wedge")
	piece(m,"Broken keel face",V(3.9,wide and 4.8 or 5.5,depth-2.35),
		f*CF(wide and -2.2 or 1.7,-3.45,-.85)*A(pi,-.48,-.22),basalt,stone,false,"Wedge")

	piece(m,"Crystal socket",V(.65,3.7,3.7),f*CF(-1.1,1.05,-1.2)*A(0,0,pi/2),silver,metal,false,"Disc")
	crystal(m,f*CF(-1.1,1.25,-1.2),wide and 4 or 4.7,purple)
	-- A narrow spillway connects the spring beneath the crystal to the dressed lip.
	local lipZ=depth/2+.34
	piece(m,"Aether runnel",V(1.75,.24,lipZ+1.18),f*CF(-1.1,1.04,(lipZ-1.18)/2),channel,Enum.Material.SmoothPlastic,false)
	local lip=piece(m,"Silver spillway lip",V(3.15,.64,1.15),f*CF(-1.1,.97,lipZ),silver,metal,false)
	local outlet=Instance.new("Attachment")
	outlet.Position=V(0,.16,.59); outlet.Parent=lip
	local foot=Instance.new("Attachment")
	foot.Position=V(wide and -.65 or .6,-(wide and 14 or 18),2.6); foot.Parent=lip
	local stream=Instance.new("Beam")
	stream.Name="Aether cascade"; stream.Attachment0=outlet; stream.Attachment1=foot
	stream.Width0=1.65; stream.Width1=.9; stream.FaceCamera=true; stream.Segments=3
	stream.Color=ColorSequence.new(Color3.fromRGB(141,203,223),purple); stream.LightEmission=.3
	stream.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.7,.4),NumberSequenceKeypoint.new(1,1)})
	stream.Parent=lip
end

-- The arch spans two seams in the octagonal steps. Offset its piers toward
-- the middle of the tread. The two outer facets need the same inset on the
-- lower diagonal steps. The remaining two sit directly on the round deck.
local function shrineSeats(m,world)
	local east=world.Map10Finishing.East
	local deck=world.FloatingShrine
	local function seat(name,step,width,depth,isFoot)
		local art=east[name]
		local base,frame
		if step then
			local offset=step.CFrame:PointToObjectSpace(art.Position)
			frame=step.CFrame*CF(offset.X,step.Size.Y/2,0)
			base=frame.Position.Y-.015
		else
			base=deck.Position.Y+deck.Size.X/2
			local point=V(art.Position.X,base,art.Position.Z)
			frame=CFrame.lookAt(point,point+art.CFrame.LookVector)
		end
		-- A flat foot sits flush. The collar enters the tilted crystal to
		-- cover the sloping underside without moving its painted inclusion.
		local top=art.Position.Y-art.Size.Y/2+(isFoot and 0 or .72)
		local band=.52
		local height=top-band-base
		piece(m,name.." pedestal",V(width,height,depth),
			frame*CF(0,base-frame.Position.Y+height/2,0),basalt,stone,false)
		piece(m,name.." collar",V(width+1.2,band,depth+1.2),
			frame*CF(0,top-frame.Position.Y-band/2,0),bronze,metal,false)
	end
	for _,side in {-1,1} do seat("EastPortalFoot"..side,world.ShrineTier16,7.6,6,true) end
	-- Retain the five alternating cuts, centered across the flat tread.
	-- Moving them down alone would leave one side hanging over the lip.
	local tread=world.ShrineTier16
	for i=0,4 do
		local rune=east["EastPortalRune"..i]
		local offset=tread.CFrame:PointToObjectSpace(rune.Position)
		local center=tread.CFrame*V(offset.X,(tread.Size.Y+rune.Size.Y)/2,0)
		rune.CFrame=CF(center)*rune.CFrame.Rotation
	end
	seat("EastCrystal0Facet0",nil,7.4,7.4)
	seat("EastCrystal1Facet0",world.ShrineTier07,6,5.6)
	seat("EastCrystal2Facet0",world.ShrineTier05,6.8,5.6)
	seat("EastCrystal3Facet0",nil,4.4,4.4)
end

local function sanctuary(m,o)
	fallingLight(m,o,CF(-32,31,27)*A(0,.28,0),true)
	fallingLight(m,o,CF(27,40,21)*A(0,-.38,0),false)
	local silver=Color3.fromRGB(164,183,210)
	local dusk=Color3.fromRGB(55,56,88)
	-- Suspend the astrolabe inside the existing EastPortal pillars and crown.
	o=o*CF(0,5,0)
	for i=0,15 do
		local a=i*pi/8
		local facet=o*CF(10*sin(a),20+10*cos(a),0)*A(0,0,-a)
		piece(m,"Astrolabe voussoir",V(4,1.8,3),facet,dusk,stone,true)
		piece(m,"Silver rim",V(3.8,.35,.45),facet*CF(0,.35,-1.65),silver,metal,false)
		if i%2==0 then piece(m,"Star rune",V(.45,1,.26),facet*CF(0,0,-1.63),purple,glow,false) end
	end
	for _,x in {-1,1} do
		rod(m,"Orbital chord",o,V(x*6,17,.4),V(x*2,24,.4),.17,silver,metal)
		rod(m,"Orbital chord",o,V(x*2,24,.4),V(0,21,.4),.17,silver,metal)
	end
	crystal(m,o*CF(0,18,0),3.4,purple)
end

local function seaFort(m,o)
	local masonry=Color3.fromRGB(141,146,132)
	local dressed=Color3.fromRGB(173,169,149)
	local footing=Color3.fromRGB(87,99,96)
	local timber=Color3.fromRGB(105,73,49)
	local shingle=Color3.fromRGB(67,93,97)
	for _,x in {-9.4,9.4} do
		piece(m,"Gate pier footing",V(8,2,9),o*CF(x,1,0),footing,stone,true)
		piece(m,"Limestone gate pier",V(7.2,9,8),o*CF(x,6.2,0),masonry,Enum.Material.Limestone,true)
		piece(m,"Cut-stone shoulder",V(7.7,1.05,8.65),o*CF(x,10.15,0),dressed,Enum.Material.Limestone,false)
		for _,side in {-1,1} do
			local face=o*CF(x,0,side*4)
			piece(m,"Battered pier face",V(4.8,6.4,1.65),face*CF(0,3.95,side*.46)*A(-side*.102,0,0),dressed,Enum.Material.Limestone,false)
			piece(m,"Batter coping",V(5.2,.55,1.30),face*CF(0,7.16,side*.43),dressed,stone,false)
			piece(m,"Signal recess",V(1.45,2.05,.28),face*CF(0,8.55,side*.12),footing,stone,false)
		end
	end
	piece(m,"Timber gate lintel",V(18.7,1.65,9.65),o*CF(0,9.55,0),timber,Enum.Material.Wood,true)
	for _,side in {-1,1} do
		piece(m,"Pitched sea-slate roof",V(10.95,.66,10.4),o*CF(side*4.9,12.25,0)*A(0,0,-side*.42),shingle,stone,true)
		for _,z in {-4.65,4.65} do
			rod(m,"Exposed gable brace",o,V(side*5.55,10.05,z),V(0,14.22,z),.52,timber,Enum.Material.Wood)
		end
	end
	piece(m,"Ridge flashing",V(.65,.36,10.5),o*CF(0,14.62,0),dressed,metal,false)

	-- The hoist is attached to the lighthouse-side pier, outside the open gate.
	rod(m,"Hoist upright",o,V(9.4,1.8,-4.75),V(9.4,9.65,-4.75),.64,timber,Enum.Material.Wood)
	rod(m,"Hoist jib",o,V(9.4,9.57,-3.9),V(9.4,9.57,-7.15),.68,timber,Enum.Material.Wood)
	rod(m,"Hoist knee brace",o,V(9.4,7.5,-4.44),V(9.4,9.38,-6.64),.48,timber,Enum.Material.Wood)
	rod(m,"Hoist rope",o,V(9.4,9.4,-6.95),V(9.4,5.50,-6.95),.13,bronze,metal)
	piece(m,"Hoist hook block",V(.45,.65,.40),o*CF(9.4,5.28,-6.95),footing,metal,false)
	piece(m,"Hoist winding drum",V(.55,2.45,2.45),o*CF(9.4,4.3,-5.12)*A(0,pi/2,0),bronze,metal,false,"Disc")
	piece(m,"Drum hub",V(.68,.85,.85),o*CF(9.4,4.3,-5.31)*A(0,pi/2,0),footing,metal,false,"Disc")

	-- A single level threshold runs straight through to the guarded shore edge.
	piece(m,"Shore lookout deck",V(13,.65,19),o*CF(0,-.075,3.5),timber,Enum.Material.WoodPlanks,true)
	for _,x in {-6.2,6.2} do
		piece(m,"Lookout side parapet",V(.6,2.7,8.85),o*CF(x,1.6,8.575),footing,stone,true)
	end
	piece(m,"Seaward parapet",V(13,2.7,.65),o*CF(0,1.6,12.675),footing,stone,true)
end

local function riggedCutter(m,o)
	local wood=Color3.fromRGB(116,78,55)
	for _,z in {-4,4} do piece(m,"Boat cradle",V(7,1,1.2),o*CF(0,.5,z),wood,Enum.Material.WoodPlanks,true) end
	piece(m,"Dry dock keel",V(3.6,2.2,13),o*CF(0,2.1,0),basalt,Enum.Material.WoodPlanks,true)
	for _,x in {-1,1} do
		piece(m,"Sheer strake",V(.65,2.8,14),o*CF(x*2,3.2,0)*A(0,0,-x*.18),wood,Enum.Material.WoodPlanks,true)
	end
	piece(m,"Foredeck",V(4.5,.5,12),o*CF(0,3.5,0),pale,Enum.Material.WoodPlanks,true)
	piece(m,"Raked bow",V(4.2,2.7,4),o*CF(0,2.8,-8),wood,Enum.Material.WoodPlanks,true,"Wedge")
	rod(m,"Mast",o,V(0,3.5,-1),V(0,20,-1),.55,wood,Enum.Material.Wood)
	rod(m,"Gaff",o,V(0,13,-1),V(0,18,4.6),.4,wood,Enum.Material.Wood)
	rod(m,"Forestay",o,V(0,19,-1),V(0,4,-9),.14,bronze,metal)
	rod(m,"Backstay",o,V(0,19,-1),V(0,4,6),.14,bronze,metal)
	piece(m,"Furled canvas",V(.75,1,5),o*CF(0,15.2,1.6)*A(-.72,0,0),pale,Enum.Material.Fabric,false)
end

local function coast(m,o)
	seaFort(m,o*CF(-33,0,0))
	riggedCutter(m,o*CF(-52,0,-.5)*A(0,.48,0))
	local brick=Color3.fromRGB(182,124,101)
	local iron=Color3.fromRGB(55,72,78)
	local function drum(name,base,height,width,col,mat)
		piece(m,name,V(height,width,width),o*CF(0,base+height/2,0)*A(0,0,pi/2),col,mat,true,"Disc")
	end
	drum("Breakwater footing",0,2,19,iron,stone)
	drum("Lighthouse lower drum",2,11,13,pale,Enum.Material.Limestone)
	drum("Harbor signal stripe",13,7,12.4,brick,Enum.Material.Brick)
	drum("Watchtower",20,10,11.5,pale,Enum.Material.Limestone)
	drum("Gallery balcony",30,1.4,15,iron,metal)
	drum("Lantern cap",39,1.5,12,iron,metal)
	for i=0,7 do
		local a=i*pi/4
		piece(m,"Lantern mullion",V(.6,7.8,.6),o*CF(5*sin(a),35.2,5*cos(a)),iron,metal,false)
	end
	piece(m,"Fresnel lens",V(4,4.6,4.6),o*CF(0,35,0)*A(0,0,pi/2),Color3.fromRGB(255,212,144),glow,false,"Disc")
	piece(m,"Keeper door",V(4,7,.4),o*CF(0,5.5,-6.4),iron,metal,false)

	-- The copper canopy sheds toward the gallery and has a solid weather surface.
	-- The tower drums support the decorative rail, windows and keeper's door.
	local lantern=Instance.new("Folder")
	lantern.Name="Lantern workshop"
	lantern.Parent=m
	local verdigris=Color3.fromRGB(71,105,106)
	local copper=Color3.fromRGB(114,142,133)
	local sandstone=Color3.fromRGB(201,173,136)
	local eaveHeight,roofRadius=40.48,7.35
	local peak=V(0,46.3,0)
	-- Close the underside of the roof overhang and seat it on the old lantern cap.
	piece(lantern,"Rolled copper soffit",V(.42,14.8,14.8),o*CF(0,40.28,0)*A(0,0,pi/2),verdigris,metal,false,"Disc")
	for i=0,7 do
		local a,b=i*pi/4,(i+1)*pi/4
		local u,v=V(cos(a),0,sin(a)),V(cos(b),0,sin(b))
		local left,right=u*roofRadius+V(0,eaveHeight,0),v*roofRadius+V(0,eaveHeight,0)
		local mid=(left+right)/2
		local slope=peak-mid
		-- Each pair of thin right triangles forms one full pitched copper panel.
		for _,edge in {left,right} do
			local across=mid-edge
			local frame=CFrame.fromMatrix((edge+peak)/2,slope.Unit:Cross(across.Unit),slope.Unit,across.Unit)
			piece(lantern,"Copper roof facet",V(.13,slope.Magnitude,across.Magnitude),o*frame,verdigris,metal,true,"Wedge")
		end
		rod(lantern,"Standing seam",o,left,peak,.14,copper,metal)
		local foot=u*7.03+V(0,31.4,0)
		local railTop=foot+V(0,2.15,0)
		piece(lantern,"Gallery stanchion",V(.23,2.15,.23),o*CF((foot+railTop)/2),iron,metal,false)
		rod(lantern,"Gallery handrail",o,railTop,v*7.03+V(0,33.55,0),.28,iron,metal)
	end
	piece(lantern,"Finial socket",V(.75,1.05,1.05),o*CF(0,46.35,0)*A(0,0,pi/2),bronze,metal,false,"Disc")
	piece(lantern,"Weather vane spindle",V(.22,1.9,.22),o*CF(0,47.48,0),bronze,metal,false)
	rod(lantern,"Pennant yard",o,V(-1.7,47.65,0),V(1.6,47.65,0),.17,iron,metal)

	for _,y in {33.0,37.0} do
		piece(lantern,"Lamp keeper ring",V(.32,4.95,4.95),o*CF(0,y,0)*A(0,0,pi/2),bronze,metal,false,"Disc")
	end
	for _,opening in {{0,24.6,5.75},{pi/2,16.4,6.2}} do
		local face=o*A(0,opening[1],0)*CF(0,opening[2],-opening[3])
		piece(lantern,"Watch slit",V(1.5,2.85,.19),face,iron,metal,false)
		piece(lantern,"Dressed window head",V(2.25,.46,.52),face*CF(0,1.61,-.03),sandstone,Enum.Material.Limestone,false)
		piece(lantern,"Window sill",V(2.12,.34,.58),face*CF(0,-1.55,-.04),pale,Enum.Material.Limestone,false)
	end
	piece(lantern,"Keeper door lintel",V(4.75,.54,.78),o*CF(0,9.25,-6.39),sandstone,Enum.Material.Limestone,false)
	piece(lantern,"Tarred oak door",V(3.35,6.5,.18),o*CF(0,5.4,-6.63),Color3.fromRGB(110,76,53),Enum.Material.WoodPlanks,false)
	piece(lantern,"Keeper latch",V(.51,.18,.29),o*CF(1.13,5.18,-6.79),bronze,metal,false)
end

-- Match the stone under each district's fittings. Preserve the collision
-- material's physical properties so a finish change cannot alter movement.
local function surfaceFinishes(world)
	local walk,landing=world.CoastalWalk,world.PierLanding
	landing.Color,landing.Material=walk.Color,walk.Material
	local limestone=Enum.Material.Limestone
	local paving={
		AcademyGarden=limestone, GardenCoast=limestone, GardenArena=limestone,
		AcademyAmphitheatre=limestone, CoastArena=limestone,
		VolcanoBridgeNorth=Enum.Material.Pavement, VolcanoBridgeSouth=Enum.Material.Pavement,
		FloatingShrine=Enum.Material.Marble, MusicStage=Enum.Material.Slate,
	}
	for _,p in world:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local finish=paving[p.Name]
		if p.Name:match("^ShrineTier") then finish=Enum.Material.Marble end
		if p.Name:match("^MusicTier") then finish=Enum.Material.Pavement end
		if finish and finish~=p.Material then
			if p.CanCollide then p.CustomPhysicalProperties=p.CurrentPhysicalProperties end
			p.Material=finish
		end
	end
end

local sites={
	golem={"Titan Stadium",titan,-92,0,90},
	ignis={"Inferno Caldera",caldera,51,-48,0},
	conductor={"Astral Sanctuary",sanctuary,-38,0,270},
	leviathan={"Stormbreak Coast",coast,26,44,0},
	metronome={"Chronos District",chronos,-21,-58,180},
}

return function(parent)
	surfaceFinishes(parent.Parent)
	groundCalderaRim(parent.Parent)
	calderaShoulders(parent)
	chainCrossing(parent)
	for _,boss in ipairs(Catalog.Entries) do
		local site=sites[boss.id]
		if site then
			local model=Instance.new("Model")
			model.Name=site[1]
			model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
			site[2](model,CF(boss.x+site[3],boss.y,boss.z+site[4])*A(0,rad(site[5]),0))
			if boss.id=="conductor" then shrineSeats(model,parent.Parent) end
			model.Parent=parent
		end
	end
end
