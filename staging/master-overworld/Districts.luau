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
    for row=0,5 do
        local height=1.45*(row+1)
        block(model,"Cut-stone seating",origin*V(0,height/2,57+row*2.6),vec(23,height,2.6),row%2==0 and violet or pale,Enum.Material.Sandstone,true)
        for _,side in ipairs({-1,1}) do
            block(model,"Aisle half-step",origin*V(side*12.7,(height-.72)/2,56.35+row*2.6),vec(2.4,height-.72,1.3),ink,Enum.Material.Slate,true)
            block(model,"Aisle landing",origin*V(side*12.7,height/2,57.65+row*2.6),vec(2.4,height,1.3),ink,Enum.Material.Slate,true)
        end
    end
    block(model,"Gallery parapet",origin*V(0,5.7,72.3),vec(27.8,11.4,1.6),violet,Enum.Material.Slate,true)
    block(model,"Inscribed coping",origin*V(0,11.6,72.3),vec(28.8,.6,2),brass,Enum.Material.Metal,true)
    for _,side in ipairs({-1,1}) do
        block(model,"Facade buttress",origin*V(side*10,4,74),vec(3.5,8,2.4),pale,Enum.Material.Limestone,true,true)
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
    for _,angle in ipairs({72,102,133,230,258,286}) do gallery(parent,angle) end
    workshop(parent,-518,-327,12,-85)
    workshop(parent,-519,-298,17,-91)
    workshop(parent,-516,-270,10,-96)
    workshop(parent,-447,-225,11,170)
end
