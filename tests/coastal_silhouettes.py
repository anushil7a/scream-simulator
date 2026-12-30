"""Run offshore voxel production code, with Luau doubles for Studio terrain and services."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
generator = root / "staging/master-overworld/Ridgelines.luau"
setup = r"""
local tags={Rock="Rock",Basalt="Basalt",Grass="Grass",Sandstone="Sandstone",
 Slate="Slate",Limestone="Limestone",Air="Air",Water="Water"}
local Enum={Material=tags}
local Color3={fromRGB=function()return {} end}
local CFrame={new=vector.create}
local Vector3={new=vector.create}
local Region3={new=function(a,b)return {lo=a,hi=b} end}
local task={wait=function()end}
local terrain={}
local workspace={Terrain=terrain}
local script={Parent={StormbreakCove="Cove",FindFirstChild=function(_,key)
 assert(key=="CivicTrees");return nil
end}}
local function require(key)assert(key=="Cove");return function()end end
local voxels,tiles=0,0
local regions={
 {name="West",x=-1112,z=-516,right=-640,back=384},
 {name="North",x=-628,z=-1072,right=380,back=-600},
 {name="East",x=436,z=-704,right=980,back=240},
}
for _,r in regions do
 r.rows={};r.peak=0;r.samples=0;r.grass=0;r.cap=0;r.sand=0;r.sky={};r.outcrop=0
end
function terrain:FillBlock(_,size,material)
 assert(size.Y==12 and material==tags.Water)
end
function terrain:WriteVoxelChannels(region,step,channels)
 local lo,hi=region.lo,region.hi
 local bank
 for _,r in regions do
  if lo.X>=r.x and lo.Z>=r.z and hi.X<=r.right and hi.Z<=r.back then bank=r end
 end
 assert(bank and step==4 and lo.Y==-40,"Offshore tile left its reserved bounds")
 local size=hi-lo
 assert(size.X<=96 and size.Z<=96,"Oversized offshore tile")
 voxels+=size.X*size.Y*size.Z/(step^3)
 tiles+=1
 local grid=channels.SolidOccupancy
 for i=1,#grid do
  local x=lo.X+4*i-2
  local row=bank.rows[x] or {};bank.rows[x]=row
  for j=1,#grid[i][1] do
   local z=lo.Z+4*j-2
   local h,material=lo.Y,nil
   for y=1,#grid[i] do
    local amount=grid[i][y][j]
    if amount>0 then
     assert(h==lo.Y+(y-1)*4,"Floating offshore voxel")
     h+=amount*4
     material=channels.SolidMaterial[i][y][j]
    end
   end
   if h> -4 then
    assert(math.max(-600-x,x-304,-536-z)>=120,"Playable channel invaded")
    assert(not row[z],"Overlapping terrain tile")
    row[z]=h
    bank.peak=math.max(bank.peak,h)
    bank.samples+=1
    if h>95 and material==(if bank.name=="East" then tags.Basalt else tags.Rock) then
     bank.outcrop+=1
    end
    if material==tags.Grass then bank.grass+=1 end
    if material==tags.Limestone and h>24 then bank.cap+=1 end
    if material==tags.Sandstone then bank.sand+=1 end
    local axis=bank.name=="North" and x or z
    bank.sky[axis]=math.max(bank.sky[axis] or -4,h)
   end
  end
 end
end
local run=(function()
"""
checks = r"""
end)()
run()
for _,r in regions do
 local grade,jerk=0,0
 for x,row in r.rows do
  local prev=r.rows[x-4]
  for z,h in row do
   if row[z-4] then grade=math.max(grade,math.abs(h-row[z-4])/4) end
   if prev and prev[z] then grade=math.max(grade,math.abs(h-prev[z])/4) end
  end
 end
 for k,h in r.sky do
  if r.sky[k-4] and r.sky[k+4] then jerk=math.max(jerk,math.abs(r.sky[k-4]+r.sky[k+4]-2*h)) end
 end
 print(string.format("%s  cells %d  peak %.1f  grass %.1f%%  pale crest %d  tidal stone %d  steepest %.2f  skyline second difference %.2f",
  r.name,r.samples,r.peak,100*r.grass/r.samples,r.cap,r.sand,grade,jerk))
 assert(r.peak>112 and r.peak<155 and r.samples>=8000,"Out of scale or empty skyline")
 assert(r.cap==0,"White summit cap")
 assert(r.sand>160 and r.grass>.35*r.samples,"Lost the coastal gradient")
 assert(grade<2.45 and jerk<3.7,"Abrupt ridge or angular peak")
end
-- Compare the skyline across windows, not the location of a single vertex.
-- This is an orthographic profile, not a substitute for a Studio camera check.
local function crest(bank,a,b)
 local high=-4
 for k,h in bank.sky do
  if k>=a and k<=b then high=math.max(h,high) end
 end
 return high
end
local west,north,east=table.unpack(regions)
for _,r in regions do assert(r.outcrop>=100,r.name.." lost its exposed upper rock") end
for _,x in {-450,-300,-140} do
 assert(crest(north,x-24,x+24)<80,"Northern crag directly behind a training roof")
end
local saddle=crest(north,-344,-256)
assert(saddle>15 and saddle<40 and crest(north,-40,70)>118,"Lost the low training saddle or its eastern wall")
assert(crest(west,-340,-260)>118 and crest(west,-160,-90)>65 and crest(west,-8,18)<24
 and crest(west,86,180)>80,"Lost the stepped western headlands and sheltered inlet")
assert(crest(east,-360,-230)>140 and crest(east,-600,-395)<110 and crest(east,-200,190)<110,
 "Ignis needs one dominant basalt peak")
-- Original offshore volume was 1,661,232 voxels in 142 writes.
assert(voxels<=1661232 and tiles<=142,"Offshore terrain write cost exceeded the original")
print(string.format("PASS three offshore regions, training saddle %.1f, %d voxels in %d writes, offline only",
 saddle,voxels,tiles))
"""
with tempfile.TemporaryDirectory() as d:
    entry = Path(d) / "ridgelines.luau"
    entry.write_text(setup + generator.read_text(encoding="utf-8") + checks, encoding="utf-8")
    subprocess.run(["luau", str(entry)], cwd=root, check=True)
