-- Finishing kit for the paired Overworld. Read positions after the neighborhood
-- transforms. None of the floor patterns, cliff skins or canopy trim can block a shot.
local V, CF, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local pi = math.pi
local brass, dark, ivory = rgb(197,144,72), rgb(34,61,67), rgb(239,217,170)
local cedar, walnut = rgb(149,83,55), rgb(81,50,44)
local function group(stage,name)
    local model=Instance.new("Model")
    model.Name=name
    model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    model.Parent=stage
    return model
end

local function part(parent,name,cf,size,color,material,solid,kind)
    local p=Instance.new(kind or "Part")
    p.Name,p.Anchored,p.Size,p.CFrame=name,true,size,cf
    p.Color,p.Material=color,material
    p.CanCollide,p.CanQuery,p.CanTouch=solid==true,solid==true,false
    p.CastShadow=size.Y>.5 or name=="Canopy slat"
    p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end

-- Keep everything above ankle height on the outer side of the stall
-- line. The quest counter, its dialog and the safe crosswalk stay open.
local function arbor(parent,base,flower)
    local g=group(parent,"Terrace loggia")
    local function make(name,x,y,z,w,h,d,color,mat,rot,solid)
        return part(g,name,base*CF(x,y,z)*(rot or CFrame.identity),V(w,h,d),color,mat,solid)
    end
    make("Paved foundation",0,.03,0,20,.06,12,rgb(157,130,102),M.Cobblestone)
    make("Seat plinth",0,.89,.7,11,1.66,2.6,walnut,M.WoodPlanks,nil,true)
    make("Polished seat",0,1.83,.7,11.4,.22,2.9,cedar,M.Wood,nil,true)
    make("Seat edge",0,1.61,-.61,11,.09,.12,brass,M.Metal)
    for _,s in {-1,1} do
        local x=s*6
        make("Pier",x,4.82,1.6,.74,9.52,.74,dark,M.Wood,nil,true)
        make("Pier foot",x,.74,1.6,1.3,1.38,1.3,walnut,M.Wood)
        make("Ferrule",x,1.56,1.6,1,.25,1,brass,M.Metal)
        make("Knee brace",x-s*1.32,8.01,1.6,.47,3.7,.44,cedar,M.Wood,A(0,0,s*.76))
        make("Stone planter",s*7.95,1.17,.22,3.06,2.22,5.3,dark,M.Limestone,nil,true)
        make("Terracotta lip",s*7.95,2.29,.22,3.32,.26,5.56,cedar,M.Brick)
        for i=-1,1 do
            local bush=make("Bay leaf",s*7.95,2.88,.22+i*1.42,2.9,1.92+.55*(1-math.abs(i)),2.5,
                i==0 and rgb(57,118,80) or rgb(86,147,89),M.Grass,A(0,i*.34,0))
            bush.Shape=Enum.PartType.Ball
            make("Blossom",s*7.95+.53*i,3.78+.23*(1-math.abs(i)),.22+i*1.44,.86,.46,.91,flower,M.SmoothPlastic,A(.15,.8*i,.18))
        end
        make("Cross rail",0,9.64,s*2.85,16,.48,.48,dark,M.Wood)
        make("Side rail",x,9.26,0,.59,.42,8.2,walnut,M.Wood)
        make("Brass cap",s*7.94,9.64,-2.85,.28,.62,.62,brass,M.Metal)
    end
    for i=-5,5 do
        make("Canopy slat",1.43*i,9.99,0,1.05,.32,8.9,cedar,M.Wood,A(0,0,.12))
    end
    -- A woven shade below the slats, clear of standing and jumping players.
    make("Woven shade",0,9.42,-.25,11.3,.15,5.61,rgb(234,192,132),M.Fabric)
end

