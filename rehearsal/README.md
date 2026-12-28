# Restore the game on another PC

This is a playable, local two-place snapshot. The branch also contains its game source and the [28 original sound files](../assets/audio/sound-bank/README.md). No login credentials, paid tools or local kit paths are needed to open these two files.

1. Use GitHub’s tag selector to choose **sbs-before-audio-20261228** for the original sound-pass checkpoint, or the later audio checkpoint for the integrated build. Choose **Code → Download ZIP** and extract the entire folder. You can also clone the exact tag with the command below.
2. With Roblox Studio installed, open a **copy** of [MasterOverworld-LocalRehearsal.rbxl](MasterOverworld-LocalRehearsal.rbxl) and press F5. You should start in Nexus City. Stop with Shift+F5.
3. Open a copy of [ResonanceHall-LocalRehearsal.rbxl](ResonanceHall-LocalRehearsal.rbxl) separately and press F5. Both are intentionally zero-ID, Studio-only worlds. Progress is temporary. Live travel, purchases and saves are disabled. Existing Roblox assets still require network access and appropriate asset permissions.
4. For development use the full checkout. [The manifest](pair.json) lists the paired file hashes and source fingerprint. Verify the binary SHA-256 values before using a copy. Do not publish rehearsal files. Follow the [release handoff](../docs/RELEASE_HANDOFF.md) to prepare a separate release build.

```sh
git clone --branch sbs-before-audio-20261228 https://github.com/anushil7a/scream-simulator.git scream-before-audio
```

This creates a separate checkout without changing another working directory. Create a branch with `git switch -c continue-from-snapshot` before making edits.
