-- Server in a disposable Master Overworld. Check masonry and the original walking surface.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local w=workspace.ScreamSimulatorWorld
local garden=w.AcademyGarden
local left=w.AcademyPlateau0
local right=w.AcademyPlateau1
assert(math.abs(garden.Position.X-garden.Size.X/2-left.Position.X-left.Size.X/2)<.01,"West Academy slot")
assert(math.abs(garden.Position.X+garden.Size.X/2-right.Position.X+right.Size.X/2)<.01,"East Academy slot")
local model=w.MasterOverworld["Ramp masonry"]
local count=0
local rays=RaycastParams.new()
rays.FilterType=Enum.RaycastFilterType.Include
rays.RespectCanCollide=true
local sideHits,topHits=0,0
for _,deck in {w.AcademyGarden,w.GardenCoast,w.GardenArena} do
    local p=model[deck.Name]
    assert(p:IsA("WedgePart") and p.Anchored and p.CanCollide and not p.CanTouch and p.CanQuery,
        deck.Name.." permits walking into masonry")
    rays.FilterDescendantsInstances={p,deck}
    local toe=deck.CFrame*Vector3.new(0,deck.Size.Y/2,deck.Size.Z/2)
    assert(math.abs(p.CFrame.Position.Y-p.Size.Y/2-toe.Y)<.005,deck.Name.." support off ground")
    for _,side in {-1,1} do
        for i=0,8 do
            local t=i/8-.5
            local point=p.CFrame*(p.Size*Vector3.new(side/2,t,t))
            local localPos=deck.CFrame:PointToObjectSpace(point)
            assert(math.abs(localPos.Y+deck.Size.Y/2)<.005 and math.abs(localPos.Z)<=deck.Size.Z/2+.005
                and math.abs(math.abs(localPos.X)-deck.Size.X/2+.08)<.005,deck.Name.." open ramp flank")
            count+=1
        end
        -- The approach walls stop before the slope reaches the lower grade.
        -- Sample both exposed sides, including the old gap at GardenCoast Z=177.
        local distance=if deck==w.GardenCoast then 27 else 61
        local point=deck.CFrame*Vector3.new(0,deck.Size.Y/2,distance-deck.Size.Z/2)
        local outward=deck.CFrame.RightVector*side
        local origin=Vector3.new(point.X,toe.Y+2,point.Z)+outward*(deck.Size.X/2+1)
        local hit=workspace:Raycast(origin,-outward*2,rays)
        assert(hit and hit.Instance==p and math.abs(hit.Distance-1.08)<.03,"Open side on "..deck.Name)
        sideHits+=1
        for i=1,19 do
            local tread=deck.CFrame*Vector3.new(side*(deck.Size.X/2-1),deck.Size.Y/2,(i/20-.5)*deck.Size.Z)
            local floor=workspace:Raycast(tread+Vector3.yAxis*4,-Vector3.yAxis*5,rays)
            assert(floor and floor.Instance==deck and (floor.Position-tread).Magnitude<.02,"Masonry above deck")
            topHits+=1
        end
    end
end
local court=w.MasterOverworld["Anthem court"]
local ramp=w.GardenArena
local toe=ramp.CFrame*Vector3.new(0,ramp.Size.Y/2,ramp.Size.Z/2)
for _,name in {"Anthem collar","Anthem reveal","Brass fillet","Anthem stage"} do
    local ring=court[name]
    assert(ring.Size.Y/2<=math.abs(ring.CFrame.Position.X-toe.X)+.002,name.." buried by ramp")
end
return {ramps=3,contacts=count,rings=4,sideHits=sideHits,topHits=topHits}
