"""Reblock the paired Overworld only. Keep the archived source catalogs untouched.

All coordinates are in studs. Moving a neighborhood translates its entire kit,
including the hidden logic. Only continuous surfaces and junctions are re-cut.
"""
import math
import re

from build import replace_once
import east_compact

# Split the coast at the western stadium, main pier, tide line and light tower.
# (west, east, north, south). The Academy and two western battles keep their
# overnight saves, bot stands and player sightlines on the old survey marks.
SHELVES = (
    (-550, -470, -400, 144),
    (-470, -360, -506, 424),
    (-360, -236, -504, 278),
    (-236, -110, -504, 326),
    (-110, 136, -444, 341),
    (136, 244, -256, 352),
    (244, 280, -256, 352),
)
# Recess the shoreline between occupied headlands. Keep the terrace,
# colosseum, gallery foundations and full boardwalk width on dry stone.
HEADLANDS = {
    "Academy": (-520, -470, -500, -400),
    "Stadium": (-506, -470, 144, 278),
    "Titan": (-550, -470, 278, 414),
    "Boardwalk": (-316, -236, 278, 326),
    # Fill the inside bend from the arena aisle to the promenade. Without
    # this shelf the walkable route drops 3.5 studs onto CliffFacet2_1_510.
    "ArenaExit": (-360, -316, 278, 299),
}
# Living grass, paving and connector notches. South ramp ends exactly at the
# switchback path to the new promenade. Terrace boundaries drive PvP and HUD.
RECT = {
    "AcademyPlateau1": (-68, -60, -170, -100),
    "AcademyPlateau2": (-112, -60, -444, -170),
    "CentralGardenTerrace0": (-190, -31, -120, 176),
    "CentralGardenTerrace1": (-250, -190, -100, 90),
    "CentralGardenTerrace2": (-250, -190, 130, 176),
    "CentralGardenTerrace3": (13, 20, -120, 176),
    "CentralGardenTerrace4": (-31, 13, -120, 150),
    "GardenNorth": (-190, 20, -74, -46),
    "GardenSpine": (-190, 20, 95, 125),
    "GardenWest": (-191, -163, -70, 110),
    "GardenEast": (-22, 6, -65, 115),
    # The last stadium bank cuts into the NW corner of the promenade.
    # Carry only its pier-side lanes around the back of that bank.
    "CoastalWalk": (-262, 196, 258, 294),
    "PierLanding": (-284, -262, 266, 294),
    "SportsApproach": (129, 159, 252, 258),
    "SportsApproachNorth": (129, 159, 126, 132),
}
PIER = (-48, -144)
PITCH = (-166, -108)
COURT = (-168, -122)
BOWL_X = -92
SEA = (-180, -128)


