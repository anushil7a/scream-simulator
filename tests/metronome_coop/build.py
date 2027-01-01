"""Build a two-client Metronome test. Use --working-tree for the local kit candidate."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
root = here.parents[1]
spec = importlib.util.spec_from_file_location('fixture', root / 'tests/meridian_crossing/build.py')
fixture = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fixture)
output = root / 'build/metronome-coop-qa/MetronomeCoopFixture.rbxl'
test_args = 'MetronomeCoopQA'


def inject(snapshot, commit):
    bootstrap = snapshot / 'src/ServerScriptService/Bootstrap.server.luau'
    client = snapshot / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
    if not (bootstrap.parent / 'BossRooms.luau').is_file():
        raise RuntimeError('BossRooms missing from snapshot. Use --working-tree for uncommitted party changes.')
    source = '''
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 or game.GameId~=0 then return end
local coopTest=game:GetService("StudioTestService")
if coopTest:GetTestArgs()~="MetronomeCoopQA" then return end
local coopHit,coopReward,coopDone
local coopBase=%s
task.delay(65,function()
 if not coopDone then coopTest:EndTest('{"ok":false,"error":"co-op watchdog"}') end
end)
''' % json.dumps(commit) + bootstrap.read_text(encoding='utf-8')
    commerce = 'local ShopCatalog=require(ReplicatedStorage.Shared.ShopCatalog)'
    source = fixture.replace_once(source, commerce, commerce + '\nassert(Config.MovementPassId==0)\nfor _,offer in ipairs(ShopCatalog.Items) do assert(offer.id==0) end')
    source = fixture.replace_once(source, '   dealt+=bosses:Hit(target.boss,p,hit.damage,now)', '''   local actual=bosses:Hit(target.boss,p,hit.damage,now)
   dealt+=actual
   if coopHit and actual>0 then coopHit(p,target.boss,actual) end''')
    source = fixture.replace_once(source, '   local xpCredit=xp(p,math.floor(spec.xp*share))', '''   local xpCredit=xp(p,math.floor(spec.xp*share))
   if coopReward then coopReward(p,spec,share,xpCredit,coinCredit) end''')
    bootstrap.write_text(source + '\n' + (here / 'Coop.server.luau').read_text(encoding='utf-8'), encoding='utf-8')
    client.write_text(client.read_text(encoding='utf-8') + '\n' + (here / 'Coop.client.luau').read_text(encoding='utf-8'), encoding='utf-8')


def build_working_tree():
    play = root.parent / 'Play'
    play.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='coop-', dir=play) as directory:
        snapshot = Path(directory)
        for folder in ('src', 'assets', 'staging/master-overworld'):
            shutil.copytree(root / folder, snapshot / folder, ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
        shutil.copy2(root / 'default.project.json', snapshot)
        # Fingerprint the actual inputs, including uncommitted modules and probes.
        digest = hashlib.sha256()
        for path in sorted(snapshot.rglob('*')):
            if path.is_file():
                digest.update(path.relative_to(snapshot).as_posix().encode() + b'\0' + path.read_bytes() + b'\0')
        for name in ('build.py', 'Coop.server.luau', 'Coop.client.luau'):
            digest.update(name.encode() + b'\0' + (here / name).read_bytes() + b'\0')
        source = digest.hexdigest()
        inject(snapshot, 'working-tree:' + source)
        subprocess.run([sys.executable, '-B', 'staging/master-overworld/build.py'], cwd=snapshot, check=True)
        target = play / ('MetronomeCoopFixture-' + source[:12] + '.rbxl')
        artifact = snapshot / 'build/MasterOverworld-Studio.rbxl'
        if target.exists() and target.read_bytes() != artifact.read_bytes():
            raise FileExistsError(f'Refusing to overwrite another build at {target}')
        if not target.exists():
            artifact.rename(target)
        print(target, 'source', source, 'test', test_args)
        return target


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--working-tree', action='store_true', help='Build the current checkout into the kit Play directory')
    if parser.parse_args().working_tree:
        output = build_working_tree()
    else:
        fixture.build_fixture(output, test_args, inject)
    print('SHA256', hashlib.sha256(output.read_bytes()).hexdigest())
