# Beam milestone candidate, November 16

## Level 20 and 30 on phone and Xbox profiles

At baseline `caddf0d`, the iPhone 7 landscape profile used a 667 × 375 viewport and touch input mode. The Xbox One profile used 1920 × 1080 and gamepad input mode. In each pair, the same third-person camera looked slightly across the firing lane, with Aurelia held in position. The default gold beam followed the same aim direction. Samples were matched at 0.20 and 1.00 seconds after the first visible beam frame, within 0.003 seconds across tiers. Both profiles used the full-detail renderer.

An independent reviewer saw the anonymous A shots as a narrow shaft and the B shots as a wide plume with traveling rings on both profiles. A was level 30 and B was level 20. The bright spot on the boss remained visible. The two streams at level 30 can project as a single stroke. These Studio captures used synthetic voice power. The Xbox profile verifies screen layout and input mode. TV viewing distance, physical controller handling and phone frame pacing require hardware. [Phone sustain pair](../images/beam-unlocks-2026-12-02/blind-phone-sustain.jpg) · [Xbox sustain pair](../images/beam-unlocks-2026-12-02/blind-xbox-sustain.jpg)

Centering the reticle on Aurelia exposed a different problem. Both attacks hit, but the phone player's head hid the level-30 streams for nearly the entire shot. The fork now opens near the muzzle and extends to both sides earlier. Its original 24 segments share a muzzle and contact point, use the equipped tint, stay within the original beam width and expand over the existing 120 ms launch interval. The gamepad shoulder camera and touch camera keep their existing behavior.

On the rebuilt Overworld (`77253a05d98d` local rehearsal), the phone replay shows two gold strokes outside the avatar at approximately 0.19, 0.99 and 1.80 seconds. The comparison replay used the measured stock-camera pose, held fixed. The full split was clearer from an oblique angle. On the centered Xbox profile, both strokes were visible beyond the avatar. Directly behind the avatar the tips can resemble short bars. [Matched phone comparison and detail](../images/beam-unlocks-2026-12-02/centered-phone-before-after.jpg) · [Oblique phone view](../images/beam-unlocks-2026-12-02/phone-oblique.jpg)

In a separate encounter with the normal follow camera and active boss movement, the level-30 player crossed about 3.74 studs into a gap while firing. The HUD changed from “Step between lanes” to “Stay in the clear.” The player retained all 172 HP at impact and Aurelia went from 350 to 293 HP during the attack. The reviewer could follow the nearest lane borders and see the beam on both sides of the avatar. Parts of the distant lanes were behind the boss or HUD. This run used synthetic voice power and scripted character movement in the iPhone Studio profile. [Firing during the sidestep](../images/beam-unlocks-2026-12-02/live-phone-sidestep.jpg)

Beam Collection now explains that the automatic beam changes shape every ten levels and equipping a sound changes the audio. Its legacy burst mode explains the equipped visual effect separately. The updated automatic help card fitted on the iPhone 7 and Xbox One profiles. [Phone collection](../images/beam-unlocks-2026-12-02/collection-phone.jpg)

## Galactic Singularity at level 100

The owner's BEAM-10 concept covers levels 90–100 with braided strands along the shaft. In the game, level 90 retains its angular lightning. At 100, two oppositely wound rails rotate and taper back into the shot. Both use the equipped tint; base shots are gold. They reuse the 36 existing lightning segments. Quiet, far and crowded views keep their previous presentation.

In a blind Studio comparison, the reviewer grouped A/D as the crossing rails and B/C as the angular strands in both views. The two samples per tier used the same geometry, camera and beam ages (0.55 and 1.80 seconds). The difference was clearest in profile. The firing view compresses the rails into a bright central shape. [Profile comparison](../images/beam-review-2026-12-01/helix-blind-profile.jpg) · [Firing view](../images/beam-review-2026-12-01/helix-blind-firing.jpg).

In the 750 × 381 Studio landscape profile, two local client/server encounters tracked the moving Golem with a fixture camera. Synthetic mic input produced 11 gold beam updates at each tier. Level 90 dealt 201 damage and the successful level-100 repeat dealt 235. The player took 26 in both. One preceding level-100 trial still reported active at the fixture's 0.30-second stop check; a later read was inactive. On the repeat the replicated active interval was 2.67 seconds and the fixture observed the end event. This test does not establish human microphone latency. The boss silhouette and crossing warning strip remained visible; the chest motif was subtle. [Level 90 fight](../images/beam-review-2026-12-01/helix-boss-90.mp4) · [Level 100 fight](../images/beam-review-2026-12-01/helix-boss-100.mp4).

