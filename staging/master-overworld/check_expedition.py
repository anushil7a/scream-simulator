"""Run the staged survey and daily-claim callbacks with local Luau service doubles."""
import subprocess
import tempfile
from pathlib import Path

STAGE = Path(__file__).resolve().parent
PRE = """
local mt={}
mt.__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X^2+t.Y^2+t.Z^2) end end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end}
mt.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
local cf={}
cf.__mul=function(a,b)return CFrame.new(a.Position+b.Position)end
CFrame={new=function(x,y,z)return setmetatable({Position=type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)},cf)end}
CFrame.Angles=function()return CFrame.new()end
Color3={fromRGB=function(...)return {...}end}
Enum={Material={SmoothPlastic="matte",Neon="neon"},Font={},SurfaceGuiSizingMode={},NormalId={},PartType={},ModelStreamingMode={Atomic="atomic"}}
Vector2=Vector3
UDim2={fromScale=function()return {}end}
local function signal()return {Connect=function(self,f)self.fire=f end}end
local service={PlayerRemoving=signal()}
game={GetService=function()return service end}
workspace={Raycast=function(_,o)return {Position=Vector3.new(o.X,o.Y-8,o.Z)}end}
local prompts={}
local instances={}
Instance={new=function(kind)
 local p={ClassName=kind,Triggered=signal(),SetAttribute=function(self,k,v)self[k]=v end}
 table.insert(instances,p)
 if kind=="ProximityPrompt" then table.insert(prompts,p)end
 return setmetatable(p,{__index=function(self,k)if k=="Position" then return self.CFrame.Position end end})
end}
local function avatar()
 local root={Position=Vector3.new(0,0,0)}
 local hum={Health=100}
 local char={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return hum end,
 PivotTo=function(self,c)self.last=c end}
 return {Character=char,SetAttribute=function(self,k,v)self[k]=v end},root,hum
end
"""
CHECK = """
local dailyCount=0
local notices={}
init({},function()dailyCount+=1 end,function(_,message)table.insert(notices,message)end)
local p,root,h=avatar()
local other,root2=avatar()
local shards,dials={},{}
local keeperPrompt
for _,pr in ipairs(prompts)do
 if pr.ActionText=="Attune crystal" then table.insert(shards,pr)
 elseif pr.ActionText=="Travel" then table.insert(dials,pr)
 elseif pr.ObjectText=="Tidekeeper" then keeperPrompt=pr
 elseif pr.ActionText=="Receive daily signal" then
  pr.Triggered.fire(p); assert(dailyCount==0)
  root.Position=pr.Parent.Position; pr.Triggered.fire(p); assert(dailyCount==1)
 end
end
assert(keeperPrompt and keeperPrompt.ActionText=="Talk" and keeperPrompt.MaxActivationDistance==9
 and keeperPrompt.HoldDuration==.45,"Tidekeeper prompt changed")
local torso=keeperPrompt.Parent
local resident=torso.Parent
assert(resident.ClassName=="Model" and resident.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,
 "Tidekeeper prompt and gear do not stream together")
assert(torso.Name=="Tidekeeper coat" and torso.Position.X==111.5 and torso.Position.Y==2 and torso.Position.Z==645,
 "Tidekeeper prompt moved")
local gear=0
for _,part in ipairs(instances) do
 if part.Parent==resident and part.ClassName=="Part" then
  gear+=1
  assert(part.Anchored and not part.CanTouch and part.CanCollide==(part==torso) and part.CanQuery==(part==torso))
  assert(part.Material~=Enum.Material.Neon)
 end
end
assert(gear==24,"Tidekeeper figure streamed separately from one or more pieces")
root.Position=Vector3.new(90,3.5,641);keeperPrompt.Triggered.fire(p);assert(#notices==0)
root.Position=Vector3.new(106,3.5,641);keeperPrompt.Triggered.fire(p)
assert(#notices==1 and string.find(notices[1],"My apprentice spars",1,true),"Tidekeeper approach prompt failed")
print("PASS Tidekeeper atomic wardrobe, sole solid torso and Talk approach")
assert(#shards==6 and #dials==6)
for i,shard in ipairs(shards)do
 local dial=dials[i]
 root.Position=dial.Parent.Position; dial.Triggered.fire(p); assert(not p.Character.last)
 shard.Triggered.fire(p); assert(not p["SurveyedRegion"..i])
 root.Position=shard.Parent.Position; h.Health=0; shard.Triggered.fire(p); assert(not p["SurveyedRegion"..i])
 h.Health=100; shard.Triggered.fire(p); assert(p["SurveyedRegion"..i])
 dial.Triggered.fire(p); assert(not p.Character.last)
 root2.Position=dial.Parent.Position; dial.Triggered.fire(other); assert(not other.Character.last)
 root.Position=dial.Parent.Position; dial.Triggered.fire(p); assert(p.Character.last)
 local crystal=shard.Parent
 local arrival=p.Character.last.Position
 -- Even the tilted crystal fits within its bounding sphere. Keep a 3-stud avatar width clear of it.
 local shardRadius=crystal.Size.Magnitude/2
 assert(arrival.Z-1.5>crystal.Position.Z+shardRadius,"Return arrival overlaps the survey shard")
 assert(arrival.X==crystal.Position.X and math.abs(arrival.Y-crystal.Position.Y-2)<.001
  and arrival.Z==crystal.Position.Z+5,"Return arrival drifted from the verified landing")
 p.Character.last=nil
end
service.PlayerRemoving.fire(p)
dials[6].Triggered.fire(p); assert(not p.Character.last)
print("PASS six survey routes, range, living character, locked/repeat access, player isolation, departure and daily proximity")
"""
if __name__ == "__main__":
    body = (STAGE / "Expedition.luau").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "survey.luau"
        path.write_text(PRE+"\nlocal init=(function()\n"+body+"\nend)()\n"+CHECK, encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        offset = "local arrival=pad.Position+Vector3.new(0,4,5)"
        assert body.count(offset) == 1
        centered = body.replace(offset, "local arrival=pad.Position+Vector3.new(0,4,0)")
        path.write_text(PRE+"\nlocal init=(function()\n"+centered+"\nend)()\n"+CHECK, encoding="utf-8")
        control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
        assert control.returncode and "Return arrival overlaps the survey shard" in control.stderr, control.stderr
        print("PASS centered-return negative control")
