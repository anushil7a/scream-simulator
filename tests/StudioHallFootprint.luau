-- Paired rehearsal, server. Measure the connected floor on either build.
-- Cut at every ground collider edge, then flood through shared cell edges.
-- The proxy is a 4x4 body, matching the other Hall clearance probes.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId==0 and game.GameId==0, "Use the server in a disposable local Hall rehearsal")
local hall=workspace.ScreamSimulatorWorld.Hall
local geometry=hall:FindFirstChild("HallShell") or hall
local floor=geometry.ArenaFloor
local baseline=floor.Size.X==790 and floor.Size.Z==760
local obstacles={}
local speakers,parts,walls=0,0,0
local baffles,amplifiers=0,0
for _,part in hall:GetDescendants() do
    if not part:IsA("BasePart") then continue end
    parts+=1
    if not part.CanCollide or part==floor or part.CFrame.Position.Y-part.Size.Y/2>=6 then continue end
    assert(part.Shape==Enum.PartType.Block and part.CFrame.RightVector.X>.99999, "Review non-axis-aligned collider")
    assert(part.CFrame.UpVector.Y>.99999 and part.CFrame.Position.Y+part.Size.Y/2>0, "Floor collider is tilted or below the walking surface")
    if part.Name=="BackWall" or part.Name=="SideWall" then
        local side=part.Name=="SideWall"
        local offset=if side then math.abs(part.CFrame.Position.X) else math.abs(part.CFrame.Position.Z)
        assert(offset==(if side then floor.Size.X else floor.Size.Z)/2-1 and (if side then part.Size.X else part.Size.Z)==2, "Perimeter wall no longer meets the floor edge")
        if side then
            assert(part.Size.Z==floor.Size.Z-(if baseline then 2 else 4),"Side walls leave gaps or overlap the back wall")
        else
            assert(part.Size.X==floor.Size.X,"End wall leaves a gap")
        end
        walls+=1
    else
        for _,other in obstacles do
            local d=part.CFrame.Position-other.CFrame.Position
            local half=(part.Size+other.Size)/2
            assert(math.abs(d.X)>=half.X or math.abs(d.Z)>=half.Z,"Floor obstacles overlap")
        end
        if part.Name=="SpeakerCover" then speakers+=1 end
        if part.Name=="DuelBaffle" or part.Name=="StageAmplifier" then
            assert(part.CanQuery and part.Anchored and not part.CanTouch and part.Transparency==0, "Tactical speaker collision flags changed")
            assert(math.abs(part.CFrame.Position.Y-part.Size.Y/2)<.001,"Floating speaker body")
            if part.Name=="DuelBaffle" then baffles+=1 else amplifiers+=1 end
        end
        table.insert(obstacles,part)
    end
end
local extension=baffles+amplifiers
assert(extension==0 or baffles==16 and amplifiers==4,"Missing tactical cover")
assert(walls==4 and speakers==46 and #obstacles==50+extension,"Unexpected collision inventory")
local spawn=hall.ProtectedHallSpawn.CFrame.Position
local function measure(pad)
    local ex,ez=floor.Size.X/2-2-pad,floor.Size.Z/2-2-pad
    local xs,zs={-ex,ex},{-ez,ez}
    local blocked={}
    for _,part in obstacles do
        local point=part.CFrame.Position
        local dx,dz=part.Size.X/2+pad,part.Size.Z/2+pad
        assert(math.abs(point.X)+dx<ex and math.abs(point.Z)+dz<ez,"Obstacle touches wall")
        table.insert(xs,point.X-dx)
        table.insert(xs,point.X+dx)
        table.insert(zs,point.Z-dz)
        table.insert(zs,point.Z+dz)
        table.insert(blocked,{point.X-dx,point.X+dx,point.Z-dz,point.Z+dz})
    end
    local function edges(values)
        table.sort(values)
        local list={}
        for _,n in values do
            if n~=list[#list] then table.insert(list,n) end
        end
        return list
    end
    xs,zs=edges(xs),edges(zs)
    local cells,free,seed={},0,nil
    local stride=#xs
    for i=1,#xs-1 do
        for j=1,#zs-1 do
            local x,z=(xs[i]+xs[i+1])/2,(zs[j]+zs[j+1])/2
            local open=true
            for _,box in blocked do
                if x>box[1] and x<box[2] and z>box[3] and z<box[4] then
                    open=false
                    break
                end
            end
            if not open then continue end
            local key=i+j*stride
            cells[key]=(xs[i+1]-xs[i])*(zs[j+1]-zs[j])
            free+=cells[key]
            if spawn.X>=xs[i] and spawn.X<xs[i+1] and spawn.Z>=zs[j] and spawn.Z<zs[j+1] then seed=key end
        end
    end
    assert(seed,"Spawn is blocked")
    local stack,area={seed},0
    while #stack>0 do
        local key=table.remove(stack)
        if not cells[key] then continue end
        area+=cells[key]
        cells[key]=nil
        for _,step in {-stride,-1,1,stride} do
            if cells[key+step] then table.insert(stack,key+step) end
        end
    end
    assert(math.abs(area-free)<.001,"Disconnected floor pocket")
    return area
end
local area,pointArea=measure(2),measure(0)
-- Measure each change against the preceding Hall. The 30% cut is relative
-- to the four-stud clearance pass, which already has the relocated mast.
local firstCut=floor.Size.X==550 and floor.Size.Z==660
local reference=if baseline or firstCut then 578114.92 else 343434.78
local pointReference=if baseline or firstCut then 589294.78 else 353254.78
local target=if baseline then 1 elseif firstCut then .6 else .7
assert(math.abs(area/reference-target)<.01 and math.abs(pointArea/pointReference-target)<.01,
    "Connected Hall footprint outside target")
return {parts=parts, floorWidth=floor.Size.X, floorDepth=floor.Size.Z, interiorObstacles=#obstacles,
    duelBaffles=baffles,stageAmplifiers=amplifiers,
    reachable4x4=area, reachablePoint=pointArea}
