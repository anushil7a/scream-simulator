-- Lune geometric checks with the actual pavilion rows and store constructors.
-- The fake service guard only permits reuse of the read-only assertions below.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local dir="staging/master-overworld/"
local world=rb.Instance.new("Folder")
local stage=rb.Instance.new("Folder")
stage.Name,stage.Parent="MasterOverworld",world
local root=rb.Instance.new("Folder")
root.Name,root.Parent="NexusCity",stage
local workspace=rb.Instance.new("Folder")
world.Name,world.Parent="ScreamSimulatorWorld",workspace
workspace:SetAttribute("LocalSustainedPrototype",true)
local game={GameId=0,PlaceId=0}
function game:GetService(service)
	assert(service=="RunService")
	local function yes() return true end
	return {IsStudio=yes,IsRunning=yes,IsServer=yes}
end
local env={workspace=workspace,game=game,world=world,root=root}
for _,name in {"CFrame","Vector3","Color3","Enum","Instance","UDim2"} do env[name]=rb[name] end
local function evaluate(code) return luau.load(code,{environment=env})() end
local function part(name,position,size,rot,solid)
	local parent=world["AcademyPavilion"..name:match("Pavilion(%d)")]
	local p=rb.Instance.new("Part")
	-- Lune has no live material solver. Start with explicit original physics.
	if solid then p.CustomPhysicalProperties=rb.PhysicalProperties.new(.7,.2,.5,1,1) end
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,solid,solid,false
	p.Name,p.Size=name,size
	p.CFrame=rb.CFrame.new(position)*rb.CFrame.Angles(0,math.rad(rot.Y),0)*rb.CFrame.Angles(math.rad(rot.X),0,math.rad(rot.Z))
	p.Parent=parent
end
for i=0,3 do
	local model=rb.Instance.new("Model")
	model.Name="AcademyPavilion"..i
	model.ModelStreamingMode=rb.Enum.ModelStreamingMode.Atomic
	model.Parent=world
end
for line in fs.readFile("src/ReplicatedStorage/Shared/CompactLayout.luau"):gmatch("[^\r\n]+") do
	if line:match('^{id="AcademyPavilion') then
		local spec=evaluate("return {"..line.."}")[1]
		part(spec.id,spec.position,spec.size,spec.rotation,spec.collidable)
	end
end
for _,row in evaluate(fs.readFile("src/ServerScriptService/Map10FinishGeometry.luau")) do
	if row[1]:match("^NorthPavilion") then part(row[1],row[2],row[3],row[5],false) end
end
local code=fs.readFile(dir.."Nexus.luau")
local body=assert(code:match("(local v =.-)local function fountainCrown"))
local calls={}
for line in code:gmatch("[^\r\n]+") do
	if line:match("^%s*arcade%(root,") then table.insert(calls,line) end
end
assert(#calls==3)
evaluate(body.."\n"..table.concat(calls,"\n").."\nfinishPavilions(world)")
local checks=fs.readFile(dir.."check_academy_architecture.luau")
local result=evaluate(checks)
assert(result.corners==64 and result.bays==8 and result.uniforms==3)
local panel=world.AcademyPavilion1.Gable
panel.CFrame+=rb.Vector3.new(0,.2,0)
local ok,err=pcall(evaluate,checks)
assert(not ok and tostring(err):find("Gable floats"),"Unseated roof panel escaped validation")
print("PASS 4 pavilions, 64 corners, 8 windows, 3 uniforms and displaced gable control. Lune only.")
