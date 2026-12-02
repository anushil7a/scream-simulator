# Five boss appearances: visible local candidate

## Seagull Siren Captain's split coat

From behind in Stormbreak, the old hem formed one dark panel between the horns and peg leg. Two folded navy tails now open below the waist, with a short brass seam on each. The initial blue version looked detached from the torso in Studio. The selected tails use the torso's Fabric and navy color. Independent review preferred that material at a fixed world heading. The folds are subtle from farther away. [Native comparison from the rear](images/beam-review-2026-12-01/captain-coat.jpg).

The Blender export changes the two tails and adds two seams. The other six actors have identical exports. Both tails attach to the body pose. The Captain uses 361 local parts, up from 343. After one warm-up batch, six batches of twenty scripted Moving poses in desktop Studio gave median costs of 0.989 ms per step before and 1.035 ms after. These are single-run local CPU samples. Physical-device frame time has not been measured.

A moving field view also showed a connected split garment. An older encounter fixture produced 16 synthetic beam updates without changing either health value. That run did not establish impact behavior with the final coat.

A later playtest used the harbor approach and the ordinary phone follow camera. At level 70, 15 server beam updates took the Captain from 1,100 to 918 HP. Standing in Twin Sirens cost the player 47 HP. The old fixture's miss remains unexplained. [Harbor combat and escape checks](PLAYTEST_BACKLOG.md#finding-the-captains-gap-while-aiming)

## Aurelia’s armored boots

In the original field view both ivory greaves ended in plain black rectangular boots. Two Blender studies kept the sole footprint, heel height and ankle overlap. The faceted toe study took 326 local parts for Aurelia, versus 292 before. A sloping gold cap, bronze nose and dark midfoot support on each foot took 300 parts. Independent review preferred the simpler construction at the captured sizes. The gold toe stays visible during a stride and at arena distance, though the sole remains rectangular. [Matched native front, stride and field views](images/beam-review-2026-12-01/aurelia-sabatons.jpg). The foreground actor is the compared rig in these staged poses.

In a separate pass with the normal active rig on the landscape phone Studio profile, a synthetic level-20 beam took Aurelia from 350 to 277 HP and the player from 144 to 122. In 116 rendered frames spanning movement, windup and recovery, all ten boot pieces remained within 0.000083 studs of their initial position relative to their nearest greave piece. All 300 local parts were anchored with collision, touch and query disabled. These counts and poses do not measure physical-device performance.

## Eclipse Conductor's coat and bells

The coat and six bells read nearly black against the Eclipse Shrine. The revised model uses royal violet outer panels, blue-violet sleeves, and gold bell rims and crowns. A brighter Fabric export still lost the coat in shadow. The final export uses non-emissive SmoothPlastic for the tailored panels. In the same 10 by 10 pixel chest patch of the 784 by 360 front capture, median RGB moved from (0, 0, 25) through (3, 4, 35) with brighter Fabric to (43, 29, 142) with the final finish. This measures the captured shrine lighting. [Matched Studio poses and arena views](images/conductor-wardrobe-2026-12-01/native-poses.jpg).

Independent visual review distinguished the violet torso from the trousers at arena distance. Independent export review found changes to appearance fields on 23 authored records, with the same 421 runtime parts and unchanged pose data. All six other exports matched. In a separate local Studio fight, a scripted level-100 gold beam registered 11 updates and lowered Conductor health from 1,570 to 1,333. Physical-device performance, real microphone activation and legibility under other lighting remain open.

November 16, 2026. Addresses the owner's screenshot of the cyan rectangular Metronome, not just a loose mesh export.

## Whispering Metronome's sickle

At arena distance the original cyan blade crossed both shins and looked like a streak on the floor. A Blender study turned the hook outward and joined its gold body to the grip with a ferrule. The selected version uses a tapered, four-section bronze shell and a cyan spine. Its edge remains visible in profile; viewed edge-on, the hook still foreshortens against the leg. The other six exported actors are byte-identical. [Front, oblique, side and field views](images/metronome-sickle-2026-12-01/comparison.jpg).

