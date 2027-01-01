-- A side route off the timber pier. Discoveries unlock return travel from Nexus
-- during the local playtest session without spending or awarding profile currency.
local Players = game:GetService("Players")
local replicated = game:GetService("ReplicatedStorage")
local surveys = require(replicated.Shared.SurveySites)
local bosses = {}
for _,boss in ipairs(require(replicated.Shared.BossCatalog).Entries) do
    bosses[boss.id]=boss
end
local function stone(parent,name,size,cf,color,material,solid,class)
    local part = Instance.new(class or "Part")
    part.Name, part.Size, part.CFrame = name,size,cf
    part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch = true,solid,solid,false
    part.Material,part.Color,part.Parent = material,color,parent
    return part
end
local function placard(part, words, face)
    local sign = Instance.new("SurfaceGui")
    sign.Face = face or Enum.NormalId.Front
    sign.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sign.PixelsPerStud = 42
    sign.MaxDistance = 75
    sign.LightInfluence = .2
    sign.Parent = part
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1,1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.TextColor3 = Color3.fromRGB(240,223,184)
    label.Text = words
    label.Parent = sign
end
-- Extrude a triangle in the rock face into at most two native wedges.
local function seaFacet(parent,name,origin,a,b,c,depth,color,material)
    local function length(p,q)
        return (q[1]-p[1])^2+(q[2]-p[2])^2
    end
    if length(a,b)>length(a,c) and length(a,b)>length(b,c) then a,c=c,a
    elseif length(a,c)>length(b,c) then a,b=b,a end
    local dx,dy=c[1]-b[1],c[2]-b[2]
    local distance=math.sqrt(dx*dx+dy*dy)
    local bx,by=dx/distance,dy/distance
    local signed=(b[1]-a[1])*by-(b[2]-a[2])*bx
    local turn=math.atan2(dy,dx)+(signed<0 and math.pi or 0)
    local yaw=signed<0 and -math.pi/2 or math.pi/2
    for index,edge in ipairs({b,c}) do
        local run=math.abs((edge[1]-a[1])*bx+(edge[2]-a[2])*by)
        if run>.001 then
            local frame=origin*CFrame.new((a[1]+edge[1])/2,(a[2]+edge[2])/2,0)
                *CFrame.Angles(0,0,turn)*CFrame.Angles(0,index==1 and yaw or -yaw,0)
            stone(parent,name,Vector3.new(depth,math.abs(signed),run),frame,color,material or Enum.Material.SmoothPlastic,true,"WedgePart")
        end
    end
