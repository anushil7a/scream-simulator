-- Execute once in Client in a fresh solo Overworld playtest, or after the
-- matrix server finishes. Uses the local player's normal network ownership.
-- Real Test Beam and boss HP. Synthetic aim and positioning, no voice input.
-- Poll: return game.Players.LocalPlayer.PlayerGui.BossDefeat:GetAttributes()
-- Export: return game.Players.LocalPlayer.PlayerGui.BossDefeat.Value
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local players=game:GetService("Players")
local player=players.LocalPlayer
local gui=player.PlayerGui
local server=player:GetAttribute("MatrixServer")
assert((not server or server=="done") and #players:GetPlayers()==1 and not gui:FindFirstChild("BossDefeat"))
local http=game:GetService("HttpService")
local storage=game:GetService("ReplicatedStorage")
local remotes=storage.ScreamRemotes
local action=remotes.Action
local catalog=require(storage.Shared.BossCatalog)
assert(#catalog.Entries==7 and remotes:GetAttribute("TestToolsAvailable")==true)
assert(workspace.ScreamSimulatorWorld:FindFirstChild("BossEncounters"),"Use the local Overworld")
local character=assert(player.Character)
local root=character.HumanoidRootPart
local camera=workspace.CurrentCamera
local oldPose,oldType=camera.CFrame,camera.CameraType
local report=Instance.new("StringValue")
report.Name="BossDefeat"
report:SetAttribute("status","running")
report.Parent=gui
local state,current
local readyAt=0
local function now() return workspace:GetServerTimeNow() end
local function waitFor(reason,check,seconds)
    local limit=os.clock()+seconds
    while not check() do
        assert(os.clock()<limit,reason)
        task.wait(.06)
    end
end
local stateConnection=remotes.State.OnClientEvent:Connect(function(packet) state=packet end)
local connection=remotes.Effect.OnClientEvent:Connect(function(kind,subject,id,_,who,_,_,_,level)
    if not current then return end
    if kind=="TestBeam" and id==player.UserId then
        current.frames+=1
        if level~=100 then current.wrongLevel=true end
    elseif kind=="DamageNumber" and subject and subject.Name==current.id and who==character then
        current.numbers+=1
        current.damage+=id
    elseif kind=="TestBeamEnd" and id==player.UserId then
        current.ended=true
    end
end)
local rows={}
local passed=0
local function approach(spec,center)
    if workspace.StreamingEnabled then player:RequestStreamAroundAsync(center,6) end
    local world=workspace.ScreamSimulatorWorld
    local boss=assert(world.BossEncounters:WaitForChild(spec.id,8),"Boss failed to stream")
    assert(boss:WaitForChild("Core",5),"Missing boss core")
    local function fullHealth() return boss:GetAttribute("BossHealth")==spec.health end
    waitFor("Start from full HP on a fresh world",fullHealth,catalog.ResetAfter+2)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(center+Vector3.new(5,10,32),center+Vector3.yAxis*spec.aimHeight)
    return boss
end
local function cast(boss,spec,center)
    waitFor("Cooldown did not clear",function()
        return now()>math.max(readyAt,player:GetAttribute("ProtectionEnds") or 0,
            player:GetAttribute("SustainedReadyAt") or 0,state.testBeamReadyAt or 0)+.2
    end,18)
    assert(player.Character==character and not root.Anchored and #players:GetPlayers()==1)
    action:FireServer("DevCommand","Heal")
    local start=center+Vector3.new(0,4,17)
    character:PivotTo(CFrame.lookAt(start,start-Vector3.zAxis))
    root.AssemblyLinearVelocity=Vector3.zero
    task.wait(.45)
    assert((root.Position-center).Magnitude<spec.radius,"Avatar outside engagement ring")
    assert(state.testSession and state.testBeamAvailable and state.level==100)
    current={id=spec.id,before=boss:GetAttribute("BossHealth"),frames=0,numbers=0,damage=0}
    local started=os.clock()
    action:FireServer("TestBeamBegin",{power=100,aim=boss.Core.Position})
    while os.clock()-started<4.03 and boss:GetAttribute("BossHealth")>0 do
        task.wait(.13)
        if os.clock()-started<4 and boss:GetAttribute("BossHealth")>0 then
            action:FireServer("TestBeamPulse",{power=100,aim=boss.Core.Position})
        end
    end
    action:FireServer("TestBeamStop")
    readyAt=now()+5
    task.wait(.35)
    local shot=current
    current=nil
    shot.after=boss:GetAttribute("BossHealth")
    shot.passed=shot.ended==true and not shot.wrongLevel and shot.frames>0 and shot.numbers>0
        and shot.damage==shot.before-shot.after and shot.after<shot.before
    return shot
end
local function exercise()
    action:FireServer("DevCommand","MaxLevel")
    waitFor("Level 100 not acknowledged",function()
        return state and state.testSession and state.level==100 and player:GetAttribute("ScreamLevel")==100
    end,8)
    local coins,xp=state.coins,state.xp
    for _,spec in catalog.Entries do
        report:SetAttribute("current",spec.id)
        local center=Vector3.new(spec.x,spec.y or 0,spec.z)
        local boss=approach(spec,center)
        local row={id=spec.id,hp=spec.health,shots={},damage=0,passed=true}
        table.insert(rows,row)
        for n=1,7 do
            report:SetAttribute("cast",n)
            local shot=cast(boss,spec,center)
            row.damage+=shot.damage
            row.passed=row.passed and shot.passed
            table.insert(row.shots,shot)
            report.Value=http:JSONEncode(rows)
            if shot.after==0 or shot.damage==0 then break end
        end
        row.phase=boss:GetAttribute("BossState")
        row.hpLeft=boss:GetAttribute("BossHealth")
        row.respawnIn=(boss:GetAttribute("BossRespawnAt") or 0)-now()
        local board=boss.Core:FindFirstChild("BossNameplate")
        local status=board and board:FindFirstChild("LocalBossStatus")
        local bar=board and board:FindFirstChild("LocalBossHealth")
        row.countdown=status and status.Visible and status.Text or ""
        row.barHidden=bar~=nil and not bar.Visible
        row.testOnly=state.testSession==true and state.coins==coins and state.xp==xp
        row.passed=row.passed and row.phase=="Defeated" and row.hpLeft==0 and row.damage==row.hp
            and row.respawnIn>0 and row.respawnIn<=catalog.Respawn+.5
            and row.barHidden and row.countdown~="" and row.testOnly
        if row.passed then passed+=1 end
        report:SetAttribute("passed",passed)
        report:SetAttribute("cases",#rows)
        report.Value=http:JSONEncode(rows)
    end
end
task.spawn(function()
    local ok,err=pcall(exercise)
    if current then action:FireServer("TestBeamStop") end
    connection:Disconnect()
    stateConnection:Disconnect()
    camera.CFrame=oldPose
    camera.CameraType=oldType
    if not ok then report:SetAttribute("error",tostring(err)) end
    report:SetAttribute("status",not ok and "error" or passed==7 and "passed" or "inspect")
end)
return "Started seven level-100 Test Beam defeats. Poll PlayerGui.BossDefeat."
