"""Optional Lune check for the staged market. No Roblox services or saves."""

import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from build import prepare_overworld

ROOT = Path(__file__).resolve().parents[2]
HARNESS = r'''
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local shell=rb.Instance.new("Folder")
local stage=rb.Instance.new("Folder")
stage.Parent=shell
local env={}
for _,n in {"Enum","UDim2","CFrame","Color3","Instance","Vector3"} do env[n]=rb[n] end
local make=luau.load([====[MARKET]====],{environment=env})()
local data=luau.load([====[return {ROWS}]====],{environment=env})()
for _,r in data do
 local p=rb.Instance.new("Part")
 p.Name=r.id;p.CanCollide=true;p.Size=r.size;p.Position=r.position;p.CFrame=rb.CFrame.new(r.position);p.Parent=shell
end
make(stage)
local function near(a,b) assert(math.abs(a-b)<.001,tostring(a).." vs "..tostring(b)) end
local count=0
local checks={["CITRUS BEAT"]="OrchardFruit",["CAFÉ TEMPO"]="EspressoCup",["HONEY BUN"]="Brioche",["FROST POP"]="FrozenJuice"}
assert(#stage:GetChildren()==4)
for _,booth in stage:GetChildren() do
 local id=assert(checks[booth.Name]);checks[booth.Name]=nil
 local center=booth.Worktop.CFrame.Position
 near(center.Y+.12,18.94)
 local parts={}
 local textCount=0
 for _,p in booth:GetDescendants() do
  if p:IsA("TextLabel") then assert(p.Text==booth.Name);textCount+=1 end
  if not p:IsA("BasePart") then continue end
  assert(not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Anchored,p.Name)
  parts[p.Name]=(parts[p.Name] or 0)+1
  count+=1
  local f=p.CFrame
  local bottom=(f.Position.Y-16)-p.Size.Y/2
  if p.Name=="EspressoCup" or p.Name=="CupLid" or p.Name=="CupSleeve" then
   assert(p.Shape==rb.Enum.PartType.Cylinder)
   assert(f.RightVector.Y>.999,"Sideways cup");near(p.Size.Y,p.Size.Z)
   bottom=f.Position.Y-16-p.Size.X/2
   if p.Name=="EspressoCup" then near(bottom,3.08) end
   if p.Name=="CupLid" then assert(math.abs(bottom-4.20)<.001,"Floating lid") end
  elseif p.Name=="OrchardFruit" or p.Name=="Brioche" or p.Name=="PopStick" then near(bottom,3.08)
  elseif p.Name=="Scallop" then
   assert(math.abs(bottom-6.48)<.001 and p.Size.Z<p.Size.Y,"Folded hem")
   assert(p:FindFirstChildOfClass("SpecialMesh").MeshType==rb.Enum.MeshType.Sphere)
  end
  local half=p.Size*.5
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local q=f*rb.Vector3.new(x*half.X,y*half.Y,z*half.Z)
   assert(math.abs(q.X-center.X)<7 and math.abs(q.Z-center.Z)<4.5 and q.Y>=15.999 and q.Y<25,p.Name.." corner "..tostring(q))
  end end end
 end
 assert(textCount==2 and parts.Canvas==14 and parts.Scallop==14 and parts[id]>=6 and parts.ServingTray==2)
 print(booth.Name,#booth:GetChildren(),center)
end
assert(not next(checks))
assert(count<=272,"Trim budget exceeded")
print("PASS market props",count,"parts, 8 signs, 56 scallops, no added collision")
'''


def run():
    with TemporaryDirectory() as directory:
        folder = Path(directory)
        shutil.copytree(ROOT / "src", folder / "src")
        prepare_overworld(folder, local_review=True)
        server = folder / "src/ServerScriptService"
        source = (server / "Market.luau").read_text(encoding="utf-8")
        layout = (folder / "src/ReplicatedStorage/Shared/CompactLayout.luau").read_text(encoding="utf-8")
        stalls = [row for row in layout.splitlines() if row.startswith('{id="Stall')]
        assert len(stalls) == 16
        harness = HARNESS.replace("MARKET", source).replace("ROWS", "\n".join(stalls))
        script = folder / "check-market.luau"
        script.write_text(harness, encoding="utf-8")
        subprocess.run(["lune", "run", str(script)], check=True)
        for old, new, reason in (
            ("part.CFrame*=CFrame.Angles(0,0,math.pi/2)", "", "Sideways cup"),
            ("p+v(0,1.19,0)", "p+v(0,1.33,0)", "Floating lid"),
            ("bay-.015,1.04,.18", "bay-.015,.18,1.04", "Folded hem"),
        ):
            assert harness.count(old) == 1
            script.write_text(harness.replace(old, new), encoding="utf-8")
            result = subprocess.run(["lune", "run", str(script)], capture_output=True, encoding="utf-8")
            assert result.returncode and reason in result.stdout + result.stderr, result.stderr
            print("PASS negative control:", reason)


if __name__ == "__main__":
    run()
