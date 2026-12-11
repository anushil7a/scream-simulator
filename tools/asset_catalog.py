"""List package contents without extraction. Only decode bounded PNG/JPEG previews."""
import argparse
import json
from pathlib import Path
from zipfile import ZipFile, BadZipFile

from PIL import Image, ImageDraw

MODELS = {'.obj', '.fbx', '.glb', '.gltf', '.blend', '.dae', '.rbxm', '.rbxmx', '.rbxl', '.rbxlx'}
REVIEW = {'.py', '.lua', '.luau', '.exe', '.dll', '.bat', '.ps1', '.js', '.cmd', '.msi', '.zip', '.rar', '.7z'}
IMAGES = {'.jpg', '.jpeg', '.png'}


def inspect(pack, archive, member):
    path = Path(member.filename) if member else pack
    suffix = path.suffix.lower()
    row = {'file': str(pack), 'member': member.filename if member else '',
           'bytes': member.file_size if member else pack.stat().st_size}
    if member:
        row['crc32'] = f'{member.CRC:08x}'
    if suffix in REVIEW or suffix.startswith('.rb') or suffix == '.blend':
        row['review'] = 'hold for inspection'
    if suffix in IMAGES | {'.obj'} and row['bytes'] <= 8_000_000:
        with (archive.open(member) if member else pack.open('rb')) as stream:
            if suffix == '.obj':
                row['face_triangles'] = sum(max(0, len(fields)-3) for line in stream
                                            if (fields := line.split(b'#')[0].split()) and fields[0] == b'f')
            else:
                with Image.open(stream, formats=['PNG', 'JPEG']) as image:
                    row['pixels'] = image.size
    return row


def catalog(root, output):
    output.mkdir(parents=True, exist_ok=True)
    rows, previews = [], []
    for pack in sorted(root.rglob('*')):
        if not pack.is_file() or pack.is_relative_to(output) or pack.is_symlink():
            continue
        suffix = pack.suffix.lower()
        try:
            if suffix != '.zip':
                if suffix in MODELS | IMAGES | {'.rar', '.7z', '.wav', '.ogg', '.mp3'}:
                    rows.append(inspect(pack, None, None))
                continue
            with ZipFile(pack) as archive:
                files = [m for m in archive.infolist() if not m.is_dir() and not m.filename.startswith("__MACOSX/")]
                licenses = [m.filename for m in files if any(t in Path(m.filename).name.lower()
                            for t in ('license', 'licence', 'copying', 'attribution'))]
                rows.append({'file': str(pack), 'entries': len(files), 'license_candidates': licenses,
                             'rights': 'verify before use'})
                budget = 128_000_000
                for m in files:
                    ext = Path(m.filename).suffix.lower()
                    if ext in IMAGES | {'.obj'} and m.file_size <= 8_000_000:
                        budget -= m.file_size
                    if budget < 0 and ext in IMAGES | {'.obj'}:
                        rows.append({'file': str(pack), 'member': m.filename, 'review': 'metadata budget exceeded'})
                        continue
                    try:
                        rows.append(inspect(pack, archive, m))
                    except (OSError, ValueError, RuntimeError, BadZipFile, Image.DecompressionBombError) as e:
                        rows.append({'file': str(pack), 'member': m.filename, 'review': type(e).__name__})
                candidates = [m for m in files if Path(m.filename).suffix.lower() in IMAGES
                              and m.file_size < 5_000_000 and any(t in m.filename.lower()
                              for t in ('preview', 'overview', 'sample', 'thumbnail', 'cover'))]
                if candidates:
                    with archive.open(min(candidates, key=lambda x: len(x.filename))) as stream:
                        with Image.open(stream, formats=['PNG', 'JPEG']) as image:
                            if image.width * image.height <= 16_000_000:
                                image = image.convert('RGBA')
                                image.thumbnail((220, 132))
                                previews.append((pack.stem, image.convert('RGB')))
        except (OSError, ValueError, RuntimeError, BadZipFile, Image.DecompressionBombError) as e:
            rows.append({'file': str(pack), 'review': type(e).__name__})
    index = output / 'catalog.jsonl'
    temp = index.with_suffix('.tmp')
    temp.write_text(''.join(json.dumps(row) + '\n' for row in rows), encoding='utf-8')
    temp.replace(index)
    if previews:
        sheet = Image.new('RGB', (960, 170 * ((len(previews)+3)//4)), '#16202b')
        draw = ImageDraw.Draw(sheet)
        for i, (name, image) in enumerate(previews):
            x, y = 240*(i%4), 170*(i//4)
            sheet.paste(image, (x+8, y+4))
            draw.text((x+8, y+138), name[:38], fill='white')
        sheet.save(output / 'packages.jpg', quality=90)
    print(len(rows), 'entries,', len(previews), 'package previews,',
          sum('review' in r for r in rows), 'review flags')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    if not args.root.is_dir():
        parser.error('Missing asset directory')
    catalog(args.root.resolve(), args.output.resolve())
