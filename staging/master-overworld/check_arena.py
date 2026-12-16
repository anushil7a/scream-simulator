"""Check staged city PvP and the server target rule using the actual patched Luau."""
import ast
from pathlib import Path
from shutil import copytree
from tempfile import TemporaryDirectory
import subprocess

from build import prepare_overworld

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1] / "src"


def run():
    with TemporaryDirectory() as temp:
        work = Path(temp)
        staged = work / "src"
        copytree(SRC, staged)
        prepare_overworld(work, local_review=True)
        shared = staged / "ReplicatedStorage/Shared"
        server = staged / "ServerScriptService"
        client = staged / "StarterPlayer/StarterPlayerScripts"
        map_ui = (client / "CityMap.luau").read_text()
        for source in (shared / "CompactLayout.luau", shared / "Config.luau", client / "CityMap.luau",
                       client / "Client.client.luau", server / "Arena.luau", server / "CompactCity.luau"):
            subprocess.run(["luau-compile", str(source)], stdout=subprocess.DEVNULL, check=True)
        config = (shared / "Config.luau").read_text()
        predicate = next(line for line in config.splitlines() if line.startswith("function Config.HasGardenPvp()"))
        predicate += "\n" + config[config.index("function Config.InGardenPvp(p)"):config.index("return Config\n")]
        layout = (shared / "CompactLayout.luau").read_text()
        rules = (server / "CombatRules.luau").read_text().split("local Rules={}", 1)[1]
        harness = """local Vector3={new=vector.create};local Color3={fromRGB=vector.create}
local CompactLayout=(function()
""" + layout + """
end)()
local Config={CompactCity=true,ZoneMin=CompactLayout.ZoneMin,ZoneMax=CompactLayout.ZoneMax}
""" + predicate + """
local Rules=(function() local Rules={}
""" + rules.replace("(targetPosition-attackerPosition).Magnitude", "vector.magnitude(targetPosition-attackerPosition)") + """
end)()
local center=CompactLayout.MasterArenaCenter
local inside=CompactLayout.Teleports.Arena
local v=vector.create
assert(Config.InArena(vector.create(-210,19,-95)), 'legacy northwest Garden grass lost PvP')
for _,p in ipairs({v(-120,19,60),v(-220,19,160),v(145,19,155),v(90,19,75)}) do
 assert(Config.InGardenPvp(p) and Config.InArena(p), 'legacy terrace lost PvP')
end
local area=0
for _,r in ipairs(CompactLayout.GardenPvpRects) do area+=(r.maxX-r.minX)*(r.maxZ-r.minZ) end
assert(Config.InArena(v(-120,16,60)) and Config.InArena(v(-120,30,60)))
assert(not Config.InArena(v(-120,15.99,60)) and not Config.InArena(v(-120,30.01,60)), 'terrace height band')
assert(Config.InArena(inside) and not Config.InArena(CompactLayout.Spawn))
assert(not Config.InArena(CompactLayout.MasterArenaCoach) and CompactLayout.MasterArenaCoach.Z<center.Z)
assert(vector.magnitude(CompactLayout.MasterArenaCoach-center)<75)
for _,p in ipairs({v(0,19,-60),v(-185,19,-74),v(125,19,-46),v(30,19,-45.75),v(0,19,-40.5),v(-13,19,-48)}) do
 assert(not Config.InArena(p), 'north walk or coach approach exposed to PvP')
end
for _,p in ipairs({v(0,19,-75),v(0,19,-38.8),v(-5.2,19,-42),v(5.2,19,-42),v(31.6,19,-45.75)}) do
 assert(Config.InArena(p) and not Config.InMeridianBowl(p), 'north walk cut consumed neighboring grass')
end
assert(math.abs(area-142657.88)<.02, string.format('restored footprint has unexpected area: %.2f',area))
for _,p in ipairs({CompactLayout.CafePickup,v(-100,19,95),v(120,19,125),v(175,19,40),v(-90,19,-100),v(-239,10,110),v(80,10,185)}) do
 assert(not Config.InArena(p), 'cafe crosswalk or connector exposed to PvP')
end
assert(CompactLayout.MapLandmarks[3].x==center.X and CompactLayout.MapLandmarks[3].z==center.Z)
for _,a in ipairs({0,45,90,135,180,225,270,315}) do
 local ray=vector.create(math.cos(math.rad(a)),0,math.sin(math.rad(a)))
 local up=v(0,75,0)
 assert(Config.InArena(inside+ray*57.9+up) and not Config.InArena(inside+ray*58.1+up), 'upper Bowl radial boundary')
 assert(Config.InArena(inside+ray*57.9) and Config.InArena(inside+ray*58.1), 'interior rim separates fighting terraces')
 assert(not Config.InArena(v(-330,4,120)+ray*38), 'Aurelia encounter perimeter exposed to PvP')
end
assert(not Config.InArena(v(58,95,78)), 'upper box corner must be safe')
assert(Config.InArena(v(0,15,20)) and Config.InArena(v(0,96,20)), 'Bowl height band narrowed')
assert(not Config.InArena(v(0,14,20)) and not Config.InArena(v(0,97,20)), 'Bowl height band expanded')
assert(not Config.InArena(v(-330,4,120)), 'Aurelia encounter center exposed to PvP')
for _,pos in ipairs(CompactLayout.QuestMarkers) do assert(not Config.InArena(pos.position)) end
local target=inside+v(12,0,0)
assert(Rules.CanTarget(inside,target,1,2,20))
assert(not Rules.CanTarget(inside,target,3,2,20) and not Rules.CanTarget(inside,target,1,2,10))
local garden=v(-210,19,-95)
assert(Rules.CanTarget(garden,garden+v(5,0,0),1,2,20))
for _,p in ipairs({CompactLayout.Spawn,CompactLayout.CafePickup,CompactLayout.MasterArenaCoach,v(0,19,-40.5),v(-330,4,120)}) do
 assert(not Rules.CanTarget(p,garden,1,2,1000) and not Rules.CanTarget(garden,p,1,2,1000), 'safe area target denial')
end
print(string.format('PASS %.2f square studs of staged Garden PvP, Meridian rim and airspace, safe approaches, quest markers and target denial',area))
"""
        # Reuse the existing GUI doubles without launching its legacy Garden suite.
        reference = ast.parse((SRC.parent / "tests/garden_pvp_map.py").read_text(encoding="utf-8"))
        constants = {node.targets[0].id: node.value.value for node in reference.body
                     if isinstance(node, ast.Assign) and isinstance(node.targets[0], ast.Name)
                     and isinstance(node.value, ast.Constant) and isinstance(node.value.value, str)}
        ui_pre = constants["PRE"].split("local Vector2=", 1)[1].split("local Layout=(function()", 1)[0]
        ui_bridge = constants["BRIDGE2"].splitlines()
        harness += "\nlocal Vector2=" + ui_pre + "\nlocal Layout=CompactLayout\nConfig.CompactCity=true\nConfig.MapMin=Layout.BoundsMin\nConfig.MapMax=Layout.BoundsMax\n"
        harness += "\n".join(line for line in ui_bridge if "local TrainingRules=require" not in line)
        harness += "\n" + map_ui + """
end)()
local function near(x,y) return math.abs(x-y)<1e-5 end
local function find(parent,name)
 for _,obj in ipairs(objects) do if obj.Parent==parent and obj.Name==name then return obj end end
end
for _,small in ipairs({false,true}) do
 local view=CityMap.create({},small)
 local rim=find(view.map,"MeridianBowl")
 local corner,stroke
 for _,obj in ipairs(objects) do if obj.Parent==rim and obj.ClassName=="UICorner" then corner=obj end end
 for _,obj in ipairs(objects) do if obj.Parent==rim and obj.ClassName=="UIStroke" then stroke=obj end end
 assert(rim and corner and corner.CornerRadius.Scale==.5)
 assert(rim.BackgroundTransparency==1 and stroke and stroke.Color[2]>180, 'interior rim painted as combat boundary')
 local spanX=Config.MapMax.X-Config.MapMin.X
 local spanZ=Config.MapMax.Z-Config.MapMin.Z
 assert(near(rim.Size.X.Scale*spanX,2*Layout.MasterArenaRadius))
 assert(near(rim.Size.Y.Scale*spanZ,2*Layout.MasterArenaRadius))
 local pin=CityMap.Project(center.X,center.Z)
 assert(near(rim.Position.X.Scale+rim.Size.X.Scale/2,pin.X.Scale))
 assert(near(rim.Position.Y.Scale+rim.Size.Y.Scale/2,pin.Y.Scale))
 assert(near(rim.Size.X.Scale*CityMap.aspectRatio,rim.Size.Y.Scale))
 assert(CityMap.activityHelp:find("north promenade are safe",1,true))
 assert(find(view.map,"GardenNorth"), 'safe north paving missing from map')
 local rects={}
 for i,r in ipairs(Layout.GardenPvpRects) do
  local f=assert(find(view.map,'GardenPvp_'..i),'missing staged PvP fill')
  local a,b=CityMap.Project(r.minX,r.minZ),CityMap.Project(r.maxX,r.maxZ)
  assert(near(f.Position.X.Scale,a.X.Scale) and near(f.Position.Y.Scale,a.Y.Scale))
  assert(near(f.Size.X.Scale,b.X.Scale-a.X.Scale) and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale))
  rects[i]=f
 end
 for i,e in ipairs(Layout.GardenPvpEdges) do
  local f=assert(find(view.map,'GardenPvpEdge_'..i),'missing staged PvP edge')
  local a=CityMap.Project(math.min(e.x1,e.x2),math.min(e.z1,e.z2))
  local b=CityMap.Project(math.max(e.x1,e.x2),math.max(e.z1,e.z2))
  assert(near(f.Position.X.Scale,a.X.Scale) and near(f.Position.Y.Scale,a.Y.Scale))
  assert(near(f.Size.X.Scale,b.X.Scale-a.X.Scale) and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale))
  local x,z=(e.x1+e.x2)/2,(e.z1+e.z2)/2
  assert(Config.InArena(v(x+e.inX*.1,19,z+e.inZ*.1)) and not Config.InArena(v(x-e.inX*.1,19,z-e.inZ*.1)), 'false interior edge')
 end
 for x=-253.5,193.5,3 do for z=-182.3,211.7,3 do
  local p=CityMap.Project(x,z)
  local painted=false
  for _,f in ipairs(rects) do
   if p.X.Scale>=f.Position.X.Scale and p.X.Scale<=f.Position.X.Scale+f.Size.X.Scale
    and p.Y.Scale>=f.Position.Y.Scale and p.Y.Scale<=f.Position.Y.Scale+f.Size.Y.Scale then painted=true;break end
  end
  assert(painted==Config.InArena(v(x,19,z)), 'projected fill diverges from combat at terrace height')
 end end
end
print("PASS actual full and compact minimaps: projected PvP fills and exterior edges, neutral Bowl rim and safe route (GUI doubles)")
"""
        client_script = (client / "Client.client.luau").read_text()
        hud = client_script.split("function academy.refreshZone()", 1)[1].split("\nend\n", 1)[0]
        harness += """
local zone={FindFirstChild=find}
local shade=Instance.new('UIGradient');shade.Name='AcademyDepth';shade.Parent=zone
local root={}
local character={FindFirstChild=function() return root end,GetAttribute=function() return nil end}
local p={Character=character,GetAttribute=function() return nil end}
local academy={TrainingRules={WarningTimeOpen=function() return false end}}
local workspace={GetServerTimeNow=function() return 0 end}
function academy.updateStrikeClock(boss) assert(boss==nil, "Unexpected boss in zone-only check") end
function academy.refreshZone()""" + hud + """
end
for _,sample in ipairs({{inside,'ARENA • PvP ON'},{garden,'GARDEN • PvP ON'},
                        {v(0,19,-40.5),'SAFE • PvP OFF'},{Layout.CafePickup,'SAFE • PvP OFF'}}) do
 root.Position=sample[1];academy.refreshZone()
 assert(zone.Text==sample[2], 'staged HUD label changed at '..tostring(root.Position))
 assert(shade.Enabled and zone.Font==Enum.Font.GothamMedium, 'arena or safe status retained the strike style')
end
print('PASS actual staged zone HUD uses the existing Arena, Garden and safe labels')
"""
        script = work / "check.luau"
        script.write_text(harness, encoding="utf-8")
        subprocess.run(["luau", str(script)], check=True)
        for original, changed, expected in (
            (" or Config.InGardenPvp(p)", "", "legacy northwest Garden grass lost PvP"),
            (' or part.id=="GardenNorth"', "", "north walk or coach approach exposed to PvP"),
            ("\n CityMap.GardenPvp(map,compact)\n", "\n", "missing staged PvP fill"),
        ):
            assert harness.count(original) == 1
            script.write_text(harness.replace(original, changed), encoding="utf-8")
            result = subprocess.run(["luau", str(script)], capture_output=True, encoding="utf-8")
            assert result.returncode != 0 and expected in result.stderr, result.stdout + result.stderr
            print(f"PASS negative control: {expected}")


if __name__ == "__main__":
    run()
