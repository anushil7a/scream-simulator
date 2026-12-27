-- Read-only. Run after the distant terrain has loaded in a local Overworld playtest.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
assert(workspace.ScreamSimulatorWorld:FindFirstChild("MasterOverworld"))
local layout=require(game.ReplicatedStorage.Shared.CompactLayout)
local min,max=layout.BoundsMin,layout.BoundsMax
local v=Vector3.new
local terrain=workspace.Terrain
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={terrain}
local function ground(x,z)
    ray.IgnoreWater=true
    return workspace:Raycast(v(x,140,z),v(0,-156,0),ray)
end
local function tide(x,z)
    ray.IgnoreWater=false
    local hit=workspace:Raycast(v(x,10,z),v(0,-24,0),ray)
    assert(hit and hit.Material==Enum.Material.Water and math.abs(hit.Position.Y+4)<1.1,
        ("Missing open water at %d,%d"):format(x,z))
end
local result={}
-- Keep the analysis windows independent from the generator. Include the whole
-- heightfield and a separate line of tide checks inside each shipping channel.
for _,spec in {
    {"West",-1112,-516,-640,384,-650,-490,0,16},
    {"North",-628,-1072,380,-600,-590,-612,16,0},
    {"East",436,-704,980,240,388,-600,0,16},
} do
    local name,x0,z0,x1,z1,cx,cz,dx,dz=table.unpack(spec)
    local peak,count,setback,clearance=0,0,math.huge,math.huge
    for x=x0+2,x1-2,8 do
        for z=z0+2,z1-2,8 do
            local hit=ground(x,z)
            if not hit or hit.Position.Y< -4 then continue end
            count+=1
            peak=math.max(peak,hit.Position.Y)
            setback=math.min(setback,x-x0,x1-x,z-z0,z1-z)
            clearance=math.min(clearance,math.max(min.X-x,x-max.X,min.Z-z))
        end
    end
    assert(count>1000 and peak>65 and peak<115,name.." skyline missing or oversized")
    assert(setback>=36 and clearance>=116,name.." clipped or too close to the map")
    for i=0,50 do tide(cx+i*dx,cz+i*dz) end
    result[name]={peak=math.round(peak),samples=count,edge=setback,clearance=clearance,tide=51}
end

-- Use the same x/z cell centers and half-stud cutoff as StudioOverworldFootprint.
-- Scan every new cell seaward of the shelf. The existing cove starts at z=344.
local dry,wet,highest=0,0,-math.huge
local widths={}
for z=-254,342,4 do
    local width=0
    for x=282,326,4 do
        local hit=ground(x,z)
        local y=hit and hit.Position.Y or -16
        highest=math.max(highest,y)
        assert(y<-.5,("East beach added playable ground at %d,%d (%.2f)"):format(x,z,y))
        if y> -3.7 then
            dry+=1
            width+=4
        elseif y< -5 then
            wet+=1
        end
    end
    widths[width]=true
    tide(330,z)
end
local distinct=0
for _ in widths do distinct+=1 end
assert(dry>200 and wet>500 and distinct>=4,"East waterline is missing or uniformly straight")
result.coast={dry=dry,wet=wet,highest=highest,widths=distinct,tide=150}
return result