Both camera angles retained all projected rail endpoints in 30/30 sampled ages. A renderer-only Studio test changed the same rig between Violet, Mint and Gold; both rails matched the authored blends to within one 8-bit channel step. The mocked warm full-detail frame measured 9 color blends against the existing ceiling of 10. No device frame-time, entitlement purchase, multiplayer or physical-phone claim follows from these checks. Test whether players recognize the capstone while moving their own camera.

### Gold beams in motion on the phone emulator, December 8

Could a reviewer tell the two highest tiers apart after the lightning update? In a 666 × 374 local Studio renderer fixture, A and B used the production gold tint and their normal widths. The emitter swept across the same target with the firing and oblique cameras. The first rehearsal loaded the test scenery at the origin and a wall hid most of the shot. The recorded comparison uses corrected fixture positions and a visible target plate. The renderer, style and combat-stat sources match the game candidate.

Before seeing the level mapping, the reviewer identified A as the broader beam with round wrapping strands and B as the beam with angular gold bends. A was level 100 and B was level 90. The oblique view exposed the bends more clearly. In the firing view both cores were bright and much of the target face disappeared in the endpoint glow. The nearby environment and target perimeter still gave the reviewer a reference. Confidence in recognizing the two during play was limited.

Each of the four native recordings contains 56 or 57 frames. The comparison pairs the nearest captured samples at 15 fps, within 37 ms of the requested age. This was a scripted renderer test. Have players identify the two tiers during a moving duel on a phone, with HUD and combat effects present, before changing the capstone. [Watch both angles together](../images/beam-tiers-2026-12-08/gold-beams-in-motion.webm) / [Compare still frames](../images/beam-tiers-2026-12-08/comparison.jpg)

### Quiet-stop timing follow-up

Five fresh zero-ID Studio client/server sessions repeated the original level-100 Golem encounter on the phone profile at commit `39c8c996`. The local fixture timestamped synthetic silence, the actual outbound Stop, receipt in the production handler, authoritative end reason, and client observation on the same server-time clock. Each fight recorded 11 beam updates, a confirmed hit and an explicit server end reason of `stop`. Elapsed milliseconds from setting synthetic power to zero were:

| Run | Client sent Stop | Server ended | Client saw inactive |
|---|---:|---:|---:|
| 1 | 183 | 216 | 250 |
| 2 | 152 | 183 | 218 |
| 3 | 216 | 249 | 284 |
| 4 | 167 | 201 | 234 |
| 5 | 167 | 200 | 234 |

All five were inactive at the fixture's 300–317 ms observation. This did not reproduce the earlier late observation or establish its cause. The gate counts 0.20 seconds of sampled quiet; its threshold is separate from server receipt and client replication. Use the server end reason and the existing explicit-stop-before-timeout transport fixture when investigating a recurrence. Physical microphone decay and internet latency still need device testing.

## Boss contact and the combat HUD

On a non-touch HUD with at least 1000 × 640 usable pixels, boss guidance moves above the health panel. NPC and player targets retain the regular aim layout. On shorter windows the ordinary placement leaves room for a long notification. Combat Stats, when enabled, places its damage and recap card beside the boss card and yields the space if higher-priority controls occupy it.

Before the companion placement, enabling Combat Stats in Settings produced a 6,000-square-pixel overlap during a live local fight. On the final HD 720 profile (1279 × 662 usable HUD), the boss card began at (14, 506), its size was 310 × 40, and the optional 150 × 44 card began at (332, 504). Both remained visible with zero overlap on 908 sampled active-damage frames and 301 recap frames. The recap displayed 59 total damage. The independent reviewer could see the contact point and read both cards. Some near-floor space is still behind the lower HUD. The trident can overlap the world nameplate in this camera view.

[HD 720 with Combat Stats enabled](../images/beam-review-2026-12-01/anthem-card-stats-final.jpg) · [iPhone landscape profile](../images/beam-review-2026-12-01/anthem-card-phone.jpg)

The iPhone 17 Pro profile retained its top guidance card and displayed the warning and hit number. The Xbox One resolution profile exercised the wide layout with keyboard/mouse input. The phone and Xbox checks preceded the stats companion change. Physical touch, controller use and human voice remain separate test gates.

