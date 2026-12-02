-- A side route off the timber pier. Discoveries unlock return travel from Nexus
-- during the local playtest session without spending or awarding profile currency.
local Players = game:GetService("Players")
local sites = {
    {"Chronos District", Vector3.new(-415,32,-328), Color3.fromRGB(87,161,203)},
    {"Titan Stadium", Vector3.new(-392,0,342), Color3.fromRGB(166,111,215)},
    {"Inferno Caldera", Vector3.new(302,32,-118), Color3.fromRGB(245,128,67)},
    {"Stormbreak Coast", Vector3.new(370,0,446), Color3.fromRGB(82,179,174)},
    {"Astral Sanctuary", Vector3.new(414,64,-420), Color3.fromRGB(158,145,245)},
    {"Tideglass Grotto", Vector3.new(106,0,649), Color3.fromRGB(122,220,205)},
}
local function stone(parent,name,size,cf,color,material,solid,class)
    local part = Instance.new(class or "Part")
    part.Name, part.Size, part.CFrame = name,size,cf
    part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch = true,solid,solid,false
    part.Material,part.Color,part.Parent = material,color,parent
    return part
end
local function placard(part, words)
    local sign = Instance.new("SurfaceGui")
    sign.Face = Enum.NormalId.Front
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
return function(parent,claimDaily,notify)
    local discoveries = {}
    Players.PlayerRemoving:Connect(function(player) discoveries[player]=nil end)
    local folder = Instance.new("Folder")
    folder.Name,folder.Parent = "Resonance Trail",parent
    grotto(folder)
    stone(folder,"Tide-school sparring deck",Vector3.new(47,1.2,33),CFrame.new(162,-.49,642.5),Color3.fromRGB(115,93,73),Enum.Material.WoodPlanks,true)
    for _,x in ipairs({142,162,182}) do
        stone(folder,"Tide-school pile",Vector3.new(2.3,14,2.3),CFrame.new(x,-6.9,656),Color3.fromRGB(77,71,61),Enum.Material.Wood,true)
    end
    local brass=Color3.fromRGB(163,133,81)
    local ink=Color3.fromRGB(38,57,68)
    stone(folder,"Survey console footing",Vector3.new(25.8,.55,3.4),CFrame.new(-271,32.275,-237.9),brass,Enum.Material.Metal,true)
    stone(folder,"Enamel console",Vector3.new(25.2,2.9,2.6),CFrame.new(-271,33.65,-237.9),ink,Enum.Material.Metal,true)
    local legend=stone(folder,"Station header",Vector3.new(25.3,.9,.38),CFrame.new(-271,35.65,-237),ink,Enum.Material.Metal,true)
    placard(legend,"NEXUS   /   RESONANCE TRANSIT")
    local daily=stone(folder,"Daily signal receiver",Vector3.new(3,4,3),CFrame.new(-245,34,-238),brass,Enum.Material.Metal,true)
    placard(daily,"DAILY SIGNAL")
    stone(folder,"Receiver dish",Vector3.new(.4,3.7,3.7),daily.CFrame*CFrame.new(0,2.5,0)*CFrame.Angles(0,0,1.25),ink,Enum.Material.Metal,true).Shape=Enum.PartType.Cylinder
    prompt(daily,"Receive daily signal","10 coins · local session",function(player)
        claimDaily(player,math.floor(os.time()/86400))
    end)
    local keeper=stone(folder,"Tidekeeper coat",Vector3.new(2,3.5,1.5),CFrame.new(111.5,2,645),Color3.fromRGB(40,72,82),Enum.Material.Fabric,true)
    stone(folder,"Diving helmet",Vector3.new(2.1,1.8,1.8),keeper.CFrame*CFrame.new(0,2.4,0),brass,Enum.Material.Metal,false)
    stone(folder,"Diving visor",Vector3.new(1.4,.8,.2),keeper.CFrame*CFrame.new(0,2.4,-.9),Color3.fromRGB(63,153,159),Enum.Material.Glass,false)
    prompt(keeper,"Talk","Tidekeeper",function(player)
        notify(player,"My apprentice spars on the deck east of here. Attune the tideglass to open a return route from Nexus City.")
    end)
    for i,site in ipairs(sites) do
        local name,point,color=table.unpack(site)
        local base=CFrame.new(point)
        if i < #sites then
            local support=workspace:Raycast(point+Vector3.new(0,8,0),Vector3.new(0,-14,0))
            if support then base=CFrame.new(point.X,support.Position.Y,point.Z) end
        end
        local pad=stone(folder,name.." survey plinth",Vector3.new(3.4,.8,3.4),base*CFrame.new(0,.4,0),brass,Enum.Material.Metal,true)
        local crystal=stone(folder,name.." resonance shard",Vector3.new(1.5,2.2,1.5),base*CFrame.new(0,2.4,0)*CFrame.Angles(.3,.6,.5),color,Enum.Material.Neon,false)
        local key="SurveyedRegion"..i
        crystal:SetAttribute("SurveyKey",key)
        prompt(crystal,"Attune crystal",name,function(player)
            discoveries[player]=discoveries[player] or {}
            if discoveries[player][i] then return end
            discoveries[player][i]=true
            player:SetAttribute(key,true)
            notify(player, i < 6 and (name.." survey started. Earn a defeat reward from the regional boss. Nexus return route unlocked.") or "Tideglass discovered. Nexus return route unlocked.")
        end)
        local terminal=stone(folder,"Return dial "..i,Vector3.new(3.7,1.15,.24),CFrame.new(-285+i*4,33.9,-239.33),ink,Enum.Material.Metal,false)
        placard(terminal,({"CHRONOS","TITAN","INFERNO","COAST","ASTRAL","TIDEGLASS"})[i])
        local dial=stone(folder,"Tuned enamel dial",Vector3.new(.25,1.15,1.15),terminal.CFrame*CFrame.new(0,1,-.06)*CFrame.Angles(0,math.pi/2,0),color,Enum.Material.Metal,false)
        dial.Shape=Enum.PartType.Cylinder
        terminal:SetAttribute("SurveyKey",key)
        terminal:SetAttribute("SurveyDial",true)
        local arrival=pad.Position+Vector3.new(0,4,0)
        prompt(terminal,"Travel",name,function(player,character)
            if discoveries[player] and discoveries[player][i] then character:PivotTo(CFrame.new(arrival)) end
        end)
    end
end
