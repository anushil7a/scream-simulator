-- Distant ridges grow up from the sea floor. Every tile samples world space so
-- adjacent chunks meet at identical elevation without repeated cliff meshes.
local Terrain = workspace.Terrain
-- A long ridge behind a lower, interrupted foreground shelf. Blend the
-- shoulders near a saddle so the two slopes meet without a hard crease.
local function sample(wx,wz,peaks,rock)
    local warp=math.noise(wx/113,wz/121,.31)
    local bend=math.noise(wx/131,wz/117,2.6)
    local x,z=wx+16*warp,wz+19*bend
    local h,slope=-16,0
    for _,p in ipairs(peaks) do
        local dx,dz=x-p[1],z-p[2]
        local u=(dx+dz*p[6])/p[3]
        local v=(dz-dx*p[6])/p[4]
        local t=1-u*u-v*v
        if t<=0 then continue end
        local height=-16+p[5]*t*t
        if height<=h-24 then continue end
        local grade=4*p[5]*t*math.sqrt((1+p[6]^2)*((u/p[3])^2+(v/p[4])^2))
        -- Soft union in the top 24 studs of a junction. Keep the sea floor
        -- exactly flat where the edge of a single bank meets open water.
        local blend=math.min(24,h+16,height+16)
        if blend>0 and math.abs(height-h)<blend then
            local w=.5+.5*(height-h)/blend
            slope+=(grade-slope)*w
            h+=(height-h)*w+blend*w*(1-w)
        elseif height>h then
            h,slope=height,grade
        end
    end
    -- Long folds are visible across the water. Fine variation belongs to
    -- the material boundary, rather than cutting teeth into the silhouette.
    local strata=math.noise(wx/47,wz/68,1.7)
    local fold=math.noise((wx+wz*.35)/126,wz/149,.8)
    h+=math.clamp((h+16)/20,0,1)*(7*warp+4*bend+2*strata)
        +math.clamp((h-16)/96,0,1)*12*fold
    local band=.7*strata+.6*warp+.3*bend
    local surface=rock
    -- Carry the island's warm sandstone down to the tide. A narrow pale
    -- ledge on exposed sea cliffs replaces the old bright summit caps.
    if h<3+band*5 and slope<1.12 then
        surface=Enum.Material.Sandstone
    elseif h<12+band*6 and h>3+band*5 and slope>.79 and band>-.08 then
        surface=Enum.Material.Limestone
    elseif h>5+band*7 and slope<.83+.28*band then
        surface=Enum.Material.Grass
    elseif h<19+band*9 or slope>1.15+band*.28 then
        surface=Enum.Material.Slate
    end
    -- Carry the rocky foot below the ocean as the visible slope rolls off.
    -- The waterline itself stays at -4, including partially submerged cells.
    local skirt=math.clamp((-8-h)/8,0,1)
    return h-24*skirt*skirt,surface
end

local function ridge(x0,z0,nx,nz,peaks,rock)
    local bottom=-40
    for bx=0,nx-1,24 do
        for bz=0,nz-1,24 do
            local width,depth=math.min(24,nx-bx),math.min(24,nz-bz)
            local heights,surfaces,maxHeight={},{},bottom
            for x=1,width do
                heights[x],surfaces[x]={},{}
                for z=1,depth do
                    local wx,wz=x0+4*(bx+x-.5),z0+4*(bz+z-.5)
                    local h,surface=sample(wx,wz,peaks,rock)
                    local coast=math.min(wx-x0,wz-z0,x0+4*nx-wx,z0+4*nz-wz)-40
                    local channel=math.max(-600-wx,wx-304,-536-wz)-120
                    -- A multiplicative edge fade cut tall summits into steep,
                    -- ruler-straight walls. Limit the bank grade instead and
                    -- round the last 28 studs of contact with the headland.
                    local cap=bottom+1.52*math.max(0,math.min(coast,channel))
                    if h>cap-40 then
                        cap+=10*math.noise(wx/81,wz/79,1.4)
                        if h>cap then surface=rock end
                        h=math.max(bottom,math.min(h,cap)-math.max(0,28-math.abs(h-cap))^2/112)
                    end
                    heights[x][z],surfaces[x][z]=h,surface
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
    -- Summit X/Z, two radii, height above seabed and axis slope.
    -- Sheltered west bay, northern saddle, volcanic east. Leave an open
    -- horizon on the pier side and water between every ridge and the map.
    ridge(-1112,-516,118,225,{
        {-945,-275,158,225,139,.31},{-877,-173,164,243,104,.24},
        {-824,-22,126,156,58,-.41},{-956,116,152,220,95,-.32},
        {-873,194,127,163,66,.08},{-793,189,90,109,37,.42}
    },Enum.Material.Rock)
    ridge(-628,-1072,252,118,{
        {-421,-854,194,154,82,-.29},{-273,-896,234,164,149,.12},
        {-145,-847,189,152,116,.31},{-21,-888,142,138,71,.4},
        {92,-803,186,125,76,.16},{239,-835,138,107,39,-.29}
    },Enum.Material.Rock)
    ridge(436,-704,136,236,{
        {645,-481,176,198,84,-.24},{752,-378,195,265,163,-.15},
        {731,-239,157,223,119,.31},{604,-142,138,207,73,.42},
        {741,-52,176,213,84,-.21},{800,58,130,163,99,-.23},
        {746,102,122,128,67,.13},{650,120,113,105,46,.51},
        {552,59,83,102,36,.21},{589,87,104,118,53,.29},
        {824,134,71,73,32,.13}
    },Enum.Material.Basalt)
    woodedHeadlands()
end
