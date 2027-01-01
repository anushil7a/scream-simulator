-- Paired Overworld only. The tide in Ridgelines and StormbreakCove is Y=-4.
-- A low avatar is a candidate, not a hit. Resolve actual Terrain water so
-- dry sand, stairs, the pier and decorative water parts stay safe.
local run = game:GetService("RunService")
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
surface.FilterDescendantsInstances = {workspace.Terrain}
surface.IgnoreWater = false
local direction = Vector3.new(0, -12, 0)
local tide = -4
local function wet(point)
    if point.Y > tide + 1 then return false end
    local hit = workspace:Raycast(Vector3.new(point.X, 4, point.Z), direction, surface)
    return hit and hit.Material == Enum.Material.Water and point.Y <= hit.Position.Y
end

local signs = {-1, 1}
local function touches(part)
    local cf, half = part.CFrame, part.Size * .5
    local down = cf:VectorToObjectSpace(-Vector3.yAxis)
    local depth = math.abs(down.X)*half.X + math.abs(down.Y)*half.Y + math.abs(down.Z)*half.Z
    if cf.Position.Y - depth > tide + 1 then return false end
    -- Test the lowest face center and the corners for partial immersion on
    -- angled shorelines. Include hands and the head if an avatar tumbles.
    local x, y, z = math.abs(down.X), math.abs(down.Y), math.abs(down.Z)
    local center
    if x > y and x > z then
        center = Vector3.new(math.sign(down.X)*half.X, 0, 0)
    elseif y > z then
        center = Vector3.new(0, math.sign(down.Y)*half.Y, 0)
    else
        center = Vector3.new(0, 0, math.sign(down.Z)*half.Z)
    end
    if wet(cf * center) then return true end
    for _, a in signs do
        for _, b in signs do
            for _, c in signs do
                if wet(cf * Vector3.new(a*half.X,b*half.Y,c*half.Z)) then return true end
            end
        end
    end
    return false
end

local function check(character,root)
    if not root or root.Position.Y > tide + 7 then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    -- Standard R6 and R15 limbs are direct children. An accessory or an
    -- equipped tool below the feet must not count as a player touching water.
    for _, part in character:GetChildren() do
        if part ~= root and part:IsA("BasePart") and touches(part) then
            -- ForceFields protect against combat. Environmental death uses
            -- Roblox's respawn and our normal CharacterRemoving/Added flow.
            humanoid.Health = 0
            return humanoid.Health <= 0
        end
    end
end

-- The retry belongs to one server session and one replacement character.
-- A client cannot nominate a landing, report a fall or restore a checkpoint.
local function clearForRetry(session, now)
    local attack = session.sustained and session.sustained.protocol.active
    return not (session.flight or session.testBeam or session.portalTransfer or session.echoBoard
        or session.raceStart or session.dashRun or session.hallDuel or attack
        or session.voice and session.voice.capture)
        and now >= (session.lastTravelCombatAt or -math.huge) + 10
        and now >= (session.knockedUntil or 0)
end

local function standable(root, h)
    return root and h and h.Health > 0 and not root.Anchored and not h.PlatformStand
        and not h.Sit and not h.SeatPart
end

local function closeOffer(session)
    local retry=session.shoreRetry
    session.shoreRetry=nil
    if retry and retry.spawn and retry.spawn.Parent then
        retry.spawn:SetAttribute("ShoreRetryUntil",nil)
    end
end