def form(name, x, y, z, w, h, d, rx, ry, rz):
    """Transform a base row or finish row. Size and angles survive by default."""
    def move(dx, dz):
        return x+dx, y, z+dz, w, h, d, rx, ry, rz

    def rect(box):
        a,b,c,e = box
        return (a+b)/2, y, (c+e)/2, b-a, h, e-c, rx, ry, rz

    east = east_compact.transform(name, x,y,z,w,h,d,rx,ry,rz)
    if east is not None:
        return east
    if name in RECT:
        return rect(RECT[name])
    if name.startswith("IslandCore"):
        return rect(SHELVES[int(name[-1])])
    if name.startswith("CliffFacet"):
        shelf,index,edge = map(int, name[10:].split("_"))
        a,b,c,e = SHELVES[shelf]
        if shelf==0:
            a,b,c,e = HEADLANDS["Academy" if edge<0 else "Titan"]
        elif shelf==2 and edge>0 and index>=3:
            a,b,c,e = HEADLANDS["Boardwalk"]
            index-=3
        count = (3,4,6,7,7,5,3)[shelf]
        if shelf==2 and edge>0:
            count=3
            if a==-360:
                b=HEADLANDS["Boardwalk"][0]
        if shelf in (5,6) and edge<0:
            # Keep the first two chain gaps over water, not a dry cliff lip.
            y-=8
        if shelf==6 and edge>0:
            # The captain's tidal cove covers this entire return.
            y-=11
        return move(a+(index+.5)*(b-a)/count-x, (c if edge<0 else e)-z)
    if name.startswith("SideCliff5"):
        # Keep the regular sawtooth corners below the tide and sand apron.
        y-=5
        return move(270-x, -230+int(name.split("_")[1])*45-z)
    if name.startswith("SideCliff-") and 144<z<278:
        return move(44,0)
    if name == "AcademyGarden":
        # The old 36-stud slab left two four-stud shafts to the island core.
        # Both the masonry and the PvP footprint consume this same deck.
        left, right = RECT["AcademyPlateau2"][0], RECT["AcademyPlateau1"][0]
        return (left+right)/2, y, z, right-left, h, d, rx, ry, rz
    if name == "GardenCoast":
        # The top face of a tilted two-stud plank is offset from its center.
        pitch = math.atan2(16, 54)
        return -9, 8-math.cos(pitch), 177-math.sin(pitch), w,h,math.hypot(54,16),math.degrees(pitch),0,0
    if name.startswith("Stall"):
        # Preserve each stall's anchor. Shrink only the solid core. The
        # painted serving shelf and pitched canvas are made by Market.luau.
        x -= 65 if z < 0 else 82
        bottom = y-h/2
        if name.startswith("StallCounter"):
            return x, bottom+1.35, z, 11.2, 2.7, 4.6, rx,ry,rz
        if name.startswith("StallPost"):
            # Undo the original +/-12 stud offset, then meet the new ends.
            side = -1 if name.endswith("-12") else 1
            return x-side*6.1, bottom+4.11, z, .6, 8.22, .6, rx,ry,rz
        if name.startswith("StallCanopy"):
            return x, 16+8.36, z, 13.44, .28, .72, rx,ry,rz
    if name.startswith(("GardenIsland3","GardenTree3","NorthGarden3")):
        return move(-144, 9)
    if name.startswith("Palm3"):
        return move(-137,-10)
    # Face the field from the strip between the touchline and the promenade.
    # Keep both pairs, the pots and their foliage clear of the dash and Captain.
    if name.startswith("CoastBench"):
        return move(PITCH[0]-14, PITCH[1]-15)
    if name.startswith(("CoastPlanter0","CoastPlanterSoil0","CoastAgave0")):
        return move(PITCH[0]-1, PITCH[1]-15)
    if name.startswith(("CoastPlanter1","CoastPlanterSoil1","CoastAgave1")):
        return move(PITCH[0]-23, PITCH[1]-15)
    if name.startswith(("Football","Pitch","Palm6","Palm7","Palm8","Palm9")):
        return move(*PITCH)
    if name.startswith(("CoastPlanter4","CoastPlanterSoil4","CoastAgave4")):
        return move(PIER[0]+21,PIER[1]-14)
    if name.startswith("LandmarkCoastPalm4"):
        return move(PIER[0]-42,PIER[1]+7)
    if name.startswith(("CoastPlanter","CoastAgave")):
        return move(*(PITCH if z<400 else PIER if x<300 else SEA))
    if name=="BeachVolleySand":
        return move(*COURT)
    if name.startswith("CoastPavingJoint"):
        a,b,_,_ = RECT["CoastalWalk"]
        return move((a+b)/2+x*(b-a)/960-x,-144)
    if name.startswith(("CoastSandSlope","CoastWetSand","CoastShallow","CoastFoam")):
        # Submerged skirting, below the active Terrain shoreline.
        return move(-86+x*.79-x,-144 if x>-350 else -55)
    if name.startswith("LandmarkCoastPalm"):
        return move(*(PIER if z>400 else (0,-99)))
    if name.startswith(("Coast","Dock")) and name!="CoastArena":
        return move(*PIER)
    return None


