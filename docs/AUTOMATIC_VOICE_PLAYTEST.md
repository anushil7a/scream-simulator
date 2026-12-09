# Automatic voice candidate — manual checks

## Current input flow

Beams start **OFF**. Use **E** on keyboard, the **BEAMS** button on touch, or **RB/R1** on controller to enable attacks, then allow fresh quiet before speaking. **Normal speech may trigger attacks while ON.** OFF stops attacks without muting the microphone or ordinary proximity voice. No calibration, setup panel or mic-testing area is required. Mic readiness and server voice eligibility still gate attacks, not movement. Actual microphone sensitivity and comfortable-speech behavior remain unverified. Historical calibration-specific checks below are retained as evidence context, not current setup instructions.

## First Rookie fight on a physical phone

Use one voice-eligible account on a physical phone in the approved private test experience. In Nexus Overworld, tap GUIDE and follow the route to Rookie Training. Stay a few steps off the center of the court with the fighter in clear view. Tap BEAMS, go quiet, then speak at a comfortable volume while aiming. Check that the fighter loses HP and stops taking beam damage when the cast ends.

On the first knockout in a fresh, unboosted level-one session, look for the XP and coin receipt, Fighters 1/3 and the recovery cue. Stay still until the fighter returns, then try another cast after cooldown. Record the device, whether ordinary speech triggered a cast, the on-screen amounts and any missing cue. A second nearby listener is needed separately to confirm proximity voice while Beams are OFF.

## Can two new players find each other?

In an approved private test, have two players join the Hall separately with Beams OFF. Ask them to meet at the gold pulse, then find the Overworld portal. Let them describe the landmarks to each other without a developer guiding them. In Nexus, approach the radio, use the named dial and try to meet again at the same crystal. Record where either player lost the route. A local Studio teleport rehearsal ends before the hosted transfer.

For the button check, have one player turn Gameplay SFX off and the other leave it on. Each opens the menu, chooses a tab and closes it. Ask what they pressed and what changed. Repeat one tap on a physical phone and one activation with a controller. Check the volume alongside ordinary conversation with Beams OFF. A press acknowledges input; purchases, rewards and travel need their own confirmed result.

## Owner-selected attack audio review

All ten tier assets passed silent local Studio loading; see `tests/evidence/attack-audio-assets-2026-11-09.json`. Actual gameplay listening and City Preview asset access remain pending. Equip each tier 10 through 100 and confirm its assigned sound plays once at original pitch. Level 1 should play the bundled energy cue. When a tier recording cannot load, its fallback should sustain, then stop with the beam. Change equipped style between attacks and verify remote listeners hear the attacker's selection, not their own. Short clips should finish naturally; long clips fade with attack end. Compare one and four simultaneous beams near/far, with headphones and speakers. Player voice must remain intelligible; check local-mic ducking, NORMAL/LOW/OFF, end/dodge/respawn/departure and missing-update cleanup. Check that speaker playback does not falsely trigger microphone attacks. Synthetic mix/adapter tests do not establish listening balance. See `assets/audio/README.md` for the exact mapping and mix.

Current candidate is local and unpublished. City Preview version 19 still uses hold/release. Run `python3 tests/verify_local.py --build` to check sources and regenerate identified review builds, then open `build/SustainedLocalPlay.rbxl` for isolated temporary-profile gameplay. Never publish disposable fixtures. `AutomaticVoiceCandidate.rbxl` uses normal profiles and is not the default sandbox for experiments.

Review builds now include matching `build/<name>.provenance.json` files with source and artifact SHA-256. In Studio, `workspace:GetAttribute("ReviewBuildName")` and `workspace:GetAttribute("ReviewSourceSha256")` identify the loaded fixture; performance sample output includes these fields automatically. Record them with results. Hashes identify the assembled sources/artifact; they do not establish runtime correctness or real-voice evidence.

## Start here: first owner smoke test

These are **pending checks**, not completed results. Save your open Studio work first. Open the disposable local file, start Play and let the city generate. Stop at a reproducible failure in a step; other independent checks may still proceed. Unavailable microphone input is not a reason to enable live APIs or change production settings.

1. **Mic and aiming.** Verify beams start OFF and speaking cannot attack. With eligible voice input available, deliberately turn Beams ON, stay quiet briefly, aim and speak. Expect automatic onset and silence stopping the beam. On mouse, aim with the pointer. On touch and controller, aim through the center reticle. The controller's left stick walks and the right stick turns the camera to aim. Confirm the live-power meter changes independently of the voice-button timing bar.
2. **Attack boundaries.** Sustain one attack up to four seconds, then verify five seconds of cooldown after it ends. Continuous speech through cooldown must wait for quiet and fresh voice before a new attack. Turn Beams OFF with the same control, then speak and verify ordinary voice remains audible while attacks stay off. Resume only by turning Beams ON again.
3. **Interruptions:** during an attack, try dodge, NPC dialogue, text chat and the Roblox menu separately. Damage must stop while blocked. Dodge alone must not scream. Mute, respawn and focus loss must require deliberate voice resume. If real input is unavailable, leave this untested rather than substituting synthetic input and calling it a voice pass.
4. **Combat:** use two players in the same authorized test environment. Compare a hit inside Coastal Arena or Central Garden with a blocked hit from safe paving. After a knockout, verify the defender returns to safety, gets five seconds of protection and has to rearm. A second knockout with the same attacker and defender within 60 seconds of the first reward should grant no additional reward.
5. **City and recovery:** talk to Mar, close her dialogue, travel away and return. Watch the resident's work and walk transitions for stuck routes or stale speech labels. Follow the first garden objective and open Map near the pier and after respawn to check that the marker tracks the player.
6. **Small-screen UI:** verify movement and menus work without microphone setup; open/close Beams, Quests and Map, and check text wrapping, timing-bar contrast and tap targets. Record the viewport/device. Studio phone emulation is a layout check, not a real phone microphone/performance pass.

### Tests requiring a separate environment

