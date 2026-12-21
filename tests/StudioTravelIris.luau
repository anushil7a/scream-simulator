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
local original,oldFocus=camera.CFrame,camera.Focus
run:BindToRenderStep("IrisRestoreQA",450,function()
 camera.CFrame=CFrame.lookAt(near.Rim.Position+near.Rim.CFrame.LookVector*20,near.Rim.Position)
 camera.Focus=CFrame.new(near.Rim.Position+near.Rim.CFrame.LookVector*6)
end)
task.wait(.25)
run:UnbindFromRenderStep("IrisRestoreQA")
camera.CFrame=original
camera.Focus=oldFocus
assert(near.Parent==copy and near.Well.LocalTransparencyModifier==0 and near.Pulse.Vortex.Enabled)
copy:Destroy()
assert(prompt.Parent==anchor and prompt.MaxActivationDistance==radius and model.Parent==anchor)
local cameraType,frame,focus=camera.CameraType,camera.CFrame,camera.Focus
local center=model.Rim.CFrame
local function observe(eye,subject,hidden)
 local a,b=center:PointToWorldSpace(eye),center:PointToWorldSpace(subject)
 -- Studio can reset Focus to 20 studs ahead of a Scriptable camera.
 run:BindToRenderStep("IrisSightlineQA",450,function()
  camera.CFrame=CFrame.lookAt(a,b)
  camera.Focus=CFrame.new(b)
 end)
 task.wait(.18)
 run:UnbindFromRenderStep("IrisSightlineQA")
 assert((camera.Focus.Position-b).Magnitude<.01 and (camera.CFrame.Position-a).Magnitude<.01,"Camera moved during probe")
 assert(model.Pulse.Vortex.Enabled~=hidden and model.Well.LocalTransparencyModifier==(hidden and 1 or 0),
  "Portal visibility at "..tostring(eye).." toward "..tostring(subject))
end
local ok,problem=pcall(function()
 camera.CameraType=Enum.CameraType.Scriptable
 observe(Vector3.zAxis*18,-Vector3.zAxis*12,true)
 observe(Vector3.zAxis*18,Vector3.zAxis*6,false)
 observe(-Vector3.zAxis*18,Vector3.zAxis*12,true)
 observe(Vector3.new(15,0,18),Vector3.new(-10,0,-12),true)
 observe(Vector3.new(14,0,18),Vector3.new(14,0,-12),false)
end)
camera.CFrame=frame
camera.Focus=focus
camera.CameraType=cameraType
task.wait(.18)
assert(ok,problem)
return {tag=tag,arcs=count,cycles=3,sightlines=5}
