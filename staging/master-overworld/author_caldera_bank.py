"""Author a local basalt bank study in a fresh Blender background session.

blender -b --factory-startup --python-exit-code 1 --python staging/master-overworld/author_caldera_bank.py -- --output build/caldera-bank-new
"""
import argparse
import json
import math
from pathlib import Path
import re
import sys

import bmesh
import bpy


ROOT = Path(__file__).resolve().parents[2]
NAME = "EastLava11Bank"
PALETTE = ((64, 60, 59), (72, 67, 64), (53, 48, 48), (86, 70, 62))
# Stations use Roblox local +Z depth. Blender stores -depth in Y for glTF Y-up.
RIDGES = (
    ((-21, -5.27, -3.84, .09),
     (-17, -5.91, -1.67, .47),
     (-13, -5.64, -1.21, 1.07),
     (-10, -5.95, -2.16, .57),
     (-7.4, -4.86, -1.81, .19)),
    ((-3.9, -5.86, -3.30, .17),
     (-1.8, -5.63, -1.53, .73),
     (1.9, -5.91, -1.90, .99),
     (4.2, -5.58, -2.57, .37),
     (8.2, -4.80, -3.47, .11)),
)


def close_mesh(name, verts, faces, colors, materials):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -depth, height) for x, depth, height in verts], [], faces)
    for material in materials:
        mesh.materials.append(material)
    for face, color in zip(mesh.polygons, colors, strict=True):
        face.material_index = color
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(edge.is_manifold for edge in bm.edges)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    assert bm.calc_volume(signed=True) > 0
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def shell(name, stations, materials):
    verts = []
    for i, (depth, outer, inner, rise) in enumerate(stations):
        spread = inner - outer
        verts.extend((
            (outer, depth, -.23),
            (outer + spread * (.29 + .10 * (i % 2)), depth + .28, rise * .29),
            (outer + spread * (.58 + .14 * (i % 3)), depth - .37, rise),
            (inner - spread * (.06 + .09 * (i % 2)), depth + .26, rise * .58),
            (inner, depth, -.18),
        ))
    faces = [(4, 3, 2, 1, 0)]
    colors = [2]
    for i in range(len(stations) - 1):
        for side in range(5):
            j, k = 5 * i + side, 5 * i + (side + 1) % 5
            faces.append((j, k, k + 5, j + 5))
            colors.append((2, 0, 1, 2, 2)[side])
    end = (len(stations) - 1) * 5
    faces.append(tuple(end + i for i in range(5)))
    colors.append(2)
    return close_mesh(name, verts, faces, colors, materials)


def fracture(name, across, depth, width, reach, rise, skew, materials):
    # Small closed scree pieces taper the ridge ends and break up the channel lip.
    x, d = across, depth
    verts = ((x - width, d - reach, -.16), (x + width, d - reach * .74, -.12),
             (x + width * .65, d + reach, -.13), (x - width, d + reach * .72, -.17),
             (x + width * .36, d - reach * .37, rise * .71),
             (x + width * skew, d + reach * .44, rise))
    faces = ((0, 1, 2, 3), (0, 4, 1), (1, 4, 5, 2), (2, 5, 3),
             (3, 5, 4, 0))
    return close_mesh(name, verts, faces, (2, 1, 3, 0, 2), materials)


def placement():
    catalog = (ROOT / "src/ServerScriptService/Map10FinishGeometry.luau").read_text(encoding="utf-8")
    rows = [line for line in catalog.splitlines() if '{"EastLava11Shoulder",' in line]
    if len(rows) != 1:
        raise ValueError("Expected one source EastLava11 corridor")
    center, size, rotation = [tuple(map(float, v.split(","))) for v in re.findall(r"Vector3.new\(([^)]*)\)", rows[0])]
    if (center, size, rotation) != ((407.5, 32.48, -160), (12, .1, 55.901699), (0, -153.434949, 0)):
        raise ValueError("EastLava11 source corridor changed")
    return (center[0], 32, center[2]), math.radians(rotation[1]), size


def preview(origin, yaw, data):
    lines = []
    for component in data:
        rgb = ",".join(map(str, component["rgb"]))
        coords = [f"V({x:.5f},{h:.5f},{d:.5f})" for x, h, d in component["vertices"]]
        lines.append(f"triangle({','.join(coords)},Color3.fromRGB({rgb}))")
    return f'''-- Run in a zero-ID local Studio place after its caldera has spawned.
local Run = game:GetService("RunService")
assert(Run:IsStudio() and game.PlaceId == 0 and game.GameId == 0, "Local preview only")
local V = Vector3.new
local origin = CFrame.new({origin[0]},{origin[1]},{origin[2]}) * CFrame.Angles(0,{yaw:.9f},0)
local name = "{NAME}Preview"
local before = workspace:FindFirstChild(name)
assert(not before or before:GetAttribute("CalderaBankPrototype"), "Preview name already used")
local model = Instance.new("Model")
model.Name = name
model:SetAttribute("CalderaBankPrototype", true)
local function triangle(a,b,c,color)
 if (b-a).Magnitude < (c-a).Magnitude then b,c=c,b end
 if (b-a).Magnitude < (c-b).Magnitude then a,c=c,a end
 local edge = (b-a).Unit
 local foot = a + edge * (c-a):Dot(edge)
 local up = (c-foot).Unit
 for _,tip in {{a,b}} do
  local length = (foot-tip).Magnitude
  if length < .05 then continue end
  local back = (foot-tip).Unit
  local wedge = Instance.new("WedgePart")
  wedge.Name = "Basalt facet"
  wedge.Size = V(.05,(c-foot).Magnitude,length)
  wedge.CFrame = origin * CFrame.fromMatrix((tip+c)/2,up:Cross(back),up,back)
  wedge.Material = Enum.Material.Basalt
  wedge.Color = color
  wedge.Anchored = true
  wedge.CanCollide = false
  wedge.CanTouch = false
  wedge.CanQuery = false
  wedge.Parent = model
 end
end
{chr(10).join(lines)}
if before then before:Destroy() end
model.Parent = workspace
print("Installed local basalt bank preview", #model:GetChildren())
'''


