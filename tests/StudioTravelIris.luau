-- Client of either local paired world. Exercise stream-out and re-entry with a disposable tagged prompt.
local run=game:GetService("RunService")
assert(run:IsClient() and run:IsStudio() and game.PlaceId==0 and game.GameId==0)
local model=assert(workspace:FindFirstChild("ResonanceIris",true))
local anchor=model.Parent
local prompt=assert(anchor:FindFirstChildOfClass("ProximityPrompt"))
local tag=prompt:HasTag("HallTravelPortal") and "HallTravelPortal" or "CityTravelPortal"
local radius=prompt.MaxActivationDistance
local count=0
for _,node in model:GetDescendants() do
 if node:IsA("BasePart") then
  assert(node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch and not node.CastShadow)
 elseif node:IsA("Beam") then
  assert(node.Attachment0 and node.Attachment1)
  count+=1
 end
end
assert(count==12)
local copy=Instance.new("Part")
copy.Anchored=true;copy.Transparency=1;copy.CanCollide=false;copy.CanQuery=false;copy.CanTouch=false
copy.Position=Vector3.new(0,5000,0)
local probe=Instance.new("ProximityPrompt")
probe.Enabled=false;probe.Parent=copy;probe:AddTag(tag)
for i=1,3 do
 copy.Parent=workspace;task.wait(.1)
 local iris=assert(copy:FindFirstChild("ResonanceIris"))
 local start=iris.Pulse.CFrame
 task.wait(.15);assert(start==iris.Pulse.CFrame,"Distant portal still moving")
 copy.Parent=nil;task.wait(.1)
 assert(not copy:FindFirstChild("ResonanceIris"),"Unloaded portal kept its visuals")
end
copy:Destroy()
assert(prompt.Parent==anchor and prompt.MaxActivationDistance==radius and model.Parent==anchor)
return {tag=tag,arcs=count,cycles=3}
