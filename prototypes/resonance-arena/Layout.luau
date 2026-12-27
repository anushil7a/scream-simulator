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
 CrossingZ=68,
 OuterGroove=54,
 Practice={x=0,z=halfDepth+172,width=72,depth=48,railHeight=12},
 PracticeEntry={x=0,z=halfDepth+164},
 Combat={minX=-halfWidth+2,maxX=halfWidth-2,minZ=-halfDepth+2,maxZ=halfDepth-2,minY=0,maxY=16},
 Apron={halfWidth=16,startZ=halfDepth-36},
 Desk={x=0,z=0,width=28,depth=8},
 HallPortal={x=0,z=halfDepth-15},
 HallEntry={x=0,z=halfDepth-27},
 PracticePortal={x=0,z=halfDepth+189},
 Speakers={},
 Bays={},
}
Layout.Rally={x=hall.x,z=Layout.Apron.startZ-24}
local function cover(x,z,width,height,depth)
 table.insert(Layout.Speakers,{x=x,z=z,width=width,height=height,depth=depth})
end
-- Full-size cover from the original center bay. Four staggered cabinets per
-- surrounding bay leave cross routes clear and give short beams useful cover.
for _,x in {-133,0,133} do
 local rows=x==0 and {-145,0,approachZ} or {-168,0,156}
 for _,z in rows do
  table.insert(Layout.Bays,{x=x,z=z})
  for _,side in {-1,1} do
   for _,endSide in {-1,1} do
    cover(x+side*53,z+endSide*42,16,12,7)
    if x==0 and z==0 then cover(side*27,endSide*24,13,10,5) end
   end
  end
 end
end
for _,side in {-1,1} do
 cover(side*28,halfDepth-54,13,10,5)
 for _,z in {-86,86} do cover(side*(halfWidth-61),z,13,10,5) end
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
return Layout
