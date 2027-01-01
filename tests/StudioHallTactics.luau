-- Read-only server probe on an unpublished Hall rehearsal. These casts
-- measure the generated venue, not multiplayer input or damage.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and game.PlaceId==0 and game.GameId==0)
local layout=require(game.ReplicatedStorage.Shared.ResonanceLayout)
local hall=workspace.ScreamSimulatorWorld.Hall
local filter=RaycastParams.new()
filter.FilterType=Enum.RaycastFilterType.Include
filter.FilterDescendantsInstances={hall}
filter.RespectCanCollide=true
local function point(x,z) return Vector3.new(x,3.5,z) end
local function walk(a,b)
 local hit=workspace:Blockcast(CFrame.new(a),Vector3.new(4,5,4),b-a,filter)
 assert(not hit,"Hall clearance blocked by "..(hit and hit.Instance:GetFullName() or ""))
end
local rings,dodges,blocks,flanks=0,0,0,0
for _,bay in layout.Bays do
 if bay.x==0 and bay.z==0 then continue end
 rings+=1
 local centre=point(bay.x,bay.z)
 local start=Vector3.xAxis*layout.Duel.startOffset
 assert(start.Magnitude==12)
 walk(centre-start,centre+start)
 for _,side in {-1,1} do
  local spawn=centre+side*start
  for i=0,11 do
   local angle=i*math.pi/6
   walk(spawn,spawn+Vector3.new(14*math.cos(angle),0,14*math.sin(angle)))
   dodges+=1
  end
  local function offset(x,z) return centre+Vector3.new(x*side,0,z*side) end
  local near,far=offset(28,20),offset(28,35)
  for _,from in {near,far} do
   local to=from==near and far or near
   local hit=workspace:Raycast(from,to-from,filter)
   assert(hit and hit.Instance.Name=="DuelBaffle","Clear shot through duel cover")
   blocks+=1
  end
  for _,x in {18,38} do
   walk(far,offset(x,35))
   walk(offset(x,35),offset(x,20))
   flanks+=1
  end
 end
end
assert(rings==8 and dodges==192 and blocks==32 and flanks==32)
local outer=layout.OuterLane
local covered={{-outer,-232},{-158,-264},{-132,-264},{-108,-244},{-76,-244},{-47,-231},
 {47,-231},{76,-244},{108,-244},{132,-264},{158,-264},{outer,-232}}
for _,side in {-1,1} do
 walk(point(side*outer,-layout.HallEntry.z),point(side*outer,layout.HallEntry.z))
 walk(point(side*outer,-232),point(-side*outer,-232))
 for i=2,#covered do
  local a,b=covered[i-1],covered[i]
  walk(point(side*a[1],a[2]),point(side*b[1],b[2]))
 end
end
local stage=0
for z=-218,-278,-10 do
 local hit=workspace:Raycast(point(-225,z),Vector3.xAxis*450,filter)
 if hit then
  assert(hit.Instance.Name=="StageAmplifier" and (z==-238 or z==-258))
  stage+=1
 end
end
assert(stage==2,"Expected two of seven original rear probes to meet new stacks")
return {rings=rings,dodges=dodges,stopped=blocks,flanks=flanks,stageBroken=stage,returns=2}
