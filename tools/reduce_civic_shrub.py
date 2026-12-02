"""Blender background helper for the offline shrub preparation command."""
import json
import sys
from pathlib import Path

import bpy

source, destination = map(Path, sys.argv[sys.argv.index("--") + 1:])
groups = json.loads(source.read_text())
for group in groups:
    mesh = bpy.data.meshes.new("Crown")
    mesh.from_pydata(group["points"], [], [[i - 1 for i in face] for face in group["faces"]])
    mesh.update()
    obj = bpy.data.objects.new("Crown", mesh)
    bpy.context.collection.objects.link(obj)
    decimate = obj.modifiers.new("Reduce tessellation", "DECIMATE")
    decimate.ratio = 0.38 if len(group["faces"]) > 100 else 0.55
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    reduced = evaluated.to_mesh()
    reduced.calc_loop_triangles()
    # Restore each crown's original bounds so edge clearance and soil contact survive.
    points = [tuple(v.co) for v in reduced.vertices]
    for axis in range(3):
        low, high = min(p[axis] for p in points), max(p[axis] for p in points)
        original = [p[axis] for p in group["points"]]
        start, end = min(original), max(original)
        points = [tuple(round(start + (v - low) * (end - start) / (high - low), 5)
                        if j == axis else v for j, v in enumerate(p)) for p in points]
    group["points"] = points
    group["faces"] = [[i + 1 for i in face.vertices] for face in reduced.loop_triangles]
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(obj, do_unlink=True)
destination.write_text(json.dumps(groups, separators=(",", ":")))
