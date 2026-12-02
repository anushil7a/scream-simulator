"""Exercise the staged planting module against the authored Map 10 rows in load order."""
import json
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODULE = ROOT / "staging/master-overworld/CivicPlanting.luau"
PARTS = json.loads((ROOT / "prototypes/map10/finish_geometry.json").read_text())["parts"]

HARNESS = """
local function object(class)
    return {IsA=function(self,other) return class==other end}
end
local district={FindFirstChild=function(self,name) return self[name] end}
local copies=0
local template=object("Model")
function template:Clone()
    copies+=1
    local plant=object("Model")
    function plant:ScaleTo(n) self.scale=n end
    function plant:PivotTo(cf) self.cf=cf end
    return setmetatable(plant,{__newindex=function(self,key,value)
        rawset(self,key,value)
        if key=="Parent" then value[self.Name]=self end
    end})
end
local CFrame={}
function CFrame.new(x,y,z)
    return setmetatable({X=x,Y=y,Z=z},{__mul=function(self,r) self.yaw=r return self end})
end
function CFrame.Angles(x,y,z) return y end
local function loadPlant(asset)
    local script={Parent={FindFirstChild=function() return asset end}}
__MODULE__
end
local plant=loadPlant(template)
local function row(id,p,s)
    local pos={X=p[1],Y=p[2],Z=p[3]}
    local size={X=s[1],Y=s[2],Z=s[3]}
    local handled=plant(id,district,pos,size)
    if id:find("Shrub") or id:find("Cypress2") then
        assert(handled,"replacement missed "..id)
        if id:sub(-1)=="B" then assert(not district[id]) return end
        local shrub=assert(district[id])
        local round=id:find("Cypress2")
        local soil=round and district[id:gsub("Cypress2$","Soil")]
            or district["NorthCourtSoil"..id:match("(%d)A$")]
        local t=shrub.cf
        assert(math.abs(t.Y-(soil.Position.Y+(round and soil.Size.X or soil.Size.Y)/2-.09))<.001,"soil contact")
        assert(math.abs(t.X-(round and pos.X or soil.Position.X))<.001,"shrub horizontal placement")
        assert(math.abs(t.Z-(round and pos.Z or soil.Position.Z))<.001,"shrub horizontal placement")
        assert(shrub.scale>(round and .54 or .86) and shrub.scale<(round and .67 or .99),"shrub scale")
    else
        assert(not handled,"unrelated geometry consumed")
        local part=object("BasePart")
        part.Position=pos
        part.Size=size
        district[id]=part
    end
end
__ROWS__
assert(copies==10,"wrong clone count")
for _,asset in {false,object("BasePart")} do
    assert(not loadPlant(asset)("NorthCourtShrub0A",district,{},{}),"missing template swallowed fallback")
end
district.NorthCourtShrub0A=object("BasePart")
assert(not plant("NorthCourtShrub0B",district,{},{}),"missing first plant swallowed fallback")
district.NorthCourtSoil0=nil
assert(not plant("NorthCourtShrub0A",district,{},{}),"missing soil swallowed fallback")
"""


def run(module):
    rows = []
    for part in PARTS:
        name = part["id"]
        if re.fullmatch(r"(LandmarkPlazaGarden[-\d_]+(Soil|Cypress[12])|NorthCourt(Soil[0-3]|Shrub[0-3][AB]))", name):
            vectors = ["{" + ",".join(map(str, part[key])) + "}" for key in ("position", "size")]
            rows.append(f'row("{name}",{",".join(vectors)})')
    script = HARNESS.replace("__MODULE__", module).replace("__ROWS__", "\n".join(rows))
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "test.luau"
        path.write_text(script, encoding="utf-8")
        return subprocess.run(["luau", str(path)], capture_output=True, text=True)


if __name__ == "__main__":
    module = MODULE.read_text(encoding="utf-8")
    baseline = run(module)
    assert baseline.returncode == 0, baseline.stderr
    for old, new, expected in (
        ("top-.09", "top+.09", "soil contact"),
        ('shrub~=nil and shrub:IsA("Model")', "true", "missing first plant swallowed fallback"),
        ("height/4", "height/3", "shrub scale"),
    ):
        assert module.count(old) == 1
        changed = run(module.replace(old, new))
        assert changed.returncode and expected in changed.stderr, changed.stderr
    print("PASS ten authored placements, fallback allocation, and three rejected mutations")
