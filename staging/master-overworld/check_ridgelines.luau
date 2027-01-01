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
    return workspace:Raycast(v(x,200,z),v(0,-216,0),ray)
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
    local cap=0
    for x=x0+2,x1-2,8 do
        for z=z0+2,z1-2,8 do
            local hit=ground(x,z)
            if not hit or hit.Position.Y< -4 then continue end
            count+=1
            peak=math.max(peak,hit.Position.Y)
            if hit.Material==Enum.Material.Limestone and hit.Position.Y>24 then cap+=1 end
            setback=math.min(setback,x-x0,x1-x,z-z0,z1-z)
            clearance=math.min(clearance,math.max(min.X-x,x-max.X,min.Z-z))
        end
    end
    -- Match the approved terrain floor of 112, with a tighter upper bound
    -- than the packaging fixture. The eastern spines stay taller than the bay.
    assert(count>1000 and peak>(name=="East" and 140 or 118) and peak<(name=="East" and 155 or 138),
        name.." skyline missing or oversized")
    assert(cap==0,name.." has a pale summit")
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

-- The offline terrain fixture intentionally has no CSG templates. Check
-- streamed scenery on the server only after the terrain task has completed.
local grove=assert(workspace:FindFirstChild("DistantHeadlands"),"Wait for headlands to finish")
local crowns=grove:GetChildren()
assert(#crowns>0 and #crowns<=99,"Missing or duplicated headland planting")
local worstError=0
for _,crown in crowns do
    assert(crown:IsA("BasePart") and crown.Anchored and not crown.CanCollide
        and not crown.CanTouch and not crown.CanQuery and not crown.CastShadow,"Interactive backdrop")
    local c=crown.Position
    local hit=assert(ground(c.X,c.Z),"Offshore tree has no supporting terrain")
    local base=hit.Position
    local errorY=math.abs(c.Y-base.Y-crown.Size.Y*.19)
    worstError=math.max(worstError,errorY)
    assert(base.Y>5 and errorY<.5 and math.max(min.X-c.X,c.X-max.X,min.Z-c.Z)>=116,
        "Offshore tree detached from slope or in a shipping channel")
end
result.woodland={crowns=#crowns,worstError=worstError}
return result
