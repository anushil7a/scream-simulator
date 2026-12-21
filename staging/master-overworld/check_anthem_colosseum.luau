-- Local Studio server, after the staged overworld has finished building.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0)
local world=workspace.ScreamSimulatorWorld
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={world}
params.RespectCanCollide=true
local v=Vector3.new
local function aisle(start,travel,size)
    local hit=workspace:Blockcast(CFrame.new(start),size,travel,params)
    assert(not hit,"Blocked by "..(hit and hit.Instance.Name or ""))
    for i=0,10 do
        local floor=workspace:Raycast(start+travel*(i/10),v(0,-6,0),params)
        assert(floor and math.abs(floor.Position.Y)<.1,"Uneven approach")
    end
end
aisle(v(-330,5,-45),v(0,0,105),v(22,9,1))
aisle(v(-500,5,120),v(107,0,0),v(1,9,22))
aisle(v(-430,5,132),v(0,0,138),v(12,9,1))
local stage=world.MasterOverworld
assert(stage:FindFirstChild("NexusCity"),"Incomplete world")
for _,side in {0,1,3,4,5,6,7} do
    local bank=stage["Anthem gallery "..side]
    local count=0
    for _,part in bank:GetChildren() do
        if part.CanCollide then
            local row=tonumber(part.Name:match("^ArenaTier(%d)"))
            assert(row and part.Anchored and part.CanQuery)
            assert(math.abs(part.Position.Y-part.Size.Y/2)<.001,"Floating seat")
            assert(math.abs(part.Size.Y-3*(row+1)-side*.007)<.001,"Tread moved")
            count+=1
        else
            assert(not part.CanQuery and not part.CanTouch,part.Name)
        end
    end
    assert(count==((side==4 or side==6 or side==7) and 10 or 5))
end
for i=0,3 do
    local cover=world["ArenaCover"..i]
    local x,z=i%2==0 and -50 or 50,i<2 and -50 or 50
    assert(cover.Position==v(-330+x,3,120+z) and cover.Size==v(12,6,12))
    local hit=workspace:Raycast(v(-330,3,120),v(x,0,z),params)
    assert(hit and hit.Instance==cover,"Missing cover")
end
local court=stage["Anthem court"]
for _,p in court:GetChildren() do
    assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery,p.Name)
end
local soffit=world.Map10Finishing.Stadium.StadiumWestSoffit
assert(math.abs(soffit.Position.Z-120)-soffit.Size.X/2>=12.99,"Low lintel over west gate")
local field=court["Anthem stage"]
local markers=0
for _,p in world.BossEncounters.aurelia:GetChildren() do
    if p.Name=="Boundary" then
        local offset=p.Position-field.Position
        local radius=v(offset.X,0,offset.Z).Magnitude
        assert(math.abs(radius+1-field.Size.Y/2)<.01,"Mismatched radius")
        assert(p.Position.Y-p.Size.Y/2>field.Position.Y+field.Size.X/2,"Buried boundary")
        markers+=1
    end
end
assert(markers==42,"Missing Aurelia boundary")
