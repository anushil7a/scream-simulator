# Scream Simulator — microphone city redesign

**[Restore on another PC](rehearsal/README.md)** · [Original sound bank](assets/audio/sound-bank/README.md) · [Release handoff](docs/RELEASE_HANDOFF.md)

**Compact HUD** · Tap the health card or press **H** to fold health and objectives together. Use the same control to restore the full panels. Controller users can toggle **Compact HUD** in Settings.

Start in the **Nexus Overworld**. The separate **Resonance Hall** file is for PvP. The [festival playtest and launch review](docs/FESTIVAL_REVIEW.md) covers the new presentation, controls and public launch blockers. This matched rehearsal pair is newer than the confirmed Private Dec 14 sound build.


**Combat progression:** health / full-power DPS at levels 1, 25, 50, 75 and 100 are **100/15, 150/23, 225/34, 325/49 and 450/68**, interpolated between levels. Large level gaps intentionally favor the stronger player; equal-level perfect-aim simulations take two attacks. Healing restores 20% after 12 seconds without dealing or taking damage, then every 12 quiet seconds. [Balance evidence](tests/evidence/level-progression-2026-11-09.json).

**Attack audio** follows the equipped beam style. Level 1 has a short attack followed by a pulsing energy tone. Levels 10 through 100 use the ten owner-selected recordings at original pitch, with a locally available sound for each tier if its recording is slow or unavailable. Test Beam auditions the temporary level shown in its panel. The mix supports Normal, Low, Off and local microphone ducking. [Tier sounds and verification](assets/audio/README.md)

**Current direction (November 13):** see [the prioritized roadmap](docs/ROADMAP.md). City Preview version 19 has level cap 100 and still uses hold/release. The next unpublished local candidate defaults to automatic live-mic attacks (4 seconds maximum, 5 seconds cooldown), preserving normal profiles. Beams start OFF. Deliberately turn them ON with E/BEAMS, stay quiet briefly, then aim and speak; normal speech may trigger attacks while ON. There is no calibration requirement or mic-testing panel/area. OFF stops attacks without muting voice chat. Reconnecting a mic or respawning requires explicit resume. Real-voice playtesting remains pending. GitHub development pushes are authorized; Roblox publication requires approval. Continue authorized work until the owner asks to stop or a real blocker needs help.

