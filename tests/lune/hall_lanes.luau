-- Deterministic plan-view sweep of the production Hall. Geometry, not physics.
local layout=require("../../prototypes/resonance-arena/Layout")
local combat=require("../../src/ReplicatedStorage/Shared/VoiceCombat")
local function intersects(x,z,dx,dz,b,pad)
 local a,c=0,1
 local function clip(p,d,extent)
  if d==0 then return math.abs(p)<=extent end
  local low,high=(-extent-p)/d,(extent-p)/d
  a,c=math.max(a,math.min(low,high)),math.min(c,math.max(low,high))
  return a<=c
 end
 return clip(x-b.x,dx,b.width*.5+pad) and clip(z-b.z,dz,b.depth*.5+pad)
end
local obstacles=table.clone(layout.Speakers)
table.insert(obstacles,layout.Desk)
table.insert(obstacles,{x=-42,z=layout.Apron.startZ-11,width=1.35,depth=1.05})
local function survey(route,side,level,eye)
 local range=combat.Stats(level,1).range
 local length,exposed,longest,run=0,0,0,0
 for i=2,#route do
  local p,q=route[i-1],route[i]
  local x,z=p[1]*side,p[2]
  local dx,dz=q[1]*side-x,q[2]-z
  for _,b in obstacles do
   assert(not intersects(x,z,dx,dz,b,2), string.format("4x4 blocked leg %d, x=%d z=%d",i,b.x,b.z))
  end
  local span=math.sqrt(dx*dx+dz*dz)
  local steps=math.ceil(span)
  for n=1,steps do
   local t=(n-.5)/steps
   local u,v=x+dx*t,z+dz*t
   assert(math.abs(u)<layout.Combat.maxX-2 and math.abs(v)<layout.Combat.maxZ-2)
   if layout.IsSafeApron({X=u,Z=v}) then continue end
   -- Sample one-stud movement at full range against stage-side fire.
   -- Mark a section protected only when a physical baffle interrupts it.
   local blocked=false
   for _,b in layout.Speakers do
    if b.height>eye and intersects(u,v,0,-range,b,0) then blocked=true;break end
   end
   if blocked then run=0 else
    run+=span/steps
    longest=math.max(longest,run)
    exposed+=span/steps
   end
  end
  length+=span
 end
 return length,exposed,longest
end
local entry,cross=layout.HallEntry.z,layout.CrossingZ
local middle={{0,entry},{0,cross}}
local wing={{0,entry},{0,236},{28,234},{38,234},{40,210},{53,188},{65,188},{65,124},
 {53,124},{53,104},{65,104},{65,88},{54,88},{54,cross},{0,cross}}
local home={{0,cross},{layout.OuterLane,cross},{layout.OuterLane,entry},{0,entry}}
for _,level in {1,100} do
 local m,open,run=survey(middle,1,level,5)
 local w,exposed,streak=survey(wing,1,level,5)
 assert(w>m and open>=m-10 and streak<run*.75 and exposed/w<open/m-.15)
 for _,side in {-1,1} do
  for _,eye in {3,7} do
   local l,e,r=survey(wing,side,level,eye)
   assert(l==w and e==exposed and r==streak)
  end
  assert(survey(home,side,level,5)>m)
 end
 print(string.format("Hall level %d middle vs wings: %.1f/%.1f studs, walk %.1f/%.1fs, exposed %.1f/%.1f, longest %.1f/%.1f",
  level,m,w,m/16,w/16,open,exposed,run,streak))
end
table.insert(obstacles,{x=54,z=cross,width=5,depth=3})
assert(not pcall(survey,wing,1,100,5),"missed blocked crossing")
print("PASS bilateral Hall flanks, gold push, blue returns and negative control")
