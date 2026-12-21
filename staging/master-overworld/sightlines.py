"""Adjust legacy geometry around the staged landmarks."""
import re
from decimal import Decimal
from pathlib import Path


def lower_stormbreak_facets(path):
    source = path.read_text(encoding="utf-8")
    if source.count('id="IslandCore5",position=Vector3.new(380.0,-48,-10.0),size=Vector3.new(160,96,980)') != 1:
        raise ValueError("Stormbreak island shelf changed")

    # Retain each south shelf's original slab spacing, depth and rotation.
    rows = ((2, -332, 510, range(4, 6)), (3, -132, 525, range(7)),
            (4, 98, 510, range(7)), (5, 318, 480, range(5)))
    for shelf, first_x, z, indices in rows:
        for index in indices:
            name = f"CliffFacet{shelf}_{index}_{z}"
            x = first_x + 35 * index
            old_y, yaw = ((-50, 8), (-47, 15), (-44, 22))[index % 3]
            prefix = f'{{id="{name}",position=Vector3.new({x},{old_y},{z}),size=Vector3.new(39,87,29),'
            suffix = f'collidable=true,rotation=Vector3.new(0,{yaw},0),material="SmoothPlastic"}},'
            pattern = re.compile(re.escape(prefix) + r"[^\n]*" + re.escape(suffix))
            if len(pattern.findall(source)) != 1:
                raise ValueError(f"Stormbreak shoreline changed in {name}")
            # Lower the existing top below the beach, retaining its footprint and buried bottom.
            bottom = old_y - 87/2
            top = -10
            center, height = (bottom+top)/2, top-bottom
            replacement = f'{{id="{name}",position=Vector3.new({x},{center},{z}),size=Vector3.new(39,{height},29),'
            source = source.replace(prefix,replacement,1)
    path.write_text(source, encoding="utf-8")


def tint_distant_sea(path):
    # Deep horizon tiles extend the Terrain ocean beyond its edge. Tall translucent
    # side faces draw dark lines at their joins when seen from a low coastal view.
    def thin_horizon(match):
        x, y, z, width, height, depth = match.groups()
        center = float(y) + float(height) / 2 - 0.05
        return f"position=Vector3.new({x},{center:g},{z}),size=Vector3.new({width},0.1,{depth})"

    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
    original = "color=Color3.fromRGB(39,162,181)"
    geometry = r"position=Vector3\.new\(([^,]+),([^,]+),([^)]+)\),size=Vector3\.new\(([^,]+),([^,]+),([^)]+)\)"
    for index, line in enumerate(lines):
        if line.startswith(('{id="Sea",', '{id="SeaHorizon')):
            if original not in line:
                raise ValueError("Overworld sea tile palette changed")
            if line.startswith('{id="SeaHorizon'):
                line, count = re.subn(geometry, thin_horizon, line)
                if count != 1:
                    raise ValueError("Overworld horizon tile geometry changed")
            lines[index] = line.replace(original, "color=Color3.fromRGB(100,148,171)", 1)
    path.write_text("".join(lines), encoding="utf-8")


def blend_astral_approach(path):
    source = path.read_text(encoding="utf-8")
    approach = (
        '{id="ShrineApproach",position=Vector3.new(400.0,63.08,-420.0),size=Vector3.new(28,2,100.0),'
        'color=Color3.fromRGB(239,219,172),collidable=true,rotation=Vector3.new(-0.0,-90.0,0),'
        'material="SmoothPlastic"},'
    )
    floor = (
        '{id="FloatingShrine",position=Vector3.new(350,57.0,-420),size=Vector3.new(14,136,136),'
        'color=Color3.fromRGB(101,71,132),collidable=true,rotation=Vector3.new(0,0,90),'
        'material="SmoothPlastic",shape="Cylinder"},'
    )
    if source.count(approach) != 1 or source.count(floor) != 1:
        raise ValueError("Astral shrine approach or floor changed")

    # The raised approach is still the route from the ascent to the arena.
    # Match its landing to the shrine floor so attack markings read across the join.
    path.write_text(source.replace(approach, approach.replace("239,219,172", "101,71,132"), 1), encoding="utf-8")