- **Live proximity voice:** two eligible accounts/devices, near/far listening and a real scream-driven hit. Hearing your own mic loopback is not required.
- **Legitimate saves/migration:** an explicitly approved test environment using normal profiles and legitimate earned progress. Disposable fixtures intentionally do not save. Do not publish a fixture or experiment with production keys to perform this check.
- **Performance:** use the labeled PerformanceReview collector described below and profile representative desktop and phone hardware. The [four-client Studio overlap test](../tests/evidence/city-overlap-load-2026-11-22.json) gives a local beam replication and timing reference. It has no PvP target-resolution workload. The [three-client repeated Stadium test](../tests/evidence/stadium-repeated-casts-native-2026-11-22.json) covers real local PvP damage, defender feedback and cleanup with scripted input. Both ran on one PC. Device performance and representative multiplayer are still pending.

### Record one result per scenario

Record commit, build filename/provenance, device/viewport, local versus uploaded environment, real versus synthetic input, expected result, observed result, reproduction steps and Output errors. Mark each **PASS**, **FAIL** or **NOT TESTED**; attach the first useful screenshot/log instead of treating absence of visible errors as proof. Do not record microphone audio or include credentials. Pending detailed checks below remain pending until matching evidence is recorded.


## Human microphone checks (pending)

Use two voice-eligible accounts/devices when available. Use comfortable speech; do not strain or physically shout. There is no calibration step. This checks the game's volume mechanic, not Roblox's separate recording/moderation behavior. The meter reflects normalized input energy, not physical decibels or proof of a human scream.

1. Start OFF, confirm ordinary speech cannot attack, then deliberately turn ON and stay quiet briefly. Aim and speak without holding E: beam starts after sustained input, follows aim and stops when quiet. Maximum active duration is four seconds; cooldown is five seconds after the end.
2. Speak throughout cooldown: it must not restart immediately on expiry. Become quiet, then speak again.
3. Tap E or BEAMS ON to turn screams OFF; speaking cannot attack and ordinary proximity voice must remain audible. Tap BEAMS OFF to resume, then quiet/voice must work. Muting, death or losing focus must stop attacks and require deliberate resume after they have been armed.
4. While talking, roll, open menus, talk to an NPC, focus text chat, or enter spawn protection. No attack damage should continue while blocked. Rolling itself must never trigger a scream.
   Also open Roblox’s Escape menu during an attack: damage and sprint must stop. Closing it must leave voice paused until E or BEAMS OFF, followed by fresh quiet and voice. Check on desktop and phone.
5. Test third-person mouse aim and phone center-screen aim, cover, PvP boundaries, increasing range with level, and varying comfortable voice within the maximum range.
6. Verify the other player hears live proximity voice near/far. The attacker need not hear their own microphone loopback.
7. There must be no mic practice area or active Controlled Beams objective. Previously earned, unclaimed rewards should remain claimable once; partial/claimed records stay hidden. Check confirmed-hit feedback against eligible training targets instead. Soccer and volleyball receive at most one successful impulse per beam. Crowd credits three different bots once per attack; dodge quest credit is bounded per attacker scream.
8. On a separately approved test-universe upload, earn normal progress, leave and rejoin. Confirm level/coins/unlocked styles persist. Never use test-tool mutations as proof of legitimate saves.

## City/NPC review (pending)

Compare street-height views at the Academy, Central Garden, Stadium and Timber Pier. Watch a resident approach a blocked route in a disposable local fixture and verify it stops or replans. Check transitions between walking, work, sitting, applause and Nick's stumble. Test occupied benches.

Record commit/build, devices, exact reproduction steps and expected/observed behavior. Synthetic unit tests and prior native geometry fixtures do not establish microphone, device or visual passes.

- NPC grounding recovery: in a disposable Studio place, move a walking resident above the street. After recovery, confirm it returns to ground, abandons the prior route and resumes an ordinary activity without repeated snaps or working animations away from its workstation. Native check pending.

- Street-art pilot: review the seven courtyard murals on Casa_28, Casa_88, Casa_1690, Casa_1790, Casa_2210, Casa_2310 and Casa_2410. Check outward face orientation, wall overlap, readable sun/sea or flower design, 100-stud fade and no unwanted interaction/cover. Keep or revise only after native visual review.

- Animation lifecycle: in a disposable place, respawn repeatedly and move away from/return to residents with streaming enabled. Check running/roll/scream poses still work, Nick has one practice prop, and removed animators leave no frozen additive pose. Mocked lifecycle checks pass; native Animator/streaming behavior is pending.

- Health HUD: take sustained damage, heal, die/respawn and change level in a disposable place. Confirm the health number/fill tracks the character, never briefly reports full health while dead, and updates the maximum after respawn. Mocked display checks pass; real replication timing remains pending.

- KO recovery: knock out a moving/sprinting player and a player recovering from a car hit. At the safe hub, confirm no carried momentum/spin, ragdoll or stale roll animation, and no delayed car recovery repositioning. Protection must last five seconds; dodge cooldown/sprint charge must not reset as a reward for being knocked out. Mocked reset checks pass; native physics/ownership check pending.

- Dialogue interruption: start an automatic beam, then try TALK while the resident cannot accept, such as during their two-second interaction cooldown. The cast should continue if the dialogue does not open. When the resident accepts, the server should stop the beam and begin its cooldown. Close the panel, wait out cooldown, go quiet and speak again. Also verify leaving range and resident removal cannot permanently lock attacks. The local Studio check used scripted power and the normal Talk remote. Repeat with real input and network play.

- Respawn state: reset during a scream, roll, car knockdown and NPC conversation. Confirm the old attack stops, the new avatar is upright with five-second protection, mic pause/resume works, no stale roll/knockdown animation remains, and duplicate initialization cannot refill health. Mocked server lifecycle tests pass; native reset/character-loading checks pending.

- Aimed-player readout: aim at another player in third person on desktop and phone. Verify wheel and pinch zoom stay outside first person. Verify level/health, safe-area/protected/rolling/out-of-max-range labels, clearing when aiming away, and no display through solid cover. Check accessories resolve to their owning character and three lines fit. Text logic passes mocked checks; native ray/UI review pending.

