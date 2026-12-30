local prompts = game:GetService("ProximityPromptService")
local player = game:GetService("Players").LocalPlayer
local Daily = require(game:GetService("ReplicatedStorage").Shared.DailySignalAmount)
local watching = {}
local function release(prompt)
    local cleanup = watching[prompt]
    if cleanup then
        watching[prompt] = nil
        cleanup()
    end
end
local function watchDaily(prompt)
    local key = "StagedDailySignalDay"
    local timer
    local function cancelRollover()
        if timer then
            task.cancel(timer)
            timer = nil
        end
    end
    local function refresh()
        cancelRollover()
        local now = workspace:GetServerTimeNow()
        local day = math.floor(now/86400)
        local tier,index,collected = Daily.Status(day,player:GetAttribute(key),player:GetAttribute("DailySignalStreak"))
        local coins,xp = Daily.Reward(tier,index,(player:GetAttribute("ScreamLevel") or 1)>=100)
        local rewardText = "T"..tier.." · Day "..index.." · "..(coins>0 and "+"..coins.." coins" or "") .. (xp>0 and (coins>0 and " / " or "").."+"..xp.." XP" or "")
        prompt.ActionText = collected and "Collected today" or "Receive daily signal"
        prompt.ObjectText = collected and "Resets at 00:00 UTC" or rewardText
        timer = task.delay((day+1)*86400-now+.05,function()
            timer = nil
            refresh()
        end)
    end
    local changed = player:GetAttributeChangedSignal(key):Connect(refresh)
    local streakChanged = player:GetAttributeChangedSignal("DailySignalStreak"):Connect(refresh)
    local levelChanged = player:GetAttributeChangedSignal("ScreamLevel"):Connect(refresh)
    local destroying = prompt.Destroying:Connect(function() release(prompt) end)
    watching[prompt] = function()
        changed:Disconnect()
        streakChanged:Disconnect()
        levelChanged:Disconnect()
        destroying:Disconnect()
        cancelRollover()
    end
    refresh()
end
prompts.PromptShown:Connect(function(prompt)
    local mount = prompt.Parent
    if not mount then return end
    if mount:GetAttribute("DailySignal") then
        release(prompt)
        watchDaily(prompt)
        return
    end
    local key = mount:GetAttribute("SurveyKey")
    if not key then return end
    -- A visible shard counts as found for this visit. Only the authoritative
    -- hold at the shard grants attunement; seeing a Nexus dial does neither.
    if not mount:GetAttribute("SurveyDial") then
        player:SetAttribute("Seen"..key,true)
    end
    release(prompt)
    local boss = mount:GetAttribute("SurveyBossName")
    local clearKey = mount:GetAttribute("SurveyClearKey")
    local function refresh()
        local unlocked = player:GetAttribute(key)
        if mount:GetAttribute("SurveyDial") then
            prompt.ActionText = unlocked and "Travel to crystal" or "Guide to crystal"
        elseif unlocked and boss and clearKey then
            prompt.ActionText = player:GetAttribute(clearKey) and "Survey completed" or "Guide to boss"
            prompt.ObjectText = boss
        else
            prompt.ActionText = unlocked and "Return route unlocked" or "Attune crystal"
        end
    end
    refresh()
    local changed = player:GetAttributeChangedSignal(key):Connect(refresh)
    local cleared = clearKey and player:GetAttributeChangedSignal(clearKey):Connect(refresh)
    local destroying = prompt.Destroying:Connect(function() release(prompt) end)
    watching[prompt] = function()
        changed:Disconnect()
        if cleared then cleared:Disconnect() end
        destroying:Disconnect()
    end
end)
prompts.PromptHidden:Connect(release)
