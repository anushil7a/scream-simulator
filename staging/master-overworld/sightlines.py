"""Adjust legacy geometry around the staged landmarks."""
import re
from pathlib import Path


def lower_stormbreak_facets(path):
    source = path.read_text(encoding="utf-8")
    if source.count('id="IslandCore5",position=Vector3.new(380.0,-48,-10.0),size=Vector3.new(160,96,980)') != 1:
        raise ValueError("Stormbreak island shelf changed")

    # Match the three rotated cliff slabs exactly by geometry, including their original height.
    facets = (
        ("CliffFacet5_2_480", 388, -44, 22),
        ("CliffFacet5_3_480", 423, -50, 8),
        ("CliffFacet5_4_480", 458, -47, 15),
    )
    for name, x, old_y, yaw in facets:
        prefix = f'{{id="{name}",position=Vector3.new({x},{old_y},480),size=Vector3.new(39,87,29),'
        suffix = f'collidable=true,rotation=Vector3.new(0,{yaw},0),material="SmoothPlastic"}},'
        pattern = re.compile(re.escape(prefix) + r"[^\n]*" + re.escape(suffix))
        if len(pattern.findall(source)) != 1:
            raise ValueError(f"Stormbreak shoreline changed in {name}")
        # Lower the existing top below the beach, retaining its footprint and buried bottom.
        bottom = old_y - 87/2
        top = -10
        center, height = (bottom+top)/2, top-bottom
        replacement = f'{{id="{name}",position=Vector3.new({x},{center},480),size=Vector3.new(39,{height},29),'
        source = source.replace(prefix,replacement,1)
    path.write_text(source, encoding="utf-8")


def omit_rows(path, prefix, names):
    lines = Path(path).read_text(encoding="utf-8").splitlines(keepends=True)
    keys = {prefix + name + '"' for name in names}
    remaining = [line for line in lines if not any(line.lstrip().startswith(key) for key in keys)]
    if len(lines) - len(remaining) != len(keys):
        raise ValueError(f"Changed source geometry in {path.name}")
    path.write_text("".join(remaining), encoding="utf-8")

def apply(shared, server):
    lower_stormbreak_facets(shared / "CompactLayout.luau")
    omit_rows(shared / "CompactLayout.luau", '{id="',
              ["Crystal0","Crystal1","Crystal2","VolcanicRidge10","VolcanicRidge11"])
    omit_rows(server / "Map10FinishGeometry.luau", '{"',
              ["LandmarkBasalt10Long","LandmarkBasalt10Cut","LandmarkBasalt11Long","LandmarkBasalt11Cut"])