local function crossingRetry(sessions,world,chain,remotes)
    local config=require(game:GetService("ReplicatedStorage").Shared.Config)
    local function grantedSpeed(h)
        -- Bootstrap writes WalkSpeed after resolving sprint and 2× ownership.
        -- Do not use the network-owned body's velocity as a travel allowance.
        return math.clamp(h.WalkSpeed,0,2*config.SprintSpeed)
    end
    local origin,final=chain.Beat0.Position,chain.Beat15.Position
    local horizontal=Vector3.new(1,0,1)
    local axis=(final-origin)*horizontal
    local span=axis.Magnitude
    axis=axis.Unit
    local floor=RaycastParams.new()
    floor.FilterType=Enum.RaycastFilterType.Include
    floor.FilterDescendantsInstances={world,workspace.Terrain}
    floor.RespectCanCollide=true
    local remote=Instance.new("RemoteEvent")
    remote.Name="ShoreRetry"
    local function freshSpawn(s,c,root,now)
        local h=c:FindFirstChildOfClass("Humanoid")
        return c.Parent and standable(root,h) and h.Health==h.MaxHealth
            and clearForRetry(s,now) and now<(s.protectedUntil or 0)
            and c:FindFirstChild("SpawnProtection") and (root.Position-world.SafeSpawn.Position).Magnitude<=12
    end
    remote.OnServerEvent:Connect(function(player,character,accepted)
        local s=sessions[player]
        local retry=s and s.shoreRetry
        if not retry or not retry.spawn or retry.spawn~=character or player.Character~=character
            or s.character~=character or type(accepted)~="boolean" then return end
        -- Consume before any world operation. Dismissal and stale requests cannot
        -- be replayed, nor can an invalid destination be retried later.
        closeOffer(s)
        local now=os.clock()
        local root=character:FindFirstChild("HumanoidRootPart")
        if not accepted or now>=retry.untilTime or not freshSpawn(s,character,root,now) then return end
        local shore=chain:GetAttribute("Shore")
        local hit=workspace:Raycast(shore+Vector3.yAxis*8,-Vector3.yAxis*12,floor)
        if not hit or hit.Material==Enum.Material.Water or hit.Normal.Y<.85
            or math.abs(hit.Position.Y-shore.Y)>2 or hit.Instance:IsDescendantOf(chain) then return end
        local landing=hit.Position+Vector3.yAxis*4
        character:PivotTo(CFrame.lookAt(landing,landing+(origin-landing)*horizontal))
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
    end)
    remote.Parent=remotes
    return function(s,c,root,drowned,now)
        local retry=s.shoreRetry
        if retry then
            if now>=retry.untilTime then closeOffer(s)
            elseif c~=retry.dead then
                if retry.spawn and retry.spawn~=c or not freshSpawn(s,c,root,now) then
                    closeOffer(s)
                elseif not retry.spawn then
                    retry.spawn=c
                    retry.untilTime=math.min(s.protectedUntil,now+5)
                    c:SetAttribute("ShoreRetryUntil",workspace:GetServerTimeNow()+retry.untilTime-now)
                end
            end
            return
        end
        if not root then s.shoreFoot=nil;return end
        local pos=root.Position
        local last=s.shoreFoot
        local h
        if last then
            -- The narrow corridor identifies a takeoff, not the splash.
            -- A sideways sprint jump can land well outside its projection.
            h=c:FindFirstChildOfClass("Humanoid")
            local elapsed=now-last.at
            if last.character~=c or elapsed<0 or elapsed>2.25 or not h or root.Anchored
                or not clearForRetry(s,now) then
                s.shoreFoot=nil
                return
            end
            last.speed=math.max(last.speed,grantedSpeed(h))
            -- Allow a body radius and one server movement tick of jitter.
            local allowance=2+(elapsed+.1)*last.speed
            if ((last.position-pos)*horizontal).Magnitude>allowance then
                s.shoreFoot=nil
                return
            end
            if drowned then
                s.shoreFoot=nil
                s.shoreRetry={dead=c,untilTime=now+25}
                return
            end
            if not standable(root,h) then s.shoreFoot=nil;return end
            if h.FloorMaterial==Enum.Material.Air then
                last.airborne=true
                return
            end
        elseif drowned then return end
        -- Cheap coarse check before any additional character or terrain query.
        if math.abs(pos.X-origin.X)>math.abs(final.X-origin.X)+18
            or math.abs(pos.Z-origin.Z)>math.abs(final.Z-origin.Z)+18 then
            s.shoreFoot=nil
            return
        end
        local distance=(pos-origin)*horizontal
        local along=distance:Dot(axis)
        if along< -4 or along>span+4 or (distance-axis*along).Magnitude>15 or not clearForRetry(s,now) then
            s.shoreFoot=nil
            return
        end
        if pos.Y<origin.Y or pos.Y>final.Y+7 then s.shoreFoot=nil;return end
        -- Recheck the first grounded frame even after a very short hop.
        if not (last and last.airborne) and now<(s.nextShoreProbe or 0) then return end
        s.nextShoreProbe=now+.08
        h=h or c:FindFirstChildOfClass("Humanoid")
        if not standable(root,h) or h.FloorMaterial==Enum.Material.Air then return end
        local hit=workspace:Raycast(pos,-Vector3.yAxis*6,floor)
        local pad=hit and hit.Instance
        -- At a plate edge the feet can still touch while the center ray
        -- misses. Keep only the existing proof for that brief transition.
        -- Never renew it, accept another floor or ignore an actual landing.
        if not hit and last and not last.airborne and now-last.at<.2
            and h.FloorMaterial==Enum.Material.DiamondPlate then return end
        if not pad or pad.Parent~=chain or not pad:GetAttribute("BeatIndex") or hit.Normal.Y<.85 then
            s.shoreFoot=nil
            return
        end
        if not last then last={};s.shoreFoot=last end
        last.character,last.at,last.position=c,now,pos
        last.speed,last.airborne=grantedSpeed(h),false
    end
end

return function(sessions)
    local world=workspace:FindFirstChild("ScreamSimulatorWorld")
    local stage=world and world:FindFirstChild("MasterOverworld")
    local chain=stage and stage:FindFirstChild("Astral Chains")
    local observe=chain and crossingRetry(sessions,world,chain,game:GetService("ReplicatedStorage").ScreamRemotes)
    -- Sample after physics, before the Heartbeat-based void rescue. A fast
    -- fall can pass the surface and the rescue threshold in a single tick.
    run.PostSimulation:Connect(function()
        local now=os.clock()
        for player, session in sessions do
            local character = session.character
            if character and player.Character == character and character.Parent then
                local root=character:FindFirstChild("HumanoidRootPart")
                local drowned=check(character,root)
                if observe then observe(session,character,root,drowned,now) end
            end
        end
    end)
end