## Aurelia's ranged warning on pale paving

Aurelia's three Anthem lanes now use the dark bronze border from her trident thrust. The fill remains gold. In this [matched Studio comparison](../images/beam-review-2026-12-01/anthem-lanes-comparison.jpg), the same cloned server warning is shown on the original floor, from a fixed camera, with the former edge color on the left and bronze on the right.

A separate [live encounter frame](../images/beam-review-2026-12-01/anthem-bronze-live-frame.jpg) shows the production warning during a level-20 beam. The server emitted three gold hazards and twelve bronze edges. The sampled windup lasted 1.88 seconds and the counterattack dealt 22 damage. The reviewer could distinguish the gaps during the shot. A functional fixture checks the committed shapes, fill, borders and physical properties; restoring the pale border fails the ranged case. This evidence covers one desktop Studio camera and synthetic power.

## Aurelia combat visibility and free aim

In the zero-ID City fixture a level-20 shooter stood at X/Z (-330, 143), with the crosshair centered on Aurelia's torso. At a camera offset of (15, 3, 1) from the head the solid-world ray continued into the sky. The ray from the muzzle toward that point passed 11.84 studs from the boss core. Ten replicated beam updates left her at 350 HP, while moving the camera behind the shooter allowed damage. [Original oblique shot](../images/beam-review-2026-12-01/aurelia-oblique-before.jpg)

Free aim now uses a point along the same camera ray inside the first living boss torso it intersects before solid cover or a training head. The server still measures the shot from the shooter and applies the encounter rules. Regression checks cover near cover, a nearer trainer, off-body aim, overlapping boxes in reverse order, equal entry depths and a camera inside the box.

On the final client, the same oblique shot reduced Aurelia from 350 to 290 HP at level 20, then from 290 to 214 at level 30. In the level-20 recording the sampled server state entered Windup at 0.78 s and Recovery at 2.65 s. The shooter took 22 damage. For the cover control a collidable wall stood between the muzzle and boss. Fifteen more replicated beam updates left the restored boss at 350 HP. This was one Studio player, synthetic microphone power 0.65, a controlled camera and transient levels. No real microphone or network-quality claim follows from the fixture.

[Level 20 encounter](../images/beam-review-2026-12-01/aurelia-20-final.mp4) · [Level 30 encounter](../images/beam-review-2026-12-01/aurelia-30-final.mp4)

The independent reviewer could see the parallel warning lanes and their text instruction at full resolution. The pale edges blend with the arena and the beam, the target card covers the precise hit point, and the two early wave patterns overlap from this angle. Prioritize separation of the warning edges from the ground and repeat the comparison on constrained screens.

## Level 30 from the firing player’s camera

In the local zero-ID Studio encounter, level 20 and the original level 30 both project as bright loops against Aurelia at ordinary third-person aim. A three-prong version was hard to distinguish behind the player. Solid rails and then tapered interrupted wedges read as mechanical fragments in oblique views. Replacing them with open luminous wavefronts improved the oblique silhouette, but the player-facing view still collapsed around the bright center. Terra rejected all four candidates for this milestone. None qualified for integration.

The wedge trial reduced Aurelia from 350 to 277 HP. The open wavefront trial reduced her from 350 to 276 HP from the stock camera and from 350 to 278 HP obliquely. Each stock trial recorded 15 beam updates, one end event and 22 damage to the shooter. These one-player Studio captures used synthetic power 0.65, temporary level 30 and no persistent data. They establish that a working attack can still fail its visual acceptance test. Local evidence: `build/visual-audit/lance-stock-30-{C,D}.mp4`, `lance-side-30-D.mp4`, `stock-D-crops.jpg` and `lance-matched-C-sheet.jpg`.

The selected level-30 profile replaces the bright central shaft with two tapered streams and a faint alignment tracer. They leave a central gap and converge at one contact point. The stock shot reduced Aurelia from 350 to 277 HP on 15 replicated updates with one end event, while her attack dealt 22 damage. The oblique shot reduced her from 277 to 202 HP. The longer stock-camera trials showed the beam and no confirmed hit.

