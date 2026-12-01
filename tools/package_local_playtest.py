"""Package the three local Studio builds from a source-matched verification report."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tests"))
from local_run_report import PLAYTEST_FILES, playtest_hashes, snapshot

GUIDE = """# Scream Simulator local Studio playtest

1. Open **AutomaticVoiceCandidate.rbxl** in Studio and press Play. Follow the Rookie guide to spar, then earn the Academy Megaphone. Progress is temporary.
2. Open **CityPlayableTravelRehearsal.rbxl** separately. From Academy Plaza, use Menu → Map → PvP Arena Portal → Guide. Hold the prompt at the cyan Resonance Hall gateway.
3. Open **HallPlayableTravelRehearsal.rbxl** separately. PvP starts past the blue apron line. Follow the cyan route to the Training City portal. Both portals give local feedback and keep you in the same place.
4. In the Studio Controller Emulator, the left stick moves the player and the camera follows, the right stick aims, and RB/R1 toggles Beams.

Keep these files local. Linked travel needs an approved isolated Roblox experience with two place IDs. Real microphone input, physical devices, purchases, multiplayer performance and durable saves need separate evidence.
"""


def package(root, report, head):
    commands = report.get("commands")
    if (report.get("status") != "PASSED" or report.get("inputsUnchanged") is not True
            or report.get("suiteCounts", {}).get("buildsRequested") is not True
            or not commands or any(command.get("exitCode") != 0 for command in commands)):
        raise ValueError("A completed passing verification report with builds is required")
    inputs = report.get("inputsAfter")
    if report.get("inputsBefore") != inputs or inputs != snapshot(root):
        raise ValueError("Verification inputs differ from the current checkout")
    build = root / "build"
    files = {name: (build / name).read_bytes() for name in PLAYTEST_FILES}
    hashes = playtest_hashes(files)
    if hashes != report.get("playtestArtifacts"):
        raise ValueError("The playtest files differ from the verified build outputs")
    manifest = {
        "sourceCommit": head,
        "scope": "Unpublished local Studio playtest",
        "checksPassed": len(commands),
        "artifacts": {name: digest for name, digest in hashes.items() if name.endswith(".rbxl")},
    }
    files["START-HERE.md"] = (GUIDE + f"Source commit: {head}. Verified local commands: {len(commands)}.\n").encode("utf-8")
    files["MANIFEST.json"] = (json.dumps(manifest, indent=2) + "\n").encode("utf-8")
    archive = build / "ScreamSimulator-LocalPlaytest-Latest.zip"
    with tempfile.TemporaryDirectory(dir=build) as directory:
        staged = Path(directory) / archive.name
        with zipfile.ZipFile(staged, "w", zipfile.ZIP_DEFLATED) as output:
            for name, data in files.items():
                info = zipfile.ZipInfo(name)
                output.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(staged) as check:
            if any(check.read(name) != data for name, data in files.items()):
                raise ValueError("Staged playtest archive failed byte verification")
        if inputs != snapshot(root):
            raise ValueError("Verification inputs changed during packaging")
        staged.replace(archive)
    return archive


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path, help="Completed local verification report with the --build option")
    args = parser.parse_args()
    try:
        if subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT):
            raise ValueError("Commit the verified changes before packaging")
        head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
        report = json.loads(args.report.read_text(encoding="utf-8"))
        print(package(ROOT, report, head))
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(2, f"Cannot package local playtest: {error}\n")


if __name__ == "__main__":
    main()