end
local function grotto(parent)
    local origin = CFrame.new(106,0,647)
    local slate = Color3.fromRGB(93,117,121)
    local seabed = Color3.fromRGB(70,96,105)
    local wetStone = Color3.fromRGB(66,105,109)
    local cedar = Color3.fromRGB(133,105,75)
    local bronze = Color3.fromRGB(166,135,77)
    stone(parent,"Pier spur",Vector3.new(9,1,12),origin*CFrame.new(0,-.4,-15),cedar,Enum.Material.WoodPlanks,true)
    stone(parent,"Tidal shelf",Vector3.new(29,7,22),origin*CFrame.new(0,-3.5,0),slate,Enum.Material.Slate,true)

    -- The outline is drawn around an open throat, with a folded high point east of center.
    local inside={{-8,-1},{-7.8,5.5},{-5.8,9.8},{-1.4,12.1},{3.4,11.8},{6.6,9.2},{7.9,5.7},{8,-1}}
    local outside={{-14.4,-1},{-14.1,6.5},{-11.8,12.5},{-6.7,15.5},{2.6,17.4},{10.7,14.5},{14,8.7},{14.4,-1}}
    local depths={18,17.5,16.5,15.5,15.5,17,18}
    local strata={seabed,slate,Color3.fromRGB(107,130,128),Color3.fromRGB(111,137,132),
        Color3.fromRGB(120,141,133),slate,wetStone}
    for i=1,#inside-1 do
        local offset=origin*CFrame.new(0,0,1.4)
        seaFacet(parent,"Sea-cut arch",offset,outside[i],inside[i],inside[i+1],depths[i],strata[i])
        seaFacet(parent,"Sea-cut arch",offset,outside[i],inside[i+1],outside[i+1],depths[i],strata[i])
    end
    -- Short, flat-crested beds wrap back into the parent rock. The upper arch
    -- stays exposed above the tide line rather than carrying independent fins.
    local function shoreBed(side,z,width,yaw,profile,color,material)
        local crossSection=table.create(#profile)
        for i,point in ipairs(profile) do crossSection[i]={point[1]*side,point[2]} end
        local bed=origin*CFrame.new(side*12.6,0,z)*CFrame.Angles(0,math.rad(yaw),0)
        for i=2,#profile-1 do
            seaFacet(parent,"Weathered shore bed",bed,crossSection[1],crossSection[i],crossSection[i+1],width,color,material)
        end
    end
    local tideStone=Color3.fromRGB(121,131,121)
    local saltStone=Color3.fromRGB(150,152,132)
    local bedrock=Color3.fromRGB(104,125,126)
    shoreBed(1,-5.8,11.5,-9,{{-1.9,-5.2},{6.0,-5.2},{4.9,-.65},{-.85,1.15}},bedrock,Enum.Material.Slate)
    shoreBed(1,4.4,13,8,{{-1.5,-5.3},{6.4,-5.3},{5.5,-1.15},{-.6,.45}},tideStone,Enum.Material.Slate)
    shoreBed(1,-3.6,12.2,11,{{-1.5,-.85},{4.15,-1.23},{3.05,3.65},{-.8,4.45}},saltStone,Enum.Material.Limestone)
    shoreBed(1,6.9,7.7,-13,{{-1.2,-1.6},{4.25,-1.75},{3.45,2.1},{-.9,3.55}},tideStone,Enum.Material.Limestone)
    shoreBed(1,2.0,7.6,-5,{{-.75,2.2},{2.75,2.45},{1.85,5.4},{-1.1,6.25}},tideStone,Enum.Material.Limestone)
    shoreBed(-1,-4.3,12.2,-8,{{-1.2,-5.2},{5.85,-5.2},{4.2,-.65},{-.7,2.2}},bedrock,Enum.Material.Slate)
    shoreBed(-1,4.8,11,12,{{-1.4,-4.65},{5.2,-4.8},{3.65,.2},{-1.2,3.8}},saltStone,Enum.Material.Limestone)

    -- A low chart bench and framed cedar backboard make the Keeper's shelter readable from the pier.
    local nook=origin*CFrame.new(5.3,0,6.9)
    stone(parent,"Keeper chart bench",Vector3.new(4.1,.21,1.55),nook*CFrame.new(0,1.25,0),cedar,Enum.Material.WoodPlanks,false)
    stone(parent,"Keeper alcove back",Vector3.new(4.1,3.25,.34),nook*CFrame.new(0,2.2,.64),seabed,Enum.Material.SmoothPlastic,false)
    stone(parent,"Alcove bronze header",Vector3.new(4.3,.25,.42),nook*CFrame.new(0,3.86,.46),bronze,Enum.Material.Metal,false)
    for _,side in {-1,1} do
        stone(parent,"Keeper timber frame",Vector3.new(.24,3.8,.36),nook*CFrame.new(side*2,.5+1.65,.42),cedar,Enum.Material.Wood,false)
    end
    for _,x in {-3.7,3.7} do
        stone(parent,"Landing oak socket",Vector3.new(.65,1.3,.65),origin*CFrame.new(x,.55,-10.3),
            cedar,Enum.Material.Wood,false)
        stone(parent,"Landing brass socket cap",Vector3.new(.8,.23,.8),origin*CFrame.new(x,1.23,-10.3),
            bronze,Enum.Material.Metal,false)
    end
end
local function prompt(part,verb,label,callback)
    local p = Instance.new("ProximityPrompt")
    p.ActionText,p.ObjectText,p.HoldDuration,p.MaxActivationDistance = verb,label,.45,9
    p.Parent = part
    p.Triggered:Connect(function(player)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local human = character and character:FindFirstChildOfClass("Humanoid")
        if root and human and human.Health > 0 and (root.Position-part.Position).Magnitude <= 11 then
            callback(player,character)
        end
    end)
end

local function tidekeeper(parent)
    local shell=Color3.fromRGB(195,151,90)
    local brass=Color3.fromRGB(226,185,114)
    local enamel=Color3.fromRGB(109,150,146)
    local rubber=Color3.fromRGB(62,69,67)
    local canvas=Color3.fromRGB(172,154,120)
    local canvasSleeve=Color3.fromRGB(212,189,149)
    local matte,metal=Enum.Material.SmoothPlastic,Enum.Material.Metal
    local model=Instance.new("Model")
    model.Name,model.ModelStreamingMode="Tidekeeper survey gear",Enum.ModelStreamingMode.Atomic
    local keeper=stone(model,"Tidekeeper coat",Vector3.new(1.76,2.15,1.3),CFrame.new(111.5,2,645),enamel,matte,true)
    local function kit(name,x,y,z,sx,sy,sz,color,material,rotation,shape)
        local part=stone(model,name,Vector3.new(sx,sy,sz),keeper.CFrame*CFrame.new(x,y,z)
            *(rotation or CFrame.new()),color,material,false)
        if shape then part.Shape=shape end
        return part
    end
    local cylinder=Enum.PartType.Cylinder
    for _,side in {-1,1} do
        kit("Canvas trouser",side*.46,-1.07,.03,.72,1.48,.82,canvas,matte,CFrame.Angles(0,0,side*.065))
        kit("Diving boot",side*.49,-1.79,-.14,.76,.42,1.12,rubber,matte)
        kit("Coat sleeve",side*.98,.37,0,.57,1.12,.63,canvasSleeve,matte,CFrame.Angles(0,0,side*.28))
        local y,z=side==-1 and -.12 or -.38,side==-1 and -.53 or -.16
        kit("Diving cuff",side*1.15,y,z,.48,.67,.52,canvas,matte,CFrame.Angles(side==-1 and .72 or .16,0,side*.1))
        kit("Work glove",side*1.17,y-.22,z-.27,.43,.44,.47,rubber,matte,nil,Enum.PartType.Ball)
        kit("Helmet lamp housing",side*.84,1.97,-.09,.3,.57,.57,shell,metal,nil,cylinder)
        kit("Helmet lamp lens",side*1.01,1.97,-.09,.09,.35,.35,Color3.fromRGB(230,198,130),Enum.Material.SmoothPlastic,nil,cylinder)
    end
    kit("Survey belt",0,-.58,-.015,1.82,.25,1.34,Color3.fromRGB(140,105,71),matte)
    kit("Helmet collar",0,1.12,.015,.24,1.52,1.52,brass,matte,CFrame.Angles(0,0,math.pi/2),cylinder)
    kit("Brass diving helmet",0,1.94,0,1.77,1.62,1.73,shell,matte,nil,Enum.PartType.Ball)
    local face=CFrame.Angles(0,math.pi/2,0)
    kit("Porthole bezel",0,1.95,-.79,.21,1.15,1.15,brass,metal,face,cylinder)
    kit("Blue porthole",0,1.95,-.91,.065,.91,.91,Color3.fromRGB(88,154,160),Enum.Material.SmoothPlastic,face,cylinder)
    local chartFrame=CFrame.Angles(math.rad(-14),0,math.rad(-11))
    local chart=kit("Survey chart backing",-1.18,-.2,-.99,1.08,.72,.12,rubber,Enum.Material.Wood,chartFrame)
    local paper=Color3.fromRGB(224,206,155)
    stone(model,"Tide chart",Vector3.new(.95,.61,.025),chart.CFrame*CFrame.new(0,0,-.072),paper,Enum.Material.SmoothPlastic,false)
    stone(model,"Sounding line",Vector3.new(.56,.045,.025),chart.CFrame*CFrame.new(-.04,.08,-.089)
        *CFrame.Angles(0,0,.19),enamel,Enum.Material.SmoothPlastic,false)
    stone(model,"Sounding mark",Vector3.new(.13,.13,.025),chart.CFrame*CFrame.new(.19,-.065,-.09),shell,Enum.Material.SmoothPlastic,false)
    model.Parent=parent
    return keeper
end

-- The expedition reads the installed decks. All new stonework is facing
-- only. The original decks remain the surface for walking, combat and AI.
local function trailLinks(parent,world)
    local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
    local mat=Enum.Material
    local brass,slate=rgb(188,145,84),rgb(91,82,100)
    local teal=rgb(46,89,96)
    local model=Instance.new("Model")
    model.Name="Trail links"
    model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    local function paint(name,size,frame,tint,material)
        local p=stone(model,name,size,frame,tint,material,false)
        p.CastShadow=false
        return p
    end
    local function disc(name,x,y,z,diameter,height,tint,finish)
        local p=paint(name,v(height,diameter,diameter),cf(x,y+height/2,z)*CFrame.Angles(0,0,math.pi/2),tint,finish or mat.Slate)
        p.Shape=Enum.PartType.Cylinder
    end

    -- The ramp finish comes from Regions. Carry the same limestone onto
    -- the decorative paving at each end, leaving physical decks untouched.
    local stage=world.MasterOverworld
    local road=world.GardenNorth
    local function paving(p)
        p.Color,p.Material=road.Color,road.Material
    end
    paving(stage.NexusCity.TempoLanding.Paving)
    paving(world.CoastalWalk)
    paving(world.PierLanding)
    for _,p in stage["Nexus record walk"]:GetChildren() do
        if math.min(p.Size.X,p.Size.Z)>1 then paving(p) else p.Color=teal end
    end
    for _,p in stage["Stormbreak Coast approach"]:GetChildren() do
        if p.Name=="Limestone walk" then paving(p) end
        if p.Name=="Limestone edge" then p.Color=teal end
    end
    -- Continue the sixteen-stud walking lane down the full ramp width.
    -- Set the Academy threshold back from the overlapping north promenade.
    for _,deck in {world.AcademyGarden,world.GardenCoast} do
        local endInset=if deck==world.AcademyGarden then 3.7 else .15
        local lane=if deck==world.AcademyGarden then 13.3 else 8.3
        local half=deck.Size.Z/2
        local top=deck.Size.Y/2+.04
        for _,side in {-1,1} do
            paint(deck.Name.." line",v(.8,.08,deck.Size.Z-endInset-.15),
                deck.CFrame*cf(side*lane,top,(.15-endInset)/2),teal,mat.SmoothPlastic)
        end
        for _,z in {-half+.65,half-endInset-.5} do
            paint("Brass sill",v(2*lane-.8,.08,.8),deck.CFrame*cf(0,top,z),brass,mat.Metal)
        end
    end

    -- The 25 studs between the promenade and the coast ramp are still
    -- playable PvP grass. Let the turf show through the coral lane marks.
    for _,side in {-1,1} do
        for i=0,3 do
            paint("Coral crossing",v(1.6,.12,4.2),cf(-9+side*8.2,16.06,128.5+6*i)
                *CFrame.Angles(0,side*-.32,0),rgb(195,88,73),mat.SmoothPlastic)
        end
    end
    -- The garden route passes either side of the palm. A bronze planter
    -- edge frames the existing raised turf without adding another step.
    local island=world.GardenIsland3
    disc("Palm kerb",island.Position.X,16,island.Position.Z,island.Size.Z+1.8,.38,rgb(151,99,66))

    -- Pick up the guard hardware in the deck finish. Stripe centers are
    -- measured in each live deck's tilted frame, including the south ramp.
    local finish=world.VolcanoBridgeNorth.Material
    for _,deck in {world.VolcanoBridgeNorth,world.VolcanoBridgeSouth} do
        deck.Color=slate
        for _,side in {-1,1} do
            paint("Bridge edge",v(.65,.075,deck.Size.Z-.6),
                deck.CFrame*cf(side*(deck.Size.X/2-2),deck.Size.Y/2+.0375,0),brass,mat.Metal)
        end
    end
    local south=world.VolcanoBridgeSouth
    for _,z in {-south.Size.Z/2+3.5,south.Size.Z/2-1} do
        paint("Bridge sill",v(south.Size.X-4.65,.075,.8),
            south.CFrame*cf(0,south.Size.Y/2+.0375,z),brass,mat.Metal)
    end
    paint("Stage aisle",v(18,.15,89),cf(8,32.075,-188.5),slate,finish)
    for _,side in {-1,1} do
        paint("Aisle piping",v(.55,.07,70),cf(8+side*8,32.185,-196),brass,mat.Metal)
    end
    for _,point in {v(8,32,-144),v(90,32,-133)} do
        disc("Brass turn",point.X,32,point.Z,28,.26,brass)
        disc("Slate turn",point.X,32.26,point.Z,25.6,.08,slate,finish)
    end

    -- In the caldera, break the paving into short stone sleepers to follow
    -- the irregular pass north of the summit. The ochre fork ends just
    -- short of the survey plinth. Violet leads to the chain departure.
    local function run(name,points,color)
        for i=2,#points do
            local a,b=points[i-1],points[i]
            local delta=b-a
            local count=math.ceil(delta.Magnitude/8)
            for j=1,count do
                local center=a+delta*((j-.5)/count)
                -- Fan the two stones at each bend toward the bisector. If
                -- left square their inside corners overlap at sharp turns.
                local heading=delta.Unit
                if j==1 and i>2 then
                    heading=heading:Lerp((a-points[i-2]).Unit,.4)
                elseif j==count and i<#points then
                    heading=heading:Lerp((points[i+1]-b).Unit,.4)
                end
                local yaw=math.atan2(heading.X,heading.Z)
                paint(name,v(7,.22,delta.Magnitude/count*.72),
                    cf(center.X,32.11,center.Z)*CFrame.Angles(0,yaw,0),color,mat.Slate)
            end
        end
    end
    -- The lava is three layers of decorative strips, above ankle height.
    -- Terminate each at a high basalt lip on either side of the crossing.
    -- This leaves a continuous low tread, with no fire through the joints.
    local violet=rgb(145,129,177)
    local function crossing(index,x,z,tint)
        local east=world.Map10Finishing.East
        local key="EastLava"..index
        local river=east[key.."Shoulder"]
        local offset=river.CFrame:PointToObjectSpace(v(x,32,z)).Z
        local span=river.Size.X+1
        local frame=river.CFrame*cf(0,32-river.Position.Y,offset)
        for _,layer in {"Shoulder","Melt","Heart"} do
            local part=east[key..layer]
            local origin,size=part.CFrame,part.Size
            local far=part:Clone()
            far.Name=part.Name.."Return"
            for _,side in {-1,1} do
                local segment=if side<0 then part else far
                local length=size.Z/2-side*offset-5
                segment.Size=v(size.X,size.Y,length)
                segment.CFrame=origin*cf(0,0,side*(size.Z-length)/2)
            end
            far.Parent=east
        end
        paint("Basalt crossing "..index,v(span,.2,8.4),frame*cf(0,.1,0),rgb(65,59,69),mat.Basalt)
        for _,side in {-1,1} do
            paint("Basalt lip",v(span,.94,.8),frame*cf(0,.47,side*4.6),rgb(88,78,87),mat.Basalt)
        end
        local width=span/3
        for i=-1,1 do
            paint("Crossing tread",v(width-.26,.15,7.6),frame*cf(i*width,.275,0),tint,mat.Slate)
        end
    end
    crossing(12,106,-117,brass)
    crossing(0,139,-186,violet)
    crossing(17,192,-188,violet)
    crossing(6,155,40,brass)
    run("Survey stone",{v(100,0,-123),v(102,0,-120)},brass)
    run("Summit trail",{v(100,0,-143),v(120,0,-183),v(129,0,-187)},violet)
    run("Summit trail",{v(148,0,-185),v(185,0,-187)},violet)
    run("Summit trail",{v(198,0,-194),v(214,0,-205),v(214,0,-246)},violet)
    -- Cross the first lava seam directly, then turn around the end of the
    -- next tributary instead of running up its glowing centerline.
    run("South trail",{v(137,0,40),v(146,0,42)},brass)
    run("South trail",{v(164,0,38),v(187,0,34),v(192,0,17),
        v(183,0,2),v(162,0,-21),v(162,0,-36)},brass)
    model.Parent=parent
end

return function(parent,claimDaily,notify,persistentDaily)
    local discoveries = {}
    Players.PlayerRemoving:Connect(function(player) discoveries[player]=nil end)
    local folder = Instance.new("Folder")
    folder.Name,folder.Parent = "Resonance Trail",parent
    if parent.Parent then trailLinks(folder,parent.Parent) end
    grotto(folder)
    stone(folder,"Tide-school sparring deck",Vector3.new(47,1.2,33),CFrame.new(162,-.49,642.5),Color3.fromRGB(115,93,73),Enum.Material.WoodPlanks,true)
    for _,x in ipairs({142,162,182}) do
        stone(folder,"Tide-school pile",Vector3.new(2.3,14,2.3),CFrame.new(x,-6.9,656),Color3.fromRGB(77,71,61),Enum.Material.Wood,true)
    end
    local brass=Color3.fromRGB(163,133,81)
    local ink=Color3.fromRGB(38,57,68)
    stone(folder,"Survey console footing",Vector3.new(25.8,.55,3.4),CFrame.new(-271,32.275,-237.9),brass,Enum.Material.Metal,true)
    stone(folder,"Enamel console",Vector3.new(25.2,2.9,2.6),CFrame.new(-271,33.65,-237.9),ink,Enum.Material.Metal,true)
    local legend=stone(folder,"Station header",Vector3.new(25.3,.9,.38),CFrame.new(-271,35.55,-237),ink,Enum.Material.Metal,true)
    placard(legend,"NEXUS   /   RESONANCE TRANSIT")
    placard(legend,"TRANSIT   /   DIALS ON THE OTHER SIDE",Enum.NormalId.Back)
    local daily=stone(folder,"Daily signal receiver",Vector3.new(3,4,3),CFrame.new(-245,34,-238),ink,Enum.Material.Metal,true)
    -- The receiver cabinet is the only solid part. The roofline carries its identity above a nearby avatar.
    local function receiverPiece(name,x,y,z,sx,sy,sz,color,angle)
        return stone(folder,name,Vector3.new(sx,sy,sz),daily.CFrame*CFrame.new(x,y,z)*CFrame.Angles(0,0,angle or 0),
            color,Enum.Material.Metal,false)
    end
    receiverPiece("Receiver plinth",0,-1.83,0,3.35,.34,3.32,brass)
    receiverPiece("Radio cabinet lip",0,1.88,0,3.3,.22,3.2,brass)
    local display=receiverPiece("Signal tuning scale",0,.64,-1.53,2.48,.93,.12,ink)
    placard(display,"FM   /   NEXUS")
    for i=1,4 do
        receiverPiece("Loudspeaker grille",0,.03-i*.23,-1.53,2.37,.095,.12,brass)
    end
    receiverPiece("Antenna mast",-1.17,4.16,.65,.21,4.45,.21,brass)
    receiverPiece("Mast brace",-.80,2.82,.65,.12,1.85,.12,brass,-.43)
    local sign=receiverPiece("Daily signal nameplate",.62,4.96,.65,4.5,1.05,.18,ink)
    local title=claimDaily and "DAILY SIGNAL" or "NEXUS RADIO"
    placard(sign,title)
    placard(sign,title,Enum.NormalId.Back)
    receiverPiece("Aerial boom",-1.17,6.27,.65,3.65,.14,.14,brass,.15)
    for i=0,3 do
        receiverPiece("Aerial element",-2.64+i*.93,6.05+i*.14,.65,.13,.13,2.6-i*.44,ink)
    end
    if claimDaily then
        daily:SetAttribute("DailySignal",true)
        daily:SetAttribute("PersistentDailySignal",persistentDaily)
        prompt(daily,"Receive daily signal","Daily rewards",function(player)
            claimDaily(player,math.floor(workspace:GetServerTimeNow()/86400))
        end)
    else
        prompt(daily,"Listen","Nexus Radio",function(player)
            notify(player,"Hold CHRONOS at the dials to the west.\nMeet at the crystal and attune it.")
        end)
    end
    local keeper=tidekeeper(folder)
    prompt(keeper,"Talk","Tidekeeper",function(player)
        notify(player,"My apprentice spars on the deck east of here. Attune the tideglass to open a return route from Nexus City.")
    end)
    for i,site in ipairs(surveys.Entries) do
        local name,point,color=site.name,site.origin,site.color
        local boss=bosses[site.boss]
        local base=CFrame.new(point)
        if site.boss then
            local support=workspace:Raycast(point+Vector3.new(0,8,0),Vector3.new(0,-14,0))
            if support then base=CFrame.new(point.X,support.Position.Y,point.Z) end
        end
        local pad=stone(folder,name.." survey plinth",Vector3.new(3.4,.8,3.4),base*CFrame.new(0,.4,0),brass,Enum.Material.Metal,true)
        local crystal=stone(folder,name.." resonance shard",Vector3.new(1.5,2.2,1.5),base*CFrame.new(surveys.CrystalOffset)*CFrame.Angles(.3,.6,.5),color,Enum.Material.Neon,false)
        local key="SurveyedRegion"..i
        local clearKey="ClearedSurvey"..i
        crystal:SetAttribute("SurveyKey",key)
        if boss then
            crystal:SetAttribute("SurveyBossName",boss.name)
            crystal:SetAttribute("SurveyClearKey",clearKey)
        end
        prompt(crystal,"Attune crystal",name,function(player)
            discoveries[player]=discoveries[player] or {}
            if discoveries[player][i] then
                if boss and not player:GetAttribute(clearKey) then
                    replicated.ScreamRemotes.Effect:FireClient(player,"SurveyBossGuide",nil,boss.id)
                end
                return
            end
            discoveries[player][i]=true
            player:SetAttribute(key,true)
            notify(player, boss and (name.." survey started. Earn a defeat reward from "..boss.name
                .." (rewards at Lv "..boss.level.."+). Hold again to guide there. Nexus return route unlocked.")
                or "Tideglass discovered. Nexus return route unlocked.")
        end)
        local terminal=stone(folder,"Return dial "..i,Vector3.new(3.7,1.15,.24),CFrame.new(-285+i*4,33.9,-239.33),ink,Enum.Material.Metal,false)
        placard(terminal,site.dial)
        local dial=stone(folder,"Tuned enamel dial",Vector3.new(.25,1.15,1.15),terminal.CFrame*CFrame.new(0,1,-.06)*CFrame.Angles(0,math.pi/2,0),color,Enum.Material.Metal,false)
        dial.Shape=Enum.PartType.Cylinder
        terminal:SetAttribute("SurveyKey",key)
        terminal:SetAttribute("SurveyDial",true)
        terminal:SetAttribute("GuidePlaceId",site.id)
        local arrival=pad.Position+surveys.ApproachOffset+Vector3.new(0,4,0)
        prompt(terminal,"Travel",name,function(player,character)
            if discoveries[player] and discoveries[player][i] then character:PivotTo(CFrame.new(arrival)) end
        end)
    end
end
