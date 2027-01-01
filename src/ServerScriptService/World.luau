local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local TrainingRules=require(game:GetService("ReplicatedStorage").Shared.TrainingRules)
local InteractionRules=require(game:GetService("ReplicatedStorage").Shared.InteractionRules)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local Collection=game:GetService("CollectionService")

local World = {}
World.ZoneMin = Config.ZoneMin
World.ZoneMax = Config.ZoneMax
World.SafeSpawn = Config.CompactCity and CFrame.new(Config.CityLayout.Spawn) or CFrame.new(-600, 4, 210)
World.Cars = {}
local PhysicsService=game:GetService("PhysicsService")
local City=require(script.Parent.City)
local SupportingNPCs=require(script.Parent.SupportingNPCs)
World.Bots = {}
World.WalkPoints = {}
World.ActivityPoints = {}
World.Seats = {}

local rng = Random.new(8044)
local C = {
    road = Color3.fromRGB(43, 48, 54), concrete = Color3.fromRGB(184, 183, 171),
    gold = Color3.fromRGB(247, 192, 59), glass = Color3.fromRGB(76, 139, 159),
    dark = Color3.fromRGB(30, 50, 52), green = Color3.fromRGB(60, 126, 79),
}

local function part(parent, name, size, cf, color, material, solid)
    local p = Instance.new("Part")
    p.Name, p.Size = name, size
    p.CFrame = typeof(cf) == "CFrame" and cf or CFrame.new(cf)
    p.Anchored = true
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.CanCollide = solid ~= false
    p.CanQuery = solid ~= false
    p.Parent = parent
    return p
end

local function billboard(parent, words, offset, width)
    local gui = Instance.new("BillboardGui")
    gui.Name = "Label"
    gui.Size = UDim2.fromOffset(math.min(width or 150, 180), 30)
    gui.StudsOffsetWorldSpace = offset
    gui.AlwaysOnTop = false
    gui.MaxDistance = 24
    gui.Parent = parent
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundColor3 = C.dark
    text.BackgroundTransparency = 0.12
    text.TextColor3 = Color3.fromRGB(255, 247, 218)
    text.Font = Enum.Font.GothamBold
    text.TextSize = 12
    text.TextWrapped = true
    text.Text = words
    text.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = text
    return text
end

-- Identity and damaged health have separate lanes; speech keeps its original helper.
local function nameplate(parent, words)
    local gui=Instance.new("BillboardGui")
    gui.Name="Nameplate";gui.Size=UDim2.fromOffset(180,60)
    gui.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)
    gui.AlwaysOnTop=false;gui.MaxDistance=18;gui.LightInfluence=0;gui.Parent=parent
    local panel=Instance.new("Frame")
    panel.Name="Plate";panel.Size=UDim2.fromOffset(180,36)
    panel.BackgroundColor3=Color3.fromRGB(20,32,48);panel.BackgroundTransparency=.08
    panel.BorderSizePixel=0;panel.Parent=gui
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=panel
    local edge=Instance.new("UIStroke");edge.Color=Color3.fromRGB(217,180,108)
    edge.Thickness=1;edge.Transparency=.35;edge.Parent=panel
    local text=Instance.new("TextLabel")
    text.Name="Identity";text.Size=UDim2.fromOffset(164,32);text.Position=UDim2.fromOffset(8,2)
    text.BackgroundTransparency=1;text.TextColor3=Color3.fromRGB(255,247,218)
    text.Font=Enum.Font.GothamBold;text.TextSize=15;text.TextWrapped=true;text.Text=words;text.Parent=gui
    local health=Instance.new("TextLabel")
    health.Name="Health";health.Size=UDim2.fromOffset(164,18);health.Position=UDim2.fromOffset(8,34)
    health.BackgroundTransparency=1;health.TextColor3=Color3.fromRGB(235,224,197)
    health.Font=Enum.Font.GothamMedium;health.TextSize=14;health.Text="";health.Visible=false;health.Parent=gui
    local track=Instance.new("Frame")
    track.Name="HealthTrack";track.Size=UDim2.fromOffset(164,3);track.Position=UDim2.fromOffset(8,54)
    track.BackgroundColor3=Color3.fromRGB(55,68,82);track.BorderSizePixel=0;track.Visible=false;track.Parent=gui
    local fill=Instance.new("Frame")
    fill.Name="HealthFill";fill.Size=UDim2.fromScale(1,1);fill.BackgroundColor3=Color3.fromRGB(245,202,111)
    fill.BorderSizePixel=0;fill.Parent=track
    return text,health,track,fill,panel
end

local function trainingBillboard(parent, tier)
    local sign = part(parent,"TrainingSign_"..tier.id,Vector3.new(1,1,1),Vector3.new(tier.x+14,(tier.y or 0)+6,tier.z+28),C.gold,nil,false)
    sign.Transparency = 1
    local words = billboard(sign,table.concat(TrainingRules.Board(tier),"\n"),Vector3.zero,280)
    words.Parent.Size = UDim2.fromOffset(280,76)
    words.Parent.MaxDistance = 100
end

local function trainingCourtSign(parent, tier)
    local mount = CFrame.new(tier.x-15,tier.y,tier.z+34)*CFrame.Angles(0,math.rad(-23),0)
    local timber = Color3.fromRGB(142,97,63)
    local copper = Color3.fromRGB(177,119,64)
    local ivory = Color3.fromRGB(223,220,197)
    local accent = tier.id=="brawler" and Color3.fromRGB(246,171,147) or Color3.fromRGB(252,216,137)
    local function trim(name, size, offset, color, material, solid)
        local p = part(parent,name,size,mount*CFrame.new(offset),color,material,solid==true)
        p.CanTouch = false
        return p
    end
    local postHeight = 6.12
    for _,side in {-1,1} do
        trim("Training board footing",Vector3.new(1.5,.34,1.5),Vector3.new(side*3.6,.14,0),ivory,Enum.Material.Limestone)
        trim("Training board post",Vector3.new(.46,postHeight,.52),Vector3.new(side*3.6,postHeight/2,0),timber,Enum.Material.Wood,true)
    end
    local board = trim("TrainingSign_"..tier.id,Vector3.new(10.1,4.46,.45),Vector3.new(0,postHeight+1.6,0),copper,Enum.Material.Metal,true)
    local copy=TrainingRules.Board(tier)
    local rows = {
        {copy[1],.075,.28,accent},
        {copy[2],.38,.21,ivory},
        {copy[3],.68,.22,Color3.fromRGB(234,185,151)},
    }
    for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
        local screen = Instance.new("SurfaceGui")
        screen.Name = "TrainingIntroduction"
        screen.Face = face
        screen.CanvasSize = Vector2.new(560,240)
        screen.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
        screen.MaxDistance = 85
        screen.LightInfluence = .15
        screen.AlwaysOnTop = false
        screen.Active = false
        screen.Parent = board
        local panel = Instance.new("Frame")
        panel.Size = UDim2.fromScale(.968,.938)
        panel.Position = UDim2.fromScale(.016,.031)
        panel.BorderSizePixel = 0
        panel.BackgroundColor3 = Color3.fromRGB(34,57,70)
        panel.Parent = screen
        for index,row in ipairs(rows) do
            local text = Instance.new("TextLabel")
            text.Size = UDim2.fromScale(.9,row[3])
            text.Position = UDim2.fromScale(.05,row[2])
            text.BackgroundTransparency = 1
            text.Font = index==1 and Enum.Font.GothamBold or Enum.Font.GothamMedium
            text.TextColor3 = row[4]
            text.TextScaled = true
            text.Text = row[1]
            text.Parent = panel
        end
    end
end

local function vehicle(parent, kind, paint)
    local model = Instance.new("Model")
    model.Name = kind .. "Car"
    model.Parent = parent
    local body = part(model, "PaintedBody", Vector3.new(12, 1.8, 5.7), CFrame.new(), paint, Enum.Material.SmoothPlastic, false)
    model.PrimaryPart = body
    local hull=part(model,"CollisionHull",Vector3.new(12.6,4.2,6.2),CFrame.new(0,.55,0),paint,Enum.Material.SmoothPlastic,true)
    hull.Transparency=1;hull.CanTouch=true
    hull.CustomPhysicalProperties=PhysicalProperties.new(1,.35,0)
    model:SetAttribute("Vehicle",true)
    part(model, "LowerChassis", Vector3.new(12.5, 0.65, 5.9), CFrame.new(0, -0.85, 0),
        Color3.fromRGB(37, 43, 47), Enum.Material.Metal, false)
    part(model, "Hood", Vector3.new(3.1, 0.45, 5.35), CFrame.new(4.3, 1.03, 0), paint, Enum.Material.SmoothPlastic, false)
    part(model, "Trunk", Vector3.new(2.3, 0.35, 5.35), CFrame.new(-4.65, 1, 0), paint, Enum.Material.SmoothPlastic, false)
    part(model, "Cabin", Vector3.new(5.8, 1.8, 4.9), CFrame.new(-0.2, 1.8, 0),
        Color3.fromRGB(47, 72, 78), Enum.Material.Metal, false)
    part(model, "CabinRoof", Vector3.new(5.4, 0.25, 4.8), CFrame.new(-0.2, 2.78, 0), paint, Enum.Material.SmoothPlastic, false)
    for _, side in ipairs({-1, 1}) do
        local z = side * 2.52
        for _, x in ipairs({-1.45, 1.05}) do
            part(model, "SideGlass", Vector3.new(2, 1.25, 0.12), CFrame.new(x, 1.85, z),
                Color3.fromRGB(95, 150, 169), Enum.Material.Glass, false)
        end
        for _, x in ipairs({-4.2, 0.2}) do
            part(model, "DoorHandle", Vector3.new(0.85, 0.13, 0.15), CFrame.new(x, 0.38, side * 2.93),
                Color3.fromRGB(210, 218, 216), Enum.Material.Metal, false)
        end
        part(model, "SideMirror", Vector3.new(0.7, 0.35, 0.7), CFrame.new(2.65, 1.25, side * 3),
            Color3.fromRGB(42, 50, 54), Enum.Material.Metal, false)
        for _, x in ipairs({-3.85, 3.85}) do
            local tire = part(model, "RubberTire", Vector3.new(0.8, 2.1, 2.1),
                CFrame.new(x, -1.05, side * 2.83) * CFrame.Angles(0, math.pi / 2, 0),
                Color3.fromRGB(26, 29, 32), Enum.Material.Rubber, false)
            tire.Shape = Enum.PartType.Cylinder
            local hub = part(model, "WheelHub", Vector3.new(0.84, 1.05, 1.05),
                CFrame.new(x, -1.05, side * 3.27) * CFrame.Angles(0, math.pi / 2, 0),
                Color3.fromRGB(156, 165, 163), Enum.Material.Metal, false)
            hub.Shape = Enum.PartType.Cylinder
        end
        part(model, "Headlight", Vector3.new(0.2, 0.55, 1.1), CFrame.new(6.08, 0.3, side * 1.7),
            Color3.fromRGB(255, 239, 194), Enum.Material.Neon, false)
        part(model, "Taillight", Vector3.new(0.2, 0.58, 1.1), CFrame.new(-6.08, 0.3, side * 1.7),
            Color3.fromRGB(197, 58, 54), Enum.Material.Neon, false)
    end
    part(model, "Windshield", Vector3.new(0.18, 1.62, 4.55),
        CFrame.new(2.78, 1.8, 0) * CFrame.Angles(0, 0, math.rad(-23)),
        Color3.fromRGB(106, 162, 177), Enum.Material.Glass, false)
    part(model, "RearGlass", Vector3.new(0.18, 1.55, 4.55),
        CFrame.new(-3.15, 1.78, 0) * CFrame.Angles(0, 0, math.rad(22)),
        Color3.fromRGB(86, 139, 158), Enum.Material.Glass, false)
    part(model, "FrontGrille", Vector3.new(0.2, 0.65, 3), CFrame.new(6.12, -0.28, 0),
        Color3.fromRGB(45, 54, 59), Enum.Material.Metal, false)
    for _, x in ipairs({-6.2, 6.2}) do
        part(model, "Bumper", Vector3.new(0.35, 0.35, 5.75), CFrame.new(x, -0.75, 0),
            Color3.fromRGB(65, 73, 74), Enum.Material.Metal, false)
    end
    if kind == "Taxi" then
        part(model, "TaxiRoofSign", Vector3.new(2.8, 0.8, 1.35), CFrame.new(-0.2, 3.36, 0),
            Color3.fromRGB(252, 227, 161), Enum.Material.Neon, false)
        part(model, "TaxiChecker", Vector3.new(8, 0.25, 0.12), CFrame.new(0, -0.12, -2.94),
            Color3.fromRGB(44, 50, 52), Enum.Material.Metal, false)
    elseif kind == "Delivery" then
        part(model, "CargoRoof", Vector3.new(5.8, 0.7, 4.8), CFrame.new(-0.4, 3.17, 0),
            Color3.fromRGB(214, 212, 198), Enum.Material.Metal, false)
    end
    return model