[GitHub repository](https://github.com/anushil7a/scream-simulator) · [City Preview](https://www.roblox.com/games/90337242377543/Scream-Simulator-City-Preview) · [Separate original experience](https://www.roblox.com/games/122465114514497/Scream-Simulator)

[Draft redesign review and developer handoff](https://github.com/anushil7a/scream-simulator/pull/1) — includes build instructions, scoped test evidence and remaining release gates.

**Active development, not a completed release.** Current work is on `feature/microphone-city-redesign`. The last recorded City Preview release is version 19; subsequent automatic-voice changes are unpublished. Original-experience version numbers are separate. [Historical release notes](docs/RELEASE_32_NOTES.md) describe that older build.

**Voice safety notice:** Settings explains that Roblox records/moderates voice, advises avoiding profanity, and distinguishes the beam volume meter from speech recognition. Stopping attacks does not mute voice; Roblox microphone/report controls remain separate. Current game rating/settings and native notice readability remain unverified. [Policy sources and scope](docs/MICROPHONE_POLICY_REVIEW.md).

**Server voice checks:** beam eligibility is checked independently with bounded automatic recovery and globally paced calls. Account voice access is not authentic microphone-power proof. Movement and ordinary proximity voice remain separate; native API/device validation is still pending. [Current scope and limits](docs/VOICE_ELIGIBILITY_RECOVERY_REVIEW.md).

## Integrated smaller-map candidate

The current unpublished candidate now uses the **720 x 600 compact city**, 75% less footprint than the original. Spawn, training pads, arena boundaries, quest interactions, sports and both map views use matching coordinates. Environment cover is static: object destruction is excluded. The original repository-generated city remains preserved as an exact source archive plus guarded local place files.

Use `python tests/verify_local.py --build` and the guarded `build/SustainedLocalPlay.rbxl` for local review, not the normal-profile candidate. Native geometry/gameplay validation is still pending; do not publish. [Integration evidence and remaining gates](docs/COMPACT_CITY_INTEGRATION_REVIEW.md). The separate `compact-city-draft.project.json` remains a historical geometry-only design preview, not the integrated game.

**Combat tasks:** Team Effort remains menu-accessible. Controlled Beams is retired: its original ID/progress/claims are preserved, incomplete records stay inactive, and previously completed-unclaimed rewards remain claimable without a new objective. The eight earlier quest IDs, saved progress and claims remain; mixed-version rollout/rollback safety is still a release gate. [Quest review](docs/COMBAT_QUESTS_REVIEW.md).

## Build the current source

```sh
git clone --branch feature/microphone-city-redesign https://github.com/anushil7a/scream-simulator.git
cd scream-simulator
mkdir -p build
rojo build default.project.json -o build/MicrophoneCity.rbxl
rojo build default.project.json -o build/MicrophoneCity.rbxlx
```

The normal-profile `build/MicrophoneCity.rbxl` is not a save sandbox. For local Play, use the guarded `build/SustainedLocalPlay.rbxl` described below. The city is generated on startup; an empty Edit viewport is expected. Build from `src/` rather than assuming older root-level place files contain this redesign. Rojo 7.7 was used. Generated `build/` outputs are ignored by Git.

For isolated local gameplay review, run `python3 tests/verify_local.py --build` and open `build/SustainedLocalPlay.rbxl`. It uses temporary profiles and must never be published. `build/SustainedNativeFixture.rbxl` adds synthetic checks; `build/PerformanceReview.rbxl` adds the manual performance collector. The same command builds `build/AutomaticVoiceCandidate.rbxl` with normal profile handling and a provenance sidecar; it is not a disposable save sandbox and is not approved for upload. See the [manual test plan](docs/AUTOMATIC_VOICE_PLAYTEST.md).

Read the [current QA report and release gates](docs/QA_REPORT.md), [development brief](docs/PROFESSIONAL_REDESIGN_PROMPT.md), [implementation evidence and remaining work](docs/IMPLEMENTATION_STATUS.md), [asset inventory](docs/ASSET_INVENTORY.md), and [contributor guide](CONTRIBUTING.md).

The [release handoff](docs/RELEASE_HANDOFF.md) records the latest local build, last verified playable preview, publishing recovery steps and human test requirements.

## Implemented in this branch

- Automatic live-mic attacks: start OFF, deliberately turn ON, allow a brief quiet interval, then aim and speak. No calibration is required; normal speech may trigger attacks while ON. Sustained beams follow aim for up to four seconds, followed by five seconds cooldown from attack end. E/BEAMS turns attacks on/off; real microphone/proximity-voice validation remains outstanding.
- Levels 1–100, bounded power/level scaling, visual style unlocks every ten levels, compact menus, mouse aim and touch controls. City Preview version 19 already has the 100-level cap but retains hold/release combat.
- Central PvP district, safe city surroundings, spawn protection, separate dodge, sprint stamina, level-scaled health and quiet-time healing.
- Compact Barcelona-inspired draft with west courtyard/training, central arena, north market/gardens, east landmark blocks and a south promenade/sports area. It is pedestrian-only with static cover and bounded rescue; art, native route/collision checks and balance remain under review. The larger original city is preserved separately.
- Eleven city residents/quest workers plus three training enemies in the compact layout, retaining grounded navigation, conversations and reactions. Nick retains his multi-stage optional soccer quest in a relocated full-sized court. Three training enemies now stroll within their own pads, pause for telegraphed strikes and resume after recovery; original home-based combat eligibility remains. [Roaming behavior and checks](docs/TRAINING_ROAM_REVIEW.md).
- Selected NPC quest givers, vendor equipment purchases, earnable micro-speaker and universe-scoped premium entitlement checks. No object destruction or repair runs in the compact candidate.
- Versioned profiles, session leases and temporary test progress separated from legitimate saved progress.

These are source/integration milestones, not blanket verification of every device, multiplayer case or saved-data path. The detailed status log distinguishes observed behavior from untested requirements.

## Controls

- Current local candidate: beams start OFF. Deliberately turn ON, then aim and speak after a brief quiet interval. No calibration is required. **Normal speech can trigger attacks while beams are ON.** **E** / **BEAMS ON/OFF** toggles attack activation; it is not required for each beam. **OFF** stops an active attack and lets you talk without attacking, leaving microphone/proximity voice unchanged. After respawn or microphone/focus loss, deliberately turn beams back on; cooldown and fresh-quiet requirements still apply. The choice lasts for this session. City Preview version 19 still uses hold/use mic/release.
- **Q** / **DODGE**: roll with cooldown; dodge cancels the active voice attack.
- Hold **Shift** / tap **SPRINT**: up to ten seconds of sprint, then five seconds of recovery.
- **T** / **TALK**: nearby NPC dialogue. Use world interaction prompts (**F** on keyboard; on-screen prompts on touch).
- **B** / **MENU**: toggle the menu. The first opening shows **GEAR**, where you spend earned coins and adjust beam color. **BEAMS** opens the collection. **M**: map.
- **Camera**: third person only, with a six-stud minimum wheel/pinch zoom. Desktop aims at the mouse; touch aims at the centered reticle. There is no V/view toggle.

A usable microphone and Roblox voice eligibility are required for microphone-driven attacks, not for movement or ordinary menus. There is no blocking microphone setup panel. Actual microphone sensitivity and comfortable-speech behavior remain unverified. Synthetic fixtures in `tests/` can exercise selected mechanics, but are not a substitute for live voice validation and must never be appended to production source.

## City Store (unpublished local candidate)

Open **PASSES** on the HUD or **STORE** in the main menu. The Pass Shop keeps the existing permanent perks together and provides a shortcut from Spectrum to the timed boosts.

Two additional passes are available in the local build. **Harbor Badge** (proposed 49 Robux) shows a private overhead badge in safe areas. **Sprint Ribbon** (proposed 69 Robux) shows a private trail during a normal safe-area sprint. Both apply automatically while owned and leave combat and movement stats alone. The ribbon respects reduced motion.

Eleven permanent pass IDs are configured for the private experience. All eleven were Offsale in Creator Hub on December 1, and both timed product IDs remain unconfigured. See the [pass list, proposed launch prices and setup](docs/SHOP_AND_BEAMS.md). Configured offers display the player's runtime Roblox price.

### Boost delivery

Configured boost purchases activate on confirmed server receipt delivery, extending the current expiry by 30 minutes once per receipt. They stack time at 2x; time continues offline. Old saved boosts remain separately usable. Product IDs are not configured, and real receipt delivery is unverified. See [behavior, simulated evidence and limitations](docs/BOOST_PURCHASE_REVIEW.md).

**Combat objectives:** one repeating challenge for three eligible training KOs/assists. The destruction and overlapping Elite challenges are retired; their partial saved counters are preserved but inactive. Eight existing city quests and previously earned rewards are unchanged. Quest cards show their distinct objectives before discovery, then explain whom to meet; beam-combat tasks appear before optional city activities. See [quest cleanup and pacing impact](docs/QUEST_CLEANUP_REVIEW.md) and [discovery presentation](docs/QUEST_DISCOVERY_REVIEW.md).

## Friend testing and release limits

The unpublished candidate restricts TEST TOOLS to local Studio players or the verified owner in that owner's user-owned experience. Ordinary live players are rejected on the server even if they submit the command directly. This supersedes the candidate's earlier public friend-test flag; the published preview is unchanged. **+10 levels** adds ten test levels up to100, keeps XP below the cap and clears XP at100. It does not equip another style or grant paid entitlements. The first test mutation freezes legitimate progress; test changes use a temporary copy and are not saved. See [test-tool review](docs/DEVELOPER_TOOLS_REVIEW.md). Owner/product configuration is still needed for real pass and badge IDs.

Outstanding release gates include real microphones and eligible accounts, physical device/multiplayer input and performance tests, live save contention/migration checks, completed city art review and a production backup/old-server drain. **Do not publish this branch as a finished release based on compilation or synthetic tests.** See the status log for active test runs and their exact source versions.

### Still unfinished

- The private experience has eleven configured permanent passes, currently Offsale. Live ownership grants, developer products and badge awards still need verification. Cosmetic options, entitlement hooks, Studio movement testing and in-game Nick achievements exist.
- Two-account live voice listening, permission/reconnect behavior and comfortable-volume sensitivity across actual microphones.
- Physical phone/touch and multiplayer combat, roll/attack cancellation, quests and static-cover interactions. Traffic and object destruction/repair are excluded from the compact candidate.
- Live test-universe save/rejoin, migration and concurrent-session verification.
- Final city art/game-feel acceptance and measured desktop/phone performance at the intended player count, including a representative 30-minute multiplayer soak.
- Final production rollout/rollback and old-server drain. City Preview is a test publication; the original experience remains separate.

## Quick source checks

```sh
python3 tests/verify_local.py
# Also generate and compile disposable Studio review fixtures:
python3 tests/verify_local.py --build
```

Requires local `luau` and `luau-compile`, plus `rojo` for `--build`. This runs pure/synthetic and mocked-service suites and compiles production scripts; it does not execute Studio, access real saves, upload, or publish. Follow it with the relevant native Studio regression and [manual microphone/device checks](docs/AUTOMATIC_VOICE_PLAYTEST.md). Document failures and untested cases. [Report an issue](https://github.com/anushil7a/scream-simulator/issues) with reproduction steps, build/commit, device and expected behavior.

### Studio movement-pass testing

In local Studio Play, open **TEST TOOLS**, scroll to **Test movement**, and toggle it on. Movement does not require microphone setup; microphone-driven attacks still require usable voice input and eligibility. This grants a temporary movement entitlement only in Studio; safe-area movement limits and arena cooldowns remain enforced. Toggle again to remove it. The server rejects this command outside Studio, including for the owner. No purchase is prompted, and legitimate save progress is frozen before the test mutation. The eleven configured pass IDs apply only to the owner's matching Roblox universe outside Studio.

### Standalone microphone feasibility lab

Build the five-script isolated place with `rojo build mic-prototype.project.json -o build/MicrophoneFeasibility.rbxl`. It shares the production microphone/rule modules but contains no city, saves, rewards or purchases. See [the lab test procedure](prototypes/microphone/README.md). A privately published, two-account real-mic pass remains required; local compile/build results do not prove voice transport.

Beams/style update: [hue-only controls, preserved saved colors and native/synthetic evidence](docs/BEAMS_STYLE_REVIEW.md).

Regular-player [minimap behavior and validation limits](docs/MINIMAP_REVIEW.md): compact north-up navigation in the upper-right corner; MAP opens the full map. Authorized testers retain their test-tools button.
