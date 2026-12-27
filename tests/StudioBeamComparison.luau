-- Run once in a fresh local rehearsal Client. Stop Play to discard.
-- Static procedural pose with live Roblox textures. Not a game or damage test.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and game.GameId==0 and game.PlaceId==0)
local player=game:GetService("Players").LocalPlayer
local gui=player.PlayerGui
assert(not gui:FindFirstChild("TierProof"),"Restart Play before comparing another build")
local camera=workspace.CurrentCamera
local source=player.PlayerScripts.BeamVisuals
local stats=require(game.ReplicatedStorage.Shared.VoiceCombat)
local tint=require(game.ReplicatedStorage.Shared.Config).Auras.Gold
local reduced=false
local age=.84 -- time since launch, same in both captures
local center=Vector3.new(0,700,0)
local distance=80
local ratio=camera.ViewportSize.X/camera.ViewportSize.Y
local height=math.max(58,88/ratio)
local pose=CFrame.new(center+Vector3.zAxis*distance)
local fov=math.deg(2*math.atan(height/(2*distance)))
local function frame()
 camera.CameraType=Enum.CameraType.Scriptable
 camera.CFrame=pose
 camera.Focus=CFrame.new(center)
 camera.FieldOfView=fov
end
frame()
run:BindToRenderStep("QAFrame",Enum.RenderPriority.Last.Value+10,frame)
local function slab(position,size,color)
 local p=Instance.new("Part")
 p.Name="ComparisonBackdrop"
 p.Size=size
 p.Position=position
 p.Color=color
 p.Material=Enum.Material.SmoothPlastic
 p.Anchored=true
 p.CanCollide=false
 p.CanQuery=false
 p.CanTouch=false
 p.CastShadow=false
 p.Parent=workspace
end
slab(center-Vector3.zAxis*6,Vector3.new(230,height*1.4,1),Color3.fromRGB(23,30,46))
for _,ui in gui:GetChildren() do
 if ui:IsA("ScreenGui") then ui.Enabled=false end
end
local board=Instance.new("ScreenGui")
board.Name="TierProof"
board.IgnoreGuiInset=true
board.DisplayOrder=1000
board.Parent=gui
local function label(x,y,span,title,sz,color)
 local text=Instance.new("TextLabel")
 text.Text=title
 text.TextColor3=color
 text.Font=Enum.Font.GothamBold
 text.AnchorPoint=Vector2.new(0,.5)
 text.Position=UDim2.fromScale(.5+x/(ratio*height),.5-y/height)
 text.Size=UDim2.fromScale(span/(ratio*height),sz/height)
 text.TextScaled=true
 text.TextXAlignment=Enum.TextXAlignment.Left
 text.BackgroundTransparency=1
 text.Parent=board
end
local milk=Color3.fromRGB(227,236,252)
label(-38,25,50,"BEAM COLLECTION   /   ALL ELEVEN TIERS",1.55,milk)
label(18,25,22,reduced and "REDUCED MOTION" or "STANDARD MOTION",1.15,tint)
-- Leave breathing room for the wider moving shoulders at the top unlocks.
-- Every example still has the same length, camera distance and age.
local rightRow={19,11,2,-8.5,-20.5,-27}
-- Independent pools keep the eleven simultaneous full-detail specimens from
-- sharing the runtime's limited detail slots. Never used to measure performance.
for col=0,1 do
 local copy=source:Clone()
 local visual=require(copy)
 local x=col*43-38
 for row=0,5 do
  local i=col*6+row
  local y=if col==0 then 19-row*8 else rightRow[row+1]
  if i==11 then
   label(x,y,36,"STUDIO  /  GOLD   /   30 STUDS   /   FIXED AIM",1.2,milk)
   continue
  end
  local level=math.max(1,10*i)
  local visualRig=visual.Create()
  local origin=center+Vector3.new(x+6,y,0)
  visual.Update(visualRig,origin,Vector3.xAxis,30,stats.Stats(level,1,false).width,tint,level,reduced)
  visual.Animate(visualRig,visualRig.born+age,pose.Position,reduced,false,false,false,false,nil,true)
  label(x,y,4.5,string.format("L%02d",level),1.55,tint)
 end
 copy:Destroy()
end
return "Comparison only, static procedural age "..age..", no hit or gameplay claims."
