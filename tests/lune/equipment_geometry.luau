-- lune run tests/lune/equipment_geometry.luau [--preview]
-- Actual native builder and CFrame geometry. No Studio rendering or collision claims.
local fs,rb,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local C,V,Instance=rb.CFrame,rb.Vector3,rb.Instance
local templates=Instance.new("Folder")
local env={CFrame=C,Vector3=V,Color3=rb.Color3,Enum=rb.Enum,Instance=Instance,
 game={GetService=function(_,k)assert(k=="ServerStorage","Unexpected gear service");return templates end}}
local code=fs.readFile("src/ServerScriptService/Equipment.luau")
local equipment=luau.load(code,{environment=env})()
local gear=luau.load(fs.readFile("src/ReplicatedStorage/Shared/GearCatalog.luau"),{environment=env})()
local marks={Megaphone={"BellRib",6},MicroSpeaker={"ReedGuard",2},MosaicMic={"MosaicTile",1},
 StreetBoombox={"WooferBezel",2},SonicCannon={"DishPetal",8},CelestialOrgan={"OrganPipe3",1}}
local grip={Grip=true,PommelCap=true,GripStitch=true,WristLoop=true,GuardCollar=true,MountBracket=true}
local function span(part,axis)
 local half=part.Size*.5
 local localAxis=part.CFrame:VectorToObjectSpace(axis)
 return math.abs(localAxis.X)*half.X+math.abs(localAxis.Y)*half.Y+math.abs(localAxis.Z)*half.Z
end
local function intersects(a,b)
 local delta=a.Position-b.Position
 local x,y=a.CFrame,b.CFrame
 local ax={x.RightVector,x.UpVector,x.LookVector}
 local bx={y.RightVector,y.UpVector,y.LookVector}
 local function apart(dir)
  return dir.Magnitude>.0001 and math.abs(delta:Dot(dir))>span(a,dir)+span(b,dir)+.001
 end
 for i=1,3 do
  if apart(ax[i]) or apart(bx[i]) then return false end
  for j=1,3 do if apart(ax[i]:Cross(bx[j])) then return false end end
 end
 return true
end
local preview={}
local count,parts=0,0
for _,item in gear.Items do
 local rear=item.mount=="back"
 for _,rig in {"R6","R15"} do
  for _,depth in {.6275,1,1.5} do
   local player={Character=Instance.new("Model")}
   local anchor=Instance.new("Part")
   anchor.Name=rear and (rig=="R15" and "UpperTorso" or "Torso") or (rig=="R15" and "RightHand" or "Right Arm")
   anchor.Size=V.new(rear and 2 or 1,rig=="R15" and .72 or 2,depth)
   anchor.CFrame=C.new(35,4,-23)*C.Angles(.8,-.7,.45)
   anchor.Parent=player.Character
   equipment.SyncGear(player,item)
   local model=assert(player.Character:FindFirstChild("ProgressionGear"),item.id)
   local data,boxes={},{}
   local mark=marks[item.id]
   local signature,trim=0,0
   local visited={}
   for _,p in model:GetChildren() do
    if not p:IsA("BasePart") then continue end
    assert(not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow and p.Massless and not p.Anchored,p.Name)
    assert(p.Size.X>=.019 and p.Size.Y>=.019 and p.Size.Z>=.019,p.Name)
    local weld=p:FindFirstChildWhichIsA("WeldConstraint")
    assert(weld and weld.Part0==anchor and weld.Part1==p,p.Name.." missing weld")
    if p.Name==mark[1] then signature+=1 end
    if p.Material==rb.Enum.Material.Metal then trim+=1 end
    local cf=anchor.CFrame:ToObjectSpace(p.CFrame)
    local box={Position=cf.Position,CFrame=cf,Size=p.Size,Name=p.Name}
    local extent=span(box,V.new(0,0,1))
    if rear then
     assert(cf.Position.Z-extent>=depth/2-.001,p.Name.." cuts torso")
    elseif not grip[p.Name] then
     assert(cf.Position.Z+extent<=-depth/2-.039,item.id.." cuts hand: "..p.Name)
    end
    table.insert(boxes,box)
    if p.Name==(rear and "OrganCase" or "Grip") then visited[box]=true end
    local size,color=p.Size,p.Color
    table.insert(data,{name=p.Name,cf={cf:GetComponents()},size={size.X,size.Y,size.Z},material=p.Material.Name,
     color={color.R,color.G,color.B},shape=p.Shape.Name})
    parts+=1
   end
   assert(signature==mark[2] and trim>0 and #boxes<=30,item.id.." missing identity or exceeds geometry budget")
   -- Flag even tiny disconnected details. OBB joins are conservative for cylinders.
   for _=1,#boxes do
    local changed=false
    for _,box in boxes do
     if visited[box] then continue end
     for parent in visited do
      if intersects(box,parent) then visited[box]=true;changed=true;break end
     end
    end
    if not changed then break end
   end
   for _,box in boxes do assert(visited[box],item.id.." detached "..box.Name) end
   if rig=="R15" and depth==1 then
    print(item.id,#boxes,"pieces")
    table.insert(preview,{id=item.id,parts=data})
   end
   equipment.SyncGear(player,nil)
   assert(not player.Character:FindFirstChild("ProgressionGear"),item.id.." survived unequip")
   player.Character:Destroy()
   count+=1
  end
 end
end
if require("@lune/process").args[1]=="--preview" then
 fs.writeFile("build/native-gear.json",require("@lune/serde").encode("json",preview))
end
print("PASS",count,"R6/R15 loadouts,",parts,"welds and local bounds. Geometry only.")
