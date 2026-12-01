"""Remove legacy geometry that masks the new landmarks in the staged scene."""
from pathlib import Path

def omit_rows(path, prefix, names):
    lines = Path(path).read_text(encoding="utf-8").splitlines(keepends=True)
    keys = {prefix + name + '"' for name in names}
    remaining = [line for line in lines if not any(line.lstrip().startswith(key) for key in keys)]
    if len(lines) - len(remaining) != len(keys):
        raise ValueError(f"Changed source geometry in {path.name}")
    path.write_text("".join(remaining), encoding="utf-8")

def apply(shared, server):
    omit_rows(shared / "CompactLayout.luau", '{id="',
              ["Crystal0","Crystal1","Crystal2","VolcanicRidge10","VolcanicRidge11"])
    omit_rows(server / "Map10FinishGeometry.luau", '{"',
              ["LandmarkBasalt10Long","LandmarkBasalt10Cut","LandmarkBasalt11Long","LandmarkBasalt11Cut"])
