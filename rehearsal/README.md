# Restore the game on another PC

For local build `6bfe95429a9a` use the two files in this folder and the [playtest guide](../docs/PLAYABLE_UPDATE.md). A remote download includes this revision only after it has been pushed. Match the source fingerprint in [pair.json](pair.json).

This revision includes the interactive buttons and matching Hall speakers. Tap your health panel or press **H** to condense health and objectives. **Menu → Settings → Compact HUD** changes the same option. Each visit begins with the full panel.

This is a playable, local two-place snapshot. The branch also contains its game source and the [28 original sound files](../assets/audio/sound-bank/README.md). No login credentials, paid tools or local kit paths are needed to open these two files.

1. Download the [current development ZIP](https://github.com/anushil7a/scream-simulator/archive/refs/heads/feature/standout-vertical-slice.zip) for the updated city, [original sound integration](https://github.com/anushil7a/scream-simulator/archive/refs/heads/sbs-audio-20261228.zip) or [earlier checkpoint](https://github.com/anushil7a/scream-simulator/archive/refs/heads/sbs-before-audio-20261228.zip). Extract the ZIP and open the `rehearsal` folder. Alternatively, use one clone command below.
2. With Roblox Studio installed, open a **copy** of [MasterOverworld-LocalRehearsal.rbxl](MasterOverworld-LocalRehearsal.rbxl) and press F5. You should start in Nexus City. Stop with Shift+F5.
3. Open a copy of [ResonanceHall-LocalRehearsal.rbxl](ResonanceHall-LocalRehearsal.rbxl) separately and press F5. Both are intentionally zero-ID, Studio-only worlds. Progress is temporary. Live travel, purchases and saves are disabled. Existing Roblox assets still require network access and appropriate asset permissions.
4. For development use the full checkout. [The manifest](pair.json) lists the paired file hashes and source fingerprint. Verify the binary SHA-256 values before using a copy. Do not publish rehearsal files. Follow the [release handoff](../docs/RELEASE_HANDOFF.md) to prepare a separate release build.

```sh
git clone --branch feature/standout-vertical-slice https://github.com/anushil7a/scream-simulator.git scream-development
git clone --branch sbs-audio-20261228 https://github.com/anushil7a/scream-simulator.git scream-with-audio
git clone --branch sbs-before-audio-20261228 https://github.com/anushil7a/scream-simulator.git scream-before-audio
```

This creates a separate checkout without changing another working directory. Create a branch with `git switch -c continue-from-snapshot` before making edits.
