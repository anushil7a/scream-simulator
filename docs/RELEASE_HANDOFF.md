# Scream Evolution release handoff

**December 30.** [Public launch checklist and operational holds](PUBLIC_LAUNCH.md). The experience previously named Private Dec 14 is now Scream Evolution and remains private. Confirm universe `10787608691` by ID. Only the isolated branch below is for owner QA. The older `--release` switch targets a different experience.

## Current deployment boundary

The root is Nexus Overworld and the child is Resonance Hall. During setup use no live services. Local rehearsal files have zero IDs and temporary profiles. Never publish them. Keep isolated QA and production-profile candidates separate. The [launch checklist](PUBLIC_LAUNCH.md#which-build-to-use) governs current build selection. Both writer compatibility and coordinated rollback are deferred and still block deployment. Verify live state again before any separately approved action.

## Private Dec 14 · Overworld first

The confirmed private sound release for universe `10787608691` has the Overworld at start place `113152333117169` and Resonance Hall at child `140676738075387`. Recheck both roles and versions before any subsequent deployment. The [festival rehearsal](FESTIVAL_REVIEW.md) is newer. Its private QA configuration is unsuitable for a public release.

Reconfirm the owner's universe membership and preserve both current place versions and settings first. With the kit environment active, build a fresh pair using `python tools/build_world_pair.py --isolated-test 140676738075387 --verified-places build/publish-check/Dec14-places.json --output build/publish-check`. Require `startRole=Overworld`, matching root ID, correct per-role guards, reciprocal destinations, owner-only test commands, isolated profile storage and disabled checkout. Keep the Hall-first file list order independent of the start role. Older files embed the old guards and cannot be reused in reverse.

With separate deployment approval, use a quiet private window with no players in either place. Update the child Hall first and the root Overworld second. Mixed servers can route to another copy of the same world during the transition. Verify both version readbacks before testing a fresh join, both portal directions, saved progress, and a second join. Any server shutdown or rollback needs separate approval. Never apply a single-place rollback across the role change.

## Historical targets and other configurations

Everything below is archival. Do not run older deployment commands or reuse earlier tester codes, destination assignments, stores or approvals.

Updated December 9, 2026. Current playtest branch is `feature/standout-vertical-slice`. Use [ROADMAP.md](ROADMAP.md) for current work and [AUTOMATIC_VOICE_PLAYTEST.md](AUTOMATIC_VOICE_PLAYTEST.md) for device checks.

## Optional early tester panel

For either verified pair, append `--tester-code-file "$env:LOCALAPPDATA/ScreamSimulatorTools/private/tester-panel.txt"` to the existing pair build command. Keep this file outside Git. Use only the matching pair with the `-tester-panel` manifest mode. The source preflight checks the policy, not whether a place contains a code. Treat both RBXL files as private. Standard builds omit the code.

The owner gets Test Tools directly. Others open Menu → Settings → Test Tools and enter the shared code once per visit. Anyone with the code can unlock it. Attempts slow to once a minute after three failures. Unlocking alone preserves normal play. Using a test command freezes progress for the visit. Travel checkpoints the pre-test profile and drops temporary changes on arrival. A read-only profile still requires a rejoin. To end access rebuild **both** places without the option, replace both and retire old servers after deployment approval. To rotate, replace the local code first and rebuild both with the option.

## Archived private test candidate

The December 9 candidate uses game commit [`ea5a39510277`](https://github.com/anushil7a/scream-simulator/commit/ea5a395102778127850b030f6251aaa04cbac9e6). On Sameer-PC the package is `build/release-preflight/ScreamBeamSimulator-PrivateTest-ea5a39510277.zip`. SHA-256 is `03f9dcdf73dd54b55580a8a53f0a3ad365241b2a767e93f5988f8ee458226410`. Read READ-ME-FIRST before any approved deployment. It gives the Overworld-first rollout and the rollback order needed to preserve the route home.

| Place | File in ZIP | SHA-256 |
| --- | --- | --- |
| Start, 129633453937072 | ResonanceHall-PrivateRelease.rbxl | `0112819a61e564b3ceb60ec0b45fac6acb9d81092a3eceeb2f2d3f3371aaba75` |
| Child, 115277690549844 | MasterOverworld-PrivateRelease.rbxl | `bf0edace3368273b60a97af44d7110dd3165e54e6e63c406c0a032b3216ef202` |

The zero-ID files for **Studio Play** are in `build/world-pair/local-rehearsal-5a2a30c1ca38/`. The ZIP contains the private-client files for universe 10776634121 and uses its shared progress store. Use the [separate QA build](#build-for-an-isolated-two-player-test) for hosted save tests.

The beam tiers have distinct firing silhouettes and audio feedback. [Playtest and limitations](PLAYTEST_BACKLOG.md#firing-the-beam-tiers)

The Nexus arrival directory points to training and the PvP arena beside the redesigned fountain. [Studio comparisons and route checks](PLAYTEST_BACKLOG.md#nexus-fountain-court-and-arrival-signs)

Players can configure the HUD in Settings. [Menu controls and interaction audio](PLAYTEST_BACKLOG.md#hud-controls-and-interaction-sounds)

Seven bosses have distinct spatial warnings and impacts. [Audio sources and checks](BOSS_AUDIO_REVIEW.md) The target health card clears the Roblox health bar on landscape phones, and Metronome holds its kick anticipation while waiting for matching recovery data. [Phone comparison](PLAYTEST_BACKLOG.md#keeping-boss-health-clear-of-the-roblox-health-bar) and [Chronos rig check](PLAYTEST_BACKLOG.md#from-boss-windup-to-impact)

The Chronos coastal workshops stand on a stepped limestone terrace above the lower shore. [Studio waterfront comparison](PLAYTEST_BACKLOG.md#the-chronos-workshops-from-the-lower-shore)

A defender can read the direction of an incoming PvP beam beside their health. [Phone playtest](PLAYTEST_BACKLOG.md#locating-an-incoming-beam-on-a-phone)

The two level-60 gold lightning strands have less glare in front of a defender. [Matched Studio comparison](PLAYTEST_BACKLOG.md#seeing-a-defender-through-the-solar-beam)

The east spectator gallery has a folded roof and bronze edge visible from the arena floor. In Studio all 57 gameplay collision and query parts matched the previous Hall. [Gallery comparison](PLAYTEST_BACKLOG.md#the-east-gallery-from-the-fighting-floor)

In the landscape tablet Hall, the top bar has room for the opponent card and damage total. When Studio gives the game a full-height inset, the labels stack above the fight. Short tablet layouts reserve separate space for save warnings and queued notices. [Tablet duel captures](PLAYTEST_BACKLOG.md#reading-damage-in-a-tablet-duel)

Gold lightning bends towards the shaft, with short branches that reconnect and shrink against cover. The 749 × 381 phone emulator kept both ends of the sampled level-60 shot in frame. All 333 local checks and build commands passed. [Studio recording and comparisons](PLAYTEST_BACKLOG.md#lightning-along-the-beam) · [Phone firing view](images/beam-lightning-2026-12-05/phone-firing-view.jpg)

On a narrow portrait phone with Beams off, the button explains voice-chat status and where to resolve microphone issues. The live meter returns when input is ready. [Studio captures and waveform checks](PLAYTEST_BACKLOG.md#the-beams-button-on-a-portrait-phone)

The compact guide now keeps the compass bearing beside its distance. Quests, pass descriptions and voice help use shorter text. [Readability checks and native screenshots](PLAYTEST_BACKLOG.md#reading-quests-settings-and-route-directions)

The Beam Atelier and Color House now have distinct signs, counters and interaction prompts. Both opened their menus in Studio. [Nexus shop playtest](PLAYTEST_BACKLOG.md#finding-the-two-nexus-shops)

The pair also includes quiet HUD clicks, a gold press indicator and a Nexus Radio clue to the Chronos crystal. The private receiver offers directions. The separate QA build can pay once per UTC day on isolated storage. The archived v27 writer drops that date while retaining the wallet balance. Before enabling daily currency in the original experience, verify compatible writers across both places and rollback versions. [Claim checks, Studio screenshots and remaining gates](PLAYTEST_BACKLOG.md#hud-clicks-and-the-nexus-receiver)

The Hall spawn explains the blue PvP boundary and the route back to the Overworld. On the iPhone 7 Studio emulator, the two-line greeting fit and the portal hold action cleared the Beams control. [Hall screenshots and test conditions](PLAYTEST_BACKLOG.md#finding-the-overworld-portal-from-a-fresh-hall-spawn)

The Overworld has six restored palm crowns along the harbor road. Both desktop and landscape phone-emulator views showed the foliage and a clear sightline to the lighthouse. [Coastal palm comparison](PLAYTEST_BACKLOG.md#coastal-palms-on-the-harbor-road)

The marked Garden route to Stormbreak passed 13 no-jump checkpoints in Studio. [Route screenshots and checks](PLAYTEST_BACKLOG.md#from-the-garden-ramp-to-stormbreak-coast)

The earlier private Overworld stopped after writing the ocean. The current private file generated Stormbreak Cove and all three mountain ranges in a replay of its serialized terrain code using simulated Roblox services. The rebuilt Studio file passed four shoreline profiles, ten raised terrain samples and eleven path segments. Verify terrain streaming on arrival in the separate hosted QA experience. [Terrain comparison and test limits](PLAYTEST_BACKLOG.md#stormbreak-terrain-in-the-private-overworld)

In the previous build's Xbox controller emulator check, pressing Down once from Map selected Travel to PvP Arena. Up returned to Map. A completed the local channel with zero jumps. Rules in the Hall passed the reciprocal check. The paired greeting now names Nexus City. The full local run passed 29 pure/synthetic suites, 177 mocked suites, 99 production compilations and builds. Offline checks verified both place manifests and 38 owner/ordinary permission cases in the serialized private files. Real microphone, physical controller and phone play, hosted portal arrival, persistence and commerce still require separate testing. [Before/after focus and reproduction](PLAYTEST_BACKLOG.md#overworld-return-travel-from-the-map-tab)

## December 2 private test candidate

This earlier candidate is retained for comparison. Its game source is [`6636da32dc6d5f267556a242f86b08ca4ebfa1cd`](https://github.com/anushil7a/scream-simulator/commit/6636da32dc6d5f267556a242f86b08ca4ebfa1cd). On Sameer-PC, the paired delivery is `build/release-preflight/ScreamBeamSimulator-PrivateTest-6636da32dc6d-handoff2.zip` (SHA-256 `1ba354422fea0bc1b189de910400d20f5a2a8c020048788d65d8dc5c4ea7dc76`). Its READ-ME-FIRST lists the Overworld-first deployment order and how to keep a return route open during rollback. Both places, the manifest and the verification summary are byte-identical to the previous package.

| Private candidate file | Destination in universe 10776634121 | SHA-256 |
| --- | --- | --- |
| ResonanceHall-PrivateRelease.rbxl | 129633453937072, start place | `0be142537350736b0078c04face273d07a30fe16baf8934c0d48c0021c769781` |
| MasterOverworld-PrivateRelease.rbxl | 115277690549844, Nexus Overworld | `3d67a0cafad9e980f060c95695f7d63a72402cd701745846bf25aef50b963e3c` |

The private pair is in `build/world-pair/private-release-0c5770a146ff/`. For Studio Play use `build/world-pair/local-rehearsal-3d6dc3214f42/`. Offline inspection of all four files verified their hashes, client and server startup restrictions, destination IDs, persistence settings and default voice routing. The full local suite passed 29 pure/synthetic and 175 mocked-service suites and compiled 99 production scripts. In an earlier local rehearsal, the Xbox emulator traversed the Hall menu, cancelled and retried the physical prompt, and reached the local terminal from both worlds. [Native controller evidence](PLAYTEST_BACKLOG.md#gamepad-travel-from-both-worlds)

The earlier 1bb0fe6 build denied the experience owner access to Test Tools because it checked the archived City Preview creator. The corrected pair grants the verified owner temporary **+10 levels**, **Fly** and **silent Fire** in the two places above. Fly must be off to fire. Silent test beams exclude ordinary players and shared bosses. In 19 offline cases per place, the packaged code admitted the owner, denied ordinary players, and preserved the original progress snapshot for saving. The private and isolated builders now check both staged authorization modules before reuse or compilation. Verify the owner and ordinary-player HUDs after an approved private upload. [Roblox universe record](https://develop.roblox.com/v1/universes/10776634121)

In the Hall, **Test Tools → Arena** lands on the concrete at Pulse Rally facing the mixing desk. **Safe hub** returns to the protected apron. The Hall has no Beach button. In the earlier build, Arena landed on the desk and Beach dropped the owner beyond the floor until fall rescue returned them. In the corrected zero-ID Studio rehearsal, the avatar remained grounded after both Hall landings. A stale Beach request left the avatar and its temporary progress state alone and an active silent test beam continued. In the matching Overworld rehearsal, the Arena, Beach and Safe hub buttons landed at Meridian Bowl, the harbor and Nexus. These checks used local Studio input and physics. Hosted cross-place travel still needs a two-player run.

### First fight from the Hall spawn

Two fresh level-one players spawned with 100 HP on the protected apron in a local Studio server. After both five-second spawn shields expired, arming Beams and holding a synthetic microphone signal through entry into PvP caused no damage. Going quiet and supplying a fresh signal started one beam. The defender dropped from 100 to 94 HP on the floor, held at 94 on the apron with the same beam still active, and finished at 73 after returning to the floor. The attacker remained at 100 HP and saw **27 DAMAGE**. The defender received **BEAM HIT YOU**. Both clients received the stop event and health stayed stable afterward.

This used the Hall rehearsal above with an appended test harness, two Studio clients and temporary profiles. The harness positioned the avatars and supplied readiness, loudness, aim and focus. The game handled beam scheduling, server damage, replication and HUD feedback. No player entered a Test Tools session. On Sameer-PC, `build/hall-level-one-pvp-native/native-result.json` records the inputs, nine damage ticks and both clients' observations. The hosted headset test remains necessary to confirm voice capture and ordinary conversation with Beams OFF.

### Required before public access

For the first approved deployment, verify the playable Overworld before starting the new Hall. For a rollback to the old start, keep a working child available until Hall departures and child occupants are accounted for. The archived child v2 cannot return a player. [Tested revision combinations and operator sequence](QUEST_WRITER_ROLLOUT_REVIEW.md#first-two-place-rollout-and-rollback)

All 99 scripts in published start place v27 match `5111a87`. Its save code passed simulated handoffs with both packaged places. Published Nexus Overworld v2 contains no game scripts. **Exclude start place v2 from rollback** because it removed earned gear on acquisition. Confirm which writers can still run and rehearse recovery for both places before using shared player saves. [Published revisions and test results](QUEST_WRITER_ROLLOUT_REVIEW.md#published-revisions-in-universe-10776634121)

- Confirm the active and eligible rollback versions of every place writing player profiles. The old quest writer can discard claim flags. This private pair uses the universe's `ScreamSimulator_v1` store. Private server access alone cannot isolate progress. Use separately authorized test storage for save/rejoin and ownership checks. Record the compatible writer cutover before using shared saves. [Writer compatibility](QUEST_WRITER_ROLLOUT_REVIEW.md)
- With separately approved private deployment, verify arrival in both directions, combat lockout, interrupted travel, and legitimate progress after rejoin. Use two voice-eligible accounts with headsets to test proximity conversation with Beams OFF and voice-triggered player damage with Beams ON. Cover a physical phone, Xbox and PlayStation, including controller-only input, frame pacing and sound balance. [Device playtest](AUTOMATIC_VOICE_PLAYTEST.md)
- Verify ordinary-player test-tool restrictions and pass grants in the intended environment. All eleven passes are off sale. The two timed boosts require developer-product IDs and receipt/rejoin tests. No Roblox upload, visibility change, live purchase or production save took place during this preparation.

### Tester access and voice prerequisites

On December 2, Creator Hub showed **Maximum Visitor Count = 50** for both the published start place and Nexus Overworld in universe `10776634121`. Both satisfy Roblox's limit of 100 for voice chat. Manage audience limited access to the owner, collaborators and early testers, and explicitly excluded playtesters under 16. For a session in this experience, use two admitted testers aged 16 or older who can use Roblox voice with each other. Check the separate QA experience's own audience and both place limits when its IDs are available. [Start place access](https://create.roblox.com/dashboard/creations/experiences/10776634121/places/129633453937072/access) · [Overworld access](https://create.roblox.com/dashboard/creations/experiences/10776634121/places/115277690549844/access) · [Manage audience](https://create.roblox.com/dashboard/creations/experiences/10776634121/manage-audience)

A Studio edit session linked to this experience showed **Enable Voice Chat** switched on under **File → Experience Settings → Communication**. Creator Hub's **Advanced settings → Device type** had Desktop, Mobile, Tablet, Console and VR selected. Verify the isolated test experience's own settings before inviting testers. In the Roblox client, have each tester hear the other with Beams OFF, then confirm a voice-triggered hit with Beams ON. Use Roblox in-experience voice for the console check. [Device selections](https://create.roblox.com/dashboard/creations/experiences/10776634121/advanced-settings) · [Roblox voice setup](https://create.roblox.com/docs/chat/voice-chat) · [Xbox voice](https://en.help.roblox.com/hc/en-us/articles/205355430-Xbox-App-Voice-Chat) · [PlayStation voice](https://en.help.roblox.com/hc/en-us/articles/41326172881300-PlayStation-App-Voice-Chat)

## Private two-place build

At 15% remaining in a reported Codex allowance, finish verifying the current change and switch to publication preparation. Record the exact commit, checks, pair manifest and outstanding device or live-service tests here for the owner. Uploading either place requires separate owner approval.

The private **scream sim** experience is universe **10776634121**. **Resonance Hall (PvP)** belongs in its existing start place **129633453937072**. **Nexus Overworld** is the new Baseplate child **115277690549844**. Creator Hub and Roblox’s universe and place-list endpoints confirmed these identities on December 1. The child was created empty. These paired gameplay files are local candidates awaiting deployment and a private round trip. [Creator Hub places](https://create.roblox.com/dashboard/creations/experiences/10776634121/places) · [Universe record](https://develop.roblox.com/v1/universes/10776634121) · [Place list](https://develop.roblox.com/v1/universes/10776634121/places?limit=100)

Build both files together from a clean checkout. Reconfirm the root and child against the above records before deploying. Each output directory includes a manifest with both file hashes and reciprocal destination IDs. Reusing an existing pair also verifies the mode, universe, start place and persistence setting. If any field or file disagrees, the builder stops and leaves the directory intact. For a fresh comparison, build into a separate output directory.

```powershell
python tools/build_world_pair.py
python tools/build_world_pair.py --release 115277690549844 --verified-places tools/private-world-places.json
```

Open the files under `build/world-pair/local-rehearsal-*` individually for Studio practice. The Hall starts on the protected apron with the cyan return arch behind you. **Menu → Rules → Travel to Overworld** also works away from the arch. In the Overworld, the marked arch is 14 studs from Nexus spawn. **Menu → Map → Travel to PvP Arena** uses the same server checks as the physical portal. A recent attack or hit blocks travel for ten seconds. Combatants cannot enter the cyan apron until the lock expires. Once clear, the prompt or menu can request immediate travel. The server rechecks recent combat, avatar readiness and physical prompt distance after preparing the save. A linked departure requires a successful save. The zero-ID rehearsal shows the result in place and uses temporary profiles. The `private-release-*` pair is bound to the two Roblox place IDs and is intended for a separately approved upload.

At 11:24 UTC on December 2, Studio's `MarketplaceService:GetProductInfoAsync` returned all eleven configured passes as off sale with no price. Roblox's public listing agreed on every ID, name, sale flag and price. The amounts in `ShopCatalog.luau` are design values. [Native lookup results](../tests/evidence/private-pass-metadata-2026-12-02.json) · [Roblox pass list](https://apis.roblox.com/game-passes/v1/universes/10776634121/game-passes?passView=Full&pageSize=100)

An offline replay used the packaged shop modules and private-universe configuration from each pinned place. With those sale flags, all eleven pass buttons read **UNAVAILABLE** and both unconfigured boosts read **COMING SOON**. Invoking all thirteen button callbacks sent zero requests. In separate synthetic controls, offering Spectrum at 49 Robux enabled only its button, and an existing owner's Spectrum button read **OWNED**. The GUI, player snapshot and purchase requests were simulated. Recheck availability when the owner changes sales. The two boosts still need product IDs, and real entitlement grants and receipt delivery need an approved test. [Creator Hub passes](https://create.roblox.com/dashboard/creations/experiences/10776634121/monetization/passes)

### Build for an isolated two-player test

Use a separate, owner-approved private Roblox experience for the voice, travel and save playtest. Its start place must be the PvP Hall, with a distinct Overworld child. In Creator Hub, verify the owner, private access, universe ID, start-place ID and both place memberships. Save the checked numeric values in a local JSON file with fields `universeId`, `rootPlaceId` and `placeIds` (an array containing both place IDs). The builder reads this record offline. Roblox permissions and ownership still need that Creator Hub check.

From a clean checkout of the intended game source plus this builder, save the record as `build/qa-places.json` and supply the verified Overworld ID:

```powershell
$overworldId = Read-Host 'QA Overworld place ID'
python tools/build_world_pair.py --isolated-test $overworldId --verified-places .\build\qa-places.json
```

The output directory contains `ResonanceHall-IsolatedTest.rbxl`, `MasterOverworld-IsolatedTest.rbxl` and `pair.json`. Check both hashes and destinations before requesting upload approval. Dedicated QA profiles use `ScreamSimulator_IsolatedQA_v1`. Both places use the normal save lease and release it for travel. Purchases are disabled. Exercise earned progress with ordinary player controls. With two eligible testers, confirm speech in Beams OFF mode, beam damage in ON mode, combat travel lockout, travel in both directions, and the same earned progress after rejoin. Use the separate commerce checklist for paid grants.

The builder was exercised locally with invented IDs. Both serialized worlds rejected incorrect place/runtime bindings, and their packaged save modules preserved the tested progress across 16 simulated handoffs. Hosted voice, teleports and durable storage require a real test target and a separately approved deployment.

### Checking the Hall portal on touch

In the local Hall, turn toward the cyan arch and walk within ten studs of the prompt anchor. With the iPhone 7 landscape profile, the visible hand control is labeled **OVERWORLD / Preview portal**. The native Studio window showed this control and the Roblox menu icons even when the viewport-only capture omitted them. A 650 ms pointer hold on the visible hand control produced touch input, a hold-began event, a trigger event and the same-place rehearsal confirmation with place and universe IDs both zero. Capture the device window for touch acceptance. For an authorized private-client test, hold the on-screen control and verify arrival in the intended place in both directions. [Phone views at spawn and at the arch](images/hall-and-harbor-2026-12-02/phone-portal.jpg)

## Historical November 30 single-City playtest bundle

This earlier bundle uses `build/ScreamSimulator-LocalPlaytest-Latest.zip`. Its manifest records the exact source commit and hashes for the City candidate and both portal rehearsals. Verify the hashes before testing any replacement files. The City candidate and both rehearsals are also available as individual files in `build/`.

Rebuild and package from the clean development branch with the same report.

```powershell
python tests/verify_local.py --build --report build/verify-local-playtest.json
python tools/package_local_playtest.py build/verify-local-playtest.json
```

The packager checks current source and referenced Rojo files against the report and requires the exact three builds and sidecars recorded by that run. A failed check leaves the previous archive available. The archive remains local playtest material.

The earlier checkpoint follows for reference.

`build/ScreamSimulator-LocalPlaytest-c333df2.zip` contains the ordinary City candidate, both playable portal rehearsals, their provenance, and a short Studio walkthrough. It was built from `c333df28bb81304a80306bb1c5f443c40f17c749`. The ZIP SHA-256 is `2fd63190da867fb34fc6a5d34fbddcacaf7faf2efe345a8b8216943dcf551c89`. The source inputs matched the 323-command verification report, and all three packaged files matched their provenance.

Use the standalone City candidate for training and the first upgrade. To try the overworld PvP portal, open `CityPlayableTravelRehearsal.rbxl` instead. The cyan Resonance Hall / PvP Arena gate is beside Academy Plaza spawn. Use Menu → Map → PvP Arena Portal → Guide for directions. Open `HallPlayableTravelRehearsal.rbxl` separately to try the Training City return arch. Both rehearsals give local portal feedback. Actual travel in both directions requires an approved isolated Roblox universe, both place IDs, and the configured pair below. The first real voice run needs two eligible accounts with headsets. The writer-fleet preflight remains blocked pending a reviewed inventory.

## Last recorded publication

City Preview, place **90337242377543**, universe **10769005350**, was reopened and verified at **version 19** on November 8. The recorded verification covered 36 production source fingerprints and four place-configuration checks. Level cap 100 is present; that published build still uses hold/release attacks. Real microphone, save round trips and representative multiplayer soak remain unverified.

That release authorization is complete. **Another Roblox upload/publication requires fresh owner approval.** GitHub development pushes do not authorize uploads, live settings/access changes, or release merges. The separate original place **122465114514497** was not overwritten; its historical version 32 is not City Preview version 19.

## Current local candidate and fixtures

Run `python3 tests/verify_local.py --build` from the repository root with Luau tools and Rojo installed. Generated `build/` outputs are ignored by Git.

- `AutomaticVoiceCandidate.rbxl`: current automatic-voice candidate. A local Studio file with both universe and place IDs zero uses temporary profiles and skips DataStore initialization. The `.provenance.json` sidecar identifies source and build hashes. Upload requires separate approval.
- `SustainedLocalPlay.rbxl`: disposable, local-only temporary profiles for manual gameplay review.
- `SustainedNativeFixture.rbxl`: disposable local place with synthetic combat checks; these do not establish real microphone behavior.
- `PerformanceReview.rbxl`: disposable local place with the manual server heartbeat collector. It does not automatically measure performance.

Never publish a disposable fixture. Older root-level or `CityPreviewLatest` binaries may be stale; rebuild from checked-out source. The city generates during Play, so an empty Edit viewport is expected. Native Studio control is available: specific synthetic transport and UI runs are recorded in the roadmap. Those named checks do not establish real microphone, phone, live save or multiplayer readiness; compilation alone is not native execution.

For the standalone City file, run one build at a time and verify the binary against its provenance before sharing or playtesting. The builder stages the audited output before replacing the binary and then the sidecar. If a file lock interrupts that replacement, rerun the build and verify the hash before using the file. Running `python tools/quest_writer_preflight.py` checks the artifact against current source and still reports the writer-fleet gate as blocked when no reviewed inventory is supplied.

## Resonance Hall and the two-world goal

Full local verification also builds `ResonanceArenaLocalDraft.rbxl` (geometry and portals) and `ResonanceCombatLocalReview.rbxl` (guarded combat). Both are Studio-only. The original Hall used a 176 × 152 stud sound-themed arena and a separate, local 72 × 48 stud training landing. The blue route and actual prompts take a player from the Hall to the landing and back within the same file. The private two-place build above supersedes that release layout.

An opt-in playable Studio test pair can now be generated for an approved nonproduction experience. The Hall review guard requires Studio and zero place/universe IDs, and its profile store is disabled. For the future shared-save contract, the Hall's generated configuration now retains the canonical City quest catalog for profile sanitization and keeps its active quest catalog empty. Hall state packets omit City quest progress and discoveries. An isolated profile test preserved partial, completed-unclaimed, claimed and discovered-only City state through Hall acquisition, release and City reload. Removing the retained catalog reproduced the previous loss while keeping economy values. This verifies the configured catalog boundary in simulation. It does not exercise real cross-place persistence or clear the historical writer-fleet gate.

Start with travel-only testing. Roblox documents `TeleportAsync` in Studio Test and Team Test for two places with the same `GameId`. Use approved City and Hall test place IDs and keep Studio API access disabled or inject temporary profiles for this pass. The current profile code can attempt the Studio store when connected to nonzero IDs. Verify intended arrivals both ways. Verify failed initialization leaves the avatar in the source place and the prompt can be used again. Record the source and destination builds and join metadata. Studio teleport support does not make the zero-ID preview a two-place build. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport#test-teleports-in-studio)

In a separately authorized persistence pass, use only that nonproduction experience and test profiles. Verify legitimate earned City progress survives City-to-Hall-to-City and rejoin. Verify one-time claims and discoveries survive, arrival during a pending departure waits for writable ownership or displays the temporary-progress warning, and failed travel retains the current source profile. Roblox data stores are shared across places in one experience, so a second place in the production experience would still use its store. [Roblox DataStores](https://create.roblox.com/docs/cloud-services/data-stores)

Before using any City/Hall pair, verify both binary hashes against its generated metadata. The playable pair needs both provenance files with the source hash from the intended build. For a configured pair, also verify the runtime, approved universe, and reciprocal source and destination place IDs. Rebuild the pair if metadata is missing or a check fails. Run one build per output pair at a time. Both files are built before final replacement starts, and that replacement updates the filenames sequentially.

### Travel-only Studio test pair

`python tests/build_world_travel.py` creates `CityTravelRehearsal.rbxl` and `HallTravelRehearsal.rbxl` under `build/world-travel`. The zero-ID files stage both inbound landings. City arrivals face north from Academy spawn and Hall arrivals start in the safe apron facing the arena. The banner clears when that character is removed, and portal interaction stays local. Full local verification rebuilds this pair. It uses the City base geometry with a test portal near Academy spawn and the Hall training arch, without game profiles, voice combat or commerce.

For an approved nonproduction experience, `python tests/build_world_travel.py --test-ids UNIVERSE CITY HALL` builds the counterpart `StudioTest` files with distinct destination IDs. Use Studio Test or Team Test and the configured place for each file. The gate checks Studio, universe and source place before obtaining Roblox TeleportService. The inbound landing runs once for an initial character when Roblox reports the configured peer universe and place through GetJoinData. Direct joins and respawns use their ordinary spawns. The manifest records artifact hashes and configured destinations. Exercise both directions and a failed transfer before adding persistence. A simulated transport check covers duplicate requests, immediate failures and matching delayed failures, while the two approved destinations are needed to verify actual transfer behavior. Keep these geometry-only files outside the Roblox release path.

### Playable zero-ID Studio travel rehearsal

Run `python tests/build_sustained_review.py --travel-local-qa` to create `CityPlayableTravelRehearsal.rbxl` and `HallPlayableTravelRehearsal.rbxl` in `build/`. The City uses the regular Academy training, quests and gameplay UI. The Hall uses the regular combat runtime, local PvP rules and safe apron. Follow the blue route to the Training City arch. The Hall's Rules tab explains the route and the Map tab is hidden. Open each file separately and use the portal prompt to verify its destination and local feedback.

The zero-ID pair uses temporary profiles, refuses configured commerce IDs and has no transport service access. Progress is local to the open file.

### Playable Studio transfer test pair

For two approved test places in one separate nonproduction experience, run:

```text
python tests/build_sustained_review.py --travel-studio-ids UNIVERSE CITY HALL
```

This creates `CityPlayableTravelStudioTest.rbxl`, `HallPlayableTravelStudioTest.rbxl` and their provenance sidecars in `build/`. Each sidecar lists the artifact hash and reciprocal destination IDs. The files only run in Studio with the configured universe and source place IDs. Opening a detached file triggers the guard. In these builds each join starts a temporary profile, commerce is disabled, and progress will reset across a transfer. Use the normal City training and Hall combat code to verify both actual arrival points, leaving and returning, failed-transfer retries, and the next action after each arrival.

An isolated run needs owner approval, the universe ID, both place IDs, and authorized access to associate the matching files with those Studio places. Keep API access disabled. This pair tests Studio transfer with gameplay. Production cross-place progression and shared saves, real voice on Roblox clients and purchases have separate release gates.


### Isolated Roblox-client transfer test pair

Run `python tests/build_sustained_review.py --travel-client-ids UNIVERSE CITY HALL` to build `CityPlayableTravelClientTest.rbxl`, `HallPlayableTravelClientTest.rbxl`, and their manifests in `build/`. Use two distinct places in the same approved nonproduction experience. The server and gameplay client require their exact configured runtime, universe and place. The builder rejects both known production universes and source place IDs. Both profile and purchase-store acquisition are removed from these artifacts. Profiles reset on transfer, and the shop has no configured products.

Upload to the two isolated places only after explicit approval, and verify the manifest against each destination and its built file hash. Confirm the tester accounts can join on both console families under the approved access configuration. Include a nearby voice-eligible listener and enabled Roblox voice and microphone access. Verify City → Hall → City, a fresh join and respawn, and voice damage and ordinary voice with Beams OFF. The existing Studio transport pair remains available for testing without making the experience available in the Roblox client. Production publication and shared-save rollout require separate approval and verification. [Roblox place access and teleport testing](https://create.roblox.com/docs/projects/teleport)

## Owner's readiness bar

Pause development and notify the owner only after one identified candidate passes these checks:

- Real speech starts and sustains a beam in ordinary play, and another player takes server-confirmed damage. Two eligible participants should also verify that Beams OFF preserves ordinary proximity voice.
- Higher levels deal more beam damage and have more health. Deterministic checks and the local two-client Hall spot check cover the level 1 to 100 health increase from 100 to 480 and stronger high-level damage. Compare same- and mixed-level fights with real players to assess the intended balance, including that large level advantages matter.
- Testers can read the HUD, find training and the arena, and enjoy a continuous first-upgrade and PvP session. Check both visual quality and play feel on the actual reference devices.
- Each intended game pass grants its advertised entitlement through Roblox, and the shop shows accurate availability. The private universe has eleven configured permanent pass IDs. The two timed products still have zero IDs. Local ownership and receipt simulations cover the code paths. Actual entitlements and receipts need owner-approved IDs and a separately authorized isolated test. If the timed boosts ship with the passes, verify delivery, rejoin and offline expiry too.

A local fixture or code check cannot stand in for the real-device or Roblox commerce results. Keep the current no-publication, no-live-persistence boundaries until separately authorized.


## Launch device coverage

Prioritize common phone, tablet and desktop sizes for launch. Use phone references around 360 × 800 and 414 × 896, an iPad-class 768 × 1024 and a 1280 × 800 tablet, plus 1366 × 768 and 1920 × 1080 desktop windows. Check supported phone/tablet orientations. These are representative sizes selected using worldwide web screen statistics. Measure the actual Studio safe area as well as the nominal preset and keep additional viewport tuning for a later update. [Phone sizes](https://gs.statcounter.com/screen-resolution-stats/mobile/worldwide) · [Tablet sizes](https://gs.statcounter.com/screen-resolution-stats/tablet/worldwide) · [Desktop sizes](https://gs.statcounter.com/screen-resolution-stats/desktop/worldwide)

Use Studio for HUD bounds, text fit, button actions and scroll checks. Verify the opening Guide and Talk, Beams/Dodge/Sprint, menu and shop closure, health and notices, and Hall combat and portal prompts where available. Physical touch, on-device performance and real microphone behavior require actual devices. [Roblox Device Simulator](https://create.roblox.com/docs/studio/device-simulator)

The current City candidate opened and closed the actual Menu on the following Studio presets near Rookie Training. The landscape checks also sampled the visible HUD controls for fit and overlap. Sizes are measured usable HUD pixels after Studio insets.

| Preset | Usable HUD |
| --- | --- |
| Galaxy A16 landscape | 685 × 280 |
| iPhone XR landscape | 801 × 355 |
| iPhone 16 Pro Max landscape | 830 × 381 |
| iPhone 16 portrait | 391 × 700 |
| iPad 9 landscape | 1080 × 752 |
| Average Windows laptop | 1365 × 710 |
| Full HD desktop | 1919 × 1021 |

Emulated phone taps activated the real Menu and Close controls after mapping the Studio input offset to the HUD coordinate space. Tablet and desktop used the native pointer. The evidence is in `build/resident_labels_native/native-device-matrix.json`. The remaining launch pass should include Hall interactions, full shop and quest paths, sustained play and physical devices. Keep work on less common sizes for a later update.


### Console is a launch requirement

Verify Xbox and PlayStation before the readiness pause. Roblox offers in-experience voice chat to eligible users on both console families. Real microphone input for this experience still needs separate verification on each platform. [Xbox voice](https://en.help.roblox.com/hc/en-us/articles/205355430-Xbox-App-Voice-Chat) · [PlayStation voice](https://en.help.roblox.com/hc/en-us/articles/41326172881300-PlayStation-App-Voice-Chat)

The left stick walks with the camera following the avatar. The right stick aims the beam by turning the camera and centered reticle. RB/R1 toggles Beams, LB/L1 dodges, holding L3 sprints, LT/L2 talks to a nearby resident, and Y/Triangle opens the menu. B/Circle closes an open game menu or conversation, or leaves game HUD selection so the left stick can move the avatar. The D-pad moves selection and A/Cross activates the selected control. Roblox's own controls continue to handle portal prompts.

Settings shows the bindings for the current input. In the local Hall replay, the open Settings panel updated from keyboard to Xbox controller instructions at the same viewport size.

In Gear, use the D-pad to reach either arrow beside the hue strip and A/Cross to step the color preview. Equip Color applies the preview for Spectrum owners. The locked preview is available without the pass.

The local two-client Hall check used the defender's Controller Emulator window. Select Xbox in the widget and click its left bumper directly. The mapped keyboard shortcut arrived as keyboard input in the earlier replay. The genuine Gamepad1 press produced a server dodge during an active beam, with damage resuming after the roll. See [the Hall controller evidence](ROADMAP.md#verify-controller-dodge-against-a-player-beam-in-hall).

The same local Hall scenario also passed with 100 ms of simulated delay in each direction and no simulated jitter or packet loss. See [the Hall latency evidence](ROADMAP.md#verify-hall-dodge-with-simulated-network-latency) and [Roblox Network Simulator](https://create.roblox.com/docs/studio/network-simulator).

A separate two-client replay at the same simulated latency used RB to disable an active beam through the normal client. The server stopped that sequence, and continued synthetic loudness past cooldown produced no restart. A final damage confirmation arrived after RB, but the server had already applied that hit before the local OFF state. See [the Hall Beams OFF evidence](ROADMAP.md#verify-controller-beams-off-against-a-player-at-simulated-latency).

On each physical console, verify sustained stick movement, TV safe areas, headset-triggered damage while aiming, ordinary voice while Beams are off, and controller-only access to the Guide, Talk, portal, and shop. Check commerce in an approved test environment. Console access settings require separate approval. [Roblox gamepad input](https://create.roblox.com/docs/input/gamepad)

In Store, use A/Cross on Boosts and then Passes. Verify the selection follows the scroll in both directions and stays visible at the TV safe area.

#### Physical console playtest

Use the same approved isolated City and Hall build on an Xbox and a PlayStation. Use two age-checked 13+ accounts in supported regions that Roblox allows to voice chat with each other. Roblox can limit voice between age groups. Start with a working headset on the console and keep a keyboard and mouse disconnected. [Roblox Voice FAQ](https://en.help.roblox.com/hc/en-us/articles/4405807645972-Voice-FAQ)

The build audit checks that both places serialize the Audio API as Enabled and keep default voice enabled. For the approved test universe, separately verify Voice Chat is enabled in Communication and that each place supports at most 100 players. On both consoles, use Roblox's in-experience voice controls and confirm the nearby tester can hear ordinary speech before arming Beams. [Creator Hub voice setup](https://create.roblox.com/docs/chat/voice-chat)

1. From a fresh join, walk with the left stick and aim with the right. Open Gear with Y/Triangle, select with the D-pad and A/Cross, close with B/Circle, then walk immediately. Use Guide and LT/L2 to reach and talk to a resident. Check text from normal TV seating distance.
2. Verify the second player can hear ordinary speech with Beams OFF. Turn Beams on with RB/R1, go quiet, aim at a training target and speak at a comfortable level. Observe actual target HP. Release your voice, verify the cooldown, then turn Beams OFF during a new cast and confirm it does not restart while you keep talking. Check ordinary voice again.
3. Follow the City portal prompt to Hall and the return prompt back. Use LB/L1 to dodge and hold L3 to sprint after returning. Confirm a controller reconnect restores navigation and that Beams must be rearmed if the controller that armed them was disconnected.
4. Record the tested build hash, console, Roblox voice setting, headset, each observed result and any failure. The current Studio layout and controller-emulator evidence is in the [roadmap](ROADMAP.md#recheck-console-hud-on-the-source-matched-city-candidate-2026-11-29).

## Highest remaining release gates

1. **Real microphone and ordinary conversation:** no accepted evidence yet for the complete real-input path in this candidate. The owner/testers need two voice-eligible accounts/devices, ideally desktop plus a physical phone, in an explicitly approved isolated environment containing the exact candidate. Verify beams start OFF with no calibration or mic-testing panel/area, deliberately turn ON, then test comfortable speech and ON onset/quiet-stop, four-second cap/five-second cooldown, then OFF during attack while the other device confirms ordinary proximity conversation remains audible and no damage/restart occurs. Normal speech may trigger attacks while ON; OFF must leave microphone/proximity voice unchanged. Test mute, focus, death/respawn and deliberate resume. Actual microphone sensitivity remains unverified. The retired Controlled Beams objective must not appear for new/partial/claimed records; only an existing earned, unclaimed reward remains claimable. Record build/commit, devices and observed results without recordings or credentials. Synthetic power, local UI signals and Studio layout emulation cannot close this gate. Any required upload or environment change needs separate owner authorization; none is performed by this handoff.
2. **Real persistence and ownership transitions:** protocol tests use isolated simulated storage, not real DataStore contention, response loss or shutdown. A separately authorized test environment with isolated test keys and legitimate progress must verify save/rejoin/migration, simultaneous ownership attempts and unavailable/recovered warnings against durable data. Never use production keys or enable live APIs just to turn a failed test green.
3. **Representative gameplay/devices:** physical touch/accessibility, real-player comprehension, audio listening balance, representative multiplayer/performance soak and visual acceptance remain pending. Follow the existing scenario list; do not convert a synthetic/native fixture pass into an all-game release claim.

Keep the PR draft until these gates have matching evidence and the owner approves a concrete release candidate. There is no newly established production defect requiring speculative gameplay changes merely because these external gates remain open.

## Quest writer cutover gate

The additive quest candidate also has an explicit **BLOCKED, unverified writer-fleet** gate in its provenance. Older servers can erase new claim flags on acquisition while retaining rewards, allowing a later repeat reward. Before release, complete the [writer/rollback inventory and offline preflight](QUEST_WRITER_ROLLOUT_REVIEW.md), then independently review the actual operational cutover evidence. Publishing or scheduling a restart is not proof that old writers are gone, and DataStore history is not a transaction-by-transaction reward undo. A passing declared-writer simulation cannot close fleet/native/approval gates. No runtime compatibility fix or live cutover was performed.

## Before requesting the next release

1. Require `python tools/developer_access_preflight.py` to pass for the exact candidate source. The branch now uses the reviewed disabled configuration. Preserve collaborators' work and inspect the current cloud source and configuration before planning an overwrite. Record the exact commit and candidate provenance.
2. Run focused source checks and relevant disposable native tests. Record failures and unavailable tests honestly. Begin with the “Start here” smoke test in the automatic-voice playtest plan, then complete relevant detailed checks rather than historical hold/release lab instructions for this candidate.
3. Complete real voice/listener, physical input, multiplayer and save migration/rejoin checks in an explicitly approved test environment. Use legitimate progress for persistence evidence, not test-tool mutations. Do not experiment on production player keys.
4. Present the concrete candidate, outstanding risks and target to the owner for new upload/publication approval. Do not change live access/settings as part of that action without authorization.
5. After an approved publication, reopen the cloud place, record the new version, compare source/configuration against that candidate and check a fresh-server startup. Mark that authorization complete; do not reuse it for later releases.

The staged 30-minute Hall run verified repeated overlap and effect cleanup in three local Studio clients. City art acceptance, representative desktop and phone performance, and a human multiplayer soak remain pending. [Hall soak results](ROADMAP.md#soak-overlapping-hall-beams-for-30-minutes) Cosmetics, pass/badge configuration and monetization come after core gameplay. The candidate grants Test Tools to the matching owner and local Studio. Ordinary live players use normal progression, including in City Preview. The former all-tester policy is exercised only in isolated tests. Test entry still freezes the legitimate save baseline and isolates test combat rewards. Global trainer reset requires the strict disposable local fixture. The prelaunch-tools result verifies local source. The deployed server configuration and quest-writer cutover still need separate evidence and approval.

Historical publication evidence remains in [QA_REPORT.md](QA_REPORT.md) and [RELEASE_32_NOTES.md](RELEASE_32_NOTES.md); older recovery instructions and authorizations are superseded by this handoff.
