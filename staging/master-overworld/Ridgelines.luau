-- Distant ridges grow up from the sea floor. Every tile samples world space so
-- adjacent chunks meet at identical elevation without repeated cliff meshes.
local Terrain = workspace.Terrain
local joinWidth = 28
-- Each spine has a long axis and optional exposed summit. Keep neighbouring
-- spurs joined at their foot, then let the upper faces separate into crags.
local function sample(wx,wz,peaks)
    local warp=math.noise(wx/113,wz/121,.31)
    local bend=math.noise(wx/131,wz/117,2.6)
    local x,z=wx+21*warp,wz+23*bend
    local h=-16
    for _,p in peaks do
        local dx,dz=x-p[1],z-p[2]
        local u=(dx+dz*p[6])/p[3]
        local v=(dz-dx*p[6])/p[4]
        local r=u*u+v*v
        if r>=1 then continue end
        local height=-16+p[5]*(1-r)^2
        if height<=h-joinWidth then continue end
        if p[7] then
            -- Round the tip over several voxels to avoid one-cell needles.
            height-=(height+16)*p[7]*(math.sqrt(r+.0225)-.15)
        end
        local blend=math.min(joinWidth,h+16,height+16)
        local gap=math.abs(h-height)
        h=math.max(h,height)
        if gap<blend then h+=(blend-gap)^2/(4*blend) end
    end
    if h<=-16 then return -40 end
    -- Bring the strata up at an angle. The lower folds grow green shelves,
    -- while flutes cut further into the bare upper slopes.
    local strata=math.noise(wx/63,wz/82,1.7)
    local flute=math.noise((x+z*.42)/60,(z-x*.42)/98,3.2)
    local bedding=11*warp+7*bend+.09*wx-.06*wz
    local ledge=math.sin((h+bedding)*.145)
    local erosion=math.sqrt(flute*flute+.018)-.34
    h+=math.clamp((h+16)/28,0,1)*(7*warp+5*bend+7*strata+1.4*ledge)
        -math.clamp((h-14)/78,0,1)*18*erosion
    local skirt=math.clamp((-8-h)/8,0,1)
    return h-24*skirt*skirt
end

-- Classify the actual finished slope, including capped shores and gullies.
-- Broad bands survive lower terrain detail without painting grass on cliffs.
local function material(x,z,h,grade,rock)
    local band=math.noise(x/64,z/78,1.7)+.6*math.noise(x/103,z/132,2.6)
    if h<3+band*5 and grade<1.2 then
        return Enum.Material.Sandstone
    elseif h<14+band*6 and h>3+band*5 and grade>.84 and band>-.1 then
        return Enum.Material.Limestone
    elseif h>5+band*6 and h<95+band*26 and grade<1.0+.23*band then
        return Enum.Material.Grass
    elseif h<18+band*9 or (h<98 and grade>1.22+band*.3) then
        return Enum.Material.Slate
    end
    return rock
end

local function ridge(x0,z0,nx,nz,peaks,rock)
    local bottom=-40
    -- Cache once per region. Adjacent tiles use the same neighbours for the
    -- grade test, including the first and last columns of every tile.
    local field={}
    for i=1,nx do
        local row={}
        field[i]=row
        for j=1,nz do
            local wx,wz=x0+4*(i-.5),z0+4*(j-.5)
            local coast=math.min(wx-x0,wz-z0,x0+4*nx-wx,z0+4*nz-wz)-40
            local channel=math.max(-600-wx,wx-304,-536-wz)-120
            -- Leave a submerged rim, also providing both neighbours at every
            -- exposed column for the slope calculation below.
            local margin=math.min(coast,channel)
            if margin<=0 then row[j]=bottom; continue end
            local h=sample(wx,wz,peaks)
            local cap=bottom+1.52*margin
            if h>cap-40 then
                cap+=10*math.noise(wx/81,wz/79,1.4)
                h=math.max(bottom,math.min(h,cap)-math.max(0,28-math.abs(h-cap))^2/112)
            end
            row[j]=h
        end
        if i%32==0 then task.wait() end
    end
    for bx=0,nx-1,24 do
        for bz=0,nz-1,24 do
            local width,depth=math.min(24,nx-bx),math.min(24,nz-bz)
            local heights,surfaces,maxHeight={},{},bottom
            for x=1,width do
                heights[x],surfaces[x]={},{}
                for z=1,depth do
                    local wx,wz=x0+4*(bx+x-.5),z0+4*(bz+z-.5)
                    local i,j=bx+x,bz+z
                    local h=field[i][j]
                    heights[x][z]=h
                    if h>bottom then
                        local dx=field[i+1][j]-field[i-1][j]
                        local dz=field[i][j+1]-field[i][j-1]
                        surfaces[x][z]=material(wx,wz,h,math.sqrt(dx*dx+dz*dz)/8,rock)
                    end
                    maxHeight=math.max(h,maxHeight)
                end
            end
            local rows=math.ceil((maxHeight-bottom)/4)
            if rows>0 then
                local materials,occupancy,liquid={},{},{}
                for x=1,width do
                    materials[x],occupancy[x],liquid[x]={},{},{}
                    for y=1,rows do
                        materials[x][y],occupancy[x][y],liquid[x][y]={},{},{}
                        local level=bottom+(y-1)*4
                        local submerged=level>=-16 and level< -4
                        for z=1,depth do
                            local fill=math.clamp((heights[x][z]-level)/4,0,1)
                            occupancy[x][y][z]=fill
                            liquid[x][y][z]=submerged and 1-fill or 0
                            -- A thicker surface avoids pinholes through the grass
                            -- at distant terrain detail levels.
                            materials[x][y][z]=fill==0 and Enum.Material.Air
                                or level<heights[x][z]-24 and rock or surfaces[x][z]
                        end
                    end
                end
                local start=Vector3.new(x0+bx*4,bottom,z0+bz*4)
                Terrain:WriteVoxelChannels(Region3.new(start,start+Vector3.new(width,rows,depth)*4),4,{
                    SolidMaterial=materials,SolidOccupancy=occupancy,LiquidOccupancy=liquid,
                })
            end
        end
        task.wait()
    end