end

local function taxi(parent, x, z, kind, paint)
    local car = vehicle(parent, kind or "Taxi", paint or Color3.fromRGB(244, 184, 42))
    car:PivotTo(CFrame.new(x, 2, z))
end

local names = {
    "Alex", "Jordan", "Sam", "Casey", "Taylor", "Riley", "Morgan", "Jamie", "Avery", "Cameron",
    "Drew", "Robin", "Parker", "Quinn", "Sky", "Hayden", "Blake", "Rowan", "Nico", "Ari",
    "Ellis", "Remy", "Sage", "Kit", "Milo", "Lena", "Zoe", "Noor", "Owen", "Jules",
    "Kai", "Maya", "Theo", "Ada", "Rafi", "Indie", "Marin", "Leo", "Nia", "Finn",
    "Uma", "Ezra", "Luca", "Iris", "Mira", "Dani", "June", "Sol", "Tess", "Jae", "Bea",
}
local lines = {"That was loud!", "Can you hear me?", "This city is wild!", "Nice beam!", "Watch out for the War Zone!", "I need some quiet.", "Whoa, my ears!", "You leveled up yet?"}
local roleLines = {
    CafeWorker = {"Two coffees for the terrace!", "The cups are hot. My jokes are lukewarm.", "Take a seat; the sea is the best view."},
    Sanitation = {"This promenade deserves a little care.", "If you find litter, Mar can use a hand.", "Keeping the city ready for tomorrow."},
    BeachWorker = {"Sunshade, water, and a little sea breeze.", "The loungers are ready. Please leave the sand clean.", "Someone keeps kicking footballs down the beach."},
    Soccer = {"I aimed for the goal. The goal moved. Probably.", "My best trick is missing from here.", "I celebrated before looking. It did not go in."},
    Gardener = {"These flowers need water, not another beam!", "I planted the blue ones for the sea.", "The garden is everyone’s front yard."},
    Artist = {"Hold still! You might end up in this painting.", "The sea changes color every hour.", "My last seagull looked like a potato."},
    Busker = {"One more song before the train!", "The market's got rhythm today.", "Toss me a request!"},
    Commuter = {"The next train is always late.", "I know a shortcut through the square.", "Coffee first, then the commute."},
    Tourist = {"That plaza is incredible!", "Where's the best snack cart?", "I keep finding new corners."},
    Local = {"I grew up on this block.", "The pier is my quiet spot.", "Meet me by the market later."},
    Fighter = {"The War Zone is getting loud.", "Time your dodge when you see a beam coming.", "I heard a knockout from the plaza."},
    Vendor = {"Fresh snacks on the corner!", "Busy day at the market.", "Try the stall across the street."},
}
local skinColors = {
    Color3.fromRGB(244, 204, 164), Color3.fromRGB(204, 149, 107), Color3.fromRGB(130, 88, 63),
    Color3.fromRGB(238, 184, 135), Color3.fromRGB(89, 59, 46), Color3.fromRGB(174, 118, 83),
    Color3.fromRGB(229, 172, 125), Color3.fromRGB(108, 72, 53),
}
local shirtColors = {
    Color3.fromRGB(63, 120, 173), Color3.fromRGB(192, 83, 79), Color3.fromRGB(77, 145, 105),
    Color3.fromRGB(169, 117, 65), Color3.fromRGB(117, 88, 150), Color3.fromRGB(56, 91, 114),
    Color3.fromRGB(203, 159, 96), Color3.fromRGB(65, 121, 124), Color3.fromRGB(170, 105, 141),
}
local pantsColors = {
    Color3.fromRGB(49, 58, 70), Color3.fromRGB(77, 64, 58), Color3.fromRGB(46, 68, 93),
    Color3.fromRGB(107, 102, 88), Color3.fromRGB(43, 49, 56), Color3.fromRGB(98, 76, 68),
}
local hairColors = {
    Color3.fromRGB(42, 33, 29), Color3.fromRGB(94, 58, 37), Color3.fromRGB(174, 128, 73),
    Color3.fromRGB(55, 61, 65), Color3.fromRGB(105, 74, 58), Color3.fromRGB(184, 164, 129),
}

-- Named workers have recognizable uniforms while ordinary residents keep
-- independent seeded palettes/accessories. Uniform fronts must stay visible.
local workwear={
 CafeWorker={shirt=Color3.fromRGB(236,220,190),pants=Color3.fromRGB(40,76,74),outfit=2},
 Sanitation={shirt=Color3.fromRGB(56,99,108),pants=Color3.fromRGB(49,58,70),outfit=2},
 BeachWorker={shirt=Color3.fromRGB(203,105,87),pants=Color3.fromRGB(213,198,165),outfit=2},
 Gardener={shirt=Color3.fromRGB(81,127,91),pants=Color3.fromRGB(104,82,63),outfit=1},
 Artist={shirt=Color3.fromRGB(226,213,187),pants=Color3.fromRGB(99,83,103),outfit=3},
 Busker={shirt=Color3.fromRGB(157,74,77),pants=Color3.fromRGB(46,62,81),outfit=3},
 Vendor={shirt=Color3.fromRGB(58,111,108),pants=Color3.fromRGB(77,64,58),outfit=2},
 Soccer={shirt=Color3.fromRGB(43,105,168),pants=Color3.fromRGB(32,47,70),outfit=3},
}

local function rigPart(model, name, size, cf, color, collide)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame = name, size, cf
    p.Color = color
    p.CanCollide = collide == true
    p.CanQuery = false
    p.CanTouch = false
    p.CollisionGroup="Residents"
    p.Massless=name~="HumanoidRootPart"
    p.Parent = model
    return p
end

local function joint(parent, name, p0, p1, c0, c1)
    local m = Instance.new("Motor6D")
    m.Name, m.Part0, m.Part1, m.C0, m.C1 = name, p0, p1, c0, c1
    m.Parent = parent
    return m
end

local function accessory(model, attachedTo, name, size, offset, color, material, shape)
    local p = rigPart(model, name, size, attachedTo.CFrame * offset, color, false)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Massless = true
    if shape then p.Shape = shape end
    local weld = Instance.new("WeldConstraint")
    weld.Part0, weld.Part1, weld.Parent = attachedTo, p, p
    return p
end

-- Authored workers only: two fitted marks, no changes to carried tools or animation.
local function workerFinish(model,torso,role)
    local designs={
        CafeWorker={{"ApronPocket",.75,.35,.08,0,-.52,-.67,238,230,207},{"ApronSeam",.06,1.2,.07,-.67,-.2,-.66,32,79,73}},
        Sanitation={{"ReflectiveChest",1.65,.12,.08,0,.37,-.68,238,230,207},{"UtilityPocket",.55,.42,.12,.48,-.42,-.7,70,78,68}},
        BeachWorker={{"CrewBadgeInset",.38,.13,.06,.45,.4,-.69,42,136,139},{"CrewPocket",.5,.34,.12,-.5,-.4,-.58,238,230,207}},
        Busker={{"GuitarBridge",.64,.12,.08,.2,-.75,-1.19,55,41,32},{"PickPocket",.38,.38,.1,.7,.58,-.59,220,177,80}},
        Gardener={{"SeedPouch",.62,.48,.18,-.5,-.55,-.63,155,113,77},{"PouchFlap",.68,.1,.2,-.5,-.32,-.65,238,230,207}},
        Artist={{"SmockPocket",.66,.48,.13,-.5,-.4,-.64,238,230,207},{"PaintMark",.16,.25,.06,-.5,-.4,-.74,64,143,165}},
        Soccer={{"JerseyPipingLeft",.08,1.35,.08,-.78,.05,-.58,238,230,207},{"JerseyPipingRight",.08,1.35,.08,.78,.05,-.58,238,230,207}},
        Vendor={{"LedgerPocket",.62,.46,.12,.51,-.3,-.63,131,94,62},{"MarketPin",.29,.28,.08,-.48,.51,-.63,226,178,90}},
        Commuter={{"RunnerZipper",.07,1.28,.08,0,.06,-.56,231,227,210},{"RunnerStripe",1.45,.12,.09,0,.51,-.57,93,183,173}},
        Fighter={{"CoachBraid",.13,.86,.1,-.65,.26,-.57,195,151,80},{"CoachBadge",.42,.22,.09,.53,.42,-.59,235,215,169}},
    }
    for _,d in ipairs(designs[role] or {}) do
        accessory(model,torso,"WorkerFinish"..d[1],Vector3.new(d[2],d[3],d[4]),CFrame.new(d[5],d[6],d[7]),Color3.fromRGB(d[8],d[9],d[10]))
    end
