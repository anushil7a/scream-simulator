-- Run once in Edit on a disposable MasterOverworld LocalRehearsal. Close without saving.
-- Synthetic contributions, real boss simulation, replicated markers, HUD and damage.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsEdit() and game.GameId == 0 and game.PlaceId == 0)
assert(workspace:GetAttribute("LocalSustainedPrototype"))
local bootstrap = game.ServerScriptService.Bootstrap
local scripts = game.StarterPlayer.StarterPlayerScripts
assert(not scripts:FindFirstChild("BossSwapProbe") and not bootstrap.Source:find("BossSwapProbe"))
local client = Instance.new("LocalScript")
client.Name = "BossSwapProbe"
client.Source = [==[
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end
local player = game.Players.LocalPlayer
local event = game.ReplicatedStorage:WaitForChild("BossSwapProbe", 45)
local zone
repeat
    task.wait(.1)
    zone = player.PlayerGui:FindFirstChild("ZoneStatus", true)
until zone and zone:FindFirstChild("StrikeClock") and player.Character
event.OnClientEvent:Connect(function(round, serial)
    local bar = zone.StrikeClock
    local frames, shown, first, last, personal, matched = 0, 0, 0, 0, 0, 0
    local untilAt = os.clock() + .75
    repeat
        game:GetService("RunService").RenderStepped:Wait()
        local world = workspace:FindFirstChild("ScreamSimulatorWorld")
        local folder = world and world:FindFirstChild("BossEncounters")
        local boss = folder and folder:FindFirstChild("golem")
        local warning = boss and boss:FindFirstChild("DodgeWarning")
        if warning and boss:GetAttribute("BossSwapReady") and warning:GetAttribute("BossAttackSerial") == serial and zone.Visible and zone.Parent.Enabled then
            frames += 1
            local hint = player:GetAttribute("BossCombatHintSource") == "golem"
            if hint then personal += 1 end
            if bar.Visible then shown += 1 end
            if hint and bar.Visible and zone.Text == "Clear both lines" and boss:GetAttribute("BossAttackSerial") == serial then
                matched += 1
                last = bar.AbsoluteSize.X
                if matched == 1 then first = last end
            end
        end
    until os.clock() >= untilAt
    event:FireServer(round, {frames, shown, first, last, personal, zone.Text, matched})
end)
event:FireServer(0)
local deadline = os.clock() + 30
repeat
    local world = workspace:FindFirstChild("ScreamSimulatorWorld")
    local folder = world and world:FindFirstChild("BossEncounters")
    local boss = folder and folder:FindFirstChild("golem")
    if player:GetAttribute("PartySize")==2 and boss and boss:GetAttribute("BossSwapReady") then
        event:FireServer(-1)
        break
    end
    task.wait(.05)
until os.clock()>=deadline
]==]
local originalSource = bootstrap.Source
local addition = [==[

do
    local test = game:GetService("StudioTestService")
    assert(localFixture and game.PlaceId == 0 and game.GameId == 0 and test:GetTestArgs() == "BossSwapQA")
    local rows, done = {}, false
    local function finish(err)
        if done then return end
        done = true
        test:EndTest(game:GetService("HttpService"):JSONEncode({rows=rows, error=err, ok=err==nil}))
    end
    task.delay(55, finish, "watchdog")
    local function exercise()
        local event = Instance.new("RemoteEvent")
        event.Name = "BossSwapProbe"
        local ready, mounted, replies, round = {}, {}, {}, 0
        event.OnServerEvent:Connect(function(p, id, sample)
            if id == 0 then ready[p] = true
            elseif id == -1 then mounted[p] = true
            elseif id == round then replies[p] = sample end
        end)
        event.Parent = ReplicatedStorage
        local a, b
        repeat
            task.wait(.1)
            a, b = table.unpack(Players:GetPlayers())
        until a and b and ready[a] and ready[b] and sessions[a] and sessions[b] and parts(a) and parts(b)
        assert(#Players:GetPlayers()==2 and not sessions[a].canSave and not sessions[b].canSave)
        -- Invoke the normal party handler with its server-issued invite ID. Respect
        -- the same action throttle as the party panel's initial Sync request.
        assert(bosses:List(a)~=bosses:List(b),"Expected separate solo rooms")
        repeat task.wait() until os.clock()>=math.max(bosses.nextAction[a] or 0,bosses.nextAction[b] or 0)
        bosses:Handle(a,"invite",b.UserId)
        local invite=assert(bosses.roster:View(b,workspace:GetServerTimeNow()).incoming[1],"Invite rejected")
        assert(invite.userId==a.UserId,"Unexpected party invitation")
        bosses:Handle(b,"accept",invite.id)
        local joint=bosses:List(a)
        assert(joint==bosses:List(b) and sessions[a].grouped and sessions[b].grouped,"Party acceptance failed")
        local boss
        for _, candidate in joint do
            if candidate.spec.id == "golem" then boss = candidate end
        end
        assert(boss and boss.views[a] and boss.views[b] and boss.views[a]~=boss.views[b],"Missing private Golem views")
        for _,p in {a,b} do boss.views[p]:SetAttribute("BossSwapReady",true) end
        repeat task.wait(.05) until mounted[a] and mounted[b]
        local patterns = require(ReplicatedStorage.Shared.BossPatterns)
        local function place(p, offset)
            local c, root, h = parts(p)
            local s = sessions[p]
            assert(not s.canSave and not s.flight)
            s.data.level = boss.spec.level
            s.protectedUntil = 0
            s.nextHeal = os.clock() + 50
            h.MaxHealth = Config.HealthForLevel(s.data.level)
            h.Health = h.MaxHealth
            root.Anchored = true
            root.CFrame = CFrame.new(boss.center + Vector3.new(offset, 4, 21 + offset))
            return root, h
        end
        local ra, ha = place(a, -1.25)
        local rb, hb = place(b, 1.25)
        task.wait(2)
        boss.nextAttack = os.clock() + .5
        assert(bosses:Hit(boss, a, 1, os.clock()) == 1)
        local original = ra.CFrame
        for i = 1, 2 do
            round = i
            replies = {}
            repeat task.wait() until boss.strike
            local strike = boss.strike
            assert(strike.style == "FaultLine")
            if i == 1 then
                assert(bosses:Hit(boss, b, 1, os.clock()) == 1)
            else
                ra.CFrame = original
            end
            local actor, other = a, b
            local active, late = ha, hb
            if i == 2 then actor, other, active, late = b, a, hb, ha end
            local hp, safe = active.Health, late.Health
            for _, root in {ra, rb} do
                local d = root.Position - boss.center
                assert(patterns.Hits(strike, d.X, d.Z), "Missed shared lane")
            end
            task.wait(.45)
            event:FireAllClients(i, strike.serial)
            repeat task.wait() until boss.model:GetAttribute("BossAttackImpactSerial") == strike.serial
            task.wait(.2)
            local x, y = replies[actor], replies[other]
            table.insert(rows, {x, y, hp-active.Health, safe-late.Health})
            assert(x and y and x[1]>=3 and y[1]>=3, "Missing replicated warning or HUD")
            assert(x[7]>=3 and x[3]>x[4] and x[4]>0, "Target lost personal warning")
            assert(y[2]==0 and y[5]==0 and y[6]=="PARTY • PvE ONLY", "Bystander inherited warning")
            assert(hp-active.Health==boss.spec.damage and late.Health==safe, "Wrong damage recipient")
            if i == 1 then ra.CFrame = original + Vector3.new(0, 0, 28) end
        end
    end
    local ok, err = pcall(exercise)
    if ok then finish() else finish(tostring(err)) end
end
]==]
local injected = originalSource .. addition
local ok, result = pcall(function()
    bootstrap.Source = injected
    client.Parent = scripts
    return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "BossSwapQA")
end)
client:Destroy()
if bootstrap.Source == injected then bootstrap.Source = originalSource end
assert(ok, tostring(result))
local report = game:GetService("HttpService"):JSONDecode(result)
assert(report.ok and #report.rows == 2, result)
return result
