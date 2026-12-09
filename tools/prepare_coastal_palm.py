"""Prepare the two frond layers of Kenney Nature Kit 2.1's short palm for a local Studio bake."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile


def crown_layers(source):
    vertices, groups, bark = [], [], []
    for line in source.decode().splitlines():
        fields = line.split()
        if fields[:1] == ['v']:
            vertices.append(tuple(map(float, fields[1:4])))
        elif fields[:1] == ['usemtl']:
            if fields[1] == 'leafsGreen':
                groups.append([])
                faces = groups[-1]
            else:
                assert fields[1] == 'woodBark'
                faces = bark
        elif fields[:1] == ['f']:
            assert len(fields) == 4
            faces.append([int(corner.split('/')[0]) - 1 for corner in fields[1:]])

    # Match the real attachment ring, so the retained gameplay trunk meets the leaves.
    bark_points = {vertices[i] for face in bark for i in face}
    top = max(p[1] for p in bark_points)
    ring = [p for p in bark_points if p[1] == top]
    origin = [sum(p[k] for p in ring) / len(ring) for k in range(3)]
    xs = [vertices[i][0] for group in groups for face in group for i in face]
    scale = 12 / (max(xs) - min(xs))
    assert len(ring) == 4 and [len(group) for group in groups] == [150, 150]
    result = []
    for group in groups:
        used = sorted({i for face in group for i in face})
        indices = {i: n for n, i in enumerate(used, 1)}
        result.append({
            'points': [[round((vertices[i][k] - origin[k]) * scale, 5) for k in range(3)] for i in used],
            'faces': [[indices[i] for i in face] for face in group],
        })
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    with ZipFile(args.archive) as archive:
        source = archive.read('Models/OBJ format/tree_palmDetailedShort.obj')
    if hashlib.sha256(source).hexdigest() != '993e93a6e7bffa168b47d89dfac3539531142db6ef1f342ac6d0def74ad3c40e':
        raise ValueError('Expected the reviewed Kenney Nature Kit 2.1 palm OBJ')
    data = json.dumps(crown_layers(source), separators=(',', ':'))
    bake = Path(__file__).with_name('bake_civic_shrub.luau').read_text()
    args.output.write_text('local templateName="CoastalPalmCrown"\n'
                           'local colors={Color3.fromRGB(59,115,75),Color3.fromRGB(103,150,81)}\n'
                           + 'local sourceJson=[=[' + data + ']=]\n' + bake)
