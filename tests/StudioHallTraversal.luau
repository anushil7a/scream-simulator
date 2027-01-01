-- Run on the server in a disposable, one-player Hall rehearsal.
-- Run unchanged on both builds. Routes start at fixed offsets from the
-- landmarks and use the player's real Humanoid with no jump or sprint.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.GameId==0 and game.PlaceId==0, "Use the server in a disposable local Hall rehearsal")
local players = game.Players:GetPlayers()
assert(#players==1, "Use a solo rehearsal")
local hall = workspace.ScreamSimulatorWorld.Hall
local geometry = hall:FindFirstChild("HallShell") or hall
local character = assert(players[1].Character, "The rehearsal player has no spawned character")
local root = character.HumanoidRootPart
local humanoid = character.Humanoid
assert(not root.Anchored and humanoid.Health>0 and humanoid.WalkSpeed==16, "Use normal walking mode")
local oldPivot, oldOwner = character:GetPivot(), root:GetNetworkOwner()
local auto = root:GetNetworkOwnershipAuto()
local jump = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = {hall}
params.RespectCanCollide = true
local function walk(from, to)
    local distance = (to-from).Magnitude
    local hit = workspace:Blockcast(CFrame.new(from), Vector3.new(4,5,4), to-from, params)
    assert(not hit, "Lane blocked by "..(hit and hit.Instance.Name or ""))
    character:PivotTo(CFrame.lookAt(from,to))
    root.AssemblyLinearVelocity = Vector3.zero
    humanoid:MoveTo(from)
    task.wait(.35)
    local start = os.clock()
    local nextMove = start
    repeat
        local now = os.clock()
        assert(now-start<distance/16+4, "Walk stalled at "..tostring(root.Position))
        assert(humanoid.WalkSpeed==16, "Unexpected speed")
        if now>=nextMove then
            humanoid:MoveTo(to)
            nextMove = now+3
        end
        run.Heartbeat:Wait()
    until (Vector2.new(root.Position.X-to.X,root.Position.Z-to.Z)).Magnitude<1.25
    return {studs=distance, seconds=os.clock()-start}
end
local ok, result = pcall(function()
    root:SetNetworkOwner(nil)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    local turn = hall.ProtectedHallSpawn.Position.Z
    local crossing
    for _,part in hall:GetChildren() do
        if part.Name=="BayCrossing" and part.Position.Z>0 and part.Position.X>0 then crossing=part end
    end
    local x,z = geometry.ArenaFloor.Size.X/2-30,assert(crossing).Position.Z
    local function point(a,b) return Vector3.new(a,3.5,b) end
    local entry = walk(point(0,turn),point(0,hall.PulseRally.RallyRim.Position.Z))
    local desk = walk(point(18,turn),point(18,0))
    local flank = walk(point(18,z),point(x,z))
    return {entryToRally=entry, eastLaneToDesk=desk, eastCrossing=flank}
end)
humanoid:MoveTo(oldPivot.Position)
character:PivotTo(oldPivot)
root.AssemblyLinearVelocity = Vector3.zero
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,jump)
if auto then root:SetNetworkOwnershipAuto() else root:SetNetworkOwner(oldOwner) end
assert(ok,result)
return result
