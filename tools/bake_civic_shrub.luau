-- prepare_civic_shrub.py prepends the normalized owner-supplied OBJ.
-- Bake only in disposable Studio; export ServerStorage.CivicShrubs locally.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0)
local groups=game:GetService("HttpService"):JSONDecode(sourceJson)
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("CivicShrubs"),"Shrub template already exists")
local geometry=game:GetService("GeometryService")
local template=Instance.new("Model")
template.Name="CivicShrubs"
local colors={Color3.fromRGB(70,112,62),Color3.fromRGB(93,133,71),Color3.fromRGB(112,149,79),Color3.fromRGB(85,121,66)}
local function unite(parts)
	if #parts==1 then return parts[1] end
	local rest=table.clone(parts)
	table.remove(rest,1)
	local result=geometry:UnionAsync(parts[1],rest,{
		SplitApart=false,RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=Enum.CollisionFidelity.Box,
	})
	assert(#result==1 and result[1]:IsA("UnionOperation"))
	for _,part in parts do part:Destroy() end
	return result[1]
end
for i,group in groups do
	local points,wedges,batches={},{},{}
	for _,p in group.points do table.insert(points,Vector3.new(table.unpack(p))) end
	for _,f in group.faces do
		local a,b,c=points[f[1]],points[f[2]],points[f[3]]
		local ab,bc,ca=(b-a).Magnitude,(c-b).Magnitude,(a-c).Magnitude
		if bc>ab and bc>=ca then a,b,c=b,c,a elseif ca>ab then a,b,c=c,a,b end
		local edge=(b-a).Unit
		local foot=a+edge*(c-a):Dot(edge)
		local rise=c-foot
		for _,corner in {a,b} do
			local run=foot-corner
			if run.Magnitude<.005 or rise.Magnitude<.005 then continue end
			local w=Instance.new("WedgePart")
			w.Size=Vector3.new(.035,rise.Magnitude,run.Magnitude)
			w.CFrame=CFrame.fromMatrix((corner+c)/2,rise.Unit:Cross(run.Unit),rise.Unit,run.Unit)
			w.Anchored=true
			table.insert(wedges,w)
		end
		if #wedges>=50 then table.insert(batches,unite(wedges));table.clear(wedges);task.wait() end
	end
	if #wedges>0 then table.insert(batches,unite(wedges)) end
	local foliage=unite(batches)
	foliage.Name="Foliage"..i
	foliage.Anchored=true
	foliage.CanCollide=false;foliage.CanQuery=false;foliage.CanTouch=false
	foliage.UsePartColor=true;foliage.CastShadow=true
	foliage.Color=colors[i];foliage.Material=Enum.Material.SmoothPlastic
	foliage.Parent=template
end
assert(#template:GetChildren()==4)
template.WorldPivot=CFrame.identity
template.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
template.Parent=storage
return template:GetFullName()
