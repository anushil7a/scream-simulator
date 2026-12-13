-- Local Overworld client, landscape touch, stationary at Nexus with Test Tools open.
-- Sample the stock camera before RenderStepped has a chance to repair a bad frame.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and game.PlaceId==0 and game.GameId==0)
local character=game.Players.LocalPlayer.Character
local humanoid=character.Humanoid
local root=humanoid.RootPart
local camera=workspace.CurrentCamera
assert(camera.CameraSubject==humanoid and camera.CameraType==Enum.CameraType.Custom)
assert(humanoid.CameraOffset.Magnitude>2.25,"Open Test Tools and wait for full shoulder clearance")
local start,rotate=root.CFrame,humanoid.AutoRotate
local direction=camera.CFrame.LookVector
local frame,turns,maxAngle,maxError=0,0,0,0
local sampled={}
local priority=Enum.RenderPriority.Camera.Value
local key=game:GetService("HttpService"):GenerateGUID(false)
humanoid.AutoRotate=false
run:BindToRenderStep(key,priority-5,function()
 frame+=1
 if frame==5 or frame==25 then
  root.CFrame=start*CFrame.Angles(0,frame==5 and math.pi or 0,0)
  turns+=1
 end
end)
run:BindToRenderStep(key.."Sample",priority+5,function()
 sampled[frame]=true
 local lateral=(camera.Focus.Position-root.Position):Dot(camera.CFrame.RightVector)
 maxAngle=math.max(maxAngle,math.deg(direction:Angle(camera.CFrame.LookVector)))
 maxError=math.max(maxError,math.abs(lateral-2.3))
end)
local deadline=os.clock()+5
repeat task.wait() until frame>=35 or os.clock()>deadline
run:UnbindFromRenderStep(key)
run:UnbindFromRenderStep(key.."Sample")
if root.Parent then root.CFrame=start end
humanoid.AutoRotate=rotate
assert(frame>=35 and turns==2 and sampled[5] and sampled[25],"Incomplete reversal probe")
assert(maxAngle<.5 and maxError<.05,("Camera jumped %.3f degrees, %.3f studs"):format(maxAngle,maxError))
return {turns=turns,maxAngle=maxAngle,maxError=maxError}
