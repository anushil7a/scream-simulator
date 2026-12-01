"""Check staged city PvP and the server target rule using the actual patched Luau."""
import ast
from pathlib import Path
from shutil import copyfile
from tempfile import TemporaryDirectory
import subprocess

from arena_overlay import apply, apply_arena_guidance, clear_old_planting_trim

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1] / "src"


def run():
    with TemporaryDirectory() as temp:
        work = Path(temp)
        for name, folder in (("CompactLayout", "ReplicatedStorage/Shared"), ("Config", "ReplicatedStorage/Shared"),
                             ("CityMap", "StarterPlayer/StarterPlayerScripts"), ("Map10FinishGeometry", "ServerScriptService"), ("CompactCity", "ServerScriptService"), ("Map10Finish", "ServerScriptService")):
            copyfile(SRC / folder / (name + ".luau"), work / (name + ".luau"))
        apply(work, work)
        apply_arena_guidance(work)
        map_ui = (work / "CityMap.luau").read_text()
        assert "rim.CornerRadius=UDim.new(.5,0);rim.Parent=boundary" in map_ui
        assert "local boundary=box(map,'ArenaBoundary',arenaX,arenaZ,arenaWidth,arenaHeight" in map_ui
        assert "Meridian Bowl: PvP inside the coral ring" in map_ui
        assert "Meridian Bowl north entrance" in (work / "Config.luau").read_text()
        assert "station(Layout.MasterArenaCoach.X" in (work / "CompactCity.luau").read_text()
        clear_old_planting_trim(work / "Map10FinishGeometry.luau")
        for source in [HERE / "Arena.luau", *work.glob("*.luau")]:
            subprocess.run(["luau-compile", str(source)], stdout=subprocess.DEVNULL, check=True)
        config = (work / "Config.luau").read_text()
        predicate = config[config.index("function Config.InArena(p)"):config.index("return Config\n", config.index("function Config.InArena(p)"))]
        layout = (work / "CompactLayout.luau").read_text()
        rules = (SRC / "ServerScriptService/CombatRules.luau").read_text().split("local Rules={}", 1)[1]
        harness = """local Vector3={new=vector.create};local Color3={fromRGB=vector.create}
local CompactLayout=(function()
""" + layout + """
end)()
local Config={ZoneMin=CompactLayout.ZoneMin,ZoneMax=CompactLayout.ZoneMax}
""" + predicate + """
local Rules=(function() local Rules={}
""" + rules.replace("(targetPosition-attackerPosition).Magnitude", "vector.magnitude(targetPosition-attackerPosition)") + """
end)()
local center=CompactLayout.MasterArenaCenter
local inside=CompactLayout.Teleports.Arena
assert(Config.InArena(inside) and not Config.InArena(CompactLayout.Spawn))
assert(not Config.InArena(CompactLayout.MasterArenaCoach) and CompactLayout.MasterArenaCoach.Z<center.Z)
assert(vector.magnitude(CompactLayout.MasterArenaCoach-center)<75)
assert(CompactLayout.MapLandmarks[3].x==center.X and CompactLayout.MapLandmarks[3].z==center.Z)
for _,a in ipairs({0,45,90,135,180,225,270,315}) do
 local ray=vector.create(math.cos(math.rad(a)),0,math.sin(math.rad(a)))
 assert(Config.InArena(inside+ray*57.9) and not Config.InArena(inside+ray*58.1))
end
assert(not Config.InArena(vector.create(58,19,78)), 'box corner must be safe')
assert(not Config.InArena(vector.create(0,14,20)) and not Config.InArena(vector.create(0,97,20)))
assert(not Config.InArena(vector.create(-330,4,120)), 'previous stadium')
for _,pos in ipairs(CompactLayout.QuestMarkers) do assert(not Config.InArena(pos.position)) end
local target=inside+vector.create(12,0,0)
assert(Rules.CanTarget(inside,target,1,2,20))
assert(not Rules.CanTarget(inside,target,3,2,20) and not Rules.CanTarget(inside,target,1,2,10))
assert(not Rules.CanTarget(CompactLayout.Spawn,inside,1,2,1000))
assert(not Rules.CanTarget(inside,CompactLayout.Spawn,1,2,1000))
print('PASS staged court, eight radial edge pairs, vertical caps, former stadium, quest markers, spawn and targeting')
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
for _,small in ipairs({false,true}) do
 local view=CityMap.create({},small)
 local rim,corner
 for _,obj in ipairs(objects) do if obj.Parent==view.map and obj.Name=="ArenaBoundary" then rim=obj end end
 for _,obj in ipairs(objects) do if obj.Parent==rim and obj.ClassName=="UICorner" then corner=obj end end
 assert(rim and corner and corner.CornerRadius.Scale==.5)
 local spanX=Config.MapMax.X-Config.MapMin.X
 local spanZ=Config.MapMax.Z-Config.MapMin.Z
 assert(near(rim.Size.X.Scale*spanX,2*Layout.MasterArenaRadius))
 assert(near(rim.Size.Y.Scale*spanZ,2*Layout.MasterArenaRadius))
 local pin=CityMap.Project(center.X,center.Z)
 assert(near(rim.Position.X.Scale+rim.Size.X.Scale/2,pin.X.Scale))
 assert(near(rim.Position.Y.Scale+rim.Size.Y.Scale/2,pin.Y.Scale))
 assert(near(rim.Size.X.Scale*CityMap.aspectRatio,rim.Size.Y.Scale))
 assert(CityMap.activityHelp:find("north entrance",1,true))
end
print("PASS actual full and compact minimap constructors: circular projection, center, diameter and directions (GUI doubles)")
"""
        script = work / "check.luau"
        script.write_text(harness, encoding="utf-8")
        subprocess.run(["luau", str(script)], check=True)


if __name__ == "__main__":
    run()
