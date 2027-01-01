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
    paths = [shared / "CompactLayout.luau", shared / "Config.luau", client / "CityMap.luau", client / "Client.client.luau"]
    for path in paths:
        if path.resolve().is_relative_to(production):
            raise ValueError("Arena overlay requires a staging copy")

    layout, config, city_map, client_script = [path.read_text(encoding="utf-8-sig") for path in paths]
    layout = replace_once(layout, "Layout.GardenPvpMinY=16", """-- Keep the coach approach safe wherever its paving extends beyond GardenNorth.
Layout.MeridianThreshold={position=V(0,16.12,-48.55),size=V(62.8,.30,5.9)}
Layout.MeridianApproach={position=V(0,16.055,-42.85),size=V(10,.12,6.7)}
Layout.GardenPvpMinY=16""")
    layout = replace_once(layout, ' local terraces={}\n local cuts=', ''' local function footprint(part)
  local p,s=part.position,part.size
  return rect(p.X-s.X/2,p.X+s.X/2,p.Z-s.Z/2,p.Z+s.Z/2)
 end
 local terraces={}
 local cuts=''')
    layout = replace_once(layout, ''' for _,part in ipairs(Layout.PartSpecs) do
  if part.id:match("^CentralGardenTerrace%d+$") or part.id=="GardenSpine" then
   local p,s=part.position,part.size
   local footprint=rect(p.X-s.X/2,p.X+s.X/2,p.Z-s.Z/2,p.Z+s.Z/2)
   table.insert(part.id=="GardenSpine" and cuts or terraces,footprint)
  end
 end''', ''' table.insert(cuts,footprint(Layout.MeridianThreshold))
 table.insert(cuts,footprint(Layout.MeridianApproach))
 for _,part in ipairs(Layout.PartSpecs) do
  if part.id=="GardenSpine" or part.id=="GardenNorth" then
   table.insert(cuts,footprint(part))
   if part.id=="GardenNorth" then
    local p,s=part.position,part.size
    table.insert(Layout.MapRoads,{name=part.id,x=p.X,z=p.Z,width=s.X,depth=s.Z})
   end
  elseif part.id:match("^CentralGardenTerrace%d+$") then
   table.insert(terraces,footprint(part))
  end
 end''')
    layout = replace_once(layout, "return Layout", """-- Meridian Bowl replaces the former western dueling floor and extends combat upwards at its center.
Layout.MasterArenaCenter=V(0,16,20)
Layout.MasterArenaRadius=58
Layout.MasterArenaCoach=V(-13,16,-48)
local center,radius=Layout.MasterArenaCenter,Layout.MasterArenaRadius
Layout.ZoneMin=center-V(radius,1,radius)
Layout.ZoneMax=center+V(radius,80,radius)
Layout.Teleports.Arena=center+V(0,4,0)
Layout.MapLandmarks[3]={name="3 Meridian Bowl",x=center.X,y=center.Y,z=center.Z}
-- These numbered trees were ornamental planting islands on the former garden court.
for i=#Layout.PartSpecs,1,-1 do
 local id=Layout.PartSpecs[i].id
 if id:match("^GardenIsland[0-2]$") or id:match("^GardenTree[0-2]%D") or id:match("^Palm[0-2]%D") or id:match("^PvPBoundary[NSEW]$") then
  table.remove(Layout.PartSpecs,i)
 end
end
return Layout""")
    config = replace_once(config, "Arena coach · west arena gate", "Arena coach · Meridian Bowl north entrance")
    city_map = replace_once(city_map, "Pale café path: safe. PvP ends at marked boundaries.",
                            "Garden terraces and Meridian Bowl: PvP. The pale café path and north promenade are safe. Coral lines mark the PvP boundary.")
    old = re.findall(r"^function Config\.InArena\(p\)[^\n]* end$", config, re.M)
    if len(old) != 1:
        raise ValueError("Expected the city arena predicate")
    config = replace_once(config, old[0], """function Config.InMeridianBowl(p)
 local center=CompactLayout.MasterArenaCenter
 local dx,dz=p.X-center.X,p.Z-center.Z
 return p.Y>=Config.ZoneMin.Y and p.Y<=Config.ZoneMax.Y and dx*dx+dz*dz<=CompactLayout.MasterArenaRadius^2
end
function Config.InArena(p)
 return Config.InMeridianBowl(p) or Config.InGardenPvp(p)
end""")
    client_script = replace_once(client_script, "local garden=enabled and Config.InGardenPvp and Config.InGardenPvp(position)==true",
                                 "local garden=enabled and Config.InGardenPvp(position) and not Config.InMeridianBowl(position)")
    city_map = replace_once(city_map, "CityMap.arenaPercent=math.floor(arenaWidth*arenaHeight*100+.5)\n", "")
    city_map = replace_once(city_map, "local landmarks=", """local gardenArea=0
for _,r in ipairs(CompactLayout.GardenPvpRects) do
 gardenArea+=(r.maxX-r.minX)*(r.maxZ-r.minZ)
end
CityMap.arenaPercent=math.floor(100*gardenArea/((Config.MapMax.X-Config.MapMin.X)*(Config.MapMax.Z-Config.MapMin.Z))+.5)
local landmarks=""")
    city_map = replace_once(city_map, " box(map,'Arena',arenaX,arenaZ,arenaWidth,arenaHeight,Color3.fromRGB(111,66,69))\n", "")
    city_map = replace_once(city_map, "'ArenaBoundary',arenaX", "'MeridianBowl',arenaX")
    city_map = replace_once(city_map, "boundary.BackgroundTransparency=1", """boundary.BackgroundTransparency=1;boundary.ZIndex=2
 local rim=Instance.new('UICorner');rim.CornerRadius=UDim.new(.5,0);rim.Parent=boundary""")
    city_map = replace_once(city_map, "stroke.Color=Color3.fromRGB(247,139,120)", "stroke.Color=Color3.fromRGB(216,208,179)")
    for path, content in zip(paths, [layout, config, city_map, client_script]):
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
        ("Bootstrap.server", "PvP is active in the stadium arena", "PvP is active in Meridian Bowl"),
        ("CompactCity", 'station(-225,0,140,-330,120,"Watching the arena")',
         'station(Layout.MasterArenaCoach.X,Layout.MasterArenaCoach.Y,Layout.MasterArenaCoach.Z,Layout.MasterArenaCenter.X,Layout.MasterArenaCenter.Z,"Watching Meridian Bowl")'),
        ("Map10Finish", 'StadiumMarquee="COASTAL ARENA"', 'StadiumMarquee="AURELIA COLOSSEUM"'),
    ):
        path = server / (name + ".luau")
        if path.resolve().is_relative_to(Path(__file__).resolve().parents[2] / "src"):
            raise ValueError("Arena guidance requires a staging copy")
        path.write_text(replace_once(path.read_text(encoding="utf-8-sig"), old, replacement), encoding="utf-8")
