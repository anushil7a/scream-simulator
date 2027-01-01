"""Assemble the local overworld from production sources without altering their checkout."""
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

STAGE = Path(__file__).resolve().parent
ROOT = STAGE.parents[1]
OUTPUT = ROOT / "build" / "MasterOverworld-Studio.rbxl"


def replace_once(path, original, replacement):
    source = path.read_text(encoding="utf-8")
    if source.count(original) != 1:
        raise ValueError(f"Staging hook changed in {path.name}: {original}")
    path.write_text(source.replace(original, replacement), encoding="utf-8")


def prepare_daily(server, *, local_review, hall=False):
    script = server / "Bootstrap.server.luau"
    hook = "local function questProgress(p,event,amount,progressMessage)"
    claim = "nil"
    if local_review:
        shutil.copy2(STAGE / "DailySignalClaim.luau", server)
        claim = "require(script.Parent.DailySignalClaim)(sessions, function() return closing end, state, xp, false)"
    setup = f"local claimDailySignal = {claim}\n"
    if not hall:
        setup += "require(script.Parent.Expedition)(stage, claimDailySignal, function(player, message) state(player, message) end)\n"
    if local_review:
        setup += 'remotes:SetAttribute("DailySignalMode", "local")\n'
    replace_once(script, hook, setup + hook)
    replace_once(script, 'elseif verb=="DevCommand" then dev(p,arg)',
                 'elseif verb=="ClaimDailySignal" and arg==nil and claimDailySignal then\n'
                 '  claimDailySignal(p,math.floor(workspace:GetServerTimeNow()/86400))\n'
                 ' elseif verb=="DevCommand" then dev(p,arg)')


def prepare_overworld(work, *, local_review):
    server = work / "src/ServerScriptService"
    shared = work / "src/ReplicatedStorage/Shared"
    client = work / "src/StarterPlayer/StarterPlayerScripts"
    for name in ("Arena", "Regions", "Nexus", "Market", "Expedition", "Ridgelines",
                 "Districts", "StormbreakCove", "Venues", "CoastalDetail", "Groundworks"):
        shutil.copy2(STAGE / f"{name}.luau", server)
    shutil.copy2(STAGE / "Atmosphere.client.luau", client)
    shutil.copy2(STAGE / "Survey.client.luau", client)
    shutil.copy2(STAGE / "Clockwork.client.luau", client)
    shutil.copy2(STAGE / "VenueResponse.client.luau", client)
    shutil.copy2(STAGE / "Retry.client.luau", client)
    shutil.copy2(STAGE / "WaterHazard.luau", server)
    replace_once(server / "Bootstrap.server.luau", "local sessions={}",
                 'local sessions={}\nrequire(script.Parent.WaterHazard)(sessions)')
    if local_review:
        script = server / "Bootstrap.server.luau"
        replace_once(script, "local TestFlight=", 'if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end\nlocal TestFlight=')
    replace_once(server / "World.luau", 'require(script.Parent.Map10Finish).Build(parent)',
                 'require(script.Parent.Map10Finish).Build(parent,true)')
    replace_once(server / "Bootstrap.server.luau", "World.Build()", """World.Build()
local stage = Instance.new("Folder")
stage.Name = "MasterOverworld"
stage.Parent = workspace.ScreamSimulatorWorld
require(script.Parent.Arena)(stage)
require(script.Parent.Regions)(stage)
require(script.Parent.Districts)(stage)
require(script.Parent.Venues)(stage)
require(script.Parent.CoastalDetail)(stage)
require(script.Parent.Nexus)(stage)
require(script.Parent.Market)(stage)
require(script.Parent.Groundworks)(stage)
require(script.Parent.Map10Finish).PersistSkyline(stage.Parent,stage.Parent.Map10Finishing,stage["Inferno Caldera"]["Caldera summit"])
task.spawn(require(script.Parent.Ridgelines))""")
    prepare_daily(server, local_review=local_review)
    replace_once(shared / "CompactLayout.luau", 'name="1 Academy"', 'name="1 Nexus City"')
    from arena_overlay import apply as apply_arena
    from nexus_overlay import apply as apply_nexus
    from arena_overlay import clear_old_planting_trim
    from arena_overlay import apply_arena_guidance
    from atlas import apply as apply_atlas
    from trails import apply as add_trails
    add_trails(server)
    apply_arena_guidance(server)
    from sightlines import apply as clear_sightlines
    clear_sightlines(shared, server)
    apply_atlas(shared)
    apply_arena(shared, client)
    clear_old_planting_trim(server / "Map10FinishGeometry.luau")
    apply_nexus(server, client)
    # Keep sea haze local to the island. The PvP skyline has its own lighting.
    replace_once(server / "World.luau", "haze.Haze = 0.34",
                 "haze.Density = 0.30; haze.Offset = 0.10; haze.Haze = 1.05")
    from compact_island import apply as compact_island
    compact_island(shared, server)


def build():
    OUTPUT.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUTPUT.parent) as directory:
        work = Path(directory)
        shutil.copytree(ROOT / "src", work / "src")
        prepare_overworld(work, local_review=True)
        project = json.loads((ROOT / "default.project.json").read_text())
        project["name"] = "MasterOverworld_LocalReview"
        project["tree"]["Workspace"]["$attributes"] = {"LocalSustainedPrototype": True}
        def resolve_assets(node):
            if isinstance(node, dict):
                for key, value in node.items():
                    if key == "$path" and value.startswith("assets/"):
                        node[key] = (ROOT / value).as_posix()
                    else:
                        resolve_assets(value)
        resolve_assets(project)
        path = work / "stage.project.json"
        path.write_text(json.dumps(project), encoding="utf-8")
        for source in sorted((work / "src").rglob("*.luau")):
            subprocess.run(["luau-compile", str(source)], check=True, stdout=subprocess.DEVNULL)
        staged = work / OUTPUT.name
        subprocess.run(["rojo", "build", str(path), "-o", str(staged)], check=True)
        staged.replace(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    build()
