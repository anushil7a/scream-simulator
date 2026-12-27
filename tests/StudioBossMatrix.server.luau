-- Execute in the Server data model of one fresh, solo zero-ID Overworld playtest.
-- Then run StudioBossMatrix.client.luau in Client. Stop Play to discard the run.
-- No new remotes, modules, developer permissions, saves or combat state mutations.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local players=game:GetService("Players")
local storage=game:GetService("ReplicatedStorage")
local http=game:GetService("HttpService")
local world=workspace.ScreamSimulatorWorld
assert(world:FindFirstChild("MasterOverworld") and #players:GetPlayers()==1)
local player=players:GetPlayers()[1]
-- Standalone server probes can read the private mirrored HP. Only the client
-- reparents this folder into the world. Reject a room swap mid-observation.
local delivery=assert(player:WaitForChild("PlayerGui",10):WaitForChild("BossDelivery",10),"Missing solo boss delivery")
local encounters=assert(delivery:WaitForChild("BossEncounters",10),"Missing private encounters")
local function validDelivery()
    return delivery.Parent==player.PlayerGui and encounters.Parent==delivery and player:GetAttribute("PartySize")==1
end
assert(validDelivery(),"Use a fresh solo room")
local character=assert(player.Character)
local root=character.HumanoidRootPart
local humanoid=character.Humanoid
local home=character:GetPivot()
local catalog=require(storage.Shared.BossCatalog).Entries
assert(#catalog==7 and storage.ScreamRemotes:GetAttribute("TestToolsAvailable")==true)
assert(not player:GetAttribute("MatrixStage"),"Use a fresh playtest for each run")
local startTime=os.clock()
local active,connection,observer
local index=0
local function stop(reason)
    if observer then observer:Disconnect() end
    if connection then connection:Disconnect() end
    player:SetAttribute("MatrixServer",reason)
    if character.Parent and player.Character==character and root.Parent then
        character:PivotTo(home)
        root.AssemblyLinearVelocity=Vector3.zero
    end
end
local function stage()
    assert(player.Character==character and #players:GetPlayers()==1 and not root.Anchored and humanoid.Health>0)
    index+=1
    local spec=catalog[(index-1)%#catalog+1]
    -- Same clear, close-range approach for each tier. The map may move the ring.
    local ground=Vector3.new(spec.x,spec.y or 0,spec.z+17)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={character}
    params.RespectCanCollide=true
    local floor=workspace:Raycast(ground+Vector3.yAxis*4,-Vector3.yAxis*8,params)
    assert(floor and math.abs(floor.Position.Y-ground.Y)<2,"Check floor at "..spec.id)
    local leg=character:FindFirstChild("Left Leg")
    local height=humanoid.HipHeight+root.Size.Y*.5
    if humanoid.RigType==Enum.HumanoidRigType.R6 then height+=leg and leg.Size.Y or 2 end
    local start=floor.Position+Vector3.yAxis*(height+.05)
    character:PivotTo(CFrame.lookAt(start,start-Vector3.zAxis))
    root.AssemblyLinearVelocity=Vector3.zero
    active={index=index,id=spec.id,pulses=0,changes={}}
    player:SetAttribute("MatrixStage",index)
end
local function observe(p,verb,arg)
    if p~=player then return end
    if not active then
        -- The client uses the real developer Heal once per case. The player
        -- cannot choose a position or supply any data to the test observer.
        if verb=="DevCommand" and arg=="Heal" then stage() end
        return
    end
    local row=active
    assert(validDelivery(),"Boss room changed during matrix")
    local boss=assert(encounters:FindFirstChild(row.id),"Missing private boss "..row.id)
    if verb=="TestBeamBegin" and not row.before then
        row.level=player:GetAttribute("ScreamLevel")
        row.before=assert(boss:GetAttribute("BossHealth"),"Missing server HP")
        row.range=math.round((boss.Core.Position-character.Head.Position).Magnitude*100)/100
        row.began=os.clock()-startTime
        observer=boss:GetAttributeChangedSignal("BossHealth"):Connect(function()
            table.insert(row.changes,boss:GetAttribute("BossHealth"))
        end)
    elseif verb=="TestBeamPulse" and row.before then
        row.pulses+=1
    elseif verb=="TestBeamStop" and row.before and not row.stopped then
        row.stopped=os.clock()-startTime
        task.delay(.12,function()
            if active~=row then return end
            if not validDelivery() or boss.Parent~=encounters then stop("Lost boss delivery before final HP");return end
            observer:Disconnect()
            row.after=boss:GetAttribute("BossHealth")
            player:SetAttribute("MatrixObservation",http:JSONEncode(row))
            active=nil
            if index==#catalog*11 then
                connection:Disconnect()
                task.delay(1,function() stop("done") end)
            end
        end)
    end
end
connection=storage.ScreamRemotes.Action.OnServerEvent:Connect(function(...)
    local ok,err=pcall(observe,...)
    if not ok then stop(tostring(err)) end
end)
player:SetAttribute("MatrixStage",0)
player:SetAttribute("MatrixServer","ready")
task.delay(900,function()
    if connection.Connected then stop("watchdog expired") end
end)
return "Server ready. Run the Client harness with Studio focused. No manual test inputs during the run."
