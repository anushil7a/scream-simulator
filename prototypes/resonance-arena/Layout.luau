-- Authored geometry shared by the standalone draft and guarded combat preview.
local hall={x=0,z=0,width=460,depth=562}
local halfWidth,halfDepth=hall.width/2,hall.depth/2
-- Preserve the full entrance pocket. Stagger the wings beyond the center
-- records to open two crossings without shrinking any cover or record.
local approachZ=halfDepth-145
local Layout={
 Hall=hall,
 ApproachZ=approachZ,
 GalleryZ=-40,
 InnerLane=18,
 OuterLane=halfWidth-30,
 CrossingZ=68,
 OuterGroove=54,
 Practice={x=0,z=halfDepth+172,width=72,depth=48,railHeight=12},
 PracticeEntry={x=0,z=halfDepth+164},
 Combat={minX=-halfWidth+2,maxX=halfWidth-2,minZ=-halfDepth+2,maxZ=halfDepth-2,minY=0,maxY=16},
 Apron={halfWidth=16,startZ=halfDepth-36},
 Desk={x=0,z=0,width=28,depth=8},
 Duel={level=30,startOffset=12,countdown=5,duration=60,search=60,confirm=20,rematch=30,trafficLookahead=1.25},
 HallPortal={x=0,z=halfDepth-15},
 HallEntry={x=0,z=halfDepth-27},
 PracticePortal={x=0,z=halfDepth+189},
 Speakers={},
 Bays={},
}
Layout.Rally={x=hall.x,z=Layout.Apron.startZ-24}
local function cover(x,z,width,height,depth,wing,role)
 table.insert(Layout.Speakers,{x=x,z=z,width=width,height=height,depth=depth,wing=wing,role=role})
end
-- Full-size cover from the original center bay. Four staggered cabinets per
-- surrounding bay leave cross routes clear and give short beams useful cover.
for _,x in {-133,0,133} do
 local rows=x==0 and {-145,0,approachZ} or {-168,0,156}
 for _,z in rows do
  table.insert(Layout.Bays,{x=x,z=z})
  for _,side in {-1,1} do
   for _,endSide in {-1,1} do
    -- Inboard wing pairs sit a step past the gold stacks. Cut across
    -- their backs for cover, then reverse the cut at the crossing.
    local wing=x*side<0
    local reach=wing and 63 or 53
    local offset=wing and z==0 and 55 or 42
    cover(x+side*reach,z+endSide*offset,16,12,7,wing)
    if x==0 and z==0 then cover(side*27,endSide*24,13,10,5) end
   end
  end
 end
end
for _,side in {-1,1} do
 cover(side*28,halfDepth-54,13,10,5)
 -- Guard the entrances to the two cross aisles. Neither blocks the
 -- sightline down the short middle lanes or the long blue route home.
 for _,z in {-83,83} do cover(side*65,z,13,10,5,true) end
end
-- A half-turn swaps both players and both baffles. Offset them from the
-- central gold lanes and keep them off the 67-stud raised vinyl.
local function duelCover(bay)
 for _,side in {-1,1} do
  cover(bay.x+side*28,bay.z+side*30,12,9,4,nil,"duel")
 end
end
for _,bay in Layout.Bays do
 if bay.x~=0 or bay.z~=0 then duelCover(bay) end
end
-- Stage crossing. Sprint straight across at -232, or weave behind
-- both pairs. Keep the center vista and the outer blue lanes open.
for _,side in {-1,1} do
 cover(side*92,-238,16,10,6,nil,"stage")
 cover(side*146,-258,16,10,6,nil,"stage")
end
function Layout.Contains(deck,position)
 return math.abs(position.X-deck.x)<=deck.width/2 and math.abs(position.Z-deck.z)<=deck.depth/2
end
function Layout.ApronFootprint()
 local startZ,endZ=Layout.Apron.startZ,Layout.Combat.maxZ
 return {x=0,z=(startZ+endZ)/2,width=Layout.Apron.halfWidth*2,depth=endZ-startZ}
end
function Layout.IsSafeApron(position)
 return position.Z>=Layout.Apron.startZ and position.Z<=Layout.Combat.maxZ and math.abs(position.X)<=Layout.Apron.halfWidth
end
function Layout.AtApronEdge(position)
 -- Include the local prediction margin and allow for movement quantization.
 return position.Z>=Layout.Apron.startZ-1.75 and position.Z<=Layout.Combat.maxZ
  and math.abs(position.X)<=Layout.Apron.halfWidth+1.75 and not Layout.IsSafeApron(position)
end
-- The back edge is a solid wall. Sweep the three cyan edges so a sprint,
-- dodge or knockback cannot skip the strip between two server samples.
-- A spawn or KO starts inside and may leave normally. No common collision
-- barrier: the adjacent player may already be clear to travel.
function Layout.EnforceApron(s,root,locked,predict)
 local a,b=s.apronPrevious,root.Position
 s.apronPrevious=b
 if not locked or not a or s.flight then return false end
 local front,side,back=Layout.Apron.startZ,Layout.Apron.halfWidth,Layout.Combat.maxZ
 -- The owner stops short of the true edge before replication. Leave the
 -- authoritative line exact, including if already touching an edge.
 local stopFront,stopSide=front-1.5,side+1.5
 if predict and (a.Z<=stopFront or math.abs(a.X)>=stopSide) then
  front,side=stopFront,stopSide
 end
 if math.max(a.Z,b.Z)<front or math.min(a.X,b.X)>side or math.max(a.X,b.X)<-side then return false end
 if Layout.IsSafeApron(a) then return false end
 local dx,dz=b.X-a.X,b.Z-a.Z
 local normal,delta
 if dz>0 and a.Z<=front and b.Z>=front then
  local x=a.X+dx*((front-a.Z)/dz)
  if math.abs(x)<=side then
   normal=Vector3.new(0,0,-1)
   delta=Vector3.new(predict and 0 or x-b.X,0,stopFront-b.Z)
  end
 end
 if not normal and dx~=0 and math.abs(a.X)>=side then
  local sign=math.sign(a.X)
  if b.X*sign<=side then
   local z=a.Z+dz*((sign*side-a.X)/dx)
   if z>=front and z<=back then
    normal=Vector3.new(sign,0,0)
    delta=Vector3.new(sign*stopSide-b.X,0,predict and 0 or z-b.Z)
   end
  end
 end
 -- An airborne player can clear the back wall. Return a rear entry to
 -- the nearer playable side, never into the wall or beyond the deck.
 if not normal and a.Z>back and Layout.IsSafeApron(b) then
  local sign=if b.X<0 then -1 else 1
  normal=Vector3.new(sign,0,0)
  delta=Vector3.new(sign*stopSide-b.X,0,back-3-b.Z)
 end
 if not normal then return false end
 local velocity=root.AssemblyLinearVelocity
 root.CFrame+=delta
 root.AssemblyLinearVelocity=velocity-normal*math.min(0,velocity.X*normal.X+velocity.Z*normal.Z)
 s.apronPrevious=b+delta
 return true
end

return Layout
