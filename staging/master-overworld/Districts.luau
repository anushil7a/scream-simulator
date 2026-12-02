local V,CF=CFrame.new,CFrame.Angles
local vec=Vector3.new
local violet=Color3.fromRGB(107,85,132)
local pale=Color3.fromRGB(194,185,170)
local brass=Color3.fromRGB(153,120,72)
local ink=Color3.fromRGB(49,64,79)
local navy=Color3.fromRGB(57,86,121)
local function block(parent,name,frame,size,color,material,solid,wedge)
    local p=Instance.new(wedge and "WedgePart" or "Part")
    p.Name,p.CFrame,p.Size=name,frame,size
    p.Color,p.Material,p.Anchored=color,material,true
    p.CanCollide,p.CanQuery,p.CanTouch=solid,solid,false
    p.CastShadow=math.min(size.X,size.Y,size.Z)>.25
    p.Parent=parent
    return p
end
local function group(parent,name)
    local m=Instance.new("Model")
    m.Name,m.ModelStreamingMode,m.Parent=name,Enum.ModelStreamingMode.Atomic,parent
    return m
end
local function gallery(parent,deg)
    local origin=V(-440,0,350)*CF(0,math.rad(deg),0)
    local model=group(parent,"Titan Stadium · raked gallery")
    local west=deg>180
    local tread=west and Color3.fromRGB(73,82,107) or ink
    local silver=Color3.fromRGB(175,166,178)
    for _,side in ipairs({-1,1}) do
        if west then
            -- The flush sill aligns with the narrow stair at the end of the seat bank.
            block(model,"Gallery entry sill",origin*V(side*12.7,.032,54.8),
                vec(2.34,.06,1.65),brass,Enum.Material.Metal,false)
        end
    end
    for row=0,5 do
        local height=1.45*(row+1)
        block(model,"Cut-stone seating",origin*V(0,height/2,57+row*2.6),vec(23,height,2.6),row%2==0 and violet or pale,Enum.Material.Sandstone,true)
        for _,side in ipairs({-1,1}) do
            block(model,"Aisle half-step",origin*V(side*12.7,(height-.72)/2,56.35+row*2.6),vec(2.4,height-.72,1.3),ink,Enum.Material.Slate,true)
            block(model,"Aisle landing",origin*V(side*12.7,height/2,57.65+row*2.6),vec(2.4,height,1.3),tread,Enum.Material.Slate,true)
            if west and (row==0 or row==2 or row==5) then
                block(model,"Silver aisle nosing",origin*V(side*12.7,height+.028,57.1+row*2.6),
                    vec(2.2,.052,.2),silver,Enum.Material.SmoothPlastic,false)
            end
        end
    end
    block(model,"Gallery parapet",origin*V(0,5.7,72.3),vec(27.8,11.4,1.6),violet,Enum.Material.Slate,true)
    block(model,"Inscribed coping",origin*V(0,11.6,72.3),vec(28.8,.6,2),brass,Enum.Material.Metal,true)
    for _,side in ipairs({-1,1}) do
        block(model,"Facade buttress",origin*V(side*10,4,74),vec(3.5,8,2.4),pale,Enum.Material.Limestone,true,true)
    end
end
local function titanResonator(parent)
    local catalog=require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
    local spec
    for _,boss in ipairs(catalog.Entries) do
        if boss.id=="golem" then spec=boss;break end
    end
    local road=parent.Parent:FindFirstChild("CoastArena")
    assert(spec and road and road:IsA("BasePart") and not road.CanCollide,"Missing Titan floor geometry")
    local origin=V(spec.x,spec.y,spec.z)
    local model=group(parent,"Titan Stadium · resonator floor")
    local rim=Color3.fromRGB(67,62,83)
    local slate=Color3.fromRGB(81,82,103)
    local seam=Color3.fromRGB(103,97,117)
    local mutedBronze=Color3.fromRGB(119,99,75)

    local roadTop=road.Position.Y+road.Size.Y/2
    local rimTop=roadTop+.027
    local fieldTop=roadTop+.047
    assert(roadTop-spec.y<.24,"Titan road would obscure the combat markings")
    local function disc(name,radius,thickness,top,color)
        local p=block(model,name,origin*V(0,top-spec.y-thickness/2,0)*CF(0,0,math.pi/2),
            vec(thickness,2*radius,2*radius),color,Enum.Material.Slate,false)
        p.Shape=Enum.PartType.Cylinder
    end
    disc("Resonator outer course",spec.radius+10,.31,rimTop,rim)
    disc("Dressed resonator field",spec.radius+3.4,.10,fieldTop,slate)

    -- Short chords suggest an engraved rim with construction joints. The combat field stays plain.
    for sector=0,3 do
        local bearing=sector*math.pi/2
        for _,offset in {-.23,0,.23} do
            local angle=bearing+math.pi/4+offset
            local radial=spec.radius+6.2
            block(model,"Engraved perimeter chord",origin*CF(0,angle,0)*V(0,rimTop-spec.y+.012,radial),
                vec(9.2,.024,.62),seam,Enum.Material.SmoothPlastic,false)
        end
        block(model,"Bronze sector joint",origin*CF(0,bearing,0)*V(0,rimTop-spec.y+.016,spec.radius+6.4),
            vec(.62,.032,4.2),mutedBronze,Enum.Material.Metal,false)
    end
end
local function workshop(parent,x,z,height,yaw)
    local o=V(x,32,z)*CF(0,math.rad(yaw),0)
    local m=group(parent,"Chronos · horologist workshop")
    block(m,"Ashlar sill",o*V(0,.6,0),vec(18,1.2,14),ink,Enum.Material.Slate,true)
    block(m,"Workshop",o*V(0,height/2+1,0),vec(16,height,12),pale,Enum.Material.Limestone,true)
    for _,side in ipairs({-1,1}) do
        block(m,"Standing seam roof",o*V(0,height+3,side*3.6)*CF(0,side==1 and math.pi or 0,0),vec(19,4,7.2),navy,Enum.Material.Metal,true,true)
    end
    for _,offset in ipairs({-5.2,0,5.2}) do
        local h=offset==0 and 6 or 3.8
        local y=offset==0 and 4 or 5.2
        block(m,"Cast window surround",o*V(offset,y,-6.15),vec(3.4,h+.7,.5),brass,Enum.Material.Metal,false)
        block(m,"Midnight glazing",o*V(offset,y,-6.46),vec(2.8,h,.28),ink,Enum.Material.Glass,false)
        block(m,"Transom",o*V(offset,y+.7,-6.65),vec(3,.2,.25),brass,Enum.Material.Metal,false)
    end
    block(m,"Cantilever balcony",o*V(0,height-.8,-7),vec(9,.65,2.8),ink,Enum.Material.Metal,true)
    for _,x2 in ipairs({-4,0,4}) do
        block(m,"Baluster",o*V(x2,height+.1,-8.2),vec(.3,1.5,.3),brass,Enum.Material.Metal,false)
    end
    block(m,"Rail",o*V(0,height+.85,-8.2),vec(8.4,.25,.3),brass,Enum.Material.Metal,false)
end
return function(parent)
    titanResonator(parent)
    for _,angle in ipairs({72,102,133,230,258,286}) do gallery(parent,angle) end
    workshop(parent,-518,-327,12,-85)
    workshop(parent,-519,-298,17,-91)
    workshop(parent,-516,-270,10,-96)
    workshop(parent,-447,-225,11,170)
end
