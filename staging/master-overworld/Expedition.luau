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
local function grotto(parent)
    local origin = CFrame.new(106,0,647)
    local slate = Color3.fromRGB(74,91,105)
    stone(parent,"Pier spur",Vector3.new(9,1,12),origin*CFrame.new(0,-.4,-15),Color3.fromRGB(139,108,78),Enum.Material.WoodPlanks,true)
    stone(parent,"Tidal shelf",Vector3.new(29,7,22),origin*CFrame.new(0,-3.5,0),slate,Enum.Material.Slate,true)
    for i,side in ipairs({-1,1}) do
        stone(parent,"Wave-cut jamb",Vector3.new(6,15,18),origin*CFrame.new(side*11,5,1)*CFrame.Angles(0,0,math.rad(side*9)),slate,Enum.Material.Rock,true)
        stone(parent,"Shelving cap",Vector3.new(16,5,18),origin*CFrame.new(side*6,13+i*.4,1)*CFrame.Angles(0,0,math.rad(side*8)),Color3.fromRGB(100,119,126),Enum.Material.Slate,true)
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
