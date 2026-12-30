-- Exercise production layers against animated face doubles and real CFrame math.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/RunAnimation.client.luau"):gsub("\r","")
local function section(a,b)
 local i=assert(source:find(a,1,true))
 return source:sub(i,assert(source:find(b,i+1,true))-1)
end
local expression,restore,brace=luau.load(section("local function ease(","end\n").."end\n"..
 section("local function releaseFace(","local function heading(").."return expression,releaseFace,brace",
 {environment={CFrame=rb.CFrame}})()
local attrs={Parent=true,JawDrop=0,LeftCheekRaiser=.1,RightCheekRaiser=0,LeftBrowLowerer=.96,RightBrowLowerer=.2,LeftLipStretcher=0,RightLipStretcher=0}
attrs.LeftLipCornerDown=0;attrs.RightLipCornerDown=0
local rig={face=attrs}
local last=0
for i=0,3 do
 rig.effort=i/3
 expression(rig,1,.7,false)
 assert(attrs.JawDrop>last and attrs.JawDrop<=1 and attrs.LeftBrowLowerer==.96)
 assert(attrs.RightCheekRaiser>0 and attrs.RightBrowLowerer>.2)
 last=attrs.JawDrop
 restore(rig)
 assert(attrs.JawDrop==0 and attrs.LeftCheekRaiser==.1 and attrs.RightBrowLowerer==.2)
end
expression(rig,1,.1,true)
local still=attrs.JawDrop
restore(rig)
expression(rig,1,2,true)
assert(attrs.JawDrop==still)
attrs.JawDrop=.42
attrs.Parent=nil
restore(rig)
assert(attrs.LeftLipCornerDown==0 and attrs.RightLipCornerDown==0,"Detached head inherited the expression")
assert(attrs.JawDrop==.42,"Overrode a competing expression")
expression({},1,.1,false)
for _,angle in {-.72,0,.72} do
 for _,time in {0,.08,.2,.8,3.9} do
  local joints={}
  local function apply(key,offset) joints[key]=(joints[key] or rb.CFrame.identity)*offset end
  brace(apply,time,1,false,true,1,{Parent=true},angle)
  local face=joints.Waist*joints.Neck
  assert(math.abs(face.LookVector.Y-math.sin(angle))<.001)
  assert(not joints.RightShoulder,"Covered the gear arm")
 end
end
print("PASS four efforts, existing face animation, comfort, static heads, up/down aim and occupied arm")
