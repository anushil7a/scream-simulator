-- In a solo rehearsal. Automatic movement exercises ordinary Roblox physics.
-- Set network ownership only for the trial. No flight, sprint, boosts or teleport
-- between landings. Start once at the approach, walk and jump in both directions.
local run=game:GetService("RunService")
local players=game:GetService("Players")
assert(run:IsServer() and run:IsStudio() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true and #players:GetPlayers()==1)
local settings=require(game.ServerScriptService.TravelSettings)
assert(settings.rehearsal and not settings.persistent and settings.source==0 and settings.destination==0)
local chain=workspace.ScreamSimulatorWorld.MasterOverworld["Astral Chains"]
local player=players:GetPlayers()[1]
local char=player.Character
local h,r=char.Humanoid,char.HumanoidRootPart
assert(h.Health>0 and not r.Anchored and not h.Sit and h.WalkSpeed==16 and not player:GetAttribute("TestFlight"))
local start,auto,owner=char:GetPivot(),r:GetNetworkOwnershipAuto(),r:GetNetworkOwner()
local rows={walk=h.WalkSpeed,jump=h.JumpPower,gravity=workspace.Gravity,landings={}}
local function flat(v)return Vector3.new(v.X,0,v.Z)end
local function pad(i)return chain["Beat"..i]end
local function waitUntil(label,condition)
    local deadline=os.clock()+3
    repeat
        run.Heartbeat:Wait()
        assert(h.Health>0 and player.Character==char and h.WalkSpeed==16 and #players:GetPlayers()==1)
        if condition() then return end
    until os.clock()>deadline or r.Position.Y<29
    error(label.." at "..tostring(r.Position))
end
local floor=RaycastParams.new()
floor.FilterType=Enum.RaycastFilterType.Include
floor.FilterDescendantsInstances={workspace.ScreamSimulatorWorld}
floor.RespectCanCollide=true
local function stopOn(i)
    waitUntil("missed "..i,function()
        return h.FloorMaterial~=Enum.Material.Air and math.abs(r.AssemblyLinearVelocity.Y)<.15
            and flat(r.Position-pad(i).Position).Magnitude<1.35
    end)
    task.wait(.12)
    local hit=workspace:Raycast(r.Position,-Vector3.yAxis*6,floor)
    assert(hit and hit.Instance==pad(i),"wrong landing "..i)
end
local function cross(i,j)
    local to=pad(j).Position
    h:MoveTo(to)
    waitUntil("takeoff "..i,function()return flat(to-r.Position).Magnitude<7.49 end)
    local t=os.clock()
    local launch=flat(r.Position-pad(i).Position).Magnitude
    h.Jump=true
    waitUntil("air "..i,function()return r.AssemblyLinearVelocity.Y>10 end)
    stopOn(j)
    table.insert(rows.landings,{index=j,elapsed=os.clock()-t,runUp=launch})
end
local ok,err=pcall(function()
    r:SetNetworkOwner(nil)
    char:PivotTo(pad(0).CFrame+Vector3.yAxis*5)
    r.AssemblyLinearVelocity=Vector3.zero
    stopOn(0)
    local t=os.clock()
    for i=0,14 do cross(i,i+1) end
    rows.outbound=os.clock()-t
    t=os.clock()
    for i=15,1,-1 do cross(i,i-1) end
    rows.inbound=os.clock()-t
end)
rows.passed=ok
if not ok then rows.error=tostring(err) end
if player.Character==char and h.Health>0 and r.Parent then
    h:MoveTo(start.Position)
    char:PivotTo(start)
    r.AssemblyLinearVelocity=Vector3.zero
    if auto then r:SetNetworkOwnershipAuto() else r:SetNetworkOwner(owner) end
    rows.restored=true
end
return game.HttpService:JSONEncode(rows)
