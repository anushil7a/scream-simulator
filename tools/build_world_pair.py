"""Compile rehearsal, private QA or offline release candidates. Never publish."""

import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from developer_access_preflight import release_gate as developer_access_gate


ROOT = Path(__file__).resolve().parents[1]
STAGE = ROOT / "staging/master-overworld"
ARENA = ROOT / "prototypes/resonance-arena"
UNIVERSE_ID = 10776634121
HALL_ID = 129633453937072
ARCHIVED_PLACE_IDS = {90337242377543, 122465114514497}
PROTECTED_IDS = ARCHIVED_PLACE_IDS | {UNIVERSE_ID, HALL_ID, 115277690549844, 10769005350, 10767534975}
QA_STORE = "ScreamSimulator_IsolatedQA_v1"
DEC14_UNIVERSE = 10787608691
DEC14_START = 113152333117169
DEC14_CHILD = 140676738075387
DEC14_OWNER = 218290636
# This replaces the entire private policy in the staged public pair only.
# No owner exceptions, shared test codes or Studio bypasses.
PUBLIC_ACCESS = """local function denied() return false end
return table.freeze({
 IsAuthorized=denied, HasPrompt=denied, Unlock=denied,
 IsCityPreviewTools=denied, IsOnlinePreviewTools=denied,
})
"""


def public_targets(child, verification):
    universe, start = isolated_targets(child, verification)
    record = json.loads(verification.read_text(encoding="utf-8-sig"))
    if ((universe, start, child) != (DEC14_UNIVERSE, DEC14_START, DEC14_CHILD)
            or sorted(record["placeIds"]) != sorted([start, child])
            or type(record.get("creatorTargetId")) is not int
            or record["creatorTargetId"] != DEC14_OWNER or record.get("creatorType") != "User"):
        raise ValueError("Public candidate requires the exact Dec 14 owner, Overworld root and Hall child.")
    return universe, start


def isolated_targets(child, verification):
    record = json.loads(verification.read_text(encoding="utf-8-sig"))
    if not isinstance(record, dict):
        raise ValueError("Expected an isolated universe membership record.")
    universe, start, places = (record.get(key) for key in ("universeId", "rootPlaceId", "placeIds"))
    if not isinstance(places, list) or not all(type(n) is int and 0 < n < 2**53
                                              for n in (universe, start, child, *places)):
        raise ValueError("Isolated targets and all listed places must be positive integer IDs.")
    if PROTECTED_IDS.intersection((universe, start, child, *places)):
        raise ValueError("Isolated verification contains a protected universe or place ID.")
    if start == child or universe in places or not {start, child} <= set(places):
        raise ValueError("Isolated verification must list distinct Hall and Overworld places.")
    if universe == DEC14_UNIVERSE or {start, child, *places} & {DEC14_START, DEC14_CHILD}:
        if (universe, start, child) != (DEC14_UNIVERSE, DEC14_START, DEC14_CHILD):
            raise ValueError("Private Dec 14 requires its verified root and child in that order.")
    return universe, start


def confirmed_overworld(place_id, verification_path):
    if type(place_id) is not int or not 0 < place_id < 2**53 or place_id in ARCHIVED_PLACE_IDS | {HALL_ID, DEC14_START, DEC14_CHILD}:
        raise ValueError("Use the distinct child Overworld place ID in the approved private universe.")
    record = json.loads(verification_path.read_text(encoding="utf-8-sig"))
    if not isinstance(record, dict) or record.get("universeId") != UNIVERSE_ID or record.get("rootPlaceId") != HALL_ID:
        raise ValueError("The saved verification must name the approved private universe and Hall root place.")
    places = record.get("placeIds")
    if not isinstance(places, list) or not {HALL_ID, place_id} <= {value for value in places if type(value) is int}:
        raise ValueError("The saved verification must include both places in the same universe.")
    return place_id


def rewrite(path, base, replacement):
    source = path.read_text(encoding="utf-8")
    if source.count(base) != 1:
        raise ValueError(f"Build hook changed in {path.name}: {base}")
    path.write_text(source.replace(base, replacement), encoding="utf-8")


