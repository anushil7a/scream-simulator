"""Generate a local Studio bake script from KayKit Forest Nature Pack 1.0 FREE (CC0)."""
import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile


def foliage_groups(source):
    vertices, triangles = [], []
    for line in source.decode().splitlines():
        fields = line.split()
        if fields[:1] == ['v']:
            vertices.append(tuple(map(float, fields[1:4])))
        elif fields[:1] == ['f']:
            corners = [vertices[int(token.split('/')[0]) - 1] for token in fields[1:]]
            triangles.extend((corners[0], corners[i], corners[i+1]) for i in range(1, len(corners)-1))

    neighbors = {}
    for triangle in triangles:
        for point in triangle:
            neighbors.setdefault(point, set()).update(triangle)
    groups = []
    while neighbors:
        todo = [next(iter(neighbors))]
        group = set()
        while todo:
            point = todo.pop()
            if point not in group:
                group.add(point)
                todo.extend(neighbors.pop(point) - group)
        groups.append(group)
    assert len(groups) == 4
    low = [min(p[i] for p in vertices) for i in range(3)]
    high = [max(p[i] for p in vertices) for i in range(3)]
    origin = [(low[0]+high[0])/2, low[1], (low[2]+high[2])/2]
    scale = 4 / (high[1]-low[1])
    result = []
    for group in sorted(groups, key=lambda points: -max(p[1] for p in points)):
        points = sorted(group)
        ids = {p: i for i, p in enumerate(points, 1)}
        result.append({
            'points': [[round((p[i]-origin[i])*scale, 5) for i in range(3)] for p in points],
            'faces': [[ids[p] for p in tri] for tri in triangles if tri[0] in group],
        })
    return result


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('archive', type=Path)
    ap.add_argument('output', type=Path)
    ap.add_argument('--blender', type=Path, help='Use the supplied Blender executable to reduce crown tessellation')
    ap.add_argument('--vertices', type=Path, help='Also write the baked local vertices and triangles for inspection')
    args = ap.parse_args()
    with ZipFile(args.archive) as archive:
        source = archive.read('KayKit_Forest_Nature_Pack_1.0_FREE/Assets/obj/Bush_1_F_Color1.obj')
    assert hashlib.sha256(source).hexdigest() == '95e4727b92c30eff063cabc9557ffe667599d9bea3ceb7a869d1065bec3256e9'
    data = json.dumps(foliage_groups(source), separators=(',', ':'))
    if args.blender:
        with tempfile.TemporaryDirectory() as folder:
            source_json = Path(folder) / 'full.json'
            reduced_json = Path(folder) / 'reduced.json'
            source_json.write_text(data)
            helper = Path(__file__).with_name('reduce_civic_shrub.py')
            subprocess.run([args.blender, '--background', '--factory-startup', '--python-exit-code', '1',
                            '--python', helper, '--', source_json, reduced_json], check=True)
            data = reduced_json.read_text()
    if args.vertices:
        args.vertices.write_text(data)
    bake = Path(__file__).with_name('bake_civic_shrub.luau').read_text()
    palette = 'local colors={Color3.fromRGB(70,112,62),Color3.fromRGB(93,133,71),Color3.fromRGB(112,149,79),Color3.fromRGB(85,121,66)}\n'
    args.output.write_text('local templateName="CivicShrubs"\n' + palette + 'local sourceJson=[=[' + data + ']=]\n' + bake)