- Sprint stamina: hold sprint while stationary, walking into a solid wall, jumping vertically, seated, rolling and recovering from a car hit. Charge must not drain without available horizontal movement. Moving sprint should last ten seconds before a five-second break; inspect start/stop responsiveness under replication. Fourteen synthetic helper checks pass; native physics and control feel remain pending.

- Roll interruption: in a disposable place, roll into a moving car and confirm the roll task does not restore turning/ownership during knockdown. Reset mid-roll and repeat premium rolls outside PvP; older tasks must not move or restore controls for a newer roll. Ten mocked cleanup checks pass; native physics/network-ownership transitions remain pending.

- Solid scenery: aim a beam at a wall or other solid obstruction in the current City. Confirm that it stops at the surface, the scenery stays intact, and the cast grants no destruction reward.

**Historical calibration-era scenario; not a current setup requirement.** - Microphone teardown: in a disposable client, remove the gameplay client/controller during calibration or a ready microphone session; check its analyzer stays removed and no queued retry recreates it. Rejoining should create a fresh controller and require calibration. Twenty-two mocked lifecycle checks pass; hardware and native event ordering remain pending.

- Worker navigation: block a station approach in a disposable place and inspect workers near steps/gaps. They should stop/replan rather than walk the final direct segment after a jump-required waypoint. Confirm ordinary unobstructed arrivals still reach tools. Fifteen actual-coroutine checks use synthetic paths/time, not native pathfinding or physics.

- Controls help: review Settings on a 390-pixel-wide phone viewport and desktop. Check all three help cards wrap without clipping, automatic attack timings match config, and touch camera/shop/paused-voice labels contain no keyboard shortcuts. Source compilation/build is not visual validation.

- Sprint input: start via Shift, then toggle using the button; repeat on touch. Open Screams/Quests/dialogue, start typing, mute, lose focus, reset or get hit by a car. Sprint should stop and require fresh input after interruption. After KO/lifeguard rescue, one tap should start sprint rather than consume a stale toggle. Thirty-four mocked helper checks pass; device/events remain pending.

**Historical calibration-era scenario; not a current setup requirement.** - Mic-dependent aim range: aim at a player or destructible between minimum and maximum range, then vary comfortable calibrated input. The readout should change between BEYOND CURRENT RANGE and normal target information; beyond the cap must remain OUT OF MAX RANGE. Server cover/hit rules remain authoritative. Twelve mocked player text checks pass; native distances and HUD fit pending.

- Fall/lifeguard rescue: fall below the world or leave the buoy area while rolling, sprinting or knocked down. Confirm safe relocation with no carried velocity/spin, stuck ragdoll or delayed car repositioning. Health and movement budgets should be preserved, with five-second protection and attacks blocked during it. Fourteen mocked movement reset/callback checks pass; native physics/ownership checks pending.

- Seated recovery: knock out a seated player in the arena and test a seated rescue in a disposable place. They must leave the seat before teleporting, without dragging furniture or affecting another occupant. Verify ordinary sitting works afterward. Sixteen mocked recovery checks pass, including ownership-scoped weld cleanup; native seating physics pending.

- Seated actions: press dodge while sitting and attempt extra jumps during seat/stand transitions. Neither action should move attached furniture or consume a dodge cooldown; standing normally should restore eligibility. Also test temporary ragdoll/anchored roots in a disposable fixture. Sixteen extracted guard checks pass with mocked state; native physics/input pending.

- Delayed input: use an isolated native fixture with simulated network delay to verify late begin/pulse/stop packets never revive expired attacks or bypass cooldown. Adapter coverage now includes 79 synthetic checks; actual Roblox transport latency and real mic behavior remain unverified.

- Resident social interruption: approach two chatting NPCs and start dialogue before the second replies; also interrupt with a scream. The old delayed reply must not overwrite player dialogue or reaction text. Ordinary uninterrupted replies should still occur. Ten mocked callback checks pass; native timing/speech-label review pending.

## Local server performance sampling (not yet executed)

Open `build/PerformanceReview.rbxl` as an unpublished local Studio file. It uses temporary profiles and contains no auto-running combat fixtures. Never publish this file. Start Server & Clients, then in the **server** Command Bar run `game.ServerStorage.RunServerSample:Invoke(30, "idle")`. Wait for `SERVER_SAMPLE` in Output. Repeat with labels such as `two-player-combat` and `destruction-repair` while clients perform the named activity.

Record commit, computer, player count, scenario and the complete JSON output. Compare mean/p95/max **server heartbeat intervals**, intervals over 50ms and before/after world instance/part counts under the same conditions. The sampler measures 10–120 seconds, rejects overlapping runs and caps stored intervals at 20,000. A capped run is incomplete. Counting instances occurs outside the timing window. Do not interpret these intervals as client FPS, CPU profiling, network latency, a live-server load test or real-voice verification. Use Roblox's native profiler separately to identify causes; do not optimize from an isolated noisy sample.

Seven synthetic statistics checks pass and the fixture compiles/builds. No engine sample or performance improvement is claimed.

- Resident attention/cover: approach a worker and a resident reacting to a scream; greetings must not interrupt their activity. Stand across a wall and watch nearby NPC pairs: greetings/social conversations should require clear sight. Unblocked idle greetings should retain their cooldown. Ten mocked greeting checks pass; native collision-group/raycast behavior remains pending.

- NPC recovery/reset: knock out a bot, use Reset bots before its recovery, damage/knock it out again and wait past the original deadline. It must keep the new damage or remain down until its own later recovery. Verify the test session remains non-saving. Nine mocked callback checks pass; native timing pending.

**Historical calibration-era scenario; not a current setup requirement.** - First calibration in background: during the first successful calibration, switch away from the window or open Roblox's menu. After returning, voice attacks must remain paused until SCREAMS: OFF or E and a fresh quiet period. Twenty synthetic control checks pass; real microphone/focus/menu event testing pending.

