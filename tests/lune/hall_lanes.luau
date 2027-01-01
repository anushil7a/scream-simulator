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
local function open(x,z,u,v,pad,withoutBaffles)
 for _,b in obstacles do
  if withoutBaffles and b.role=="duel" then continue end
  if intersects(x,z,u-x,v-z,b,pad) then return false end
 end
 return true
end
table.insert(obstacles,layout.Desk)
table.insert(obstacles,{x=-42,z=layout.Apron.startZ-11,width=1.35,depth=1.05})
local function checkDuel(bay)
 local start=layout.Duel.startOffset
 assert(start*2==24 and combat.Stats(layout.Duel.level,.5).range>start*2)
 local x,z=bay.x,bay.z
 assert(open(x-start,z,x+start,z,2),"Opening duel line obstructed")
 for _,side in {-1,1} do
  local px=x+side*start
  for degree=0,355,5 do
   local a=math.rad(degree)
   assert(open(px,z,px+14*math.cos(a),z+14*math.sin(a),2),"First dodge blocked")
  end
  local edge=x+side*28
  local farZ,nearZ=z+side*35,z+side*20
  assert(open(edge,nearZ,edge,farZ,0,true),"Baseline already blocked")
  assert(not open(edge,nearZ,edge,farZ,0),"Baffle cannot stop a level-one beam")
  assert(open(px,z,px,farZ,2) and open(px,farZ,edge,farZ,2),"No protected approach")
  for _,dx in {18,38} do
   local escape=x+side*dx
   assert(dx^2+35^2<(layout.OuterGroove-2)^2,"Flank leaves duel")
   assert(open(edge,farZ,escape,farZ,2) and open(escape,farZ,escape,nearZ,2),"Dead-end cover")
   assert(open(escape,farZ,edge,farZ,0),"No point-blank counter")
  end
 end
end
local rings=0
for _,bay in layout.Bays do
 if bay.x~=0 or bay.z~=0 then checkDuel(bay);rings+=1 end
end
assert(rings==8)
print("PASS 8 mirrored bays, 1152 dodge sweeps, 16 new shot breaks and 32 escape paths")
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
-- Check both directions through the rear strip. Sample one-stud travel
-- intervals against head-on and oblique fire from the arena side.
local outer=layout.OuterLane
local quick={{-outer,-232},{outer,-232}}
local covered={{-outer,-232},{-158,-264},{-132,-264},{-108,-244},{-76,-244},{-47,-231},
 {47,-231},{76,-244},{108,-244},{132,-264},{158,-264},{outer,-232}}
local function stageSurvey(path,side,range,angle)
 local dx,dz=range*math.sin(angle),range*math.cos(angle)
 local distance,cover,exposure=0,0,0
 for i=2,#path do
  local a,b=path[i-1],path[i]
  local x,z,u,v=side*a[1],a[2],side*b[1],b[2]
  assert(open(x,z,u,v,2),"Stage crossing blocked")
  local span=math.sqrt((x-u)^2+(z-v)^2)
  local steps=math.ceil(span)
  distance+=span
  for k=1,steps do
   local t=(k-.5)/steps
   local px,pz=x+(u-x)*t,z+(v-z)*t
   if open(px,pz,px+dx,pz+dz,0) then exposure+=span/steps end
   for _,s in layout.Speakers do
    if s.role=="stage" and intersects(px,pz,dx,dz,s,0) then cover+=span/steps;break end
   end
  end
 end
 return distance,cover,exposure
end
for _,speaker in layout.Speakers do
 if speaker.role=="stage" then
  assert(speaker.height>=8 and math.abs(speaker.x)+speaker.width/2<outer-4)
  for _,bay in layout.Bays do
   local x=math.max(0,math.abs(speaker.x-bay.x)-speaker.width/2)
   local z=math.max(0,math.abs(speaker.z-bay.z)-speaker.depth/2)
   assert(x*x+z*z>(layout.OuterGroove+2)^2)
  end
 end
end
assert(open(0,-190,0,-275,2),"Central stage sightline lost")
for _,side in {-1,1} do
 assert(open(side*outer,-entry,side*outer,entry,2),"Return lane obstructed")
 for _,level in {1,100} do
  local range=combat.Stats(level,1).range
  for _,theta in {0,-30,30} do
   local direct,fast,quickOpen=stageSurvey(quick,side,range,math.rad(theta))
   local extended,shelter,wingOpen=stageSurvey(covered,side,range,math.rad(theta))
   assert(direct<extended and fast==0 and shelter>=55,"No rear crossing tradeoff")
   assert(wingOpen/extended<quickOpen/direct,"Detour did not improve cover fraction")
   if theta==0 then assert(wingOpen<quickOpen,"Detour increased head-on exposure") end
   if side==1 then
    print(string.format("Rear L%d %d deg: %.1f vs %.1f studs, %.1f screened by stacks; all cover open %.1f vs %.1f (walk %.2fs vs %.2fs)",
     level,theta,direct,extended,shelter,quickOpen,wingOpen,quickOpen/16,wingOpen/16))
   end
  end
 end
end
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
