-- Solo Studio server, after the staged overworld has finished building.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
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
    local count,bevels,ends=0,0,0
    for _,part in bank:GetChildren() do
        if part.CanCollide then
            local row=tonumber(part.Name:match("^ArenaTier(%d)"))
            assert(row and part.Anchored and part.CanQuery)
            local h=part:IsA("WedgePart") and part.Size.X or part.Size.Y
            assert(math.abs(part.Position.Y-h/2)<.001,"Floating seat")
            assert(math.abs(h-3*(row+1)-side*.007)<.001,"Tread moved")
            if part.Name:match("Bevel$") then
                assert(part:IsA("WedgePart") and part.CFrame.RightVector.Y<-.999)
                bevels+=1
            elseif part.Name:match("End$") then
                ends+=1
            else
                count+=1
            end
        else
            assert(not part.CanQuery and not part.CanTouch,part.Name)
        end
    end
    assert(count==((side==4 or side==6 or side==7) and 10 or 5))
    assert(bevels==((side==1 or side==3) and 5 or 0))
    assert(ends==(side==1 and 2 or 0))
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
-- BossDelivery.client mounts the folder in Workspace only on the viewer's
-- client. Inspect that exact private replica at its original server path.
local players=game:GetService("Players"):GetPlayers()
assert(#players==1,"Run with one solo viewer")
local gui=assert(players[1]:FindFirstChildOfClass("PlayerGui"),"Missing viewer PlayerGui")
local delivery=assert(gui:FindFirstChild("BossDelivery"),"Missing private boss delivery")
assert(delivery:IsA("ScreenGui") and not delivery.Enabled,"Invalid private delivery channel")
local encounters=assert(delivery:FindFirstChild("BossEncounters"),"Missing private encounters")
local aurelia=assert(encounters:FindFirstChild("aurelia"),"Missing private Aurelia replica")
assert(encounters:IsA("Folder") and aurelia:IsA("Model") and aurelia:FindFirstChild("Core"))
local markers=0
for _,p in aurelia:GetChildren() do
    if p.Name=="Boundary" then
        local offset=p.Position-field.Position
        local radius=v(offset.X,0,offset.Z).Magnitude
        assert(math.abs(radius+1-field.Size.Y/2)<.01,"Mismatched radius")
        assert(p.Position.Y-p.Size.Y/2>field.Position.Y+field.Size.X/2,"Buried boundary")
        markers+=1
    end
end
assert(markers==42,"Missing Aurelia boundary")