# Both source catalogs are line-oriented. Preserve colors, collision flags,
# shapes, material and all floating-point data we haven't changed.
ROW = re.compile(
    r'(?P<head>^\s*\{(?:id=)?"(?P<id>[^"]+)",(?:position=)?Vector3.new\()'
    r'(?P<pos>[^)]+)(?P<mid>\),(?:size=)?Vector3.new\()'
    r'(?P<size>[^)]+)(?P<rest>\),[^\n]*?(?:rotation=)?Vector3.new\()'
    r'(?P<rot>[^)]+)\)', re.M)


def geometry(m):
    def vector(values):
        return ",".join(f"{n:.13g}" for n in values)

    args = [float(s) for key in ("pos","size","rot") for s in m[key].split(",")]
    result = form(m["id"], *args)
    if result is None:
        return m[0]
    if min(result[3:6]) <= 0:
        raise ValueError(f"Invalid geometry at {m['id']}")
    return m["head"]+vector(result[:3])+m["mid"]+vector(result[3:6])+m["rest"]+vector(result[6:])+')'


def change(path, pairs):
    for old, new in pairs:
        replace_once(path, old, new)


def translate_v(line, offset):
    def point(m):
        return f"V({float(m[1])+offset[0]:g},{m[2]},{float(m[3])+offset[1]:g})"
    return re.sub(r"V\(([-.\d]+),([-.\d]+),([-.\d]+)\)", point, line)


