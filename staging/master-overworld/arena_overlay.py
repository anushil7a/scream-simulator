"""Adapt the staged City's shared combat predicate, route destinations and minimap."""

from pathlib import Path
import re


def replace_once(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f"Staging contract changed: {old[:72]}")
    return source.replace(old, new)


def apply(shared_dir, client_dir):
    shared = Path(shared_dir).resolve()
    client = Path(client_dir).resolve()
    production = Path(__file__).resolve().parents[2] / "src"
    paths = [shared / "CompactLayout.luau", shared / "Config.luau", client / "CityMap.luau"]
    for path in paths:
        if path.resolve().is_relative_to(production):
            raise ValueError("Arena overlay requires a staging copy")

    layout, config, city_map = [path.read_text(encoding="utf-8-sig") for path in paths]
    layout = replace_once(layout, "return Layout", """-- Staged Meridian Bowl replaces the rectangular dueling floor and garden combat.
Layout.MasterArenaCenter=V(0,16,20)
Layout.MasterArenaRadius=58
Layout.MasterArenaCoach=V(-13,16,-48)
local center,radius=Layout.MasterArenaCenter,Layout.MasterArenaRadius
Layout.ZoneMin=center-V(radius,1,radius)
Layout.ZoneMax=center+V(radius,80,radius)
Layout.Teleports.Arena=center+V(0,4,0)
Layout.MapLandmarks[3]={name="3 Meridian Bowl",x=center.X,y=center.Y,z=center.Z}
Layout.GardenPvpEdges=nil
Layout.GardenPvpRects=nil
-- These numbered trees were ornamental planting islands on the former garden court.
for i=#Layout.PartSpecs,1,-1 do
 local id=Layout.PartSpecs[i].id
 if id:match("^GardenIsland[0-2]$") or id:match("^GardenTree[0-2]%D") or id:match("^Palm[0-2]%D") or id:match("^PvPBoundary[NSEW]$") then
  table.remove(Layout.PartSpecs,i)
 end
end
return Layout""")
    config = replace_once(config, 'function Config.HasGardenPvp() return Config.CompactCity and CompactLayout.MapId=="Map10" end',
                          'function Config.HasGardenPvp() return false end')
    config = replace_once(config, "Arena coach · west arena gate", "Arena coach · Meridian Bowl north entrance")
    city_map = replace_once(city_map, "Pale café path: safe. PvP ends at marked boundaries.",
                            "Meridian Bowl: PvP inside the coral ring. Meet the arena coach at its north entrance.")
    old = re.findall(r"^function Config\.InArena\(p\)[^\n]* end$", config, re.M)
    if len(old) != 1:
        raise ValueError("Expected the city arena predicate")
    config = replace_once(config, old[0], """function Config.InArena(p)
 local center=CompactLayout.MasterArenaCenter
 local dx,dz=p.X-center.X,p.Z-center.Z
 return p.Y>=Config.ZoneMin.Y and p.Y<=Config.ZoneMax.Y and dx*dx+dz*dz<=CompactLayout.MasterArenaRadius^2
end""")
    city_map = replace_once(city_map, "arenaWidth*arenaHeight*100", "arenaWidth*arenaHeight*math.pi/4*100")
    city_map = replace_once(city_map, " box(map,'Arena',arenaX,arenaZ,arenaWidth,arenaHeight,Color3.fromRGB(111,66,69))\n", "")
    city_map = replace_once(city_map, "boundary.BackgroundTransparency=1", """boundary.BackgroundColor3=Color3.fromRGB(168,87,73);boundary.BackgroundTransparency=.55
 local rim=Instance.new('UICorner');rim.CornerRadius=UDim.new(.5,0);rim.Parent=boundary""")
    for path, content in zip(paths, [layout, config, city_map]):
        path.write_text(content, encoding="utf-8")


def clear_old_planting_trim(finish_path):
    """Remove only the three retired planting kits from the staged finish catalog."""
    finish = Path(finish_path).resolve()
    if finish.is_relative_to(Path(__file__).resolve().parents[2] / "src"):
        raise ValueError("A staged finishing catalog is required")
    source = finish.read_text(encoding="utf-8-sig")
    lines = source.splitlines(keepends=True)
    retained = [line for line in lines if not re.match(r'\s*\{"NorthGarden[0-2](?:Edging|Shrub|Flowers)\d+"', line)]
    if len(lines) - len(retained) != 27:
        raise ValueError("Expected the three original ornamental garden kits")
    finish.write_text("".join(retained), encoding="utf-8")


def apply_arena_guidance(server_dir):
    server = Path(server_dir).resolve()
    for name, old, replacement in (
        ("CompactCity", 'station(-225,0,140,-330,120,"Watching the arena")',
         'station(Layout.MasterArenaCoach.X,Layout.MasterArenaCoach.Y,Layout.MasterArenaCoach.Z,Layout.MasterArenaCenter.X,Layout.MasterArenaCenter.Z,"Watching Meridian Bowl")'),
        ("Map10Finish", 'StadiumMarquee="COASTAL ARENA"', 'StadiumMarquee="AURELIA COLOSSEUM"'),
    ):
        path = server / (name + ".luau")
        if path.resolve().is_relative_to(Path(__file__).resolve().parents[2] / "src"):
            raise ValueError("Arena guidance requires a staging copy")
        path.write_text(replace_once(path.read_text(encoding="utf-8-sig"), old, replacement), encoding="utf-8")
