"""Optional offline Lune checks. Run from the initialized development shell.

Use only with trusted checkout code. No fixture discovery or forwarded arguments.
--pair verifies a current, generated zero-ID pair before the PvP fixture runs.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PLAY = ROOT.parent / "Play"
LUNE_SHA = "78e4ad166e37f7997954403b0f84e521fa8bc2f20c3823e5f4c2ba67ce942a18"
# Deliberately omit hall_footprint (historical git source) and release_pair_writers
# (private persistent places). New files need review before inclusion.
SUITES = (
    "academy_architecture", "boss_body", "boss_rooms", "button_response", "core_contact",
    "economy_review", "equipment_geometry", "festival_menu", "guide_chevrons", "hall_feedback", "hud_fold", "party_npc_rewards",
    "party_panel", "party_roster", "pass_energy", "player_motion",
    "quest_tracker_routes", "resident_craft", "route_emblems", "soccer_routes",
    "water_contact", "astral_retry", "boss_mastery", "coastal_activities", "coastal_detail", "hall_lanes", "hold_pve",
    "journey", "sound_check", "hall_duels", "interface_access", "route_board", "mastery_adapter",
    "boss_animation", "cast_expression", "lighting", "combat_accents", "movement_accents", "level_accents",
    "sfx_confirmation", "haptic_feedback", "player_records", "records_view",
    "arcade_rules", "arcade_ui", "arcade_service", "arcade_audio", "arcade_controller",
)
PVP = "pvp_pair_balance"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def command(args, timeout=90):
    result = subprocess.run(args, cwd=ROOT, stdin=subprocess.DEVNULL, timeout=timeout,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            encoding="utf-8", errors="replace")
    if result.returncode:
        raise ValueError(f"{Path(args[0]).name} exited {result.returncode}\n{result.stdout[-1800:]}")
    return result.stdout


def checked_pair(path):
    directory = path.resolve(strict=True)
    if not directory.is_relative_to(PLAY.resolve(strict=True)) or not re.fullmatch(
            r"local-rehearsal-[0-9a-f]{12}", directory.name):
        raise ValueError("Expected a local-rehearsal-<digest> directory under Play")
    meta = directory / "pair.json"
    if meta.is_symlink() or meta.stat().st_size > 8192:
        raise ValueError("Invalid local pair metadata")
    manifest = json.loads(meta.read_text(encoding="utf-8"))
    if not isinstance(manifest, dict) or manifest.get("mode") != "local-rehearsal":
        raise ValueError("Private and hosted builds are not allowed")
    places = manifest.get("places")
    if not isinstance(places, list) or len(places) != 2 or manifest.get("persistentProfiles") is not False:
        raise ValueError("Expected two nonpersistent places")
    source = manifest.get("sourceSha256")
    if not isinstance(source, str) or not re.fullmatch("[0-9a-f]{64}", source) or not directory.name.endswith(source[:12]):
        raise ValueError("Incorrect rehearsal source digest")
    ids = [manifest.get("universeId"), manifest.get("rootPlaceId")]
    for (role, name), record in zip((("Hall", "ResonanceHall"), ("Overworld", "MasterOverworld")), places):
        file = name + "-LocalRehearsal.rbxl"
        if not isinstance(record, dict) or record.get("role") != role or record.get("file") != file:
            raise ValueError("Invalid role or filename")
        ids.extend([record.get("placeId"), record.get("destinationPlaceId")])
        artifact = directory / file
        if artifact.is_symlink() or artifact.stat().st_size > 64*1024*1024 or digest(artifact) != record.get("sha256"):
            raise ValueError(f"Invalid {role} file or digest")
    if any(type(value) is not int or value != 0 for value in ids):
        raise ValueError("Every universe, source and destination ID must be zero")
    return directory, manifest


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--dry-run", action="store_true", help="Check paths and metadata only, no child process")
    parser.add_argument("--suite", choices=(*SUITES, PVP), action="append", help="Repeat to select a subset")
    parser.add_argument("--pair", type=Path, help="Current local rehearsal directory under ../Play")
    options = parser.parse_args()
    selected = list(dict.fromkeys(options.suite or SUITES))
    if options.pair and PVP not in selected:
        selected.append(PVP)
    if PVP in selected and not options.pair:
        parser.error("pvp_pair_balance requires --pair")
    try:
        exe = shutil.which("lune.exe")
        if not exe or digest(Path(exe)) != LUNE_SHA:
            raise ValueError("Use the verified Windows Lune 0.11.2 in Tools/Environment.cmd")
        if options.pair:
            directory, manifest = checked_pair(options.pair)
        for name in selected:
            script = ROOT / "tests/lune" / (name + ".luau")
            if not script.is_file() or script.resolve() != script:
                raise ValueError(f"Missing or redirected fixture: {name}")
        if options.dry_run:
            print("PLAN ONLY (no tests or rebuild):", *selected)
            return
        if command([exe, "--version"], 10).strip() != "lune 0.11.2":
            raise ValueError("Unexpected Lune version")
        with tempfile.TemporaryDirectory(dir=PLAY if options.pair else None) as tmp:
            if options.pair:
                # A manifest alone cannot authenticate embedded code. Only
                # execute the fresh checkout build, never the supplied files.
                command([sys.executable, "-B", "tools/build_world_pair.py", "--output", tmp])
                fresh, generated = checked_pair(Path(tmp) / directory.name)
                if generated != manifest:
                    raise ValueError("Rehearsal differs from this checkout")
                print("Matched", generated["sourceSha256"])
            for name in selected:
                print("RUN", name, flush=True)
                args = [exe, "run", f"tests/lune/{name}.luau"]
                if name == PVP or (name == "coastal_activities" and options.pair):
                    args.append(fresh.as_posix())
                output = command(args)
                if not re.search(r"^PASS\b", output, re.MULTILINE):
                    raise ValueError(f"No PASS marker from {name}")
                print(output.rstrip())
        print(f"PASS {len(selected)} offline suites. No native or hosted testing.")
    except (ValueError, OSError, subprocess.TimeoutExpired) as exc:
        parser.exit(1, f"ERROR: {exc}\n")


if __name__ == "__main__":
    main()
