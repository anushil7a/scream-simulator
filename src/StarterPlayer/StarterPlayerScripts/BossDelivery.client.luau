-- Mount this player's private server replica at the existing presentation path.
-- Moving it on this client never changes the server's model or other players' views.
local gui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local current,mounted,pending
local function reconcile()
 if not current or current.Parent~=gui or mounted then return end
 local world=workspace:FindFirstChild("ScreamSimulatorWorld")
 local folder=current:FindFirstChild("BossEncounters")
 if not world or not folder then return end
 mounted=folder
 folder.Parent=world
end
local function clear()
 if pending then pending:Disconnect();pending=nil end
 if mounted then mounted:Destroy();mounted=nil end
 current=nil
end
local function mount(delivery)
 if delivery.Name~="BossDelivery" or not delivery:IsA("ScreenGui") or delivery==current then return end
 clear()
 current=delivery
 pending=delivery.ChildAdded:Connect(reconcile)
 reconcile()
end
workspace.ChildAdded:Connect(function(child)
 if child.Name=="ScreamSimulatorWorld" then reconcile() end
end)
gui.ChildRemoved:Connect(function(child)if child==current then clear() end end)
gui.ChildAdded:Connect(mount)
script.Destroying:Connect(clear)
local delivery=gui:FindFirstChild("BossDelivery")
if delivery then mount(delivery) end
