-- Run once in the Edit command bar of a disposable Hall LocalRehearsal.
-- Close without saving. Synthetic accepted effects, no combat or microphone input.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsEdit() and game.GameId == 0 and game.PlaceId == 0)
local scripts = game.StarterPlayer.StarterPlayerScripts
assert(scripts:FindFirstChild("RunAnimation") and not scripts:FindFirstChild("FacingProbe"))
assert(not game.ServerScriptService:FindFirstChild("FacingProbe"))
local client = Instance.new("LocalScript")
client.Name = "FacingProbe"
client.Source = [==[
if not game:GetService("RunService"):IsStudio() or game.GameId ~= 0 or game.PlaceId ~= 0 then return end
local probe = game.ReplicatedStorage:WaitForChild("FacingSample", 30)
if not probe then return end
local function forward(part)
    local v = part.CFrame.LookVector
    return Vector3.new(v.X, 0, v.Z).Unit
end
local run = game:GetService("RunService")

local function measureStride(index, actor, rig, sign, hideFloor)
    local model = actor.Character
    if not model or model.Humanoid.RigType.Name ~= rig then return end
    local root = model.HumanoidRootPart
    local own = actor == game.Players.LocalPlayer
    -- Only the observer loses the runway, only on the return leg. The caster
    -- keeps real ground contact. This simulates a missing streamed surface.
    if not own and hideFloor then
        local pad = workspace:FindFirstChild("StridePad" .. rig)
        if pad then pad:Destroy() end
    end
    local dir = Vector3.xAxis * sign
    if own then
        run:BindToRenderStep("CastMove", Enum.RenderPriority.Input.Value + 2, function()
            model.Humanoid:Move(dir, false)
        end)
    end
    local first = root.Position.X
    local untilMoving = os.clock() + 3
    while sign * (root.Position.X - first) < 3 and os.clock() < untilMoving do
        run.PostSimulation:Wait()
    end
    local foot = model:FindFirstChild("LeftFoot") or model["Left Leg"]
    local other = model:FindFirstChild("RightFoot") or model["Right Leg"]
    local function excursion()
        local low, high, left, right = math.huge, -math.huge, math.huge, -math.huge
        return function(part)
            if not part then return {math.round((high-low)*100), math.round((right-left)*100)} end
            local delta = part.Position - root.Position
            low, high = math.min(low, delta.Z), math.max(high, delta.Z)
            left, right = math.min(left, delta.X), math.max(right, delta.X)
        end
    end
    local trackLeft, trackRight = excursion(), excursion()
    local missingFloorFrames = 0
    local n, head, torso, turn, worst = 0, 0, 0, 0, 1
    local start = os.clock()
    repeat
        run.PostSimulation:Wait()
        if os.clock() - start > .25 then
            if model.Humanoid.FloorMaterial == Enum.Material.Air then
                missingFloorFrames += 1
            end
            trackLeft(foot)
            trackRight(other)
            local h = -forward(model.Head).Z
            head += h
            worst = math.min(worst, h)
            turn += forward(root):Dot(dir)
            torso -= forward(model:FindFirstChild("UpperTorso") or model.Torso).Z
            n += 1
        end
    until os.clock() - start > 1.25
    if own then run:UnbindFromRenderStep("CastMove") end
    local function avg(x) return math.round(1000*x/n) end
    probe:FireServer(index, {n, math.round(sign*(root.Position.X-first)), avg(turn), avg(head), avg(torso), math.round(worst*1000), trackLeft(), trackRight(), missingFloorFrames})
end
local stopSample, pulses, currentRig = nil, 0, nil
game.ReplicatedStorage:WaitForChild("ScreamRemotes"):WaitForChild("Effect").OnClientEvent:Connect(function(mode, _, id)
    if mode ~= "SustainedBeam" then return end
    local character = game.Players:GetPlayerByUserId(id).Character
    if character ~= currentRig then currentRig, pulses = character, 0 end
    pulses += 1
    if pulses ~= 11 then stopSample = nil; return end
    -- Capture from the eleventh (final) pulse, independent of sample request latency.
    local start = workspace:GetServerTimeNow()
    local model = game.Players:GetPlayerByUserId(id).Character
    local base = Vector3.new(0, 0, -1)
    local age
    repeat
        run.PostSimulation:Wait()
        age = workspace:GetServerTimeNow() - start
    until age >= .20
    stopSample = {model, forward(model.Head):Dot(base), forward(model.HumanoidRootPart):Dot(base),
        age, forward(model:FindFirstChild("LowerTorso") or model.Torso):Dot(base)}
end)
probe.OnClientEvent:Connect(function(index, actor, rig, aim, base, ending, phase)
    if type(aim) == "number" then return measureStride(index, actor, rig, aim, base) end
    local model = actor.Character
    if not model or not model:FindFirstChild("Head") or not model:FindFirstChild("HumanoidRootPart")
        or not model:FindFirstChild("Humanoid") or model.Humanoid.RigType.Name ~= rig then return end
    -- Reproduce a late endpoint on the observer only. Keep physics connected
    -- until the replacement has been discovered without its root reference.
    if phase == "replace" and actor ~= game.Players.LocalPlayer and not model:GetAttribute("RootReplaced") then
        model:SetAttribute("RootReplaced", true)
        local root = model.HumanoidRootPart
        for _, joint in model:GetDescendants() do
            local motor = joint:IsA("Motor6D")
            if (motor and joint.Part0 == root) or (joint:IsA("AnimationConstraint")
                and joint.Attachment0 and joint.Attachment0.Parent == root) then
                local key = motor and "Part0" or "Attachment0"
                local replacement = joint:Clone()
                local parent, endpoint = joint.Parent, joint[key]
                replacement[key] = nil
                replacement.Parent = parent
                game:GetService("RunService").PostSimulation:Wait()
                joint[key] = nil
                joint:Destroy()
                replacement[key] = endpoint
                model:SetAttribute("ReplacementKind", replacement.ClassName)
                break
            end
        end
    end
    if phase == "replace" and actor ~= game.Players.LocalPlayer and not model:GetAttribute("ReplacementKind") then return end
    if ending then
        if stopSample and stopSample[1] == model then probe:FireServer(index, table.unpack(stopSample, 2)) end
        return
    end
    local root = model.HumanoidRootPart
    local age = 0
    probe:FireServer(index, forward(model.Head):Dot(aim), forward(model.HumanoidRootPart):Dot(base), age, forward(model:FindFirstChild("LowerTorso") or model.Torso):Dot(aim),
        root.Anchored and math.abs(root.AssemblyLinearVelocity.X) or 0, model:GetAttribute("ReplacementKind"))
end)
probe:FireServer(0)
]==]
client.Parent = scripts
local server = Instance.new("Script")
server.Name = "FacingProbe"
server.Source = [==[
if not game:GetService("RunService"):IsStudio() or game.GameId ~= 0 or game.PlaceId ~= 0 then return end
local test = game:GetService("StudioTestService")
if test:GetTestArgs() ~= "FacingRigQA" then return end
-- Each row reports head, root, torso dot products x1000 and (on stop) pulse age in ms.
local result = {ok = true, samples = {}}
local done = false
local function finish(reason)
    if done then return end
    done = true
    if reason then result.ok = false; result.error = tostring(reason) end
    test:EndTest(game:GetService("HttpService"):JSONEncode(result))
end
task.delay(105, finish, "watchdog")
local function exercise()
    local probe = Instance.new("RemoteEvent")
    probe.Name = "FacingSample"
    local index, replies, ready = 0, {}, {}
    probe.OnServerEvent:Connect(function(player, id, head, root, age, torso, speed, replacement)
        if id == 0 then ready[player] = true
        elseif id == index and not replies[player] then replies[player] = type(head) == "table" and head or {head, root, age, torso, speed, replacement} end
    end)
    probe.Parent = game.ReplicatedStorage
    local fx = game.ReplicatedStorage:WaitForChild("ScreamRemotes"):WaitForChild("Effect")
    local actor, viewer
    repeat
        task.wait(.1)
        actor, viewer = table.unpack(game.Players:GetPlayers())
    until actor and viewer and ready[actor] and ready[viewer] and actor.Character and viewer.Character
    local base = Vector3.new(0, 0, -1)
    local start = viewer.Character:WaitForChild("HumanoidRootPart").Position + base * 8
    local function sample(rig, phase, direction)
        index += 1
        replies = {}
        local deadline = os.clock() + 3
        repeat
            probe:FireAllClients(index, actor, rig, direction, base, phase == "ended", phase)
            task.wait(.08)
        until (replies[actor] and replies[viewer]) or os.clock() > deadline
        local row = {phase = rig .. " " .. phase}
        table.insert(result.samples, row)
        for role, player in pairs({actor = actor, observer = viewer}) do
            local pair = assert(replies[player], row.phase .. " missing " .. role)
            row[role] = {math.round(pair[1]*1000), math.round(pair[2]*1000), math.round(pair[4]*1000)}
            if phase == "replace" then
                if player == viewer then
                    row[role][4] = assert(pair[6], "observer missed replacement")
                else
                    assert(not pair[6], "actor changed")
                end
            elseif phase == "SustainedBeam" or phase == "TestBeam" then
                row[role][4] = math.round(pair[5]) -- anchored horizontal speed, studs/s
                if pair[5] < 10 then result.ok = false end
            elseif phase == "ended" then
                row[role][4] = math.round(pair[3]*1000)
                if not (pair[3] > 0 and pair[3] < .49) then result.ok = false end
            end
            if not (pair[1] > .94 and pair[2] > .99 and pair[4] > .94) then result.ok = false end
        end
    end
    for _, kind in ipairs({Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6}) do
        local model = actor.Character
        if model:WaitForChild("Humanoid").RigType ~= kind then
            local old = model
            model = game.Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), kind)
            model.Name = actor.Name
            model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
            model.Parent = workspace
            actor.Character = model
            old:Destroy()
        end
        local root = model:WaitForChild("HumanoidRootPart")
        root.Anchored = true
        root.CFrame = CFrame.new(start)
        root.AssemblyLinearVelocity = Vector3.new(16,0,0)
        task.wait(1.2)
        sample(kind.Name, "neutral", base)
        sample(kind.Name, "replace", base)
        for seq, mode in ipairs({"SustainedBeam", "TestBeam"}) do
            local dir = Vector3.xAxis * (seq == 1 and 1 or -1)
            actor:SetAttribute("SustainedActive", seq == 1)
            for _ = 1, 10 do
                fx:FireAllClients(mode, model.Head.Position, actor.UserId, Color3.new(1,1,0), dir, 18, 1, nil, 1, seq)
                task.wait(.1)
            end
            sample(kind.Name, mode, dir)
            actor:SetAttribute("SustainedActive", false)
            if seq == 1 then
                -- Refresh immediately before stopping so the sample round trip cannot eat the expiry window.
                fx:FireAllClients(mode, model.Head.Position, actor.UserId, Color3.new(1,1,0), dir, 18, 1, nil, 1, seq)
                fx:FireAllClients(mode .. "End", nil, actor.UserId, seq)
            end
            task.wait(seq == 1 and .12 or 1)
            sample(kind.Name, seq == 1 and "ended" or "expired", base)
        end
        -- Clear runway for real Humanoid travel. Warm up the replicated gait before measuring.
        local pad = Instance.new("Part")
        pad.Name = "StridePad" .. kind.Name
        pad.Anchored = true
        pad.Size = Vector3.new(124, 1, 24)
        pad.Position = start + Vector3.yAxis * 38
        pad.Parent = workspace
        task.wait(1)
        root.CFrame = CFrame.new(pad.Position + Vector3.yAxis * 4)
        root.AssemblyLinearVelocity = Vector3.zero
        root.Anchored = false
        root:SetNetworkOwner(actor)
        task.wait(3)
        index += 1
        replies = {}
        probe:FireAllClients(index, actor, kind.Name, 1)
        local warmup = os.clock() + 6
        repeat task.wait(.1) until (replies[actor] and replies[viewer]) or os.clock() > warmup
        assert(replies[actor] and replies[viewer], "stride warmup failed")
        for _, player in ipairs({actor, viewer}) do
            local m = replies[player]
            assert(m[2] >= 10 and m[3] > 850 and math.abs(m[4]) < 450, "uncast travel or facing changed")
        end
        actor:SetAttribute("SustainedActive", true)
        for _, sign in ipairs({-1,1}) do
            index += 1
            replies = {}
            local deadline = os.clock() + 6
            probe:FireAllClients(index, actor, kind.Name, sign, sign == 1)
            repeat
                fx:FireAllClients("SustainedBeam", model.Head.Position, actor.UserId, Color3.new(1,1,0), base, 18, 1, nil, 1, 1)
                task.wait(.1)
            until (replies[actor] and replies[viewer]) or os.clock() > deadline
            -- Frames, travel (studs), root/head/upper torso alignment and worst head (x1000),
            -- then left and right foot excursion along beam and travel axes (hundredths of a stud).
            local row = {phase = kind.Name .. " stride " .. sign}
            table.insert(result.samples, row)
            for role, player in pairs({actor = actor, observer = viewer}) do
                local m = assert(replies[player], row.phase .. " missing " .. role)
                row[role] = m
                if not (m[1] >= 10 and m[2] >= 10 and m[3] > 850 and m[4] > 940 and m[5] > 940) then result.ok = false end
                -- Require direct evidence the observer exercised the missing-floor case.
                if sign == 1 and ((player == viewer and m[9] < m[1] / 2) or (player == actor and m[9] > 0)) then result.ok = false end
                for i = 7, 8 do
                    if not (m[i][2] > 90 and m[i][2] > m[i][1]) then result.ok = false end
                end
            end
        end
        actor:SetAttribute("SustainedActive", false)
        fx:FireAllClients("SustainedBeamEnd", nil, actor.UserId, 1)
        pad:Destroy()
    end
end
local ok, err = pcall(exercise)
if ok then finish() else finish(err) end
]==]
server.Parent = game.ServerScriptService
local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "FacingRigQA")
print(result)
return result