end

-- Original academy sparring kit: cosmetic shells only, never additional hitboxes.
local function trainerOutfit(model,torso,leftArm,rightArm,leftLeg,rightLeg,tier)
    local navy=Color3.fromRGB(31,48,67)
    local ivory=Color3.fromRGB(238,230,207)
    local elite,brawler=tier.id=="elite",tier.id=="brawler"
    local accent=elite and Color3.fromRGB(240,192,89)
        or brawler and Color3.fromRGB(219,120,94) or Color3.fromRGB(111,196,180)
    local chest=elite and Color3.fromRGB(72,97,118) or brawler and Color3.fromRGB(160,79,63) or ivory
    torso.Color=navy;leftLeg.Color=navy;rightLeg.Color=navy
    for _,name in ipairs({"LeftSleeve","RightSleeve"}) do
        local sleeve=model:FindFirstChild(name);if sleeve then sleeve.Color=navy end
    end
    -- Retain original parts/RNG, but avoid civilian layers crossing the new padding.
    for _,name in ipairs({"Jacket","FighterArmband"}) do
        local old=model:FindFirstChild(name);if old then old.Transparency=1 end
    end
    accessory(model,torso,"AcademyChestLeft",Vector3.new(.73,1.28,.18),CFrame.new(-.48,.12,-.58),chest,Enum.Material.SmoothPlastic)
    accessory(model,torso,"AcademyChestRight",Vector3.new(.73,1.28,.18),CFrame.new(.48,.12,-.58),chest,Enum.Material.SmoothPlastic)
    accessory(model,torso,"AcademyCenter",Vector3.new(.22,.96,.2),CFrame.new(0,.16,-.59),accent,Enum.Material.SmoothPlastic)
    accessory(model,torso,"AcademyBack",Vector3.new(1.72,1.3,.16),CFrame.new(0,.1,.57),ivory,Enum.Material.SmoothPlastic)
    accessory(model,torso,"AcademyBelt",Vector3.new(2.04,.26,1.04),CFrame.new(0,-.77,0),accent,Enum.Material.SmoothPlastic)
    local wrapSize=brawler and Vector3.new(1.23,.98,1.19) or Vector3.new(1.06,.58,1.06)
    local wrapOffset=CFrame.new(0,brawler and -.48 or -.66,0)
    accessory(model,leftArm,"AcademyWristLeft",wrapSize,wrapOffset,accent)
    accessory(model,rightArm,"AcademyWristRight",wrapSize,wrapOffset,accent)
    if elite then
        local guard=Vector3.new(1.30,.26,1.17)
        accessory(model,leftArm,"AcademyGuardLeft",guard,CFrame.new(-.12,1.11,0),accent,nil,Enum.PartType.Ball)
        accessory(model,rightArm,"AcademyGuardRight",guard,CFrame.new(.12,1.11,0),accent,nil,Enum.PartType.Ball)
    end
    accessory(model,torso,"AcademyCollar",Vector3.new(1.14,.18,1.04),CFrame.new(0,.85,0),ivory,Enum.Material.SmoothPlastic)
    -- Large readable seams and protective kit; welded per limb, never across joints.
    accessory(model,torso,"AcademySeamLeft",Vector3.new(.07,1.12,.06),CFrame.new(-.73,.12,-.7),navy)
    accessory(model,torso,"AcademySeamRight",Vector3.new(.07,1.12,.06),CFrame.new(.73,.12,-.7),navy)
    accessory(model,leftLeg,"AcademyKneeLeft",Vector3.new(.68,.54,.16),CFrame.new(0,0,-.58),ivory)
    accessory(model,rightLeg,"AcademyKneeRight",Vector3.new(.68,.54,.16),CFrame.new(0,0,-.58),ivory)
    accessory(model,leftLeg,"AcademyBootLeft",Vector3.new(1.10,.24,1.16),CFrame.new(0,-.48,-.05),ivory)
    accessory(model,rightLeg,"AcademyBootRight",Vector3.new(1.10,.24,1.16),CFrame.new(0,-.48,-.05),ivory)
    accessory(model,torso,"AcademyRank",Vector3.new(.36,.16,.08),CFrame.new(-.48,.52,-.72),accent)
    accessory(model,torso,"AcademyBuckle",Vector3.new(.36,.3,.13),CFrame.new(0,-.77,-.59),navy)
end

local function faceToward(bot, position)
    if not bot.alive or not bot.model.Parent then return end
    local flat = Vector3.new(position.X, bot.root.Position.Y, position.Z)
    if (flat - bot.root.Position).Magnitude > 0.4 then
        bot.root.CFrame = CFrame.lookAt(bot.root.Position, flat)
    end
end

function World.Speak(bot, message)
    if not bot.model.Parent or not bot.alive then return end
    bot.speech.Text = message
    bot.speech.Visible = true
    bot.speechToken = (bot.speechToken or 0) + 1
    local token = bot.speechToken
    task.delay(3.5, function()
        if bot.speechToken == token and bot.speech.Parent then bot.speech.Visible = false end
    end)
end

local seatReservations={}
local function releaseSeat(bot)
    local seat=bot.restSeat
    if seat and seatReservations[seat]==bot then seatReservations[seat]=nil end
    bot.restSeat=nil
    if bot.readingBook then bot.readingBook:Destroy();bot.readingBook=nil end
    if bot.model.Parent then bot.model:SetAttribute("Resting",false);bot.model:SetAttribute("Reading",false) end
    local physicalSeat=bot.humanoid.SeatPart
    if physicalSeat then
        -- Sit=false/GettingUp can leave a server-owned NPC's SeatWeld intact.
        -- Remove only this character's seating weld, never another occupant's joint.
        for _,weld in ipairs(physicalSeat:GetChildren()) do
            if weld:IsA("Weld") and weld.Name=="SeatWeld" and weld.Part1 and weld.Part1:IsDescendantOf(bot.model) then weld:Destroy() end
        end
        bot.humanoid.Sit=false
        bot.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end
local function stopWalking(bot)
    bot.watchingUntil=nil;bot.watchingPerformer=nil
    bot.model:SetAttribute("Repairing",false)
    bot.model:SetAttribute("Applauding",false)
    releaseSeat(bot)
    bot.pathVersion=(bot.pathVersion or 0)+1
    if bot.training then
        bot.trainingDestination=nil;bot.trainingNextMove=nil;bot.trainingStepAt=nil;bot.trainingMoveUntil=nil
        bot.trackingPoint=nil
    end
    bot.humanoid:MoveTo(bot.root.Position)
    bot.working=false
    if bot.workingAttr~=false then
        bot.workingAttr=false;bot.model:SetAttribute("Working",false)
    end
    if bot.water then bot.water.Enabled=false end
