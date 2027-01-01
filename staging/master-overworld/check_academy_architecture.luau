-- Read-only, after NexusCity builds in a disposable paired Overworld.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local world=workspace.ScreamSimulatorWorld
local shops=world.MasterOverworld.NexusCity
local v=Vector3.new
local function decorative(p)
	assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery,p.Name.." obstructs gameplay")
end
local report={pavilions=0,gables=0,corners=0,medallions=0,brackets=0,stores=0,bays=0,uniforms=0,roofPieces=0}
for i=0,3 do
	local id="AcademyPavilion"..i
	local model=world[id]
	local deck=model[id.."Roof"]
	local panels=0
	assert(model.ModelStreamingMode==Enum.ModelStreamingMode.Atomic)
	for _,p in model:GetChildren() do
		if p.Name=="Gable" then
			decorative(p)
			assert(p:IsA("WedgePart"))
			local side=p.CFrame.Position.X>deck.CFrame.Position.X and 1 or -1
			local slope=model[id.."RoofSlope"..side]
			for _,x in {-1,1} do
				for _,z in {-1,1} do
					local lo=p.CFrame*(p.Size*v(x,-1,z)/2)
					local hi=p.CFrame*(p.Size*v(x,z,z)/2)
					assert(math.abs(lo.Y-deck.CFrame.Position.Y-deck.Size.Y/2)<.003,"Gable floats above eave")
					local localPos=slope.CFrame:PointToObjectSpace(hi)
					assert(math.abs(localPos.Y+slope.Size.Y/2)<.003 and math.abs(localPos.X)<slope.Size.X/2
						and math.abs(localPos.Z)<slope.Size.Z/2,"Gable misses roof slope")
					if z==1 then assert(math.abs(hi.X-deck.CFrame.Position.X)<.003,"Open seam at ridge") end
					report.corners+=1
				end
			end
			panels+=1
		elseif p.Name=="Oculus" then
			decorative(p)
			assert(p.Shape==Enum.PartType.Cylinder and p.CFrame.Position.Y>62)
			local outer=math.abs(p.CFrame.Position.Z-deck.CFrame.Position.Z)
			assert(math.abs(outer-p.Size.X/2-deck.Size.Z/2)<.003,"Detached oculus")
			report.medallions+=1
		elseif p.Name=="Timber bracket" then
			decorative(p)
			local top=p.CFrame*v(0,0,-p.Size.Z/2)
			local foot=p.CFrame*v(0,0,p.Size.Z/2)
			assert(math.abs(top.Y-deck.CFrame.Position.Y+deck.Size.Y/2)<.003,"Unsupported canopy")
			local anchored=false
			for _,column in model:GetChildren() do
				if not column.Name:match("^"..id.."Column") then continue end
				local offset=column.CFrame:PointToObjectSpace(foot)
				if math.abs(math.abs(offset.X)-column.Size.X/2)<.003 and math.abs(offset.Z)<.003
					and math.abs(offset.Y)<column.Size.Y/2 then anchored=true end
			end
			assert(anchored,"Bracket misses column")
			report.brackets+=1
		elseif p.Name:match("^"..id..".+") then
			assert(p.CanCollide and p.CanQuery and p.CustomPhysicalProperties,"Structural physics lost")
		end
	end
	assert(panels==4,"Missing gable pair at "..id)
	report.gables+=panels
	report.pavilions+=1
end
assert(report.medallions==8 and report.brackets==16)
for name,details in {BeamAtelier={3,"Ear defenders","AcousticFin",5},
	ColourHouse={2,"Enamel comb","Enamel fan",6},QuestExchange={1,"Dispatch visor","Seal socket",1}} do
	local shop=shops[name]
	local attendant=shop.Attendant
	local feature=assert(attendant:FindFirstChild(details[2]),name.." missing uniform")
	decorative(feature)
	local head=attendant.Head
	assert((feature.CFrame.Position-head.CFrame.Position).Magnitude<1.4 and head:FindFirstChildOfClass("ProximityPrompt"))
	report.uniforms+=1
	local bays,pieces=0,0
	local crown=shop.Crown
	local roofTop=crown.CFrame.Position.Y+crown.Size.Y/2
	for _,p in shop:GetChildren() do
		if p.Name=="Studio light" or p.Name=="Studio pier" then
			decorative(p)
			assert(p.CFrame.Position.Y-p.Size.Y/2>=42.49,"Trim over store entrance")
			local a=shop.SignRail
			assert(p.CFrame.Position.Z-p.Size.Z/2>a.CFrame.Position.Z-a.Size.Z/2
				or p.CFrame.Position.Y-p.Size.Y/2>a.CFrame.Position.Y+a.Size.Y/2,"Trim over lettering")
			if p.Name=="Studio light" then bays+=1 end
		elseif p.Name==details[3] then
			decorative(p)
			local foot=p.CFrame*v(0,-p.Size.Y/2,0)
			local offset=crown.CFrame:PointToObjectSpace(foot)
			assert(foot.Y<=roofTop+.002 and foot.Y>roofTop-.5 and math.abs(offset.X)<crown.Size.X/2
				and math.abs(offset.Z)<crown.Size.Z/2,"Unseated roof detail on "..name.." at "..tostring(offset))
			pieces+=1
		end
	end
	assert(pieces==details[4])
	report.roofPieces+=pieces
	assert(bays==2*(details[1]-(name=="QuestExchange" and 0 or 1)))
	report.bays+=bays
	report.stores+=1
end
return report