**Historical calibration-era scenario; not a current setup requirement.** - Recalibration from Settings: with a ready mic, open Settings and select RECALIBRATE MICROPHONE. Confirm attacks/sprint stop, the live calibration panel opens, and completion leaves attacks paused until SCREAMS: OFF or E. Try failed calibration and retry as well. Existing mocked calibration checks pass; actual input quality and phone/desktop UI fit remain pending.

- Noncolliding occupants: in a disposable fixture, keep a queryable character part with CanCollide=false inside a damaged object's repair bounds at its deadline. Repair must defer until clear; also recheck ordinary players/residents. Eighteen mocked service checks model the documented query behavior; actual Roblox geometry remains pending.

- Shared regeneration rule: after dealing or taking damage, verify no healing before twelve quiet seconds, then 20% of current max health with no overheal. Repeated dealt/received hits restart the deadline; misses and rejected damage must not. Death cannot regenerate. Compare level 1 (100 HP/15 DPS) and level 100 (450 HP/68 DPS), then equal-level matchups; verify health/labels update on level-up and respawn. Nine pure healing checks, eight mocked actual combat-healing checks and 53 synthetic balance assertions pass; native timing remains pending. Future tuning belongs in Shared.Healing so simulation and runtime stay aligned.

- Hidden voice toggle: pause voice, open Settings/Quests or NPC dialogue, press E and close the panel. Voice must remain paused until a fresh available E or SCREAMS: OFF action. Also verify E can still pause an armed mic while a panel is open. Seven mocked toggle checks pass; native input/menu checks pending.

- Build identification: `python3 tests/verify_local.py --build` now creates `build/AutomaticVoiceCandidate.provenance.json` alongside the normal candidate. Record its artifact/source hashes with test results. This confirms build contents only; it does not mean a build passed native tests or is approved for publication. Disposable fixtures remain separately named and must never be published.

- Menu navigation: open Settings then press M; Map should appear, and a second M should close it. SCREAMS/QUESTS should open their matching tab from any tab and close on repeat. B should still close any open menu. Open a menu during NPC dialogue and confirm dialogue closes, freeing the resident. Native keyboard/touch behavior remains pending.

- NPC work interruptions: interrupt gardening/maintenance with dialogue, attacks and grounding recovery. Verify watering/work poses stop promptly, residents resume appropriate activity, and canceled maintenance does not repair the target, including near the end of the routine. Local mocked clock/activity tests cover cancellation; real animation/navigation remains pending.

- Dialogue death/respawn: while speaking to a resident, reset your character or have the resident knocked out. Verify the panel closes immediately, stays closed through respawn, and automatic voice still respects protection and fresh onset. Mocked character/UI tests pass; native input/event ordering remains unverified.

- Ragdoll animation: on R6 and R15, enter PlatformStand while screaming, sprinting or rolling. Verify additive poses yield, recovery has no stale roll or landing snap, and normal locomotion resumes. Mocked frame-hook tests cover state clearing only; real Animator/physics blending remains pending.

- Ragdoll combat: enter PlatformStand during a sustained scream with no active KnockdownEnds timer, then recover. Verify the beam/damage stops, attempts while ragdolled fail, and recovery still requires normal cooldown and quiet/new onset. Repeat with a moving-car hit and actual microphone. Client/server eligibility is mocked-tested; native replication and real voice remain unverified.

- Maintenance safety: occupy a damaged bench repair volume with a character while a worker finishes, then leave and verify later repair succeeds. Verify renewed damage interrupts maintenance and repeated screams at an already-destroyed prop do not postpone its repair. Service-level mock regressions cover state/deadline invariants; actual overlap geometry remains pending.

- Voice meter clarity: verify respawn, window-focus loss, PlatformStand recovery and mic-ready synchronization show the corresponding status rather than an armed instruction. Check desktop/mobile text fit and return to cooldown/quiet/onset messages. Source/build checks pass; visual/device verification remains pending.

- Delayed acknowledgement/stop: test automatic voice under Studio network emulation or a real higher-latency connection. Observe starting/timeout feedback, cooldown, quiet-before-retry and beam expiry on disconnect. Selectively suppressed fake acknowledgements/stops pass local flow tests, but do not establish Roblox packet timing or real-network behavior.

- Expired NPC conversations: allow player dialogue to expire, then observe that resident talking to another NPC, including the delayed reply. Closing the old player panel must not interrupt the new conversation. Active player conversations must remain exclusive. Full function mocked tests pass; native social timing remains pending.

**Historical calibration-era scenario; not a current setup requirement.** - Calibration recovery: mute midway through quiet sampling and midway through voice sampling; unmute and verify calibration must restart. Disconnect/reconnect the microphone during voice sampling and complete a fresh calibration. Retry access after a transient failure. The controller passes mocked lifecycle regressions; actual audio-device/permission behavior remains pending.

- NPC aim readout: aim at residents beyond nameplate distance in third person and touch mode. Verify name/health, current-power versus maximum-range messages, walls obscuring target selection, and clearing on loss of aim. Mocked formatting/range-state tests pass; actual raycast selection and layout remain pending.

- Resident active flag: KO an NPC while another player aims at or talks to it. Verify dialogue/readout/talk prompt clear when ResidentActive becomes false and return after recovery. Humanoid is intentionally retained; confirm repeated KO/recovery preserves walking and animations. Mocked UI checks pass; native replication ordering remains unverified.

- Talk input: T must not replace open Screams/Quests/Map/Settings/test-tool panels or an existing conversation. Move the cached resident out of range/behind cover or into recovery before pressing Talk; no dialogue should start. Verify normal T/touch activation and immediate capture cancellation on a valid request. Build checks pass; native input/raycast behavior remains pending.

- Beam teardown: end a disposable local test or destroy the client script while a sustained beam is visible. Verify beam parts disappear and late effect delivery cannot recreate them. Mock visual manager tests pass; native instance cleanup/memory remains unmeasured.