end
function World.Talk(bot, player, contextLine)
    stopWalking(bot)
    if player and player.Character then
        local root = player.Character:FindFirstChild("HumanoidRootPart")
        if root then faceToward(bot, root.Position) end
        bot.gestureUntil = os.clock() + 2.2
        bot.socialUntil = os.clock() + 5
    end
    local options = (bot.job and bot.job.lines) or roleLines[bot.role] or lines
    local index=rng:NextInteger(1,bot.lastTalkIndex and #options-1 or #options)
    if bot.lastTalkIndex and index>=bot.lastTalkIndex then index+=1 end
    bot.lastTalkIndex=index
    local message = contextLine or options[index]
    World.Speak(bot, message)
    return message
end

local function chooseDestination(bot)
    local candidates = {}
    local useActivity = rng:NextNumber() < 0.47
    local source = useActivity and World.ActivityPoints or World.WalkPoints
    for _, entry in ipairs(source) do
        local point = useActivity and entry.position or entry
        local homeDistance = (point - bot.start).Magnitude
        local currentDistance = (point - bot.root.Position).Magnitude
        if homeDistance < bot.roamRadius and currentDistance > 14 and currentDistance < 145
            and (not bot.lastDestination or (point - bot.lastDestination).Magnitude > 18) then
            table.insert(candidates, {position = point, kind = useActivity and entry.kind or "Stroll"})
        end
    end
    if #candidates == 0 then return bot.start, "Stroll" end
    local chosen = candidates[rng:NextInteger(1, #candidates)]
    bot.lastDestination = chosen.position
    return chosen.position, chosen.kind
end

local function roamTo(bot, destination, precise)
    if bot.humanoid.SeatPart and not bot.restSeat then releaseSeat(bot) end
    bot.pathVersion=(bot.pathVersion or 0)+1;local version=bot.pathVersion
    local path = PathfindingService:CreatePath({AgentRadius=2, AgentHeight=5, AgentCanJump=false, AgentCanClimb=false, WaypointSpacing=5, Costs={Fountain=math.huge,Asphalt=8}})
    local ok = pcall(function() path:ComputeAsync(bot.root.Position, destination) end)
    if not ok or path.Status ~= Enum.PathStatus.Success or bot.pathVersion~=version then path:Destroy();task.wait(0.3); return end
    local blocked = false
    local currentWaypoint=1
    -- Roblox can report an obstruction behind an agent that has already passed it.
    local connection = path.Blocked:Connect(function(index)
        if index>=currentWaypoint then blocked=true end
    end)
    for index, waypoint in ipairs(path:GetWaypoints()) do
        currentWaypoint=index
        if bot.pathVersion~=version or blocked or not bot.alive or not bot.model.Parent or (bot.reactionUntil or 0) > os.clock() then break end
        if waypoint.Action == Enum.PathWaypointAction.Jump then blocked=true;break end
        bot.humanoid:MoveTo(waypoint.Position)
        local started, lastProgress, previous = os.clock(), os.clock(), bot.root.Position
        while (Vector3.new(waypoint.Position.X,bot.root.Position.Y,waypoint.Position.Z)-bot.root.Position).Magnitude > 2.8 do
            if bot.pathVersion~=version or not bot.alive or not bot.model.Parent or blocked or (bot.reactionUntil or 0) > os.clock() then break end
            -- Never skip ahead to the next waypoint through an obstruction.
            if os.clock()-started>4 then blocked=true;break end
            if (bot.root.Position-previous).Magnitude > 0.7 then previous = bot.root.Position; lastProgress = os.clock() end
            if os.clock()-lastProgress > 0.8 then bot.humanoid:MoveTo(bot.root.Position); blocked=true; break end
            task.wait(0.06)
        end
    end
    connection:Disconnect();path:Destroy()
    if blocked and bot.pathVersion==version and bot.model.Parent then bot.humanoid:MoveTo(bot.root.Position) end
    -- MoveTo's broad arrival tolerance is fine for strolling, but leaves tools
    -- out of reach of work surfaces after an interrupted route. Finish the last
    -- short, path-checked segment using physical movement, never a position snap.
    if precise and not blocked and bot.pathVersion==version and (bot.root.Position-destination).Magnitude<4 then
        local speed=bot.humanoid.WalkSpeed;bot.humanoid.WalkSpeed=math.min(speed,4)
        local deadline=os.clock()+2
        while bot.alive and bot.model.Parent and bot.pathVersion==version and os.clock()<deadline and (bot.reactionUntil or 0)<=os.clock() do
            local delta=Vector3.new(destination.X-bot.root.Position.X,0,destination.Z-bot.root.Position.Z)
            if delta.Magnitude<.45 then break end
            bot.humanoid:Move(delta.Unit,false);task.wait(.05)
        end
        if bot.pathVersion==version then bot.humanoid:Move(Vector3.zero,false) end
        bot.humanoid.WalkSpeed=speed
    end
end

local function usableSeat(seat)
    local group=seat and seat.Parent
    return seat and seat.Parent and seat:IsA("Seat") and not seat.Disabled and group and not group:GetAttribute("Destroyed")
end
function World.UseSeat(bot,seat,duration)
    if not bot.alive or (bot.socialUntil or 0)>os.clock() or (bot.reactionUntil or 0)>os.clock() or not usableSeat(seat) or seat.Occupant or seatReservations[seat] then return false end
    stopWalking(bot);seatReservations[seat]=bot;bot.restSeat=seat
    bot.model:SetAttribute("Activity","Finding a seat")
    local approach=seat.Position+seat.CFrame.LookVector*4+Vector3.new(0,1,0)
    roamTo(bot,approach)
    if bot.restSeat~=seat then return false end
    if not bot.alive or not usableSeat(seat) or seat.Occupant or (bot.root.Position-seat.Position).Magnitude>8 then releaseSeat(bot);return false end
    bot.humanoid:MoveTo(bot.root.Position);seat:Sit(bot.humanoid)
    task.wait(.2)
    if bot.restSeat~=seat then return false end
    if bot.humanoid.SeatPart~=seat then releaseSeat(bot);return false end
    local reading=(bot.model:GetAttribute("AnimationSeed") or 0)%2==0
    bot.model:SetAttribute("Resting",true);bot.model:SetAttribute("Reading",reading)
    bot.model:SetAttribute("Activity",reading and (seat:GetAttribute("RestSetting")=="Beach" and "Reading by the sea" or "Reading in the courtyard") or "Taking a quiet break")
    if reading then
        local arm=bot.model:FindFirstChild("Left Arm")
        if arm then bot.readingBook=accessory(bot.model,arm,"CourtyardBook",Vector3.new(1.3,.15,1.1),CFrame.new(.3,-1,-.4),Color3.fromRGB(57,112,105),Enum.Material.Fabric) end
    end
    local ends=os.clock()+math.clamp(duration or rng:NextNumber(9,16),1,20)
    while bot.restSeat==seat and bot.alive and bot.model.Parent and usableSeat(seat) and seat.Occupant==bot.humanoid and os.clock()<ends do task.wait(.15) end
    if bot.restSeat==seat then releaseSeat(bot) end
    return true
end
local function restNearby(bot,destination)
    local choices={}
    for _,seat in ipairs(World.Seats) do
        if seat:IsA("Seat") and usableSeat(seat) and not seat.Occupant and not seatReservations[seat] and (seat.Position-destination).Magnitude<25 then table.insert(choices,seat) end
    end
    table.sort(choices,function(a,b) return (a.Position-bot.root.Position).Magnitude<(b.Position-bot.root.Position).Magnitude end)
    return choices[1] and World.UseSeat(bot,choices[1]) or false
end

-- Residents already near the stage can listen without adding another path request
-- or drawing a crowd into the through-route. Interruptions use stopWalking.
function World.WatchPerformance(bot)
    local now=os.clock()
    if not bot.alive or not bot.model.Parent or not bot.root.Parent or bot.job or bot.restSeat or (bot.socialUntil or 0)>now
        or (bot.reactionUntil or 0)>now or (bot.nextPerformance or 0)>now then return false end
    local performer
    for _,other in ipairs(World.Bots) do
        if other~=bot and other.model.Parent and other.root.Parent and other.role=="Busker" and other.job and other.alive and other.working
            and (other.root.Position-bot.root.Position).Magnitude<26 then
            performer=other;break
        end
    end
    if not performer then return false end
    local audience=0
    for _,other in ipairs(World.Bots) do
        if other.watchingPerformer==performer and (other.watchingUntil or 0)>now then audience+=1 end
    end
    if audience>=3 then return false end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={bot.model,performer.model};ray.RespectCanCollide=true
    if workspace:Raycast(bot.root.Position,performer.root.Position-bot.root.Position,ray) then return false end
    stopWalking(bot)
    local version=bot.pathVersion
    bot.watchingPerformer=performer;bot.watchingUntil=now+rng:NextNumber(5,8)
    bot.nextPerformance=now+30
    bot.model:SetAttribute("Activity","Listening to Èric's performance")
    faceToward(bot,performer.root.Position)
    while bot.model.Parent and bot.root.Parent and bot.alive and bot.pathVersion==version and performer.model.Parent and performer.root.Parent and performer.alive and performer.working
        and os.clock()<(bot.watchingUntil or 0) and (bot.reactionUntil or 0)<=os.clock() do
        bot.model:SetAttribute("Applauding",bot.watchingUntil-os.clock()<2.5)
        task.wait(.2)
    end
    if bot.pathVersion==version then
        bot.watchingUntil=nil;bot.watchingPerformer=nil
        bot.model:SetAttribute("Applauding",false)
        bot.model:SetAttribute("Activity","Exploring the neighborhood")
    end
    return true
end

local function socialize(bot)
    if not bot.alive or (bot.socialUntil or 0)>os.clock() or (bot.reactionUntil or 0)>os.clock() then return false end
    local friends = {}
    for _, other in ipairs(World.Bots) do
        if other ~= bot and other.alive and not other.working and not other.watchingPerformer and (other.socialUntil or 0) < os.clock()
            and (other.reactionUntil or 0)<=os.clock() and (other.root.Position - bot.root.Position).Magnitude < 22 then
            table.insert(friends, other)
        end
    end
    if #friends == 0 then return false end
    local friend = friends[rng:NextInteger(1, #friends)]
    if not InteractionRules.CanReachNpc(bot.model,friend.model,22) then return false end
    stopWalking(bot);stopWalking(friend)
    -- Both previous social windows have expired. Do not let an old player
    -- reference suppress this conversation or let its late close cancel it.
    bot.talkingTo=nil;friend.talkingTo=nil
    bot.socialUntil, friend.socialUntil = os.clock() + 8, os.clock() + 8
    bot.gestureUntil, friend.gestureUntil = os.clock() + 3, os.clock() + 3
    faceToward(bot, friend.root.Position)
    faceToward(friend, bot.root.Position)
    World.Speak(bot, roleLines[bot.role][rng:NextInteger(1, #roleLines[bot.role])])
    local botVersion,friendVersion=bot.pathVersion,friend.pathVersion
    task.delay(1.8, function()
        if bot.alive and bot.model.Parent and friend.alive and friend.model.Parent
            and bot.pathVersion==botVersion and friend.pathVersion==friendVersion
            and not bot.talkingTo and not friend.talkingTo
            and os.clock()<(bot.socialUntil or 0) and os.clock()<(friend.socialUntil or 0) then
            World.Speak(friend, roleLines[friend.role][rng:NextInteger(1, #roleLines[friend.role])])
        end
    end)
    return true
end

local function noticePlayers(bot)
    if not bot.alive or bot.working or bot.restSeat or bot.watchingPerformer or (bot.socialUntil or 0)>os.clock() or (bot.reactionUntil or 0)>os.clock() then return end
    if (bot.lastGreeting or 0) + 14 > os.clock() then return end
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and (root.Position - bot.root.Position).Magnitude < 16 and InteractionRules.CanReachNpc(character,bot.model,16) then
            bot.lastGreeting = os.clock()
            bot.gestureUntil = os.clock() + 1.5
            faceToward(bot, root.Position)
            World.Speak(bot, ({"Hey there!", "Nice to see you around!", "What a day in the city!"})[rng:NextInteger(1, 3)])
            return
        end
    end
end

function World.ReactToScream(bot, origin)
    if bot.training then return end
    stopWalking(bot)
    bot.reactionUntil = os.clock() + 2.3
    bot.gestureUntil = bot.reactionUntil
    local delta = bot.root.Position - origin
    local away = Vector3.new(delta.X,0,delta.Z)
    if away.Magnitude > 0.5 then
        bot.humanoid:MoveTo(bot.root.Position + away.Unit * 8)
    end
    World.Speak(bot, ({"Whoa, my ears!", "That echoed down the block!", "Careful with that beam!"})[rng:NextInteger(1, 3)])
end

local function makeBot(parent, index, x, z, role, job, training, groundY)
    local displayName = names[(index - 1) % #names + 1] .. (index > #names and " " .. ({"Park", "Reed", "Chen", "Rivera", "Brooks", "Shah"})[(index-1)%6+1] or "")
    if job then displayName=job.name end
    if training then displayName=training.name.." · Lv "..training.level end
    local model = Instance.new("Model")
    model.Name = displayName .. "_TrainingNPC"
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = parent
    model:SetAttribute("NpcId", "Bot" .. index)
    model:SetAttribute("ResidentActive",true)
    model:SetAttribute("DisplayName", displayName)
    model:SetAttribute("Role", role)
    local avatarRng = Random.new(8044 + index * 479)
    local home=Vector3.new(x,training and (Config.CompactCity and (training.y or 0)+3.2 or 4.2) or job and job.stations[1].position.Y or (Config.CompactCity and (groundY or 0)+3 or 3.9),z)
    if training then model:SetAttribute("TrainingHome",home) end
    local cf = CFrame.new(home)
    local skin = skinColors[avatarRng:NextInteger(1, #skinColors)]
    local shirt = shirtColors[avatarRng:NextInteger(1, #shirtColors)]
    local pants = pantsColors[avatarRng:NextInteger(1, #pantsColors)]
    local hairColor = hairColors[avatarRng:NextInteger(1, #hairColors)]
    local outfit = avatarRng:NextInteger(1, 5)
    local uniform=job and workwear[role]
    if uniform then shirt=uniform.shirt;pants=uniform.pants;outfit=uniform.outfit end
    model:SetAttribute("WorkUniform",uniform~=nil)
    model:SetAttribute("OutfitVariant", outfit)
    local root = rigPart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), cf, Color3.new(1, 1, 1), false)
    root.Transparency = 1
    root.CanCollide = false
    local torso = rigPart(model, "Torso", Vector3.new(2, 2, 1), cf, shirt, true)
    local head = rigPart(model, "Head", Vector3.new(2, 1, 1), cf * CFrame.new(0, 1.5, 0), skin, false)
    local headMesh = Instance.new("SpecialMesh")
    headMesh.MeshType = Enum.MeshType.Head
    headMesh.Scale = Vector3.new(1.08, 1.08, 1.08)
    headMesh.Parent = head
    local la = rigPart(model, "Left Arm", Vector3.new(1, 2, 1), cf * CFrame.new(-1.5, 0, 0), skin, false)
    local ra = rigPart(model, "Right Arm", Vector3.new(1, 2, 1), cf * CFrame.new(1.5, 0, 0), skin, false)
    local ll = rigPart(model, "Left Leg", Vector3.new(1, 2, 1), cf * CFrame.new(-0.5, -2, 0), pants, false)
    local rl = rigPart(model, "Right Leg", Vector3.new(1, 2, 1), cf * CFrame.new(0.5, -2, 0), pants, false)
    joint(torso, "RootJoint", root, torso, CFrame.new(), CFrame.new())
    joint(torso, "Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
    local ls = joint(torso, "Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0), CFrame.new(0.5, 0.5, 0))
    local rs = joint(torso, "Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0), CFrame.new(-0.5, 0.5, 0))
    local lh = joint(torso, "Left Hip", torso, ll, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
    local rh = joint(torso, "Right Hip", torso, rl, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
    local face = Instance.new("Decal")
    face.Name, face.Texture, face.Face = "face", "rbxasset://textures/face.png", Enum.NormalId.Front
    face.Parent = head
    accessory(model, la, "LeftSleeve", Vector3.new(1.03, 0.9, 1.03), CFrame.new(0, 0.58, 0), shirt)
    accessory(model, ra, "RightSleeve", Vector3.new(1.03, 0.9, 1.03), CFrame.new(0, 0.58, 0), shirt)
    local shoeColor = avatarRng:NextNumber() < 0.5 and Color3.fromRGB(38, 42, 47) or Color3.fromRGB(230, 224, 209)
    accessory(model, ll, "LeftShoe", Vector3.new(1.05, 0.43, 1.22), CFrame.new(0, -0.78, -0.1), shoeColor)
    accessory(model, rl, "RightShoe", Vector3.new(1.05, 0.43, 1.22), CFrame.new(0, -0.78, -0.1), shoeColor)
    if role=="Gardener" and job then
        local upright=CFrame.Angles(0,0,math.pi/2)
        local straw=Color3.fromRGB(218,181,119)
        accessory(model,head,"GardenHatBrim",Vector3.new(.15,2.85,2.56),CFrame.new(0,.51,0)*upright,straw,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
        accessory(model,head,"GardenHatCrown",Vector3.new(.48,1.97,1.65),CFrame.new(0,.775,0)*upright,straw,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
        accessory(model,head,"GardenHatBand",Vector3.new(.13,2.00,1.68),CFrame.new(0,.615,0)*upright,Color3.fromRGB(60,96,81),Enum.Material.Fabric,Enum.PartType.Cylinder)
    elseif outfit == 1 then
        accessory(model, head, "Beanie", Vector3.new(2.2, 0.6, 1.25), CFrame.new(0, 0.66, 0), hairColor, Enum.Material.Fabric, Enum.PartType.Ball)
        accessory(model, head, "BeanieBand", Vector3.new(2.24, 0.22, 1.3), CFrame.new(0, 0.34, 0), shirt, Enum.Material.Fabric, Enum.PartType.Ball)
    elseif outfit == 2 then
        accessory(model, head, "Cap", Vector3.new(2.15, 0.48, 1.2), CFrame.new(0, 0.66, 0), shirt, Enum.Material.Fabric, Enum.PartType.Ball)
        accessory(model, head, "CapBrim", Vector3.new(1.7, 0.13, 1.0), CFrame.new(0, 0.49, -0.85), shirt, Enum.Material.Fabric, Enum.PartType.Ball)
    elseif outfit == 3 then
        accessory(model, head, "Hair", Vector3.new(2.14, 0.5, 1.18), CFrame.new(0, 0.62, 0), hairColor, nil, Enum.PartType.Ball)
        for _, dx in ipairs({-0.65, 0, 0.65}) do
            accessory(model, head, "CurlyHair", Vector3.new(0.78, 0.65, 0.8), CFrame.new(dx, 0.82, -0.21), hairColor, nil, Enum.PartType.Ball)
        end
    elseif outfit == 4 then
        accessory(model, head, "Hair", Vector3.new(2.17, 0.62, 1.27), CFrame.new(0, 0.66, 0), hairColor, nil, Enum.PartType.Ball)
        for _, dx in ipairs({-1.07, 1.07}) do
            accessory(model, head, "HeadphoneEar", Vector3.new(0.35, 0.8, 0.7), CFrame.new(dx, 0.05, 0), C.dark)
            local side=math.sign(dx)
            accessory(model,head,"HeadphoneYoke",Vector3.new(.16,.64,.32),
                CFrame.new(side*1.055,.67,0)*CFrame.Angles(0,0,side*.12),C.dark,Enum.Material.SmoothPlastic)
        end
        accessory(model, head, "HeadphoneBand", Vector3.new(2.3, 0.18, 0.5), CFrame.new(0, 1.0, 0), C.dark)
    else
        accessory(model, head, "Hair", Vector3.new(2.16, 0.42, 1.2), CFrame.new(0, 0.61, 0), hairColor)
        accessory(model, torso, "Jacket", Vector3.new(2.12, 1.65, 0.18), CFrame.new(0, 0.05, -0.58),
            Color3.fromRGB(52, 67, 70), Enum.Material.Fabric)
    end
    if avatarRng:NextNumber() < 0.42 then
        -- Fit the visible head mesh and face rather than the full head part.
        for _, dx in ipairs({-0.27, 0.27}) do
            accessory(model, head, "GlassesLens", Vector3.new(0.46, 0.29, 0.1),
                CFrame.new(dx, 0.15, -0.58), Color3.fromRGB(58, 87, 93), Enum.Material.Glass)
        end
        accessory(model, head, "GlassesBridge", Vector3.new(0.12, 0.08, 0.14),
            CFrame.new(0, 0.16, -0.62), C.dark, Enum.Material.Metal)
    end
    local jobTool,water,cleaningParts,repairParts;local carryParts={}
    if role=="Soccer" and job then
        for _,leg in ipairs({ll,rl}) do accessory(model,leg,"FootballSock",Vector3.new(1.03,.9,1.03),CFrame.new(0,-.25,0),Color3.fromRGB(240,231,212),Enum.Material.Fabric) end
        local badge=accessory(model,torso,"NumberZero",Vector3.new(.62,.74,.12),CFrame.new(0,.15,-.58),Color3.fromRGB(240,231,212),Enum.Material.Fabric)
        local badgeFace=Instance.new("SurfaceGui");badgeFace.Face=Enum.NormalId.Front;badgeFace.CanvasSize=Vector2.new(80,100);badgeFace.Parent=badge
        local number=Instance.new("TextLabel");number.Size=UDim2.fromScale(1,1);number.BackgroundTransparency=1;number.Text="0";number.Font=Enum.Font.GothamBold;number.TextSize=76;number.TextColor3=Color3.fromRGB(32,47,70);number.Parent=badgeFace
    elseif role=="CafeWorker" then
        local trayGrip=CFrame.new(0,-1,-.6)*CFrame.Angles(-.8,0,0)
        table.insert(carryParts,accessory(model,la,"ServingTray",Vector3.new(1.5,.12,1),trayGrip,Color3.fromRGB(104,139,124),Enum.Material.Metal))
        for _,dx in ipairs({-.35,.35}) do table.insert(carryParts,accessory(model,la,"CoffeeCup",Vector3.new(.3,.4,.3),trayGrip*CFrame.new(dx,.26,0),Color3.fromRGB(243,225,191),Enum.Material.CeramicTiles)) end
        accessory(model,torso,"CafeApron",Vector3.new(1.7,1.5,.1),CFrame.new(0,-.2,-.57),Color3.fromRGB(71,139,125),Enum.Material.Fabric)
    elseif role=="Sanitation" then
        cleaningParts,repairParts={},{}
        table.insert(cleaningParts,accessory(model,ra,"BroomHandle",Vector3.new(.14,2.7,.14),CFrame.new(0,-1.25,-.45),Color3.fromRGB(155,113,77),Enum.Material.Wood))
        table.insert(cleaningParts,accessory(model,ra,"BroomHead",Vector3.new(1.6,.35,.65),CFrame.new(0,-2.6,-.45),Color3.fromRGB(196,163,97),Enum.Material.Fabric))
        table.insert(repairParts,accessory(model,ra,"RepairHandle",Vector3.new(.18,1.1,.18),CFrame.new(0,-1.3,-.35),Color3.fromRGB(155,113,77),Enum.Material.Wood))
        table.insert(repairParts,accessory(model,ra,"RepairHammer",Vector3.new(.85,.3,.35),CFrame.new(0,-1.85,-.35),Color3.fromRGB(105,121,126),Enum.Material.Metal))
        for _,item in ipairs(repairParts) do item.Transparency=1 end
        accessory(model,torso,"SafetyVest",Vector3.new(1.85,1.5,.12),CFrame.new(0,0,-.58),Color3.fromRGB(224,176,69),Enum.Material.Fabric)
    elseif role=="BeachWorker" then
        accessory(model,ra,"CleaningCloth",Vector3.new(.7,.15,.65),CFrame.new(0,-1,-.25),Color3.fromRGB(235,220,181),Enum.Material.Fabric)
        accessory(model,torso,"BeachCrewBadge",Vector3.new(.6,.4,.12),CFrame.new(.45,.4,-.59),Color3.fromRGB(244,228,189))
    elseif role=="Busker" and job then
        accessory(model,torso,"GuitarBody",Vector3.new(1.5,1.7,.5),CFrame.new(.2,-.35,-.9),Color3.fromRGB(183,121,65),Enum.Material.Wood,Enum.PartType.Ball)
        accessory(model,torso,"GuitarSoundhole",Vector3.new(.45,.45,.04),CFrame.new(.2,-.1,-1.17),Color3.fromRGB(55,41,32),nil,Enum.PartType.Ball)
        -- Neck and saddle centers differ by (-.5, 1.65) in the torso plane.
        accessory(model,torso,"GuitarNeck",Vector3.new(.35,2.3,.17),CFrame.new(-.3,.9,-.92)*CFrame.Angles(0,0,math.atan2(.5,1.65)),Color3.fromRGB(112,74,47),Enum.Material.Wood)
    elseif role=="Gardener" then
        local apron=Color3.fromRGB(153,127,88)
        accessory(model,torso,"GardenApron",Vector3.new(1.58,1.49,.14),CFrame.new(0,-.18,-.55),apron,Enum.Material.SmoothPlastic)
        accessory(model,torso,"GardenApronTie",Vector3.new(2.04,.19,1.06),CFrame.new(0,-.56,0),apron,Enum.Material.SmoothPlastic)
        accessory(model,torso,"GardenApronBackStrap",Vector3.new(.21,1.37,.09),CFrame.new(0,.03,.53)*CFrame.Angles(0,0,.39),apron,Enum.Material.SmoothPlastic)

        local enamel=Color3.fromRGB(73,133,137)
        local edging=Color3.fromRGB(210,167,96)
        local grip=CFrame.new(0,-1.15,-.35)*CFrame.Angles(-1.15,0,0)
        local tankAxis=CFrame.Angles(0,0,math.pi/2)
        jobTool=accessory(model,ra,"WateringCan",Vector3.new(.76,1.02,.94),grip*tankAxis,enamel,Enum.Material.Metal,Enum.PartType.Cylinder)
        accessory(model,ra,"CanRim",Vector3.new(.11,1.08,.99),grip*CFrame.new(0,.375,0)*tankAxis,edging,Enum.Material.Metal,Enum.PartType.Cylinder)
        accessory(model,ra,"CanFoot",Vector3.new(.10,1.05,.97),grip*CFrame.new(0,-.375,0)*tankAxis,Color3.fromRGB(52,98,101),Enum.Material.Metal,Enum.PartType.Cylinder)
        local function tube(name,a,b,diameter,color)
            local frame=CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0)
            return accessory(model,ra,name,Vector3.new((b-a).Magnitude,diameter,diameter),grip*frame,color,Enum.Material.Metal,Enum.PartType.Cylinder)
        end
        local neck=Vector3.new(0,-.08,-.35)
        local rose=Vector3.new(0,.12,-1.23)
        local tip=Vector3.new(0,-.015,-1.37)
        tube("CanSpout",neck,rose,.19,enamel)
        tube("CanRose",rose,tip,.47,edging)
        local handleTop,handleBottom=Vector3.new(.65,.46,.62),Vector3.new(.68,-.14,.68)
        tube("CanHandleTop",Vector3.new(.30,.28,.33),handleTop,.145,edging)
        tube("CanHandleBack",handleTop,handleBottom,.145,edging)
        tube("CanHandleBottom",handleBottom,Vector3.new(.30,-.26,.35),.145,edging)
        local outlet=Instance.new("Attachment")
        -- Preserve the rose's local pour axis through the tank's cylinder rotation.
        outlet.CFrame=tankAxis:ToObjectSpace(CFrame.lookAt(tip,tip+(tip-rose)))
        outlet.Parent=jobTool
        water=Instance.new("ParticleEmitter");water.Name="WaterDrops";water.EmissionDirection=Enum.NormalId.Front;water.Rate=12;water.Lifetime=NumberRange.new(.35,.6);water.Speed=NumberRange.new(1,2);water.Acceleration=Vector3.new(0,-12,0);water.Size=NumberSequence.new(.08);water.Color=ColorSequence.new(Color3.fromRGB(134,213,235));water.Enabled=false;water.Parent=outlet
    elseif role=="Artist" then
        jobTool=accessory(model,ra,"PaintBrush",Vector3.new(.14,1.3,.14),CFrame.new(0,-1.1,-.35),Color3.fromRGB(131,88,61),Enum.Material.Wood)
        accessory(model,ra,"BrushTip",Vector3.new(.19,.3,.19),CFrame.new(0,-1.8,-.35),Color3.fromRGB(64,143,165),Enum.Material.Fabric)
        accessory(model,la,"PaintPalette",Vector3.new(.9,.12,.7),CFrame.new(0,-1,-.3)*CFrame.Angles(-.7,0,0),Color3.fromRGB(190,144,92),Enum.Material.Wood)
    end
    if role == "Vendor" then
        accessory(model, torso, "VendorApron", Vector3.new(1.65, 1.4, 0.14),
            CFrame.new(0, -0.32, -0.61), Color3.fromRGB(222, 215, 188), Enum.Material.Fabric)
    elseif role == "Tourist" then
        accessory(model, torso, "Backpack", Vector3.new(1.4, 1.5, 0.55),
            CFrame.new(0, 0.05, 0.75), Color3.fromRGB(102, 74, 89), Enum.Material.Fabric)
    elseif role == "Fighter" then
        accessory(model, ra, "FighterArmband", Vector3.new(1.08, 0.3, 1.08),
            CFrame.new(0, 0.38, 0), C.gold, Enum.Material.Fabric)
    elseif role == "Commuter" then
        accessory(model, torso, "CrossbodyBag", Vector3.new(1.25, 0.9, 0.35),
            CFrame.new(0.4, -0.5, -0.72), Color3.fromRGB(86, 61, 47), Enum.Material.Fabric)
    end
    if job and not training and not job.supporting then workerFinish(model,torso,role) end
    if training then trainerOutfit(model,torso,la,ra,ll,rl,training) end
    local humanoid = Instance.new("Humanoid")
    humanoid.RigType = Enum.HumanoidRigType.R6
    humanoid.HipHeight=0;humanoid.AutoJumpEnabled=false;humanoid.JumpPower=0;humanoid.JumpHeight=0
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
    local maximum=training and training.health or Config.BotMaxHealth
    humanoid.MaxHealth, humanoid.Health = maximum, maximum
    humanoid.WalkSpeed = avatarRng:NextInteger(7, 11)
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    humanoid.Parent = model
    model.PrimaryPart = root
    if RunService:IsRunning() then root:SetNetworkOwner(nil) end
    local nameLabel,nameplateHealth,nameplateTrack,nameplateFill,nameplatePanel = nameplate(head, displayName)
    local speech = billboard(head, "", Vector3.new(0, 4.4, 0), 185)
    nameLabel.Parent.Name="Nameplate"
    speech.Parent.Name="SpeechBubble";speech.Parent.Size=UDim2.fromOffset(200,48)
    -- Shared projected anchor plus size-relative offset keeps a six-pixel gap:
    -- speech bottom = -48*1.25+24 = -36; nameplate top = -60/2 = -30.
    -- https://create.roblox.com/docs/reference/engine/classes/BillboardGui#SizeOffset
    speech.Parent.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)
    speech.Parent.SizeOffset=Vector2.new(0,1.25)
    nameLabel.Parent.MaxDistance = 18
    speech.Parent.MaxDistance = 24
    speech.Visible = false
    speech.BackgroundColor3 = Color3.fromRGB(244, 237, 211)
    speech.TextColor3 = C.dark
    local bot = {id = "Bot" .. index, name = displayName, role = role, model = model, root = root, humanoid = humanoid,
        training=training,credit={},maxHealth=maximum,health = maximum, alive = true, label = nameLabel, nameplateHealth=nameplateHealth,nameplateTrack=nameplateTrack,nameplateFill=nameplateFill,nameplatePanel=nameplatePanel, speech = speech, questIds=job and job.quests or (not Config.CompactCity and (index==4 and {"sprint"} or index==5 and {"crowd"} or index==6 and {"dodge","arena"})) or nil, job=job, jobTool=jobTool, water=water, carryParts=carryParts, cleaningParts=cleaningParts, repairParts=repairParts, jobStep=0,
        start = home, lastGrounded=home, roamRadius = role == "Commuter" and 200 or 125,
        joints = {ls, rs, lh, rh}, lastGreeting = -1000}
    for _, limb in ipairs(bot.joints) do limb:SetAttribute("RestPose", limb.C0) end
    table.insert(World.Bots, bot)
    model:SetAttribute("AnimationSeed",index);Collection:AddTag(model,"CityResident")
    if training then
        humanoid.WalkSpeed=TrainingRules.RoamSpeed
        bot.trainingRoamStep=index
        model:SetAttribute("TrainingTier",training.id)
        Collection:AddTag(head,"TrainingAimHead")
        nameLabel.Parent.StudsOffsetWorldSpace=Vector3.new(0,3.7,0)
        nameLabel.Parent.MaxDistance=65
        return bot
    end
    if RunService:IsRunning() then
        task.spawn(function()
            task.wait(index * 0.08)
            while model.Parent do
                if bot.alive then
                    if not bot.restSeat and (bot.reactionUntil or 0) > os.clock() then
                        task.wait(0.5)
                    elseif bot.restSeat or (bot.socialUntil or 0)>os.clock() then
                        task.wait(.2)
                    elseif job then
                        bot.jobStep=bot.jobStep%#job.stations+1
                        local station=role=="Sanitation" and World.FindMaintenance and World.FindMaintenance(bot) or job.stations[bot.jobStep]
                        model:SetAttribute("WorkStep",bot.jobStep)
                        for _,item in ipairs(bot.carryParts) do item.Transparency=bot.jobStep==2 and 0 or 1 end
                        bot.working=false;model:SetAttribute("Activity","Walking to work")
                        roamTo(bot,station.position,true)
                        if bot.alive and (Vector3.new(bot.root.Position.X,station.position.Y,bot.root.Position.Z)-station.position).Magnitude<.8 and (bot.reactionUntil or 0)<=os.clock() and (bot.socialUntil or 0)<=os.clock() then
                            bot.humanoid:MoveTo(bot.root.Position);faceToward(bot,station.lookAt)
                            if role=="Soccer" then
                                bot.practiceCycle=(bot.practiceCycle or 0)+1
                                model:SetAttribute("PracticeRoutine",({"Miss","Trip","OwnGoal"})[(bot.practiceCycle-1)%3+1])
                            end
                            bot.working=true;model:SetAttribute("Repairing",station.maintenanceModel~=nil);model:SetAttribute("WorkStarted",workspace:GetServerTimeNow());model:SetAttribute("Activity",station.action or role=="Soccer" and "Practicing missed kicks" or role=="Gardener" and "Watering flowers" or role=="Artist" and "Painting the coast" or "Arranging produce")
                            local workVersion=bot.pathVersion
                            local untilTime=os.clock()+(role=="Soccer" and 6.5 or rng:NextNumber(5,9))
                            while model.Parent and bot.alive and bot.working and bot.pathVersion==workVersion and os.clock()<untilTime and (bot.socialUntil or 0)<=os.clock() and (bot.reactionUntil or 0)<=os.clock() do task.wait(.2) end
                            if model.Parent and bot.working and bot.alive and bot.pathVersion==workVersion and (bot.socialUntil or 0)<=os.clock() and (bot.reactionUntil or 0)<=os.clock() and os.clock()>=untilTime and station.maintenanceModel and World.FinishMaintenance then
                                World.FinishMaintenance(bot,station)
                            end
                            bot.working=false;model:SetAttribute("Repairing",false)
                        end
                        task.wait(.3)
                    else
                        local choice = rng:NextNumber()
                        if choice < .2 and World.WatchPerformance(bot) then
                            task.wait(.3)
                        elseif choice < 0.23 then
                            bot.gestureUntil = os.clock() + rng:NextNumber(1.5, 3.5)
                            if role == "Busker" or role == "Vendor" or rng:NextNumber() < 0.45 then
                                World.Talk(bot)
                            end
                            task.wait(rng:NextNumber(2.5, 5.5))
                        elseif choice < 0.45 and socialize(bot) then
                            task.wait(rng:NextNumber(2.5, 4.5))
                        else
                            local destination, kind = chooseDestination(bot)
                            roamTo(bot, destination)
                            if bot.alive and (destination - bot.root.Position).Magnitude < 13 then
                                if kind=="Performance" then
                                    World.WatchPerformance(bot)
                                elseif kind=="Rest" and restNearby(bot,destination) then
                                    bot.model:SetAttribute("Activity","Exploring the neighborhood")
                                elseif kind == "Browse" or kind == "Watch" or kind == "Rest" then
                                    bot.gestureUntil = os.clock() + 2.5
                                    task.wait(rng:NextNumber(2, 4))
                                elseif rng:NextNumber() < 0.3 then
                                    task.wait(rng:NextNumber(0.7, 2))
                                end
                            end
                        end
                    end
                else task.wait(0.5) end
            end
        end)
        task.spawn(function()
            task.wait(3 + index % 9)
            while model.Parent do
                if bot.alive then noticePlayers(bot) end
                task.wait(2.5 + index % 4)
            end
        end)
    end
    return bot
end

local function atmosphere()
    local lighting = game:GetService("Lighting")
    lighting.ClockTime = 16.5
    lighting.Brightness = 3
    lighting.EnvironmentDiffuseScale = 0.65
    lighting.EnvironmentSpecularScale = 0.65
    lighting.GlobalShadows = true
    lighting.ShadowSoftness = 0.35
    local grade = lighting:FindFirstChild("CityGrade") or Instance.new("ColorCorrectionEffect")
    grade.Name = "CityGrade"
    grade.Contrast = 0.08
    grade.Saturation = 0.08
    grade.TintColor = Color3.fromRGB(255, 248, 237)
    grade.Parent = lighting
    local haze = lighting:FindFirstChild("CityHaze")
    if not haze then
        haze = Instance.new("Atmosphere")
        haze.Name = "CityHaze"
        haze.Parent = lighting
    end
    haze.Density = 0.17
    haze.Haze = 0.3
    haze.Color = Color3.fromRGB(235, 210, 181)
    if Config.CityLayout and Config.CityLayout.MapId == "Map10" then
        -- Late coastal sun. Preserve texture in the pale paths and keep shade cool
        -- enough for gold wayfinding and yellow beams to stand apart.
        lighting.ClockTime = 15.25
        local sky = lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
        sky.Name = "CoastalSky"
        sky.SunAngularSize = 9
        sky.MoonAngularSize = 6
        sky.StarCount = 0
        sky.Parent = lighting
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
            clouds.Name = "CoastalClouds"
            clouds.Cover = 0.25
            clouds.Density = 0.32
            clouds.Color = Color3.fromRGB(255, 248, 234)
            clouds.Parent = terrain
        end
        lighting.GeographicLatitude = 22
        lighting.Brightness = 2.16
        lighting.ExposureCompensation = -0.18
        lighting.Ambient = Color3.fromRGB(86, 98, 129)
        lighting.OutdoorAmbient = Color3.fromRGB(114, 132, 158)
        lighting.ColorShift_Top = Color3.fromRGB(32, 17, 3)
        lighting.ColorShift_Bottom = Color3.fromRGB(7, 14, 22)
        lighting.EnvironmentDiffuseScale = 0.52
        lighting.EnvironmentSpecularScale = 0.34
        lighting.ShadowSoftness = 0.32
        grade.Contrast = 0.052
        grade.Saturation = 0.06
        grade.TintColor = Color3.fromRGB(255, 251, 246)
        haze.Density = 0.17
        haze.Haze = 0.34
        haze.Glare = 0.08
        haze.Color = Color3.fromRGB(199, 227, 244)
        haze.Decay = Color3.fromRGB(135, 151, 187)
    end
end


function World.IsInWarZone(position) return Config.InArena(position) end

local function carAt(car,distance)
    local x=-690+distance*car.direction
    if car.direction<0 then x=690-distance end
    return CFrame.new(x,2.05,car.lane)*CFrame.Angles(0,car.direction>0 and 0 or math.pi,0)
end
-- Traffic yields to residents in its lane. Players remain subject to impact rules.
function World.StepTraffic(car,dt)
    dt=math.clamp(dt,0,.1)
    local previous=car.model:GetPivot()
    local clearance=math.huge
    for _,bot in ipairs(World.Bots) do
        if bot.alive and bot.root.Parent then
            local relative=previous:PointToObjectSpace(bot.root.Position)
            if relative.X>=-8 and math.abs(relative.Z)<5.5 and math.abs(relative.Y)<6 then
                clearance=math.min(clearance,math.max(0,relative.X-9))
            end
        end
    end
    local cruise=car.cruiseSpeed or car.speed
    local target=math.min(cruise,math.sqrt(2*30*clearance))
    car.speed=math.clamp(target,math.max(0,car.speed-30*dt),car.speed+8*dt)
    local travel=math.min(dt*car.speed,clearance)
    if dt>0 and travel<dt*car.speed then car.speed=travel/dt end
    car.distance+=travel
    local wrapped=car.distance>1380
    if wrapped then car.distance-=1380 end
    local nextFrame=carAt(car,car.distance)
    if travel>0 and not wrapped and World.OnVehicleSweep then World.OnVehicleSweep(car,previous,nextFrame) end
    car.model:PivotTo(nextFrame)
    car.model:SetAttribute("Speed",car.speed)
    car.model:SetAttribute("Yielding",target<cruise)
end
-- Three server-owned trainers stroll only inside their original sparring pads.
-- No city path coroutine or player pursuit: targets stay well inside the 32-stud
-- combat boundary, and a stuck MoveTo expires rather than teleporting through cover.
function World.StepTrainingRoam(bot,now)
    if not bot.training or not bot.alive or not bot.model.Parent or not bot.root.Parent or not bot.humanoid.Parent then return end
    local position=bot.root.Position
    local delta=position-bot.start
    if Vector3.new(delta.X,0,delta.Z).Magnitude>TrainingRules.RoamLeash then
        stopWalking(bot)
        bot.model:PivotTo(CFrame.new(bot.start));bot.lastGrounded=bot.start;bot.airSince=nil
        bot.root.AssemblyLinearVelocity=Vector3.zero;bot.root.AssemblyAngularVelocity=Vector3.zero
        bot.humanoid:MoveTo(bot.start);bot.trainingNextMove=now+1.25
        return
    end
    -- Stop on the first frame of a windup, conversation or immobilization, not
    -- only on the slower waypoint cadence. The strike's aim remains fixed.
    if bot.strike or (bot.socialUntil or 0)>now or (bot.reactionUntil or 0)>now
        or bot.root.Anchored or bot.humanoid.SeatPart or bot.humanoid.Sit or bot.humanoid.PlatformStand then
        if bot.trainingDestination then bot.humanoid:MoveTo(position) end
        bot.trainingDestination=nil;bot.trainingNextMove=now+.5
        return
    end
    if now<(bot.trainingStepAt or 0) then return end
    bot.trainingStepAt=now+.25
    if bot.trainingDestination then
        local remaining=bot.trainingDestination-position
        if Vector3.new(remaining.X,0,remaining.Z).Magnitude<=2 or now>=(bot.trainingMoveUntil or 0) then
            bot.humanoid:MoveTo(position);bot.trainingDestination=nil;bot.trainingNextMove=now+1.25
        end
        return
    end
    if now<(bot.trainingNextMove or 0) then return end
    bot.trainingRoamStep=(bot.trainingRoamStep or 0)+1
    local angle=bot.trainingRoamStep*2.399963229728653
    local radius=TrainingRules.RoamRadius*(.65+.175*(bot.trainingRoamStep%3))
    local destination=bot.start+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
    -- After the ring resolves, give the learner one short lateral tracking
    -- pass. Use the position at release, never steer toward a moving player.
    if bot.trackingPoint and bot.trainingTarget and bot.training.id=="rookie" then
        local aim=bot.trackingPoint-position
        local heading=math.atan2(aim.X,aim.Z)
        local across=Vector3.new(math.cos(heading),0,-math.sin(heading))
        local side=delta.X*across.X+delta.Z*across.Z
        local offset=delta+across*(side>0 and -9 or 9)
        offset=Vector3.new(offset.X,0,offset.Z)
        destination=bot.start+offset*(TrainingRules.RoamRadius/math.max(TrainingRules.RoamRadius,offset.Magnitude))
    end
    bot.trackingPoint=nil
    bot.trainingDestination=destination;bot.trainingMoveUntil=now+5
    bot.humanoid.WalkSpeed=TrainingRules.RoamSpeed
    bot.humanoid:MoveTo(destination)
end

function World.Build()
    local old=workspace:FindFirstChild("ScreamSimulatorWorld");if old then old:Destroy() end
    table.clear(World.Bots);table.clear(World.Cars);table.clear(seatReservations)
    pcall(function() PhysicsService:RegisterCollisionGroup("Residents") end)
    PhysicsService:CollisionGroupSetCollidable("Residents","Residents",false)
    atmosphere()
    local parent=Instance.new("Model");parent.Name="ScreamSimulatorWorld";parent.Parent=workspace
    local finishMap10=Config.CityLayout and Config.CityLayout.MapId=="Map10"
    local layout=City.Build(parent,finishMap10);World.WalkPoints=layout.walk;World.ActivityPoints=layout.activities;World.SafeSpawn=layout.spawn
    if finishMap10 then
        require(script.Parent.Map10Finish).Build(parent)
    end
    table.clear(World.Seats);for _,item in ipairs(parent:GetDescendants()) do if item:IsA("Seat") then table.insert(World.Seats,item) end end
    local spawn=Instance.new("SpawnLocation");spawn.Name="SafeSpawn";spawn.Size=Vector3.new(7,.2,7);spawn.CFrame=World.SafeSpawn-Vector3.new(0,3,0);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=1;spawn.CanCollide=false;spawn.Parent=parent
    local roles={"Local","Tourist","Vendor","Commuter","Busker","Fighter"}
    -- Cluster residents at destinations; leave roads and building interiors clear.
    local seeds={{-625,205},{-575,205},{-600,185},{-610,265},{-360,180},{-360,260},{-120,-32},{-145,15},{-92,15},{85,-71},{155,-71},{85,7},{155,7},{-240,403},{0,403},{200,403},{420,403},{-540,403}}
    if layout.seeds then seeds=layout.seeds else
        for i=1,20 do local point=layout.walk[((i-1)*29+5)%#layout.walk+1];table.insert(seeds,{point.X,point.Z}) end
    end
    for i,spot in ipairs(seeds) do makeBot(parent,i,spot[1],spot[2],spot.role or roles[(i-1)%#roles+1],nil,nil,spot.y) end
    for i,job in ipairs(layout.jobs or {}) do local point=job.stations[1].position;makeBot(parent,#seeds+i,point.X,point.Z,job.role,job) end
    -- Dedicated sparring pads sit outside PvP and do not recruit city workers.
    for index,originalTier in ipairs(TrainingRules.Tiers) do
        local tier=originalTier;local padColor=C.green
        local paintSurface
        if Config.CompactCity then
            tier=table.clone(originalTier);local home=Config.CityLayout.TrainingHomes[index];tier.x=home.x;tier.z=home.z;tier.y=home.y or 0
            for _,spec in ipairs(Config.CityLayout.PartSpecs) do
                if spec.id=="TrainingPad"..index then
                    padColor=spec.color
                    local thickness=spec.shape=="Cylinder" and spec.size.X or spec.size.Y
                    paintSurface=spec.position.Y+thickness/2
                    break
                end
            end
        end
        local pad=part(parent,"TrainingPad_"..tier.id,Vector3.new(64,.2,64),Vector3.new(tier.x,Config.CompactCity and (tier.y or 0)+.1 or 1.1,tier.z),padColor,Enum.Material.SmoothPlastic)
        if finishMap10 then pad.Transparency=1;pad.CastShadow=false end
        if finishMap10 and tier.id~="rookie" then
            trainingCourtSign(parent,tier)
        else
            trainingBillboard(parent,tier)
        end
        local bot=makeBot(parent,#World.Bots+1,tier.x,tier.z,"Fighter",nil,tier)
        local padSurface=pad.Position.Y+pad.Size.Y/2
        bot.trainingSurfaceY=math.max(padSurface,paintSurface or padSurface)
    end
    if Config.CompactCity then
        for _,original in ipairs(SupportingNPCs.Roster) do
            local homes=Config.CityLayout.SupportHomes
            local spec=SupportingNPCs.AtHome(original,homes and homes[original.index])
            local bot=makeBot(parent,spec.index,spec.x,spec.z,spec.role,SupportingNPCs.Job(spec))
            SupportingNPCs.Dress(bot,spec,accessory)
        end
    end
    if layout.traffic~=false then
    for i,spec in ipairs({{-368,1,23},{-352,-1,21},{112,1,20},{128,-1,24},{352,1,18},{368,-1,22}}) do
        local m=vehicle(parent,i%2==0 and "Sedan" or "Taxi",i%2==0 and Color3.fromRGB(65+i*15,104,115) or Color3.fromRGB(226,177,64));m.Name="TrafficCar"..i
        local car={model=m,hull=m.CollisionHull,lane=spec[1],direction=spec[2],speed=spec[3],cruiseSpeed=spec[3],distance=(i-1)*210};m:PivotTo(carAt(car,car.distance));table.insert(World.Cars,car)
    end
    for i,pos in ipairs({{-490,-110},{490,105},{-490,130},{690,120}}) do taxi(parent,pos[1],pos[2],"Sedan",Color3.fromRGB(91+i*22,93,99)) end
    end -- compact replacement is pedestrian-only
    if RunService:IsRunning() then
        task.spawn(function()
            local grounding=0
            while parent.Parent do
                local dt=RunService.Heartbeat:Wait();local now=os.clock();grounding+=dt
                for _,car in ipairs(World.Cars) do
                    World.StepTraffic(car,dt)
                end
                local groundParams
                if grounding>=.25 then
                    groundParams=RaycastParams.new();groundParams.FilterType=Enum.RaycastFilterType.Exclude
                    local exclude={}
                    for _,bot in ipairs(World.Bots) do table.insert(exclude,bot.model) end
                    for _,player in ipairs(Players:GetPlayers()) do if player.Character then table.insert(exclude,player.Character) end end
                    groundParams.FilterDescendantsInstances=exclude;groundParams.RespectCanCollide=true
                end
                for _,bot in ipairs(World.Bots) do
                    if bot.water then bot.water.Enabled=bot.alive and bot.working==true end
                    if bot.cleaningParts or bot.repairParts then
                        local repairing=bot.alive and bot.working==true and bot.model:GetAttribute("Repairing")==true
                        if bot.repairingShown~=repairing then
                            bot.repairingShown=repairing
                            if bot.cleaningParts then
                                for _,item in ipairs(bot.cleaningParts) do item.Transparency=repairing and 1 or 0 end
                            end
                            if bot.repairParts then
                                for _,item in ipairs(bot.repairParts) do item.Transparency=repairing and 0 or 1 end
                            end
                        end
                    end
                    if not bot.alive or not bot.root.Parent then continue end
                    World.StepTrainingRoam(bot,now)
                    local gesture=(bot.gestureUntil or 0)>now
                    local working=bot.working==true
                    if bot.gesturingAttr~=gesture then bot.gesturingAttr=gesture;bot.model:SetAttribute("Gesturing",gesture) end
                    if bot.workingAttr~=working then bot.workingAttr=working;bot.model:SetAttribute("Working",working) end
                    if grounding>=.25 and not bot.humanoid.SeatPart then
                        local hit=workspace:Raycast(bot.root.Position+Vector3.new(0,2,0),Vector3.new(0,-20,0),groundParams)
                        local gap=hit and bot.root.Position.Y-hit.Position.Y or 99
                        local heightLimit=Config.CityLayout and Config.CityLayout.MapId=="Map10" and Config.MapMax.Y or 8
                        if gap>5 or gap<1.5 or bot.root.Position.Y>heightLimit or bot.root.Position.Y< -3 then
                            bot.airSince=bot.airSince or now
                            if now-bot.airSince>.45 then
                                -- Invalidate the old path/precision approach before moving
                                -- the resident back. Otherwise its sleeping route coroutine
                                -- can resume toward the waypoint that caused the fall.
                                stopWalking(bot)
                                bot.model:SetAttribute("Activity","Finding a safe route")
                                bot.model:PivotTo(CFrame.new(bot.lastGrounded or bot.start));bot.root.AssemblyLinearVelocity=Vector3.zero;bot.root.AssemblyAngularVelocity=Vector3.zero;bot.humanoid:MoveTo(bot.root.Position);bot.airSince=nil
                            end
                        else bot.airSince=nil;bot.lastGrounded=bot.root.Position end
                    end
                end
                if grounding>=.25 then grounding=0 end
            end
        end)
    end
    return parent
end
function World.UpdateBot(bot)
    bot.model:SetAttribute("ResidentActive",bot.alive==true)
    -- A normal hit already started its flee reaction. Do not cancel that MoveTo here.
    if not bot.alive or bot.health==(bot.maxHealth or Config.BotMaxHealth) then
        stopWalking(bot)
        if bot.gesturingAttr~=false then bot.gesturingAttr=false;bot.model:SetAttribute("Gesturing",false) end
        bot.socialUntil=0;bot.talkingTo=nil;bot.reactionUntil=0;bot.gestureUntil=0
        bot.speechToken=(bot.speechToken or 0)+1;bot.speech.Visible=false
    end
    bot.label.Text=bot.alive and bot.name or "RECOVERING"
    local nameplateMaximum=bot.maxHealth or Config.BotMaxHealth
    local showHealth=bot.alive==true and bot.health<nameplateMaximum
    if bot.nameplateHealth then
        bot.nameplateHealth.Text=tostring(bot.health).." / "..tostring(nameplateMaximum).." HP"
        bot.nameplateHealth.Visible=showHealth;bot.nameplateTrack.Visible=showHealth
        bot.nameplateFill.Size=UDim2.fromScale(nameplateMaximum>0 and math.clamp(bot.health/nameplateMaximum,0,1) or 0,1)
        bot.nameplatePanel.Size=UDim2.fromOffset(180,showHealth and 60 or 36)
    end
    if bot.alive then
        bot.humanoid.Health=bot.health
        if bot.health==(bot.maxHealth or Config.BotMaxHealth) then
            bot.root.Anchored=false;bot.model:PivotTo(CFrame.new(bot.start));bot.root.AssemblyLinearVelocity=Vector3.zero
            if bot.training then
                bot.lastGrounded=bot.start;bot.airSince=nil;bot.root.AssemblyAngularVelocity=Vector3.zero
                bot.humanoid.WalkSpeed=TrainingRules.RoamSpeed
            end
            bot.root:SetNetworkOwner(nil)
        end
    else
        bot.humanoid:MoveTo(bot.root.Position);bot.root.Anchored=true;bot.model:PivotTo(CFrame.new(bot.start-Vector3.new(0,100,0)));bot.speech.Visible=false
    end
end
return World
