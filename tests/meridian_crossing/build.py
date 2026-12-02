"""Build a zero-ID Studio fixture from committed production and staging sources."""

# From the repo root: python tests/meridian_crossing/build.py
# Open build/MeridianDiagonalReentryQA.rbxl as a local Studio file, then run:
# game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "MeridianDiagonalReentryQA")
# The return value is JSON. Use ok/error, samples, and clients for the result.
# Both clients are automated. Keep Studio menus closed and never publish this place.

import json
from pathlib import Path
import shutil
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
        raise RuntimeError(f"Multiplayer fixture hook changed: {anchor}")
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


def build_fixture(output, test_args, inject_sources):
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    output.parent.mkdir(parents=True, exist_ok=True)
    # Rojo on Windows may reject long asset paths inside a nested worktree.
    with tempfile.TemporaryDirectory(prefix="beam-qa-") as folder:
        work = Path(folder)
        archive = work / "source.tar"
        subprocess.run(
            ["git", "archive", f"--output={archive}", commit, "src", "assets", "staging/master-overworld", "default.project.json"],
            cwd=ROOT, check=True,
        )
        snapshot = work / "snapshot"
        with tarfile.open(archive) as bundle:
            bundle.extractall(snapshot, filter="data")
        inject_sources(snapshot, commit)
        subprocess.run([sys.executable, "staging/master-overworld/build.py"], cwd=snapshot, check=True)
        with tempfile.TemporaryDirectory(dir=output.parent) as delivery:
            candidate = Path(delivery) / output.name
            shutil.copyfile(snapshot / "build" / "MasterOverworld-Studio.rbxl", candidate)
            candidate.replace(output)
    print(f"{output} ({commit})")
    print(f'game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "{test_args}")')


if __name__ == "__main__":
    build_fixture(OUTPUT, TEST_ARGS, inject)
