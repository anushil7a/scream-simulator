-- Execute in Client after StudioBossMatrix.server.luau reports ready.
-- Real Test Beam controls and server cooldowns, synthetic aim and power.
-- No microphone, input-device, payout or shared-server claims. Keep Studio focused.
-- Poll in Client with: return game.Players.LocalPlayer.PlayerGui.BossMatrix:GetAttributes()
-- Export in Client with: return game.Players.LocalPlayer.PlayerGui.BossMatrix.Value
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local players=game:GetService("Players")
local player=players.LocalPlayer
local gui=player.PlayerGui
assert(#players:GetPlayers()==1 and not gui:FindFirstChild("BossMatrix"))
assert(player:GetAttribute("MatrixServer")=="ready" and player:GetAttribute("MatrixStage")==0)
local http=game:GetService("HttpService")
local storage=game:GetService("ReplicatedStorage")
local remotes=storage.ScreamRemotes
local action=remotes.Action
local catalog=require(storage.Shared.BossCatalog).Entries
assert(#catalog==7)
local report=Instance.new("StringValue")
report.Name="BossMatrix"
report:SetAttribute("status","running")
report.Parent=gui
local camera=workspace.CurrentCamera
local priorType,priorPose=camera.CameraType,camera.CFrame
local results={}
local counters={cases=0,continuous=0,hpMatched=0,deltasMatched=0,barUpdated=0,numberShown=0,testOnly=0,passed=0}
local state,active
local stateConnection=remotes.State.OnClientEvent:Connect(function(packet) state=packet end)
local effectConnection=remotes.Effect.OnClientEvent:Connect(function(kind,subject,id,_,who,_,_,_,level)
    if not active then return end
    if kind=="TestBeam" and id==player.UserId then
        active.frames+=1
        if level~=active.level then active.wrongLevel=true end
    elseif kind=="DamageNumber" and subject and subject.Name==active.id and who==player.Character then
        active.numbers+=1
        active.total+=id
    end
end)
local function waitFor(message,predicate,limit)
    local start=os.clock()
    while not predicate() do
        local status=player:GetAttribute("MatrixServer")
        assert(status=="ready" or status=="done",status)
        assert(os.clock()-start<(limit or 10),message)
        task.wait(.05)
    end
end
local function now() return workspace:GetServerTimeNow() end
local function barRatio(core)
    local board=core:FindFirstChild("BossNameplate")
    local row=board and board:FindFirstChild("LocalBossHealth")
    local track=row and row:FindFirstChild("Track")
    local fill=track and track:FindFirstChild("Fill")
    return row and row.Visible and fill and fill.Size.X.Scale or -1
end
local function shownNumber()
    local layer=gui:FindFirstChild("CombatNumbers",true)
    if layer and layer.Visible and layer.Parent.Enabled then
        for _,label in layer:GetChildren() do
            if label.Name=="DamageDealt" and label.Visible and label.TextTransparency<1 then
                return tonumber(label.Text)
            end
        end
    end
end
local ready=0
local function test(spec,level,tier)
    local index=#results+1
    report:SetAttribute("current",spec.id.." / level "..level)
    action:FireServer("DevCommand","Heal")
    waitFor("No stage acknowledgment",function() return player:GetAttribute("MatrixStage")==index end)
    local home=Vector3.new(spec.x,spec.y or 0,spec.z)
    local boss,core
    waitFor("Ring did not stream",function()
        local world=workspace:FindFirstChild("ScreamSimulatorWorld")
        local folder=world and world:FindFirstChild("BossEncounters")
        boss=folder and folder:FindFirstChild(spec.id)
        core=boss and boss:FindFirstChild("Core")
        return core and (player.Character:GetPivot().Position-home).Magnitude<spec.radius
    end,16)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(home+Vector3.new(4,9,31),home+Vector3.new(0,spec.aimHeight,0))
    task.wait(.3)
    waitFor("Cooldown or protection did not clear",function()
        return now()>=math.max(ready,player:GetAttribute("SustainedReadyAt") or 0,
            player:GetAttribute("ProtectionEnds") or 0,state and state.testBeamReadyAt or 0)+.19
    end,20)
    assert(state and state.testSession and state.testBeamAvailable and state.level==level,"Invalid test state")
    local row={index=index,tier=tier,level=level,id=spec.id,frames=0,total=0,numbers=0}
    row.before=boss:GetAttribute("BossHealth")
    local beforeCoins,beforeXP=state.coins,state.xp
    active=row
    local started=os.clock()
    repeat
        action:FireServer(row.sent and "TestBeamPulse" or "TestBeamBegin",{power=100,aim=core.Position})
        row.sent=true
        task.wait(.14)
    until os.clock()-started>=1.02
    action:FireServer("TestBeamStop")
    ready=now()+5
    local server
    waitFor("Missing server measurement",function()
        local raw=player:GetAttribute("MatrixObservation")
        server=raw and http:JSONDecode(raw)
        return server and server.index==index
    end)
    task.wait(.16)
    active=nil
    row.sent=nil
    row.server=server
    row.after=boss:GetAttribute("BossHealth")
    row.fill=barRatio(core)
    row.label=shownNumber()
    local delta=server.before-server.after
    local criteria={
        continuous=delta>0 and #server.changes>=2 and server.pulses>=2 and row.frames>=2,
        hpMatched=row.before==server.before and row.after==server.after and server.before==spec.health,
        deltasMatched=row.numbers>=2 and math.abs(row.total-delta)<.001,
        barUpdated=delta>0 and math.abs(row.fill-server.after/spec.health)<.001,
        numberShown=delta>0 and row.label==math.floor(delta+.5),
        testOnly=state.coins==beforeCoins and state.xp==beforeXP and state.testSession==true,
    }
    row.passed=server.id==spec.id and server.level==level and not row.wrongLevel
    for key,ok in criteria do
        if ok then counters[key]+=1 else row.passed=false end
    end
    if row.passed then counters.passed+=1 end
    table.insert(results,row)
    report.Value=http:JSONEncode(results)
    counters.cases=index
    for key,value in counters do report:SetAttribute(key,value) end
end
task.spawn(function()
    local ok,err=pcall(function()
        for tier=0,10 do
            local level=math.min(1+tier*10,100)
            local command=tier==0 and "LevelOne" or tier==10 and "MaxLevel" or "AddLevels"
            action:FireServer("DevCommand",command)
            waitFor("Level change unconfirmed",function()
                return state and state.testSession and state.level==level and player:GetAttribute("ScreamLevel")==level
            end)
            -- One entire roster per tier. A revisit takes more than the normal
            -- 20-second encounter reset. No health or cooldown is edited.
            for _,spec in catalog do test(spec,level,math.max(1,tier*10)) end
        end
    end)
    if active then action:FireServer("TestBeamStop") end
    effectConnection:Disconnect()
    stateConnection:Disconnect()
    camera.CFrame=priorPose
    camera.CameraType=priorType
    if not ok then report:SetAttribute("error",tostring(err)) end
    report:SetAttribute("status",not ok and "error" or counters.passed==77 and "passed" or "inspect")
end)
return "Started 77 Test Beam casts. Keep Studio focused and poll PlayerGui.BossMatrix attributes."