def prepare_hall(work, release):
    server = work / "src/ServerScriptService"
    shared = work / "src/ReplicatedStorage/Shared"
    client = work / "src/StarterPlayer/StarterPlayerScripts"
    for source, destination in (
        (ARENA / "Arena.server.luau", server / "Arena.server.luau"),
        (ARENA / "CombatWorld.luau", server / "World.luau"),
        (ARENA / "Layout.luau", shared / "ResonanceLayout.luau"),
        (ARENA / "Map.luau", client / "CityMap.luau"),
    ):
        if destination == client / "CityMap.luau":
            destination.rename(client / "CityMapBase.luau")
        shutil.copy2(source, destination)
    rewrite(server / "Bootstrap.server.luau", "BeachVolley.Start(workspace.ScreamSimulatorWorld)\n", "")
    rewrite(shared / "Config.luau", "\nreturn Config", f"""
Config.CompactCity=false
Config.ResonanceTravel=true
Config.ResonanceTravelLinked={str(release).lower()}
Config.ResonanceLayout=require(script.Parent:WaitForChild("ResonanceLayout"))
Config.ProfileQuestCatalog=Config.Quests
Config.Quests={{}}
local hall=Config.ResonanceLayout.Hall
Config.MapMin=Vector3.new(hall.x-hall.width/2,-20,hall.z-hall.depth/2)
Config.MapMax=Vector3.new(hall.x+hall.width/2,120,hall.z+hall.depth/2)
local combat=Config.ResonanceLayout.Combat
Config.ZoneMin=Vector3.new(combat.minX,combat.minY,combat.minZ)
Config.ZoneMax=Vector3.new(combat.maxX,combat.maxY,combat.maxZ)
local inHall=Config.InArena
function Config.InArena(p)
 return inHall(p) and not Config.ResonanceLayout.IsSafeApron(p)
end
return Config""")


def prepare_world(work, name, universe, source, destination, *, hall, isolated=False, public=False):
    if public and (isolated or universe != DEC14_UNIVERSE or
                   (source, destination) != ((DEC14_CHILD, DEC14_START) if hall else (DEC14_START, DEC14_CHILD))):
        raise ValueError("Unexpected public role or scope.")
    release = universe != 0
    server = work / "src/ServerScriptService"
    client = work / "src/StarterPlayer/StarterPlayerScripts"
    spec = importlib.util.spec_from_file_location("master_overworld_stage", STAGE / "build.py")
    stage = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(stage)
    if hall:
        prepare_hall(work, release)
        if not release or isolated or public:
            stage.prepare_daily(server, local_review=not release, hall=True)
    else:
        # Its overlay imports other stage modules by name.
        sys.path.insert(0, str(STAGE))
        try:
            stage.prepare_overworld(work, local_review=not release)
        finally:
            sys.path.pop(0)
        shutil.copy2(ARENA / "travel/CityPortal.luau", server / "CityPortal.luau")
        rewrite(server / "Bootstrap.server.luau", "World.Build()", 'World.Build()\n'
                'require(script.Parent.CityPortal)(workspace.ScreamSimulatorWorld,World.SafeSpawn.Position,'
                '"Nexus City arrival. Find the training courts to the north.")')

    shutil.copy2(ARENA / "travel/TravelGate.luau", server / "TravelGate.luau")
    (server / "TravelSettings.luau").write_text(
        f"return {{rehearsal={str(not release).lower()},universe={universe},source={source},destination={destination},"
        f"clientTest={str(release).lower()},combat=true,persistent={str(release).lower()}}}\n", encoding="utf-8")
    # Run the guard before any required module or profile/commerce service starts.
    guard = (f'if game:GetService("RunService"):IsStudio()~={str(not release).lower()}\n'
             f' or game.GameId~={universe} or game.PlaceId~={source} then return end\n')
    scripts = (server / "Bootstrap.server.luau", client / "Client.client.luau")
    if isolated:
        rewrite(server / "Profiles.luau", 'RunService:IsStudio() and "ScreamSimulator_Studio_v2" or "ScreamSimulator_v1"',
                f'"{QA_STORE}"')
    if public:
        # Keep ordinary pass ownership. Remove only the temporary pass override.
        rewrite(server / "Entitlements.luau", """function Entitlements.CanTestPasses(player)
 if departed[player] or player.Parent~=Players then return false end
 if game:GetService("RunService"):IsStudio() then
  return game.PlaceId==0 and game.GameId==0 and workspace:GetAttribute("LocalSustainedPrototype")==true
 end
 return game.GameId==10787608691 and (game.PlaceId==113152333117169 or game.PlaceId==140676738075387)
  and game.CreatorType==Enum.CreatorType.User and game.CreatorId==218290636 and player.UserId==game.CreatorId
end""", "function Entitlements.CanTestPasses() return false end")
    if isolated or public:
        bootstrap = server / "Bootstrap.server.luau"
        shutil.copy2(STAGE / "DailySignalClaim.luau", server)
        rewrite(bootstrap, "local claimDailySignal = nil", """local claimDailySignal=require(script.Parent.DailySignalClaim)(sessions, function() return closing end, state, xp, true)
remotes:SetAttribute("DailySignalMode", "QA")""")
        if public:
            rewrite(bootstrap, 'remotes:SetAttribute("DailySignalMode", "QA")',
                    'remotes:SetAttribute("DailySignalMode", "Public")')
        if not hall:
            rewrite(bootstrap, "require(script.Parent.Expedition)(stage, claimDailySignal, function(player, message) state(player, message) end)",
                    "require(script.Parent.Expedition)(stage, claimDailySignal, function(player, message) state(player, message) end, true)")
        rewrite(bootstrap, " -- Visibility cache only. Every activation, pulse and tick rechecks the dynamic server guard.",
                """ p:SetAttribute("StagedDailySignalDay",data.dailySignalDay)
 p:SetAttribute("DailySignalStreak",data.dailySignalStreak)
 -- Visibility cache only. Every activation, pulse and tick rechecks the dynamic server guard.""")
        # The same authorization gates ledger access, prompts, and receipt grants.
        rewrite(server / "Commerce.luau", "allowed=function(player) return not shutdownDeadline and canPurchase(player) end",
                "allowed=function() return false end")
        scripts = sorted(path for path in (work / "src").rglob("*.luau")
                         if path.name.endswith((".server.luau", ".client.luau")))
    for script in scripts:
        script.write_text(guard + script.read_text(encoding="utf-8"), encoding="utf-8")
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    project["name"] = name
    workspace = project["tree"]["Workspace"]
    if not release:
        workspace.setdefault("$attributes", {})["LocalSustainedPrototype"] = True
    return project


