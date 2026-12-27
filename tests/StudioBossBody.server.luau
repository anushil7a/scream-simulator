-- Server first, then StudioBossBody.client.luau in the same fresh solo rehearsal.
-- Observe Test Beam inputs and the server's private HP mirror without combat hooks.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local players=game:GetService("Players")
local storage=game:GetService("ReplicatedStorage")
local json=game:GetService("HttpService")
local world=workspace.ScreamSimulatorWorld
local entries=require(storage.Shared.BossCatalog).Entries
assert(#entries==7 and world:FindFirstChild("MasterOverworld") and #players:GetPlayers()==1)
local p=players:GetPlayers()[1]
local delivery=assert(p:WaitForChild("PlayerGui",10):WaitForChild("BossDelivery",10),"Missing solo boss delivery")
local encounters=assert(delivery:WaitForChild("BossEncounters",10),"Missing private encounters")
local function validDelivery()
    return delivery.Parent==p.PlayerGui and encounters.Parent==delivery and p:GetAttribute("PartySize")==1
end
assert(validDelivery(),"Use a fresh solo room")
local char=p.Character
local root,hum=char.HumanoidRootPart,char.Humanoid
local home=char:GetPivot()
assert(not p:GetAttribute("BodyServer") and storage.ScreamRemotes:GetAttribute("TestToolsAvailable"))
local case,connection,watch,latest
local index=0
-- Visit every other boss before returning. Each boss must reset naturally.
local regions={{2,3,4,5},{1,6,7}}
local function finish(reason)
    if watch then watch:Disconnect() end
    connection:Disconnect()
    p:SetAttribute("BodyServer",reason)
    if p.Character==char and char.Parent and root.Parent then
        char:PivotTo(home)
        root.AssemblyLinearVelocity=Vector3.zero
    end
end
local function stage()
    assert(p.Character==char and hum.Health>0 and not root.Anchored and #players:GetPlayers()==1)
    index+=1
    local spec=entries[(index-1)%#entries+1]
    local pass=math.ceil(index/#entries)
    local pos=Vector3.new(spec.x,spec.y or 0,spec.z+17)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={char}
    params.RespectCanCollide=true
    local hit=workspace:Raycast(pos+Vector3.yAxis*4,-Vector3.yAxis*8,params)
    assert(hit and math.abs(hit.Position.Y-pos.Y)<2,"No clear floor near "..spec.id)
    local height=hum.HipHeight+root.Size.Y/2+.05
    if hum.RigType==Enum.HumanoidRigType.R6 then height+=char["Left Leg"].Size.Y end
    local start=hit.Position+Vector3.yAxis*height
    char:PivotTo(CFrame.lookAt(start,start-Vector3.zAxis))
    root.AssemblyLinearVelocity=Vector3.zero
    case={id=spec.id,index=index,pass=pass,slots={}}
    latest=nil
    p:SetAttribute("BodyStage",index)
end
local function observe(player,verb,arg)
    if player~=p then return end
    if not case then
        if verb=="DevCommand" and arg=="Heal" then stage() end
        return
    end
    local row=case
    assert(validDelivery(),"Boss room changed during body test")
    local boss=assert(encounters:FindFirstChild(row.id),"Missing private boss "..row.id)
    local now=os.clock()
    if verb=="TestBeamBegin" then
        assert(not row.before and p:GetAttribute("ScreamLevel")==1)
        row.before=assert(boss:GetAttribute("BossHealth"),"Missing server HP")
        local hp=row.before
        watch=boss:GetAttributeChangedSignal("BossHealth"):Connect(function()
            local current=boss:GetAttribute("BossHealth")
            if current>=hp or not latest then row.invalid=true;return end
            local s=latest.slot
            s.delta+=hp-current
            s.ticks+=1
            -- Ignore the first 100 ms at a transition for proof of fresh contact.
            if os.clock()-s.first>=.10 then
                s.confirmed+=hp-current
                s.proof=latest.serial
            end
            hp=current
        end)
    end
    if verb=="TestBeamBegin" or verb=="TestBeamPulse" then
        -- Legal slider powers 100..94 identify seven aim windows across two casts.
        -- A rate-limited pulse must not move attribution to another window.
        row.sent=(row.sent or 0)+1
        if latest and now-latest.at<.10 then return end
        local n=table.find(regions[row.pass],101-arg.power)
        assert(row.before and n and typeof(arg.aim)=="Vector3")
        if not row.slots[n] then
            row.slots[n]={first=now,delta=0,ticks=0,confirmed=0}
        end
        local slot=row.slots[n]
        latest={at=now,slot=slot,serial=row.sent}
        slot.last=row.sent
    elseif verb=="TestBeamStop" and row.before and not row.stopping then
        row.stopping=true
        task.delay(.12,function()
            if case~=row then return end
            if not validDelivery() or boss.Parent~=encounters then finish("Lost boss delivery before final HP");return end
            watch:Disconnect()
            row.after=boss:GetAttribute("BossHealth")
            row.stopping=nil
            p:SetAttribute("BodyObservation",json:JSONEncode(row))
            case=nil
            if index==#entries*#regions then finish("done") end
        end)
    end
end
connection=storage.ScreamRemotes.Action.OnServerEvent:Connect(function(...)
    local ok,err=pcall(observe,...)
    if not ok then finish(tostring(err)) end
end)
p:SetAttribute("BodyStage",0)
p:SetAttribute("BodyServer","ready")
task.delay(360,function() if connection.Connected then finish("timeout") end end)
return "BodyServer ready. Run StudioBossBody.client.luau on Client. Leave Studio focused."
