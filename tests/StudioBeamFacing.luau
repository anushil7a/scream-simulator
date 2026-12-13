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
local stopSample, pulses = nil, 0
game.ReplicatedStorage:WaitForChild("ScreamRemotes"):WaitForChild("Effect").OnClientEvent:Connect(function(mode, _, id)
    if mode ~= "SustainedBeam" then return end
    pulses += 1
    if pulses % 11 ~= 0 then stopSample = nil; return end
    -- Capture from the eleventh (final) pulse, independent of sample request latency.
    local start = workspace:GetServerTimeNow()
    local model = game.Players:GetPlayerByUserId(id).Character
    local base = Vector3.new(0, 0, -1)
    local age
    repeat
        game:GetService("RunService").PostSimulation:Wait()
        age = workspace:GetServerTimeNow() - start
    until age >= .20
    stopSample = {model, forward(model.Head):Dot(base), forward(model.HumanoidRootPart):Dot(base),
        age, forward(model:FindFirstChild("LowerTorso") or model.Torso):Dot(base)}
end)
probe.OnClientEvent:Connect(function(index, actor, rig, aim, base, ending)
    local model = actor.Character
    if not model or not model:FindFirstChild("Head") or not model:FindFirstChild("HumanoidRootPart")
        or not model:FindFirstChild("Humanoid") or model.Humanoid.RigType.Name ~= rig then return end
    if ending then
        if stopSample and stopSample[1] == model then probe:FireServer(index, table.unpack(stopSample, 2)) end
        return
    end
    local age = 0
    probe:FireServer(index, forward(model.Head):Dot(aim), forward(model.HumanoidRootPart):Dot(base), age, forward(model:FindFirstChild("LowerTorso") or model.Torso):Dot(aim))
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
task.delay(65, finish, "watchdog")
local function exercise()
    local probe = Instance.new("RemoteEvent")
    probe.Name = "FacingSample"
    local index, replies, ready = 0, {}, {}
    probe.OnServerEvent:Connect(function(player, id, head, root, age, torso)
        if id == 0 then ready[player] = true
        elseif id == index and not replies[player] then replies[player] = {head, root, age, torso} end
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
            probe:FireAllClients(index, actor, rig, direction, base, phase == "ended")
            task.wait(.08)
        until (replies[actor] and replies[viewer]) or os.clock() > deadline
        local row = {phase = rig .. " " .. phase}
        table.insert(result.samples, row)
        for role, player in pairs({actor = actor, observer = viewer}) do
            local pair = assert(replies[player], row.phase .. " missing " .. role)
            row[role] = {math.round(pair[1]*1000), math.round(pair[2]*1000), math.round(pair[4]*1000)}
            if phase == "ended" then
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
        task.wait(1.2)
        sample(kind.Name, "neutral", base)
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
    end
end
local ok, err = pcall(exercise)
if ok then finish() else finish(err) end
]==]
server.Parent = game.ServerScriptService
local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "FacingRigQA")
print(result)
return result
