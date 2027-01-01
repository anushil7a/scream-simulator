-- Run as the solo server in a fresh, disposable paired Overworld after spawn.
-- Two real deaths. No profile changes, remotes or manual character loading.
local run = game:GetService("RunService")
local players = game:GetService("Players")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true and #players:GetPlayers()==1)
local settings = require(game.ServerScriptService.TravelSettings)
assert(settings.rehearsal and not settings.persistent and settings.universe==0 and settings.source==0)
assert(settings.destination==0 and players.CharacterAutoLoads)
local world = workspace.ScreamSimulatorWorld
assert(world.MasterOverworld and game.ServerScriptService.WaterHazard)
local player = players:GetPlayers()[1]
local v = Vector3.new
local proof = {deaths=0,spawns=0}
local function waitFor(label,limit,condition)
    local deadline = os.clock()+limit
    repeat
        run.Heartbeat:Wait()
        assert(#players:GetPlayers()==1 and player.Parent==players)
        if condition() then return end
    until os.clock()>deadline
    error(label)
end

local function character()
    local c=assert(player.Character)
    local h,r=c.Humanoid,c.HumanoidRootPart
    assert(h.Health>0 and not r.Anchored and not h.Sit and not player:GetAttribute("TestFlight"))
    return c,h,r
end

local function testRespawn(c,h)
    waitFor("Water contact failed to kill",2,function() return h.Health==0 end)
    proof.deaths+=1
    waitFor("New protected spawn missing",players.RespawnTime+10,function()
        local nextCharacter=player.Character
        return nextCharacter and nextCharacter~=c and nextCharacter:FindFirstChild("SpawnProtection")
            and nextCharacter:FindFirstChild("HumanoidRootPart") and nextCharacter:FindFirstChild("Humanoid")
    end)
    local _,nextH,nextRoot=character()
    assert(nextH.Health==nextH.MaxHealth and (nextRoot.Position-world.SafeSpawn.Position).Magnitude<15)
    proof.spawns+=1
end

local c,h,r=character()
local original=c:GetPivot()
local auto,owner=r:GetNetworkOwnershipAuto(),r:GetNetworkOwner()
local function move(x,y,z)
    r.CFrame=CFrame.new(x,y,z)
    r.AssemblyLinearVelocity,r.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
end
local ok,err=pcall(function()
    r:SetNetworkOwner(nil)
    local dock=world.DockCross.Position
    move(dock.X-100,5,dock.Z)
    waitFor("Pier landing",3,function()
        -- The previous FloorMaterial can survive the first simulation step.
        return h.FloorMaterial~=Enum.Material.Air and math.abs(r.Position.Y-3.5)<1
            and math.abs(r.AssemblyLinearVelocity.Y)<.1
    end)
    local deckY=r.Position.Y
    task.wait(.35)
    assert(h.Health>0 and math.abs(r.Position.Y-deckY)<.3,"Dry dock killed or moved avatar")
    proof.deckY=deckY
    h.Jump=true
    waitFor("Dry jump",2,function() return r.Position.Y>deckY+2 end)
    waitFor("Deck return",2,function() return h.FloorMaterial~=Enum.Material.Air and math.abs(r.Position.Y-deckY)<.3 end)
    assert(h.Health>0)
    proof.jump=true
    move(-158,5,304)
    task.wait(.6)
    assert(h.Health>0 and h.FloorMaterial~=Enum.Material.Air and math.abs(r.Position.Y-3.5)<1.5,"Dry beach")
    proof.beachY=r.Position.Y

    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={world,workspace.Terrain}
    params.RespectCanCollide=true
    params.IgnoreWater=false
    local hit
    for _,x in {188,216,238,228} do
        local impact=workspace:Raycast(v(x,62,-311),v(0,-80,0),params)
        if impact and impact.Material==Enum.Material.Water then hit=impact break end
    end
    assert(hit and math.abs(hit.Position.Y+4)<1.1,"No open water under the chain approach")
    local water=hit.Position
    proof.water={water.X,water.Y,water.Z}
    r.Anchored=true
    local function lowest()
        local y=math.huge
        for _,part in c:GetChildren() do
            if part:IsA("BasePart") and part~=r then
                local frame,size=part.CFrame,part.Size
                local span=math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y+math.abs(frame.LookVector.Y)*size.Z
                y=math.min(y,part.Position.Y-span*.5)
            end
        end
        return y
    end
    move(water.X,water.Y+6,water.Z)
    task.wait(.3)
    assert(h.Health>0 and lowest()>water.Y,"Killed above water")
    move(water.X,r.Position.Y+water.Y-lowest()-.25,water.Z)
    proof.firstRootClearance=r.Position.Y-water.Y
    proof.firstImmersion=water.Y-lowest()
    assert(proof.firstRootClearance>1 and proof.firstImmersion>0 and proof.firstImmersion<.5)
    testRespawn(c,h)
    c,h,r=character()
    r:SetNetworkOwner(nil)
    -- Fall into the sea while still under actual respawn protection.
    assert(c:FindFirstChild("SpawnProtection"))
    move(water.X,42,water.Z)
    testRespawn(c,h)
end)
if not ok then
    if c==player.Character and h.Health>0 and r.Parent then
        r.Anchored=false
        c:PivotTo(original)
        r.AssemblyLinearVelocity,r.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
        if auto then r:SetNetworkOwnershipAuto() else r:SetNetworkOwner(owner) end
    end
    error(err)
end
proof.passed=true
return game:GetService("HttpService"):JSONEncode(proof)
