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
for _,name in {"CFrame","Vector3","Vector2","Color3","Enum","Instance","UDim2","UDim"} do env[name]=rb[name] end
local function evaluate(code) return luau.load(code,{environment=env})() end
local function part(name,position,size,rot,solid)
	local hall=name:match("Pavilion(%d)")
	local parent=hall and world["AcademyPavilion"..hall] or world
	local p=rb.Instance.new("Part")
	-- Lune has no live material solver. Start with explicit original physics.
	if solid then p.CustomPhysicalProperties=rb.PhysicalProperties.new(.7,.2,.5,1,1) end
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,solid,solid,false
	p.Name,p.Size=name,size
	p.CFrame=rb.CFrame.new(position)*rb.CFrame.Angles(0,math.rad(rot.Y),0)*rb.CFrame.Angles(math.rad(rot.X),0,math.rad(rot.Z))
	p.Position=position
	p.Parent=parent
end
for i=0,3 do
	local model=rb.Instance.new("Model")
	model.Name="AcademyPavilion"..i
	model.ModelStreamingMode=rb.Enum.ModelStreamingMode.Atomic
	model.Parent=world
end
for line in fs.readFile("src/ReplicatedStorage/Shared/CompactLayout.luau"):gmatch("[^\r\n]+") do
	if line:match('^{id="AcademyPavilion') or line:match('^{id="TrainingPad') or line:match('^{id="AcademySpine')
		or line:match('^{id="AcademyTraining') or line:match('^{id="AcademyAmphitheatre') then
		local spec=evaluate("return {"..line.."}")[1]
		part(spec.id,spec.position,spec.size,spec.rotation,spec.collidable)
	end
end
for _,row in evaluate(fs.readFile("src/ServerScriptService/Map10FinishGeometry.luau")) do
	if row[1]:match("^NorthPavilion") or row[1]=="NorthRookiePathStone1" then part(row[1],row[2],row[3],row[5],false) end
end
local code=fs.readFile(dir.."Nexus.luau")
local body=assert(code:match("(local v =.-)local function fountainCrown"))
local calls={}
for line in code:gmatch("[^\r\n]+") do
	if line:match("^%s*arcade%(root,") then table.insert(calls,line) end
end
assert(#calls==3)
evaluate(body.."\n"..table.concat(calls,"\n").."\nfinishPavilions(world)")
local v=rb.Vector3.new
local additions=assert(code:match("(local function tempoLanding.-)local function routeInlays"))
evaluate(body..additions.."\ntempoLanding(root,world);junctions(root,world)")
local function count(parent,name)
	local n=0
	for _,node in parent:GetChildren() do
		if node.Name==name then n+=1 end
	end
	return n
end
local function decor(p)
	assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide and not p.CastShadow,p.Name)
end
local highest=0
for rank=1,3 do
	local model=world["AcademyPavilion"..(rank-1)]
	local ridge=model["NorthPavilion"..(rank-1).."Ridge"]
	local saddle=model["Crest saddle"]
	decor(saddle)
	local foot=ridge.CFrame:PointToObjectSpace(saddle.CFrame.Position)
	assert(math.abs(foot.X)<.001 and math.abs(foot.Z)+saddle.Size.Z/2<=ridge.Size.Z/2 and
	  foot.Y-saddle.Size.Y/2<=ridge.Size.Y/2 and foot.Y>0,"Floating saddle")
	assert(count(model,"Fork stem")==rank and count(model,"Fork tine")==rank*2,"Wrong fork count")
	assert(count(model,"Glazed course")==6 and count(model,"Corner fin")==4,"Roof kit gap")
	local top=0
	for _,node in model:GetChildren() do
		if node.Name=="Fork tine" then
			decor(node)
			top=math.max(top,(node.CFrame*v(0,node.Size.Y/2,0)).Y)
		elseif node.Name=="Fork stem" then
			local bottom=node.CFrame*v(0,-node.Size.Y/2,0)
			local socket=model["Crest socket"]
			local delta=socket.CFrame:PointToObjectSpace(bottom)
			assert(math.abs(delta.X)<socket.Size.X/2 and math.abs(delta.Y)<socket.Size.Y/2
				and math.abs(delta.Z)<socket.Size.Z/2,"Fork outside socket")
		end
	end
	assert(top>highest and top>88,"Missing rank silhouette")
	highest=top
	local pad=world["TrainingPad"..rank]
	local badge
	for _,node in root:GetChildren() do
		if node.Name=="Junction_Fork"..rank and node.CFrame.Position.Z< -360 then badge=node end
	end
	assert(badge and count(badge.RouteDial,"Tine")==rank*2,"Pad disagrees with roof")
	local delta=badge.CFrame.Position-pad.CFrame.Position
	assert(math.abs(delta.Y-pad.Size.X/2-.025)<.002 and delta.Magnitude+badge.Size.X/2<30,"Pad mark off deck")
end
local routes=0
for _,node in root:GetChildren() do
	if not node.Name:match("^Junction_") then continue end
	decor(node);routes+=1
	local art=node.RouteDial
	assert(node.CFrame.LookVector.Y<-.999 and not art.AlwaysOnTop and not art.Active and count(art,"Direction")==2,"Bad route dial")
	local heading=node.CFrame.UpVector
	if node.Name=="Junction_Drum" then assert(heading.X>.9,"Drum directs away from amphitheatre") end
	if node.Name=="Junction_Fountain" then
		local plaza=v(-300,32,-300)-node.CFrame.Position
		assert(plaza:Dot(heading)>0,"Reverse mark misses plaza")
	end
end
assert(routes==11 and count(root,"Junction_Drum")==2 and count(root,"Junction_Fountain")==5)
print("PASS 3 rank silhouettes, grounded fork footings, six roof courses each and 11 passive route dials")
local checks=fs.readFile(dir.."check_academy_architecture.luau")
local result=evaluate(checks)
assert(result.corners==64 and result.bays==8 and result.uniforms==3)
local panel=world.AcademyPavilion1.Gable
panel.CFrame+=rb.Vector3.new(0,.2,0)
local ok,err=pcall(evaluate,checks)
assert(not ok and tostring(err):find("Gable floats"),"Unseated roof panel escaped validation")
print("PASS 4 pavilions, 64 corners, 8 windows, 3 uniforms and displaced gable control. Lune only.")
