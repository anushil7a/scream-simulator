-- Local paired Hall client. Verify the destination name from the rally lane.
assert(game.PlaceId==0 and game:GetService("RunService"):IsClient() and game:GetService("RunService"):IsStudio())
local hall=workspace.ScreamSimulatorWorld.Hall
local sign=hall.ApronEntrySign
local gate=hall.TrainingPortalSign
local face=gate:FindFirstChildOfClass("SurfaceGui")
local title=face:FindFirstChildOfClass("TextLabel")
assert(title.Text=="NEXUS CITY" and title.TextFits and title.TextBounds.X>0)
local half=title.TextBounds.X/face.PixelsPerStud/2
local y=gate.Position.Y+gate.Size.Y*(.5-title.Position.Y.Scale-title.Size.Y.Scale/2)
local guides=0
for _,item in hall:GetDescendants() do
 if item.Name=="PortalGuide" then
  assert(item:IsA("SurfaceGui") and item.Face==Enum.NormalId.Front and item.Enabled)
  assert(item.Parent.Name=="SpeakerCover" and item.MaxDistance==180 and not item.AlwaysOnTop)
  assert(item.HomeArrow and item.DriverRim and item.Dome and item.EdgeRail and item.MeterPrint)
  guides+=1
 end
end
assert(guides==2 and sign.ArrivalFace.Face==Enum.NormalId.Back)
local samples=0
local rallyZ=hall.PulseRally.RallyRim.Position.Z
for _,x in {-6,0,6} do
 for _,z in {rallyZ-23,rallyZ-9,rallyZ} do
  local eye=Vector3.new(x,8,z)
  for i=-10,10 do
   local target=Vector3.new(half*i/10,y,gate.Position.Z-gate.Size.Z/2)
   -- Sample the rendered title centerline at the entrance board plane.
   local p=eye:Lerp(target,(sign.Position.Z-z)/(target.Z-z))
   local delta=(p-sign.Position):Abs()
   assert(delta.X>sign.Size.X/2 or delta.Y>sign.Size.Y/2,"Entrance board masks Nexus City at camera "..tostring(eye))
   samples+=1
  end
 end
end
return {samples=samples,half=half}
