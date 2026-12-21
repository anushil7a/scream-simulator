"""Generate the real three storefronts with Lune's Roblox datatypes, without Studio."""
import argparse
from pathlib import Path
import subprocess
import tempfile

stage = Path(__file__).resolve().parent
source = (stage / "Nexus.luau").read_text(encoding="utf-8")
storefronts = source[source.index("local v ="):source.index("local function fountainCrown")]
overlay = (stage / "nexus_overlay.py").read_text(encoding="utf-8")
assert 'if tab~="Screams" and tab~="Style" and tab~="Quests" then return end' in overlay
assert 'toggleTab(tab,true)' in overlay
calls = "\n".join(line for line in source.splitlines() if line.startswith("\tarcade(root,"))
assert calls.count("arcade(root,") == 3

prefix = '''
local r=require("@lune/roblox")
local Vector3,Color3,CFrame,Enum,Instance,UDim2=r.Vector3,r.Color3,r.CFrame,r.Enum,r.Instance,r.UDim2
'''
checks = '''
local root=Instance.new("Folder")
''' + calls + '''

local function bounds(part)
 local lo=Vector3.new(math.huge,math.huge,math.huge)
 local hi=-lo
 for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
  local point=part.CFrame:PointToWorldSpace(part.Size*Vector3.new(x,y,z)/2)
  lo=Vector3.new(math.min(lo.X,point.X),math.min(lo.Y,point.Y),math.min(lo.Z,point.Z))
  hi=Vector3.new(math.max(hi.X,point.X),math.max(hi.Y,point.Y),math.max(hi.Z,point.Z))
 end end end
 return lo,hi
end
local function overlaps(a,b)
 local al,ah=bounds(a);local bl,bh=bounds(b)
 return math.min(ah.X,bh.X)-math.max(al.X,bl.X)>.025
  and math.min(ah.Y,bh.Y)-math.max(al.Y,bl.Y)>.025
  and math.min(ah.Z,bh.Z)-math.max(al.Z,bl.Z)>.025
end
for name,spec in {BeamAtelier={-233,-215,"Screams","Beam technician","Goggle lens"},ColourHouse={-315,-193,"Style","Color stylist","Color swatch"},QuestExchange={-366,-190,"Quests","Quest dispatcher","Dispatch satchel"}} do
 local shop=root[name];local attendant=shop.Attendant
 local head=attendant.Head;local prompt=head:FindFirstChildOfClass("ProximityPrompt")
 assert(attendant:GetAttribute("Role")==spec[4] and attendant:FindFirstChild(spec[5]),name.." theme absent")
 assert(prompt:GetAttribute("NexusTab")==spec[3] and head.CFrame.LookVector.Z<-.99,name.." wrong shop route or facing")
 local approach=Vector3.new(spec[1],35.6,spec[2]-.5)
 assert((head.CFrame.Position-approach).Magnitude<9,name.." inaccessible prompt")
 local prompts=0;local parts=0
 for _,item in shop:GetDescendants() do if item:IsA("ProximityPrompt") then prompts+=1 end end
 for _,piece in attendant:GetChildren() do
  if piece:IsA("BasePart") then
   parts+=1
   assert(piece.Anchored and not piece.CanCollide and not piece.CanQuery and not piece.CanTouch,name.." blocks gameplay")
   if piece.Name=="Boot" then assert(math.abs(piece.CFrame.Position.Y-piece.Size.Y/2-shop.Riser.CFrame.Position.Y-shop.Riser.Size.Y/2)<.001,"Unplanted feet") end
   for _,fixture in shop:GetChildren() do
    if fixture:IsA("BasePart") then assert(not overlaps(piece,fixture),name..":"..piece.Name.." intersects "..fixture.Name) end
   end
  end
 end
 assert(prompts==1 and parts>=25,name.." duplicate prompt or incomplete visual")
 print("PASS "..name.." attendant geometry, outfit, approach and unique menu prompt: "..parts.." parts")
end
'''

parser = argparse.ArgumentParser()
parser.add_argument("--lune", default="lune")
args = parser.parse_args()
with tempfile.TemporaryDirectory() as tmp:
    fixture = Path(tmp) / "shops.luau"
    fixture.write_text(prefix + storefronts + checks, encoding="utf-8")
    subprocess.run([args.lune, "run", str(fixture)], check=True)