The [six stock-camera examples](../images/beam-review-2026-12-01/sonic-fork-stock-comparison.jpg) include wide views and crops. Read left to right: 30/20/20 above, 30/20/30 below. The shots used three player positions (Z = 138, 143, 156), with varying boss poses and warning times. A separate reviewer classified all six numbered frames by silhouette from pixels. Terra initially misassigned four file IDs, then confirmed the broad loop versus narrow shaft from the individually named originals. Her corrected assessment was unblinded. In the most foreshortened views both streams can appear as one narrow stroke. The distinction is between a broad traveling loop and a narrower channel during normal desktop aim. [Full stock-camera recording](../images/beam-review-2026-12-01/sonic-fork-stock.mp4)

The aggregate check passed 29 pure/synthetic and 169 mocked-service suites, production compilation and disposable builds. Focused numeric coverage includes common endpoints and equipped tint, template parking and restoration, conservative detail modes and the bounded renderer pool. Device performance, real voice and network behavior remain unmeasured here.

## December 1 early unlock correction

At this earlier checkpoint the starter beam had a gold body at full detail. Levels 10, 20 and 30 carried one, two and three traveling open waves. Compare the five rows (levels 1 through 40) on pale and dark surfaces in the [baseline](../images/beam-review-2026-12-01/early-family-baseline.jpg), [revised frame](../images/beam-review-2026-12-01/early-family-D.jpg) and [native motion capture](../images/beam-review-2026-12-01/early-family-D-motion.mp4).

On this Studio client, enabling only the failed FireBeam slash texture reproduced the opaque squares. Removing it from each runtime clone cleared the squares while preserving the fine helix. The gallery contained zero failed and six healthy slash beams in Workspace. ReplicatedStorage retained three of each. The independent static review accepted this correction and the early unlock distinction on both gallery surfaces. [Texture isolation frames](../images/beam-review-2026-12-01/fire-compare.jpg)

The [City gameplay recording](../images/beam-review-2026-12-01/early-gameplay.mp4) shows levels 1 and 10 above levels 20 and 30, all at the same side camera and aim. A zero-ID Studio session injected power 0/.65, used the ordinary Beams button and ran the production attack and replicated-effect paths. The four shots produced four server starts, 63 pulses, four stops and 40 client beam updates across the expected four levels. From behind the avatar the level-10 wave reads as a halo. From the side the starter and wave family are distinct, but pale paving reduces contrast and the sign post obscures the endpoint. The visual reviewer could not reliably distinguish levels 20 and 30 in the reduced gameplay frames. Next compare full-resolution unoccluded shots against a boss telegraph and on mobile. Physical microphone, hardware performance and multiplayer remain open.

Independent functional review cleared clone isolation, wave phase, distance and crowd fallbacks. The milestone rendering fixture passed 8,682 assertions and 38 negative controls. One packet test still assumed every wave had ten segments. Using the authored segment count retained the independent packet-level width and length checks; 495 assertions passed. The final local run passed 29 pure/synthetic suites, 169 mocked suites, 99 production compiles and Rojo review builds. Renderer SHA-256 was `5d5d66e7a63a68043ad94eee9bde2713b9652f87ee2804a61d7429b20eeea80d`.

## December 1 current-renderer comparison

[Native motion clip](../images/beam-review-2026-12-01/base-gold-motion.mp4) · [All milestone frames](../images/beam-review-2026-12-01/base-gold-milestones.jpg)

A disposable Studio client rendered levels 1, 10, 20, through 100 for 1.6 seconds each. The fixture mounted the three packaged templates and the production renderer (SHA-256 `433010abfb017aa4d34572c5320d426282d1614fdb1ca0e97d852649e6d03ed8`). Both rows used base Gold (255,203,99), a 46-stud length and a width of 4.5, on pale concrete and dark backing. Holding those dimensions constant isolates cosmetic changes. This exercise used scripted rendering without a microphone, attack input, character animation or damage.

Terra reviewed the motion and the approved charging and sonic-lance concept images. Levels 1–30 read as similar pale rods at this camera distance. Filaments become more visible from 40, while later tiers share a zigzag outline. Test a distinguishing shape at the first unlock, compare it in motion on both backgrounds, and check it again beside the caster in gameplay. The charging concept is reserved for a special attack. Base Gold and existing color entitlements still apply.

## Reference and runtime diagnosis

Read the actual Sameer-PC vault `82 Scream Simulator Research/notes/beam-style-progression.md`, selected `roblox-vfx/LOCAL.md` and `SKILL.md`, and viewed actual `Concepts/VFX/VFX-01_Charging_Beam_Overdrive.jpg` and `VFX-02_Lightning_Dash_Warp.jpg` pixels. VFX-01 contributes elongated sweeping ribbons and sparse bright sparks; VFX-02 contributes angular electric filaments. The user's latest no-spheres instruction overrides the hand-charge ball in VFX-01. The existing Hollow Purple XML retains only the central violet demonstration, not adjacent Amplified/Reversal examples. No asset acquisition, upload, harvesting or new texture dependencies.

