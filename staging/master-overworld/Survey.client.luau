local prompts = game:GetService("ProximityPromptService")
local player = game:GetService("Players").LocalPlayer
local watching = {}
local function release(prompt)
    if watching[prompt] then watching[prompt]:Disconnect(); watching[prompt] = nil end
end
prompts.PromptShown:Connect(function(prompt)
    local mount = prompt.Parent
    local key = mount and mount:GetAttribute("SurveyKey")
    if not key then return end
    release(prompt)
    local function refresh()
        local unlocked = player:GetAttribute(key)
        if mount:GetAttribute("SurveyDial") then
            prompt.ActionText = unlocked and "Travel to crystal" or "Visit crystal to unlock"
        else
            prompt.ActionText = unlocked and "Return route unlocked" or "Attune crystal"
        end
    end
    refresh()
    watching[prompt] = player:GetAttributeChangedSignal(key):Connect(refresh)
end)
prompts.PromptHidden:Connect(release)
