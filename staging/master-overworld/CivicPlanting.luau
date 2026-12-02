-- Place the supplied KayKit bush in the existing Nexus and Academy beds.
local template=script.Parent:FindFirstChild("CivicShrubs")
if template and not template:IsA("Model") then template=nil end

return function(id,district,position,size)
	if not template then return false end
	local round=id:match("^(LandmarkPlazaGarden[%-%d_]+)Cypress2$")
	local court,lobe=id:match("^NorthCourtShrub([0-3])([AB])$")
	if not round and not court then return false end
	if lobe=="B" then
		-- Each rectangular bed takes one broad four-crown plant in place of two balls.
		local shrub=district:FindFirstChild("NorthCourtShrub"..court.."A")
		return shrub~=nil and shrub:IsA("Model")
	end
	local soil=district:FindFirstChild(round and round.."Soil" or "NorthCourtSoil"..court)
	if not soil or not soil:IsA("BasePart") then return false end

	local top=soil.Position.Y+(round and soil.Size.X or soil.Size.Y)/2
	local x,z=position.X,position.Z
	local yaw=(soil.Position.X*13+soil.Position.Z*23)%360
	local height
	if round then
		height=size.Y*(.60+(yaw%15)/180)
	else
		x,z=soil.Position.X,soil.Position.Z
		height=math.clamp(size.Y*.63,3.5,3.9)
	end
	local plant=template:Clone()
	plant.Name=id
	plant:ScaleTo(height/4)
	plant:PivotTo(CFrame.new(x,top-.09,z)*CFrame.Angles(0,math.rad(yaw),0))
	plant.Parent=district
	return true
end
