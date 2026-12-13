-- Client of either local paired world. Exercise stream-out and re-entry with a disposable tagged prompt.
local run=game:GetService("RunService")
assert(run:IsClient() and run:IsStudio() and game.PlaceId==0 and game.GameId==0)
local model=assert(workspace:FindFirstChild("ResonanceIris",true))
local anchor=model.Parent
local prompt=assert(anchor:FindFirstChildOfClass("ProximityPrompt"))
local tag=prompt:HasTag("HallTravelPortal") and "HallTravelPortal" or "CityTravelPortal"
local radius=prompt.MaxActivationDistance
local count,spirals=0,0
for _,node in model:GetDescendants() do
 if node:IsA("BasePart") then
  assert(node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch and not node.CastShadow)
 elseif node:IsA("Beam") then
  assert(node.Attachment0 and node.Attachment1)
  if node.Name=="Vortex" then
   assert(node.Attachment0.Parent==model.Pulse and node.Width1>node.Width0)
   assert(node.Attachment0.Position.Magnitude>node.Attachment1.Position.Magnitude)
   spirals+=1
  end
  count+=1
 end
end
assert(count==21 and spirals==6 and model.Well.Transparency>0)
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
copy.Position=workspace.CurrentCamera.CFrame.Position
copy.Parent=workspace
task.wait(.2)
local near=assert(copy:FindFirstChild("ResonanceIris"))
assert(near.Well.LocalTransparencyModifier==1 and not near.Pulse.Vortex.Enabled,"Portal blocked camera")
local camera=workspace.CurrentCamera
local original=camera.CFrame
run:BindToRenderStep("IrisRestoreQA",450,function()
 camera.CFrame=CFrame.lookAt(near.Rim.Position+near.Rim.CFrame.LookVector*20,near.Rim.Position)
end)
task.wait(.25)
run:UnbindFromRenderStep("IrisRestoreQA")
camera.CFrame=original
assert(near.Parent==copy and near.Well.LocalTransparencyModifier==0 and near.Pulse.Vortex.Enabled)
copy:Destroy()
assert(prompt.Parent==anchor and prompt.MaxActivationDistance==radius and model.Parent==anchor)
return {tag=tag,arcs=count,cycles=3}