- Transient effects: while another player breaks props/dodges, reset the local character and observe that no new transient effects are allocated during the rootless gap; normal nearby effects should resume on spawn. Verify removing the client disconnects effect delivery. Build checks pass; native allocation/event timing remains pending.

- Attack-controller teardown: destroy the client script during a pending/active automatic attack. Observe one stop request when transport is available, no new pulses/rearming from late callbacks, and server expiry if delivery is unavailable. Synthetic controller checks pass; native shutdown/event order remains pending.

- Departing session save: leave during an active scream and a delayed save, then test server shutdown while a departure save is pending. Confirm no further gameplay activity from the detached session and legitimate progress survives rejoin; test baseline remains preserved. Mocked yielding/exception saves cover ownership and counters only; actual DataStore and shutdown behavior remains pending.

- Shutdown saving: verify normal shutdown persists legitimate progress and test sessions persist their baseline. In a disposable failure-injection harness, confirm one save exception does not hold the pending counter while other saves finish, and a hung save stays within the existing deadline. Mock scheduler tests cover coordination only; real persistence remains pending.

- Autosave status: in a disposable failure-injection test, verify an unexpected save exception shows Save delayed once, subsequent success clears it, and permanent ownership/unavailable errors show temporary progress. Actual-helper mocks pass; real DataStore persistence and UI delivery remain pending.

- Progression summary: open Screams at levels 9/10, 25/26 and 99/100. Verify next style/destruction tier advances at each unlock, max level reads correctly, and the summary wraps cleanly on mobile without hiding equip controls. Source/build checks pass; visual layout remains pending.

- Quest controls: on touch, confirm Talk omits the keyboard shortcut and garden/beach instructions direct players to the visible interaction prompt. Verify the prompt remains usable and descriptions wrap in the quest list/dialogue. Full build checks pass; native touch activation/layout remains pending.
- Quest receipts: on a physical phone, claim the completed Garden task in Quests and record whether the titled receipt appears with the wallet credit while Close and the tabs are still usable. If the safe gameplay area exposes a Notice shortcut after closing early, reopen it and verify the retained receipt is readable. Record the device and orientation. The matched Studio emulator checks are documented in the roadmap.

- Quest prompt availability: disable or remove a prompt while a player is interacting in a disposable test. Verify no progress is awarded from a stale callback and a valid re-enabled nearby prompt works once. Nine mocked handler checks pass; native prompt event ordering remains pending.

- Boardwalk race: trigger the start twice and confirm the original countdown remains. Verify early finish rejection, normal completion and no duplicate progress from repeated finish activation. Mock handler tests pass; route timing and native prompt input remain pending.

- Delivery attempts: pick up twice, visit a wrong destination, then the assigned destination. Verify the order/deadline survives wrong stops, completion is awarded once and expired orders fail. Eight added actual-handler mocks pass; native route timing, prompts and HUD remain pending.

- Map arena bounds: compare the red map outline and 40% label with the current world arena edges. In a disposable bounds-change fixture, verify outline/fill/percentage follow Config.ZoneMin/ZoneMax. Source/build checks pass; native map layout and boundary alignment remain pending.

- PvP rewards: with two local clients, KO/reenter against the same opponent inside and after the reward cooldown. Verify ejection/protection works each time while XP/coins/Underdog progress award only when eligible; compare a different opponent and victim levels. Actual hit-branch mocks pass. The current [two-client native fixture](PVP_READINESS_REVIEW.md) passes 14 checks for engine hit geometry, protection/dodge eligibility, safe area, KO ejection/reward and immediate repeat suppression, with an observed failing limiter-disabled control. Aim/power/timestamps/credit are injected and calls bypass RemoteEvents. After-cooldown/different-victim/mixed-level cases, ground cover, real input and network timing remain pending.

