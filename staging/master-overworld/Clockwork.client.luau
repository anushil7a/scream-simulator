-- Streamed clock faces animate locally without replicating wheel rotations.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local tag = "MasterOverworldClockWheel"
local clocks = {}
local function start(wheel)
	if clocks[wheel] or not wheel:IsA("Frame") then return end
	local rotation = TweenService:Create(wheel,TweenInfo.new(20,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1),{Rotation=360})
	clocks[wheel]=rotation
	rotation:Play()
end
local function stop(wheel)
	local rotation=clocks[wheel]
	if rotation then
		clocks[wheel]=nil
		rotation:Cancel()
		rotation:Destroy()
	end
end
local added=CollectionService:GetInstanceAddedSignal(tag):Connect(start)
local removed=CollectionService:GetInstanceRemovedSignal(tag):Connect(stop)
for _,wheel in ipairs(CollectionService:GetTagged(tag)) do start(wheel) end
script.Destroying:Connect(function()
	added:Disconnect()
	removed:Disconnect()
	for wheel in pairs(clocks) do stop(wheel) end
end)
