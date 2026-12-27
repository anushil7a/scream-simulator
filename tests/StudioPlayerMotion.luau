-- Client command. Run once at rest after loading a fresh solo rehearsal.
-- The avatar and Animator are real. Only the local animation attributes
-- are staged. No microphone input, remote calls, sprint or camera control.
local run=game:GetService("RunService")
local ps=game:GetService("Players")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true and #ps:GetPlayers()==1)
local p=ps.LocalPlayer
local c=assert(p.Character)
local root,hum=c.HumanoidRootPart,c.Humanoid
local animator=assert(hum:FindFirstChildOfClass("Animator"))
assert(c.Animate.Enabled and hum.Health>0 and hum.FloorMaterial~=Enum.Material.Air and not hum.Sit)
assert(not p:GetAttribute("SustainedActive") and (p:GetAttribute("CaptureStarted") or 0)==0)
assert(not p:GetAttribute("Sprinting") and root.AssemblyLinearVelocity.Magnitude<1)
local attrs={"SustainedActive","DodgeStarted","DodgeEnds","DodgeSide","DodgeForward"}
local original={}
for _,k in attrs do original[k]=p:GetAttribute(k) end
local left=assert(c:FindFirstChild("LeftUpperArm") or c:FindFirstChild("Left Arm"))
local right=assert(c:FindFirstChild("RightUpperArm") or c:FindFirstChild("Right Arm"))
local start=root.Position
local out={rig=hum.RigType.Name,samples={},synthetic=true}
out.quiet=p:GetAttribute("BossReducedEffects")~=false or game:GetService("GuiService").ReducedMotionEnabled
local function sample(label,seconds)
 local t=os.clock()
 repeat run.PostSimulation:Wait() until os.clock()-t>=seconds
 assert(p.Character==c and hum.Health>0 and #ps:GetPlayers()==1)
 local a=root.CFrame:VectorToObjectSpace(-left.CFrame.UpVector)
 local b=root.CFrame:VectorToObjectSpace(-right.CFrame.UpVector)
 local forward=c.Head.CFrame.LookVector:Dot(root.CFrame.LookVector)
 local delta=(root.Position-start).Magnitude
 table.insert(out.samples,{phase=label,dt=os.clock()-t,left={a.X,a.Y,a.Z},right={b.X,b.Y,b.Z},
    head=forward,rootDelta=delta,tracks=#animator:GetPlayingAnimationTracks()})
 assert(delta<.35,"Avatar moved during stationary trial")
 return a,b
end
local ok,why=pcall(function()
 local idle=sample("rest",.22)
 p:SetAttribute("SustainedActive",true)
 local draw=sample("draw",.075)
 local extension=sample("extension",.165)
 local hold=sample("hold",.4)
 p:SetAttribute("SustainedActive",false)
 local recovery=sample("recovery",.1)
 local rest=sample("restored",.62)
 assert((idle-hold).Magnitude>.35,"Arm did not leave the idle pose")
 if not out.quiet then assert((draw-extension).Magnitude>.32,"Missing extension") end
 assert((hold-recovery).Magnitude>.15 and (hold-rest).Magnitude>.35,"Pose did not release")
 p:SetAttribute("SustainedActive",true)
 sample("second cast",.35)
 p:SetAttribute("SustainedActive",false)
 local now=workspace:GetServerTimeNow()
 p:SetAttribute("DodgeStarted",now)
 p:SetAttribute("DodgeEnds",now+.24)
 p:SetAttribute("DodgeSide",-1)
 p:SetAttribute("DodgeForward",0)
 sample("dodge",.09)
 assert((c:GetAttribute("DodgeAnimationProgress") or -1)>=0,"Dodge did not interrupt")
 sample("dodge exit",.36)
 assert(c:GetAttribute("DodgeAnimationProgress")==-1 and c.Animate.Enabled,"Dodge exit failed")
 assert(#animator:GetPlayingAnimationTracks()>0,"Default Animator lost")
end)
for _,k in attrs do p:SetAttribute(k,original[k]) end
out.ok=ok
if not ok then out.error=tostring(why) end
return game:GetService("HttpService"):JSONEncode(out)