Native Studio counted 275 parts for the original actor, 403 for the first hook and 326 for the selected version. The selected sickle uses 62 parts and follows the left hand. Eight timed batches of twenty moving pose steps after one warm-up batch yielded median times of 0.370, 0.536 and 0.432 ms per step respectively, with BulkMoveTo in separate local Studio sessions. This measures local posing work. Physical-phone frame time and GPU cost remain open.

In the phone profile, an instrumented level-80 encounter used synthetic microphone power and camera tracking. Eleven gold-beam updates reduced boss health from 265 to 109. The player took 19 damage. An earlier fixed-aim baseline shot missed the moving target. [Player camera during the encounter](images/metronome-sickle-2026-12-01/encounter.mp4). For a closer look the fixture moved the player into melee range and tracked the actor with an observer camera. Across 195 sampled frames, including PendulumSweep and ResonanceKick windup and recovery, maximum relative translation from handle to sickle pieces was 0.000132 studs. Independent visual review found the hook remained associated with the hand in the sampled frames. The low player camera can still be obscured by the player or combat effects. [Close motion view](images/metronome-sickle-2026-12-01/close-motion.mp4).

## Pyro-Tenor Ignis's organ shoulders and flame crest

The original shoulder pipes looked like parallel pins at arena distance. The revised shoulders use angled iron housings, inset musical staffs and three graduated pipes per side. Each mouth has a brass rim and a dark bore. The first shoulder study left the central flame looking detached. A brass socket and fanned orange crest now seat it on the helmet. These changes use the existing arm and flame poses. [Matched front, oblique and field views](images/ignis-review-2026-12-01/ignis-selected-comparison.jpg).

The original model built 269 native parts. The shoulder study built 277, and the first connected crest built 318. The selected model uses 302. It retains the 318-part version's outer flame contour while simplifying the inset and crest faces. Native inspection counted six pipes and twelve lip/bore parts. All 302 parts were anchored with collision, touch and query disabled. The six other boss exports stayed byte-identical.

On the 750 × 381 Studio phone profile, synthetic voice input produced 11 gold beam updates and reduced Ignis from 700 to 462 health. The player took 35 damage. The separate close-range check staged the avatar in the arena center after a real hit and observed both OrganFlames and Backdraft in windup and recovery. Terra cleared the selected silhouette at the captured sizes and saw no detached crest or obstruction of the cyan lanes during the sampled fight. At longer range the individual brass rims remain small. [OrganFlames fight](images/ignis-review-2026-12-01/ignis-organ-selected.mp4) · [Backdraft pose check](images/ignis-review-2026-12-01/ignis-crest-melee-test.mp4).

For a local pose-cost check, each version ran the actual moving pose and BulkMoveTo in eight measured batches of twenty steps after a warm-up batch. Median elapsed time per step was 0.609 ms for 269 parts, 0.438 ms for 318 and 0.535 ms for 302. The nonmonotonic results and separate Studio sessions do not support a speedup claim. Physical-device frame time, real voice transport and multiplayer remain unmeasured.

## Decibel Golem's speaker gauntlets

The original Golem had box forearms, flush speakers and a rectangular striking face. The first Blender revision used 20 additional runtime parts. Terra rejected it at arena distance: the rim improved in close-up, but the hands still read as blocks. The selected revision has a wider upper housing, a recessed dark driver, a narrow wrist, and a thumb crossing into the palm. It uses 310 parts versus the original 292, with nine construction batches for both. The six other bosses and the 58 Golem records outside the forearms and hands matched the source. All 310 visual parts were anchored with collision, touch and query disabled in Studio.

