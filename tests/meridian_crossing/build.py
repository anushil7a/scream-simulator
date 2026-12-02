"""Build a zero-ID Studio fixture from committed production and staging sources."""

# From the repo root: python tests/meridian_crossing/build.py
# Open build/MeridianDiagonalReentryQA.rbxl as a local Studio file, then run:
# game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "MeridianDiagonalReentryQA")
# The return value is JSON. Use ok/error, samples, and clients for the result.
# Both clients are automated. Keep Studio menus closed and never publish this place.

import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUTPUT = ROOT / "build" / "MeridianDiagonalReentryQA.rbxl"
TEST_ARGS = "MeridianDiagonalReentryQA"


def replace_once(source, anchor, replacement):
    if source.count(anchor) != 1:
        raise RuntimeError(f"Meridian fixture hook changed: {anchor}")
    return source.replace(anchor, replacement)


def inject(snapshot, commit):
    bootstrap = snapshot / "src/ServerScriptService/Bootstrap.server.luau"
    client = snapshot / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau"
    server_script = bootstrap.read_text(encoding="utf-8")
    server_script = """
if not game:GetService("RunService"):IsStudio() or game.GameId~=0 or game.PlaceId~=0 then return end
local meridianTest=game:GetService("StudioTestService")
if meridianTest:GetTestArgs()~=%s then return end
local meridianCommit=%s
local meridianObservation,meridianDone
task.delay(50,function()
 if not meridianDone then
  meridianDone=true
  meridianTest:EndTest(game:GetService("HttpService"):JSONEncode({ok=false,base=meridianCommit,error="bootstrap watchdog"}))
 end
end)
""" % (json.dumps(TEST_ARGS), json.dumps(commit)) + server_script
    commerce = "local ShopCatalog=require(ReplicatedStorage.Shared.ShopCatalog)"
    server_script = replace_once(server_script, commerce, commerce + """
assert(Config.MovementPassId==0)
for _,offer in ipairs(ShopCatalog.Items) do assert(offer.id==0) end""")
    server_script = replace_once(server_script, '\nend\nlocal function cast(p,request)', """
 if meridianObservation and beam and not ended then
  meridianObservation(p,beam,contactPosition,now,s.sustained.protocol.active.started)
 end
end
local function cast(p,request)""")
    bootstrap.write_text(server_script + "\n" + (HERE / "Crossing.server.luau").read_text(encoding="utf-8"), encoding="utf-8")
    client.write_text(client.read_text(encoding="utf-8") + "\n" + (HERE / "Crossing.client.luau").read_text(encoding="utf-8"), encoding="utf-8")


def main():
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    OUTPUT.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="meridian-qa-", dir=OUTPUT.parent) as folder:
        work = Path(folder)
        archive = work / "source.tar"
        subprocess.run(
            ["git", "archive", f"--output={archive}", commit, "src", "assets", "staging/master-overworld", "default.project.json"],
            cwd=ROOT, check=True,
        )
        snapshot = work / "snapshot"
        with tarfile.open(archive) as bundle:
            bundle.extractall(snapshot, filter="data")
        inject(snapshot, commit)
        subprocess.run([sys.executable, "staging/master-overworld/build.py"], cwd=snapshot, check=True)
        (snapshot / "build" / "MasterOverworld-Studio.rbxl").replace(OUTPUT)
    print(f"{OUTPUT} ({commit})")
    print(f'game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "{TEST_ARGS}")')


if __name__ == "__main__":
    main()
