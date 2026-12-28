"""Headless Blender check. Launch in a new background process with factory startup.

blender -b --factory-startup --disable-autoexec --python-exit-code 1 --python tools/bosses/check_export.py
Only writes under a temporary directory. Does not overwrite the native Luau data.
"""
from collections import Counter
import hashlib
import json
import math
import os
from pathlib import Path
import runpy
import shutil
import tempfile

import bmesh
import bpy

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path("tools/bosses/fidelity.py")
TABLE = Path("src/ReplicatedStorage/Shared/BossVisualData.luau")
# Reviewed boundary-bearing wedge descriptors in BossVisualData. All remaining
# objects must be watertight. A damaged primitive cannot become a "panel".
# Back door, jaw facets, furnace fins, eclipse lapels, lyre and wing panels,
# plated tassets and helmet fins are additional open wedge descriptions.
PANEL_COUNTS = {"metronome":4, "golem":8, "ignis":23, "leviathan":19,
                "conductor":27, "aurelia":52, "typhon":28}


def build(tmp):
    (tmp / SOURCE).parent.mkdir(parents=True)
    (tmp / TABLE).parent.mkdir(parents=True)
    shutil.copyfile(ROOT / SOURCE, tmp / SOURCE)
    os.environ["BOSS_RENDER_ONLY"] = "skip-all-for-check"
    try:
        runpy.run_path(str(tmp / SOURCE))
    except SystemExit as exc:
        if exc.code != 0:
            raise
    bpy.context.view_layer.update()
    staged = (tmp / TABLE).read_text(encoding="utf-8")
    assert staged == (ROOT / TABLE).read_text(encoding="utf-8"), "Runtime export drift"
    print("LUA_SHA256", hashlib.sha256(staged.encode()).hexdigest())
    return json.loads((tmp / "build/boss-fidelity/manifest.json").read_text())


def audit(objects, *, gltf=False, expected_panels=None):
    count = Counter()
    boundaries = Counter()
    for obj in objects:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.transform(obj.matrix_world)
        if gltf:
            # GLB splits a position wherever adjacent faces use distinct
            # normals or UV values. Inspect connectivity on a temporary copy.
            before = len(bm.verts)
            bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-6)
            bm.verts.index_update()
            count["splitCorners"] += before-len(bm.verts)
        bm.normal_update()
        count["objects"] += 1
        count["triangles"] += sum(len(f.verts) - 2 for f in bm.faces)
        count["reflected"] += obj.matrix_world.to_3x3().determinant() < 0
        count["noUV"] += not obj.data.uv_layers
        count["materials"] += len(obj.material_slots) != 1 or obj.active_material is None
        count["loose"] += sum(not v.link_faces for v in bm.verts)
        count["degenerate"] += sum(f.calc_area() < 1e-9 for f in bm.faces)
        count["duplicates"] += len(bm.verts) - len({tuple(v.co) for v in bm.verts})
        count["repeated"] += len(bm.faces) - len({frozenset(v.index for v in f.verts) for f in bm.faces})
        count["nonmanifold"] += sum(len(e.link_faces) > 2 for e in bm.edges)
        if all(e.is_manifold for e in bm.edges):
            count["inward"] += bm.calc_volume(signed=True) <= 0
            count["mixed"] += not all(e.is_contiguous for e in bm.edges)
        else:
            count["panels"] += 1
            assert not gltf and obj.get("boss_kind") == "Surface", ("Open solid",obj.name)
            boundaries[obj["boss_role"]] += 1
        bm.free()
    if boundaries:
        print("PANELS",dict(boundaries))
    assert boundaries == (expected_panels or {}), ("Unreviewed panel count", boundaries)
    return count


def signature(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers.active
    assert uv and len(mesh.loop_triangles) <= 20000, obj.name
    for tri in mesh.loop_triangles:
        a,b,c = (uv.data[i].uv for i in tri.loops)
        assert abs((b-a).cross(c-a)) > 1e-10, ("Collapsed UV", obj.name)
    coords = {tuple(obj.matrix_world @ v.co) for v in mesh.vertices}
    return coords, len(mesh.loop_triangles), obj.active_material.name, tuple(obj.matrix_world.translation)


def round_trip(sword, tmp):
    # Export only a rigid, closed accessory. Wedge panels are never GLB inputs.
    bpy.ops.object.select_all(action="DESELECT")
    for obj in sword:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = sword[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for obj in sword:
        if not obj.data.uv_layers:
            obj.data.uv_layers.new()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=.008)
    bpy.ops.object.mode_set(mode="OBJECT")
    file = str(tmp / "cutlass.glb")
    expected = {o.name: signature(o) for o in sword}
    assert "FINISHED" in bpy.ops.export_scene.gltf(filepath=file, export_format="GLB", use_selection=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert "FINISHED" in bpy.ops.import_scene.gltf(filepath=file, merge_vertices=True)
    result = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    stats = audit(result, gltf=True)
    print("ROUNDTRIP", dict(stats))
    assert {o.name for o in result} == set(expected)
    for obj in result:
        points, triangles, material, pivot = signature(obj)
        original, original_count, original_material, origin = expected[obj.name]
        assert math.dist(pivot,origin)<1e-5, ("Pivot drift",obj.name)
        assert (triangles, material) == (original_count, original_material), obj.name
        assert len(points) == len(original), obj.name
        for point in points:
            assert any(math.dist(point, ref)<1e-5 for ref in original), ("World vertex drift", obj.name)
    assert not any(stats[k] for k in stats if k not in {"objects","triangles","splitCorners"}), stats


def main(tmp):
    manifest = build(tmp)
    assert len(manifest) == 7
    objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(objects) == sum(item["objects"] for item in manifest.values())
    stats = audit(objects, expected_panels=PANEL_COUNTS)
    print("FULL", dict(stats))
    assert not any(stats[k] for k in stats if k not in {"objects","triangles","noUV","panels"}), stats
    # Reproduce a missing face on a throwaway copy, leaving the source intact.
    broken = next(o for o in objects if o["boss_kind"] == "Block").copy()
    broken.data = broken.data.copy()
    bm = bmesh.new()
    bm.from_mesh(broken.data)
    bm.faces.remove(next(iter(bm.faces)))
    bm.to_mesh(broken.data)
    bm.free()
    try:
        audit([broken])
    except AssertionError as exc:
        assert exc.args[0] == ("Open solid", broken.name)
        print("PASS missing face rejected")
    else:
        raise AssertionError("Damaged primitive escaped topology gate")
    sword = [o for o in objects if o.name.startswith("Cutlass")]
    print("SWORD", dict(audit(sword)))
    assert len(sword) == 8
    round_trip(sword,tmp)


if __name__ == "__main__":
    if not bpy.app.background:
        raise RuntimeError("Use a fresh background Blender process")
    with tempfile.TemporaryDirectory(prefix="boss-export-review-") as tmpdir:
        main(Path(tmpdir))