[Four matched Studio views](images/beam-review-2026-12-01/golem-forearms.jpg) show staged idle and Fault Line poses with the production renderer and rig. In a [separate stock-camera fight](images/beam-review-2026-12-01/golem-fault-line.mp4), a synthetic level-30 beam triggered the production encounter. In the 750 × 381 landscape phone profile the boss went from 435 to 425 HP (435 to 423 in the baseline run). Both Fault Lines dealt 26 damage, taking the player from 172 to 146 HP. Both revised fists projected inside the viewport in all 33 sampled attack frames. Terra approved the scoped close-up and raised-arm improvement; the hand silhouette is still subtle at approach distance. The central voice notice overlaps the torso in some frames.

A desktop Studio microbenchmark stepped an additional rig through 120 measured moving poses after 15 warmups. The original median/p95 was 0.397/0.511 ms, compared with 0.434/0.538 ms for the revised rig in one run each. These are local pose-update times, not GPU render time or physical-phone performance. Real touchscreen play and low-end frame time remain open.

## Aurelia’s face, crest and neck armor

The original visor read as a rectangular housing during combat. A narrower visor with angled cheeks made little difference at field distance. The selected Blender model has a warm faceted face, inset eyes, tapered cheeks and a swept blue crest with cyan tips. The first face study left a visible gap behind the jaw. A short dark collar and gold rim connect the rear shell to the cuirass. The six other actors and Aurelia’s shield, trident, greaves and combat anchor retain their previous geometry. [Original visor and face study](images/beam-review-2026-12-01/aurelia-face.jpg) · [Final collar from four views](images/beam-review-2026-12-01/aurelia-gorget.jpg)

The normal Studio client built 292 visual parts for Aurelia, up from 275 before the helmet work. The generator fixture used nine construction batches. Terra reviewed the close, field and rear views and a [native moving encounter](images/beam-review-2026-12-01/aurelia-head-motion.mp4). In the head-tracking sample the maximum relative translation between helmet and collar was under 0.00010 studs across movement, windup and recovery. The beam obscures part of the jaw in some impact frames. The shooter took 22 damage during the level-20 boss trial; boss HP went from 350 to 290. Input was synthetic and there was one Studio player. GPU and physical-device cost of the extra 17 local parts remains unmeasured.

## Aurelia’s articulated greaves, December 1

Aurelia’s broad ivory leg shells merged with the tabard from the front. Forge tapered the dark undersuit toward the boots and added ivory shin ridges, warm edge bevels and inset knee caps. The shoulder armor, shield, trident and boots retain their original geometry. [Matched front and oblique Studio views](images/beam-review-2026-12-01/aurelia-greaves.jpg)

The first Blender study raised native part count from 249 to 315. The selected version builds 275, with the original ankle overlap and left/right pose groups. The six other actors export identically. Terra approved the front and oblique static study; sampled native attack footage showed no gross detachment. The HUD obscured the feet in some frames. A normal local client built the 275-part rig and rendered the windup, impact and recovery. A synthetic level-30 shot reduced Aurelia from 350 to 277 HP while the shooter took 22 damage. The 26 additional native parts have no measured frame-time result.

On the iPhone 17 Pro landscape Studio profile, a controlled shoulder camera showed a broad traveling wave at level 20 and two bright converging strokes at level 30. The client viewport reported 750 × 381. Captured video frames are 784 × 352. Each shot emitted 15 replicated updates. Boss health went 350 → 289 → 215, and each counterattack took 22 player HP. This was a one-player zero-ID place with synthetic voice. Physical touch, microphone, network latency and phone performance remain open. [Phone comparison](images/beam-review-2026-12-01/aurelia-phone-beams.jpg)

## Reference and process

Viewed actual vault BOSS-01 Whispering Metronome, BOSS-03 Decibel Golem, BOSS-04 Pyro-Tenor Ignis, BOSS-06 Leviathan Sub-Bass and approved BOSS-09 Eclipse Conductor images. Read `45 Procedural Blender Assets/Matching a Concept Sheet - Boss Creature Case Study.md`: silhouette first, continuous mass instead of disconnected primitive stacks, compare front silhouettes, keep visual geometry separate from hitboxes. User-requested encounter levels 10/30/50/70/95 retained.

