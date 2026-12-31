"""Smoke-test workflow utilities with disposable data and no game or network access."""
import hashlib
import json
import os
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile
import subprocess
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def verified_lune(explicit=None):
    # Match the Windows binary pinned by tests/verify_lune.py before executing it.
    selected = explicit or os.environ.get('LUNE_EXE') or shutil.which('lune.exe')
    if selected:
        selected = shutil.which(selected) or selected
    relative = 'toolchain/lune/0.11.2/lune.exe'
    paths = [Path(selected)] if selected else [ROOT.parent / relative, ROOT / '../../../work' / relative]
    for path in paths:
        if path.is_file():
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if digest != '78e4ad166e37f7997954403b0f84e521fa8bc2f20c3823e5f4c2ba67ce942a18':
                raise SystemExit('Unexpected Lune binary. Check LUNE_EXE against the reviewed Windows pin.')
            return path.resolve()
    raise SystemExit('Set LUNE_EXE to the verified Windows Lune 0.11.2 executable.')


def run(*args, expected=0):
    result = subprocess.run(args, capture_output=True, text=True, cwd=ROOT)
    if result.returncode != expected:
        raise AssertionError((args, result.stdout, result.stderr))
    return result.stdout


def check(folder, lune):
    a, b, diff = [folder / name for name in ('a.png', 'b.png', 'diff.png')]
    image = Image.new('RGB', (100, 100), 'black')
    image.save(a)
    image.paste('white', (0, 0, 10, 10))
    image.save(b)
    qa = [sys.executable, 'tools/review_capture.py']
    assert not json.loads(run(*qa, 'compare', a, a, diff))['review']
    result = json.loads(run(*qa, 'compare', a, b, diff, expected=1))
    assert result['changed_pixels'] == 100 and result['bright_fraction'] == [0, .01]
    data = folder / 'sample.json'
    for x, code in ((50, 0), (49, 1), (51, 1)):
        data.write_text(json.dumps({'viewport': [100, 100], 'boxes': {'A': [0,0,50,50], 'B': [x,0,50,50]}}))
        assert len(json.loads(run(*qa, 'layout', data, expected=code))['issues']) == code
    for profile, ms, code in (
        ('desktop', 16, 0), ('desktop', 24, 1), ('console', 16, 0), ('console', 17, 1),
        ('tablet', 16, 0), ('tablet', 18, 1), ('phone', 16, 0), ('phone', 20, 1),
        ('low-end-phone', 30, 0), ('low-end-phone', 40, 1),
    ):
        data.write_text(json.dumps(dict(profile=profile, device='fixture', graphics=5, scene='mock',
                                        workload='fixture', build='mock', frame_ms=[ms]*300)))
        assert json.loads(run(*qa, 'benchmark', data, expected=code))['review'] == bool(code)
    invalid = json.loads(data.read_text())
    invalid['frame_ms'] = [True] * 300
    data.write_text(json.dumps(invalid))
    rejected = subprocess.run([*qa, 'benchmark', data], cwd=ROOT, capture_output=True, text=True)
    assert rejected.returncode and 'Need at least 300 positive frame times' in rejected.stderr
    with ZipFile(folder / 'kit.zip', 'w') as archive:
        archive.write(a, 'Preview.png')
        archive.writestr('tree.obj', 'f 1 2 3 4')
        archive.writestr('license.txt', 'review only')
        archive.writestr('unexpected.lua', 'error("never execute")')
    out = folder / 'reports'
    run(sys.executable, 'tools/asset_catalog.py', folder, out)
    rows = [json.loads(line) for line in (out / 'catalog.jsonl').read_text().splitlines()]
    assert any(r.get('face_triangles') == 2 for r in rows)
    assert any(r.get('license_candidates') == ['license.txt'] for r in rows)
    assert any(r.get('member') == 'unexpected.lua' and 'review' in r for r in rows)
    assert (out / 'packages.jpg').is_file() and not (folder / 'unexpected.lua').exists()
    model = folder / 'fixture.rbxmx'
    for kind in ('Folder', 'Script', 'ModuleScript', 'LocalScript'):
        model.write_text(f'<roblox version="4"><Item class="{kind}" referent="RBX0"><Properties/></Item></roblox>')
        output = run(lune, 'run', 'tools/inspect_import.luau', str(model), expected=int(kind != 'Folder'))
        assert ('0 scripts' in output) == (kind == 'Folder')
    print('PASS pixel changes, glare, HUD bounds, frame budgets, ZIP inventory and all three script classes')


if __name__ == '__main__':
    with TemporaryDirectory() as directory:
        check(Path(directory), verified_lune(sys.argv[1] if len(sys.argv) > 1 else None))