def copy_assets(project, work):
    for key, value in project.items():
        if isinstance(value, dict):
            copy_assets(value, work)
        elif key == "$path" and value.startswith("assets/"):
            target = work / value
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / value, target)


def source_digest(work):
    digest = hashlib.sha256()
    for path in sorted(p for p in work.rglob("*") if p.is_file()):
        digest.update(path.relative_to(work).as_posix().encode() + b"\0")
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def file_digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def matches_fields(record, expected):
    # JSON true and false compare equal to 1 and 0 in Python.
    return isinstance(record, dict) and all(
        type(record.get(key)) is type(value) and record[key] == value
        for key, value in expected.items()
    )


def build_pair(output, child_id=None, verification=None, *, isolated=False, tester_code_file=None, public=False):
    if (child_id is None) != (verification is None):
        raise ValueError("A release requires the child place ID and saved universe verification.")
    release = child_id is not None
    if public:
        if not release or isolated or tester_code_file is not None:
            raise ValueError("Public candidate requires verified targets and forbids QA and tester codes.")
        universe, start_id = public_targets(child_id, verification)
        mode, suffix = "public-candidate", "PublicCandidate"
    elif isolated:
        if not release:
            raise ValueError("An isolated test requires the child place ID and saved universe verification.")
        universe, start_id = isolated_targets(child_id, verification)
        mode, suffix = "isolated-test", "IsolatedTest"
    else:
        child_id = confirmed_overworld(child_id, verification) if release else 0
        universe, start_id = (UNIVERSE_ID, HALL_ID) if release else (0, 0)
        mode = "private-release" if release else "local-rehearsal"
        suffix = "PrivateRelease" if release else "LocalRehearsal"
    # The platform loads the root place directly. Assign roles before staging
    # so every executable guard and both travel destinations agree at join.
    overworld_first = universe == DEC14_UNIVERSE
    hall_id, overworld_id = (child_id, start_id) if overworld_first else (start_id, child_id)
    code = None
    if tester_code_file is not None:
        if (universe, hall_id, overworld_id) not in (
            (UNIVERSE_ID, HALL_ID, 115277690549844), (10784958849, 115056949592469, 92579552592229)
        ):
            raise ValueError("Test panel requires a reviewed Hall and Overworld pair.")
        code = tester_code_file.read_text(encoding="utf-8-sig").rstrip("\r\n")
        if not (4 <= len(code) <= 64 and code.isascii() and code.isalnum()):
            raise ValueError("Expected 4–64 ASCII letters or digits for the tester code.")
        suffix += "-TesterPanel"
        mode += "-tester-panel"
    roles = (("Hall", "ResonanceHall", hall_id, overworld_id),
             ("Overworld", "MasterOverworld", overworld_id, hall_id))
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="world-pair-source-") as directory:
        snapshot = Path(directory)
        source = snapshot / "src"
        shutil.copytree(ROOT / "src", source)
        places = []
        for role, title, place_id, peer_id in roles:
            work = snapshot / role
            name = f"{title}-{suffix}"
            shutil.copytree(source, work / "src")
            project = prepare_world(work, name, universe, place_id, peer_id, hall=role == "Hall",
                                    isolated=isolated, public=public)
            if code is not None:
                storage = project["tree"].setdefault("ServerStorage", {"$className": "ServerStorage"})
                storage.setdefault("$attributes", {})["EarlyTesterCode"] = code
            copy_assets(project, work)
            (work / "world.project.json").write_text(json.dumps(project), encoding="utf-8")
            if release:
                access = work / "src/ServerScriptService/DeveloperAccess.luau"
                gate = developer_access_gate(access.read_text(encoding="utf-8"))
                if gate["status"] != "PASS_LOCAL_DISABLED_CONFIG_ONLY":
                    raise ValueError(f"{role} DeveloperAccess gate blocked {mode}: {gate['reason']}")
                if public:
                    access.write_text(PUBLIC_ACCESS, encoding="utf-8", newline="\n")
            places.append({"role": role, "file": f"{name}.rbxl", "placeId": place_id, "destinationPlaceId": peer_id})

        sha = source_digest(snapshot)
        destination = output / f"{mode}-{sha[:12]}"
        header = {"mode": mode, "universeId": universe, "rootPlaceId": start_id,
                  "persistentProfiles": release, "sourceSha256": sha}
        if overworld_first:
            header["startRole"] = "Overworld"
        if public:
            header.update(creatorTargetId=DEC14_OWNER, creatorType="User", checkout=False, testTools=False,
                          daily="Public", profileStore="ScreamSimulator_v1")
        if destination.exists():
            manifest = json.loads((destination / "pair.json").read_text(encoding="utf-8"))
            if not matches_fields(manifest, header):
                raise ValueError(f"Existing pair metadata differs from the build inputs: {destination}")
            saved_places = manifest.get("places")
            if not isinstance(saved_places, list) or len(saved_places) != len(places) or any(
                not matches_fields(saved, place) or file_digest(destination / place["file"]) != saved.get("sha256")
                for place, saved in zip(places, saved_places)
            ):
                raise ValueError(f"Existing pair evidence differs from the build inputs: {destination}")
            return destination

        with tempfile.TemporaryDirectory(prefix="world-pair-delivery-", dir=output) as delivery:
            bundle = Path(delivery) / "pair"
            bundle.mkdir()
            for place in places:
                work = snapshot / place["role"]
                for script in sorted((work / "src").rglob("*.luau")):
                    subprocess.run(["luau-compile", str(script)], check=True, stdout=subprocess.DEVNULL)
                artifact = bundle / place["file"]
                subprocess.run(["rojo", "build", str(work / "world.project.json"), "-o", str(artifact)], check=True)
                place["sha256"] = file_digest(artifact)
            manifest = {**header, "places": places}
            (bundle / "pair.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
            bundle.rename(destination)
        return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    target = parser.add_mutually_exclusive_group()
    target.add_argument("--release", type=int, metavar="OVERWORLD_PLACE_ID")
    target.add_argument("--public-candidate", type=int, metavar="HALL_PLACE_ID",
                        help="Offline Dec 14 candidate. No test access, QA progress or in-game checkout.")
    target.add_argument("--isolated-test", type=int, metavar="CHILD_PLACE_ID",
                        help="Verified child place. Private Dec 14 starts in the Overworld and uses the Hall as its child.")
    parser.add_argument("--verified-places", type=Path, help="Saved verified universeId, rootPlaceId and placeIds JSON")
    parser.add_argument("--output", type=Path, default=ROOT / "build/world-pair")
    parser.add_argument("--tester-code-file", type=Path, help="Opt in to tester access with a private code outside Git")
    args = parser.parse_args()
    place_id = next((v for v in (args.release, args.isolated_test, args.public_candidate) if v is not None), None)
    if (place_id is None) != (args.verified_places is None):
        parser.error("Supply --verified-places with exactly one target mode.")
    try:
        print(build_pair(args.output.resolve(), place_id, args.verified_places, isolated=args.isolated_test is not None,
                         tester_code_file=args.tester_code_file, public=args.public_candidate is not None))
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
