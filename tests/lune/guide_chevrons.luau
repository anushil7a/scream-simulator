-- Offline geometry only. Unlike the route lifecycle doubles, these checks
-- use Lune's actual CFrame / Vector3 datatypes and Part properties.
local fs,rb,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local src=fs.readFile("src/StarterPlayer/StarterPlayerScripts/NavigationGuide.luau")
local function slice(first,last)
 local start=assert(src:find(first,1,true))
 return src:sub(start,assert(src:find(last,start,true))-1)
end
local paint,stroke,gold=luau.load(slice("local ROUTE_COLOR","local function validPosition")
 ..slice("local function paint","function Guide:Step").."return drawMarker,stroke,ROUTE_COLOR",{environment=rb})()
local v=rb.Vector3.new
local dot=stroke(rb.Instance.new("Folder"),"Route",v(.4,.1,.4))
local mark={position=v(18,.45,4),color=gold}
local total=0
for _,normal in {v(0,1,0),v(.46,1,.23).Unit,v(-.7,1,0).Unit,v(0,1,-1.2).Unit} do
 mark.normal=normal
 for angle=0,345,15 do
  local r=math.rad(angle)
  local d=v(math.cos(r),0,math.sin(r))
  local right=d:Cross(normal).Unit
  local forward=normal:Cross(right)
  paint(dot,mark,mark.position+d*5,mark.position-d*5,false,false)
  assert(dot.CFrame.LookVector:Dot(forward)>.999,"Arrow tangent is reversed")
  for i,arm in {mark.left,mark.right} do
   local side=i==1 and -1 or 1
   local initial=arm.CFrame.Position-mark.position
   local tip=initial+arm.CFrame.LookVector*(arm.Size.Z/2)
   assert(initial:Dot(right)*side>.4 and math.abs(tip:Dot(right))<.03 and tip:Dot(forward)>.9,"Open or reversed arrow")
   assert(arm.CFrame.UpVector:Dot(normal)>.999 and math.abs(initial:Dot(normal)-.045)<.001,"Off slope")
   assert(arm.Anchored and not arm.CanQuery and not arm.CanTouch and not arm.CanCollide and not arm.CastShadow)
  end
  paint(dot,mark,nil,mark.position-d*5,true,false)
  assert(mark.left.CFrame.RightVector:Dot(right)>.999 and math.abs(dot.CFrame.RightVector:Dot(right)-math.sqrt(.5))<.001,"Terminal alignment")
  assert(#dot:GetChildren()==2,"Leaked arms")
  total+=1
 end
end
print("PASS",total,"chevron headings and end markers on four planes, Lune only")
