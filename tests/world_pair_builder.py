"""Verify pair membership gates, role settings and all-or-nothing local packaging."""

import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_world_pair as builder


def expect_error(callback, message):
    try:
        callback()
    except ValueError as error:
        assert message in str(error), error
    else:
        raise AssertionError(f"Expected rejection: {message}")


with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    membership = root / "verification.json"
    hall, child = builder.HALL_ID, 90000000000001
    valid = {"universeId": builder.UNIVERSE_ID, "rootPlaceId": hall, "placeIds": [hall, child]}
    for record, message in (
        ({**valid, "universeId": 1}, "approved private universe"),
        ({**valid, "rootPlaceId": child}, "Hall root place"),
        ({**valid, "placeIds": [hall]}, "both places"),
        ({**valid, "placeIds": [hall, str(child)]}, "both places"),
    ):
        membership.write_text(json.dumps(record))
        expect_error(lambda: builder.build_pair(root / "invalid", child, membership), message)
    membership.write_text(json.dumps(valid))
    expect_error(lambda: builder.build_pair(root / "invalid", child), "saved universe verification")
    for place_id in (0, hall, 2**53, *builder.ARCHIVED_PLACE_IDS):
        expect_error(lambda: builder.build_pair(root / "invalid", place_id, membership), "distinct child")
    assert not (root / "invalid").exists(), "Rejected builds left artifacts"
    assert builder.confirmed_overworld(child, membership) == child

    for role, source, destination in (("Hall", hall, child), ("Overworld", child, hall)):
        work = root / role
        shutil.copytree(ROOT / "src", work / "src")
        project = builder.prepare_world(work, role, builder.UNIVERSE_ID, source, destination, hall=role == "Hall")
        server = work / "src/ServerScriptService"
        client = work / "src/StarterPlayer/StarterPlayerScripts"
        prefix = ('if game:GetService("RunService"):IsStudio()~=false\n'
                  f' or game.GameId~={builder.UNIVERSE_ID} or game.PlaceId~={source} then return end\n')
        bootstrap = (server / "Bootstrap.server.luau").read_text()
        assert bootstrap.startswith(prefix)
        assert (client / "Client.client.luau").read_text().startswith(prefix)
        assert f"source={source},destination={destination}" in (server / "TravelSettings.luau").read_text()
        assert "rehearsal=false" in (server / "TravelSettings.luau").read_text()
        assert "persistent=true" in (server / "TravelSettings.luau").read_text()
        assert "LocalSustainedPrototype" not in project["tree"]["Workspace"].get("$attributes", {})
        assert project["tree"]["VoiceChatService"]["$properties"] == {"UseAudioApi": "Enabled", "EnableDefaultVoice": True}
        for module in ("Profiles.luau", "Commerce.luau"):
            assert (server / module).read_bytes() == (ROOT / "src/ServerScriptService" / module).read_bytes()
        if role == "Hall":
            for asset in ("CivicTrees.rbxm", "CivicShrubs.rbxm", "CivicPlanting.luau"):
                assert not (server / asset).exists(), f"Overworld planting leaked into the PvP place: {asset}"
            config = (work / "src/ReplicatedStorage/Shared/Config.luau").read_text()
            assert "Config.ProfileQuestCatalog=Config.Quests\nConfig.Quests={}" in config
            assert "Config.ResonanceLayout.IsSafeApron(p)" in config
            assert "BeachVolley.Start(workspace.ScreamSimulatorWorld)" not in bootstrap
        else:
            staged_layout = (work / "src/ReplicatedStorage/Shared/CompactLayout.luau").read_text()
            original_layout = (ROOT / "src/ReplicatedStorage/Shared/CompactLayout.luau").read_text()
            sea = ('{id="Sea",', '{id="SeaHorizon')
            original_tiles = [line for line in original_layout.splitlines() if line.startswith(sea)]
            staged_tiles = [line for line in staged_layout.splitlines() if line.startswith(sea)]
            assert len(staged_tiles) == 9 and all("color=Color3.fromRGB(100,148,171)" in tile for tile in staged_tiles)
            assert staged_tiles == [line.replace("Color3.fromRGB(39,162,181)", "Color3.fromRGB(100,148,171)")
                                    for line in original_tiles], "Only the far-water color should change"
            for asset in ("CivicTrees.rbxm", "CivicShrubs.rbxm", "CivicPlanting.luau"):
                assert (server / asset).read_bytes() == (builder.STAGE / asset).read_bytes(), asset
            assert "require(script.Parent.CityPortal)" in bootstrap and "MasterOverworld" in bootstrap
            assert "local coins" not in bootstrap

    def mock_tool(command, **options):
        if command[0] == "rojo":
            artifact = Path(command[-1])
            source = Path(command[2]).parent / "src/ServerScriptService"
            settings = (source / "TravelSettings.luau").read_text()
            assert "rehearsal=true,universe=0,source=0,destination=0" in settings and "persistent=false" in settings
            assert json.loads(Path(command[2]).read_text())["tree"]["Workspace"]["$attributes"]["LocalSustainedPrototype"]
            artifact.write_text("staged bytes")
            if fail and artifact.name.startswith("MasterOverworld"):
                raise subprocess.CalledProcessError(1, command)

    fail = True
    output = root / "output"
    with patch.object(builder.subprocess, "run", side_effect=mock_tool):
        try:
            builder.build_pair(output)
        except subprocess.CalledProcessError:
            assert not list(output.iterdir()), "A failed Overworld build exposed half of the pair"
        else:
            raise AssertionError("Expected a failed second artifact")
        fail = False
        built = builder.build_pair(output)
        assert built == builder.build_pair(output)
        manifest = json.loads((built / "pair.json").read_text())
        assert manifest["universeId"] == 0 and manifest["persistentProfiles"] is False
        assert [value["role"] for value in manifest["places"]] == ["Hall", "Overworld"]
        for value in manifest["places"]:
            assert builder.file_digest(built / value["file"]) == value["sha256"]

        manifest_path = built / "pair.json"
        for key, wrong in (("mode", "private-release"), ("universeId", 123),
                           ("rootPlaceId", False), ("persistentProfiles", 0),
                           ("persistentProfiles", True)):
            modified = {**manifest, key: wrong}
            manifest_path.write_text(json.dumps(modified))
            expect_error(lambda: builder.build_pair(output), "pair metadata differs")
            assert json.loads(manifest_path.read_text()) == modified, "Rejected manifest was overwritten"
        del modified["persistentProfiles"]
        manifest_path.write_text(json.dumps(modified))
        expect_error(lambda: builder.build_pair(output), "pair metadata differs")
        bad_places = [{**manifest["places"][0], "placeId": False}, manifest["places"][1]]
        manifest_path.write_text(json.dumps({**manifest, "places": bad_places}))
        expect_error(lambda: builder.build_pair(output), "pair evidence differs")
        manifest_path.write_text(json.dumps(manifest))
        assert builder.build_pair(output) == built

print("PASS verified universe guards, reciprocal release settings and atomic local pair packaging")
