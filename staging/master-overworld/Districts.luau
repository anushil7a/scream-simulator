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
-- Each flat triangle is a pair of right wedges, meeting along a vertical face.
local function triangle(target,name,color,a,b,c,sail)
    local thickness,material=.064,Enum.Material.Limestone
    if sail then thickness,material=.32,Enum.Material.SmoothPlastic end
    local ab,ac,bc=b-a,c-a,c-b
    if ab.Magnitude>bc.Magnitude and ab.Magnitude>ac.Magnitude then a,c=c,a
    elseif ac.Magnitude>bc.Magnitude then a,b=b,a end
    ab,ac,bc=b-a,c-a,c-b
    local back=bc.Unit
    local right=ac:Cross(ab).Unit
    local up=bc:Cross(right).Unit
    local height=math.abs(ab:Dot(up))
    block(target,name,CFrame.fromMatrix((a+b)/2,right,up,back),
        vec(thickness,height,math.abs(ab:Dot(back))),color,material,false,true)
    block(target,name,CFrame.fromMatrix((a+c)/2,-right,up,-back),
        vec(thickness,height,math.abs(ac:Dot(back))),color,material,false,true)
end

local function stormbreakApproach(parent)
    local model=group(parent,"Stormbreak Coast approach")
    local mat=Enum.Material
    local stone=Color3.fromRGB(196,185,159)
    local edging=Color3.fromRGB(112,125,116)
    local teal=Color3.fromRGB(48,83,81)
    local cedar=Color3.fromRGB(115,88,68)
    local ivory=Color3.fromRGB(247,231,192)
    local spine={
        vec(80,0,250),vec(80,0,263),vec(98,0,276),vec(120,0,288),
        vec(132,0,303),vec(132,0,366),vec(136,0,380),vec(146,0,402),
    }

    local function paving(name,color,halfWidth,y)
        local left,right={},{}
        for i,point in ipairs(spine) do
            local previous=(point-spine[math.max(1,i-1)])
            local following=(spine[math.min(#spine,i+1)]-point)
            if i==1 then previous=following end
            if i==#spine then following=previous end
            local side=vec(previous.Z,0,-previous.X).Unit
            local nextSide=vec(following.Z,0,-following.X).Unit
            local bisector=(side+nextSide).Unit
            local offset=bisector*(halfWidth/side:Dot(bisector))
            if i==#spine then
                -- Finish at the north edge of CoastalWalk between its existing paving joints.
                offset-=following*(offset.Z/following.Z)
            end
            local center=point+vec(0,y,0)
            left[i],right[i]=center+offset,center-offset
        end
        for i=1,#spine-1 do
            triangle(model,name,color,left[i],right[i],right[i+1])
            triangle(model,name,color,left[i],right[i+1],left[i+1])
        end
    end
    paving("Limestone edge",edging,8.7,.076)
    paving("Limestone walk",stone,7.9,.118)

    local function wayfinder(name,x,y,z,arrowTilt)
        local postHeight=y+.25
        for _,side in {-1,1} do
            block(model,"Cedar sign post",V(x+side*4.1,postHeight/2,z+.14),
                vec(.44,postHeight,.5),cedar,mat.Wood,true)
        end
        local face=block(model,name,V(x,y,z),vec(11.7,2.34,.28),teal,mat.Wood,true)
        local gui=Instance.new("SurfaceGui")
        gui.Name="Stormbreak direction"
        gui.Face=Enum.NormalId.Front
        gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
        gui.CanvasSize=Vector2.new(350,70)
        gui.LightInfluence=.15
        gui.Parent=face
        local label=Instance.new("TextLabel")
        label.Name="Destination"
        label.BackgroundTransparency=1
        label.Position=UDim2.fromOffset(66,6)
        label.Size=UDim2.fromOffset(278,58)
        label.Font=Enum.Font.GothamBold
        label.Text="STORMBREAK COAST"
        label.TextColor3=ivory
        label.TextScaled=true
        label.Parent=gui
        local arrow=Instance.new("Frame")
        arrow.Name="Arrow"
        arrow.BackgroundTransparency=1
        arrow.Position=UDim2.fromOffset(12,14)
        arrow.Size=UDim2.fromOffset(42,42)
        arrow.Rotation=arrowTilt
        arrow.Parent=gui
        for _,stroke in {{21,21,32,0},{14,15,18,-45},{14,27,18,45}} do
            local line=Instance.new("Frame")
            line.AnchorPoint=Vector2.new(.5,.5)
            line.Position=UDim2.fromOffset(stroke[1],stroke[2])
            line.Size=UDim2.fromOffset(stroke[3],5)
            line.BackgroundColor3=ivory
            line.BorderSizePixel=0
            line.Rotation=stroke[4]
            line.Parent=arrow
        end
    end
    -- The boards face down-route players. Their left arrow points toward world +X.
    wayfinder("Garden landing wayfinder",68,5.9,271,45)
    wayfinder("Coast road wayfinder",128,5.9,399,0)

    -- Shade the open sand west of the court. Leave a through route to the promenade.
    local shade=group(parent,"Breakwater shade")
    local coral=Color3.fromRGB(213,92,54)
    local lagoon=Color3.fromRGB(25,150,157)
    local function canopy(x,z,yaw,tint)
        local origin=V(x,0,z)*CF(0,math.rad(yaw),0)
        local tips={}
        for i,p in {vec(-17,12,-8),vec(15,21,-12),vec(5,14,14)} do
            local post=origin*V(p.X,p.Y/2,p.Z)
            block(shade,"Sail mast",post,vec(.88,p.Y,.88),cedar,mat.Wood,true)
            block(shade,"Mast cap",origin*V(p),vec(1.04,1.2,1.04),teal,mat.Metal,false)
            tips[i]=origin*(p-vec(0,.6,0))
        end
        local low=(tips[1]+tips[2]+tips[3])/3-vec(0,3,0)
        for i,a in tips do
            local b=tips[i%3+1]
            triangle(shade,"Shade sail",i==1 and ivory or tint,a,b,low,true)
            block(shade,"Sail hem",CFrame.lookAt((a+b)/2,b),vec(.39,.39,(b-a).Magnitude),ivory,mat.Fabric,false)
        end
        for _,side in {-1,1} do
            local seat=origin*V(side*4,0,-2)*CF(0,side*-.28,0)
            block(shade,"Bench back",seat*V(0,2.32,1.05)*CF(.14,0,0),vec(6,1.7,.26),tint,mat.Wood,true)
            block(shade,"Bench slats",seat*V(0,1.3,0),vec(6,.4,2.4),cedar,mat.WoodPlanks,true)
            for _,dx in {-2.25,2.25} do
                block(shade,"Bench foot",seat*V(dx,.55,0),vec(.55,1.1,2.15),teal,mat.Metal,true)
            end
        end
    end
    canopy(-59,348,20,lagoon)
    canopy(-20,317,-149,coral)
    local crown=parent:FindFirstChild("LandmarkCoastPalm0 feathered crown")
    if crown then
        for i,pos in {vec(-88,24,337),vec(-84,17,347),vec(-39,21,307),vec(11,19,313)} do
            local trunk=block(shade,"Date palm",V(pos.X,pos.Y/2,pos.Z),vec(1.5,pos.Y,1.5),cedar,mat.Wood,true)
            local leaves=crown:Clone()
            leaves.Name="Beach fronds"
            leaves:ScaleTo(pos.Y/12)
            leaves:PivotTo(trunk.CFrame*V(0,pos.Y/2,0)*CF(0,i*1.26,0))
            leaves.Parent=shade
        end
    end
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
local function anthemColosseum(parent)
    local world=parent.Parent
    local stadium=world.Map10Finishing.Stadium
    local mat=Enum.Material
    local gold=Color3.fromRGB(222,172,85)
    local wine=Color3.fromRGB(120,40,65)
    local teal=Color3.fromRGB(43,85,95)
    -- Keep the outside corners and the original tread elevations on both sides of each aisle.
    local function split(p,left,right)
        local frame,size=p.CFrame,p.Size
        local other=p:Clone()
        other.Name=p.Name.."Return"
        local function span(part,a,b)
            part.Size=vec(b-a,size.Y,size.Z)
            part.CFrame=frame*V((a+b)/2,0,0)
        end
        span(p,-size.X/2,left)
        span(other,right,size.X/2)
        other.Parent=p.Parent
    end
    for _,side in {0,1,3,4,5,6,7} do
        local bank=group(parent,"Anthem gallery "..side)
        for row=0,4 do
            local seat=world["ArenaTier"..row..side]
            local trim=stadium["StadiumTier"..row.."_"..side.."Coping"]
            local top=seat.Position.Y+seat.Size.Y/2
            seat.CFrame+=vec(0,top/2-seat.Position.Y,0)
            seat.Size=vec(seat.Size.X,top,seat.Size.Z)
            trim.Color=row==4 and brass or teal
            seat.Parent,trim.Parent=bank,bank
            if side==4 or side==6 then
                split(seat,-13,13)
                split(trim,-13,13)
            elseif side==7 then
                -- CoastArena runs obliquely through this bank, west of the arch center.
                split(seat,-42.5,16)
                split(trim,-42.5,16)
            end
        end
        if side==1 or side==3 then continue end -- Open garden approach, no arch.
        local crown=stadium["StadiumCrown"..side.."Stone3"]
        crown.Color=brass
        for _,sign in {-1,1} do
            local frame=crown.CFrame*V(sign*17,-10,0)
            block(bank,"Anthem standard",frame,vec(8,14,.25),wine,mat.Fabric,false)
            block(bank,"Pennant point",frame*V(0,-7,0)*CF(0,0,math.pi/4),vec(5.65,5.65,.2),wine,mat.Fabric,false)
            block(bank,"Gilt hem",frame*V(0,-6.5,0),vec(8,.55,.39),gold,mat.Metal,false)
            for stem=-1,1 do
                block(bank,"Pitch fork",frame*V(stem*2,0,0),vec(.72,stem==0 and 9 or 5,.43),gold,mat.Metal,false)
            end
            block(bank,"Fork bridge",frame*V(0,-2.2,0),vec(4.7,.72,.4),gold,mat.Metal,false)
        end
    end

    -- Keep the haunches under the gallery without a low bar across the west camera path.
    local soffit=stadium.StadiumWestSoffit
    soffit.Size=vec(soffit.Size.Z,soffit.Size.Y,soffit.Size.X)
    soffit.CFrame*=CF(0,math.pi/2,0)
    split(soffit,-13,13)

    local floor=world.ArenaFloor
    floor.Color,floor.Material=pale,mat.Limestone
    floor.Size=vec(floor.Size.X,.1,floor.Size.Z)
    floor.Position-=vec(0,.03,0)
    local model=group(parent,"Anthem court")
    local center=V(floor.Position.X,0,floor.Position.Z)
    local radius
    for _,boss in require(game:GetService("ReplicatedStorage").Shared.BossCatalog).Entries do
        if boss.id=="aurelia" then radius=boss.radius;break end
    end
    -- Keep the actual dotted boundary visible on a quiet, dark field.
    local function disc(name,r,top,color)
        local p=block(model,name,center*V(0,top/2,0)*CF(0,0,math.pi/2),
            vec(top,2*r,2*r),color,mat.Concrete,false)
        p.Shape=Enum.PartType.Cylinder
    end
    disc("Anthem collar",radius+10,.142,teal)
    disc("Brass fillet",radius+2,.18,gold)
    disc("Anthem stage",radius+1,.214,ink)
    for i=0,23 do
        local ray=center*CF(0,i*math.pi/12,0)
        block(model,"Beat",ray*V(0,.144,radius+6),vec(i%3==0 and 2.4 or .7,.05,i%3==0 and 6 or 3),gold,mat.Metal,false)
    end
    for i=0,3 do
        local cover=world["ArenaCover"..i]
        cover.Color=teal
        block(model,"Plinth foot",cover.CFrame*V(0,-2.32,0),vec(12.55,1.25,12.55),ink,mat.Slate,false)
        block(model,"Plinth band",cover.CFrame*V(0,1.55,0),vec(12.25,.42,12.25),gold,mat.Metal,false)
        block(model,"Plinth capital",cover.CFrame*V(0,2.6,0),vec(12.7,.87,12.7),pale,mat.Limestone,false)
    end
    block(model,"North approach",center*V(0,.05,-127.5),vec(26,.1,75),pale,mat.Limestone,false)
    block(model,"West approach",center*V(-134,.05,0),vec(88,.1,26),pale,mat.Limestone,false)
    -- Narrow the paving through the diagonal arch, then rejoin the full coastal boulevard.
    local road=world.CoastArena
    road.Size-=vec(0,0,134)
    road.Position+=vec(0,0,67)
    block(model,"Coastal aisle",center*V(-100,.05,73.5),vec(12,.1,121),pale,mat.Limestone,false)
    for _,sign in {-1,1} do
        block(model,"Coast border",center*V(-100+sign*5.4,.1,73.5),vec(.9,.08,121),teal,mat.Concrete,false)
        block(model,"North border",center*V(sign*12,.1,-127.5),vec(1,.08,75),teal,mat.Concrete,false)
        block(model,"West border",center*V(-134,.1,sign*12),vec(88,.08,1),teal,mat.Concrete,false)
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
local function workshop(parent,x,z,height,yaw,tradeSign)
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
    local glass=Color3.fromRGB(63,94,111)
    local function upper(name,px,py,pz,sx,sy,sz,color,material,solid)
        return block(m,name,o*V(px,py,pz),vec(sx,sy,sz),color,material,solid)
    end
    upper("Limestone eave course",0,height+.77,-6.085,16.12,.28,.38,pale,Enum.Material.Limestone,false)
    if height>=12 then
        local floor=height-4.45
        local wide=height>=16
        local doorWidth=wide and 4.45 or 3.65
        local deckWidth=wide and 9 or 7.8
        upper("Cantilever balcony",0,floor-.325,-7,deckWidth,.65,2.8,ink,Enum.Material.Metal,true)
        upper("Bronze balcony threshold",0,floor+.055,-6.28,doorWidth+.24,.11,.62,brass,Enum.Material.Metal,false)
        upper("Limestone balcony architrave",0,floor+2.48,-6.10,doorWidth+.68,5.02,.4,pale,Enum.Material.Limestone,false)
        upper("Dark balcony door frame",0,floor+2.38,-6.34,doorWidth,4.76,.24,ink,Enum.Material.Metal,false)
        for _,side in ipairs({-1,1}) do
            upper("Glazed balcony door leaf",side*doorWidth*.235,floor+2.73,-6.49,doorWidth*.41,3.54,.12,glass,Enum.Material.Glass,false)
            upper("Recessed door kickplate",side*doorWidth*.235,floor+.57,-6.49,doorWidth*.41,.56,.12,navy,Enum.Material.Metal,false)
            upper("Cantilever corbel",side*(deckWidth/2-1.1),floor-.98,-6.47,.6,1.4,1.3,ink,Enum.Material.Slate,false)
        end
        upper("Glazed door transom",0,floor+3.48,-6.59,doorWidth,.15,.14,brass,Enum.Material.Metal,false)
        for _,post in ipairs({-1,-.5,.5,1}) do
            upper("Baluster",post*(deckWidth/2-.22),floor+.64,-8.2,.24,1.28,.24,brass,Enum.Material.Metal,false)
        end
        upper("Rail",0,floor+1.29,-8.2,deckWidth-.2,.22,.28,brass,Enum.Material.Metal,false)
    else
        -- The shorter shops have enough height for an attic light but no full second-storey door.
        local width=height==10 and 3.7 or 4.6
        local y=height-1.17
        upper("Attic window casing",0,y,-6.18,width,2.44,.42,brass,Enum.Material.Metal,false)
        upper("Attic window glazing",0,y,-6.45,width-.42,1.92,.16,glass,Enum.Material.Glass,false)
        upper("Attic window mullion",0,y,-6.56,.16,1.97,.14,ink,Enum.Material.Metal,false)
        upper("Limestone attic sill",0,y-1.18,-6.34,width+.45,.22,.75,pale,Enum.Material.Limestone,false)
    end
    for _,side in ipairs({-1,1}) do
        local y=height>=16 and height-2.45 or height-2.1
        local z=height>=16 and -.8 or 1.5
        upper("Side light stone casing",side*8.085,y,z,.35,2.7,3.7,pale,Enum.Material.Limestone,false)
        upper("Side light glazing",side*8.32,y,z,.17,2.18,3.18,glass,Enum.Material.Glass,false)
        upper("Side light brass sill",side*8.25,y-1.32,z,.52,.2,3.9,brass,Enum.Material.Metal,false)
    end
    if tradeSign then
        local iron=Color3.fromRGB(61,70,73)
        local ivory=Color3.fromRGB(224,213,183)
        local patina=Color3.fromRGB(139,111,78)
        local signX,signY=5.9,9.7
        upper("Clock sign wall plate",signX,11.89,-6.08,.55,2.34,.4,iron,Enum.Material.Metal,false)
        upper("Projecting iron arm",signX,12.23,-7.71,.27,.36,3.62,iron,Enum.Material.Metal,false)
        upper("Clock hanger",signX,11.94,-9.02,.24,.55,.27,iron,Enum.Material.Metal,false)
        local clock=o*V(signX,signY,-9.02)*CF(0,math.rad(22),0)
        local function disc(name,frame,thickness,diameter,color,material)
            local wheel=block(m,name,frame,vec(thickness,diameter,diameter),color,material,false)
            wheel.Shape=Enum.PartType.Cylinder
        end
        disc("Turned clock casing",clock,.47,4.25,patina,Enum.Material.Metal)
        for _,side in ipairs({-1,1}) do
            local faceX=side*.3
            disc("Clock enamel dial",clock*V(side*.254,0,0),.065,3.79,ivory,Enum.Material.SmoothPlastic)
            for index=0,11 do
                local angle=index*math.pi/6
                block(m,"Clock dial index",clock*V(faceX,0,0)*CF(angle,0,0)*V(0,1.56,0),
                    vec(.045,index%3==0 and .25 or .16,.11),iron,Enum.Material.SmoothPlastic,false)
            end
            for index,angle in ipairs({-side*math.rad(56),side*math.rad(43)}) do
                local length=index==1 and .9 or 1.35
                block(m,"Clock hand",clock*V(side*.338,0,0)*CF(angle,0,0)*V(0,length/2-.13,0),
                    vec(.06,length,index==1 and .16 or .105),ink,Enum.Material.Metal,false)
            end
            disc("Clock pin",clock*V(side*.393,0,0),.08,.25,patina,Enum.Material.Metal)
        end
    end
end

local function chronosShopWalk(parent)
    local walk=group(parent,"Chronos · shop walk")
    local stone=Color3.fromRGB(172,165,151)
    local edge=Color3.fromRGB(122,119,111)
    local threshold=Color3.fromRGB(188,177,151)
    -- Seat the paving into the surveyed y32 ground. The original plateau remains the walk surface.
    block(walk,"Flush shop walk",V(-500,32.018,-300),vec(6,.076,88),stone,Enum.Material.Pavement,false).CastShadow=false
    for _,side in ipairs({-1,1}) do
        block(walk,"Inset shop walk edge",V(-500+side*2.84,32.027,-300),vec(.22,.072,87.8),edge,Enum.Material.Slate,false).CastShadow=false
    end
    for _,site in ipairs({{-518,-327,-85},{-519,-298,-91},{-516,-270,-96}}) do
        local x,z,yaw=table.unpack(site)
        local frontage=V(x,32,z)*CF(0,math.rad(yaw),0)
        block(walk,"Flush shop threshold",frontage*V(0,.031,-11.76),vec(4.5,.08,9.7),threshold,Enum.Material.Pavement,false).CastShadow=false
    end
end

local function chronosRetainingTerrace(parent)
    local terrace=group(parent,"Chronos · retaining terrace")
    local inner,north,south=-520,-338,-259
    local function course(name,west,bottom,top,tint,material)
        local width,height=inner-west,top-bottom
        local x,y=(inner+west)/2,(bottom+top)/2
        block(terrace,name,V(x,y,(north+south)/2),vec(width,height,south-north),tint,material,true)
        for _,side in {-1,1} do
            local endZ=side==1 and north or south
            -- Continue each course around a splayed return into the original cliff.
            local pose=CFrame.fromMatrix(vec(x,y,endZ-side*4.5),Vector3.yAxis*side,-Vector3.xAxis,Vector3.zAxis*side)
            block(terrace,name.." return",pose,vec(height,width,9),tint,material,true,true)
        end
    end
    local mat=Enum.Material
    course("Coastal footing",-528.7,-.18,3.2,Color3.fromRGB(125,119,108),mat.Slate)
    course("Dressed retaining wall",-527,3.16,30.25,Color3.fromRGB(151,140,123),mat.Limestone)
    course("Workshop coping",-527.45,30.21,32,Color3.fromRGB(178,165,143),mat.Limestone)
    for _,z in {-312.5,-284} do
        for bay=0,4 do
            -- Shallow alternating ashlar blocks mark the shared structural bays.
            local width=bay%2==0 and 2.7 or 2.15
            block(terrace,"Rusticated pier block",V(-527,5.85+bay*5.4,z),vec(.72,5.32,width),
                Color3.fromRGB(161,151,134),mat.Limestone,true)
        end
    end
end

local function amphitheatreRetainingFace(parent)
    local world=parent.Parent
    local plateau=assert(world:FindFirstChild("AmphitheatrePlateau0"))
    local garden=assert(world:FindFirstChild("CentralGardenTerrace0"))
    local eastGarden=assert(world:FindFirstChild("CentralGardenTerrace3"))
    local gardenTop=garden.Position.Y+garden.Size.Y/2
    local plateauTop=plateau.Position.Y+plateau.Size.Y/2
    local faceZ=plateau.Position.Z+plateau.Size.Z/2
    local first=plateau.Position.X-plateau.Size.X/2+.3
    local last=eastGarden.Position.X+eastGarden.Size.X/2-.8
    local span=(last-first)/4
    local ash=Color3.fromRGB(100,95,112)
    local shadow=Color3.fromRGB(68,64,83)
    local violetStone=Color3.fromRGB(119,105,133)
    local coping=Color3.fromRGB(143,133,152)

    for bay=1,4 do
        local x=first+(bay-.5)*span
        local model=group(parent,"Amphitheatre retaining bay "..bay)
        local function course(name,height,center,depth,color)
            block(model,name,V(x,center,faceZ+depth/2-.12),vec(span-.22,height,depth),color,Enum.Material.Slate,false)
        end
        local panelHeight=plateauTop-gardenTop-1.3
        course("Dressed retaining field",panelHeight,gardenTop+panelHeight/2-.08,.45,ash)
        course("Grounded retaining sill",2.6,gardenTop+1.22,1.1,shadow)
        course("Concert coping",.8,plateauTop-.70,.68,coping)
        -- The raised fins rise from a shared sill like the venue's meter bars.
        for index=-1,1 do
            local height=index==0 and 9.6 or (index==-1 and 5.6 or 7.2)
            block(model,"Acoustic stone fin",V(x+index*8.1,gardenTop+2.24+height/2,faceZ+.34),
                vec(index==0 and 4.5 or 3.7,height,.96),violetStone,Enum.Material.Slate,false)
        end
    end
end

-- The two authored models share a ten-stud height and a pivot at the foot of the trunk.
local function plantTree(parent, species, name, origin, height)
    local templates=script.Parent:FindFirstChild("CivicTrees")
    local template=templates and templates:FindFirstChild(species)
    if not (template and template:IsA("Model") and template:FindFirstChild("Pine trunk base")) then
        return false
    end
    local tree=template:Clone()
    tree.Name=name
    tree.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    tree.WorldPivot=CFrame.identity
    tree:ScaleTo(height/10)
    tree:PivotTo(origin)
    tree.Parent=parent
    return true
end

local function nexusPlazaTrees(parent)
    local finishing=parent.Parent:FindFirstChild("Map10Finishing")
    local landmark=finishing and finishing:FindFirstChild("Landmark")
    if not landmark then return end
    local planters={
        {"-388_-326",13.4}, {"-216_-326",12.9}, {"-400_-369",12.6},
        {"-205_-369",13.5}, {"-469_-218",12.2}, {"-128_-217",13.1},
    }
    for _,planter in planters do
        local suffix,height=table.unpack(planter)
        local key="LandmarkPlazaGarden"..suffix
        local trunk=landmark:FindFirstChild(key.."Trunk1")
        local crown=landmark:FindFirstChild(key.."Cypress1")
        local soil=landmark:FindFirstChild(key.."Soil")
        if not (trunk and crown and soil and trunk:IsA("BasePart") and crown:IsA("BasePart") and soil:IsA("BasePart")) then continue end
        local towardSoil=soil.Position-trunk.Position
        local yaw=math.atan2(-towardSoil.Z,towardSoil.X)
        local origin=V(trunk.Position.X,soil.Position.Y+soil.Size.X/2,trunk.Position.Z)*CF(0,yaw,0)
        if not plantTree(parent,"Plaza","Nexus plaza tree "..suffix,origin,height) then continue end
        trunk:Destroy()
        crown:Destroy()
        -- Cypress0 is the old tree's second crown, suspended three studs above
        -- the soil. Cypress2 is the independent underplanting in the same bed.
        local secondary=landmark:FindFirstChild(key.."Cypress0")
        if secondary then secondary:Destroy() end
    end
end

local function swordFan(model,root,reach)
    for i=0,6 do
        local outer=i<4
        local tilt=outer and .46 or 1.04
        local length=reach-.15*(i%3)
        local color=outer and Color3.fromRGB(52,117,83) or Color3.fromRGB(136,169,71)
        local frame=root*CF(0,outer and i*math.pi/2 or i*2*math.pi/3+.6,0)*CF(tilt,0,0)*V(0,.26,-length/2)
        block(model,"Sword leaf",frame,vec(outer and .92 or .66,.52,length),color,Enum.Material.SmoothPlastic,false,true)
    end
end

-- Leave the central axis and the angled Rookie walk open.
local function listeningGarden(parent,side,x,z,height,yaw)
    local model=group(parent,side.." listening garden")
    local mat=Enum.Material
    local jade=Color3.fromRGB(47,103,104)
    local limestone=Color3.fromRGB(223,214,186)
    local origin=V(x,32,z)
    local inward=(side=="West" or side=="West promenade") and 1 or -1
    block(model,"Jade bed",origin*V(0,.78,0),vec(10,1.56,17),jade,mat.Slate,true)
    block(model,"Coping",origin*V(0,1.65,0),vec(10.3,.2,17.3),limestone,mat.Limestone,false)
    block(model,"Underplanting",origin*V(0,1.78,0),vec(9,.12,16),Color3.fromRGB(93,116,70),mat.Grass,false)
    plantTree(model,"Plaza","Shade tree",origin*V(-inward,1.48,0)*CF(0,yaw,0),height)
    -- Small fans of leaves keep the silhouette without four more full shrub unions.
    for _,sign in {-1,1} do
        local root=origin*V(inward*.85,1.65,sign*4.65)*CF(0,yaw+sign,0)
        swordFan(model,root,sign==inward and 2.75 or 2.35)
    end
    local seat=origin*V(inward*6.45,0,0)*CF(0,math.pi/2,0)
    block(model,"Seat plinth",seat*V(0,.64,0),vec(9,1.28,2),jade,mat.Slate,true)
    block(model,"Cedar bench",seat*V(0,1.50,0),vec(10,.44,2.5),Color3.fromRGB(152,90,48),mat.Wood,true)
    for _,endSign in {-1,1} do
        block(model,"Bronze strap",seat*V(endSign*4,.78,0),vec(.28,.96,2.06),brass,mat.Metal,false)
    end
end
-- The two slopes face along the retaining wall. Keep the full 28-stud
-- approach open between the pavilion and the shops above.
local function tideGallery(parent)
    local model=group(parent,"Nexus cascade terrace")
    local mat=Enum.Material
    local stone=Color3.fromRGB(218,206,177)
    local jade=Color3.fromRGB(48,110,112)
    local gold=Color3.fromRGB(190,126,62)
    local pool=Color3.fromRGB(66,168,170)
    local center=V(-341,0,-86)
    local function piece(name,x,y,z,w,h,d,color,material,solid)
        return block(model,name,center*V(x,y,z),vec(w,h,d),color,material,solid)
    end
    piece("Spillway abutment",0,16,0,40,32,28,stone,mat.Limestone,true)
    local paving=Color3.fromRGB(178,154,127)
    piece("Overlook inlay",0,32.04,-10,12,.08,8,paving,mat.Pavement,false)
    piece("Crossing",0,32.04,0,40,.08,12,paving,mat.Pavement,false)
    piece("Crossing border",0,32.04,6.4,40,.08,.8,jade,mat.Slate,false)
    piece("Eave seam",0,49.2,0,.65,1.65,25.4,ink,mat.Metal,false)
    piece("Watch rail",0,33.35,13,40,2.7,2,jade,mat.Slate,true)
    piece("Watch cap",0,34.83,13,40,.26,2.4,gold,mat.Metal,false)
    for _,s in {-1,1} do
        -- Stop short of the garden wall so the east foot has room for a full turn.
        local run=s==1 and 56 or 66
        local mid=s*(20+run/2)
        local angle=math.atan(32/run)
        local span=math.sqrt(run^2+32^2)
        block(model,"Concourse slope",center*V(mid,16,0)*CF(0,-s*math.pi/2,0),
            vec(28,32,run),stone,mat.Limestone,true,true)
        local function slope(name,dy,z,length,height,depth,color,material,solid)
            -- Cut the lower end of the rail back from the flat turning lane.
            local inset=z==13 and 1 or 0
            block(model,name,center*V(mid,16+dy,z)*CF(0,0,-s*angle)*V(-s*inset,0,0),
                vec(length-2*inset,height,depth),color,material,solid)
        end
        slope("Slope runner",.05,0,span-.16,.08,12,paving,mat.Pavement,false)
        for _,z in {-1,1} do
            slope("Slope border",.05,z*6.4,span-.16,.08,.8,jade,mat.Slate,false)
            for i=0,1 do
                block(model,"Descent chevron",center*V(s*(8+i*2.7),32.11,z*1.43)*CF(0,s*z*.89,0),
                    vec(4,.06,.88),stone,mat.SmoothPlastic,false)
            end
        end
        slope("Sloping parapet",1.28,13,span-.8,2.48,2,jade,mat.Slate,true)
        slope("Parapet cap",2.78,13,span-.8,.26,2.3,gold,mat.Metal,false)
        slope("Front stringcourse",-2.1,14.16,span-6,1.1,.45,jade,mat.Slate,false)
        for i=0,3 do
            local x=20+i*(s==1 and 14 or 17)
            local y=32-(x-20)*32/run
            piece("Ramp pier",s*x,(y+3)/2,13.8,2.5,y+3,2.8,ink,mat.Slate,true)
            piece("Copper saddle",s*x,y+3.18,13.8,2.8,.36,3.1,gold,mat.Metal,false)
        end
        -- Lifted eaves and paired uprights frame the stands from the city side.
        for _,z in {-9,9} do
            piece("Gate foot",s*14,33,z,3.4,2,3.4,jade,mat.Slate,true)
            piece("Gate post",s*14,41.5,z,1.7,15,1.7,ink,mat.Metal,true)
            piece("Gate collar",s*14,47.8,z,2.4,.7,2.4,gold,mat.Metal,false)
        end
        piece("Gate lintel",s*14,50.18,0,2.8,2.36,23,ink,mat.Metal,true)
        local roof=center*V(s*10.32,51,0)*CF(0,0,s*.18)
        block(model,"Folded jade eave",roof,vec(20.9,1.35,25),jade,mat.Metal,true)
        block(model,"Eave piping",roof*V(0,-.36,12.6),vec(21,.33,.32),gold,mat.Metal,false)
        block(model,"Eave piping",roof*V(0,-.36,-12.6),vec(21,.33,.32),gold,mat.Metal,false)
        for i=1,4 do
            piece("Chime",s*(5.5+i*1.45),48.42-i*.34,9,.52,4+i*1.08,.52,gold,mat.Metal,false)
        end
    end

    piece("Recessed fountain",0,16,14.35,34,31,1,ink,mat.Slate,false)
    piece("Catch basin",0,.8,20,36,1.6,12,jade,mat.Slate,true)
    piece("Catch pool",0,1.62,19.9,34,.12,10,pool,mat.SmoothPlastic,false)
    piece("Pool lip",0,1.86,25.5,36,.52,1,stone,mat.Limestone,true)
    for _,s in {-1,1} do
        piece("Basin return",s*17.5,1.86,19.5,1,.52,11,stone,mat.Limestone,true)
        for i=1,3 do
            local h=32-i*3.8
            piece("Harp rib",s*(10+i*1.98),h/2+1.68,15.7,1.55,h,1.8,jade,mat.Slate,true)
            piece("Harp key",s*(10+i*1.98),h+1.92,15.7,1.7,.48,2,gold,mat.Metal,false)
        end
    end
    for _,i in {-1,0,1} do
        local x=i*7
        local top=i==0 and 31 or 25
        local width=i==0 and 7 or 4.5
        piece("Fountain weir",x,top-.6,16,width+1.2,1.2,2.6,gold,mat.Metal,true)
        local drop=top-1.68
        piece("Water curtain",x,top-drop/2,17.42,width,drop,.42,pool,mat.SmoothPlastic,false)
        for _,side in {-1,1} do
            local len=drop*(side<0 and .69 or .42)
            piece("Water glint",x+width*side*.37,top-len/2,17.66,.26,len,.06,
                Color3.fromRGB(148,220,208),mat.SmoothPlastic,false)
        end
        piece("Running water",x,top+.06,16.5,width,.12,2.26,pool,mat.SmoothPlastic,false)
        local foam=piece("Whitewater",x,1.78,17.8,width+.4,.2,1.5,Color3.fromRGB(179,226,209),mat.SmoothPlastic,false)
        local mist=Instance.new("ParticleEmitter")
        mist.Texture="rbxasset://textures/particles/smoke_main.dds"
        mist.Rate=6
        mist.Speed=NumberRange.new(2,4)
        mist.Lifetime=NumberRange.new(.5,.85)
        mist.Size=NumberSequence.new(1.3,3.1)
        mist.Transparency=NumberSequence.new(.36,1)
        mist.Parent=foam
        -- The lip is outside the opaque sheet so droplets stay visible at low angles.
        local lip=piece("Foaming lip",x,top,17.79,width,.32,.34,Color3.fromRGB(180,234,222),mat.SmoothPlastic,false)
        local spray=Instance.new("ParticleEmitter")
        spray.Texture=mist.Texture
        spray.EmissionDirection=Enum.NormalId.Bottom
        spray.Orientation=Enum.ParticleOrientation.VelocityParallel
        spray.Speed=NumberRange.new(12)
        spray.Acceleration=vec(0,-36,2)
        spray.Lifetime=NumberRange.new((math.sqrt(144+72*drop)-12)/36)
        spray.Rate=15
        spray.Size=NumberSequence.new(1.55,2.8)
        spray.Squash=NumberSequence.new(-1.6)
        spray.Transparency=NumberSequence.new(.22,.55)
        spray.Parent=lip
    end
end

local function anthemWalk(parent)
    local model=group(parent,"Anthem walk")
    local mat=Enum.Material
    local jade=Color3.fromRGB(43,96,99)
    local gilt=Color3.fromRGB(220,159,74)
    local ivory=Color3.fromRGB(228,216,182)
    local wine=Color3.fromRGB(138,49,68)
    local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
    for _,road in layout.CourtWalks do
        block(model,road.name,V(road.x,.05,road.z),vec(road.width,.1,road.depth),pale,mat.Limestone,false)
    end
    -- Leave the border open at each junction and move the sign onto the verge.
    for _,id in {"WestGardenGardensSign","WestGardenGardensPost0","WestGardenGardensPost1"} do
        parent.Parent[id].Position+=vec(0,0,12)
    end
    for _,edge in {{-489,-441,-58},{-427,-265,-58},{-475,-343,-46},{-317,-251,-46}} do
        local a,b,z=table.unpack(edge)
        block(model,"Jade curb",V((a+b)/2,.14,z),vec(b-a,.08,1),jade,mat.Concrete,false)
    end
    for _,x in {-488,-476} do
        block(model,"Shore curb",V(x,.14,8.5),vec(1,.08,107),jade,mat.Concrete,false)
    end
    for _,x in {-434,-330,-258,-482} do
        local tile=V(x,.14,-52)*CF(0,math.pi/4,0)
        block(model,"Crossing tile",tile,vec(8,.08,8),jade,mat.Slate,false)
        for j=-1,1 do
            block(model,"Meter key",V(x+j*1.5,.21,-52),vec(.86,.06,j==0 and 6 or 3),gilt,mat.Metal,false)
        end
    end

    -- Read the fork from either direction without placing a post in the walking lane.
    local world=parent.Parent
    local post=V(-491,0,-61)
    block(model,"Signal mast",post*V(0,7.5,0),vec(1.6,15,1.6),ink,mat.Metal,true)
    block(model,"Signal cap",post*V(0,15.3,0),vec(2.1,.6,2.1),gilt,mat.Metal,false)
    for _,turn in {{0,"NEXUS  →"},{-math.pi/2,"←  WEST GATE"}} do
        local frame=post*CF(0,turn[1],0)*V(8.8,12.25,0)
        local sign=block(model,"Direction",frame,vec(16,4,.65),jade,mat.Metal,true)
        block(model,"Hanger",frame*V(0,2.24,0),vec(17,.48,.8),gilt,mat.Metal,false)
        local gui=world.WestGardenGardensSign.LandmarkSign:Clone()
        gui.Face=turn[1]==0 and Enum.NormalId.Back or Enum.NormalId.Front
        gui.LandmarkTitle.Text=turn[2]
        gui.Parent=sign
    end

    local bridge=world.WestGardenDescent
    bridge.Color,bridge.Material=pale,mat.Limestone
    for _,s in {-1,1} do
        world["WestGardenRail"..s].Color=jade
        world["WestGardenRailCap"..s].Color=gilt
        block(model,"Bridge stringer",bridge.CFrame*V(s*12.35,-1.28,0),vec(1.2,.56,145),ink,mat.Metal,false)
    end
    for i=0,2 do
        local pier=world["WestGardenPier"..i]
        pier.Color,pier.Material=jade,mat.Slate
        local h=pier.Size.Y
        block(model,"Bridge shoe",pier.CFrame*V(0,1-h/2,0),vec(18.4,2,4.4),ink,mat.Slate,false)
        block(model,"Pier band",pier.CFrame*V(0,h/2-2.3,0),vec(18.4,.6,4.4),gilt,mat.Metal,false)
    end

    -- Frame the two ramp mouths, keeping both gate sightlines open.
    for i,bed in {{-391,-65,20,0},{-292,-65,16,0},{-453,-81,21,.6},
        {-478,-89,18,0},{-463,12,24,1.2},{-274,-35,15,0}} do
        local x,z,h,yaw=table.unpack(bed)
        local frame=V(x,0,z)*CF(0,yaw,0)
        local island=group(parent,"Anthem grove")
        block(island,"Bed",frame*V(0,.68,0),vec(21,1.36,10),jade,mat.Slate,true)
        block(island,"Coping",frame*V(0,1.5,0),vec(21.3,.28,10.3),ivory,mat.Limestone,false)
        block(island,"Soil",frame*V(0,1.71,0),vec(20,.14,9),Color3.fromRGB(97,132,73),mat.Grass,false)
        local side=i%2==0 and -1 or 1
        plantTree(island,side==1 and "Overlook" or "Plaza","Court pine",frame*V(side*4,1.67,0)*CF(0,i*1.8,0),h)
        swordFan(island,frame*V(-side*6,1.58,0)*CF(0,i*.7,0),3.6)
        swordFan(island,frame*V(-side*1.7,1.58,0)*CF(0,i,0),2.95)
    end

    -- A small open bandstand under a striped, pitched awning at the coastal fork.
    local band=group(parent,"Harbor bandstand")
    local origin=V(-451,0,-19)*CF(0,.24,0)
    local function piece(name,x,y,z,w,h,d,color,material,solid)
        return block(band,name,origin*V(x,y,z),vec(w,h,d),color,material,solid)
    end
    block(band,"Forecourt",V(-454,.05,-34),vec(28,.1,22),pale,mat.Limestone,false)
    for _,x in {-467,-441} do
        block(band,"Stage border",V(x,.14,-35),vec(1,.08,20),jade,mat.Concrete,false)
    end
    piece("Dais",0,.47,0,26,.94,20,jade,mat.Slate,true)
    piece("Stage",0,1.02,0,26.5,.16,20.5,ivory,mat.Limestone,true)
    piece("Step",0,.26,-11.5,19,.52,3,ivory,mat.Limestone,true)
    for _,s in {-1,1} do
        for _,z in {-8,8} do
            piece("Socket",s*11,2.1,z,2.6,2,2.6,jade,mat.Slate,true)
            piece("Mast",s*11,9.05,z,1.3,11.9,1.3,ink,mat.Metal,true)
            piece("Ferrule",s*11,14.65,z,1.85,.7,1.85,gilt,mat.Metal,false)
        end
        piece("Rafter",s*11,15.55,0,2,1.1,23,ink,mat.Metal,true)
        piece("Bench",s*8.6,1.92,0,2,1.64,9.5,jade,mat.Slate,true)
        piece("Bench slats",s*8.6,2.94,0,2.6,.4,10,brass,mat.Wood,true)
        local slope=origin*V(s*7,17.45,0)*CF(0,0,-s*.34)
        for i=-2,2 do
            block(band,"Canvas",slope*V(0,0,i*4.8),vec(14.86,.54,4.8),i%2==0 and wine or ivory,mat.Fabric,true)
        end
        piece("Fascia",s*14,14.79,0,.55,.84,24.3,gilt,mat.Metal,false)
    end
    piece("Ridge",0,20,0,.86,.9,25,gilt,mat.Metal,false)
    piece("Organ case",0,4,8,20.7,5.8,2.6,ink,mat.Slate,true)
    piece("Key bed",0,4.2,6,15,.8,1.6,ivory,mat.Limestone,true)
    for _,key in {-6,-4,-1,1,3,6} do
        piece("Sharp",key,4.72,6.25,.54,.24,1,ink,mat.Slate,false)
    end
    for i=-5,5 do
        local h=10-math.abs(i)*1.28
        piece("Organ pipe",i*1.58,6.9+h/2,8,1.26,h,1.6,gilt,mat.Metal,true)
        piece("Pipe mouth",i*1.58,6+h,7.16,.86,.55,.1,ink,mat.Metal,false)
    end
end

-- A continuous south walk with two clear returns to the spawn avenue.
local function recordWalk(parent)
    local model=group(parent,"Nexus record walk")
    local paving=Color3.fromRGB(178,154,127)
    local edge=Color3.fromRGB(56,103,107)
    local function strip(x,z,width,depth,color)
        block(model,"Promenade inlay",V(x,32.04,z),vec(width,.08,depth),color,Enum.Material.Pavement,false)
    end
    local layout=require(game:GetService("ReplicatedStorage").Shared.CompactLayout)
    for _,road in layout.NexusWalks do
        strip(road.x,road.z,road.width,road.depth,paving)
    end
    -- Interrupt the border at each crossing.
    for _,ends in {{-469,-346.3},{-335.7,-296.3},{-285.7,-154}} do
        strip((ends[1]+ends[2])/2,-167.4,ends[2]-ends[1],.8,edge)
    end
    for _,ends in {{-469,-417},{-405,-347},{-335,-142}} do
        strip((ends[1]+ends[2])/2,-154.6,ends[2]-ends[1],.8,edge)
    end
    for _,side in {-1,1} do
        for _,x in {-341,-291} do
            strip(x+side*4.9,-207,.8,80,edge)
        end
        strip(-341+side*6.4,-127.5,.8,55,edge)
    end
    -- Break up the open limestone near the bends without masking the ramp mouths.
    for _,bed in {{-449,-186,16,1.3},{-381,-118,22,-.5},{-298,-120,18,2.5},
        {-177,-133,21,1.9},{-127,-160,15,-.8},{-162,-205,16,.1}} do
        local x,z,h,yaw=table.unpack(bed)
        local origin=V(x,32,z)*CF(0,yaw,0)
        local grove=group(parent,"Promenade grove")
        block(grove,"Grove bed",origin*V(0,.65,0),vec(19,1.3,12),edge,Enum.Material.Slate,true)
        block(grove,"Grove soil",origin*V(0,1.35,0),vec(18,.16,11),Color3.fromRGB(104,139,83),Enum.Material.Grass,false)
        plantTree(grove,"Overlook","Promenade pine",origin*V(3,1.32,0),h)
        local shrub=script.Parent.CivicShrubs:Clone()
        shrub:ScaleTo(.85)
        shrub:PivotTo(origin*V(-4.6,1.34,0))
        shrub.Parent=grove
    end
    listeningGarden(parent,"West promenade",-366,-144,21,.4)
    listeningGarden(parent,"Center promenade",-249,-184,16,-.9)
    listeningGarden(parent,"East promenade",-224,-144,24,2.1)
end

-- Dress only the two open pockets beside the original northern pavilion.
local function nexusCivicTerraces(parent)
    local model=group(parent,"Nexus · civic garden terraces")
    local limestone=Color3.fromRGB(202,187,158)
    local paving=Color3.fromRGB(181,174,156)
    local stone=Color3.fromRGB(71,102,102)
    local copper=Color3.fromRGB(161,121,80)
    local cedar=Color3.fromRGB(139,100,74)
    local soil=Color3.fromRGB(99,110,78)
    local leaf=Color3.fromRGB(84,121,90)
    local youngLeaf=Color3.fromRGB(107,141,101)
    local function stonework(origin,name,x,y,z,w,h,d,color,material,solid)
        return block(model,name,origin*V(x,y,z),vec(w,h,d),color,material,solid)
    end
    local west=V(-358,32,-451)
    stonework(west,"Garden walk",0,.28,0,38,.56,25,paving,Enum.Material.Pavement,true)
    stonework(west,"West riser",-4,.16,12.9,30,.32,1.2,limestone,Enum.Material.Limestone,true)
    stonework(west,"Recessed garden bed",0,1.2,-7.4,31,1.4,6.7,stone,Enum.Material.Slate,true)
    stonework(west,"Dressed garden edge",0,1.92,-4.3,31.4,.22,.46,limestone,Enum.Material.Limestone,false)
    stonework(west,"West garden soil",0,1.94,-7.4,30.7,.12,6.2,soil,Enum.Material.Grass,false)
    for _,x in {-14,13.2} do
        stonework(west,"Pergola stone shoe",x,1.15,4,2.8,1.2,2.8,limestone,Enum.Material.Limestone,true)
        stonework(west,"Pergola pier",x,8.6,4,1.7,14.4,1.7,stone,Enum.Material.Slate,true)
        stonework(west,"Pergola copper bracket",x,15.45,4,2.8,.84,3.2,copper,Enum.Material.Metal,false)
    end
    stonework(west,"Garden shade beam",-.4,16.4,4,32,1.4,2.2,cedar,Enum.Material.Wood,false)
    for _,x in {-12.4,-6.2,0,6.2,12.4} do
        block(model,"Tapered cedar shade blade",west*V(x,17.25,1.6)*CF(0,math.pi,0),
            vec(1.9,1.2,13.8),cedar,Enum.Material.Wood,false,true)
    end
    stonework(west,"Garden shade back tie",-.1,17.4,-4.5,28.8,.7,.8,copper,Enum.Material.Metal,false)
    for _,x in {-10,0,10} do
        block(model,"Folded hedge",west*V(x,3.25,-7.1)*CF(0,math.rad(12),0),
            vec(9.4,3.2,4.65),x==0 and youngLeaf or leaf,Enum.Material.Grass,false,true)
    end

    local east=V(-242,32,-462)
    stonework(east,"East overlook deck",0,.38,0,40,.76,26,paving,Enum.Material.Pavement,true)
    stonework(east,"East overlook tread",1,.19,13.45,35,.38,1.4,limestone,Enum.Material.Limestone,true)
    stonework(east,"East garden bed",3,1.65,-4.3,31,1.85,12.4,stone,Enum.Material.Slate,true)
    stonework(east,"East garden cap",3,2.55,1.7,31.4,.22,.52,limestone,Enum.Material.Limestone,false)
    stonework(east,"East garden soil",3,2.62,-4.3,30.65,.1,11.8,soil,Enum.Material.Grass,false)
    for index,tree in {{-7,-4.6,12.2,-.9},{2,-6.2,16.2,2.6},{12,-4.4,13.7,1.3}} do
        local x,z,height,yaw=table.unpack(tree)
        plantTree(model,"Overlook","East overlook pine "..index,east*V(x,2.67,z)*CF(0,yaw,0),height)
    end
    stonework(east,"Overlook stone seat",13,1.68,7.7,10,.68,2.2,limestone,Enum.Material.Limestone,true)
    stonework(east,"Overlook seat bed",13,1.05,7.7,8,.97,1.6,stone,Enum.Material.Slate,true)
end

local function datePalmCrown(parent,name,trunk,phase)
    local crown=group(parent,name.." feathered crown")
    local origin=trunk.CFrame*V(0,trunk.Size.Y/2,0)
    local span=trunk.Size.Y
    local diameter=math.min(trunk.Size.X,trunk.Size.Z)
    local rib=Color3.fromRGB(133,150,83)
    local lower=Color3.fromRGB(83,127,68)
    local upper=Color3.fromRGB(126,161,83)
    local tip=Color3.fromRGB(105,147,77)
    local function bark(name,y,length,width,color)
        local frame=origin*V(0,y,0)*CF(0,0,math.pi/2)
        local part=block(crown,name,frame,vec(length,width,width),color,Enum.Material.Wood,false)
        part.Shape=Enum.PartType.Cylinder
        part.CastShadow=false
    end
    -- The tinted inner core remains visible if the cosmetic bark is still streaming.
    trunk.Color=Color3.fromRGB(101,72,50)
    local core=Instance.new("SpecialMesh")
    core.Name="Palm bark core"
    core.MeshType=Enum.MeshType.Brick
    core.Scale=vec(.64,1,.64)
    core.Parent=trunk
    local skin=block(trunk,"Rounded palm bark",trunk.CFrame*CF(0,0,math.pi/2),
        vec(span,.955*diameter,.955*diameter),Color3.fromRGB(119,88,60),Enum.Material.Wood,false)
    skin.Shape=Enum.PartType.Cylinder
    for _,at in {.18,.39,.62,.81} do
        bark("Palm leaf scar",-span*(1-at),.024*span,diameter,Color3.fromRGB(99,73,51))
    end
    bark("Palm crown collar",.012*span,.084*span,1.27*diameter,Color3.fromRGB(108,98,56))

    local function leaf(name,from,to,width,roll,color)
        local direction=(to-from).Unit
        local transverse=CFrame.fromAxisAngle(direction,roll):VectorToWorldSpace(direction:Cross(Vector3.yAxis).Unit)
        local normal=direction:Cross(transverse)
        local frame=CFrame.fromMatrix((from+to)/2,normal,direction,transverse)
        local part=block(crown,name,frame,vec(.042*span,(to-from).Magnitude,width),color,Enum.Material.Grass,false,true)
        part.CastShadow=false
    end
    for frond,offset in {0,1.49,3.08,4.77,.86,3.48} do
        -- The shorter, upright inner fronds break the profile of the drooping outer ring.
        local young=frond>=5
        local frame=origin*CF(0,phase+offset,0)
        local reach=(young and .69 or 1)+(frond%3-1)*.07
        local lift=young and .17 or (frond%3-1)*.025
        local function node(across,y,out)
            return frame:PointToWorldSpace(vec(across,y,out*reach)*span)
        end
        local first=node(0,-.022,0)
        local arch=node(-.027,.176+lift,.23)
        local bend=node(.013,.129+lift,.45)
        for index,segment in {{first,arch,young and .109 or .078},{arch,bend,young and .148 or .124}} do
            local a,b,width=table.unpack(segment)
            local banking=(frond%2==0 and 1 or -1)*.25
            local chord=CFrame.lookAt((a+b)/2,b)*CF(0,0,banking)
            local part=block(crown,"Frond rib",chord,vec(width*span,.042*span,(b-a).Magnitude+.021*span),
                index==1 and rib or young and upper or tip,Enum.Material.Grass,false)
            part.CastShadow=false
        end
        leaf("Frond tip",bend,node(.049,-.096+lift,.68),(young and .129 or .122)*span,.40,young and upper or lower)
        for _,side in {-1,1} do
            leaf("Frond leaflet",arch,node(side*.143,-.007+lift,.41),.125*span,side*.70,young and upper or lower)
            if not young then
                leaf("Frond leaflet",arch:Lerp(bend,.62),node(side*.114,-.07+lift,.56),.099*span,side*.71,tip)
            end
        end
    end
end

local function renewPalmCrowns(parent)
    local world=parent.Parent
    for index,name in {"Palm3","Palm4","Palm5","Palm6","Palm7","Palm8","Palm9","GardenTree3"} do
        local trunk=world:FindFirstChild(name.."Trunk")
        if not (trunk and trunk:IsA("BasePart")) then continue end
        local blades={}
        for blade=0,4 do
            local old=world:FindFirstChild(name.."Palm"..blade)
            if old and old:IsA("BasePart") and not old.CanCollide and not old.CanQuery then
                table.insert(blades,old)
            end
        end
        if #blades~=5 then continue end
        datePalmCrown(parent,name,trunk,index*.39)
        for _,old in blades do old:Destroy() end
    end
end

local function renewCoastalPalms(parent)
    local template=script.Parent:FindFirstChild("CoastalPalmCrown")
    local finishing=parent.Parent:FindFirstChild("Map10Finishing")
    local landmarks=finishing and finishing:FindFirstChild("Landmark")
    if not (landmarks and template and template:IsA("Model") and template:FindFirstChildWhichIsA("BasePart",true)) then
        return
    end

    for index=0,5 do
        local name="LandmarkCoastPalm"..index
        local trunk=landmarks:FindFirstChild(name.."Trunk")
        if not (trunk and trunk:IsA("BasePart")) then continue end
        local blades={}
        for blade=0,5 do
            local old=landmarks:FindFirstChild(name.."Canopy"..blade)
            if old and old:IsA("BasePart") and not old.CanCollide and not old.CanQuery then
                table.insert(blades,old)
            end
        end
        if #blades~=6 then continue end

        local crown=template:Clone()
        crown.Name=name.." feathered crown"
        crown.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
        for _,part in crown:GetDescendants() do
            if part:IsA("BasePart") then
                part.Anchored=true
                part.CanCollide,part.CanQuery,part.CanTouch=false,false,false
            end
        end
        -- The template spans 12 studs and its pivot meets the collar at the trunk top.
        local variation=1+(index%3-1)*.07
        local top=trunk.CFrame*V(0,trunk.Size.Y/2,0)
        crown:ScaleTo(trunk.Size.Y*variation/12)
        crown:PivotTo(top*CF(0,index*1.07,0))
        crown.Parent=parent
        for _,old in blades do old:Destroy() end
    end
end

local function signalPier(parent)
    local mat=Enum.Material
    local wood=mat.WoodPlanks
    local teak=Color3.fromRGB(156,111,73)
    local teal=Color3.fromRGB(27,105,113)
    local chalk=Color3.fromRGB(255,235,187)
    local red=Color3.fromRGB(210,70,40)
    local gold=Color3.fromRGB(233,161,62)
    -- The local +Z end is flush with the deck. Start below swimming depth.
    local function slip(name,origin)
        local model=group(parent,name)
        block(model,"Slipway",origin*V(0,-5,-12),vec(14,10,24),teak,wood,true,true)
        for _,side in {-1,1} do
            block(model,"Edge",origin*V(6.45*side,-4.94,-12)*CF(-math.atan(10/24),0,0),
                vec(.75,.12,26),chalk,mat.Wood,false)
            local post=origin*V(side*7.8,0,.9)
            block(model,"Beacon",post*V(0,1.8,0),vec(1.3,3.6,1.3),teal,mat.Wood,true)
            block(model,"Band",post*V(0,2.45,0),vec(1.36,.56,1.36),chalk,mat.Wood,false)
            block(model,"Lens",post*V(0,4,0),vec(1.1,.8,1.1),gold,mat.Neon,false)
            block(model,"Hood",post*V(0,4.52,0),vec(1.55,.24,1.55),red,mat.Metal,false)
        end
    end
    slip("Beach slip",V(158,.1,594))
    slip("Outer slip",V(74,.1,626)*CF(0,math.pi,0))
    slip("Bell slip",V(204,.1,610)*CF(0,-math.pi/2,0))

    local m=group(parent,"Pier bell")
    -- Frame the existing five-stud piling instead of doubling its collision.
    block(m,"Join",V(196.25,-1.9,610),vec(2.5,4,24),teak,wood,true)
    block(m,"Sill",V(203.25,-1.9,610),vec(1.5,4,24),teak,wood,true)
    local cap=parent.Parent.Map10Finishing.Coast.CoastPileCap12
    cap.Position=vec(200,.1-cap.Size.Y/2,610)
    for _,side in {-1,1} do
        block(m,"Shoulder",V(200,-1.9,610+7.25*side),vec(5,4,9.5),teak,wood,true)
        local foot=V(199,.1,610+side*10)
        block(m,"Timber",foot*V(0,8,0),vec(2,16,2),teal,wood,true)
        block(m,"Boot",foot*V(0,1.3,0),vec(2.5,2.6,2.5),ink,mat.Metal,false)
        for _,y in {2.8,12.6,15.5} do
            block(m,"Collar",foot*V(0,y,0),vec(2.32,.4,2.32),gold,mat.Metal,false)
        end
        block(m,"Knee",foot*V(0,13.6,-side*2.4)*CF(-side*math.pi/4,0,0),vec(1,6,1),teal,mat.Wood,false)
        local roof=V(199,18.8,610+side*7)*CF(side*.24,0,0)
        block(m,"Canopy",roof,vec(8,.7,14.45),teal,mat.Metal,true)
        block(m,"Cornice",roof*V(0,-.54,0),vec(7.9,.38,14.38),chalk,mat.Wood,false)
        for i=1,3 do
            local z=610+side*(3+i*1.86)
            triangle(m,"Bunting",({red,chalk,gold})[i],vec(198,16,z-.87),vec(198,16,z+.87),vec(198,13.8,z),true)
        end
    end
    block(m,"Lintel",V(199,16.55,610),vec(2.5,.9,26),ink,mat.Wood,true)
    block(m,"Ridge",V(199,20.68,610),vec(8.35,.7,.85),gold,mat.Metal,false)
    local function disc(name,y,r,h,color)
        local p=block(m,name,V(199,y,610)*CF(0,0,math.pi/2),vec(h,r,r),color,mat.Metal,false)
        p.Shape=Enum.PartType.Cylinder
    end
    disc("Crown",15.7,1.2,.8,ink)
    disc("Bell",14.1,3.2,2.4,gold)
    disc("Lip",12.76,4.1,.38,brass)
    disc("Clapper",12.14,.9,.9,ink)

    -- Keep the original prompt at head height, mark its destination on the deck.
    local stop=parent.Parent.QuestObjects.PierDelivery
    stop.Transparency,stop.CastShadow=1,false
    local function inlay(x,z,w,d,y,color)
        block(m,"Coffee",V(stop.Position.X+x,y,stop.Position.Z+z),vec(w,.05,d),color,mat.Wood,false)
    end
    inlay(0,0,7,7,.19,gold)
    inlay(0,0,6.5,6.5,.24,teal)
    inlay(-.35,-.42,2.1,3.2,.29,chalk)
    inlay(-1.86,0,.32,4.7,.29,chalk)
    inlay(-.25,1.8,1.4,1.25,.29,chalk)
    inlay(-.25,1.62,.72,.78,.34,teal)
    for z=-1.4,.6,1 do inlay(1.68,z,1,.26,.29,chalk) end
end

local function lifeguardStand(parent)
    local model=group(parent,"Pier watch")
    local origin=V(-111,0,491)
    local cedar=Color3.fromRGB(162,107,68)
    local chalk=Color3.fromRGB(246,227,189)
    local vermilion=Color3.fromRGB(203,69,45)
    local lagoon=Color3.fromRGB(31,119,130)
    local function beam(name,a,b,w,h,color,solid)
        block(model,name,origin*CFrame.lookAt((a+b)/2,b),vec(w,h,(b-a).Magnitude),color,Enum.Material.Wood,solid)
    end
    local function board(name,x,y,z,w,h,d,color,solid)
        block(model,name,origin*V(x,y,z),vec(w,h,d),color,Enum.Material.WoodPlanks,solid)
    end
    board("Observation deck",0,7.5,0,18,1,16,cedar,true)
    block(model,"Watch ramp",origin*V(22,4,0)*CF(0,-math.pi/2,0),vec(10,8,26),cedar,Enum.Material.WoodPlanks,true,true)
    for _,side in {-1,1} do
        local z=side*7.4
        for _,x in {-8.4,8.4} do
            board("Pier leg",x,3.5,z,1.16,7,1.16,ink,true)
            board("Leg foot",x,.5,z,1.52,1,1.52,cedar,true)
            local top=19+z*.14
            board("Awning post",x,(top+8)/2,z,.74,top-8,.74,chalk,true)
        end
        beam("Knee",vec(-8.4,2.5,z),vec(-3.9,7,z),.58,.58,cedar,true)
        beam("Knee",vec(8.4,2.5,z),vec(3.9,7,z),.58,.58,cedar,true)
        board("Screen",0,9.15,z,16,2.3,.56,lagoon,true)
        board("Handrail",0,10.5,z,16,.4,.78,chalk,true)
        board("Landing return",8.4,9.35,side*6,.6,2.7,2,lagoon,true)
        for _,x in {9.5,21,34.5} do
            board("Ramp post",x,1.4+(35-x)*8/26,side*4.75,.42,2.8,.42,ink,true)
        end
        beam("Ramp rail",vec(9,10.84,side*4.75),vec(35,2.84,side*4.75),.48,.4,chalk,true)
        beam("Ramp trim",vec(9,8.12,side*4.75),vec(35,.12,side*4.75),.5,.23,chalk,false)
    end
    board("Back", -8.4,9.35,0,.6,2.7,14,lagoon,true)
    board("Bench",-6.9,8.94,0,2,1.88,9,cedar,true)
    board("Seat",-6.9,10,0,2.36,.24,9.5,chalk,true)
    for stripe=-4,4 do
        local color=stripe%2==0 and vermilion or chalk
        block(model,"Canvas roof",origin*V(stripe*2.4,19.17,0)*CF(-math.atan(.14),0,0),
            vec(2.4,.38,20.2),color,Enum.Material.Fabric,false)
        board("Valance",stripe*2.4,17.18,-10,2.4,.88,.22,color,false)
    end
    board("Signal pole",-8.4,22.15,7.4,.44,6.3,.44,ink,false)
    triangle(model,"Warning pennant",vermilion,origin*vec(-8.4,25,7.4),origin*vec(-8.4,21.9,7.4),origin*vec(-15,24,6.5),true)
    for i=0,11 do
        local frame=origin*V(0,10,-8)*CF(0,0,i*math.pi/6)*V(0,1.42,0)
        block(model,"Life ring",frame,vec(.76,.65,.52),i%3==0 and chalk or vermilion,Enum.Material.SmoothPlastic,false)
    end
    for i,p in {vec(-123,0,500),vec(-125,0,496),vec(-109,0,479)} do
        swordFan(model,V(p)*CF(0,i,0)*V(0,-.16,0),i==1 and 4.5 or 3.2)
    end
end

-- A hauled-out island racer marks the east swim return. Keep the strand at x=200 open.
local function outrigger(parent)
    local boat=group(parent,"Stormbreak outrigger")
    local origin=V(174,0,484)*CF(0,math.rad(8),0)
    local wood=Enum.Material.Wood
    local cedar=Color3.fromRGB(142,83,51)
    local jade=Color3.fromRGB(23,107,115)
    local ivory=Color3.fromRGB(255,229,178)
    local coral=Color3.fromRGB(223,70,43)
    local gold=Color3.fromRGB(244,159,60)
    local function spar(name,p,q,width,color,solid)
        block(boat,name,origin*CFrame.lookAt((p+q)/2,q),vec(width,width,(q-p).Magnitude),color,wood,solid)
    end
    local function hull(name,z,y,h,half,beam,ends,color)
        block(boat,name,origin*V(0,y,z),vec(half*2,h,beam*2),color,wood,true)
        for _,side in {-1,1} do
            for _,endSign in {-1,1} do
                local pos=vec((half+ends/2)*endSign,y,z+side*beam/2)
                local up,back=vec(0,0,side),vec(-endSign,0,0)
                block(boat,name,origin*CFrame.fromMatrix(pos,up:Cross(back),up,back),
                    vec(h,beam,ends),color,wood,true,true)
            end
        end
    end
    hull("Keel",0,.42,1.14,9,2.45,7,cedar)
    hull("Planking",0,1.84,1.7,10,3.35,8,jade)
    hull("Sheer stripe",0,2.94,.5,10,3.5,8,ivory)
    hull("Gunwale",0,3.44,.5,10,3.64,8,ink)
    block(boat,"Teak deck",origin*V(0,3.76,0),vec(19,.14,6.34),cedar,Enum.Material.WoodPlanks,false)
    hull("Ama",-9,.62,1.44,7,1.02,5,jade)
    hull("Float cap",-9,1.49,.3,7,1.08,5,ivory)
    for _,side in {-1,1} do
        local x=side*6
        spar("Crossbeam",vec(x,4.12,3.8),vec(x,4.12,-4),.58,cedar,true)
        spar("Brace",vec(x,4.12,-4),vec(x,1.8,-9),.58,cedar,true)
        spar("Lashing",vec(x,4.12,-2.7),vec(x,4.12,-1.7),.75,ivory,false)
        spar("Stem",vec(side*15.6,3.43,0),vec(side*18,6,0),.84,cedar,true)
    end

    -- The two sails billow away from their stays in three coloured gores.
    local heel,head=vec(2,3.83,0),vec(2,32,0)
    spar("Mast",heel,head,.78,cedar,true)
    for _,y in {7,25,29} do
        spar("Mast band",vec(2,y-.23,0),vec(2,y+.23,0),1.06,gold,false)
    end
    for _,z in {-3.45,3.45} do
        spar("Shroud",vec(2,25,z*.12),vec(2,3.7,z),.14,ivory,false)
    end
    local function sail(top,tack,clew,belly,color)
        local fold=(top+tack+clew)/3+belly
        local function cloth(a,b,c,tint)
            triangle(boat,"Canvas",tint,origin*a,origin*b,origin*c,true)
        end
        cloth(top,tack,fold,color)
        cloth(tack,clew,fold,ivory)
        cloth(clew,top,fold,color)
        spar("Foot",tack,clew,.4,cedar,false)
        spar("Stay",top,clew,.18,ivory,false)
    end
    sail(vec(1.61,29,0),vec(1.61,7,0),vec(-16,9,-1),vec(0,0,-2.8),coral)
    sail(vec(2.39,25,0),vec(2.39,7,0),vec(15,6.4,1),vec(0,0,1.6),jade)
    triangle(boat,"Pennant",gold,origin*head,origin*vec(2,29.6,0),origin*vec(-5,31,-1),true)
    for i,p in {vec(150,0,478),vec(154,0,482),vec(188,0,493),vec(193,0,492)} do
        swordFan(boat,V(p)*CF(0,i*.61,0)*V(0,-.16,0),i%2==0 and 3.1 or 4.4)
    end
end

-- The shore walk has a flat crossing at the foot of WestGardenDescent.
local function westShore(parent)
    local model=group(parent,"West shore")
    local mat=Enum.Material
    local cedar=Color3.fromRGB(158,105,71)
    local jade=Color3.fromRGB(34,101,103)
    local cream=Color3.fromRGB(245,221,172)
    local copper=Color3.fromRGB(220,143,71)
    local coral=Color3.fromRGB(205,77,57)
    local function piece(name,x,y,z,w,h,d,color,material,solid)
        return block(model,name,V(x,y,z),vec(w,h,d),color,material,solid)
    end
    piece("Strand walk",-528,.05,-10,12,.1,144,cedar,mat.WoodPlanks,false)
    for _,x in {-533.6,-522.4} do
        piece("Walk trim",x,.14,-10,.8,.08,144,cream,mat.Wood,false)
    end
    piece("Crossing",-522,.05,69,28,.1,14,cedar,mat.WoodPlanks,false)
    -- The shallow rise to the listening deck clears the native sand under it.
    block(model,"Gangway",V(-546,.7,69)*CF(0,-math.pi/2,0),vec(14,1.4,20),cedar,mat.WoodPlanks,true,true)
    piece("Quay",-569,-2.8,69,26,7.6,26,jade,mat.Wood,true)
    piece("Sounding board",-569,1.2,69,26,.4,26,cedar,mat.WoodPlanks,true)
    for _,z in {56.8,81.2} do
        piece("Sill",-569,1.65,z,22.7,.5,1.2,jade,mat.Wood,true)
        piece("Side rail",-569,3.74,z,22.7,.52,.8,ink,mat.Wood,true)
        piece("Return",-557,2.7,z<69 and 59.725 or 78.275,1,2.6,4.55,jade,mat.Wood,true)
        for _,x in {-581,-557} do
            piece("Fender",x,2.8,z,1.3,2.8,1.3,ink,mat.Wood,true)
            piece("Cleat",x,4.32,z,1.42,.24,1.42,copper,mat.Metal,false)
        end
    end
    for _,z in {58.4,79.6} do
        piece("Seat",-571,2.33,z,10,1.86,1.6,jade,mat.Wood,true)
        piece("Bench",-571,3.42,z,11,.32,2.1,cream,mat.WoodPlanks,true)
    end
    piece("Sea rail",-581,2.52,69,1,2.24,22.8,ink,mat.Wood,true)
    piece("Sea cap",-581,3.77,69,1.2,.26,22.8,copper,mat.Metal,false)
    local a,b,c=vec(-559,17,58),vec(-579,30,58),vec(-558,14,80)
    for _,p in {a,b,c} do
        piece("Mast",p.X,(p.Y+1.4)/2,p.Z,1,p.Y-1.4,1,jade,mat.Metal,true)
        piece("Finial",p.X,p.Y+.48,p.Z,1.26,.96,1.26,copper,mat.Metal,false)
    end
    local function cord(p,q)
        block(model,"Selvage",CFrame.lookAt((p+q)/2,q),vec(.32,.32,(q-p).Magnitude),cream,mat.Fabric,false)
    end
    local fold=(a+b+c)/3-vec(0,2.8,0)
    triangle(model,"Windward",coral,b,c,fold,true)
    triangle(model,"Leeward",cream,c,a,fold,true)
    triangle(model,"Luff",jade,a,b,fold,true)
    cord(a,b);cord(b,c);cord(c,a)
    local function chime(p,h)
        piece("Wind pipe",p.X,p.Y-h/2,p.Z,.85,h,.85,copper,mat.Metal,false)
        piece("Chime foot",p.X,p.Y-h+.5,p.Z,1,.46,1,ink,mat.Metal,false)
    end

    for i=1,8 do
        chime(a:Lerp(b,i/9),3+i*.96)
        chime(c:Lerp(a,i/9),1.5+i*.49)
    end

    local crown=parent:FindFirstChild("LandmarkCoastPalm0 feathered crown")
    if not crown then return end
    for i,tree in {{-542,-78,25,-.18},{-540,-66,17,.26},{-543,-13,21,.08},
        {-541,34,24,-.28},{-543,45,15,.12},{-542,103,21,-.19},{-526,126,26,.16}} do
        local x,z,h,lean=table.unpack(tree)
        local grove=group(parent,"Strand palm")
        local base=V(x,-.35,z)*CF(lean,i*1.1,.13)
        local trunk=block(grove,"Trunk",base*V(0,h/2,0)*CF(0,0,math.pi/2),
            vec(h,1.6,1.6),cedar,mat.Wood,true)
        trunk.Shape=Enum.PartType.Cylinder
        for _,at in {.13,.54,.9} do
            local ring=block(grove,"Bark ring",base*V(0,h*at,0)*CF(0,0,math.pi/2),
                vec(.5,1.68,1.68),brass,mat.Wood,false)
            ring.Shape=Enum.PartType.Cylinder
        end
        local leaves=crown:Clone()
        leaves.Name="Fronds"
        leaves:ScaleTo(h/13)
        leaves:PivotTo(base*V(0,h,0))
        leaves.Parent=grove
        for _,side in {-1,1} do
            swordFan(grove,V(x+side*1.6,-.18,z+side*2.3)*CF(0,i+side,0),side==1 and 3.8 or 2.6)
        end
    end
end

return function(parent)
    nexusPlazaTrees(parent)
    recordWalk(parent)
    tideGallery(parent)
    listeningGarden(parent,"West",-350,-317,20.8,-.62)
    listeningGarden(parent,"East",-248,-313,18.5,2.25)
    nexusCivicTerraces(parent)
    renewPalmCrowns(parent)
    renewCoastalPalms(parent)
    stormbreakApproach(parent)
    westShore(parent)
    outrigger(parent)
    lifeguardStand(parent)
    signalPier(parent)
    anthemColosseum(parent)
    anthemWalk(parent)
    titanResonator(parent)
    amphitheatreRetainingFace(parent)
    for _,angle in ipairs({72,102,133,230,258,286}) do gallery(parent,angle) end
    workshop(parent,-518,-327,12,-85)
    workshop(parent,-519,-298,17,-91,true)
    workshop(parent,-516,-270,10,-96)
    workshop(parent,-447,-225,11,170)
    chronosRetainingTerrace(parent)
    chronosShopWalk(parent)
end