- KO confirmation: knock out an arena opponent with automatic voice. The attacker should see the credited XP and any positive coin credit, and the defender should see **Knocked out · back at the safe hub**. An unrewarded finisher should see **KO · no reward awarded**. A nonlethal hit should enqueue no new KO notice. The [two-client Studio Action check](PVP_READINESS_REVIEW.md#november-22-two-client-action-and-notice-check) verified private, visible outcome notices for a rewarded KO and an unrewarded repeat. Repeat this with real voice on the target devices.

- Historical destruction fixture: older builds supported prop break and repair feedback. Current Map10 disables object destruction, so prop repair is outside current acceptance testing.

- Resident animation recovery: KO Nick and a working resident, verify local practice props and work poses clear during recovery, then confirm walking/job animations resume normally. Mock frame checks cover suspension/pose clearing, not native Animator/replication timing.

### Resident partial streaming cleanup
- Pending native: approach/leave Nick across streaming boundaries, including partial limb/root delivery. No detached practice ball should remain when his rig is unavailable; returning to a complete active rig should resume normal practice visuals.
- Evidence: actual frame callback with mocked incomplete/out-of-workspace models clears poses and hides props without destroying reusable rigs (four added checks). Full local verification/build passed; no native streaming or appearance verification.

### Arena quest HUD focus
- Pending native UI: enter/leave the arena while tracking untimed gardening/beach work. The tracker should hide inside and return outside; Quests remains accessible.
- Repeat with Underdog/dodge/training objectives and an active delivery/race/Nick countdown: these stay visible. Confirm expiration and quest switching update visibility naturally.
- Evidence: full source compilation and local verification/build only; no visual or device test claimed.

### Sprint after sitting/ragdoll
- Pending native: activate sprint with keyboard and touch, sit or enter PlatformStand, then recover. Sprint should cancel and require fresh input; stamina/server rules remain unchanged. Repeat with SeatPart replication arriving separately from Sit.
- Evidence: reproduced retained request in the actual input helper with mocked humanoid state; 43 input checks and full local verification/build pass after the fix. No native physics/input result claimed.

### Server stamina while movement is unavailable
- Pending native: verify occupied SeatPart independently blocks sprint drain when Sit differs, and anchored characters cannot consume stamina or report Sprinting from retained velocity. After restoring normal movement, an eligible requested sprint should work.
- Evidence: actual server helper with synthetic velocity/time, 17 checks plus full local verification/build; no physical replication result.

### Duplicate quest acceptance
- Pending native: repeat Accept for active garden, delivery, race and Nick tasks; current progress/route/deadline should remain unchanged. Verify switching and explicit Abandon then Accept still begin fresh attempts, and completed rewards remain claimable.
- Evidence: eight actual acceptance-branch checks with mocked session callbacks and full local verification/build. Nick soccer runtime and real UI/remote event ordering were not executed.

### Quest reward claim persistence
- Pending native/save: claim a completed quest twice, claim Nick reward, and claim an older earned reward during an active delivery. Verify one award, retained delivery state, and persistence after rejoin in a disposable test environment.
- Evidence: eight actual claim-branch checks with mocked XP/state/cleanup callbacks, including synthetic reentry. No real DataStore or network result.

### Conversation ownership handoff
- Pending native two-player: after A’s conversation expires and B begins talking to the resident, A’s late close must not end B’s conversation. Repeat with the resident starting an ambient conversation instead.
- Evidence: seven actual close-helper checks with mocked sessions/ownership states, plus full local verification. No multiplayer transport/timing test claimed.

### Landmark loader cleanup
- Pending native: stop/replace the local landmark loader during asset loading and after a detailed mesh is visible. Fallback geometry should remain visible, detailed parts hidden on teardown, and late old loads must not override a restarted loader.
- Evidence: six actual-script checks using deferred mock asset loading, plus full local verification/build. Real asset fetching, streaming and visual appearance are unverified.

- Landmark follow-up: test failed asset loading and stream-out/re-entry during loading. Fallback should remain until the current load succeeds; an older result must not swap current visuals. Eleven actual-loader checks now cover these with fake asset status/errors and coroutine/deferred scheduling, not Roblox CDN/streaming.

### Live voice threshold feedback
**Historical calibration-era scenario; not a current setup requirement.** - Pending visual/device: confirm the white start marker aligns with the configured onset threshold, voiced onset briefly shows the detection hint, and paused/quiet/cooldown/interruption guidance remains clear on small screens. Use comfortable calibrated speech; the marker is normalized input power, not a physical loudness target.
- Evidence: full local verification/build only. No native layout or real-microphone usability result; attack tuning is unchanged.

### Ambience interrupted startup
- Pending native: stop the ambience script while its remotes are unavailable; supplying them afterward must not create a new subscription or send a stale Sync. Confirm normal city volume settings still work.
- Evidence: nine actual remote-hookup checks with coroutine waits and simulated teardown, plus full verification/build; no device/audio result.

### Occupied repair explanation
- Pending native: aim at a damaged object when its repair is deferred by a player/NPC in the repair volume. Readout should explain that the area must clear; after successful repair, the message disappears. New accepted damage restarts its normal countdown.
- Evidence: 45 actual service checks with mocked engine/scheduler including four status checks, plus full verification/build. No native occupancy/replication/UI result.

### Performance sample workload context
- RunServerSample now includes endpoint counts for active screams, working/recovering residents and damaged/destroyed/repair-blocked objects. Keep the named workload active across the recording and note any changes; endpoint counts do not establish peak/average load.
- Five mocked snapshot checks and the rebuilt disposable fixture pass. No new native heartbeat sample, FPS, CPU, network or memory performance result has been collected.

### KO reward cooldown retention
- Pending native: KO the same opponent before/at the 30-second reward deadline, including a quick opponent rejoin. Cleanup must not permit early rewards; different opponents remain independent.
- Evidence: nine actual helper checks with synthetic time and 1,000 expired entries, 12 mocked PvP branch checks, full verification/build. No measured memory, network or multiplayer result.

### Pooled scream effect teardown
- Pending native: stop/replace Client while legacy burst visuals are active and after their parts enter the cache. Verify cleanup removes both, delayed expiry does not recreate them, and a later client can render again using the cached module.
- Evidence: nine actual particle/pool checks with fake tweens/instances, plus full verification/build. No visual/memory measurement claimed; automatic beam damage is unchanged.

### Damage confirmation after respawn
- Pending native/network: remove/respawn the attacking character with damage feedback in flight. Old attack confirmations should stay cleared; a fresh post-recovery attack should display damage normally.
- Evidence: 20 pure feedback checks including six discard/late-sequence cases, plus full local verification/build. No actual delayed Roblox remote or CharacterRemoving ordering test.

### Aimed-target cover preview
- Pending native: aim over a low wall in third person at a player/NPC whose root is blocked from the character scream origin. Expect BEHIND COVER; step clear and verify the normal range/status returns. Repeat around streamed obstacles.
- Evidence: 23 mocked presentation checks (five added status/priority cases) and full verification/build. Actual cover ray geometry, streaming differences and performance have not been tested. Server hit validation remains authoritative.

- Cover preview contract follow-up: 60 mocked assertions now compare actual client/server ray origin, endpoint and filters across six head states with blocked/clear responses. This does not replace the pending native geometry/streaming test or establish full beam hit equivalence.

### Seated animation overlay
- Pending native: on R6/R15, enter a seat while sprint/scream poses are active and verify custom overlays yield even if SeatPart is occupied before Sit updates. Check clean recovery into default locomotion.
- Evidence: 26 actual player animation lifecycle assertions with mocked events/rigs (three added), plus full build; no native Animator/replication result.

### Controller recovery coverage
- Pending native: lose/replace the aiming camera during an active scream, then restore it while still speaking. Attack should stop and require quiet plus fresh onset. Observe recovery from a real frame stall without a burst of input pulses.
- Evidence: 30 synthetic controller checks, six added for camera/hitch/invalid-power/server-ownership cases. No actual device, scheduler stall or network test.

### Main HUD teardown
- Pending native: remove/restart Client while a scrolled menu has a queued layout update. The old main HUD should disappear and no delayed scroll update should touch it; the replacement should display one working HUD.
- Evidence: five actual teardown/scroll callback checks with mocked GUI/scheduling and full verification/build; no native GUI lifecycle test.

### Voice access timeout and retry ordering

**Historical calibration-era scenario; not a current setup requirement.** Pending device check: with a slow voice eligibility response, confirm timeout guidance appears, retry access, and verify an older timeout cannot replace the newer result. A late successful response should recover access; calibration and explicit arming requirements still apply. End the client during a pending check and confirm no stale UI changes. Five additional mocked timer checks pass (43 microphone lifecycle checks total); these do not verify Roblox eligibility timing or microphone hardware.

### Client external-signal teardown

Pending native check: remove/replace Client while its HUD is open and an automatic attack is active. Confirm the old client stops frame/state updates and keyboard, jump and focus responses, and the replacement handles input once. Existing sustained-controller teardown should stop its attack. Six mocked signal tests verify cleanup, queued-callback suppression and late-registration rejection; no native event scheduling or memory measurement is claimed.

### Removed microphone analyzer recovery

**Historical calibration-era scenario; not a current setup requirement.** Pending native/device check: during capture in a disposable client, remove the local ScreamInputMeter AudioAnalyzer. Confirm it is rebuilt, the active capture cancels, attack readiness is lost, and fresh calibration plus deliberate resume restores use. Mocked removal/recalibration coverage passes; it does not establish actual audio-engine reconnection.

### Broken microphone meter wire

**Historical calibration-era scenario; not a current setup requirement.** Pending native/device check: in a disposable client, remove the meter Wire or clear either endpoint during capture. Verify capture cancels, the old wire/meter is removed, and a new wire connects the local input to its replacement analyzer. Fresh calibration and deliberate resume should restore attacks. Mocked endpoint/lifecycle checks pass; actual audio flow remains unverified.

### Destruction registry restart

Pending native developer check: in a disposable place, restart the destruction service while tag registration is deferred. Confirm old tag callbacks cannot change the new registry and current tagged objects still register/remove correctly. Six mocked lifecycle assertions pass; native CollectionService event ordering remains unverified.

### Voice button timing bar

Pending visual/native check: on desktop and phone layouts, verify the thin voice-button bar drains green over an active attack, then fills muted through cooldown and hides at readiness. Confirm paused voice still shows remaining cooldown, protection/death hides it, and button taps retain arm/pause behavior. Check contrast and server deadline replication under latency. Build/compile passes; no rendered UI verification or timing measurement claimed.

### Incomplete resident labels

Pending native check: while a nearby NPC has a visible name or speech bubble, remove its root locally in a disposable client or observe partial streaming. Labels should hide and the NPC should no longer be a talk target; restoring the complete NPC should restore normal selection. Six mocked label checks pass; actual streaming and billboard rendering remain unverified.

### Conversation during knockdown

Pending native check: get knocked down by a vehicle near a quest giver/vendor. Talk targeting and new conversation/purchase requests should be unavailable while either participant is in PlatformStand, then recover normally. Open dialogue now also closes on either participant entering PlatformStand; verify NPC conversation ownership clears and reopening works after recovery. Six shared-rule and four added dialogue-lifetime mocked checks pass; actual ragdoll transitions and replication remain unverified.

### Busker activity and ambience teardown

Pending listening check: near the stage, confirm guitar fades out when the busker stops working, becomes inactive or leaves Workspace, then resumes for a valid returning performer. Remove the ambience script and confirm no late settings/load/frame callback restarts or updates its audio. Fifteen mocked startup/activity checks pass; actual asset playback and fade quality remain unverified.

### Coastal map landmarks

Pending visual check: open Map on desktop and narrow phone layouts. Verify promenade strip, pier footprint and numbered pier landmark 7 are readable, the legend wraps without clipping, and the player arrow follows the promenade/pier correctly. Coordinates were compared with generated City geometry and the UI harness compiles; native rendering was not verified.

### Map marker respawn

Pending native visual check: open Map before/during respawn. The marker should hide while no valid root exists and return at the new spawn with the correct heading. Check no initial top-left marker flash. Nine mocked update checks pass; native character timing and rendered layout remain unverified.

### Queued combat effects after cleanup

Pending native check: remove/replace Client during break, dodge and sustained beam events. Confirm the old listener creates no late particles, updates no damage feedback, and leaves no beam behind. Effect delivery now shares the tested client connection teardown guard; native event queue ordering/rendering is unverified.

### Responsive XP/save status

Pending visual check: with temporary/test progress or a simulated delayed-save status, resize across 820px. Compact HUD should show save status; wide HUD should restore XP/MAX LEVEL while its separate save notice remains visible. No new server packet should be required for resizing. Eight mocked selector checks pass; this is not persistence or native layout evidence.

### Unclaimed quest count

Pending UI check: complete a quest without claiming, then switch tasks and complete another. Quests should show the earned/unclaimed count in gold; claims reduce it and the ordinary label returns at zero. Check narrow phone text fit. Full local verification/build passes; native reward/UI replication is not verified by that build.

### Nick active-task control

Pending UI check: during each Nick stage, open Quests and tap TRACKING; it should preserve the current attempt and timer. To restart, explicitly Abandon then Accept. After completion, CLAIM must remain available and grant once. Existing acceptance/claim tests and full build pass; native menu behavior remains unverified.

### Active quest summary action

Pending UI check: an unfinished active task should show CURRENT/ABANDON; an earned unclaimed task should show COMPLETE/CLAIM at the top. Claim there and verify one reward, no duplicate reward from the lower quest card, and normal return to task selection. Server claim regression checks pass; native menu behavior remains unverified.

### Microphone recovery guidance

**Historical calibration-era scenario; not a current setup requirement.** During input/analyzer/wire recovery checks, confirm the setup panel explicitly asks for calibration instead of retaining “Microphone ready.” Four new mocked message assertions pass; native device/UI behavior remains pending.

### Interrupted calibration and unmute (historical; superseded by calibration-free input)

**Historical calibration-era scenario; not a current setup requirement.** Pending device/UI check: mute separately during the quiet and voice calibration phases. After unmuting, the panel should request fresh calibration rather than continue displaying “Microphone muted.” An already calibrated microphone should retain its valid calibration; deliberate attack resume remains required. Two new mocked transition assertions pass; real mute/device timing remains unverified.

### Player animation component gaps

Pending native animation check: detach/restore the cached player root or humanoid in a disposable R6/R15 client. Additive charge/sprint/landing state should clear during the gap without retained roll/sprint indicators. Six mocked interruption assertions pass; actual Animator/streaming recovery is unverified. Replacing components with entirely new objects is not covered by this change.

### Calibration during access checks (historical; superseded by calibration-free input)

**Historical calibration-era scenario; not a current setup requirement.** Pending device check: press Calibrate while access is checking or timed out but unresolved. Existing guidance should remain; no calibration begins until eligibility resolves. Retry access and calibrate after success. Two mocked pending-state assertions pass; actual Roblox access timing remains unverified.

### Unconfirmed attack feedback

Pending native/latency check: delay or suppress attack acknowledgement in a disposable test. After the local timeout, the meter should briefly explain “Not confirmed • quiet, then retry”; it must not send sustained pulses before acceptance or bypass the fresh-quiet requirement. A fresh start clears the notice. Two added synthetic controller assertions pass; no real network cause or timing has been verified.

### Delayed acknowledgement ordering

Pending native check: delay attack acknowledgement beyond the client timeout, then deliver the old active state. Verify there are no pulses/new starts while that state is active, no held-voice restart after it ends, and fresh quiet/onset starts a new sequence. Old-sequence state must not acknowledge the newer attempt. Seven synthetic controller assertions cover this ordering locally; they do not demonstrate actual network timing or microphone behavior.

### Muted calibration cleanup (historical; superseded by calibration-free input)

**Historical calibration-era scenario; not a current setup requirement.** Pending native check: with a calibrated microphone, mute and press Calibrate while an attack/capture is active. Check readiness and live power clear immediately, partial calibration/capture stops, and unmute still requires deliberate attack resume. Mocked controller tests cover the pre-Heartbeat state; actual device timing and UI appearance remain untested.

### Destructible tag removal before registration (historical fixture)

Pending native check: add CityDestructible to a valid disposable prop and remove it before deferred registration runs. It must remain absent from the destruction registry and reject damage; explicitly re-adding the tag should register it again. Three mocked scheduler checks pass, but native CollectionService ordering is not yet verified.

### All-tier destruction lifecycle (historical fixture)

Pending native check: test a representative bench, bin, tree, bike, house front, apartment front and tower front just below and at their unlock levels. Verify complete break, preserved navigation, occupied-repair deferral and restoration of the actual authored parts. Local service tests cover all seven configurations using simplified mock geometry and simulated deadlines, not physical city geometry or measured balance.

### NPC final approach to work

Pending native check: observe workers reaching their work surfaces, interrupt the last few studs with dialogue or a scream, and temporarily obstruct the final approach in a disposable place. Check tools align after arrival, old movement does not cancel the reaction, and workers recover normal speed after timeout/interruption. Synthetic route tests pass for these control-flow boundaries; actual navigation and animation alignment remain unverified.

### Calibration countdown (historical; superseded by calibration-free input)

**Historical calibration-era scenario; not a current setup requirement.** Pending visual/device check: each quiet/voice calibration phase should show its own countdown from two seconds, with RESTART SETUP during sampling. Completion or interruption should remove the countdown and restore CALIBRATE MIC. Check status wrapping on narrow phones and that restart really begins the quiet phase. The UI fixture compiled; appearance and real audio timing remain unverified.

### Invalid microphone signal recovery

**Historical calibration-era scenario; not a current setup requirement.** Pending integration check: in a disposable fixture with explicitly injected synthetic meter samples, nonfinite/negative RMS should clear readiness/capture and show unavailable guidance. Valid zero must remain normal silence. Recovery after interrupted calibration must request fresh calibration; verify the automatic controls observe unavailable state and require deliberate resume after a sustained outage. These samples are not real device evidence; real voice recovery still needs eligible-account testing.

Synthetic integration update: actual microphone/gate/controls pass seven outage-to-recovery assertions, including one stop, no silent rearm and fresh quiet after manual resume. The harness orders microphone sampling before each controls frame and supplies fake acknowledgement; native scheduling, server delivery and real-device recovery remain pending.

### Beam cleanup on departure and respawn

Pending native check: disconnect an attacking player while another client watches, then respawn the observing client during nearby attacks. Old beams should clear immediately on the respective player/character event; late updates from departed players should not recreate them. Fresh attacks after respawn should render normally. Existing mocked beam lifecycle checks pass, but Roblox event ordering and appearance remain untested.

Performance sampler validation update: mocked runner tests cover bounded duration/sample count, overlapping-call rejection, retry after an injected Heartbeat error and build identity. No native sample was collected; test-generated intervals must not be reported as measured game performance.

### Audience participant removal

Pending native check: remove the performing busker or detach its root while nearby residents listen. Audience state/applause should end promptly, and removed listeners must not start watching. Restore valid participants and verify normal performance watching later, respecting the existing cooldown. Seven mocked lifecycle checks pass; native animation/streaming behavior remains untested.

### Slightly lower activation threshold: analyzer-to-gate check

Normalized onset changed from .35 to .33; the .25 s hold and existing
off/release/rearm/cooldown rules retain their original settings. The
default adapter maps normalized .33 and .35 to settled RMS about .02181
and .02295, respectively, with a 90 ms smoothing time constant. Those
RMS values are not physical loudness or fixed across microphone gains.
The actual adapter-plus-gate synthetic test verifies .0224 steady input
starts once at .550 s with the new default, not at .35, not Off, and
not after a changed calibration. A 100 ms pulse does not start;
a stronger sustained trace starts at both thresholds.

Physical follow-up: same mic, gain, room and cadence, compare numeric
envelopes and start counts with ordinary speech, short transients, and
a sustained louder signal. Verify no assists/attacks while Off. Avoid
recording or retaining voice audio; synthetic tests are not evidence
that normal speech is safe from false triggers.
