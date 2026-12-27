-- Disposable Master Overworld server only, after Districts has finished.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.GameId==0 and game.PlaceId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
local world=workspace.ScreamSimulatorWorld
local art=world.MasterOverworld["Pitch · soundwave mural"]
local west,east=world.VolcanoPlateau2,world.VolcanoPlateau0
local lawn=world.FootballLawn
local function near(a,b)
    return math.abs(a-b)<.002
end
assert(art.ModelStreamingMode==Enum.ModelStreamingMode.Atomic)
assert(near(west.Position.X+west.Size.X/2,east.Position.X-east.Size.X/2))
assert(near(west.Position.X-west.Size.X/2,20) and near(east.Position.X+east.Size.X/2,280))
for _,shelf in {west,east} do
    assert(shelf.CanCollide and shelf.CFrame.Rotation==CFrame.identity)
    assert(near(shelf.Position.Z+shelf.Size.Z/2,126) and near(shelf.Position.Y,16) and near(shelf.Size.Y,32))
end
local board=art.Enamel
local lost = require(game.ReplicatedStorage.Shared.CompactLayout).Soccer.lost
local third = board.CFrame:PointToObjectSpace(lost[3])
assert(third.Z>2 and third.Z<6 and math.abs(third.X)<board.Size.X/2,
    "Third lost ball is no longer by the soundwave mural")
assert(near(board.Position.X,144) and near(board.Position.X,lawn.Position.X) and near(board.Position.Y,16))
assert(near(board.Size.X,220) and near(board.Size.Y,26) and near(board.Size.Z,.18))
local face=board.Score
assert(face.Face==Enum.NormalId.Back and not face.Active and not face.AlwaysOnTop)
assert(face.CanvasSize==Vector2.new(1760,208) and face.Ball.Position==UDim2.fromOffset(880,104))
local beats,stitches=0,0
for _,stroke in face:GetChildren() do
    assert(stroke:IsA("Frame") and not stroke.Active and not stroke.Selectable and not stroke.Interactable)
    if stroke.Name=="Beat" then beats+=1 end
    if stroke.Name=="Stitch" then stitches+=1 end
end
assert(beats==26 and stitches==5 and #face:GetChildren()<=76)

local blocks=art:GetChildren()
assert(#blocks==13)
for i,part in blocks do
    assert(part:IsA("Part") and part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
    assert(part.CFrame.Rotation==CFrame.identity and not part.CastShadow and part.Material~=Enum.Material.Neon)
    local lo,hi=part.Position-part.Size/2,part.Position+part.Size/2
    assert(lo.X>=26 and hi.X<=262 and lo.Y>.39 and hi.Y<31.61 and hi.Z<126.65,part.Name)
    local supported=near(lo.Z,126)
    for j,other in blocks do
        if i==j then continue end
        local a,b=other.Position-other.Size/2,other.Position+other.Size/2
        if other.Name=="Pier" and near(lo.Z,b.Z) and lo.X>=a.X and hi.X<=b.X and lo.Y>=a.Y and hi.Y<=b.Y then
            supported=true
        end
        local overlap=hi:Min(b)-lo:Max(a)
        assert(math.min(overlap.X,overlap.Y,overlap.Z)<.002,"Overlapping mural elements")
    end
    assert(supported,"Unseated mural element "..part.Name)
end
-- Cover the full relief depth plus space beyond the trim, excluding the
-- contact plane itself. A shifted palm or planter must not enter this strip.
local params=OverlapParams.new()
params.RespectCanCollide=true
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={world}
local hits=workspace:GetPartBoundsInBox(CFrame.new(144,16,126.55),Vector3.new(236,31.2,1),params)
assert(#hits==0,"Pitch wall clearance blocked by "..(hits[1] and hits[1].Name or "prop"))
return {parts=#blocks,beats=beats,stitches=stitches}