def turn_astral_decor(path):
    names = (
        {f"EastPortal{part}{side}" for side in (-1, 1)
         for part in ("Foot", "Pillar", "Flute", "Capital", "Crown", "CrownTrim")}
        | {f"EastPortalRune{index}" for index in range(5)}
        | {f"EastCrystal{index}{part}" for index in range(4)
           for part in ("Facet0", "Facet1", "Facet2", "Facet3", "Facet4", "Inclusion")}
        | {"EastShrineMarquee"}
    )
    candidate = re.compile(r'^\s*\{"(EastPortal[^"]*|EastCrystal[^"]*|EastShrineMarquee)"')
    number = r"-?\d+(?:\.\d+)?"
    vector = rf"Vector3\.new\({number},{number},{number}\)"
    row = re.compile(
        rf'(?P<start>\s*\{{"[^"]+",Vector3\.new\()(?P<x>{number}),(?P<y>{number}),(?P<z>{number})'
        rf'(?P<body>\),{vector},Color3\.fromRGB\(\d+,\d+,\d+\),Vector3\.new\({number},)'
        rf'(?P<yaw>{number})(?P<end>,{number}\),"(?:SmoothPlastic|Slate|Metal|Neon)","Block"\}},)'
    )
    seen = set()
    output = []
    for line in path.read_text(encoding="utf-8").splitlines(keepends=True):
        name_match = candidate.match(line)
        if not name_match:
            output.append(line)
            continue
        name = name_match[1]
        match = row.fullmatch(line.removesuffix("\n"))
        if match is None or name not in names or name in seen:
            raise ValueError(f"Unexpected Astral decoration row: {name}")

        # Roblox yaw +90 maps local (x,z) to (z,-x) around the arena home.
        x = 350 + (Decimal(match["z"]) + 420)
        z = -420 - (Decimal(match["x"]) - 350)
        yaw = Decimal(match["yaw"]) + 90
        newline = "\n" if line.endswith("\n") else ""
        output.append(f'{match["start"]}{x:f},{match["y"]},{z:f}{match["body"]}{yaw:f}{match["end"]}{newline}')
        seen.add(name)
    if missing := names - seen:
        raise ValueError(f"Missing Astral decoration rows: {', '.join(sorted(missing))}")
    path.write_text("".join(output), encoding="utf-8")


def omit_rows(path, prefix, names):
    lines = Path(path).read_text(encoding="utf-8").splitlines(keepends=True)
    keys = {prefix + name + '"' for name in names}
    remaining = [line for line in lines if not any(line.lstrip().startswith(key) for key in keys)]
    if len(lines) - len(remaining) != len(keys):
        raise ValueError(f"Changed source geometry in {path.name}")
    path.write_text("".join(remaining), encoding="utf-8")

def apply(shared, server):
    tint_distant_sea(shared / "CompactLayout.luau")
    lower_stormbreak_facets(shared / "CompactLayout.luau")
    blend_astral_approach(shared / "CompactLayout.luau")
    turn_astral_decor(server / "Map10FinishGeometry.luau")
    # Keep the planter with the palms, out of the boat sightline from the road.
    finish = server / "Map10FinishGeometry.luau"
    source = finish.read_text(encoding="utf-8")
    for name in ("CoastPlanter4", "CoastPlanterSoil4", "CoastAgave4_0", "CoastAgave4_1", "CoastAgave4_2"):
        marker = f'{{"{name}",Vector3.new(173,'
        if source.count(marker) != 1:
            raise ValueError(f"Changed outrigger planter in {name}")
        source = source.replace(marker, f'{{"{name}",Vector3.new(160,')
    finish.write_text(source, encoding="utf-8")
    omit_rows(shared / "CompactLayout.luau", '{id="',
              ["Crystal0","Crystal1","Crystal2","VolcanicRidge10","VolcanicRidge11"])
    omit_rows(server / "Map10FinishGeometry.luau", '{"',
              ["LandmarkBasalt10Long","LandmarkBasalt10Cut","LandmarkBasalt11Long","LandmarkBasalt11Cut"])
