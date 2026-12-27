-- Distant ridges grow up from the sea floor. Every tile samples world space so
-- adjacent chunks meet at identical elevation without repeated cliff meshes.
local Terrain = workspace.Terrain
-- Rotate and bend each headland independently. The smooth shoulders let
-- neighboring knolls meet below a shared saddle instead of a row of cones.
local function sample(wx,wz,peaks,rock)
    local warp=math.noise(wx/86,wz/86,.31)
    local x=wx+25*warp
    local z=wz+31*math.noise(wx/104,wz/104,2.6)
    local h,slope=-16,0
    for _,p in ipairs(peaks) do
        local dx,dz=x-p[1],z-p[2]
        local u=(dx+dz*p[6])/p[3]
        local v=(dz-dx*p[6])/p[4]
        local t=math.max(0,1-u*u-v*v)
        local height=-16+p[5]*t*t*(1.1-.1*t)
        if height>h then
            h=height
            -- Grade the vegetation against the underlying hillside, without
            -- making an isolated patch of bare rock for each noise sample.
            slope=p[5]*t*(4.4-.6*t)*math.sqrt((1+p[6]^2)*((u/p[3])^2+(v/p[4])^2))
        end
    end
    local strata=math.noise(wx/39,wz/54,1.7)
    -- Erode broad spurs into the high ground. Keep the surf line continuous
    -- and taper before the edge of the tile set to avoid sliced-off cliffs.
    local crest=math.clamp((h+4)/80,0,1)
    local spur=math.abs(math.noise((wx+wz*.45)/94,wz/147,.8))
    h+=math.clamp((h+16)/20,0,1)*(6*warp+4*strata)
        +crest*(18-56*spur+14*strata+4*math.noise(wx/22,wz/33,.6))
    local band=.55*strata+warp
    local surface=rock
    if h<2+band*4 and slope<.56 then
        surface=Enum.Material.Sandstone
    elseif h>7+band*8 and h<92+band*24 and slope<.94+band*.25 then
        surface=Enum.Material.Grass
    elseif h>108+band*32 and slope<.8 then
        surface=Enum.Material.Limestone
    elseif h<15+band*12 or slope>1.42+band*.3 then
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
                    local edge=math.clamp(math.min(coast,channel)/60,0,1)
                    h=-40+(h+40)*edge*edge*(3-2*edge)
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
    if not pine then return end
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
    for _,bank in {
        {557,-138,10,16},{611,-65,9,9},{663,17,7,12},{697,99,9,8},
        {-767,-248,6,13},{-733,-108,4,16},{-822,169,8,11},
        {-355,-778,16,-5},{-147,-752,15,3},
    } do
        for i=-5,5 do
            local x,z=bank[1]+bank[3]*i+rng:NextNumber(-23,23),bank[2]+bank[4]*i+rng:NextNumber(-21,21)
            local hit=workspace:Raycast(Vector3.new(x,220,z),Vector3.new(0,-220,0),ray)
            if hit and hit.Position.Y>5 and hit.Position.Y<88 and hit.Normal.Y>.68 then
                local tree=pine:Clone()
                tree.WorldPivot=CFrame.identity
                tree:ScaleTo(rng:NextNumber(1.8,3.7))
                tree:PivotTo(CFrame.new(hit.Position)*CFrame.Angles(0,rng:NextNumber(0,6.28),0))
                local crown=tree.Crown
                crown.Position=hit.Position+Vector3.yAxis*crown.Size.Y*.11
                crown.CanCollide=false
                crown.CanTouch=false
                crown.CanQuery=false
                crown.CastShadow=false
                crown.UsePartColor=true
                crown.Color=Color3.fromRGB(35,78,70):Lerp(Color3.fromRGB(85,119,78),rng:NextNumber())
                crown.Parent=grove
                tree:Destroy()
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
        {-938,-291,146,203,149,.42},{-860,-168,158,244,82,.32},
        {-799,-28,117,195,64,-.6},{-931,96,140,234,125,-.65},
        {-856,209,111,161,62,.25},{-759,191,74,94,34,.45}
    },Enum.Material.Rock)
    ridge(-628,-1072,252,118,{
        {-416,-850,208,132,72,-.48},{-250,-905,222,140,164,.12},
        {-146,-810,161,137,86,.36},{-22,-855,153,148,110,.67},
        {121,-798,178,112,63,.16},{249,-826,121,95,43,-.44}
    },Enum.Material.Rock)
    ridge(436,-704,136,236,{
        {648,-492,181,210,83,-.48},{758,-393,173,254,178,-.24},
        {707,-225,154,253,107,.6},{609,-133,134,172,58,.86},
        {785,-57,162,242,74,-.16},{835,31,109,150,128,-.38},
        {756,97,131,139,59,.28},{662,155,85,74,31,.64},
        {545,74,42,48,56,.35},{576,104,44,48,38,.3},
        {825,151,32,37,52,.25}
    },Enum.Material.Basalt)
    woodedHeadlands()
end