end
-- One far silhouette per tree, from the same baked species used at the
-- Academy. Seat the bottom of each crown in the slope, with no gameplay parts.
local function woodedHeadlands()
    local trees=script.Parent:FindFirstChild("CivicTrees")
    local pine=trees and trees:FindFirstChild("Overlook")
    local template=pine and pine:FindFirstChild("Crown")
    if not template then return end
    local grove=Instance.new("Model")
    grove.Name="DistantHeadlands"
    -- Stream individual canopies with nearby terrain. A persistent group
    -- exposed isolated treetops above low-detail terrain across the channel.
    grove.ModelStreamingMode=Enum.ModelStreamingMode.Nonatomic
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={Terrain}
    ray.IgnoreWater=true
    local rng=Random.new(703)
    local n=0
    local seats={}
    local function clear(point)
        for _,other in seats do
            if (point-other).Magnitude<14 then return false end
        end
        return true
    end
    for _,bank in {
        {564,-141,8,15},{593,74,14,3},{706,-84,8,-16},{759,104,14,-6},
        {-809,-228,5,16},{-820,-20,8,13},{-835,174,9,-12},
        {-391,-828,17,-3},{85,-781,16,6},
    } do
        for i=-5,5 do
            local x,z=bank[1]+bank[3]*i+rng:NextNumber(-23,23),bank[2]+bank[4]*i+rng:NextNumber(-21,21)
            local hit=workspace:Raycast(Vector3.new(x,220,z),Vector3.new(0,-220,0),ray)
            if hit and hit.Material==Enum.Material.Grass and hit.Position.Y>6 and hit.Position.Y<94
                and hit.Normal.Y>.76 and clear(hit.Position) then
                table.insert(seats,hit.Position)
                -- Only clone the silhouette, not a whole trunk assembly.
                local crown=template:Clone()
                crown.Size=template.Size*rng:NextNumber(1.8,3.2)
                crown.CFrame=CFrame.new(hit.Position+Vector3.yAxis*crown.Size.Y*.19)
                    *CFrame.Angles(0,rng:NextNumber(0,6.28),0)*template.CFrame.Rotation
                crown.CanCollide=false
                crown.CanTouch=false
                crown.CanQuery=false
                crown.CastShadow=false
                crown.UsePartColor=true
                crown.Color=Color3.fromRGB(50,93,68):Lerp(Color3.fromRGB(104,131,77),rng:NextNumber())
                crown.Parent=grove
                n+=1
                if n%15==0 then task.wait() end
            end
        end
    end
    grove.Parent=workspace
end

return function()
    Terrain.WaterColor = Color3.fromRGB(56,108,129)
    Terrain.WaterTransparency = .42
    Terrain.WaterWaveSize = .12
    Terrain.WaterWaveSpeed = 9
    Terrain:FillBlock(CFrame.new(0,-10,0),Vector3.new(2560,12,2560),Enum.Material.Water)
    require(script.Parent.StormbreakCove)(Terrain)
    -- X/Z, two radii, height above seabed, axis slope, optional summit taper.
    -- Western staircase: a high back wall, a broken grassy bench and a
    -- flooded inlet before the paired headlands at the mouth of the bay.
    ridge(-1112,-516,118,225,{
        {-941,-294,150,171,144,.22,.52},{-926,-228,152,143,91,-.35,.26},
        {-936,-126,142,128,96,.16,.44},{-864,-85,125,139,63,-.28},
        {-786,-167,83,94,42,.41},{-940,85,126,142,75,.14,.25},
        {-898,142,137,176,110,-.31,.52},{-811,205,106,121,61,.28},
        {-932,257,82,92,48,-.38},{-784,67,56,77,36,.41}
    },Enum.Material.Rock)
    -- Keep the central Academy approach (x=-300) in a low pass. The two
    -- northern walls frame the roofs; the far east falls away at the shrine.
    ridge(-628,-1072,252,118,{
        {-455,-859,134,164,88,-.24,.46},{-408,-786,106,101,65,.33},
        {-319,-847,145,107,47,.1},{-225,-876,127,110,62,-.16,.28},
        {17,-867,165,158,146,.21,.64},{-97,-831,134,125,80,-.34,.41},
        {128,-869,106,119,83,.21,.49},{98,-787,148,115,63,.25},
        {226,-837,112,86,38,-.29}
    },Enum.Material.Rock)
    -- The single high basalt tooth rises above Ignis. Lower spurs overlap
    -- in front of it and break down into skerries toward the southern pier.
    ridge(436,-704,136,236,{
        {632,-500,155,167,74,-.28,.42},{762,-433,142,165,108,-.18,.46},
        {732,-277,183,198,162,.12,.85},{651,-214,137,162,108,.38,.45},
        {620,-107,147,114,63,.29},{749,-126,144,151,87,-.15,.48},
        {712,-11,147,120,66,.32},{759,64,118,135,93,-.18,.53},
        {734,111,114,110,51,.26},{578,79,97,106,55,.33},
        {526,7,57,76,35,.28},{864,128,57,64,32,.2}
    },Enum.Material.Basalt)
    woodedHeadlands()
end
