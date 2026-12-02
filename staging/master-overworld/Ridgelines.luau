-- Distant ridges grow up from the sea floor. Every tile samples world space so
-- adjacent chunks meet at identical elevation without repeated cliff meshes.
local Terrain = workspace.Terrain
local function ridge(x0,z0,nx,nz,peaks,rock)
    local bottom=-112
    for bx=0,nx-1,24 do
        for bz=0,nz-1,24 do
            local width,depth=math.min(24,nx-bx),math.min(24,nz-bz)
            local heights,maxHeight={},bottom
            for x=1,width do
                heights[x]={}
                for z=1,depth do
                    local wx,wz=x0+4*(bx+x-.5),z0+4*(bz+z-.5)
                    local peak=0
                    for _,p in ipairs(peaks) do
                        local dx,dz=(wx-p[1])/p[3],(wz-p[2])/p[4]
                        peak=math.max(peak,p[5]*math.max(0,1-math.sqrt(dx*dx+dz*dz)))
                    end
                    local h=bottom+peak*(1+.14*math.noise(wx/36,wz/36,.72))
                    heights[x][z]=h
                    maxHeight=math.max(h,maxHeight)
                end
            end
            local rows=math.ceil((maxHeight-bottom)/4)
            if rows>0 then
                local materials,occupancy={},{}
                for x=1,width do
                    materials[x],occupancy[x]={},{}
                    for y=1,rows do
                        materials[x][y],occupancy[x][y]={},{}
                        local level=bottom+(y-1)*4
                        for z=1,depth do
                            local fill=math.clamp((heights[x][z]-level)/4,0,1)
                            occupancy[x][y][z]=fill
                            if fill == 0 and level >= -16 and level < -4 then
                                occupancy[x][y][z]=1
                                materials[x][y][z]=Enum.Material.Water
                            else
                                materials[x][y][z]=fill==0 and Enum.Material.Air or (level>110 and Enum.Material.Slate or rock)
                            end
                        end
                    end
                end
                local start=Vector3.new(x0+bx*4,bottom,z0+bz*4)
                Terrain:WriteVoxels(Region3.new(start,start+Vector3.new(width,rows,depth)*4),4,materials,occupancy)
            end
        end
        task.wait()
    end
end
return function()
    Terrain.WaterColor = Color3.fromRGB(56,108,129)
    Terrain.WaterTransparency = .42
    Terrain.WaterWaveSize = .12
    Terrain.WaterWaveSpeed = 9
    Terrain:FillBlock(CFrame.new(0,-10,0),Vector3.new(2560,12,2560),Enum.Material.Water)
    require(script.Parent.StormbreakCove)(Terrain)
    ridge(-960,-400,92,188,{{-806,-242,147,147,241},{-788,-80,150,186,284},{-750,186,138,156,200},{-788,54,130,135,239}},Enum.Material.Rock)
    ridge(-400,-940,180,82,{{-220,-776,151,140,219},{-65,-784,147,145,257},{114,-760,164,123,228}},Enum.Material.Limestone)
    ridge(620,-560,84,168,{{776,-404,138,148,204},{798,-252,140,148,244},{777,-85,124,166,267},{802,6,130,98,202}},Enum.Material.Basalt)
end
