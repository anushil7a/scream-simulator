# Restore the game on another PC

These zero-ID files are for local Studio Play. For the launch checklist, the separate offline package and required live tests, read [Public launch](../docs/PUBLIC_LAUNCH.md). The dashboard name is **Scream Evolution**. The experience is still private.

For local build `371adfcd4556`, use the two files in this folder, the [map review and playtest guide](../docs/MAP_UPDATE.md) and [earlier interface notes](../docs/UI_UPDATE.md). The two original music tracks stream from Roblox. Check the downloaded files against [pair.json](pair.json). The [portable development guide](../docs/GAME_DEVELOPMENT_TOOLS.md) covers source builds and optional tools.

**HUD review** · Toggle the health card with **H**. Under **Settings → Access**, try High Contrast and switch panel opacity between Auto, Soft and Solid. The Overworld boost timer appears only with an active timed boost. It stays hidden in menus and Resonance Hall. The synthetic boost timers used for the Studio check are absent from these files.

**Records and Arcade** · Start outside PvP with Test Tools off. Press **B** and choose **Arcade**. Try Precision, repeat a Chain pattern, then time a Tempo tap on the gold line. Use 1–4, the D-pad or the four pads. Select **Play again** or **Change mode**. Go back to **Records** to compare your visit and career. In local copies both reset when you stop. Enter a test session and verify that practice leaves your records unchanged. Try both worlds separately.

**Lighting and effects** · Use [the current test checklist](../docs/ROADMAP.md) for this pair. Start a normal local visit for earned level effects. The test-pass switch and level commands deliberately suppress those celebrations. Check trainer strikes and wall contact in Hold. Compare the island lighting with reduced effects enabled, then open Hall separately for the blue-hour PvP floor.

**Animation rehearsal** · Test the same cast on an animated and a static head. Try strafing while casting, hold a strafe while facing forward and check that dodge follows the avatar, then compare a regular and an extra jump. In the Overworld with Test Passes enabled, press 1 to mount the Echo Board and jump out of a turn. Keep riding through landing, then dismount with G. Repeat a Rookie fight in Test Passes and verify that the trainer responds without granting rewards. Compare a boss windup with reduced effects on and off. Studio previews cannot establish multiplayer timing or device performance.

[Voice Mastery](../docs/MONETIZATION.md) unlocks at level 50 or with the permanent pass. In the local copies open Test Tools, go to Arena and wait for protection to expire. At level 1, turn Test Passes on to try full-power Hold. Switch them off and add 10 levels five times to try the free version. In Settings → Input choose Hold, then hold E, RB/R1 or the touch fire button. Release to stop. Try both worlds separately. No purchase is needed.

Tap your health panel or press **H** to condense health and objectives. **Menu → Settings → HUD** contains the same option. Try **Input** for Hold or Mic, and **Access** for text and contrast. Each visit begins with the full panel.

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
