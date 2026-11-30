"""Build disposable native Studio review places using normal ModuleScript loading.

This only assembles/compiles artifacts. It does not run Studio or verify audio.
Outputs are guarded to their configured test runtime and place.
"""
import argparse
import copy
import json
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile

from build_candidate import audit_voice_configuration
from build_world_travel import validate_test_ids

ROOT = Path(__file__).resolve().parents[1]

def absolute_paths(node):
    files = set()
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "$path":
                path = ROOT / value
                node[key] = str(path)
                if path.is_file():
                    files.add(path)
            else:
                files.update(absolute_paths(value))
    elif isinstance(node, list):
        for value in node:
            files.update(absolute_paths(value))
    return files


def main(output_dir=None):
    parser = argparse.ArgumentParser()
    parser.add_argument('--transport-mutation', choices=('drop-stop', 'corrupt-replay'),
                        help='Build only an intentionally broken, guarded transport negative control')
    parser.add_argument('--test-tools-local', action='store_true',
                        help='Build one guarded Test Tools place, using procedural fallback for two incompatible VFX binaries')
    parser.add_argument("--boss-arena-local-qa", action="store_true",
                        help="Build the single-player, unpublished boss diagnostic place only")
    parser.add_argument("--combat-readouts-local-qa", action="store_true",
                        help="Build the unpublished combat readout diagnostic place only")
    parser.add_argument("--central-pvp-local-qa", action="store_true",
                        help="Build the unpublished two-client middle-green PvP diagnostic place")
    parser.add_argument("--test-beam-damage-local-qa", action="store_true",
                        help="Build the unpublished manual two-player Test Beam damage review")
    parser.add_argument("--resonance-local-qa", action="store_true",
                        help="Build the unpublished Resonance Hall combat playtest")
    parser.add_argument("--travel-local-qa", action="store_true",
                        help="Build the disposable playable City and Hall portal rehearsal pair")
    parser.add_argument("--travel-studio-ids", nargs=3, type=int, metavar=("UNIVERSE", "CITY", "HALL"),
                        help="Build a playable Studio transfer pair for an approved isolated experience")
    parser.add_argument("--travel-client-ids", nargs=3, type=int, metavar=("UNIVERSE", "CITY", "HALL"),
                        help="Build a Roblox client test pair for an approved separate experience")
    args = parser.parse_args()
    travel_ids = args.travel_studio_ids or args.travel_client_ids
    client_travel = args.travel_client_ids is not None
    travel_pair = args.travel_local_qa or travel_ids is not None
    if travel_pair and sum(bool(value) for value in vars(args).values()) != 1:
        parser.error("The playable travel pair is a separate fixture")
    universe, city, hall = travel_ids or (0, 0, 0)
    if travel_ids:
        validate_test_ids(parser, travel_ids)
    if args.resonance_local_qa and any((args.test_beam_damage_local_qa, args.central_pvp_local_qa,
                                      args.combat_readouts_local_qa, args.boss_arena_local_qa,
                                      args.transport_mutation, args.test_tools_local)):
        parser.error("Resonance Hall combat playtest is a separate fixture")
    if args.test_beam_damage_local_qa and (args.central_pvp_local_qa or args.combat_readouts_local_qa or args.boss_arena_local_qa or args.transport_mutation or args.test_tools_local):
        parser.error("Test Beam damage review is a separate local-only fixture")
    if args.central_pvp_local_qa and (args.combat_readouts_local_qa or args.boss_arena_local_qa or args.transport_mutation or args.test_tools_local):
        parser.error("Central PvP diagnostic is a separate local-only fixture")
    if args.combat_readouts_local_qa and (args.boss_arena_local_qa or args.transport_mutation or args.test_tools_local):
        parser.error("Combat readouts diagnostic is a separate local-only fixture")
    if args.boss_arena_local_qa and (args.test_tools_local or args.transport_mutation):
        parser.error("Boss arena diagnostic is a separate local-only fixture")
    if args.test_tools_local and args.transport_mutation:
        parser.error('--test-tools-local and --transport-mutation are separate fixtures')
    rojo = shutil.which("rojo") or "/opt/homebrew/bin/rojo"
    compiler = shutil.which("luau-compile") or "/opt/homebrew/bin/luau-compile"
    project = json.loads((ROOT / "default.project.json").read_text())
    if args.test_tools_local:
        # Rojo in the review environment cannot decode two legacy .rbxm
        # templates. The production project and both asset files are untouched.
        templates = project["tree"]["ReplicatedStorage"]["VfxTemplates"]
        del templates["FireBeam"], templates["StarterBeam"]
    referenced_files = absolute_paths(project)
    source = ROOT / "src/ServerScriptService"
    server = project["tree"]["ServerScriptService"]
    del server["$path"]
    for path in source.iterdir():
        if path.is_file() and path.suffix == ".luau":
            name = path.name.removesuffix(".server.luau").removesuffix(".luau")
            server[name] = {"$path": str(path)}
        else:
            raise RuntimeError(f"Explicitly map new server content before building: {path}")
    guard = '''-- DISPOSABLE LOCAL REVIEW ONLY: NEVER PUBLISH THIS BUILD.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0 and game.GameId == 0,
 "Open this disposable review as a local file in Studio; never publish it")
workspace:SetAttribute("LocalSustainedPrototype", true)
'''
    bootstrap = (source / "Bootstrap.server.luau").read_text()
    fixture = "\n".join((ROOT / "tests" / name).read_text() for name in
                         ["StudioSustainedDamage.server.luau", "StudioSustainedDestruction.server.luau", "StudioSustainedPvp.server.luau", "StudioProgression.server.luau", "StudioFirstBeam.server.luau"])
    performance = "local summarizeHeartbeat=(function()\n" + (ROOT / "tests/support/HeartbeatSummary.luau").read_text() + "\nend)()\n" + (ROOT / "tests/StudioPerformance.server.luau").read_text()
    fingerprint_paths = sorted(set((ROOT / "src").rglob("*.luau")) | {
        ROOT / "default.project.json", Path(__file__).resolve(),
        *(ROOT / "tests" / name for name in ["StudioSustainedDamage.server.luau",
          "StudioSustainedDestruction.server.luau", "StudioSustainedPvp.server.luau", "StudioProgression.server.luau", "StudioFirstBeam.server.luau",
          "StudioTrainingRoam.server.luau", "StudioPerformance.server.luau", "StudioVoiceTransport.server.luau", "StudioVoiceTransport.client.luau", "support/HeartbeatSummary.luau"]),
    })
    fingerprint_paths = sorted(set(fingerprint_paths) | referenced_files)
    if args.test_beam_damage_local_qa:
        fingerprint_paths = sorted(set(fingerprint_paths) | {ROOT / "tests/StudioTestBeamDamageReview.server.luau"})
    if args.central_pvp_local_qa:
        fingerprint_paths = sorted(set(fingerprint_paths) | {
            ROOT / "tests/StudioCentralPvpReview.server.luau",
            ROOT / "tests/StudioCombatReadoutsReview.server.luau",
        })
    if args.combat_readouts_local_qa:
        fingerprint_paths = sorted(set(fingerprint_paths) | {ROOT / "tests/StudioCombatReadoutsReview.server.luau"})
    if args.boss_arena_local_qa:
        fingerprint_paths = sorted(set(fingerprint_paths) | {ROOT / "tests/StudioBossArenaReview.server.luau"})
    if args.resonance_local_qa or travel_pair:
        arena = ROOT / "prototypes/resonance-arena"
        arena_cases = ROOT / "tests/StudioResonanceCombat.server.luau"
        fingerprint_paths = sorted(set(fingerprint_paths) | set(arena.glob("*.luau")) | {arena_cases})
        if travel_pair:
            fingerprint_paths = sorted(set(fingerprint_paths) | set((arena / "travel").glob("*.luau")))
        # Use the real combat code with only this generated place's city setup replaced.
        assert bootstrap.count("BeachVolley.Start(workspace.ScreamSimulatorWorld)") == 1
        hall_bootstrap = bootstrap.replace("BeachVolley.Start(workspace.ScreamSimulatorWorld)",
            'assert(Config.MovementPassId == 0, "Local arena has no movement pass")\n'
            'for _, item in ipairs(ShopCatalog.Items) do assert(item.id == 0, "Local arena has no paid products") end')
    def source_fingerprint():
        digest = hashlib.sha256()
        digest.update(("travel-local-qa" if args.travel_local_qa else "resonance-local-qa" if args.resonance_local_qa else "test-beam-damage-local-qa" if args.test_beam_damage_local_qa else "central-pvp-local-qa" if args.central_pvp_local_qa else "combat-readouts-local-qa" if args.combat_readouts_local_qa else "boss-arena-local-qa" if args.boss_arena_local_qa else "test-tools-local" if args.test_tools_local else args.transport_mutation or "none").encode() + b"\0")
        if travel_ids:
            runtime = "client" if client_travel else "studio"
            digest.update(f"{runtime}-travel:{universe}:{city}:{hall}\0".encode())
        for path in fingerprint_paths:
            digest.update(path.relative_to(ROOT).as_posix().encode() + b"\0")
            digest.update(path.read_bytes() + b"\0")
        return digest.hexdigest()
    source_hash = source_fingerprint()
    output = output_dir or ROOT / "build"
    output.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="scream-review-", dir=output if travel_pair else None) as temp:
        temp = Path(temp)
        artifacts_dir = temp if travel_pair else output
        transport_fixture = (ROOT / "tests/StudioVoiceTransport.server.luau").read_text()
        portal_prep = '''
require(script.Parent.PortalTravel).SetPreparation(function(p, character)
 local s=sessions[p]
 if closing or not s or s.character~=character or s.flight then return false end
 local now=os.clock()
 cancelSustained(p,s,now)
 VoiceCombat.Cancel(s.voice);p:SetAttribute("CaptureStarted",0)
 if testBeamEnd(p,s,now) then task.defer(state,p) end
 return true
end)
'''
        builds = [("SustainedLocalPlay", ""), ("SustainedNativeFixture", fixture), ("PerformanceReview", performance), ("VoiceTransportReview", transport_fixture), ("TrainingRoamReview", (ROOT / "tests/StudioTrainingRoam.server.luau").read_text())]
        if travel_pair:
            suffix = "ClientTest" if client_travel else "StudioTest" if travel_ids else "Rehearsal"
            preparation = portal_prep.replace("script.Parent.PortalTravel", "script.Parent.TravelGate")
            builds = [(role + "PlayableTravel" + suffix, preparation) for role in ("City", "Hall")]
        elif args.resonance_local_qa:
            builds = [("ResonanceCombatLocalReview", portal_prep + arena_cases.read_text())]
        elif args.test_beam_damage_local_qa:
            builds = [("TestBeamDamageLocalReview", (ROOT / "tests/StudioTestBeamDamageReview.server.luau").read_text())]
        elif args.central_pvp_local_qa:
            appendix = "\n".join((ROOT / "tests" / file).read_text() for file in
                                  ("StudioCombatReadoutsReview.server.luau", "StudioCentralPvpReview.server.luau"))
            builds = [("CentralPvpLocalReview", appendix)]
        elif args.combat_readouts_local_qa:
            builds = [("CombatReadoutsLocalReview", (ROOT / "tests/StudioCombatReadoutsReview.server.luau").read_text())]
        elif args.boss_arena_local_qa:
            builds = [("BossArenaLocalReview", (ROOT / "tests/StudioBossArenaReview.server.luau").read_text())]
        elif args.test_tools_local:
            builds = [("TestToolsLocalPlay", "")]
        elif args.transport_mutation:
            builds = [("VoiceTransportDropStop" if args.transport_mutation == "drop-stop" else "VoiceTransportCorruptReplay", transport_fixture)]
        template = copy.deepcopy(project)
        for name, appendix in builds:
            project = copy.deepcopy(template)
            server = project["tree"]["ServerScriptService"]
            script = temp / "Bootstrap.server.luau"
            artifact = artifacts_dir / (name + ".rbxl")
            provenance = artifacts_dir / (name + ".provenance.json")
            provenance.unlink(missing_ok=True)
            stamp = f'workspace:SetAttribute("ReviewBuildName", "{name}")\nworkspace:SetAttribute("ReviewSourceSha256", "{source_hash}")\n'
            hall_mode = args.resonance_local_qa or name.startswith("HallPlayableTravel")
            source_place, destination = (hall, city) if hall_mode else (city, hall)
            role_guard = guard
            if travel_ids:
                studio = str(not client_travel).lower()
                role_guard = (
                    '-- ISOLATED TRANSFER TEST ONLY.\n'
                    f'assert(game:GetService("RunService"):IsStudio() == {studio} and '
                    f'game.GameId == {universe} and game.PlaceId == {source_place}, '
                    '"Open this build in its configured test place and runtime")\n'
                )
            source_code = hall_bootstrap if hall_mode else bootstrap
            if travel_pair:
                travel = arena / "travel"
                settings = temp / "TravelSettings.luau"
                rehearsal = str(travel_ids is None).lower()
                settings.write_text(f"return {{rehearsal={rehearsal},universe={universe},"
                                    f"source={source_place},destination={destination},"
                                    f"clientTest={str(client_travel).lower()},combat=true}}\n")
                server["TravelGate"] = {"$path": str(travel / "TravelGate.luau")}
                server["TravelSettings"] = {"$path": str(settings)}
                # Fail before World or Entitlements can use configured product IDs.
                commerce_guard = (
                    'local shared=game:GetService("ReplicatedStorage").Shared\n'
                    'assert(require(shared.Config).MovementPassId==0, "No movement pass in travel rehearsal")\n'
                    'for _, item in ipairs(require(shared.ShopCatalog).Items) do\n'
                    ' assert(item.id==0, "No paid products in travel rehearsal")\nend\n'
                )
                if not hall_mode:
                    server["CityPortal"] = {"$path": str(travel / "CityPortal.luau")}
                    assert source_code.count("World.Build()") == 1
                    source_code = source_code.replace("World.Build()", 'World.Build()\n'
                        'require(script.Parent.CityPortal)(workspace.ScreamSimulatorWorld,World.SafeSpawn.Position)')
                source_code = "do\n" + commerce_guard + "end\n" + source_code
            script.write_text(role_guard + stamp + source_code + "\n" + appendix)
            subprocess.run([compiler, str(script)], check=True, stdout=subprocess.DEVNULL)
            server["Bootstrap"] = {"$path": str(script)}
            if hall_mode:
                server["Arena"] = {"$path": str(arena / "Arena.server.luau")}
                server["PortalTravel"] = {"$path": str(arena / "PortalTravel.luau")}
                server["World"] = {"$path": str(arena / "CombatWorld.luau")}
            if client_travel:
                commerce = (source / "Commerce.luau").read_text()
                start = commerce.index("local function database()")
                end = commerce.index("local function transact(", start)
                commerce_copy = temp / "Commerce.luau"
                commerce_copy.write_text(commerce[:start] + "local function database() return nil end\n" + commerce[end:])
                assert "DataStoreService" not in commerce_copy.read_text()
                subprocess.run([compiler, str(commerce_copy)], check=True, stdout=subprocess.DEVNULL)
                server["Commerce"] = {"$path": str(commerce_copy)}
            if hall_mode or travel_ids:
                profiles = (source / "Profiles.luau").read_text()
                store_call = (
                    'local DataStoreService = game:GetService("DataStoreService")\n'
                    '    return DataStoreService:GetDataStore(RunService:IsStudio() and '
                    '"ScreamSimulator_Studio_v2" or "ScreamSimulator_v1")'
                )
                assert profiles.count(store_call) == 1
                profile_copy = temp / "Profiles.luau"
                profile_source = profiles.replace(store_call, 'return nil -- No persistence in this review')
                assert 'DataStoreService' not in profile_source
                profile_copy.write_text(profile_source)
                server["Profiles"] = {"$path": str(profile_copy)}
            if hall_mode:
                shared = project["tree"]["ReplicatedStorage"]["Shared"]
                shared_directory = Path(shared.pop("$path"))
                shared["$className"] = "Folder"
                for shared_path in shared_directory.glob("*.luau"):
                    shared[shared_path.stem] = {"$path": str(shared_path)}
                config = (shared_directory / "Config.luau").read_text()
                assert config.count("\nreturn Config") == 1
                config_copy = temp / "Config.luau"
                config_copy.write_text(config.replace("\nreturn Config", '''
Config.CompactCity=false
Config.ResonanceTravel=''' + str(travel_pair).lower() + '''
Config.ResonanceTravelLinked=''' + str(travel_ids is not None).lower() + '''
Config.ResonanceLayout=require(script.Parent:WaitForChild("ResonanceLayout"))
Config.ProfileQuestCatalog=Config.Quests
Config.Quests={}
Config.MapMin=Vector3.new(-88,-20,-76)
Config.MapMax=Vector3.new(88,120,Config.ResonanceTravel and 76 or 272)
local combat=Config.ResonanceLayout.Combat
Config.ZoneMin=Vector3.new(combat.minX,combat.minY,combat.minZ)
Config.ZoneMax=Vector3.new(combat.maxX,combat.maxY,combat.maxZ)
local inHall=Config.InArena
function Config.InArena(p)
 return inHall(p) and not Config.ResonanceLayout.IsSafeApron(p)
end
return Config'''))
                shared["Config"] = {"$path": str(config_copy)}
                shared["ResonanceLayout"] = {"$path": str(arena / "Layout.luau")}
                clients = project["tree"]["StarterPlayer"]["StarterPlayerScripts"]
                client_directory = Path(clients.pop("$path"))
                for path in client_directory.glob("*.luau"):
                    name_in_place = path.name.removesuffix(".client.luau").removesuffix(".luau")
                    clients[name_in_place] = {"$path": str(path)}
                clients["CityMapBase"] = clients["CityMap"]
                clients["CityMap"] = {"$path": str(arena / "Map.luau")}
                for arena_source in (*arena.glob("*.luau"), config_copy, profile_copy):
                    subprocess.run([compiler, str(arena_source)], check=True, stdout=subprocess.DEVNULL)
            if travel_pair:
                clients = project["tree"]["StarterPlayer"]["StarterPlayerScripts"]
                if "$path" in clients:
                    folder = Path(clients.pop("$path"))
                    for path in folder.glob("*.luau"):
                        clients[path.name.removesuffix(".client.luau").removesuffix(".luau")] = {"$path": str(path)}
                client_source = Path(clients["Client"]["$path"]).read_text(encoding="utf-8")
                client_copy = temp / "Client.client.luau"
                client_copy.write_text(role_guard.split("workspace:SetAttribute", 1)[0] + client_source + """
do
 local lastStatusUpdate
 local function travelNotice()
  local update=p:GetAttribute("TravelStatus")
  if update and update==lastStatusUpdate then return end
  lastStatusUpdate=update
  local result=type(update)=="string" and update:gsub("^%d+|","",1)
  local message=result or p:GetAttribute("TravelArrivalStatus")
  if message then
   local key=result and "travel" or "travelArrival"
   notifications:Remove(key=="travel" and "travelArrival" or "travel")
   notify(message,false,key)
  else
   notifications:Remove("travelArrival")
   notifications:Remove("travel")
  end
 end
 connectClient(p:GetAttributeChangedSignal("TravelStatus"),travelNotice)
 connectClient(p:GetAttributeChangedSignal("TravelArrivalStatus"),travelNotice)
 travelNotice()
end
""", encoding="utf-8")
                subprocess.run([compiler, str(client_copy)], check=True, stdout=subprocess.DEVNULL)
                clients["Client"] = {"$path": str(client_copy)}
            if name.startswith("VoiceTransport"):
                clients = project["tree"]["StarterPlayer"]["StarterPlayerScripts"]
                del clients["$path"]
                for client_path in (ROOT / "src/StarterPlayer/StarterPlayerScripts").glob("*.luau"):
                    client_name = client_path.name.removesuffix(".client.luau").removesuffix(".luau")
                    clients[client_name] = {"$path": str(client_path)}
                client_script = temp / "Client.client.luau"
                client_fixture = (ROOT / "tests/StudioVoiceTransport.client.luau").read_text()
                if args.transport_mutation == "drop-stop":
                    needle = "   nativeSend(verb,arg)"
                    assert client_fixture.count(needle) == 1
                    client_fixture = client_fixture.replace(needle,
                        '   if not (verb=="SustainedStop" and arg==5) then nativeSend(verb,arg) end')
                if args.transport_mutation == "corrupt-replay":
                    adapter = (source / "SustainedAttackAdapter.luau").read_text()
                    needle = '  if not sampleIndex(request.sample) or request.sample<=intent.sample then return false,"sample" end'
                    assert adapter.count(needle) == 1
                    adapter = adapter.replace(needle,
                        '  if sampleIndex(request.sample) and request.sample<=intent.sample then active.power=request.power;intent.aim=request.aim;return false,"sample" end\n' + needle)
                    mutant = temp / "SustainedAttackAdapter.luau"
                    mutant.write_text(adapter)
                    subprocess.run([compiler, str(mutant)], check=True, stdout=subprocess.DEVNULL)
                    server["SustainedAttackAdapter"] = {"$path": str(mutant)}
                client_script.write_text('assert(game:GetService("RunService"):IsStudio() and game.PlaceId == 0)\n' +
                    (ROOT / "src/StarterPlayer/StarterPlayerScripts/Client.client.luau").read_text() + "\n" + client_fixture)
                subprocess.run([compiler, str(client_script)], check=True, stdout=subprocess.DEVNULL)
                clients["Client"] = {"$path": str(client_script)}
            if name == "TrainingRoamReview":
                # Server/physics-only test: exclude the live microphone controller,
                # which legitimately clears synthetic readiness during onboarding.
                clients = project["tree"]["StarterPlayer"]["StarterPlayerScripts"]
                clients.pop("$path", None)
                for client_path in (ROOT / "src/StarterPlayer/StarterPlayerScripts").glob("*.luau"):
                    if client_path.name == "Client.client.luau":
                        continue
                    client_name = client_path.name.removesuffix(".client.luau").removesuffix(".luau")
                    clients[client_name] = {"$path": str(client_path)}
                clients.pop("Client", None)
            project["name"] = name + ("_ISOLATED_TEST_ONLY" if client_travel else "_DO_NOT_PUBLISH")
            project_path = temp / "review.project.json"
            project_path.write_text(json.dumps(project, indent=2))
            if travel_pair:
                xml = temp / (name + ".rbxlx")
                subprocess.run([rojo, "build", str(project_path), "-o", str(xml)], check=True)
                audit_voice_configuration(xml.read_text(encoding="utf-8"))
            subprocess.run([rojo, "build", str(project_path), "-o", str(artifact)], check=True)
            if source_fingerprint() != source_hash:
                raise RuntimeError("Review sources changed during build; rebuild before testing")
            provenance.write_text(json.dumps({
                "build": name, "sourceSha256": source_hash, "mutation": args.transport_mutation,
                "artifactSha256": hashlib.sha256(artifact.read_bytes()).hexdigest(),
                "scope": ("Playable isolated transfer test with temporary profiles and commerce disabled. Not executed."
                          if travel_ids else "Compiled disposable local fixture; not executed or published"),
                **({"universeId": universe, "sourcePlaceId": source_place, "destinationPlaceId": destination,
                    "runtime": "RobloxClient" if client_travel else "Studio"}
                   if travel_ids else {}),
                **({"proceduralFallback": ["FireBeam", "StarterBeam"]} if args.test_tools_local else {}),
            }, indent=2) + "\n")
        if travel_pair:
            # Once staging succeeds, publish both artifacts before their sidecars.
            # An interrupted replacement leaves the pair missing verification.
            for name, _ in builds:
                (output / (name + ".provenance.json")).unlink(missing_ok=True)
            for extension in (".rbxl", ".provenance.json"):
                for name, _ in builds:
                    filename = name + extension
                    (temp / filename).replace(output / filename)
    if travel_ids:
        print("Built both playable isolated transfer tests; no Roblox test was run.")
    elif args.travel_local_qa:
        print("Built both unpublished playable travel rehearsals; no Studio test was run.")
    elif args.resonance_local_qa:
        print("Built unpublished Resonance Hall combat review; no Studio test was run.")
    elif args.test_beam_damage_local_qa:
        print("Built unpublished Test Beam damage review; no Studio test was run.")
    elif args.central_pvp_local_qa:
        print("Built unpublished central PvP diagnostic; no Studio test was run.")
    elif args.combat_readouts_local_qa:
        print("Built unpublished combat readouts diagnostic; no Studio test was run.")
    elif args.boss_arena_local_qa:
        print("Built unpublished boss diagnostic; no Studio test was run.")
    elif args.test_tools_local:
        print("Built Test Tools local play with procedural fallback for two legacy VFX assets; not executed in Studio.")
    else:
        print("Built local play, native and transport fixtures, and performance review; none was executed in Studio.")

if __name__ == "__main__":
    main()