local function market(stage,world)
    local mid=world.StallCounter1
    local floor=mid.Position.Y-mid.Size.Y/2
    local main=CF(mid.Position.X,floor,mid.Position.Z)
    local court=group(stage,"Market court")
    -- Recessed octagonal medallions are made of two intersecting courses
    -- at different elevations. They stop short of the coral boundary.
    for i=0,3 do
        local stall=world["StallCounter"..i]
        local base=CF(stall.Position.X,floor,stall.Position.Z)
        local inlay=world["StallCanopy"..i].Color
        for j=0,1 do
            local rot=base*A(0,j*pi/4,0)
            part(court,"Ashlar border",rot*CF(0,.016+j*.012,0),V(20,.05,20),rgb(154,122,93),M.Cobblestone)
            part(court,"Worn flagstone",rot*CF(0,.047+j*.013,0),V(17.8,.06,17.8),rgb(207,181,144),M.Limestone)
        end
        for _,s in {-1,1} do
            part(court,"Stall key",base*CF(0,.106,s*6.8),V(8,.046,.5),inlay,M.Slate)
            for _,x in {-5,5} do
                part(court,"Brass stud",base*CF(x,.11,s*6.8)*A(0,pi/4,0),V(1,.05,1),brass,M.Metal)
            end
        end
        if i<3 then
            -- Bring each apron to the walk without covering the coral inlay.
            part(court,"Ordering lane",base*CF(0,.022,-17.5),V(8,.066,15),rgb(179,143,110),M.Pavement)
            for _,x in {-4,4} do
                part(court,"Ordering band",base*CF(x,.046,-17.5),V(.37,.055,15),ivory,M.Limestone)
            end
        end
    end
    for _,side in {-1,1} do
        local axis=main*CF(side*30,0,0)
        part(court,"Market arcade",axis*CF(0,.022,-4),V(42,.06,9.4),rgb(178,149,119),M.Pavement)
        part(court,"Arcade edge",axis*CF(0,.065,-8.6),V(42,.06,.46),ivory,M.Limestone)
        part(court,"Arcade edge",axis*CF(0,.065,.58),V(42,.06,.46),ivory,M.Limestone)
        part(court,"Porch walk",axis*CF(0,.015,7),V(9,.05,13),rgb(203,175,141),M.Limestone)
        arbor(stage,axis*CF(0,0,17)*A(0,-side*.18,0),side<0 and rgb(253,175,64) or rgb(239,127,116))
    end
end

-- Position the same wayfinding symbols against the live positive normal of
-- each edge. The server's unmodified InArena check decides which side is safe.
local function thresholds(stage,world,layout,config)
    local g=group(stage,"Meridian thresholds")
    local opt=RaycastParams.new()
    opt.FilterType=Enum.RaycastFilterType.Include
    opt.RespectCanCollide=true
    opt.FilterDescendantsInstances={world}
    local function badge(point,inward,combat)
        local right=Vector3.yAxis:Cross(inward)
        -- Include edge midpoints. A narrow plinth can intersect the middle
        -- of an edge while missing both corners and the center of the tile.
        local highest,lowest=-math.huge,math.huge
        for _,pair in {{0,0},{-1,-1},{-1,1},{1,-1},{1,1},{-1,0},{1,0},{0,-1},{0,1}} do
            local sample=point+right*pair[1]*2.08+inward*pair[2]*1.66
            if config.InArena(sample)~=combat then return end
            local hit=workspace:Raycast(sample,V(0,-4,0),opt)
            if not hit or hit.Normal.Y<.99 or math.abs(hit.Position.Y-16)>.38 then return end
            highest=math.max(highest,hit.Position.Y)
            lowest=math.min(lowest,hit.Position.Y)
        end
        if highest-lowest>.11 then return end
        -- The safe pavement is decorative and not raycastable. Seat the
        -- emblem on its visible top, not the underlying collision plane.
        if not combat then
            for _,slab in {world.GardenNorth,world.GardenSpine,layout.MeridianThreshold,layout.MeridianApproach} do
                local spec=type(slab)=="table"
                local a=spec and slab.position or slab.Position
                local h=(spec and slab.size or slab.Size)*.5
                if math.abs(a.X-point.X)<h.X and math.abs(a.Z-point.Z)<h.Z then
                    highest=math.max(highest,a.Y+h.Y)
                end
            end
        elseif (point-V(layout.MasterArenaCenter.X,point.Y,layout.MasterArenaCenter.Z)).Magnitude<layout.MasterArenaRadius then
            highest=math.max(highest,layout.MasterArenaCenter.Y+.47)
        else
            highest=math.max(highest,layout.GardenPvpMinY+.085)
        end
        local base=CFrame.fromMatrix(V(point.X,highest+.04,point.Z),right,inward)
        local mark=part(g,combat and "Crossing" or "Refuge",base,V(4.16,3.32,.052),dark,M.Slate)
        local ui=Instance.new("SurfaceGui")
        ui.Name="Enamel"
        ui.Face=Enum.NormalId.Front
        ui.CanvasSize=Vector2.new(150,120)
        ui.LightInfluence=.25
        ui.MaxDistance=105
        ui.Active=false
        ui.Parent=mark
        local ink=combat and rgb(249,128,88) or rgb(122,230,204)
        local function stroke(x,y,w,h,r)
            local f=Instance.new("Frame")
            f.AnchorPoint=Vector2.new(.5,.5)
            f.Position=UDim2.fromOffset(x,y)
            f.Size=UDim2.fromOffset(w,h)
            f.Rotation=r
            f.BorderSizePixel=0
            f.BackgroundColor3=ink
            f.Parent=ui
        end
        if combat then
            for _,y in {42,80} do
                stroke(53,y,60,16,-30)
                stroke(97,y,60,16,30)
            end
        else
            stroke(75,20,74,11,0)
            for _,s in {-1,1} do
                stroke(75+32*s,45,11,53,0)
                stroke(75+16*s,83,52,11,-38*s)
            end
        end
    end
    local function crossing(edge,alpha)
        local n=V(edge.inX,0,edge.inZ)
        local p=V(edge.x1,19,edge.z1):Lerp(V(edge.x2,19,edge.z2),alpha)
        local coach=math.abs(p.X-layout.MasterArenaCenter.X)<.1 and p.Z<0
        badge(p+n*(coach and 6 or 3.1),n,true)
        badge(p-n*2.7,-n,false)
    end
    for _,edge in layout.GardenPvpEdges do
        local length=math.abs(edge.x2-edge.x1)+math.abs(edge.z2-edge.z1)
        if length<7 then continue end
        -- Center the icon at each narrow connector. Long edges shared with
        -- paths also get a pair near the ends, including the promenade.
        crossing(edge,.5)
        if length>62 then
            crossing(edge,.16)
            crossing(edge,.84)
        end
    end
