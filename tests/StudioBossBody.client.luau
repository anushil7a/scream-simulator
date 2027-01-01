-- Run in Client after StudioBossBody.server.luau, no other inputs, Studio focused.
-- Synthetic aim at animated rig geometry. Uses real level-one Test Beam, no microphone.
-- Poll PlayerGui.BossBody:GetAttributes() and export PlayerGui.BossBody.Value.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local players=game:GetService("Players")
local p=players.LocalPlayer
local gui=p.PlayerGui
assert(#players:GetPlayers()==1 and not gui:FindFirstChild("BossBody"))
assert(p:GetAttribute("BodyServer")=="ready" and p:GetAttribute("BodyStage")==0)
local json=game:GetService("HttpService")
local storage=game:GetService("ReplicatedStorage")
local entries=require(storage.Shared.BossCatalog).Entries
local remotes=storage.ScreamRemotes
local action=remotes.Action
local camera=workspace.CurrentCamera
local priorType,priorPose=camera.CameraType,camera.CFrame
local report=Instance.new("StringValue")
report.Name="BossBody"
report:SetAttribute("status","running")
report.Parent=gui
-- Use actual authored names. Some hand assemblies terminate in armor or a hook.
-- Values are head, arm, hand, foot, optional opposite hand and opposite foot.
local names={
    metronome={"Helmet","Arm","Gauntlet","Boot"},
    aurelia={"GoldCorinthianHelm","Arm","GildedBracer","Boot"},
    golem={"Eye","ArmPiston","Fist","Boot"},
    typhon={"TremorVisor","UpperArm","TremorGauntlet","Boot"},
    ignis={"FlameEye","UpperArm","Gauntlet","Boot"},
    leviathan={"GullEye","CaptainArm","CaptainHand","CaptainBoot","CaptainHook","CaptainToe"},
    conductor={"Eye","Sleeve","Glove","Shoe"},
}
local slots={"head","handL","handR","armL","armR","footL","footR"}
-- Keep each pair together, and revisit after the natural 20 s reset.
local regions={{2,3,4,5},{1,6,7}}
local function targets(visual,spec,core)
    local rig=names[spec.id]
    local function pick(name,side)
        local part,best=nil,-math.huge
        for _,v in visual:GetChildren() do
            if v.Name==name and v:IsA("Part") and v.Transparency<1 then
                local point=core.CFrame:PointToObjectSpace(v.Position)
                local score=side*point.X+v.Size.Magnitude*.05
                if score>best then part,best=v,score end
            end
        end
        assert(part,"Missing "..spec.id.."."..name)
        return part
    end
    local points={pick(rig[1],0)}
    for _,k in {3,2,4} do
        local opposite=k==3 and rig[5] or k==4 and rig[6] or rig[k]
        local a,b=pick(rig[k],-1),pick(opposite,1)
        assert(a~=b,"Overlapping limb selection for "..spec.id)
        table.insert(points,a)
        table.insert(points,b)
    end
    return points
end
-- Sample toward the exposed outer edge, inside the actual solid. Along a
-- cylinder (long axis X) the radial component never exceeds its local radius.
local function localAim(part,core,n)
    local outward=(part.Position-core.Position)*Vector3.new(1,0,1)
    if n==1 then outward=Vector3.yAxis end
    if n>=6 then outward=outward-Vector3.yAxis*1.8 end
    if outward.Magnitude<.001 then return Vector3.zero end
    local v=part.CFrame:VectorToObjectSpace(outward.Unit)
    return part.Size*v*.42
end
local state,active
local stateConn=remotes.State.OnClientEvent:Connect(function(data) state=data end)
local effectConn=remotes.Effect.OnClientEvent:Connect(function(kind,subject,id,_,who,length,width,_,level)
    if not active then return end
    if kind=="TestBeam" and id==p.UserId then
        if level~=1 then active.invalid=true end
        -- A preview frame carries the direction recomputed on the server.
        -- Require a matching ray through one of the recent animated aim points.
        for i=#active.shots,math.max(1,#active.shots-3),-1 do
            local shot=active.shots[i]
            local d=shot.aim-subject
            local along=d:Dot(who)
            if along>0 and (d-who*along).Magnitude<.03 then
                local slot=active.parts[shot.n]
                slot.rays+=1
                slot.reach=length
                slot.range=along
                -- Diagnostic only. Distance outside the old three-sample
                -- torso envelope, independent of any current hit resolver.
                local miss=math.huge
                for k=-1,1 do
                    local sample=shot.core+Vector3.yAxis*(k*2.5*active.scale)-subject
                    local depth=sample:Dot(who)
                    local offset=(sample-who*depth).Magnitude
                    miss=math.min(miss,math.max(offset-(2*active.scale+width/2),depth-length,-depth))
                end
                slot.oldMargin=math.min(slot.oldMargin or math.huge,miss)
                break
            end
        end
    elseif kind=="TestBeamEnd" and id==p.UserId then
        active.ended=true
    elseif kind=="DamageNumber" and subject and subject.Name==active.id and who==p.Character then
        active.total+=id
        active.numbers+=1
    end
end)
local function waitFor(msg,predicate,limit)
    local t=os.clock()
    while not predicate() do
        local server=p:GetAttribute("BodyServer")
        assert(server=="ready" or server=="done",server)
        assert(os.clock()-t<(limit or 12),msg)
        task.wait(.05)
    end
end
local function now() return workspace:GetServerTimeNow() end
local function xyz(v) return {v.X,v.Y,v.Z} end
local results={}
local ready,passed,proven=0,0,0
local function test(spec,index,pass)
    report:SetAttribute("current",spec.id.." / "..pass)
    action:FireServer("DevCommand","Heal")
    waitFor("Missing stage acknowledgment",function()return p:GetAttribute("BodyStage")==index end)
    local pos=Vector3.new(spec.x,spec.y or 0,spec.z)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(pos+Vector3.new(6,9,37),pos+Vector3.new(0,12,0))
    local visual,boss,core
    waitFor("Missing visible rig for "..spec.id,function()
        local world=workspace:FindFirstChild("ScreamSimulatorWorld")
        local folder=world and world:FindFirstChild("BossEncounters")
        boss=folder and folder:FindFirstChild(spec.id)
        core=boss and boss:FindFirstChild("Core")
        visual=workspace:FindFirstChild("BossVisual_"..spec.id)
        return core and visual and visual:GetAttribute("GeometryReady")
            and (p.Character:GetPivot().Position-pos).Magnitude<spec.radius
    end,18)
    task.wait(.3)
    waitFor("Cooldown or protection",function()
        return now()>=math.max(ready,p:GetAttribute("SustainedReadyAt") or 0,
            p:GetAttribute("ProtectionEnds") or 0,state and state.testBeamReadyAt or 0)+.2
    end,20)
    assert(state and state.testSession and state.level==1 and state.testBeamAvailable)
    local parts=targets(visual,spec,core)
    assert(boss:GetAttribute("BossHealth")==spec.health,"Boss has not reset: "..spec.id)
    local row={id=spec.id,pass=pass,parts={},shots={},total=0,numbers=0,scale=spec.scale}
    local coins,xp=state.coins,state.xp
    active=row
    local start=os.clock()
    for n,region in regions[pass] do
        local part=parts[region]
        local offset=localAim(part,core,region)
        row.parts[n]={region=slots[region],part=part.Name,offset=xyz(offset),rays=0}
        for j=1,(pass==1 and 5 or 6) do
            assert(part.Parent==visual and visual.Parent==workspace and part.Transparency<1)
            local aim=part.CFrame:PointToWorldSpace(offset)
            table.insert(row.shots,{n=n,aim=aim,core=core.Position})
            action:FireServer(#row.shots==1 and "TestBeamBegin" or "TestBeamPulse",{power=101-region,aim=aim})
            -- Hold each region for .90 or 1.08 seconds. Both passes end
            -- before the four-second cap, with the same 100 ms transition guard.
            task.wait(math.max(.116,start+#row.shots*.18-os.clock()))
        end
    end
    action:FireServer("TestBeamStop")
    ready=now()+5
    local server
    waitFor("Missing server HP history",function()
        local raw=p:GetAttribute("BodyObservation")
        server=raw and json:JSONDecode(raw)
        return server and server.index==index
    end)
    task.wait(.15)
    active=nil
    row.before,row.after=server.before,server.after
    local delta=row.before-row.after
    row.consistent=server.id==spec.id and server.pass==pass and server.sent==#row.shots and row.ended==true
        and not row.invalid and not server.invalid and row.before==spec.health
        and row.after==boss:GetAttribute("BossHealth") and row.total==delta
        and state.testSession and state.coins==coins and state.xp==xp
    local sum=0
    for n,part in row.parts do
        local slot=server.slots[n]
        if slot then
            local shot=row.shots[slot.proof or slot.last]
            part.aim=xyz(shot.aim)
            part.core=xyz(shot.core)
            part.delta,part.confirmed,part.ticks=slot.delta,slot.confirmed,slot.ticks
            part.hit=slot.confirmed>0 and shot.n==n and part.rays>0
            sum+=slot.delta
        end
    end
    row.consistent=row.consistent and sum==delta
    if row.consistent then
        for _,part in row.parts do
            if part.hit then
                passed+=1
                if part.oldMargin>0 then proven+=1 end
            end
        end
    end
    row.shots=nil
    table.insert(results,row)
    report.Value=json:JSONEncode(results)
    report:SetAttribute("casts",index)
    report:SetAttribute("bosses",math.min(index,#entries))
    report:SetAttribute("passed",passed)
    report:SetAttribute("oldEnvelopeMissesHit",proven)
end
task.spawn(function()
    local ok,err=pcall(function()
        assert(#entries==7)
        action:FireServer("DevCommand","LevelOne")
        waitFor("Level not confirmed",function()
            return state and state.testSession and state.level==1 and p:GetAttribute("ScreamLevel")==1
        end)
        for pass=1,#regions do
            for index,spec in entries do test(spec,(pass-1)*#entries+index,pass) end
        end
    end)
    if active then action:FireServer("TestBeamStop") end
    stateConn:Disconnect()
    effectConn:Disconnect()
    camera.CFrame=priorPose
    camera.CameraType=priorType
    if not ok then report:SetAttribute("error",tostring(err)) end
    report:SetAttribute("status",not ok and "error" or passed==49 and "passed" or "inspect")
end)
return "Started 49 body probes in 14 casts. Keep Studio focused. Poll PlayerGui.BossBody:GetAttributes()."
