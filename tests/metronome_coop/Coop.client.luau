task.spawn(function()
    if not Run:IsStudio() or game.PlaceId~=0 or game.GameId~=0 then return end
    local marker=remotes:WaitForChild("MetronomeCoopFixture",35)
    if not marker then return end
    local function sharedBoss()
        local world=workspace:FindFirstChild("ScreamSimulatorWorld")
        local folder=world and world:FindFirstChild("BossEncounters")
        local boss=folder and folder:FindFirstChild("metronome")
        if p:GetAttribute("PartySize")==2 and boss and boss:GetAttribute("CoopJointQA") then return boss end
    end
    local mountDeadline=os.clock()+8
    repeat task.wait(.05) until sharedBoss() or os.clock()>=mountDeadline
    assert(sharedBoss(),"Shared Metronome view failed to mount")
    local prompt
    local showConnection=game:GetService("ProximityPromptService").PromptShown:Connect(function(candidate)
        if candidate.Parent and candidate.Parent.Name=="Chronos District resonance shard" then prompt=candidate end
    end)
    marker:FireServer("ready")
    local deadline=os.clock()+14
    while not p:GetAttribute("SurveyedRegion1") and os.clock()<deadline do
        if prompt then
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration+.18)
            prompt:InputHoldEnd()
        else task.wait(.08) end
    end
    showConnection:Disconnect()
    marker:FireServer("attune",prompt~=nil,p:GetAttribute("SurveyedRegion1")==true)
    if not p:GetAttribute("SurveyedRegion1") then return end

    local previousAim=aimRay
    aimRay=function()
        local boss=sharedBoss()
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        local core=boss and boss:FindFirstChild("Core")
        if not root or not core then return previousAim() end
        local origin=previewAttackOrigin(root)
        local delta=core.Position-origin
        if delta.Magnitude<.01 then return previousAim() end
        return Ray.new(origin,delta.Unit),nil,nil,core.Position
    end
    mic:Destroy();mic.ready=true;mic.power=0
    local focusName="MetronomeCoopFixture"
    Run:BindToRenderStep(focusName,Enum.RenderPriority.First.Value,function()windowFocused=true end)
    local stateConnection=remotes.State.OnClientEvent:Connect(function(packet)
        if type(packet.message)=="string" and packet.message:find("Regional survey completed",1,true) then
            marker:FireServer("receipt",packet.message)
        end
    end)
    deadline=os.clock()+27
    repeat task.wait(.05) until marker:GetAttribute("ShotAt") or os.clock()>deadline
    if marker:GetAttribute("ShotAt") and sustainedControl then
        sustainedControl:SetArmed(true)
        repeat task.wait(.02) until workspace:GetServerTimeNow()>=marker:GetAttribute("ShotAt")
        for _=1,3 do
            if p:GetAttribute("ClearedSurvey1") then break end
            mic.power=.85
            task.wait(3.65)
            mic.power=0
            if p:GetAttribute("ClearedSurvey1") then break end
            task.wait(5.35)
        end
        sustainedControl:SetArmed(false)
    end
    aimRay=previousAim
    Run:UnbindFromRenderStep(focusName)
    stateConnection:Disconnect()
end)
