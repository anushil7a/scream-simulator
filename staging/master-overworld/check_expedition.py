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
Enum={Material={},Font={},SurfaceGuiSizingMode={},NormalId={},PartType={}}
Vector2=Vector3
UDim2={fromScale=function()return {}end}
local function signal()return {Connect=function(self,f)self.fire=f end}end
local service={PlayerRemoving=signal()}
game={GetService=function()return service end}
workspace={Raycast=function(_,o)return {Position=Vector3.new(o.X,o.Y-8,o.Z)}end}
local prompts={}
Instance={new=function(kind)
 local p={Triggered=signal(),SetAttribute=function(self,k,v)self[k]=v end}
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
init({},function()dailyCount+=1 end,function()end)
local p,root,h=avatar()
local other,root2=avatar()
local shards,dials={},{}
for _,pr in ipairs(prompts)do
 if pr.ActionText=="Attune crystal" then table.insert(shards,pr)
 elseif pr.ActionText=="Travel" then table.insert(dials,pr)
 elseif pr.ActionText=="Receive daily signal" then
  pr.Triggered.fire(p); assert(dailyCount==0)
  root.Position=pr.Parent.Position; pr.Triggered.fire(p); assert(dailyCount==1)
 end
end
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
 assert((p.Character.last.Position-shard.Parent.Position).Magnitude<4)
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