def main():
    separator = sys.argv.index("--") if "--" in sys.argv else len(sys.argv)
    startup = sys.argv[1:separator]
    factory_objects = {"Camera": "CAMERA", "Cube": "MESH", "Light": "LIGHT"}
    if (not bpy.app.background or "--factory-startup" not in startup or startup.count("--python") != 1
            or any(flag in startup for flag in ("--python-expr", "--python-text", "--python-console", "--addons"))
            or bpy.data.filepath or bpy.data.is_dirty
            or {obj.name: obj.type for obj in bpy.data.objects} != factory_objects):
        raise RuntimeError("Start Blender in fresh background mode with --factory-startup and no .blend loaded.")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "build/caldera-bank",
                        help="New output directory. Existing paths are rejected.")
    output = parser.parse_args(sys.argv[separator + 1:]).output.resolve()
    origin, yaw, size = placement()
    try:
        output.mkdir(parents=True)
    except FileExistsError as error:
        raise RuntimeError(f"Output path already exists: {output}. Choose a new --output directory.") from error
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    materials = []
    for name, color in zip(("Basalt", "Oxidized crown", "Deep fracture", "Warm fractured face"), PALETTE, strict=True):
        material = bpy.data.materials.new(name)
        material.diffuse_color = tuple(channel / 255 for channel in color) + (1,)
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = material.diffuse_color
        shader.inputs["Roughness"].default_value = .89
        materials.append(material)
    objects = [shell(f"Broken basalt shelf {i+1}", stations, materials) for i, stations in enumerate(RIDGES)]
    scree = ((-5.14, -22.2, .61, 1.40, .24, -.49), (-2.07, -14.5, .61, 1.36, .64, .48),
             (-4.77, -6.4, 1.04, 1.24, .31, -.52), (-2.81, -5.2, .56, .86, .43, .62),
             (-2.16, 2.5, .59, 1.32, .52, -.44), (-4.41, 9.3, .94, 1.62, .24, -.62))
    for i, chip in enumerate(scree):
        objects.append(fracture(f"Basalt scree {i+1}", *chip, materials))
    data = []
    all_vertices = []
    total = 0
    wedges = 0
    for obj in objects:
        obj.select_set(True)
        mesh = obj.data
        mesh.calc_loop_triangles()
        all_vertices.extend((v.co.x, -v.co.y, v.co.z) for v in mesh.vertices)
        total += len(mesh.loop_triangles)
        for face in mesh.loop_triangles:
            points = [mesh.vertices[i].co for i in face.vertices]
            assert face.area > .001
            if max(v.z for v in points) <= 0:
                continue
            a, b, c = max(((points[0], points[1], points[2]), (points[1], points[2], points[0]),
                           (points[2], points[0], points[1])), key=lambda p: (p[1] - p[0]).length)
            axis = (b-a).normalized()
            foot = a + axis * (c-a).dot(axis)
            assert (c-foot).length >= .05
            wedges += sum((p-foot).length >= .05 for p in (a,b))
            data.append({"part": obj.name, "vertices": [(v.x, v.z, -v.y) for v in points],
                         "rgb": PALETTE[face.material_index]})
    assert all(abs(x) < size[0] / 2 and abs(d) < size[2] / 2 for x,d,h in all_vertices)
    assert wedges <= 230
    all_world = [(origin[0]+x*math.cos(yaw)+d*math.sin(yaw), origin[1]+h,
                  origin[2]-x*math.sin(yaw)+d*math.cos(yaw)) for x,d,h in all_vertices]
    bounds = lambda coords: [tuple(round(f(row[i] for row in coords), 4) for i in range(3)) for f in (min,max)]
    source = {"originRoblox": origin, "yawDegrees": round(math.degrees(yaw),6),
              "boundsLocalRobloxXYZ": bounds([(x,h,d) for x,d,h in all_vertices]),
              "boundsWorldRobloxXYZ": bounds(all_world),
              "meshObjects": len(objects), "closedMeshTriangles": total,
              "visiblePreviewTriangles": len(data), "previewWedges": wedges}
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.wm.save_as_mainfile(filepath=str(output / f"{NAME}.blend"))
    bpy.ops.export_scene.gltf(filepath=str(output / f"{NAME}.glb"), export_format="GLB", use_selection=True)
    (output / f"{NAME}Preview.luau").write_text(preview(origin,yaw,data), encoding="utf-8")
    (output / f"{NAME}Triangles.json").write_text(json.dumps(source | {"visibleTriangles": data}, indent=2), encoding="utf-8")
    print(json.dumps(source, indent=2))


if __name__ == "__main__":
    main()