end

-- Split the broad rock planes above head height. Every new organ pipe is
-- rooted inside its own ridge. Keep all stride/beam clearance at ground level.
local function caldera(stage,world)
    local ash=rgb(73,65,73)
    local slate=rgb(60,56,66)
    local umber=rgb(97,74,74)
    local iron=rgb(121,83,71)
    local colors={ash,slate,umber,rgb(79,76,83)}
    local landmark=world.Map10Finishing.East
    for _,id in {0,1,2,3,6,7,8,9} do
        local rock=world["VolcanicRidge"..id]
        local g=group(stage,"Organ pipes "..id)
        local h=rock.Size.Y*.5
        local toward=rock.CFrame:PointToObjectSpace(V(162,rock.Position.Y,-70))
        local face=math.abs(toward.X)>math.abs(toward.Z) and math.sign(toward.X)*pi/2 or (toward.Z>0 and 0 or pi)
        for side=0,1 do
            local wall=rock.CFrame*A(0,face+pi*side,0)
            local dip=(id%2==0 and 1 or -1)*.09
            for i=-1,1 do
                local k=(i+id+side*2)%4
                local len=h*(.96+k*.09)
                local top=h-3-k*2.2
                local p=wall*CF(i*11,top-len*.5,19.75)*A(0,.06*(i+1),dip)
                local w=9.8-.52*k
                local color=colors[k+1]
                -- Narrow staggered strata on both flanks interrupt the box
                -- outline, with a lighter weathered facet on the upper lip.
                part(g,"Column",p,V(w,len,3.7+k*.6),color,M.Basalt)
                part(g,"Split crown",p*CF(0,len*.5+1.49,0)*A(0,pi,0),V(w,3,3.7+k*.6),i==0 and iron or ash,M.Slate,false,"WedgePart")
            end
        end
    end
    -- Vertical plates at the garden retaining wall. The bottom edge is
    -- flush with the wall so it cannot mask the PvP threshold at x=20.
    for _,span in {{-120,25},{55,126}} do
        local g=group(stage,"Caldera escarpment")
        local n=math.ceil((span[2]-span[1])/11)
        local step=(span[2]-span[1])/n
        for i=1,n do
            local z=span[1]+(i-.5)*step
            local height=8+4*math.noise(i*.67,1.17,.22)
            local anchor=CF(20,29,z)*A(0,pi/2,0)
            part(g,"Column end",anchor*A(.18,0,.07*math.sin(i*3)),V(step-.29,height,2.2),colors[i%4+1],M.Basalt)
            if i%3==0 then
                part(g,"Oxide layer",anchor*CF(0,-.5,-1.16)*A(.18,0,.07),V(step-.4,.54,.36),iron,M.Slate)
            end
        end
    end

    local crust=group(stage,"Basalt flow")
    for _,heart in landmark:GetChildren() do
        local id=tonumber(heart.Name:match("^EastLava(%d+)Heart"))
        if not id or not heart:IsA("BasePart") then continue end
        local melt=landmark:FindFirstChild((heart.Name:gsub("Heart","Melt",1)))
        if not melt then continue end
        -- Leave collision, warning paint and the playable surface untouched.
        local width=melt.Size.X
        heart.Size=V(width*.19,heart.Size.Y,heart.Size.Z)
        heart.Color=rgb(213,87,26)
        melt.Color=rgb(139,59,43)
        melt.Material=M.CrackedLava
        local n=math.max(1,math.floor(heart.Size.Z/11))
        local step=heart.Size.Z/n
        for i=1,n do
            local side=(i+id)%2==0 and 1 or -1
            local z=-heart.Size.Z*.5+(i-.5)*step
            local plate=heart.CFrame*CF(side*width*.38,.079+.013*(i%3),z)*A(0,side*(.22+(i%3)*.07),0)
            part(crust,"Cooling crust",plate,V(width*.52,.11,step*.66),colors[(id+i)%4+1],M.Basalt)
        end
    end
end

return function(stage)
    local world=stage.Parent
    local shared=game:GetService("ReplicatedStorage").Shared
    local layout=require(shared.CompactLayout)
    local config=require(shared.Config)
    market(stage,world)
    thresholds(stage,world,layout,config)
    caldera(stage,world)
end