def apply(shared, server):
    layout = shared / "CompactLayout.luau"
    art = server / "Map10FinishGeometry.luau"
    for path in (layout,art):
        source = path.read_text(encoding="utf-8")
        if path == layout:
            # Reuse the paving material at both lawn edges. The original long
            # strip sat above the grass and obscured the center field markings.
            approach, = (line for line in source.splitlines() if line.startswith('{id="SportsApproach",'))
            north = approach.replace('"SportsApproach"', '"SportsApproachNorth"')
            source = source.replace(approach, approach + '\n' + north)
            coast, = (line for line in source.splitlines() if line.startswith('{id="CoastalWalk",'))
            landing = coast.replace('"CoastalWalk"', '"PierLanding"')
            source = source.replace(coast, coast + '\n' + landing)
        expected = source.count('",position=Vector3.new(') if path==layout else source.count('",Vector3.new(')
        source, count = ROW.subn(geometry, source)
        if count != expected or count<500:
            raise ValueError(f"Unexpected {path.name} geometry ({count}/{expected})")
        if path == art:
            # Retire the high trays and canvas of the four original stalls
            # only in this disposable build. Check each kit independently.
            for index in range(4):
                source, removed = re.subn(r'^\s*\{"NorthCafe'+str(index)+r'[A-Z][^\n]*\n', '', source, flags=re.M)
                if removed != 12:
                    raise ValueError(f"Unexpected original market kit {index} ({removed}/12)")
        path.write_text(source,encoding="utf-8")
    # Paving, route data, NPC destinations and signs are derived in the same
    # pass. The spawn-relative Hall gate and three training pads do not move.
    lines = layout.read_text(encoding="utf-8").splitlines()
    # The old pale plastic clipped to white in daylight. Matte paving keeps
    # the inlays legible. Preserve the physical materials of collision decks.
    paths = {"AcademySpine", "AcademyTraining", "AcademyAmphitheatre",
             "AcademyGarden", "GardenCoast", "GardenArena", "CoastArena",
             "GardenSpine", "GardenNorth", "GardenWest", "GardenEast",
             "SportsApproach", "SportsApproachNorth"}
    for i, line in enumerate(lines):
        if (row := ROW.match(line)) and row["id"] in paths:
            line = line.replace("Color3.fromRGB(239,219,172)", "Color3.fromRGB(187,170,134)")
            if "collidable=false" in line:
                line = line.replace('material="SmoothPlastic"', 'material="Limestone"')
        if line.startswith("Layout.Soccer="):
            line = translate_v(line, PITCH)
            # Keep missing-ball searches out of the basalt shelf.
            line = line.replace("V(86,1.2,107.5)", "V(64,1.2,144)")
        elif line.startswith("Layout.Volley="):
            line = translate_v(line, COURT).replace("netZ=340,netMinX=60,netMaxX=100", "netZ=218,netMinX=-108,netMaxX=-68")
        elif line.startswith(("Layout.DeliveryStops=", '{id="Bottle', '{id="BoardwalkStart"', '{id="PierFinish"')):
            line = translate_v(line, PIER)
        elif line.startswith("table.insert(Layout.MapRoads") and (m := re.search(r'x=([-\d.]+),z=([-\d.]+)',line)):
            if float(m[2])>500:
                line = line.replace(m[0], f'x={float(m[1])+PIER[0]:g},z={float(m[2])+PIER[1]:g}')
        lines[i] = line
    layout.write_text('\n'.join(lines)+'\n',encoding='utf-8')

    land = ['-- MAP10_PARTS_END', 'Layout.ShrineStart=V(214,32,-250)', 'Layout.ShrineEnd=V(268,64,-390)']
    for key,(a,b,c,e) in HEADLANDS.items():
        land.append(f'table.insert(Layout.PartSpecs,{{id="IslandCore{key}",position=V({(a+b)/2:g},-48,{(c+e)/2:g}),'
                    f'size=V({b-a},96,{e-c}),color=Color3.fromRGB(209,173,118),collidable=true,'
                    'rotation=V(0,0,0),material="SmoothPlastic"})')
    def road(name):
        a, b, c, e = RECT[name]
        return f'{{name="{name}",x={(a+b)/2:g},z={(c+e)/2:g},width={b-a},depth={e-c}}}'
    change(layout, [
        ('-- MAP10_PARTS_END', '\n'.join(land)),
        ("V(-600,-100,-600);Layout.BoundsMax=V(600,220,660)", "V(-600,-100,-536);Layout.BoundsMax=V(304,220,536)"),
        ("V(-420,1,490),V(-90,1,490),V(180,1,490),V(450,1,490)", "V(-420,1,412),V(-138,1,322),V(112,1,336),V(261,1,350)"),
        ("V(-40,18,116)","V(-122,18,116)"),
        ("Beach=V(-220,4,420)", "Beach=V(-268,4,276)"),
        ("ignis={x=350,y=32,z=-80},leviathan={x=420,y=0,z=420},conductor={x=350,y=64,z=-420}",
         "typhon={x=8,y=32.6,z=-282},ignis={x=162,y=32,z=-70},leviathan={x=240,y=0,z=292},conductor={x=228,y=64,z=-440}"),
        ("x=55,y=32,z=-190,lookX=90,lookZ=-330","x=-27,y=32,z=-142,lookX=8,lookZ=-282"),
        ("x=-70,y=16,z=116,lookX=-70,lookZ=150","x=-152,y=16,z=116,lookX=-152,lookZ=150"),
        ("x=350,y=0,z=390,lookX=310,lookZ=300","x=184,y=0,z=253,lookX=144,lookZ=192"),
        ('"5 Market",x=-40','"5 Market",x=-122'),
        ('"6 Coast",x=-220,y=0,z=420','"6 Coast",x=-268,y=0,z=276'),
        ('"7 Nick pitch",x=310,y=0,z=300','"7 Nick pitch",x=144,y=0,z=192'),
        ('"8 Amphitheatre",x=90,y=32,z=-330','"8 Amphitheatre",x=8,y=32,z=-282'),
        ('"9 Volcano",x=350,y=32,z=-80','"9 Volcano",x=162,y=32,z=-70'),
        ('"10 Shrine",x=350,y=64,z=-420','"10 Shrine",x=228,y=64,z=-440'),
        ("V(112,35,-229)", "V(30,35,-181)"),
        ('{name="CoastalWalk",x=0,z=420,width=960,depth=36}', road("CoastalWalk")+','+road("PierLanding")),
        ('"GardenSpine",x=-30,z=110,width=400','"GardenSpine",x=-85,z=110,width=210'),
        ('"GardenWest",x=-90','"GardenWest",x=-177'),
        ('{name="SportsApproach",x=300,z=240,width=30,depth=320}', road("SportsApproach")+','+road("SportsApproachNorth")),
        ('"Academy",x=-290,z=-300,width=460','"Academy",x=-316,z=-300,width=408'),
        ('"Music",x=90,z=-330,width=310,depth=330','"Music",x=8,z=-282,width=240,depth=324'),
        ('"Volcano",x=355,z=-70,width=310,depth=410','"Volcano",x=150,z=-65,width=260,depth=382'),
        ('"Gardens",x=-30,z=15,width=440,depth=390','"Gardens",x=-115,z=28,width=270,depth=296'),
        ('"Coast",x=0,z=450,width=960,depth=150','"Coast",x=-60,z=300,width=512,depth=84'),
        ('"Sports",x=310,z=300','"Sports",x=144,z=192'),
        ('"Shrine",x=350,z=-420','"Shrine",x=228,z=-440'),
        ("position=V(0,16.12,-48.55)",f"position=V({BOWL_X},16.12,-48.55)"),
        ("position=V(0,16.055,-42.85)",f"position=V({BOWL_X},16.055,-42.85)"),
        ("Layout.MasterArenaCenter=V(0,16,20)", f"Layout.MasterArenaCenter=V({BOWL_X},16,20)"),
        ("Layout.MasterArenaCoach=V(-13,16,-48)",f"Layout.MasterArenaCoach=V({BOWL_X-13},16,-48)"),
        ("rect(170,300,25,55)", "rect(-2,136,25,55)"),
        ("V(80,19,150),V(80,3,250),V(-220,3,420),V(220,3,420),V(310,3,300)",
         "V(-9,19,150),V(-9,3,204),V(-268,3,276),V(172,3,276),V(144,3,192)"),
        ("V(-70,35,-330),V(90,35,-330),V(90,35,-190),V(300,35,-180),V(170,19,40),V(300,35,40),V(450,35,-250),V(450,67,-420),V(350,67,-420),V(-220,4,610),V(180,4,610)",
         # NPC strolling remains on the mainland. Only players attempt the crossing.
         "V(-125,35,-282),V(8,35,-282),V(8,35,-144),V(90,35,-133),V(-2,19,40),V(136,35,40),V(214,35,-240),V(-268,4,466),V(132,4,466)"),
    ])
    change(server / 'SoccerChallenge.luau', [
        ("the north court approach, west beach and east promenade",
         "the northwest corner, west beach and the soundwave mural"),
    ])
    change(server / 'CompactCity.luau',[
        ('station(-55,16,116,-55,150','station(-137,16,116,-137,150'),
        ('station(-25,16,116,-32,150','station(-107,16,116,-114,150'),
        ('station(264,0,335.5','station(98,0,227.5'),
        # The diagonal Anthem gallery reaches the promenade at x=-268.
        # Stand east of its footing and face the original race marker.
        ('station(-220,0,405,-220,420','station(-258,0,261,-268,276'),
        ('{-60,110,role="Tourist"', '{-142,110,role="Tourist"'),
    ])
    change(shared/'NavigationCatalog.luau', [("Vector3.new(106,3,621)", "Vector3.new(58,3,477)")])
    change(shared/'SurveySites.luau', [
        ("point(302,32,-118)","point(114,32,-108)"),
        ("point(370,0,446)","point(190,0,318)"),
        ("point(414,64,-420)","point(292,64,-440)"),
        ("point(106,0,649)","point(58,0,505)"),
    ])
    change(server/'Expedition.luau', [
        ("106,0,647","58,0,503"),
        ("111.5,2,645","63.5,2,501"),
        ("162,-.49,642.5","114,-.49,498.5"),
        ("{142,162,182}","{94,114,134}"),
        ("x,-6.9,656","x,-6.9,512"),
    ])