`tools/bosses/fidelity.py` authors original geometry in Blender, saves `build/boss-fidelity/BossFidelity.blend`, renders each model plus front silhouettes and lineup, and exports the same vertices/material palette into `ReplicatedStorage/Shared/BossVisualData.luau`. Coarsened continuous surfaces preserve the large shapes; thin concave flame/blade panels use proper tessellation, not triangle fans crossing the silhouette. This is an original low-poly interpretation, not imported reference-image geometry.

- Metronome: tall tapering brass clock case, inset teal face, rounded brass/teal shoulders, exposed gears, pendulum, waveform panels, cyan sickle.
- Golem: squat stone armor, skull-like face, four ear-speaker cabinets, chest subwoofer, speaker forearms and fists.
- Ignis: narrow armored figure, split orange skirt, pipe shoulders, cyan crest/flames, tuning fork and microphone.
- Leviathan: continuous low-poly coil rising into a horizontal open toothed jaw, sonar throat rings, short forelimbs, fins and coral.
- Conductor: slender split coat, long trousers, gold lapels/fringe, horned crown and exactly six flared bells.

## Actually visible runtime path

`BossService` retains the original combat Core size/position (now invisible) and ring/telegraph rules. It no longer creates the wrong generic six-part figure. Center honors `spec.y or 0` for elevated map homes. World labels gain 260x96 space, still no enemy HP readout.

`BossVisuals.client.luau` discovers streamed `BossEncounters/<id>/Core` anchors every 0.5s. It builds one nearest appearance within 180 studs under local workspace `BossVisual_<id>`. `BossAppearance` maps primitive data directly and continuous Blender triangles to exact thin wedge pairs. No upload, asset ID, private configuration, network request, plugin, Mesh/Image API permission or template is needed. This path is automatically included in normal Rojo places. `StudioBossVisualHarness.luau` is additionally generated for disposable native inspection.

At most one visual is active. Construction yields every 32 parts and generation tokens cancel stale work on replacement, streaming removal, character loss or script destruction. Counts: Metronome261, Golem231, Ignis255, Leviathan450, Conductor444. These are still substantial local instance counts, not mobile-performance approval. Distant bosses are intentionally culled rather than replaced by the rejected cyan box. Source geometry is static; no per-frame animation or per-frame allocations added.

## Evidence and gaps

Actual renderer/controller mocked execution passes 6,264 assertions covering part/physics limits, triangle area preservation, orthonormal wedge bases, cancellation, repeated activation, nearest-only selection and stream-out/respawn/teardown cleanup. Existing boss mechanics tests remain; explicit elevated-anchor/invisible-proxy assertions added. All mechanics, levels, rewards, opt-in gates and health HUD policy remain unchanged.

Blender actual-geometry renders inspected, including lineup and silhouettes. Native Roblox surface orientation, lighting, text fit and real device enter-frame timing still need the separate native smoke pass. Thin wedge surfaces can show seams and differ in shading from Blender. These low-poly silhouettes are materially closer to references but do not reproduce painterly textures, organic sculpt detail, flame motion, coat cloth or rigged animation. Do not describe them as final reference parity or live/published art.

EditableMesh was investigated but deliberately not required: Roblox's official EditableMesh documentation states published-game APIs are disabled by default and need a security toggle; no such setting was changed. Source: https://create.roblox.com/docs/reference/engine/classes/EditableMesh .

Final local gate: 27 pure/synthetic suites, 151 mocked suites, production compilation and all disposable builds passed. No native execution by this worker. Native-ready marker is `GeometryReady=true` with `GeometryPartCount` on each local `BossVisual_<id>`.
