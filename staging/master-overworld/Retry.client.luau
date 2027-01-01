-- A short, optional return to dry land. The server owns the destination,
-- death proof and deadline. No input defaults to staying at spawn.
local player=game:GetService("Players").LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local input=game:GetService("UserInputService")
local service=game:GetService("GuiService")
local run=game:GetService("RunService")
local remote=game:GetService("ReplicatedStorage"):WaitForChild("ScreamRemotes"):WaitForChild("ShoreRetry")
local screen=Instance.new("ScreenGui")
screen.Name="ChainRetry"
screen.ResetOnSpawn=false
screen.DisplayOrder=4
screen.Enabled=false
screen.Parent=gui
local function round(node)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,9)
    corner.Parent=node
end
local navy=Color3.fromRGB(18,31,54)
local ivory=Color3.fromRGB(241,245,255)
local card=Instance.new("Frame")
card.Name="Shore"
card.Size=UDim2.fromOffset(244,84)
card.AnchorPoint=Vector2.new(.5,.5)
card.BackgroundColor3=navy
round(card)
card.Parent=screen
local title=Instance.new("TextLabel")
title.Name="Countdown"
title.Size=UDim2.new(1,-12,0,26)
title.Position=UDim2.fromOffset(6,3)
title.BackgroundTransparency=1
title.Font=Enum.Font.GothamBold
title.TextSize=14
title.TextColor3=ivory
title.Parent=card
local function button(name,x,width,color,ink)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Text=name
    b.Position=UDim2.fromOffset(x,32)
    b.Size=UDim2.fromOffset(width,44)
    b.TextSize=14
    b.Font=Enum.Font.GothamBold
    b.TextColor3=ink
    b.BackgroundColor3=color
    round(b)
    b.Parent=card
    return b
end
local retry=button("Retry",8,156,Color3.fromRGB(246,195,87),navy)
local stay=button("Stay",172,64,Color3.fromRGB(48,80,118),ivory)
retry.NextSelectionRight=stay
stay.NextSelectionLeft=retry
local watching,step,offered
local function hide()
    if step then step:Disconnect();step=nil end
    if service.SelectedObject==retry or service.SelectedObject==stay then service.SelectedObject=nil end
    screen.Enabled=false
    offered=nil
end
local function available()
    if service.MenuIsOpen or input:GetFocusedTextBox() or gui:GetAttribute("PartyOpen") then return false end
    local ui=gui:FindFirstChild("ScreamUI")
    if not ui or not ui.Enabled then return false end
    for _,name in {"Menu","Conversation","TestPanel"} do
        local panel=ui:FindFirstChild(name)
        if panel and panel.Visible then return false end
    end
    return true
end
local function answer(yes)
    if not screen.Enabled or not offered or offered~=player.Character or not available() then return end
    local c=offered
    hide()
    remote:FireServer(c,yes)
end
retry.Activated:Connect(function() answer(true) end)
stay.Activated:Connect(function() answer(false) end)
input.InputBegan:Connect(function(key,consumed)
    if consumed or not screen.Enabled then return end
    if key.KeyCode==Enum.KeyCode.F or key.KeyCode==Enum.KeyCode.ButtonX then answer(true) end
end)
local function bind(c)
    if watching then watching:Disconnect();watching=nil end
    hide()
    if not c then return end
    local function refresh()
        hide()
        local deadline=c:GetAttribute("ShoreRetryUntil")
        if not deadline or c~=player.Character then return end
        offered=c
        local last,prompt,view
        step=run.Heartbeat:Connect(function()
            local seconds=math.ceil(deadline-workspace:GetServerTimeNow())
            if seconds<=0 or c~=player.Character then hide();return end
            screen.Enabled=available()
            if not screen.Enabled then return end
            local size=screen.AbsoluteSize
            if size~=view then
                view=size
                local x=size.X>=620 and size.Y<450 and math.max(392,size.X*.5) or size.X*.5
                card.Position=UDim2.fromOffset(math.round(x),math.round(size.Y*(size.Y<450 and .35 or .48)))
            end
            if last~=seconds then
                title.Text="Astral Chains   ·   "..seconds.."s"
                last=seconds
            end
            if prompt~=input.PreferredInput then
                prompt=input.PreferredInput
                retry.Text="Retry from shore"..(prompt==Enum.PreferredInput.Gamepad and "  [X]"
                    or prompt==Enum.PreferredInput.KeyboardAndMouse and "  [F]" or "")
            end
        end)
    end
    watching=c:GetAttributeChangedSignal("ShoreRetryUntil"):Connect(refresh)
    refresh()
end
player.CharacterAdded:Connect(bind)
player.CharacterRemoving:Connect(function() bind(nil) end)
bind(player.Character)
