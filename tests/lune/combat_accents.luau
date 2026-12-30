-- Run from checkout with lune run tests/lune/combat_accents.luau.
-- Real renderer, vectors and transforms. Fake local parts, character and
-- camera. No Studio rendering, replication, real hit or timing claims.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local V,C=rb.Vector3,rb.CFrame
local env=table.clone(rb)
local parts={}
local scene={}
env.workspace=scene
env.Instance={new=function(class)
 assert(class=="Part","Unexpected cosmetic class "..class)
 local part={ClassName=class}
 function part:Destroy()
  self.Parent=nil
  self.destroyed=true
 end
 table.insert(parts,part)
 assert(#parts<=8,"Recreated parts instead of reusing the eight visual slots")
 return part
end}
local modulePath="src/StarterPlayer/StarterPlayerScripts/CombatAccents.luau"
local Accents=luau.load(fs.readFile(modulePath),{environment=env})()
local avatar={Parent=scene}
local root={Name="HumanoidRootPart",Parent=avatar,CFrame=C.new(0,4,0),Position=V.new(0,4,0)}
local life={Parent=avatar,Health=100}
local viewer=V.new(0,7,14)
local wall=V.new(0,4,-12)
local normal=V.zAxis
local nan=0/0
local function finite(n)
 return n==n and math.abs(n)<math.huge
end
local function visible()
 local cover,evade=0,0
 for _,part in parts do
  if not part.Parent then continue end
  assert(part.Parent==scene and not part.destroyed,"Invalid owner or resurrected part")
  assert(part.Anchored and part.CanCollide==false and part.CanQuery==false and part.CanTouch==false and not part.CastShadow,
   "Accents changed physics or hit testing")
  local size=part.Size
  assert(size.X>0 and size.Y>0 and size.Z>0 and finite(size.Magnitude),"Invalid accent size")
  assert(part.Transparency>=0 and part.Transparency<=1,"Invalid opacity")
  for _,n in {part.CFrame:GetComponents()} do assert(finite(n),"Non-finite accent transform") end
  if part.Transparency>=1 then continue end
  local pos=part.CFrame.Position
  if (pos-wall).Magnitude<5 then assert(part.Name=="CoverSkim");cover+=1
  elseif (pos-root.Position).Magnitude<5 then assert(part.Name=="CleanEvade");evade+=1
  else error("Accent missed both the contact and defender") end
 end
 return cover,evade
end
local function check(cover,evade,why)
 local a,b=visible()
 assert(a==(cover and 4 or 0) and b==(evade and 4 or 0),("%s: %d wall, %d defender"):format(why,a,b))
 if not cover and not evade then
  for _,part in parts do assert(not part.Parent,"Hidden accents stayed in the scene") end
 end
end
local fx=Accents.new()
local function step(at,sequence,reduced,owner,eye)
 fx:Step(at,root,owner or life,eye or viewer,sequence,reduced==true)
end
check(false,false,"construction")
fx:Cover(wall,normal,7,10)
fx:Evade(life,10)
check(false,false,"events must wait for Step")
step(10.05,7)
check(true,true,"overlapping wall and defender")
step(10.209,7)
check(true,true,"cover disappeared before its deadline")
step(10.215,7)
check(false,true,"cover ended before evade")
step(10.259,7)
check(false,true,"evade disappeared before its deadline")
step(10.265,7)
check(false,false,"evade ended")
local slots=#parts
for sequence=8,35 do
 local t=sequence+10
 fx:Cover(wall,normal,sequence,t)
 fx:Evade(life,t)
 step(t+.04,sequence)
 check(true,true,"reuse")
 step(t+.08,sequence+1)
 check(false,true,"sequence mismatch should only clear cover")
 step(t+.09,sequence)
 check(false,true,"old sequence replayed a cleared impact")
 fx:Clear()
 check(false,false,"explicit clear")
end
assert(#parts==slots,"Repeated effects grew the pool")
-- A fresh cover event during a late evade must not restart the evade.
fx:Evade(life,50)
step(50.05,nil,false,nil,root.Position+V.yAxis*20)
check(false,true,"top-down camera fallback")
fx:Cover(wall,V.yAxis,42,50.16)
step(50.19,42)
check(true,true,"upward surface tangent fallback")
step(50.27,42)
check(true,false,"fresh cover prolonged previous evade")
step(50.38,42)
check(false,false,"late overlap expiry")
local t=60
local function deny(reason,emit,render)
 t+=1
 fx:Clear()
 emit(t)
 render(t+.05)
 check(false,false,reason)
end
local function both(now)
 fx:Cover(wall,normal,48,now)
 fx:Evade(life,now)
end
local function normalStep(now)step(now,48)end
deny("reduced motion",both,function(at)step(at,48,true)end)
step(t+.09,48);check(false,false,"reduced effects replayed on preference change")
deny("late frame",both,function(at)step(at+.3,48)end)
deny("clock moved backwards",both,function(at)step(at-.1,48)end)
deny("invalid frame clock",both,function()step(nan,48)end)
deny("invalid camera",both,function(at)step(at,48,false,nil,V.new(0,nan,0))end)
deny("distant camera",both,function(at)step(at,48,false,nil,V.new(0,4,150))end)
deny("near impact",function(at)fx:Cover(wall,normal,48,at)end,function(at)step(at,48,false,nil,wall+normal)end)
deny("first-person evade",function(at)fx:Evade(life,at)end,function(at)step(at,nil,false,nil,root.Position)end)
deny("wrong cast",function(at)fx:Cover(wall,normal,47,at)end,normalStep)
deny("cast ended",function(at)fx:Cover(wall,normal,48,at)end,function(at)step(at,nil)end)
deny("old character",function(at)fx:Evade(life,at)end,function(at)step(at,nil,false,{Parent=avatar,Health=100})end)
deny("missing root",both,function(at)fx:Step(at,nil,life,viewer,48,false)end)
deny("mismatched avatar",both,function(at)step(at,48,false,{Parent={},Health=100})end)
life.Health=0
deny("dead defender",both,normalStep)
life.Health=100
for _,bad in {"position",V.new(nan,4,-12),V.new(math.huge,4,-12)} do
 deny("invalid position",function(at)fx:Cover(bad,normal,48,at)end,normalStep)
 deny("invalid normal",function(at)fx:Cover(wall,bad,48,at)end,normalStep)
end
deny("zero normal",function(at)fx:Cover(wall,V.zero,48,at)end,normalStep)
deny("missing normal",function(at)fx:Cover(wall,nil,48,at)end,normalStep)
deny("non-unit normal",function(at)fx:Cover(wall,normal*4,48,at)end,normalStep)
for _,bad in {0,-1,3.5,"48",math.huge} do
 deny("invalid matching sequence",function(at)fx:Cover(wall,normal,bad,at)end,function(at)step(at,bad)end)
end
deny("invalid event timestamp",function()fx:Cover(wall,normal,48,nan);fx:Evade(life,nan)end,normalStep)
-- The evade cue belongs to the defender, independent of their own casting.
t+=1
fx:Evade(life,t)
step(t+.04,nil)
check(false,true,"evade without an outgoing cast")
step(t+.08,nil,true)
check(false,false,"comfort toggle during motion")
t+=1
both(t)
step(t+.05,48)
check(true,true,"restart after cancellation")
fx:Destroy()
check(false,false,"destroy")
both(t+.1)
step(t+.15,48)
check(false,false,"late callback after destruction")
for _,part in parts do assert(part.destroyed,"Destroy leaked pooled parts") end
assert(root.Position==V.new(0,4,0) and root.CFrame==C.new(0,4,0) and life.Health==100)
print(("PASS CombatAccents: %d pooled parts, independent 210/260 ms lifetimes, 28 overlaps, comfort, identity, range, invalid geometry and cleanup"):format(slots))