The production automatic-voice path is server `sustainedContext` (profile level), `SustainedAttackAdapter` (captured intent level), `Bootstrap.stepSustained` (SustainedBeam packet to nearby observers), Client event handler (attackLevel), `SustainedBeams.Update`, then `BeamVisuals.Update/Animate`. Equipped audio-style level does not choose visual progression. Previously native `Animate` hid **every** pooled decoration after generating it; native packs only changed families at 40 and 80. Thus decade geometry tested by mock-only paths was invisible in the actual native path.

## Candidate

Native templates and fallback geometry now share every-ten-level cosmetic width growth. Width ratios for L1,10,...100: **1, 1.22, 1.46, 1.72, 2, 2.30, 2.62, 2.96, 3.32, 3.70, 4.10**. Native widest enabled ribbon is normalized from actual source widths to `gameplayWidth * .6 * ratio`, so switching families does not shrink a milestone. This is presentation only; damage, hitbox, packet dimensions, range and timings are unchanged.

Visible jagged lightning strands by milestone: **0,1,1,1,2,2,2,3,3,3,3**. Corona strokes: **0,0,2,4,4,6,8,8,10,12,16**. One open collar becomes two at 70; high violet tiers use star contours. Width, winding and/or counts change at every milestone, including 100. Native pooled decoration is no longer hidden by template availability.

All spherical Part draws and dormant native sphere-sync code are removed. The near muzzle is a thin axial streak; the endpoint is a thin termination lens, including quiet/far views. Imported mesh bulbs are hidden; endpoint ParticleEmitters are disabled. Only existing column emitters can run, with aggregate per-rig rate capped at 60/sec (Hollow's existing 48/sec cap remains lower). No camera/light flashes added.

Observer game reduced effects, rig reduced effects and OS Reduce Motion all disable pooled dynamic decorations and template particle motion. Far LOD also stays static. Quiet width retains a modest milestone signature `1 + .18*(ratio-1)`, normalized among enabled core ribbons. Texture scrolling stops, particles clear/disable, then normal behavior restores without rebuilding the rig. The existing contact presentation is not enlarged with cosmetic width.

## Tests and limits

- `beam_milestone_native.py`: 6,275 actual builder/sync/manager assertions using Instance-tree doubles across all 11 milestones, gameplay widths 1/7, local/remote IDs, all template families, reduced/OS/far transitions and restoration. Four negative controls reproduce hidden native decorations, lost width scaling, ignored OS reduction and scrolling quiet textures. These are structural API doubles, **not Studio, GPU, asset-load or real voice proof**.
- Actual Client event-slice test: 305 checks plus 15 negative controls, all milestone levels/local and remote IDs, with audioStyleId held TinyAah; original gameplay width/range retained.
- Existing pool composition: 117,904 checks and seven controls, 512 peak created/destroyed; saturation native path regression retained.
- Contact: 110,035 checks and 20 controls. High-tier hierarchy/contact: 102,333 checks and 14 controls. Their frozen visual baselines intentionally advance to production commit `760b257` because spheres and old milestone profiles are no longer desired. Contact values/authority do not change.
- Silhouette: 818 checks/seven controls; tier geometry: 5,243 checks/seven controls.
- `verify_local.py --build`: **27 pure/synthetic suites, 150 mocked-service suites, production compilation and disposable builds passed**. New native milestone test additionally passes separately; integration owner registers it in the shared aggregate gate.

Pool remains 512 total and at most 77 regular geometry parts for one near high-level rig. Source template objects remain outside this legacy pool, as before; no claim that 512 bounds all render resources. Template instance counts do not grow per milestone. No physical-phone or overlap GPU measurement performed.

Native evaluation remains required at matched camera/lighting, start/mid/end and overlapping attacks: widest decorative glow must not be mistaken for damage width, violet must not bleach to white, actual asset loading must work, spheres must remain absent and hit cues readable. Existing template texture permissions/provenance remain unresolved from prior review. No Studio session, desktop UI, GitHub push or Roblox publication was performed by this track. Root owns aggregate registration/roadmap/native review integration.
