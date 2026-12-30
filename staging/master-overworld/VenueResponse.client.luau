-- Only the return player's private delivery carries VenueCounterAt. Reuse
-- the inlaid beats, driver cones and meters instead of spawning particles.
local player=game:GetService("Players").LocalPlayer
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local gold=Color3.fromRGB(252,215,140)
local mint=Color3.fromRGB(143,234,222)
local violet=Color3.fromRGB(213,166,251)
local items={}
local active,started,character
local function clear()
    for _,e in items do
        if e.part.Parent then
            e.part.Color=e.color
            if e.lift then e.part.Size,e.part.CFrame=e.size,e.frame end
        end
    end
    table.clear(items)
    active,started,character=nil,nil,nil
end
local function accent(p,target,delay,lift)
    if not p or p.CanCollide or p.CanQuery or p.CanTouch then return end
    table.insert(items,{part=p,color=p.Color,target=target,delay=delay,
        frame=p.CFrame,size=p.Size,lift=lift})
end
local function gather(world,id)
    if id=="aurelia" then
        local stage=world:FindFirstChild("MasterOverworld")
        local court=stage and stage:FindFirstChild("Anthem court")
        local gates=stage and stage:FindFirstChild("Anthem gates")
        if court then
            for _,p in court:GetChildren() do
                if p.Name=="Beat" then accent(p,gold,0)
                elseif p.Name=="Plinth band" then accent(p,mint,.11) end
            end
        end
        if gates then
            for _,p in gates:GetChildren() do
                local voice=p:GetAttribute("AnthemVoice")
                if voice then accent(p,gold,.16+voice*.048) end
            end
        end
    else
        local finish=world:FindFirstChild("Map10Finishing")
        local north=finish and finish:FindFirstChild("North")
        for i=0,11 do
            local bar=world:FindFirstChild("EqualizerBar"..i)
            -- Preserve the original baseline and stay inside the meter face.
            if bar then accent(bar,violet,math.abs(5.5-i)*.036,math.max(0,6.72-bar.Size.Y)) end
        end
        if north then
            for cabinet=0,2 do
                for cone=0,2 do
                    accent(north:FindFirstChild("NorthAudio"..cabinet.."Driver"..cone.."_2"),
                        cone==1 and mint or violet,.12+cone*.1)
                end
            end
        end
    end
end
local function reduced()
    local ok,value=pcall(function() return gui.ReducedMotionEnabled end)
    return not ok or value or player:GetAttribute("BossReducedEffects")~=false
end
local function light(age)
    local still=reduced() or active:GetAttribute("BossState")=="Windup"
    for _,e in items do
        local p=e.part
        if not p.Parent then continue end
        local t=math.clamp((age-e.delay)/.66,0,1)
        -- In comfort mode use only a gentle, simultaneous color change.
        local amount=still and .45*math.sin(math.pi*math.clamp(age,0,1)) or math.sin(math.pi*t)^2
        p.Color=e.color:Lerp(e.target,amount)
        if e.lift then
            local dy=still and 0 or e.lift*amount
            p.Size=e.size+Vector3.new(0,dy,0)
            p.CFrame=e.frame*CFrame.new(0,dy/2,0)
        end
    end
end

local elapsed=0
local seen={}
local connection=run.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed<(active and 1/30 or .1) then return end
    elapsed=0
    local world=workspace:FindFirstChild("ScreamSimulatorWorld")
    local folder=world and world:FindFirstChild("BossEncounters")
    local avatar=player.Character
    local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
    local now=workspace:GetServerTimeNow()
    if active and (not folder or active.Parent~=folder or not root or avatar~=character or now-started>=1.02) then
        clear()
    end
    if not folder then return end
    for _,id in {"aurelia","typhon"} do
        local boss=folder:FindFirstChild(id)
        local stamp=boss and boss:GetAttribute("VenueCounterAt")
        if type(stamp)~="number" or stamp==seen[id] then continue end
        seen[id]=stamp
        local core=boss:FindFirstChild("Core")
        if now-stamp>1 or stamp-now>.25 or not root or not core or (core.Position-root.Position).Magnitude>88 then continue end
        clear()
        active,started,character=boss,stamp,avatar
        gather(world,id)
    end
    if active then light(now-started) end
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    clear()
end)
