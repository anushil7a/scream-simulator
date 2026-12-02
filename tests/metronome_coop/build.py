"""Build an isolated two-client Metronome test from committed sources."""
import hashlib
import importlib.util
import json
from pathlib import Path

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


if __name__ == '__main__':
    fixture.build_fixture(output, test_args, inject)
    print('SHA256', hashlib.sha256(output.read_bytes()).hexdigest())
