# Owner playtest batches — November 11, 2026

## Timber pier swim exits and Chronos lower shore · December 17, 2026

Local pair dc9baeac017c. Roll back to 59c782b / 1789ab4ac9b3. The pier now has a bell canopy, a coffee inlay at the existing delivery prompt, a continuous deck around the end piling and three sloping water exits. Both map views show the route and its branches. No changes to payouts, interaction distance or quest logic.

- In local Studio Play, swim from (158,558) south toward Z 604, from (74,658) north toward Z 616 and from (226,610) west toward X 190. Previously the avatar passed underneath the deck on the first leg and stalled at the other two edges. With scripted movement all three entered Swimming and reached Y 3.9 without jumping. At (196.25,610) the old gap dropped the avatar into the sea. Now it stands on the join.
- On pier build 111dcecf642f the Tideglass and training paths were walkable. A temporary player talked to Pau through the client remote and accepted Coffee on the Coast. The first synthetic F press at the café left progress unchanged. The second assigned the timber pier. After repositioning to (−220,547), the avatar walked the bend and full cross-deck in 28.7 seconds. F at the inlay advanced the server progress from 0 to 1. No claim. Verify prompt readability, timing and the full café trip with real controls.
- Run staging/master-overworld/check_signal_pier.luau on the local Play server. Its 660 surface and map samples passed. A roaming apprentice can interrupt floor rays at (154,637), reproduced by moving it there. The static probe now excludes residents and passes with the apprentice in place. Raising the east ramp, disabling outer ramp or join collision, blocking delivery, disabling prompt range and moving the map entrance each failed the expected assertion. The running minimap and a full map constructed on the client matched 40 road footprints each on desktop and simulated phone.
- The original Chronos frontage check failed on both the previous pair and the first pier build at X −546, Z −340. Rock rose over the lower shelf. The final shore eases below the walkway and clears the original sweeps, 63 lower and 57 upper floor checks and two-way pathfinding. The avatar walked the outer lane both ways without jumping. West shore and pier beach also passed 777 and 941 samples respectively.
- Independent source and visual rechecks passed. The pier adds 79 anchored parts, 18 collidable. From (76,10,604) looking at (198,8,611), Studio Galaxy A06 simulation at quality 1 measured 139565 triangles / 239 draw calls before and 141729 / 241 after. Check touch controls, actual phone frame time and streaming with multiple players. Studio reported a Compatibility to Voxel lighting migration when opening local test copies. Check lighting again on the target build before release.

## Stormbreak · Inside the long pier · December 17, 2026

Local pair 1789ab4ac9b3, rollback 8f7e40a / c584298bc19c. The east beach has a beached outrigger and the west beach has a lifeguard lookout with a walkable ramp. Neither grants an interaction. The new shoreline follows the island shelves, buries the exposed slab corners and leaves the dock channel open. After review the planter moved back to the palm group, the sand met the shorter shelf at each corner and the shrouds cleared the sails. Independent source and visual rechecks passed.

- Before, both swim returns stopped at Z 510.6. In the final Studio Play build the old starts (80,535) and (200,521) are dry. Both walks passed. Starting instead in water at Z 578, the avatar entered Swimming and reached land without jumping at X 80, 200, −162, 308, −60 and 270. The lookout ramp worked both ways. Scripted walks along DockMain and DockCross reached X 179 at Z 610 with no jumps, split at X −80. Delivery rewards were not tested.
- In a temporary zero-ID profile, client Talk and AcceptQuest requests near Mar unlocked Leave Only Footprints. The first synthetic F press immediately after repositioning next to Bottle1 left progress at zero. Approaching on foot from Z 439 and holding F worked at each of the six bottles. Server state advanced 1 through 6 with six distinct IDs. No claim or persistent write. Check prompt visibility and timing with real controls.
- Run staging/master-overworld/check_pier_beach.luau on a local Play server. 941 ground samples across 17 transects passed, plus entrance, channel, prompt, ramp and dock checks. Raising the ramp, moving a mast to block either access route, disabling prompt range and removing keel collision each failed the intended check. Removing or shifting the terrain write failed the pair test. Nine neighboring native probes including the cove, west shore and Stormbreak approach passed.
- Simulated Galaxy A06 landscape, quality 1, from (123,8,444) toward (186,8,477) in daylight measured 126870 triangles / 199 draws before and 127122 / 232 after. The boat and stand add 182 anchored parts. Check draw cost, streaming, touch and frame time on a physical device.

Next inspect the bare end of the timber pier. DockCross ends at X 195, but DockPile12 begins at X 197.5. Review whether that gap is intentional, keep the delivery point and adjacent side platform accessible, and check recovery from the water on both sides.

## Coastal palm crowns · December 17, 2026

Local pair c584298bc19c. Rollback 7799ca9, pair dfc838794641. The original crown was the largest source of added geometry in the west bridge view. A looked star-shaped. B restored the curve and split the tips, but the reviewer flagged a crowded center. The final bake keeps split tips on the lower layer only, varies leaf droop and brings both layers to the same collar. See [asset source and rebuild](ASSET_INVENTORY.md#nexus-and-stormbreak-coastal-palms). Lune warned about a terrain property while reading the temporary place. Only the crown was exported. Its two unions and zero scripts passed inspection and the actual built place passed Studio recheck.

In local Studio Play, place the avatar at X −531, Z −26 and face from (−526,8,87) to (−531,8,−5) on Galaxy A06 simulation, landscape, quality 1. Compare three-sample medians with and without the seven Strand palm Fronds models on the client. Restore them between trials.

| Build | Full triangles | Crowns hidden | Difference | Draws full / hidden |
| --- | ---: | ---: | ---: | ---: |
| Previous | 278710 | 244352 | 34358 | 292 / 290 |
| Final | 252124 | 244346 | 7778 | 292 / 290 |

Restoring crowns returned medians of 278710 and 252130. These measurements describe a camera view, not device FPS. Independent visual and source reviews passed. Native civic checks covered six harbor trees, four by the shade court and seven by the west bridge. Removing a layer, enabling queries, hiding a layer and moving a crown each failed, then restoration passed. Eight scripted walking legs passed with zero jumps on the west walk, deck, shade court approach and coast road. The west shore, Stormbreak approach and storefront probes passed.

Next investigate the sparse waterline facing the long dock. In this build an avatar swimming from X/Z (80,535) toward (80,497) and (200,521) toward (200,490) stopped both times at Z 510.6, Y −2.7. Inspect the adjoining shelves and keep the dock, road, collectibles, court and lighthouse routes clear. Retest both returns. Physical frame time and hosted streaming remain open.

## West shore · Nexus bridge and chime deck - December 17, 2026

Local pair dfc838794641. Rollback 52d9cff. Take the west bridge down from Nexus, then turn seaward onto the timber crossing. The deck is a lookout with decorative chimes. Follow the palms north along the bridge for the beach. Both maps show the new paths.

Before, a walking avatar returning from (−556, 8) in X/Z stopped at X −550.5 against a three-stud step. The new sand slope covers the exposed cliff corners. The first review found that the pipes disappeared from the approach and the deck sides needed rails. B adds a second row and rails with a 14-stud entrance. Independent code and image reviews passed on recheck.

- Local Studio Play, zero IDs and temporary profiles. Ten scripted walking legs passed with zero jumps, including the original return, both directions on the gangway, the bridge descent and a return from shallow water. All 98 side rays hit a rail, return, mast or fender.
- Run staging/master-overworld/check_west_shore.luau on the local Play server. It passed 777 ground samples, passage sweeps, rail checks, ten pairs of coast and ocean samples and seven palms. Raising the gangway, moving a rail, blocking the route with a mast, lifting a trunk and crossing the path with a rail each failed the intended check. Both Stormbreak checks, civic trees, storefronts, colosseum, Meridian, Titan gallery and rookie court passed.
- The pair test initially expected just Stormbreak. It now checks both shoreline volumes and their order relative to the ocean and ridges. Removing either write in a temporary copy failed the check.
- Desktop and Galaxy A06 simulation each matched 30 roads on the running minimap and a constructed full map. From (−526,8,87) facing down the walk at graphics 1, the simulated view measured 273576–273594 triangles and 288 draws. Temporarily hiding the seven palms reduced this to 236594–236604 and 285. Restoration measured 273562–273570 and 288. Check frame times and streaming along the bridge on physical mobile hardware before release.

## Anthem walk · Nexus to the west gate - December 17, 2026

Local pair 0464a3cb9ebf, rollback aa9266e. From the waterfall take the jade-edged walk under the West Gate sign, turn left along the bridge and continue around its foot. The return sign points to the two Nexus ramps. The east foot now has 15 studs beside the garden wall. A walk at X −257 formerly stopped at Z −71.4 against the parapet. At the west fork, a striped bandstand with brass organ pipes and benches marks the turn. It is scenery. No new interaction or music.

A had a planter touching the stage and a confusing fork. B added signs but one tree blocked the view and a rail projected into the turn. C cleared both. In Studio, 21 scripted walking legs including both slopes, the north entry and both west gate directions passed without jumps. D kept the routes and replaced six shrubs with the listening garden's leaf fans. Independent code and visual reviews passed after recheck. D also passed the east climb, west descent, gate and stage walks. Server checks covered six roads both ways, 54 grade samples, planting and 534 slope samples. Moving pavement, blocking a turn, overlapping a bed, lifting a bed or detaching a leaf each failed the intended check. Colosseum, civic trees, rookie court, Meridian entry and Titan gallery probes passed.

Desktop and Galaxy A06 simulation matched 27 roads on the running minimap and a constructed full map. On the Galaxy profile looking from (−386,11,−41) toward (−474,10,−10), temporarily removing all six groves reduced triangles/draws from 143822/218 to 107474/209 in C and 108906/215 to 88290/209 in D. Restoring them restored the counts. Compare the within-session differences because the background varied. No hardware FPS claim.

Full build passed 29 pure/synthetic and 177 mocked suites, 100 production compiles and local builds. Current minimap passed 17 negative controls. Running compact_city_map.py directly used the wrong boss catalog. Its intended preserved_compact.py runner passed all 11 historical suites against archived sources. Local evidence in build/AnthemWalk-0464a3cb9ebf.

Next test whether first-time players can follow the small Nexus sign on a phone, distinguish the decorative pavilion from a shop, and reach the beach. The waterline view looking north from (−526,8,87) shows a long empty brown strip beside the ramp. Prioritize its shoreline while keeping the walk open. Physical devices, hosted travel, real voice and multiplayer remain open.

## HUD · Boss names near the top edge - December 17, 2026

Overworld, local pair 4ce274a1d079, rollback 1b73547. At camera (-342,21,72) facing (-329,6,109), Aurelia's 66px display had just 21px above its bottom anchor. Only the gold strip showed. On the iPad profile facing (-324,6,109) the first line was cut. The local plate now drops just enough to clear the top by 4px, up to half the projected gap to the boss core. The original position returns as the camera levels out. Native walls still obscure the plate. When the boss is partly out of frame, the cap lets the label leave the screen. Side edges and every animated crest position remain unchecked.

Studio 0.751.0.7511587, disposable Play. Matched desktop and iPad angles showed the full name and HP. Also inspected iPhone 13, Galaxy A06 and Xbox profiles. Two scripted 65-sample pitch sweeps (desktop and iPhone) exercised adjustment, restoration and the cap. On the phone the aimed HUD replaced the plate. Temporary level 21 TestBeam reduced Aurelia from 350 to 333 HP. Three warning lanes appeared and player HP fell from 146 to 124. Independent code and visual reviews passed for the sampled views. Check moving cameras and the upper silhouette on physical devices, especially other bosses.

The new regression failed before the fix. Afterward 501 mocked assertions and 11 negative controls passed in health_bar_presentation.py. Target, free aim and pose checks passed with 118, 22 and 61 controls. Full build passed 29 pure/synthetic suites, 177 mocked suites and 100 production compiles. Local screenshots and verification report in build/Plates-4ce274a1d079. No live saves, voice, multiplayer or device performance validation.

## HUD · Keep phone boss fights readable - December 17, 2026

High priority, shared Overworld client. Local pair 942bf38d0c04, rollback 16bc09d. On iPhone 13 the 351px notice started at (264,66) across Aurelia. A moved it left but compact navigation pushed the boss readout into player health. B restored the upper inset, yet Galaxy A06 still used the short fallback. C selects the lane on ring entry before target placement, including the first frame after a compact guide. The existing timed quest or guide button moves into the header. Ordinary notices sit below health on touch viewports 640–899 wide and 280–539 high in the ring. Talk, travel, menu and very short viewport exceptions retain their separate handling.

Studio, temporary level 21 and synthetic input. In C the iPhone 13 notice began at (14,158), with 35px to the joystick. Aimed capture shows the top name, attack and 332/350 HP with three lanes. The player took 22 damage. On Galaxy A06 the 36px notice ended 5px above the stick. Studio wheel input scrolled a long test notice to 47 of 47 and the next notice appeared. Guide and Clear worked with simulated clicks. Leaving restored the full guide. Also inspected synthetic arrival notices on iPhone 11, 17 Pro, iPad 10, desktop and Xbox profiles. Independent code and aimed visual reviews passed. No frame-rate claim.

Full build passed 29 pure/synthetic suites, 177 mocked suites and 100 production compiles. The optional HUD mutation still matched the old width expression. Retargeted only that test and reran all 45 of its negative controls successfully. Focused negative controls also passed for notices (95), navigation (96), zone/map (35), target (118) and beam contact (84). Evidence under build/Hud-942bf38d0c04.

Check scrolling while moving on physical phones, controller navigation and two-player voice combat separately. No live saves or travel tested.

## Aurelia Colosseum - December 17, 2026

Local pair 24afc8fb8cc0, rollback 42b0372. Follow the terrace south through the north arch, enter from the west, or take the marked coastal lane toward Titan. Before this change the character stopped at Z -3.58 north, X -453.58 west and slid to (-416.43,185.32) along the diagonal bank. Server sweeps hit ArenaTier34, ArenaTier36 and ArenaTier07. The raised garden approach stays open. The four cover colliders, encounter rules and PvP zones are unchanged.

The first build stopped at the absent garden-side crown. The two open sides now skip banners. After visual critique the west crosspiece ends at the jambs and the diagonal paving follows the 12-stud lane. Independent code and captured-view reviews passed. In a disposable Studio run, scripted round trips without jumping took 12.98s north, 13.17s west and 17.08s along the coast. The server probe check_anthem_colosseum.luau checked 9-stud headroom, 50 grounded seat sections, four cover rays and 42 markers. Obstructing each entrance, burying the boundary, floating a seat and disabling a cover collider each failed the check. All passed after restoration. Titan gallery, Meridian entry, storefront and rookie court probes passed.

At level 21 the isolated Test Beam hit Aurelia (350 to 336 HP). Standing in one of the three gold lanes cost 22 HP. The earlier diagnostic sent a unit direction instead of a world aim point and missed. Desktop and simulated iPhone 13 both showed all three lanes. The phone test notice covered part of the boss and the hint strip crowded the buttons at this camera angle. Local verification passed 29 pure/synthetic and 177 mocked suites, 100 production compiles and builds. Staged arena checks and their negative controls passed.

Automatic Studio samples varied by view. At the north entrance the original 99,606 triangles / 363 draws rose to 166,950–167,036 / 439 with the open view. At floor level 143,694–143,760 / 373 became 102,424–102,658 / 293. These are brief scene samples. Check moving-camera performance on a low-end phone, controller steering and first-time navigation from the boulevard. Real speech, two players, hosted travel and saves remain open.

## Nexus cascade terrace - December 17, 2026

Local pair 66c69eb068ce, rollback a0198d1. The shop walk ended in open limestone at both ends and the former west stands faced a 32-stud wall. Follow the exchange alley south to (-341,32,-86). The covered deck links two 66-stud runs down to the lower court. The main walk now reaches the flower beds and Beach turn to the west and bends around the cut above the Garden descent to the east. No PvP or quest changes.

Terra flagged the dead-end paving and slab-like water in A. B marks both descents with a T and chevrons, adds six planted beds and breaks up the sheets with moving streaks and foam. Sol approved the code and Terra approved the revised views including simulated phone. A warm automatic Studio sample at (-383,11,-31) looking toward (-346,22,-100) went from 100,618–100,626 triangles and 278 draws to 109,320–109,330 and 277. Earlier B samples reached 191,920 and 480. Six emitters have a combined rate of 63/s. Check on low-end hardware. The 112-part atomic model remained present on the client during a short trip to (300,4,412), so eviction and reload remain unverified.

In local Studio the character walked both slopes both ways in 24.43 seconds and reached both existing descents in separate walks, 14 legs total with zero jumps. The server checked 534 grade samples and 90 paving points. Lowering one ramp, widening paint, lifting a bed or extending droplet lifetime each failed the expected check. All passed after restoration. Meridian entry, civic trees, rookie court and storefront probes passed. The live local minimap and a constructed full map matched all 19 road rectangles on desktop and simulated iPhone 13. Local verification passed 29 pure/synthetic suites, 177 mocked suites, 100 compiles and builds.

Next inspect the former western stands from the new overlook and the bare lower apron. Ask a first-time player to find both exits and the beach without instructions. Still check controller and physical phone steering, map readability and low graphics.

## Nexus south promenade - December 17, 2026

Local pair 63a595bb233e, rollback ff2e1dd. Behind the shops, blank walls and open canopy gaps faced a bare plateau. The counters still open north. Follow the brick walk east from (-390,38,-161) and look north for the dispatch crest, enamel spectrum and vinyl relief. Two nine-stud returns join the spawn avenue. The ranks now read from either side.

Terra flagged repeated murals and flat windows in A. B differentiates all three backs and moves the center tree away from the wide view. Sol and Terra approved B after code and Studio screenshot review, including simulated iPhone 13. At (-250,38,-174) the tree can still obscure the Atelier mural. At (-309,60,-116) facing (-305,39,-199), three warmed automatic desktop samples went from 220,563–221,105 triangles / 365 draws to 229,769–231,531 / 365–368. Early B samples reached 292,381 / 541. Check performance on hardware before drawing FPS conclusions.

Studio passed check_nexus_storefronts, check_civic_trees and check_rookie_court. A raised transom, queryable relief, stale reverse rank and obstruction at (-341,35,-207) each failed the expected check. Restored probes passed. Scripted walks at X -341 and -291 took 5.7 seconds each and across Z -161 took 11.2 seconds without jumps. A repeat sampled 671 frames without a new crown bounding box crossing the camera-to-head line on that path. Full local verification passed 29 pure/synthetic suites, 177 mocked suites, 100 production compiles and builds. Still check orbiting next to the planters, phone and controller traversal and multiplayer ranks. Next inspect the promenade ends and remaining bare plateau toward the coast.

## Portal sightlines during camera zoom - December 17, 2026

Local pair 29ec5810298f, rollback e0cfb83. At Hall spawn, the previous near fade cleared the camera at minimum zoom 12, 16 and 20. At 22, 24 and 30 the spiral reappeared between the camera and avatar. The fix tests the segment from the camera to its focus against each portal in its own local coordinates. It hides only the client iris when that segment crosses the opening, retaining the near fade, frame, lights, travel prompt and server checks. The extra half-stud exit margin limits toggling near the rim.

The same StudioTravelIris client test failed its first crossing against both previous worlds. Both updated worlds passed five verified poses, 21 arcs and three simulated unload/reload cycles. The probe pins Focus because Studio sometimes reset it 20 studs ahead. The rotated City portal also passed with reduced effects. At low angles the spiral cleared the avatar at zoom 22, 24 and 30, then rotated again when facing the gate. Looking above the opening can leave the frame and spiral across the feet. The ordinary Hall camera cleared all six sampled zoom settings. Scripted Humanoids walked through each portal plane and back without activating travel. Code and screenshot re-review passed, including the simulated A16 Hall view. The full local build passed 29 pure/synthetic suites, 177 mocked-service suites and 100 production compiles.

The effect responds to the camera focus line, not a full character mask. Still check camera movement near the rim on physical devices, simultaneous Beams against the stage, real voice and two-player travel with rejoin in private QA. No hosted test or deployment.

## Zoomed-out Beam feedback - December 17, 2026

Local pair 21124f79f5d4, rollback e28a641. At (0,4,120) in Hall with the default third-person angle, set minimum zoom to 210 and click Test Tools > Test Beam at level 1 and 50% power. Previously the cast produced zero VoiceEnergy parts and zero peak PlaybackLoudness across 244 playing frames. The camera listener was 209.9 studs from the emitter. The avatar and the server attack had stayed in place.

The audio adapter now compensates for camera setback beyond 14 studs, along the original bearing. Sol caught an earlier change that also boosted ordinary remote casts. The mixer still admits by avatar distance (70 studs). Far-edge sound may still attenuate away. Beyond 180 studs from the camera, sources within 110 of the avatar retain a four-part core without imported ribbons. Terra flagged a faint starter shot. Increasing outer-shell visibility without widening geometry passed re-review. The projection remains small at extreme zoom.

Final Studio Hall observations were 15 parts at normal zoom and four at 210, with nonzero sound levels across both samples. The 210 sample peaked at 523.6 over 245 playing frames. Overworld spawn also produced four and nonzero sound, though buildings obstructed the view. Level 1 used the stock cue. A separate prepared level 100 playback used 79853512837585 at 12, 85 and 210. Scripted incoming shots kept their bearing on desktop and simulated A16. Levels 1, 30, 60 and 100 restored their original part count and first-layer opacity immediately on zoom-in. These checks cannot verify perceived loudness, real voice or multiplayer.

Passed 291 mocked adapter checks with 24 negative controls and 10,413 renderer checks with 81 controls. One intermediate aggregate rejected stale input after a visual change. The final frozen run passed 29 pure/synthetic suites, 177 mocked suites, 100 production compiles and builds. Next address the portal obscuring the player at Hall spawn with zoom 22 to 30.

## Resonance Hall concert approach - December 17, 2026

Local pair 4e8cbb30ad3b, rollback 3fcdb30. Seven illuminated pipes rise from the stage roof. Six existing cabinets carry meter strips. Pairs of floor marks lead toward the first record. A four-color axis probe in Studio showed that the top face runs toward -Z across the canvas and +X down it. The previous grooves followed the wrong axes. A top view now shows all nine pairs centered and the violet, amber and ice bands running along their intended lanes. No gameplay route, beam query, solid footprint or Overworld binary changed.

Trial A covered speaker cones at some angles. Removing the central overlay on driver faces fixed it. Terra flagged the flat hanging speakers in B. C restores dark cabinets and three separated grilles. Independent screenshot and code re-reviews passed. Compare at default desktop spawn, the rally camera (0,7,332) facing (0,6,200) and the stage camera (0,12,-210) facing (0,43,-380). Automatic desktop graphics at spawn measured 30,917 triangles / 118 draws before, 30,907 / 140 in B and 30,865 / 133 in C. Combining trim in the gradients saved seven draws against B. The extra 15 over baseline and the 160-stud meter cutoff still need a physical phone check. These are viewport samples, not FPS measurements.

Local Studio passed 39 trim/inlay checks, 138 mounts, 189 return sightlines and the landscape A16 (NOTICE visible) and iPhone 13 (shortcut hidden) entrance probes. Reversing the canvas axes, shifting a pipe off the roof, covering a driver and moving a marking into the lane each failed the expected check. Restoring passed. The standalone draft had 559 parts and 64 solids. Eight walking legs, eight rail jumps and four marked route legs passed. The scripted training walk took 2.63 seconds. Local verification with --build passed 29 pure/synthetic suites, 177 mocked suites, 100 production compiles and the requested builds. Next check the return approach in motion and the stage against live crossing Beams. Real hardware, voice and hosted sessions remain open.

## Hall warning at phone spawn - December 17, 2026

Local pair ee69225a1f84, rollback aaaae3f. In Studio's landscape Galaxy A16 simulator, tap Beams with no mic and immediately run StudioHallEntrancePhone on the client. Require shortcut=NOTICE for this case. At Y 14.55 the check failed because QuestsToggle covered "PvP PAST CYAN LINE". Raising the board to 16.85 keeps the same mast footprint and part count. The rebuilt Hall passed both the hidden and NOTICE cases. On the simulated iPhone 13 the warning used a separate toast and the shortcut stayed hidden.

Independent code and screenshot reviews passed. Studio passed 39 trim and inlay checks, 138 speaker mounts and 189 return sightline samples. Both lines fit at spawn. Closer to the boundary the title can leave the top of the view while the warning remains visible. Physical devices and multiplayer remain untested. The lighting and staging along the long approach are still open.

## Phone arrival and action buttons - December 16, 2026

Local pair 7c40a0936c6e. Rollback 7c923f8. At Nexus spawn the iPhone 13 action panel covered the spiral. The first fix still covered 24 of 37 projected points inside the portal on a Galaxy A16. The phone layout now uses a 212 × 96 group beside the measured Jump button, with 44 px targets. Short phones use the compact idle Rookie Guide above the health card. A timed quest or another route can still need the bottom tracker and restore the higher controls. No change to the physical portal, travel checks or voice transport.

In local Studio the panel covered zero of the 37 points at idle spawn on simulated iPhone 7, 13, 17 Pro, Galaxy A16 and S25 Ultra. Jump still crosses the lower rim and the iPhone 7 crops part of the portal. The tablet camera crops its center. Also checked iPad 10th gen, Xbox and desktop framing, plus Hall on A16 and iPhone 13. On A16 the injected guide click showed a bearing and Clear, then returned to Rookie Guide. A path-based Dodge click landed 47 px left. Correcting the simulated horizontal inset activated Dodge with cooldown, Sprint and Beams. Activation alone does not verify sprint duration or mic firing. All 24 synthetic title and status pairs fit the cloned Hall button at default text settings.

Independent code and visual reviews approved after adding invalid Jump and input-switch checks. Passed 29 pure or synthetic suites, 177 mocked suites, 100 production compiles and requested builds. Physical touch, controller hardware, actual voice and multiplayer still need testing. Next review the long, dark Hall approach and the Notice button partially obscuring the PvP sign on the A16.

## Nexus fountain court - December 16, 2026

Local rehearsal 05608bdb6943, rollback 03b90f9. Two planted benches frame the arrival view. Teal drums, limestone lips and eight equalizer motifs replace the plain fountain detailing. The first bench layout clipped a three-stud lane. The next exposed coplanar rim faces and a tree that looked ungrounded. Moved the gardens outward, raised the rim 0.06 studs above the original bowl and bedded the trunks 0.36 studs into the planters. Independent code and visual re-review approved.

The local build passed 29 pure or synthetic suites, 177 mocked suites, 100 production compiles and all requested builds. Local Studio Overworld passed check_nexus_storefronts, check_civic_trees and check_rookie_court. A scripted Humanoid walked six separate lanes within 1.5 studs of each target. Client and server each computed six no-jump paths from spawn. Moving the bench into the lane, lowering the rim and lifting an inlay each failed the check as intended. Restoring them passed.

At the fixed camera (-300,40,-248) facing (-300,37,-300), hiding four shrub clusters in trial B removed 21,544 triangles. Hiding the final leaf fans in C removed 284. In C the scene measured 198,138 triangles / 311 draws, 184,390 / 310 with all 80 new parts hidden, then 198,146 / 311 restored. Eight of the 80 collide. Automatic graphics varied between runs. These are viewport samples, not frame-time or device benchmarks.

Desktop and simulated iPhone 13 landscape were inspected. Follow up on the right HUD covering the portal at spawn on the phone. Physical touch, console, multiplayer and hosted travel remain unchecked.

## Level 30 Quake beam - December 16, 2026

Local rehearsal ba5eb3b95286. The owner rejected the top beam in the comparison clip. At 02332aa two opposed rails framed empty space, especially end-on. Level 30 through 39 now uses two unequal twisting arcs and three scrolling streaks from the existing starter asset. The thin first trial lost weight against level 20 and all seven ribbons together blurred the arc detail. Version C uses Beam11, Beam91 and Beam112. No change to color access, contact, damage or range. Detailed shots still use 29 pooled parts and now also use the starter template. No frame-rate claim.

In each local Studio world, 3,050 scripted frames checked style transitions, distance along the shaft and moving textures, including 43,920 individual arc endpoints. Both worlds fired the level 30 effect at player level 31 using Test Tools. The visual reviewer approved the side, aiming and player captures, including iPhone 13 emulation. Level 20 can look broader, and the small-screen end-on view still compresses detail. Check physical devices, real speech and multiplayer visibility separately.

Independent code review passed. The aggregate passed 29 pure or synthetic suites, 177 mocked suites, 100 compiles and builds. Focused checks passed 247,094 geometry assertions with 49 negative controls, 10,393 template checks with 78 controls and 123,660 contact assertions. The projection regression now rejects a hollow outline instead of requiring open space down the center. Rollback point 02332aa. Next environment review starts with the open paving around the Nexus fountain.

## Fixed-aim wave and prepared Beam sounds - December 16, 2026

Local rehearsal 994b8181df47, compared with f94142e. The rings and arcs already moved. The shooter's three accent strokes flexed sideways but stayed at fixed distances down the shaft. The glint now moves their bends, the level 30 fork narrows in a traveling pulse, and the level 100 strokes start inside the core. The starter, damage, range and part budget are unchanged.

In each local Studio world, scripted levels 10 through 100 gave 3,660 endpoint samples per motion setting. At 50 studs the regular stroke swept 3.495 to 3.500 studs instead of under 0.00003. Reduced motion stayed at zero. Terra flagged the rigid fork and loose strokes, then passed sampled frames of the revised motion. Bright particles can still obscure fine detail. The comparison clip used scripted shots at 30, 50 and 100, a camera at (28,704,-5) facing (0,700,-20), 55 degree FOV and 2032 by 1104 capture.

Before preparation one level 100 shot started its recording at 233 ms and the repeat switched to stock at 249 ms. Five cold Sound loads took 333 to 482 ms. With the same ID retained, fresh instances reported loaded immediately. The client keeps at most two silent cues for the equipped Beam and an authorized test tier. OFF releases them. In the final pair, two full-power Test Tools clicks per world played the selected recording by the first 16 to 17 ms observation after sound creation. Studio reported nonzero playback levels. Equipping level 20 alongside test level 100 loaded both without playing them.

Independent code review passed. The final aggregate passed 29 synthetic and 177 mocked suites, 100 compiles and builds. Focused runs passed 245,096 silhouette assertions and 53 negative controls, 285 audio checks and 20 controls, and 92 Test Beam UI checks and 11 controls. Still check live voice onset, hosted permissions, glare and physical device readability. Immediate casts after switching can still use the fallback.

## Daylight Beam progression - December 16, 2026

Local rehearsal 9337e94470eb. Under the landscape phone HUD the old launch markers could disappear behind the controls. In crowds, level 80 now has two staggered crests, 90 a moving lance and 100 crossed strokes. Each remote shot still uses five pooled parts and a progressively wider spine. At full detail the high-tier ribbons have less haze. Gameplay and entitlement rules are unchanged. Roll back to e76aa31 for the original effect.

Terra found the first revision too long and rigid, then accepted shorter accents after checking desktop, phone simulation and sampled Studio footage. Sol caught the missing launch mark below one stud. Half-stud shots reproduced it on all three tiers. The corrected renderer passed independent re-review, 1,440 accent and 270 short-marker samples plus 105 comfort, proximity and recovery sequences in local Studio. These used synthetic casts. Test Tools also fired level 100 at full power and cleared the rig after the shot.

Four fixed sky-view samples with three scripted shots, subtracting an empty view, gave 1,188 to 552 triangles and 14 to 14 draw calls in crowded mode. Forced full detail stayed at 21,048–21,096 triangles and rose from 105 to 107 draw calls. These are scene counts, not frame rates. The final build passed 29 synthetic suites, 177 mocked suites, 100 compiles and builds. The renderer fixture passed 9,497 assertions and 78 mutation checks.

Next high priority for audio and VFX. Investigate first-use sound loading before changing the timing. One level 100 shot used the stock fallback at sampling time. A repeat played the configured asset about 249 ms after sound creation. Verify cold starts against sustained tails. Recheck glare against light ground, HUD overlap and end-on visibility with three players, real speech and physical mobile and console hardware.

## Beam details at fixed aim - December 16, 2026

Local rehearsal a3075ce77907. The three fire slashes had fixed anchors and zero texture speed at levels 40 through 79. They now travel in staggered pairs of anchors. With three nearby beams, the high-tier band on other players' shots slides along the shaft. Reduced motion keeps it still. No additional parts or changes to damage.

In Studio, Test Tools at level 41 and 50% power produced a 28-stud beam. Each slash swept 13% of its length over 89 sampled frames and again over 88 frames. With three scripted shots at width 6, the 80, 90 and 100 bands moved 3.299 studs over two seconds, previously zero. Reduced motion stayed at zero. A separate Studio check kept 5,208 anchor and 651 band samples inside the shot across seven lengths from 0.05 to 55 studs. These are geometry checks, not texture or hardware guarantees.

All 9,130 fixture assertions, 71 negative controls, 29 synthetic suites, 177 mocked suites, 100 compiles and builds passed. Code review cleared the change. Visual review confirmed motion in paired frames. Daylight can flatten distinctions among simplified high tiers and obscure level 70 details. Check on hardware with multiple players and live voice.

## Meridian Bowl and Overworld grounding - December 16, 2026

Local pair 9fa05088055a. Four galleries frame the grass and the split approaches connect to north and south. All 46 solid parts retained their transforms and collision settings. Stormbreak gained court lines and a connected net. Nexus, Chronos and the shrine gained fitted supports and trim. The Studio proximity scan went from five isolated candidates to zero among 805 large, visible, queryable anchored parts. This filter misses small parts and cannot prove mesh contact.

All five area probes passed in zero-ID Studio. Four scripted approaches crossed from safe to PvP within 1.36 studs of their targets. Missing seating, missing or shortened tape, a displaced eave, overlapping trim, a missing dispatch sheet and a duplicated sideline each tripped a check. A native quest prompt opened Quests. Two volley crossings reached Rally 2 in a separate module instance with scripted hits. The old volley fixture uses obsolete coordinates. Live multiplayer volleyball remains unverified.

One matched Studio view increased from 225,491 triangles and 347 draw calls to 227,911 and 349. The bowl went from 122 to 288 parts. The local build passed with 29 pure or synthetic suites, 177 mocked suites and 100 production compiles. Independent code and visual reviews cleared the changes. Inspect the angled pavement joins and profile the galleries on hardware. Landscape phone screenshots used Studio emulation only.

## Sustained Beam motion and audio timing - December 16, 2026

Local rehearsal 3c8544bb0a8d. The starter ribbons taper, level 30 carries moving highlights on two separated rails, and higher tiers bend, braid and rotate around the shot. Yellow remains the default. No new parts or changes to hit detection. The opening sound waits for a fresh pulse if the last update is over 300 ms old. Already playing audio keeps its existing behavior.

Studio Hall checks with synthetic inputs passed. The level 30 split previously snapped 90 degrees at 0.099 to 0.101 studs off axis. The same move measured 0.009 degrees after correction. All 44 combinations of 11 levels, caster or observer, and regular or reduced motion passed a fixed-aim comparison at 0.35 and 0.59 seconds. Test Tools at level 100 and full power showed movement, a loaded playing sound and cooldown. The loaded starter stayed silent at 350 ms without a fresh pulse and started after the next one.

The local suite passed 29 pure or synthetic suites, 177 mocked suites, 100 production compiles and builds. Focused checks included 50 tier controls and 16 audio controls. Independent review found no blocking issue in code or sampled footage. Level 30 still has a geometric outline and 80 and 90 can look similar. Compare these on a phone and in multiplayer with live speech. Camera easing near the axis can vary with frame rate. The local preview clip shows scripted observer views without audio.
## West beach shade - December 16, 2026

Local pair 5737ec1d02db keeps the preceding Hall binary and adds two shade sails, four benches and four palms west of the volleyball court. The shade group has 58 anchored parts, 26 solid. Studio passed 315 approach samples, all 18 support bases and seven scripted walking legs. No palm fronds intersected the sails. Raising a mast and moving one into the through route each failed the probe as intended. The restored build passed. Code and visual reviews passed, along with the full local verification and build. Profile the new scenery on a phone before release.

For the next visual and sound pass, compare Beam tiers from both players' viewpoints, check that near-beam lightning reads at mobile scale, and listen to the tier and boss mix with speech. Keep screenshot evidence local.

## Hall, caldera and Beam timing - December 16, 2026

Local rehearsal c9b8f105671c. In Studio a four-second continuous hit sampled every 112 ms dealt 57 instead of 60. The final partial step now requires recent, uninterrupted target contact and a fresh hit check. The server uses the prior aim when a packet reaches the cap first. The Studio fixture passed 55 checks with synthetic input. The mocked handler rejected stale stops and replay mutations.

The dusk stage, speaker lighting and vinyl grooves distinguish the nine bays. A post at X -21.6 blocked west cover. Moving it to -32 cleared all eight walking legs, eight rail jumps and four marked route legs in the local draft (560 parts, 64 solid). Restoring the old position failed the new blockcast. In the paired Hall, run tests/StudioHallSurfaceClearance.luau on the server. All 39 trim checks, 138 mounts and the west approach passed. The client passed 189 return sightlines. Scripted walking played a low entry hit and a higher return bell. Studio reported both loaded and playing, with no repeat on a jump or combat respawn. Verify audibility with speech on hardware.

The eastern caldera rim now buries all 44 base corners across 11 tilted rocks. The server probe also passed 130 ramp and 12 landing rays. Independent screenshot and code reviews passed. Local verification with --build passed 29 pure/synthetic suites, 177 mocked suites and 100 production compiles. Real voice, multiplayer, phone, console, profiling, travel and persistent saves remain separate gates.

## Hall boundary visibility

Pair 4c2784f8cbcc. Blue travel lanes and the cyan safe zone now have distinct directions. The 0.78-stud marking grows inward from the same combat boundary, with six inert floor marks. [Studio phone view](images/portal-2026-12-12/Cyan.jpg). The iPhone 13 simulation showed PvP ON at Z 340.73 and SAFE at 352.24 after scripted walking. Both phone profiles passed the entrance check. Return sightlines passed 189 samples. A deliberate 0.32-stud stripe failed the clearance check. Still verify unassisted navigation with real players.

## XP at the level cap

On 5251fdf the simulated server accepted XP checkout and saved activation at level 100. Both requests now stop at the cap. The shop keeps saved inventory and active clocks visible. Studio pair a5edcf6a8094 switched the open XP card from Coming Soon to Max Level and back using local level commands. Coins stayed unchanged. Configured pricing and saved activation used mocks. Already started operations and pending receipts still finish. No real purchases.

## Rally Point on landscape phones

StudioHallEntrancePhone reproduced TestToggle covering the Rally Point sign in pair a57157b50812. The 56 px trial still intersected on iPhone 7. Pair 0b61cb77812d passed both sign lines on simulated iPhone 7 and 13 with a 48 × 44 TEST button. Studio pointer clicks opened and closed the panel on both. The expanded panel can cover scenery. Check physical touch accuracy separately.

## Travel portal visuals

Rehearsal a57157b50812. [Hall on simulated iPhone 13](images/portal-2026-12-12/Hall.jpg) and [Overworld desktop](images/portal-2026-12-12/City.jpg). StudioTravelIris passed in both clients with 12 arcs, inert geometry and three temporary prompt removal/re-add cycles each. Rotation moved in view and stopped with Reduced Effects. The deeper blue outer rim keeps the city gateway visible against pale ground. Hall phone entrance and 189 return sightline samples passed. Check actual cross-place travel and performance with physical devices in private QA.

## VIP and Hall approach

VIP reuses Encore ownership. Server grants one bonus per ten base XP or coins separately. Whole awards count toward existing caps. Partial points reset when leaving a server. A 2× timed boost plus VIP gives 210 per 100. No direct PvP stat change. Title range is 42 studs in both worlds, with wall occlusion. Afterimage remains a safe-area dodge trail.

December 12 local Studio with simulated ownership credited 550 then 500 XP on the same 500-point command before and after revocation. Hall clearance failed against the first single post. Moving it to x = -21.6 cleared a four-stud sweep. Return sightlines passed 189 samples. Use StudioHallReturn and StudioHallEntrancePhone in the paired build. StudioResonanceArena expects the standalone TrainingPreview.

Rehearsal de8a167e829d showed the gold title on desktop, at 30.6 studs in PvP and on simulated iPhone 13. Observed five sweep offsets. Check two real clients, crowded fights, physical phone and console. Before release align the Roblox listing name, description and sale flags, verify ownership after travel, and check actual checkout separately. No live purchases here.

## Pass ownership recovery

On 3eb0a6e a simulated Spectrum purchase followed by a lookup error had no scheduled recovery. The server now finishes checking other passes and waits three seconds before retrying only failed IDs once. Confirmed false revokes. Repeated errors keep the last known value or deny access if unknown. A later refresh or departure supersedes pending and in-flight results. Persistent outages may still require a later refresh or rejoin.

The 145 coroutine checks and 15 negative controls cover stale callbacks, duplicate IDs, simultaneous failed cosmetics, revocation, departure and exhaustion. In disposable Studio with the actual module source and task scheduler but fake players and marketplace, after 3.5 seconds the active player had two calls and recovered Spectrum. The departed player had one call and no grant. Independent code review and ten local suites passed. Both worlds built. No live purchases, saves or Roblox product changes.

The catalog still lists Spectrum, Freerunner and nine cosmetics. Two timed boost IDs remain zero in source. No new purchase or perk was introduced in this fix.

## Menu audio

In c42e02ee7416, closing Test Tools, opening the menu and selecting Settings all played the same volume slider sample at 1.55 speed. The new routing reuses packaged audio with short envelopes and one shared 220 ms cooldown. Gameplay SFX still governs all four sounds. The switch itself stays silent.

In desktop Overworld rehearsal 04131c47530a, Studio mouse clicks triggered Test Tools open/close, main menu open, Settings tab and Beam Style SFX adjustment. The client observed loaded playing sounds for 13, 12, 13, 9 and 10 sampled frames respectively. Gameplay SFX OFF silenced close and reopen. Re-enabling restored audio. A rapid menu double click returned to closed with one opening sound.

Independent code review passed. Added coverage for a tab 30 ms and 230 ms after opening. Ten Python suites, the Luau cue mixer and both local world builds passed. This proves routing and playback state. Listen on a phone and console with real voice before judging mix or timbre.

## Boss audio distance

On 430317439cf1, staged the character by the Metronome, clicked +10 levels and fired Test Beam at 100%. The boss retaliated. The default camera was 29–36 studs from sampled warnings and impacts, well beyond the previous 8-stud attenuation start. Unknown microphone state already reduces the boss mix to a quarter.

Pair c42e02ee7416 moves distance attenuation to 38 studs. Both Metronome patterns played warnings and impacts at 24–32 studs, Sound.Volume 0.020 before the group. All 14 spatial sounds loaded with inverse tapered rolloff at 38–70 and group 0.5. Six suites passed, including mutations restoring 8 studs and removing spatial routing. Independent review flagged weaker distance cues inside 38 and camera offset near the boundary. No measured speaker output or live voice test.

Closing Test Tools, opening Menu and selecting Settings all played volume_slider.ogg at 1.55. Use these three controls for a before/after comparison.

## Beam style settings

Hall rehearsal c89ad4b328cb, Studio desktop. Clicked Test Beam at 50% power and used +10 levels. Each supplied recording loaded, played and produced nonzero PlaybackLoudness. In tier order from 10 through 100, maximum observed TimePosition in milliseconds was 1920, 2005, 1963, 2048, 1984, 2027, 2112, 2027, 1984 and 2048. These manually stopped previews test onset and playback, not full duration. The level 1 bundled sample played despite Settings saying it had no style sound.

[Corrected Settings](images/beam-style-settings-dec12.jpg) in 430317439cf1. Used scripted scrolling and Studio clicks. Starter peak Sound.Volume in thousandths was 238 on NORMAL and 142 on LOW. OFF received 19 TestBeam pulses with no new EnergyBeam sound sampled. Back on NORMAL the next cast reached 238. Gameplay SFX owns the separate launch cue. No recordings or gain settings changed.

Independent code and desktop visual reviews passed. Session text wraps and mobile fit needs checking. Six suites passed including controls rejecting the old explanation and missing launch guidance. Both rehearsal worlds built. No physical speaker, live microphone or hosted permission result.

## Test Beam steering

In a local Hall, opened Test Tools and clicked Test Beam at 50% with Studio mouse automation. No right button. Paused at x660, swept toward x1450, held over the panel, then exited. On 03afda7 the crosshair rewound from 1360 to 660 and the server effect direction X settled at -0.30. Pair c89ad4b328cb held x1363 and +0.79, then resumed leftward steering. Both started with the intended settled x750. These are sampled positions, not timing requirements.

With the avatar and camera staged facing the west speaker, the same button produced server effect lengths of 12.6, 21 and 12.6 studs as the cursor moved from cover to open space and back. Both worlds built. The mocked UI test failed before the change, passed 82 assertions afterward and rejected removal of the running guard. Free aim, Test Beam, test damage, portal and pair builder suites passed. Independent code review passed. This does not exercise a microphone, physical controller, live network or hosted damage.

## Hall cover visibility

On the west lane, the unlit cabinet side blended into the perimeter wall. Blue casings on the inner and approach speakers and a matte gold band on all 46 cabinets make the edges visible from behind. The perimeter track is now 2.25 studs wide. Visual and code review passed. Glare still washes out a short section from one angle.

| Studio camera | d0515fa | Pair 1a4ef96ddd0f |
|---|---|---|
| profile | [Before](images/hall-cover-2026-12-12/profileOld.jpg) | [After](images/hall-cover-2026-12-12/profileNew.jpg) |
| back | [Before](images/hall-cover-2026-12-12/backOld.jpg) | [After](images/hall-cover-2026-12-12/backNew.jpg) |
| drivers | [Before](images/hall-cover-2026-12-12/driversOld.jpg) | [After](images/hall-cover-2026-12-12/driversNew.jpg) |

[Return arrows](images/hall-cover-2026-12-12/portal.jpg) remained visible. All 189 portal title samples passed. Both Hall builds passed surface and mount checks. Reverting the track width or lowering the trim failed the updated checks. Standalone retained 560 parts and 65 solids and passed eight walks, eight rail jumps and four route legs. Travel, map, portal and pair builder checks passed with controls. No physical device or multiplayer result.

## Resonance Hall routes

Studio reproduced a 2.86-stud gap from the blue crossing to the perimeter. The four crossings now meet both lanes edge to edge. The entry legs reach the turn. Blue paint grew from 0.28 to 2 studs and gold from 0.5 to 1.25. No new parts or collision changes.

| Camera | Original | Rehearsal e6a96b36fc3e |
|---|---|---|
| join | [Before](images/hall-lines-2026-12-12/joinBefore.jpg) | [After](images/hall-lines-2026-12-12/joinAfter.jpg) |
| line | [Before](images/hall-lines-2026-12-12/lineBefore.jpg) | [After](images/hall-lines-2026-12-12/lineAfter.jpg) |
| move | [Before](images/hall-lines-2026-12-12/moveBefore.jpg) | [After](images/hall-lines-2026-12-12/moveAfter.jpg) |

Standalone Studio passed eight walks, eight rail jumps and four route legs at 560 parts and 65 solids. Both Hall builds passed the junction, surface and speaker checks. The travel, Resonance map, portal and pair builder suites passed with controls.

Independent visual review confirmed the joined crossing and visible blue line at both low angles. Glare varied. The distant gold track still looks dotted and dark cover can blend into the wall. Stills cannot establish flicker-free motion. The server test failed on the original gap and rejected deliberate gaps, overlaps and lifted paint in the rebuilt Hall.

## Resonance Hall seating

In 3fd1680497cf the three nested gallery tiers shared the outer face, and the stage rear wall overlapped its foundation by one stud. The floor view showed uninterrupted gray bands. Pair 53354d6252f1 stacks the tiers, separates the stage joins, and adds gold and cyan seat rows on four static surfaces with four noncolliding aisle slopes. Hall parts 530 → 534, solids unchanged at 57. Standalone draft 560 parts, 65 solids. The four SurfaceGuis add 56 Frames and 56 UIGradients. No FPS claim.

Studio passed gallery alignment, stage joins, 39 inlay and trim checks and 138 mounts on both variants. The standalone passed eight walks, eight jump checks and four marked route legs. A displaced aisle failed as expected. Map, travel, portal and pair builder tests passed with negative controls. Independent review approved the player-height views. The 749 × 388 phone simulation used a scripted camera. No missing seating in eight sampled frames, but brief motion flicker is still unconfirmed.

[West before](images/hall-seating-2026-12-12/tierseatPlay.jpg) · [West after](images/hall-seating-2026-12-12/tierseatWestFinal.jpg) · [Both camera sweeps](images/hall-seating-2026-12-12/galleries.jpg)

## Landscape portal holds

December 12 · 3fd1680497cf local rehearsal. The countdown and cancellation originally covered the native hold icon. A short tap started a hold without triggering travel. In the corrected pair, 510 ms Studio input triggered both portals on simulated iPhone 13. The server counted 5 through 1 to local completion. Moving four studs cancelled Hall travel and a fresh hold completed. Pro Max (831 × 369) kept the save badge at y40 below the travel card ending at y38. Twelve targeted suites passed including notice, travel, portal, startup and pair checks.

Used scripted walking and Hall camera orientation, native prompt input and temporary profiles. No service transfer, physical touch or network test. Independent review cleared the countdown and retry. At one City angle the simulated touch cursor grazed Beams and the card covered part of the directory. The hold target remained usable. Compare more approach angles before changing the world prompt offset. Unrelated notices retain their normal placement.

## Landscape test controls · December 12

Overworld local rehearsal 89591243cccd. On the iPhone 13 simulator (749 × 330 usable), the Test Tools list grew from 36 to 91 pixels. The confirmation now fits to the left of Stop Test Beam. On iPhone 7 (666 × 316) the panel ends at y113 and Beams starts at y121. Pressing NOTICE opened the queued confirmation above the menu. Studio clicks with scripted list scrolling, no physical touch or real voice.

Independent review caught narrow overlaps. Regression cases now cover 666 × 316 and 685 × 338 with a waiting save warning and verify recovery after closing. Both worlds rebuilt and 12 targeted suites passed. No permission or combat changes.

## Beam spacing · December 12

In Studio, rotated synthetic casts across 21 poses per tier. Maximum sampled segment endpoint radius at level 100 fell from 3.5 to 2.1 studs at width 7. This measures centerlines, excluding texture padding and glow. Matched 40/80/100 captures at 0.67 s passed independent visual review. In the Overworld iPhone 13 simulator, used scripted menu scrolling and actual Test Tools button clicks. Level 100 fired twice. On the second shot VoiceEnergy parts were present for 237 Heartbeats and cleared afterward.

Both rehearsal worlds built from isolated source, excluding unrelated staging edits. All 14 beam Python suites plus high_tier_clarity passed after correcting the stale tip opacity expectation. Tier geometry doubles covered both views and clipped shots with 46 negative controls. Independent code re-review passed. Still check fast aim sweeps and crowded targets with real voice and a second device.

## Nexus directory

The old Hall sign in 27dab6048aa3 extended past the tablet viewport and crossed the training board on approach. In local pair a2ebf8215d5f the existing header and arrow share an 11.6-stud width on the staged directory. The fallback City keeps its gate sign. No portal anchor, collision or range changes.

Studio projected the new title to x=785..993 on the simulated 1179 x 819 tablet with the map starting at 1005. The server storefront probe passed including the old-position control. The simulated 749 x 388 phone and desktop approach kept both directions visible. The small city footer remains difficult to read on phone and controls cover part of the gate. F completed the local rehearsal on retry after switching out of touch simulation. Physical device input and hosted travel remain open.

## West promenade strolls

In 57795ea4b4c1 the three local residents shared one nearby destination exactly at spawn. Sam stood against the avatar and triggered TALK. In 27dab6048aa3 all 15 Studio paths from the three homes to the new stops and between stops succeeded without jumps. The nearest waypoint was 19.7 studs from spawn. Across 1,218 sampled positions over about 45 seconds all stops were visited and the minimum distance to the arrival lane was 21.2 studs. Residents can still share destinations.

Desktop Studio showed clear arrival after the change. Map travel and holding F near the gateway each completed the local channel. The Map tab and action linked both ways and scripted focus succeeded. Studio reported no gamepad and classified simulated ButtonY as keyboard input. Real console and hosted travel remain unverified. Review flagged partial minimap occlusion of the Hall sign and training directions obscured near the gateway.

## Combat lock and teleport

In Hall 73fbe030b40b the button repeated the full ten-second rule after a test beam. In 57795ea4b4c1 the server reported 7 through 1 seconds and invited another request. Only a fresh click started the five-second stationary channel. The local rehearsal stayed in the Hall. Active attacks still show the quiet-time rule.

Independent review caught an early invitation during the half-second request throttle. The final simulation verifies the last fraction of a second, immediate retry after the prompt, late callbacks, renewed combat, supersession, respawn and departure. Travel, notices, portal and paired builds passed. Desktop screenshots showed distinct single-line notices on the left. Physical controls, hosted transport and real saves remain untested here.

## High-tier spark contrast

Local Hall af4b8aaf1a6a showed black fragments against the sky with the imported ribbons hidden. Disabling the four particle layers removed the fragments. Each inherited -5 light emission. Pair 73fbe030b40b sets their clones to 0.35 and floors ribbon emission at 0.18. A 0.55 ribbon trial washed out the helix.

The level-100 Test Tools shot and scripted layer comparisons passed independent visual review. Seven beam suites passed, including 8,962 simulated builder checks and 66 mutation controls. Phone, real microphone and hosted observer views remain unverified.

## Beam spacing in motion

Local pair af4b8aaf1a6a against e0cbea4ca9ec. Studio Hall Test Tools fired at level 51. Matched synthetic side views at 20, 50 and 100 showed the level-50 smoke depth offset falling from 7.46 studs to zero and maximum sprite size from 7.84 to 2.88 at width six. A 90-frame scripted sweep kept all 900 anchor samples within 29% of width or 14.5% of length, whichever was smaller. Peak distance was 1.662 studs. These bounds apply to anchors, not every rendered pixel.

At 40, 60, 80 and 100, changing length from 40 to 0.1 and back disabled and restored column emitters. The double-based suite also checks clearing and 64 mutations. Independent code and visual reviews cleared spacing. Some dark flecks remain near the final helix. Still needed on devices and in hosted play with voice.

## Returning through the rally lane

Hall e9bf51e6ff11 hid part of the Nexus City name behind a blank entrance board when viewed from (-6, 8, 311). Moving the plate farther along the lane kept the solid posts and opened the view. Desktop captures on de5317682be9 confirmed the revised brace clears the subtitle. The two cabinet backs point inward and both plates now carry return instructions. The Hall kept 530 physical parts including 57 solid parts. SurfaceGui count rose from 14 to 18. No frame-rate measurement.

In paired e0cbea4ca9ec the iPhone 7 and iPhone 17 Pro Studio profiles passed the entrance probe and displayed the compact “Voice chat unchanged” label with missing input. StudioHallReturn checked 189 rays to the title centerline against the board on the small profile. Substituting the original board geometry failed at (-6, 8, 297). This checks neither every camera nor the full lettering. Side graphics can sit behind the phone HUD. The test-only tools button can mask part of the Rally subtitle. Verify actual navigation and voice with players in private QA.

## Missing mic on first spawn · December 12

Hall 93a42f848859 showed “TALK FREELY” on the standalone meter while the button reported no Roblox microphone. In e9bf51e6ff11 the meter showed “NO MIC INPUT” and “Check Roblox Voice”. Studio measured 105 × 24 pixels in the 280 × 40 label. All five input messages fit a cloned label at widths 120, 210 and 280. Muted, denied, stalled and retry guidance retain priority. The social message returns when both local input and server readiness recover.

The HUD fixture covers simulated desktop, tablet and gamepad transitions. Next verify loss and restoration of real voice input with two eligible testers, including an actual controller and small touch device. This change only affects display text.

## Sweeping a beam past cover · December 12

In local Hall a85b77553a96, a synthetic level 50 cast shortened from 48 to 8 studs in two-stud steps. Freezing particle time immediately afterward showed sparks beyond both ends. No individual step exceeded the three-stud tolerance. Hall 93a42f848859 cleared both clusters on the same sweep. The client tracks the longest column since the last clear and resets it on suppression and reuse. A long hold can cause an extra clear after the original particles have expired.

Studio captures cover one angle and a scripted length change. The Luau doubles check jitter, consecutive contractions and pooled reuse. Next test fast aim changes across real cover from a second player's view at low graphics.

## Beam spacing and held audio · December 12

Local Studio, Resonance Hall Test Beam at 100% power. Compared the starter and ten unlocks on 86ed84bd71c1 and 6f26186c3a07. The first revision tightened loops and lightning but retained a white mass at levels 80 and 90. Reducing the imported column brightness restored gold outlines. The second review still showed detached particles under levels 40 and 60. Locking the source to an anchor left its velocity and acceleration intact. In a85b77553a96 the enabled column emitters have zero acceleration and at most 0.6 studs of speed-driven travel over their lifetime. This limit excludes sprite dimensions, initial emission positions and bloom.

On a85b77553a96 a synthetic Studio client sweep exercised the real renderer at all 11 levels, caster and observer views, changing direction and lengths of 100, 5, 5, 54, 12, 2, 2 and 54 studs. Of 14,592 sampled endpoints on decorative parts from slot six onward, none passed either end by more than 0.01 studs. Maximum radial distance was 0.4997 times the full width. This measures segment centers at their ends, not lit pixels. No hitbox or color entitlement changes.

The original level 10, 40, 50 and 60 clips stopped around 2.27, 3.43, 3.20 and 2.93 seconds into four-second casts. On 6f26186c3a07 all four switched to a processed sustain on the same emitter and reached at least 4.07 seconds. Other unlocks retained their original recordings. Playback state was sampled, not loudness. A short gap can still occur while waiting for a fresh pulse and loading. Verify with two players, real speech, fast aim sweeps past cover and low graphics before release.

## Starting Test Beam from the panel · December 12

In local Hall c874577e4516, a Studio mouse sweep to the button moved the initial shot to the panel edge. A temporary server listener captured the actual Action event. Projected into the unchanged camera viewport, the first six aim points were (1786.2, 316.3) after holding at (1160, 328). The same input on 86ed84bd71c1 produced (1160, 328) for all six. Returning the cursor to the world in a second cast steered to (885, 280) by sample six. Viewport coordinates include the 58-pixel Studio inset.

This remembers a screen position only. Camera movement can change the world point. Touch and controller still aim at center. No changes to live voice input, server validation or damage. The simulated UI checks cover slow crossings, revocation, focus, menu, respawn, viewport changes and steering. Hosted latency and physical controllers remain untested.

## Reticle contrast · December 12

The gold plus and TEST AIM label washed out when the level-100 beam crossed them in Hall rehearsal 54e45503e482. Local pair c874577e4516 adds dark text outlines to those two labels and the centered gameplay crosshair. Studio mouse input opened Test Tools, scrolled to Level 100, set 100% power and clicked Test Beam in both Halls. The test marker held the same position and its stroke transparency changed from 1 to 0. Terra found the marker and hint clearer against the yellow core in sampled frames. The burst still crowds the marker. Check live voice casts and centered phone/controller aim separately. The test panel uses a temporary level.

## Firing the beam tiers

In the previous Studio Hall, the Test Beam button deliberately produced a silent cast and always fired through the viewport center. Several tiers also shared a nearly identical shaft in reduced-effects mode. To compare tiers in the local Hall, open Test Tools, enter a temporary test session, set the power once, and use the same camera and target for each level. Click Test Beam to begin a cast. Move the mouse to steer. Hold the mouse steady on a target for at least 120 ms and move onto the panel within 600 ms. The marker holds that screen position while you use the controls. Otherwise it uses the last world pixel, or the center if none is available. Touch and controller use the centered crosshair.

The starter keeps a narrow shaft. The first unlock introduces an arch, followed by staggered waves, a fork, a bolt, a three-way flare, a crescent, a prism, a lower halo, a crown and the final spiral. The shooter sees the tier silhouette between the muzzle and the target. Reduced effects use four static parts. The damage volume, range, four-second maximum, five-second cooldown, and yellow base stay the same as before this visual update. Existing purchased tints still apply.

During a real voice attack the equipped style chooses the recording. Test Beam auditions the temporary level shown on the panel. Level 1 uses a sustained energy sound. A later unlock uses its supplied recording if loaded within 0.22 seconds, otherwise it uses a tier-specific pulse, pitch sweep and modulation of a Roblox-bundled sample. Each cast uses one audio voice. In local Studio the original button produced no beam audio. After the change, the starter sound advanced, wrapped while firing and was removed after the cast. The level-100 preview loaded the supplied recording and its playback clock advanced. These observations verify playback state. Physical speaker output, timbre preference, real microphone balance, hosted asset permissions and fast multiplayer readability need a listening or device playtest.

The input regression drives the actual Test Beam panel callback and confirms the outgoing aim point and reticle on the next pulse, panel hover, nearby targets and hybrid input. Negative controls force center aim, ignore the nearby target or omit the panel inset. Each fails its corresponding check. Renderer checks compare all 45 pairs of unlocked contours, and mixer checks cover mute, voice ducking, cache pressure, missed packets and cleanup.

An independent reviewer fired the level-10, 50 and 100 unlocks in the Hall at the same power, camera position and aim point. The first pass looked like rigid rods at 10 and 50, and the final tier washed out the target. After thinning the moving strands and reducing the shooter's level-100 particle layers, the reviewer could distinguish the spokes and core at that angle. The endpoint still partly covers the reticle. [Matched Studio captures](images/beam-cast-2026-12-09/studio-comparison.jpg)

The final local verification ran 333 commands on unchanged inputs, including 29 pure or synthetic suites, 177 mocked-service suites, 99 production compiles and the requested builds. The zero-ID and private place pairs each contained the same eight changed scripts relative to the previous pair. Studio play used the zero-ID Hall. A local test does not verify hosted playback or multiplayer mix.

## Nexus fountain court and arrival signs

In the original 1179 × 819 Studio tablet view, the expanded minimap covered the last 36 pixels of the Rookie Training sign. The PvP arrow also crossed the fountain silhouette. The two arrows now share posts beside the fountain, with the Nexus City name below them. At the same spawn camera the full Rookie board clears the map by 10.47 logical pixels. The narrow phone view uses its existing collapsed map. Resident speech and Talk prompts can still briefly cover the sculpture there. [Original tablet](images/nexus-court-2026-12-08/tablet-before.jpg) · [Revised tablet](images/nexus-court-2026-12-08/arrival-tablet.jpg) · [Phone](images/nexus-court-2026-12-08/arrival-phone.jpg)

Limestone paving and continuous coping surround the fountain. Four bronze arms frame a pale, pointed crystal below the pavilion ridge. Six upper shop floors use wider window bays. The colored samples, service signs, balconies, portal apron and shop entrances retain their functions. During review, a tall cyan slab hid part of the pavilion, and two proposed paving discs proved buried under the existing mosaic. Both ideas were removed. [Eastern plaza approach](images/nexus-court-2026-12-08/east-matched.jpg) · [Shop approach](images/nexus-court-2026-12-08/retail-matched.jpg)

| Loaded Overworld geometry in the local Studio server | Before | After |
| --- | ---: | ---: |
| BaseParts | 4,393 | 4,348 |
| Shadow-casting parts | 2,879 | 2,849 |
| Collidable parts | 1,065 | 1,065 |
| Queryable parts | 1,047 | 1,047 |
| Touch-enabled parts | 7 | 7 |

All six no-jump paths succeeded from the arrival area to the two fountain approaches, Rookie Training, the Hall entrance, Color House and Beam Atelier. A local avatar followed the east route in 3.66 seconds at its usual walking speed. Pressing E at Color House opened the Pass Shop and played one click. The native probe verified the fountain collider, water extents, four sculpture facets, shop prompts and thresholds, grounded posts and sign clearance. Its old-position control reproduced the blocked training sign. Both place pairs were built locally. All 104 Hall scripts matched the previous build. Four of the 114 Overworld scripts changed in each pair. Device frame rate, console readability and hosted travel were outside this Studio check. The aggregate ran 333 commands on unchanged inputs, including 29 pure/synthetic suites, 177 mocked-service suites, 99 production compiles and the requested builds. The paired native run used the original unconditional sign check. After review the probe also supported the standalone art place, which has no Hall portal. Its revised standalone run passed in Studio. Studio requested sign-in on the paired rerun. The game binary stayed identical, and Luau controls verified that a missing gateway, missing sign or displaced sign failed the revised paired branch.

## HUD controls and interaction sounds

In Menu > Settings, Quest Tracker and Safe Status can be switched off separately. The Overworld also offers a Minimap switch. These choices last for the current visit. The full Map and Quests tabs remain available. PvP and combat warnings still appear with Safe Status off. Activating the selected tab a second time closes it; selecting another tab switches directly to it.

Gameplay SFX controls the short menu click and the lower-pitched reward confirmation. Buttons, keyboard/controller menu shortcuts and the Nexus kiosks share the click. The confirmation follows a server-confirmed quest, training, boss or gear receipt. A button press alone never plays it. Gameplay SFX OFF and microphone calibration silence both cues. They remain available to players without a microphone.

Before this change, real pointer input already played a click, but pressing B or using the Color House prompt opened the menu silently. A second tap on the active Quests tab also left the menu open. In the rebuilt local Studio pair, a tap opened Quests in the Overworld or Rules in the Hall and a second tap closed it. Each action registered one click. The desktop B and M shortcuts and Color House prompt also played one click apiece. Gameplay SFX OFF silenced them while the menus continued to open.

In Overworld Settings, all three HUD switches were turned off and restored. The actual quest tracker, Safe/PvP badge and minimap disappeared and returned. The full Map and Quests tabs opened while the HUD panels were hidden. [Settings in Studio](images/menu-controls-2026-12-08/hud-settings.jpg)

In the Hall at 666 x 374 touch emulation, hiding Safe Status removed the apron label. Crossing onto the PvP floor still showed the danger warning. The Hall has no minimap setting. In a local Overworld fight, Metronome's three warning ticks and impact played through the updated mixer. After fixture-assisted damage finished the fight, the normal boss service awarded 100 XP and 35 coins and the production client played one receipt chime. Physical controllers, phone speakers, hosted audio permissions and listening alongside a real microphone remain separate checks.

## From boss windup to impact

In a local Studio rehearsal the level-10 player took 23 damage from Whispering Metronome's kick. To check the animation itself, a separate fixture drove the 326-part Metronome rig with the windup, recovery and impact attributes in a controlled order. Both builds used the same camera and full motion. When recovery arrived ahead of its timestamp, the original kicking boot dropped from -12 degrees to neutral for two samples before swinging to +32 degrees at confirmed contact. The updated boot held -12 degrees through both samples and still reached +32 degrees. In an independent canceled cast, the kicking boot in each build relaxed to neutral without striking. [Six matched frames](images/metronome-recovery-2026-12-08/kick-handoff.jpg)

The animation holds an observed windup for up to 80 milliseconds while waiting for the matching recovery data, then relaxes if the impact remains unconfirmed. Tests exercise both arrival orders, early cancellation, the next cast, a freshly streamed rig and reduced motion. The fixture deliberately separated the updates. Hosted packet timing and physical-device recognition remain unmeasured.

## Keeping boss health clear of the Roblox health bar

Taking a Metronome kick dropped the player from 121 to 98 HP. When Roblox showed its health bar, it covered the last digits of the aimed boss's 264/265 HP. The phone HUD now fits the target card between the two top-bar controls. On short screens it puts the boss name and health on the first line and the action on the second. A separate badge still shows damage.

In Studio touch emulation, the full HP value remained legible during and after the kick at 666 × 374 and 567 × 318. At 515 × 291, the 195 × 30 card held both lines at 12 px and cleared the health bar by 12 px. Captain and Conductor's longest checked labels also fit that card in a native text fixture. Physical-phone readability remains open. [Before and after the kick](images/metronome-recovery-2026-12-08/phone-boss-hp.jpg)

## The Chronos workshops from the lower shore

A player can step off the western Chronos plateau onto the lower shore 32 studs below. From there, the dark plinths of three workshops extended 3.90 to 6.16 studs past the cliff. The new limestone terrace supports all three along the water side. Its stepped footing meets the lower shelf, two shallow masonry piers break up the face, and the coping meets the upper plateau at the original elevation. The fourth, inland workshop keeps its existing foundation.

From the same lower-shelf camera, the dark gap under each plinth is gone. Independent visual review found the base and coping readable, though the long wall is still quite plain. In the rebuilt local Studio place, all 12 sampled sill corners had support. Floor and obstruction checks covered 57 positions above and 63 below. Walk-only paths succeeded in both directions on each route. A test avatar also descended around the south end and walked roughly 100 studs along the shore and back. [Matched Studio views of the foundations](images/chronos-waterfront-2026-12-08/terrace.jpg)

The isolated build passed 333 verification commands, including 99 production compilations. All 104 Hall scripts matched the previous private build. In the Overworld only the district builder and the eight far-water rows in the layout changed. This run used desktop Studio. Physical device appearance and frame time remain unmeasured.

On the 1920 by 819 local Studio client, hiding two far-water tiles removed a dark diagonal offshore and restoring them brought it back. Thinning the eight outer tiles from five studs to 0.1 while holding their top at Y = -101.5 preserved the tint and transparency. The line in a 44 by 22 pixel patch fell from 86 dark pixels to two isolated specks in the rebuilt place. Each counted pixel was more than 20 red-channel values darker than its row median in the surrounding water. The nearby animated water uses the original Terrain. [Magnified far-water detail](images/chronos-waterfront-2026-12-08/far-water.jpg)

The separate triangular opening at the foot of the distant western ridge is still visible from one end of the street. Three rays through it struck native Terrain rock on both client and server. With the same camera position and field of view, focusing on the ridge drew a continuous rock surface. Returning focus to the workshops brought the opening back, even after requesting the ridge to stream. A reversible trial raised 96 dry terrain columns by up to 10.5 studs, but the ordinary view still showed the opening. The original voxel channels were restored and the candidate keeps the original ridge. [Camera-focus comparison](images/chronos-waterfront-2026-12-08/ridge-focus.jpg)

## Locating an incoming beam on a phone

In the east speaker lane, a defender facing away from an attacker saw the same BEAM HIT YOU message as when facing them. Part of the beam entered from the lower right, but the shooter was behind the camera. The rebuilt Hall uses the existing hit label next to health to show HIT: LEFT, HIT: RIGHT or HIT: REAR for a confirmed hit from that direction. A frontal or very close hit keeps its original label. The server sends a horizontal bearing sampled at the hit without the shooter's identity, distance or position. The defender's camera can turn while the short-lived label is visible. Mixed hit and dodge feedback has priority.

Two local Studio clients repeated the fight. On the iPhone 7 landscape emulator both reported touch input, a 666 by 374 viewport and 666 by 316 usable GUI. During one camera turn, the cue read HIT: REAR at 2.25 seconds, HIT: RIGHT at 2.51 and BEAM HIT YOU at 2.73. The defender received no additional hit cue between those three samples. Their text measured 58, 62 and 87 pixels wide in a 116-pixel label. The side label can remain appropriate when the shooter first enters the edge of the screen. The front and rear-turn rounds ended at 218 and 217 HP from 284, with no further damage after release. The recent-hit label cleared by the 4.50-second sample during the turn round. Independent visual review found all three labels readable beside health. [Phone frames](images/defender-bearing-2026-12-08/phone-turn.jpg) / [Timed observations](images/defender-bearing-2026-12-08/native-checks.json)

A separate touch-emulator run used a 567 by 318 viewport and 567 by 260 usable GUI. The compact health card showed HIT: LEFT at 44 by 11 pixels inside a 94 by 18 label. The adjacent HP value fit, and the notice shortcut and controls cleared both labels. The defender went from 284 to 230 HP, stayed there after release, and the cooldown measured 5.00 seconds. [Compact left-side hit](images/defender-bearing-2026-12-08/compact-left.png)

The isolated build passed all 333 verification commands, including 99 production compilations. In both private place files only the client and server bootstrap changed, and both embedded changes matched the tested source edits. Twenty-four simulated profile acquisitions/releases and sixteen reciprocal handoffs passed.

The local test drove movement, aim and microphone power by script. Player recognition during physical touch or controller play and behavior under hosted latency remain open.

## Seeing a defender through the solar beam

In the east speaker lane, the level-60 beam cast a yellow halo across the defending player's upper body. A local Studio fixture held the camera, avatar, beam geometry and animation age fixed. Turning off the contact marker or particles left the halo. The largest change came from switching the two lightning strands from Neon to SmoothPlastic. The white core and hit flash remain bright. The two moving gold crests remain visible from the side. [Same cameras, original and revised strands](images/solar-beam-2026-12-08/matched-contact.jpg)

In the firing view, 272 of 408 sampled torso pixels turned pale and brighter at confirmed contact with the original strands, compared with 167 with the revised material. Before contact the counts were 259 and 173. In the side view the contact counts were 47 and 32 of 291. The mask used foreground pixels in the projected torso region, excluding the head. A pixel counted when all RGB channels reached 190 and weighted luminance rose at least 30 above its beam-off value. These counts describe these two camera positions. Independent blind review favored the two matte strands and still saw the white core crossing the chest. Physical phone visibility and player recognition in motion remain open. In a separate Studio client the rebuilt renderer produced 24 matte solar segments and eight Neon tip spokes. [Sample counts and native material readings](images/solar-beam-2026-12-08/measurements.json)

Two Studio clients then repeated the east-lane duel from the rebuilt local Hall. The defender moved 17.34 studs around the speaker. The cabinet blocked the initial beam. Once exposed, the defender went from 284 to 229 HP and stayed at 229 after release. Cooldown measured 4.98 seconds. The shooter's hit frame showed 11 DAMAGE, the opponent name and the overhead health strip. The reviewer saw a more distinct gold edge in this frame, but the speaker, smoke and white impact still hid part of the body. The two duels used scripted movement, aim and microphone levels. Their hit frames fall at slightly different phases. Use the fixed-camera comparison above for the pixel measurements. [Hit frames from the two duels](images/solar-beam-2026-12-08/moving-duel.jpg)

The isolated build passed all 333 local verification commands, including 99 production compilations. In both private place files only BeamVisuals changed among the 104 Hall and 114 Overworld script containers. The 24 simulated profile acquisitions/releases and 16 reciprocal handoffs passed. Hosted travel and physical-device frame time remain separate checks.

## The east gallery from the fighting floor

At player height, the east stand looked much like the west one. From the middle of the Hall the roof read as a horizontal strip, and in the east lane most of the visible canopy was a dark slab. The new roof rises toward an off-center fold. A narrow bronze edge marks its two pitches against the sky. Three braced supports sit over the original piers and are visible from below.

The two-player tablet duel captures first exposed the flat backdrop. For this comparison, a single local Studio client used the same 1179 × 819 iPad landscape viewport, camera transforms and 70-degree field of view before and after. All 20 pieces of the east gallery were present in the candidate. Independent review found the peak visible across the floor and the triangular braces legible up close. The stage still leads the spawn view. The underside remains plain, and these views do not establish how well players orient themselves in a moving duel. [View across the floor](images/hall-gallery-2026-12-08/across-the-floor.jpg) / [View from the east lane](images/hall-gallery-2026-12-08/from-the-east-lane.jpg)

The local Hall went from 534 to 546 parts. All 57 collidable and queryable parts matched in transform, dimensions and collision flags. The fourteen new canopy pieces are anchored and do not intercept movement, touch or ray queries. Nine native ray checks matched, including the mixing desk, rally floor, central flanks, east wall and the air through the canopy. The Overworld package retained the same 114 scripts. Physical tablet frame time and hosted streaming still need measurement. [Native geometry measurements](images/hall-gallery-2026-12-08/geometry.json)

Two local Studio clients then fought at the east speaker cabinet. The first fixture held the defender behind cover; a server-issued movement command did not move the client-owned character. In the repeat, movement on the owning client carried the defender 17.07 studs around the cabinet. The attacker saw BEAM HIT COVER and then 10 DAMAGE while the overhead name and health bar were visible. The held beam took the defender from 284 to 230 HP, which stayed at 230 after release. Cooldown was 4.98 seconds. The canopy edge and braces stayed in frame. Its peak extended just above the screen at the first hit. This used scripted movement, aim and microphone power in a zero-ID Hall. [The two moments in Studio](images/hall-gallery-2026-12-08/duel-at-cover.jpg)

## Reading damage in a tablet duel

At nine studs, the old 45 DAMAGE badge covered the top of the opponent's overhead name. At 24 studs from the flank, the overhead name and health strip cleared the badge, although the bright impact crossed the torso. [Original nine-stud view](images/tablet-duel-2026-12-08/before-nine-studs.jpg)

Two Studio clients repeated the fight with level-60 gold beams at 1179 × 819. In a normal 58-pixel top bar, the opponent card sat at (516, 9) and the damage badge at (1004, 16). Both cleared the fighters' overhead names and health. Across three scripted holds, health stopped changing on release and the observed cooldown was 4.98–5.00 seconds. The side-on health strip still competes with the brightest part of the effect. This run preceded the short-tablet save-warning adjustment. [Three views from the replay](images/tablet-duel-2026-12-08/large-tablet-duel.jpg)

When Studio returns a full-height top-bar inset, the opponent card stays in the first 58 pixels and the damage badge stacks below it. At 900 × 500 the original stacked layout let both a save warning and a queued notice overlap those labels. The Hall now uses the side of the screen for these messages. A change in the inset triggers a layout update even when the viewport stays the same size. The running damage total stays put when the shooter loses aim on the arena floor. The ordinary side-by-side layout needs 718 pixels of inset width. The phone and Overworld damage lanes keep their previous placement.

In the final 900 × 500 Studio camera, one shot used the native top-bar inset. Two shots substituted the full viewport for that single inset query while Studio rendered the real game UI. In the latter shots the opponent card and damage occupied y=9–49 and y=58–84. The visible save warning sat at (16, 248) and the queued voice guidance at (572, 144), both with fitting text. In the photographed replay, the three holds took the defender from 284 HP to 175, 185 and 174 in separate rounds. Health stayed there after release and the observed cooldown was 4.98–5.00 seconds. Both clients used local temporary profiles and scripted mic power and aim. The warning was exercised in the fixture. [Ordinary inset](images/tablet-duel-2026-12-08/short-tablet-native.jpg) / [Stacked inset with both notices](images/tablet-duel-2026-12-08/short-tablet-stacked.jpg)

The isolated source passed all 333 verification commands, including 99 production script compilations. The packaged Hall and Overworld differed from their preceding private builds only in the client HUD script. Physical tablet reach, real microphone input, hosted latency and sustained frame rate still need playtesting.

## Level 60 arena duel

Two local Studio clients fired and received level-60 Beams in the Hall. The first cast hit head-on, taking the defender from 284 to 178 HP. After the five-second cooldown, a cast from the side took them to 68 HP. Damage stopped when each cast ended. Both clients received the beam updates and stop messages. The shooter received 20 hit confirmations across the two casts, and the defender received four incoming-hit cues. The production client and server ran with synthetic microphone power, scripted aim and temporary profiles. An earlier flank shot missed without a recorded direction. It hit on the instrumented replay.

At the 1179 x 819 landscape tablet setting, the shooter's opponent card covered the head in both positions. On the flank, the head projected to x=577-600, y=394-415 inside the card at x=435-745, y=383-423. The damage readout above the card remained visible. In the rebuilt Hall, the 310 x 40 opponent card moved into the top bar at x=516, y=9. It cleared both projected heads and the damage readout. The repeat casts took the defender from 284 to 183 to 73 HP, with no damage after release. Both cooldowns were within 0.02 seconds of five seconds. The bright impact still crosses the torso at close range. The Studio windows clipped the right and bottom of the tablet view. Physical touch controls, two human voices, internet latency and on-device frame time still need a hosted playtest. [Shooter before](images/arena-duel-2026-12-05/shooter-before.png) · [Shooter after](images/arena-duel-2026-12-05/shooter-after.png) · [Defender during the hit](images/arena-duel-2026-12-05/defender.png)

The beam renderer now leaves visible pooled strokes mounted throughout the cast. The instrumented production renderer went from 1,410 redundant Workspace parent assignments to zero over 30 level-60 updates, and from 2,310 to zero at level 100. Distant or reduced effects can hide the parts, and a later cast can show them again. Seven alternating Studio timing pairs found no speedup. Thirty updates took a median 5.90 ms before and 5.97 ms after at level 60, and 10.28 ms before and 10.43 ms after at level 100. Individual paired differences went in both directions. Frame time on a physical device remains unmeasured.

## Lightning along the beam

The original gold beam at level 60 had angular lines several studs outside the shaft. In a matched Studio side view, a bend 13 studs along a 26-stud beam stayed 6.38 studs from the axis at three sampled times. The revised bend measured 1.32, 1.96 and 1.92 studs. A second bend farther along moved by a different amount. The zigzags now change shape as the shot continues. Short branches split away and rejoin the shaft. [Side and firing views](images/beam-lightning-2026-12-05/level-60-comparison.jpg) · [24-frame Studio clip](images/beam-lightning-2026-12-05/level-60-lightning.mp4)

Studio isolation traced the wide white loops to three curved ribbons in the FireBeam texture set. The two core ribbons keep their original opacity. The secondary textures now contribute 12% of their authored opacity, and the slash curves scale to fit the shot. On a wall hit 0.30 studs from the emitter, the slash attachments sat 3.34 studs from the shaft before the close-wall correction and 0.087 studs after it. [Isolated layers](images/beam-lightning-2026-12-05/final-L60-import-isolation.jpg) · [Close-wall comparison](images/beam-lightning-2026-12-05/wall-comparison.jpg)

The new main strands run from levels 40–99. Level 60 keeps its two uneven crests and level 100 keeps its braided core. Branches use the existing effects slots from level 40 through 100. The focused checks cover tint, contact feedback, short hits, effect reuse and the reduced-effects and distance settings. The Studio renders used a local Hall, synthetic casts and fixed camera positions. The final build restored the sampled widths, curves, attachment positions and strand endpoints when the shot extended from the wall back to 26 studs. The motion clip shows that build firing in Studio. Human recognition in combat, real multiplayer latency and physical-device performance still need a playtest. [Original standard tiers](images/beam-lightning-2026-12-05/baseline-standard-tiers.jpg) · [Original reduced tiers](images/beam-lightning-2026-12-05/baseline-reduced-tiers.jpg)

## The Beams button on a portrait phone

With Beams off and no microphone input in the 374 × 666 Studio phone profile, the old HUD showed two OFF labels and an empty waveform between the thumbstick and Jump. The Beams button now says **BEAMS: OFF · Voice chat unchanged** above the specific microphone or protection hint. It stays in place while the empty 152 × 84 panel disappears. On the 260 × 44 button, the two lines measured 213 × 26 pixels. [Before at Nexus spawn](images/portrait-beam-2026-12-05/overworld-baseline-portrait-idle.jpg) · [After at the same approach](images/portrait-beam-2026-12-05/overworld-candidate-portrait-idle.jpg)

In the Hall the same button fit on 374 × 666 and 359 × 690 portrait profiles. On the 1,179 × 819 iPad profile the separate 230 × 84 meter stayed in place. Stock touch reached Cast, Dodge, Sprint and the movement stick on the phone. [Hall before](images/portrait-beam-2026-12-05/hall-baseline-portrait-idle.jpg) · [Hall after](images/portrait-beam-2026-12-05/hall-final-portrait-idle.jpg)

In a separate Studio fixture with synthetic microphone states, the button showed where to change a Roblox setting, when the client was retrying, and when to wait or rejoin. Tapping **Open mic settings** opened Settings. Restoring input returned the live level with Beams still off. The attack and cooldown timers remained visible. [Stalled check](images/portrait-beam-2026-12-05/hall-final-fixture-stalled.jpg) · [Ready with Beams off](images/portrait-beam-2026-12-05/hall-final-fixture-ready.jpg) The client tests distinguish missing, muted, delayed, denied, retryable and restored input, plus active attacks and cooldown. The meter still samples the full tail of an audible input. In a 60-second synthetic silence trace at 60 updates per second, it rotated the 28-value history zero times; the old meter rotated it 1,200 times. A separate 5,190-frame Luau comparison found matching waveform values, heights, colors and elapsed time across silence, speech, reconnect and reduced motion. The trace measures waveform work. Frame rate and real microphone response require separate device testing.

## Reading quests, settings and route directions

On the 567 × 299 desktop profile, the Rookie Training route broke before “NW”, leaving the direction alone on a third line. The new status reads **Follow markers · 184 studs NW**. Destination and directions now use two lines in total. Studio measured the final text at 164 × 24 pixels in the same 183 × 52 label at the original 12-pixel font size. [Original guide](images/player-text-2026-12-05/before-desktop-guide.jpg) · [Revised guide](images/player-text-2026-12-05/guide-final-desktop.jpg)

On the 374 × 666 portrait phone emulator, Settings beam help went from six lines to five and the voice safety notice went from eleven to ten at the same 15-pixel font size. The safety card still covers Roblox moderation, mute and report controls, and the difference between volume-triggered beams and voice chat. Players can scroll back to it. [Previous notice](images/player-text-2026-12-05/before-portrait-settings-voice.jpg) · [Shorter notice](images/player-text-2026-12-05/after-portrait-settings-voice.jpg) · [Roblox voice recording FAQ](https://en.help.roblox.com/hc/en-us/articles/5704050147604-Voice-Chat-Recording-FAQs) · [Roblox strong language rules](https://en.help.roblox.com/hc/en-us/articles/203313120-Safety-Features-Chat-Privacy-Filtering)

The copy review covered spawning and navigation, the six main menus, quest and pass catalogs, plus a source check of NPC dialogue, boss cues, travel and save notices. The changes retain Nick’s stage timers, Team Effort’s contribution and expiry rules, the safe-area limits on passes and which effects only the buyer can see. Save warnings, boost delivery terms and attack telegraphs retain their full instructions. Across 21 screens on the first shortened build and 11 checks on the final two-place build, Studio reported zero sampled labels outside their text bounds. The first shortened build reduced the portrait Settings scroll area from 1,295 to 1,150 pixels with 312 visible. The final Hall check included Rules, Gear, Beams, Settings and Shop. Those builds repeated the idle “Beams OFF” state on both portrait HUDs. [Subsequent HUD correction](#the-beams-button-on-a-portrait-phone) The checks used local temporary profiles. Physical devices, localization and every possible progression or commerce state still need separate coverage. [Quest menu](images/player-text-2026-12-05/guide-final-phone-quests.jpg)

## Finding the two Nexus shops

From the plaza spine, players could reach both counters, but the compact desktop stats card covered the start of both shop names. Looking from the radio, its sign also competed with the Atelier sign. The Atelier now has a raised shop name and a separate **Gear & Beam Color** sign above the yellow calibration bench. Across the plaza, **Color House** sells passes and timed boosts. It has a plum facade, folded awning and six enamel color samples behind the counter. Its sign becomes readable as the player approaches from the radio. [Atelier before](images/nexus-stores-2026-12-05/before-atelier-street.jpg) · [Atelier after](images/nexus-stores-2026-12-05/final-atelier-street.jpg) · [Pass shop before](images/nexus-stores-2026-12-05/before-colour-street.jpg)

The Studio probe reproduced HUD overlap at both former sign positions. It also reproduced the first redesign’s pulse emblem crossing the Atelier subtitle from two camera positions. Moving the emblem to the right doorjamb cleared both views. The signs and subtitles were visible from the street in the iPhone 17 Pro landscape emulator. [Atelier phone view](images/nexus-stores-2026-12-05/final-phone-atelier-street.jpg) · [Pass shop phone view](images/nexus-stores-2026-12-05/color-house-final-phone-street.jpg)

On the landscape phone emulator, the Beams control covered the end of the original counter action. **Browse passes** fits beside it. The sign and prompt both say **Color House**. Tapping the stock prompt opened Pass Shop with a zero-coin wallet. The Studio probe checks both strings, the action and the destination tab. [Shop after tapping](images/nexus-stores-2026-12-05/color-house-final-menu.jpg) [Original counter prompt](images/nexus-stores-2026-12-05/final-phone-colour-native-prompt.jpg) · [Revised counter prompt](images/nexus-stores-2026-12-05/color-house-final-native-prompt.jpg)

The two approaches retained their original collision geometry and nine-stud interaction range. The routes from spawn to the Atelier and pass counter measured 86.7 and 68.3 studs respectively and required no jump. The release verification report now fingerprints Master Overworld source, generators and Roblox models. A regression changes one file of each type during a run and checks that the report rejects the result.

## HUD clicks and the Nexus receiver

A shared HUD button now gives a quiet click and a short gold ring at its center. The ring belongs to the HUD, so closing or rebuilding the menu does not erase it before the next frame. A press acknowledges the control; the existing state or server response tells players whether an action succeeded. Gameplay SFX OFF silences clicks, and reduced effects or Roblox reduced motion suppress the ring. Clicks are quieter while the microphone detects voice and silent during mic calibration.

The physical Nexus receiver behaves differently across builds:

| Build | What a player can do |
| --- | --- |
| Studio rehearsal | Hold to collect 10 session-local coins. The prompt changes to **Collected today** and names midnight UTC. Leaving discards temporary progress. |
| Separate QA universe | Claim up to 10 coins once per UTC day. Wallet and claim date share one fenced save. The update credits the current session and requests an autosave. An unavailable save, active test session or full wallet leaves the claim available. |
| Private release candidate | Use **Nexus Radio** to find the CHRONOS dial west of the receiver. Both new place writers preserve a claim date if one exists. Daily payouts stay disabled here while older writers can erase that date. |

In Studio, a 120 ms hold at the local receiver paid zero; a 650 ms hold paid 10 and a second full hold left the wallet at 10. Desktop clicks opened the menu, selected Settings and closed it. The 18-pixel ring remained centered at the former Close button for ten sampled frames after the menu disappeared. With Gameplay SFX OFF the same action still showed the ring and registered zero sound events. With reduced effects ON the click played once and the ring stayed hidden. [Frame before Close](images/reward-feedback-2026-12-05/before-close.png) · [First frame with the menu closed](images/reward-feedback-2026-12-05/after-close.png)

In a disposable Studio Overworld, we wired the receiver as the private build does, with its daily payout callback absent. The place kept its zero IDs and temporary profiles. Holding **Listen** showed the Chronos directions and left the balance at zero. A stock avatar walked the 36 studs west to the CHRONOS dial without jumping. Holding the dial selected **Chronos District crystal** and displayed **156 studs NW**. This tested the route one player sees. A pair of players still needs to try meeting there without coaching. [Radio directions](images/reward-feedback-2026-12-05/radio-directions.jpg) · [Guide after tuning the dial](images/reward-feedback-2026-12-05/chronos-guide.jpg)

In a fresh zero-ID session with Gameplay SFX OFF, the local receiver still displayed **+10 local coins** and the wallet showed 10. The client reported SFX OFF immediately before and after the claim. [Muted claim receipt](images/reward-feedback-2026-12-05/muted-claim.jpg)

The isolated daily simulation covered a second claim, a backward clock across rejoin, midnight rollover, a full or nearly full wallet, failed saves and lost responses, and a visit through the Hall. Repeating the test with the extracted start-v27 profile code retained the coin balance but erased the date. Production activation requires a compatible rollback floor in both places, control of older serving writers, and a hosted QA claim, rejoin and round trip on separate storage.

The full clean-source run passed 29 pure/synthetic suites and 177 mocked-service suites, compiled 99 production scripts and built the review places. Both real place IDs and an invented isolated pair passed offline packaging checks. A separate in-memory exercise of the private place files and archived start v27 passed 48 cross-place handoffs for the existing quest, gear and wallet fields. Physical phone/controller input, speaker balance, real microphone use and hosted persistence remain open.

The existing creator review supplied two playtest ideas. Oddblock checks whether an action reads with sound muted. MomentumCash asks what two friends can do together on joining. We used the first to test the menu and the second to give the radio one named crystal where players can meet. The currency grant and exact click treatment are project decisions. The vault records sampled playback of 15 clips, and covers part of each original date window. [Oddblock mute check](https://www.tiktok.com/@oddblockstudios/video/7709927459428273421) · [MomentumCash friend check](https://www.tiktok.com/@momentumcash/video/7710537626792512799) · [Two-person playtest](AUTOMATIC_VOICE_PLAYTEST.md#can-two-new-players-find-each-other)

## Finding the Overworld portal from a fresh Hall spawn

The previous direct-join welcome told players to wait for their shield, but waiting on the apron still leaves PvP off. Studio confirmed the player was safe on either side of shield expiry at spawn. Walking over the blue line enabled the arena and walking back disabled it. Direct joins now name both the boundary and shield timing. Returning players also get the portal's location behind spawn. An 80-character candidate still hid its last word behind a scroll cue. In the shorter direct-join fixture the two lines occupied 215 by 28 logical pixels; the scroll hint stayed off. [Direct-join notice](images/hall-arrival-2026-12-05/direct-join.jpg)

On the iPhone 7 landscape profile, a half turn at spawn revealed the arch but cropped its destination name above the viewport. The upper board now identifies Nexus City from the floor. The arch header reads **OVERWORLD PORTAL** from up close. Both are on existing geometry. In the full Studio device window the Beams button also hid the end of the native portal action. The Hall prompt now shifts on compact landscape touch layouts and returns to the default position in portrait or when players switch to a controller or mouse. The shift applies only to the paired Hall gate.

The native sign check passed both forward-facing entrance labels and the Overworld destination after a half turn. Returning the sign to its old layout failed the destination check. The iPhone 7 landscape device window showed the full action, and a 650 ms emulated touch hold completed the same-place rehearsal. The iPhone 13 Pro Max landscape profile also showed the full action. In iPhone 7 portrait the action remained readable at its normal position, although HUD buttons covered part of the physical arch lettering. These were Studio device profiles. Hosted transfer and physical-device validation remain open. [Original view after the turn](images/hall-arrival-2026-12-05/before-phone-rear-turn.jpg) · [Destination on the arch](images/hall-arrival-2026-12-05/after-phone-rear-turn.jpg) · [Original touch action](images/hall-arrival-2026-12-05/before-phone-native-prompt-approach.jpg) · [Corrected touch action](images/hall-arrival-2026-12-05/after-phone-native-prompt-approach.jpg)

## Coastal palms on the harbor road

At the coastal turn, three trees looked like bare posts with small green dots suspended above them. Hiding their 18 leaf parts in Studio removed the dots. The western group used the same geometry. Across all six trees, native measurements put each old leaf's long-axis diameter at 0.43–0.59 studs, although its authored length was 8.86–12.31 studs.

The six crowns now use two layers from the supplied Kenney palm, rotated and scaled to meet the top of each leaning trunk. This replaces 36 leaf parts with 12. Six walking segments, 24 trunk rays, the six trunk and planter transforms, and the clear road beam lane matched the original in a disposable Studio playtest. Removing a whole crown or one of its two leaf layers failed the native check. Restoring each passed. Five sightlines to the lighthouse lantern cleared the new crowns. The lighthouse and road sign stayed visible in the reviewed desktop and landscape phone-emulator views. Physical-device frame time and hosted streaming remain unmeasured. [Before](images/coastal-palms-2026-12-05/before-palm-turn.jpg) · [After at the same camera](images/coastal-palms-2026-12-05/after-palm-turn.jpg) · [Landscape phone emulator](images/coastal-palms-2026-12-05/after-palm-iphone-road.jpg)

## From the Garden ramp to Stormbreak Coast

At the bottom of the Garden ramp the player faced the volleyball court. The harbor road was reachable, but the ground gave no indication of which side to take. A pale limestone walk now follows the dry shoulder around the court. A sign at the ramp marks the branch and a second sign points left when the walk reaches the coastal road. The lighthouse comes into view after the turn. [Original ramp view](images/stormbreak-route-2026-12-05/before-ramp-exit.jpg) · [Same camera after the change](images/stormbreak-route-2026-12-05/after-ramp-exit.jpg)

The first sign placement put the wording behind the HUD and let the avatar walk through the boards. In the final zero-ID Studio place, four walking approaches stopped 0.61–0.67 studs short of the boards’ center planes. None of the 277 sampled steps intersected the avatar’s head with a board. The route probe checked 315 pavement samples over seven segments, the court boundary, road join and both arrows. Reversing the first arrow failed the probe. Restoring it passed. [Desktop branch decision](images/stormbreak-route-2026-12-05/after-desktop-branch.jpg) · [Landscape phone emulator at the road](images/stormbreak-route-2026-12-05/after-phone-road.jpg)

In Studio a stock-speed avatar reached 13 checkpoints from the Garden ramp to the harbor approach without jumping, with 28.04 seconds of measured walking. The extended volleyball play area contained zero new colliders. Independent visual review found both arrows readable near their decisions with the ordinary HUD visible. The lettering is small at a distance on the compact desktop profile. Unassisted navigation by a new player, physical phone performance and hosted streaming remain open.

## Stormbreak terrain in the private Overworld

The previous private Overworld wrote the ocean, then stopped at a Studio-only assertion inside the cove generator. The three subsequent ridge ranges never ran. The zero-ID Studio build passed that assertion, which hid the defect in local play. The server bootstrap already restricts the runtime, universe and place before starting map generation.

A Lune replay deserialized the old and new place files and ran their terrain code with their configured identities and a recording terrain API. The old private file failed after one ocean fill and zero cove or ridge writes. The corrected private file and both Studio files each produced one cove and 86 ridge chunks (30 west, 29 north, 27 east), with the same sampled occupancy total. The build regression covers private, isolated-QA and local targets, plus rejected runtime and place identities.

In the rebuilt zero-ID Studio place, 11 no-jump route legs connected Nexus to the lookout. The avatar walked through the harbor gate and down and back up the cove, ending each walk within one stud of its target. Four shoreline profiles, four open-water controls and ten raised terrain samples across all three ranges matched the previous Studio file. Independent review of matched player-height cameras found the same harbor structures and shoreline. A hosted private arrival still needs to confirm terrain streaming on a real client. [Stormbreak Cove in the corrected Studio build](images/stormbreak-2026-12-05/cove.jpg)

## Overworld return travel from the Map tab

On a fresh level-one spawn in the previous zero-ID Overworld, the first D-pad Down from Map selected the scrolling panel. A jumped the avatar without starting travel. Two Down presses were needed to reach the travel button, and Up from the button selected Quests. [Original focus](images/nexus-map-travel-2026-12-05/baseline-first-down.jpg)

In the corrected Overworld rehearsal (`562600500a33`), the greeting named Nexus City and pointed north to the training courts. Studio's Xbox controller emulator opened Map with Y, four Right presses and A. One Down selected **Travel to PvP Arena**, Up returned to **Map**, and Down then A closed the menu and started the five-second channel. The avatar registered zero jumps and received the same-place rehearsal result. In the matching Hall file, the same sequence from Rules selected Travel to Overworld, returned to Rules and completed the local channel with zero jumps. The player used the ordinary menu. This session exercised emulated Gamepad1 input and local travel, with physical controllers and hosted arrival still to test. [Corrected focus](images/nexus-map-travel-2026-12-05/final-first-down.jpg)

## Gamepad travel from both worlds

On the original Hall rehearsal, pressing Down once from Rules selected the whole scrolling panel. A jumped the avatar there. At the cyan arch, holding X while the game menu was visible also began a world transfer. [Original and corrected Rules focus](images/controller-travel-2026-12-02/first-down.jpg).

In the corrected zero-ID pair (`fae3fe09054b`), Studio's Xbox emulator generated Gamepad1 input. From a fresh Hall spawn, Y opened Gear. Two Right presses and A opened Rules. One Down selected Travel to Overworld, Up returned to Rules, and Down followed by A closed the menu and started the five-second channel. The avatar stayed grounded. At the physical portal, opening Rules during an X hold cancelled the hold. Closing Rules while X remained held produced no transfer. A fresh X hold succeeded; another attempt cancelled when the avatar walked about four studs. [Physical prompt with Rules open and closed](images/controller-travel-2026-12-02/portal-prompt.jpg).

From the Nexus spawn, the avatar approached the reciprocal portal using the sticks. Holding X for 390 ms with Gear open produced no request. Closing Gear and holding X again showed the channel and then the same-place rehearsal result five seconds later. These tests verify local input, UI focus and server channel behavior. Cross-server arrival, real headsets, and physical Xbox and PlayStation controls still need private-client tests.

## Walking past the Nexus and Academy planters

The matched east-plaza camera showed one grass sphere beneath a plaza tree and two smooth spheres in the rectangular bed behind it. The final zero-ID Overworld rehearsal (`c5e768db64a9`) replaces fourteen spheres with ten plants, each with four visual unions. The four shades and unequal foliage masses are visible from the approach, with the taller buildings and fountain still visible in the distance. Fine dotted seams can be seen close to some facets. [Before and after at player height](images/nexus-planters-2026-12-02/plaza-desktop.jpg), [phone profile](images/nexus-planters-2026-12-02/plaza-phone.jpg) and [detail](images/nexus-planters-2026-12-02/shrub-detail.jpg).

Studio checked all 1,200 transformed source vertices against the actual soil surfaces. Each of the forty crowns sits 0.042 to 0.090 studs into its bed. The nearest sampled vertex to an edge had at least 1.06 studs of clearance. Five floor probes and twenty head-height rays matched the original routes. The avatar walked all eight legs without jumping, and the line-of-sight-dependent Chronos “Attune crystal” prompt appeared with the normal camera on the phone emulator. The checker rejected a lifted plant and a queryable leaf before passing again on the restored scene.

The two local Overworld files with foliage weighed 1,614,797 bytes for the first bake and 1,292,691 for the reduced version. The original place was 1,067,980 bytes. The PvP Hall file retained its original SHA-256. Low-end frame timing, memory use and actual touch-device play remain open. [Asset provenance and build command](ASSET_INVENTORY.md#plaza-and-academy-shrubs).

## Caldera summit and southern bridge

On the original bridge at X195, a standing avatar walked through the visible guard and dropped 19.07 studs. The first solid replacement blocked a low ray, but the same avatar stepped over it at 2.8 studs. In the final zero-ID Overworld rehearsal (`0a5faa48123a`), the copper cap sits 3.822 studs above the deck. With automatic jumping enabled, holding W toward either edge stopped the avatar. The Studio touch joystick repeated both stops. The character stayed in Running throughout all four trials. The center walk from the Garden to Ignis took 16.97 seconds and ended at full health. [Bridge comparison](images/caldera-summit-2026-12-02/southern-guard.jpg) and [emulated touch stop](images/caldera-summit-2026-12-02/touch-stop.jpg).

At the exposed span, cross-bridge rays 1.5 and 3.5 studs above the deck hit the iron body and copper cap respectively. Rays at 4 and 5.4 studs cleared both edges. The finish generator still emits 1,098 parts. The test rejects removing collision, leaving a side gap, shortening the span, restoring the low cap or raising it into the beam clearance margin.

The new summit replaces three stacked skirts with sloping rock faces around a recessed vent. Studio sampled 3,000 downward rays, including 2,040 in the inner footprint with no holes. The shrine validator passed 130 ramp rays, 12 landfall rays, 64 tether elements and 36 guide waypoints. [Matched desktop approach](images/caldera-summit-2026-12-02/summit-approach.jpg) and [phone-profile approach](images/caldera-summit-2026-12-02/summit-phone.jpg).

Open checks include physical touch and controller feel, low-end rendering, and review of the lower lava channels and neighboring blocky formations as separate scenery. The bridge results cover ordinary walking across the tested southern span.

## Finding the Captain’s gap while aiming

At level 70, the harbor approach put Seagull Siren Captain under the ordinary phone reticle. Fifteen server beam updates took him from 1,100 to 918 HP. When the player stood in a Twin Sirens lane, the strike took 47 HP. The near-horizontal view squeezed the marked strips into a thin band near the avatar’s feet. Both warning labels said “Find the center gap.” An independent reviewer could read the words but could not identify the safe side from that frame. A replay at the same approach showed that walking about five studs toward the gap preserved all 328 HP.

The warning now locates the gap relative to the player’s camera, using the perpendicular between the committed lanes. The direction can change as the camera turns. Inside the gap the cue becomes “Stay in the clear.” At a lane end, in the margin just past its edge, or with incomplete geometry the HUD retains the general warning. The player chooses a walkable route toward the indicated side.

On the final local Overworld (`6abb90ac4d9d`), the player crossed through the gap during a single Twin Sirens warning. The initial lane showed “Gap left.” After the crossing and a camera turn, the opposite lane showed “Gap back-right.” The measured horizontal direction at that point had equal rightward and backward components. The zone label and tracked guide both fitted on the 666 × 374 landscape phone profile. Standing in the second lane cost 47 HP. The warning expired and the guide returned to “Keep aiming.” [Matched approach and diagonal views](images/stormbreak-2026-12-02/gap-bearing.jpg)

In a separate final phone encounter the player stopped in the gap, kept all 328 HP at impact, and reduced the Captain from 1,100 to 1,000 HP. On the 1919 × 1079 Xbox One profile, the back-right bearing fitted in the guide and zone status with gamepad mode active. The independent reviewer could read the direction even when the aim card was out of view. The smallest abbreviated guide layouts also have automated text-selection coverage. Unaided reaction on a physical phone and controller remains a playtest gate. [Safe gap on phone](images/stormbreak-2026-12-02/phone-safe-gap.jpg) · [Xbox diagonal](images/stormbreak-2026-12-02/xbox-diagonal.jpg)

A separate Cutlass Broadside test covered the melee attack. Standing within the marked strip cost 59 HP and triggered knockback. Walking back about six studs cleared the strip and preserved all 328 HP. Those trials used a synthetic beam aimed at the Captain’s core. The Twin Sirens approach used the normal reticle. Both ran in local Studio with synthetic voice input and scripted character movement. [Standing and retreating during Broadside](images/stormbreak-2026-12-02/broadside.jpg)

## Aurelia’s entrance, galleries and beam sightlines

The local Overworld rehearsal with source prefix `3c450b43c4cf` has a nine-stone east arch and five perimeter galleries. The desktop and iPhone 7 landscape emulator comparisons use matching cameras for the original and rebuilt arena. All twelve spring stones intersect their capitals in the final Studio model. The 32 solid finish parts, 35 seat tiers and four original cover blocks retain their physical properties. Some tier undersides are still visible from the west passage. [Desktop comparison](images/aurelia-coliseum-2026-12-02/comparison-desktop.jpg) · [Emulated phone comparison](images/aurelia-coliseum-2026-12-02/comparison-phone.jpg)

On the normal follow camera, the entrance walkthrough had clear camera-to-head rays at all 30 inbound and 29 outbound samples. During Aurelia’s three-lane strike, a level-20 player firing a yellow beam took 22 damage in a marked lane. At impact the player had 122 of 144 HP and Aurelia had 304 of 350 HP. The beam brought her to 281 before it ended. The independent visual review could distinguish the three dark lane borders, the safe gaps and the boss status. The beam used scripted input on a local Studio client. Physical phone frame pacing, human voice activation and live latency still need a real-device playtest. [Strike during beam fire](images/aurelia-coliseum-2026-12-02/final-live-anthem-lanes.jpg)

The avatar walked into the west passage on all five tested approaches and walked back out from the center without jumping. All 25 upper-tier probes found support and clearance. Rays to Aurelia cleared all 32 sampled firing positions. All four cover blocks stopped a center ray and allowed shots through both flanks.

## Two players firing during Anthem Lanes

The compact desktop test revealed a layout collision. At 568 × 300, the boss card covered the entire coin label. Its rectangle overlapped the player profile by 127 × 40 pixels. The revised card and damage number occupy two separate rows in the Roblox top inset when the centered card would cover the profile and there is enough space. During a final replay at the same size, the boss name, health, lane warning, damage, coin count and a staged notice all fitted together. Looking away and reacquiring the boss moved the active damage number between the usual and compact positions. Widening the window mid-beam restored the wide layout. Windows without a usable inset keep the earlier positioning and may still show the overlap. [Original compact view](images/boss-floor-warnings-2026-12-01/compact-profile-before.jpg) · [Rebuilt compact fight](images/boss-floor-warnings-2026-12-01/compact-profile-fight.jpg)

In a separate final-build iPhone 7 landscape replay, Studio reported touch enabled at 667 × 375. The boss name, health, damage and warning fitted while the thumbstick, jump and combat controls stayed visible; standing in the lane cost 22 HP. This was one Studio client with synthetic mic input. [Emulated phone fight](images/boss-floor-warnings-2026-12-01/iphone7-profile-fight.jpg)

Two local Studio clients engaged Aurelia using their separate level-20 Beams. Both received visual updates from each shooter, and the server credited both players. The player who stood in the center lane fell from 144 to 122 HP. The other player, already in a gap, stayed at 144. In a second fight the first player walked sideways into the gap and both retained 144 HP. At resolution the moving player was 3.73 and 4.27 studs from the adjacent lane centerlines, each 1.75 studs from its edge to its center. Both beams were active and each player had dealt 47 damage. The moving player saw “Step between lanes” change to “Stay in the clear.” The other player saw “Stay in the clear” throughout the warning.

The two gold beams and lane borders were visible together on desktop. Aiming at Aurelia’s torso showed her name and current health even when her headplate was above the camera. The smaller client measured 567 × 299 with touch disabled. It used the normal combat code with scripted arming, aim, microphone power and character movement. A physical phone, human voice and internet latency remain separate checks. [Desktop view during simultaneous fire](images/boss-floor-warnings-2026-12-01/aurelia-two-client-warning.png)

## Spotting and acting on the trainer warning

On an emulated 667 × 375 iPhone 7, the coral “MOVE OR DODGE” text occupied the full 15-pixel height of its status strip. The revised strip uses bold cream lettering on burgundy during a trainer windup. The glyph bounds still measure 114 × 15 on the phone and 104 × 13 on the 1920 × 819 desktop viewport. Three samples during the 1.1-second warning fitted on both profiles. The normal zone colors and font returned after resolution.

An offline Studio fixture started the Rookie’s server-side warning. A scripted tap on the visible Dodge control arrived 0.415 seconds before the deadline. The server started the dodge 0.251 seconds before the deadline and measured the player 5.88 studs from the center at resolution, outside the 4-stud circle. The player kept 100 HP. Staying put cost 8 HP. This establishes that the emulated touch control can execute the advertised action. A first-time player on a physical phone still needs to judge whether the warning catches their attention soon enough.

In matched screenshots, sampled text-to-background contrast rose from about 3.2:1 to 9.9:1 on the phone and 3.5:1 to 8.6:1 on desktop. These are measurements from the captures. [Matched desktop and phone views](images/trainer-models-2026-12-02/trainer-warning-matched-comparison.jpg) · [Dodge and standing control](images/trainer-models-2026-12-02/trainer-phone-dodge-control-comparison.jpg)

## Reading a trainer strike

In the original local Overworld, all three fighters held their arms still for the full 1.1-second warning. In the rebuilt place, Studio recordings show their guard, windup, release and return to guard. The Rookie, Brawler and Elite dealt 8, 18 and 32 damage respectively. Moving the test player beyond the 32-stud training radius during each windup cleared the ring, returned the fighter to guard and dealt zero damage. [Recorded strike phases](images/trainer-models-2026-12-02/counterstrikes.jpg)

On Studio’s 667 × 375 iPhone 7 landscape profile, the Rookie’s ring and “MOVE OR DODGE” warning were visible before impact. Health fell from 100 to 92 and “TRAINER HIT” appeared. Arm motion is subtler at this distance. The Brawler’s headset band now joins the ear pads, and the ivory ankle cuffs show above the existing shoes. The widest measured shoe-corner intersection with the ground was 0.162 studs. These were local single-client fights with controlled player placement. Two real players and a physical phone are still needed to check warning readability under network delay. [Phone sequence](images/trainer-models-2026-12-02/rookie-phone-actual-sequence.jpg) · [Matched outfit views](images/trainer-models-2026-12-02/trainer-outfit-matched-comparison.jpg)

## Four Rookie fights from the edge of the court

A fresh level-one player stood about 14 studs from the Rookie training home. The original guide switched to walking directions on knockout, even as the reward showed Fighters 1/3. With the revised guide, both the recovery cue and 1/3 progress fit in the iPhone 7 landscape card. The first knockout awarded 48 XP and five coins. The Rookie returned with 80 HP after six seconds, the guide switched back to combat guidance, and a subsequent cast dealt damage. [Matched knockout views](images/rookie-court-2026-12-01/rookie-knockout.jpg)

Across four consecutive knockouts, the challenge count went 1 → 2 → 0 → 1 and the coin balance reached 20. The third reward showed 82 XP, including 34 bonus XP for renewing the challenge. All four receipts fit. The player ended the final trial at level 3 with 9 HP. This was a zero-ID Studio run with temporary progress, scripted movement and aim, and synthetic microphone readiness and power. It exercised the normal client activation and server damage, retaliation, knockout, reward and recovery paths. Actual speech, proximity chat, network conditions and saved progress still require separate checks. [Physical phone playtest](AUTOMATIC_VOICE_PLAYTEST.md#first-rookie-fight-on-a-physical-phone)

## From the fountain to the first fight

Tapping GUIDE on the iPhone 7 Studio profile produced a 184-stud northwest route. The original pale markers blended into the Academy sandstone. The final zero-ID Overworld rendered all 18 markers at the first turn in opaque bronze. Existing gold, Route Lights and PvP tints have regression coverage for other surfaces and route states. The first-turn camera was fixed for visual comparison. The original route was walked with emulated touch input.

At 15.9 studs from the training home, the old card still gave walking directions. At the same player position in the rebuilt file, the Rookie had a clear sightline and stood 12.9 studs from the beam origin, inside the level-one launch preview of 17.9 studs. With microphone input unavailable the card read “Check the Beams button” and “Fighters 0/3”. Four route markers remained. An emulated joystick moved the player outside the court to 43.2 studs, where the distance and northwest direction returned. The synthetic beam attempt on the baseline produced no acknowledged hit. A physical phone and a voice-eligible player are still needed to confirm the experience through a microphone-driven KO. [Phone captures](images/rookie-court-2026-12-01/rookie-route-and-range.jpg)

## Hall spawn on the iPhone 7 landscape profile

The old direct-join welcome needed 21 logical pixels of scrolling. We displayed the old and revised server strings in the same native notice widget with saving disabled. The revised text occupied two lines and used a 44-pixel canvas in a 44-pixel viewport. The fixture still showed temporary progress. This comparison exercised the real renderer with injected join copy. [Matched direct-join messages](images/hall-and-harbor-2026-12-02/hall-join-notice.jpg)

In a separate fresh Play run, the packaged zero-ID Hall showed its saving-disabled notice first. Its portal-arrival guidance then displayed for 4.07 seconds and cleared without scrolling. The old rehearsal guidance remained in the final capture, 22 seconds after Play. A touch-emulated joystick moved the player 21.1 studs across the blue line at 100 HP and the zone badge switched to PvP. The Overworld arrival already fit and cleared in 4.16 seconds. Physical phone input, human comprehension and a real two-place round trip still need testing. [Timed Hall captures](images/hall-and-harbor-2026-12-02/hall-first-20s.jpg)

## The ocean seen from the high shrine

A fixed reverse view from Astral showed a solid turquoise strip beyond the rippled water. Turning the nine backdrop tiles magenta in a disposable client turned the strip magenta while the adjacent water stayed blue. The chosen tile color is RGB (100, 148, 171). On Studio Automatic the distance between the two sampled RGB colors dropped from 58.0 to 21.2 in the trial. Reopening the rebuilt place gave 14.8 in the same areas, with the moving near water sampled at a different instant. All nine authored tile colors and the Terrain water settings were verified in this fresh session. On desktop graphics level 3 it dropped from 79.7 to 13.2. These are color measurements from the paired images. The Stormbreak lookout did not expose this strip at its lower elevation. A faint geometric join remains at the high shrine. Physical-phone rendering is unverified. [Matched Astral views](images/astral-viaduct-2026-12-01/distant-water.jpg)

## The Astral shrine landing

The ascent used to end at a bare purple slab, with the silver edge stopping partway to the island. In the first trial, a short rectangle of paving looked like a mat. The final two slate sections meet beneath the direction arrow and continue to the shrine. Two stone brackets now join the landing to the island below the deck. The fourteen decorative pieces are anchored and excluded from touch, collision and beam queries. [Original and final approach](images/astral-viaduct-2026-12-01/shrine-landing.jpg)

The zero-ID Studio fixture passed 130 ramp probes, 12 landing probes, 64 tether checks and a 36-waypoint walking route. Four no-jump traversals passed on the two sides of the crystal. All 84 floor samples stayed on the original 64.08-stud deck. Eight chest-height sightlines remained clear, and both lanes had sight of the crystal inside its nine-stud interaction range. Shortening one paving section by 0.2 stud failed the continuity check. Restoring it passed. A keyboard hold at the crystal attuned the region from one lane. The same prompt then offered the boss guide from the other lane. Independent visual review covered desktop and emulated iPhone 7.

## Reading the Hall entrance on a phone

From the matched scripted spawn view on the iPhone 7 Studio profile, the stats panel covered about 85% of the original warning’s projected text area. The revised sign is raised above the panel and closer to the walking lane. It now reads “CROSS LINE FOR PvP.” The sign and its new braces are decorative. The two original solid posts retain their positions. Matched captures on iPhone 7 and iPhone 17 Pro landscape show the full warning. At the crossing the top of the title can leave the view, while the instruction and the PvP status badge remain visible. [Studio comparison](images/hall-and-harbor-2026-12-02/apron-warning.jpg)

The warning cleared the nearest measured control by 25.6 logical pixels on iPhone 7 and 44.5 on iPhone 17 Pro. The Roblox system menu was closed for both captures. The client fixture in `tests/StudioHallEntrancePhone.luau` passed on the small profile, failed when the plate was temporarily returned to its old position and size, and passed after restoration. These were Studio profiles. A follow-up capture of the full Studio window confirmed the native Roblox menu also clears the warning. A pointer hold on the emulated touch portal completed the local rehearsal. Physical phone readability, comprehension and cross-place transfer still require a playtest. [System controls and portal evidence](RELEASE_HANDOFF.md#checking-the-hall-portal-on-touch)

## Nexus trees and Garden palms

Six plaza planters now use broadleaf trees and the east overlook has three spreading pines from the supplied KayKit pack. The ground shrubs in the plaza still share the planting beds. A close Studio view showed the three overlook trunks meeting the soil. Their measured footholds agreed with the bed surface within 0.001 stud. The nine models use 18 visual unions and nine solid trunk colliders. [Matched plaza and overlook views](images/nexus-trees-2026-12-02/plaza-and-overlook.jpg)

Eight palms now have divided leaves and ringed bark. Native checks compared the original trunks’ sizes, transforms, materials and collision flags against the authored layout. The direct child bark sleeve stays aligned with the physical trunk. Both the foliage and the sleeve allow beam queries to pass. The six separate palms on the coastal road received their own [crown update](#coastal-palms-on-the-harbor-road) on December 5. [Matched desktop and phone-profile palm views](images/nexus-trees-2026-12-02/date-palms.jpg)

Eight no-jump walks on the four adjacent routes took 0.80–1.95 seconds. The 36 floor samples and 16 sightline probes matched the previous map. A constrained physics probe hit the two trunk types at 3.57 and 3.44 studs of travel. Disabling just the respective collider let the probe travel 6.86 and 6.88 studs. Removing a crown and turning a palm bark sleeve sideways each failed the native regression. Restoring the fixtures passed all nine tree, eight palm and 36 trunk-ray checks.

The Studio rehearsal used zero universe and place IDs. The reopened Rojo place displayed the embedded art on desktop and in the iPhone 7 landscape emulator. A separate reviewer inspected both profiles. Physical-phone frame time and public-client delivery remain unmeasured.

## Concert stage and harbor lighthouse

Eight paired Studio views covered the Hall at spawn, rally, midfloor and center, on desktop Automatic graphics and the iPhone 7 landscape profile. The waveform stage was visible from the center on desktop and from spawn on the phone profile. Desktop Automatic culled the distant stage at spawn and midfloor. The nearer lighting booms remained visible from spawn. At that checkpoint the normal small-phone HUD obscured part of the physical “Cross the line” sign. A subsequent entrance-board correction is documented above. [Matched Hall views](images/hall-and-harbor-2026-12-02/hall-stage.jpg)

The paired Hall has 532 parts, including its original 57 collision and query surfaces. Their positions, sizes and flags matched the baseline. Native checks covered 136 floor samples, nine beam routes and the 33-stud walk to the rally. The integrated Overworld portal completed a 5.40-second local rehearsal from inside its prompt range. The standalone Hall passed eight walking routes, eight rail jumps and a local practice round trip. Lifting a lighting mount one stud caused the support check to fail as expected. The linked Hall HUD, Settings and welcome now identify the Overworld exit. The standalone place keeps its training exit.

Stormbreak’s original flat lantern cap now supports a pitched copper roof. Native rays struck both halves of all eight faces at two heights each. Removing the new lantern assembly failed the roof check. Restoring it passed all 32 probes, four navigation routes and the existing beam, deck and guard checks. The assembly adds 55 anchored pieces, including 16 solid roof facets. The comparison uses identical cameras; the Captain moved between exposures. No physical-device frame time was measured. [Matched Stormbreak views](images/hall-and-harbor-2026-12-02/stormbreak-lighthouse.jpg)

## The watchmakers’ row in Chronos

From the workshop walk, the old tower roof rose at its outside edges and dipped beneath the lightning rod. Its blue metal slopes now meet above the clock dial and span the cornice. A ridge cap and bronze socket support the finial at its original height. In Studio, downward rays hit the revised roof at 35.38 studs near the ridge, 32.63 halfway down and 29.95 near the eave, relative to the tower base. The original roof failed the same slope check.

The escapement below the dial has six bronze spokes, an open brass rim and a balance weight. From the matched Studio camera the spaces between spokes remain visible as the wheel turns. The local wheel advanced 21.58 degrees over a 1.2-second sample. The face uses 16 additional static UI instances and reuses the existing tween. Physical-device frame time remains unmeasured. [Clock tower before and after in Studio](images/chronos-workshops-2026-12-01/clock-tower.jpg).

Two tall workshops now have glazed doors at balcony height. The two shorter ones have attic windows, and their side elevations have framed glazing. A double-faced trade clock marks the central watchmaker. A paved walk connects the three western fronts and branches to each threshold. The sign was recognizable from both ends at player height. [Studio comparison from the approach](images/chronos-workshops-2026-12-01/workshop-row.jpg).

In a local Studio playtest, a Humanoid walked the 90-stud test lane and turned to the watchmaker’s entrance. The original plateau supported all 57 floor probes. No-jump paths returned 24 waypoints in each direction. A temporary solid block caused the route check to fail and removing it restored the pass. The doors are exterior scenery. Physical-device performance and unaided navigation have not been measured.

## Following the boss Guide from fighting distance

In Stormbreak, the old Guide showed the reward timer near the center, then changed to “Follow the markers” 16 studs from the center. The same player could still hit the Captain there. Boss guides now recognize the combat ring’s horizontal radius and floor-relative height. A crystal, quest or portal retains its own arrival distance. In the landscape iPhone 17 Pro Studio profile, the revised Guide showed “Find the center gap,” “Stay in the clear” and beam cooldown at fighting distance. [Combat samples before and after](images/beam-review-2026-12-01/captain-arena-guide.jpg) show different moments in the encounter.

Native boundary checks covered six positions for each of the seven catalog bosses. The Captain’s visible Guide also accepted 38 horizontal studs at 12 studs above the floor, rejected another 0.06 studs in either dimension, and resumed routing outside the ring. Walking out through the Stormbreak gate and back changed the label from the respawn countdown to directions and back to the countdown.

In the baseline duel a temporary level-70 player earned 95 coins and 340 XP for the first defeat. The Captain returned at full 1,100 HP after 90.03 seconds. The player attuned Stormbreak between those fights. A second six-beam defeat during the five-minute reward cooldown gave no additional coins, XP or survey completion, and the original deadline was unchanged. In a fresh run on the revised Guide, attuning before the first eligible victory cleared the Stormbreak survey. On the natural return the Guide showed a 210-second reward cooldown with the player still about 18 studs from center. The next six-beam defeat displayed a private 147-second cooldown notice, visible on 61 sampled frames. These local sessions exercised normal server rewards, movement and hit detection with scripted aim and synthetic microphone input. They did not write player data to Roblox.

## Crossing the Captain’s center gap during a beam

A level-70 player fired at Seagull Siren Captain from 17 horizontal studs away in a zero-ID Studio session using the landscape iPhone 17 Pro profile. A fixture tracked the boss with the camera above floor level and supplied synthetic microphone power. Inside the committed Twin Sirens lane both the aimed card and zone status showed “Find the center gap.” The fixture then issued a six-stud walking command toward the midpoint of the two actual markers. Both labels changed to “Stay in the clear,” and player health was 328 before movement and 328 after the matching impact. The gold beam produced 17 updates and took the Captain from 1,100 to 904 HP.

An independent reviewer could distinguish the two outlined strips and both instructions in the [firing view](images/beam-review-2026-12-01/captain-center-gap.jpg). The avatar and beam hid part of the gap near the feet. This check establishes that walking and the HUD agree in that encounter. The scripted movement and camera cannot establish whether a person can find the gap unaided.

## Keeping boss health visible after knockback

Before the change, an iPhone 17 Pro Studio recording showed the world nameplate behind the target card when Metronome knocked the player out of beam range. A native probe confirmed that both were enabled. Compact landscape touch now puts the health fraction alongside the range instruction and suppresses the redundant plate while the card is visible. The level requirement still takes precedence for locked bosses. Clearing aim restores the original world label.

On the iPhone 17 Pro and iPhone 7 Studio profiles, the live target card fit the name, range instruction and HP after knockback. Both runs verified the duplicate plate was disabled. In the final iPhone 7 fixture, an ordinary synthetic level-10 shot took Metronome from 265 to 208 HP. The warning panel can lead the aimed card by one HUD refresh: the iPhone 7 profile recorded a 0.13-second handoff. Physical touch, voice and multiplayer were outside this test.

## Reading Metronome's sweep on a phone

On the iPhone 17 Pro landscape Studio profile, the corrected above-floor test camera aimed up at Metronome from 17 studs away. The lane edges fell below the frame or behind the avatar. Before the change both orientations gave the same instruction. After the change the visible ZoneStatus label showed both “Step left or right” and “Step forward or back” during a single encounter, and reported TextFits for both. The synthetic level-10 beam reduced Metronome from 265 to 208 HP. The player stayed still and took damage. The hint describes the direction across the lane and does not promise a clear walking path.

The control test rotates the marker and camera independently and checks missing geometry, near-vertical views, diagonal views and unconfirmed warnings. A real player still needs to judge whether the cue arrives in time to dodge on a phone or controller.

## Challenging Chronos at level 10

In two fresh zero-ID Studio sessions from b4f238f0, a temporary level-10 player with 121 HP faced Whispering Metronome (265 HP). Both runs started 17 horizontal studs from the arena center on the same side. Each burst used synthetic microphone power 0.78 for 3.8 seconds. The normal beam protocol, cooldown, hit detection, boss attack selection and reward logic ran. A test-only camera driver tracked the moving target on the iPhone 17 Pro Studio profile.

Standing still, the first three bursts brought Metronome to 207, 149 and 91 HP. The player fell to 7 HP by the third burst and was back at spawn before the fourth could deal damage. In a fresh encounter the player instead walked sideways when inside each committed warning lane. The test used the replicated hazard orientation and issued ten Humanoid movement commands across ten tells. Five bursts brought the boss to 205, 145, 84, 27 and 0 HP. The player was at 121 HP at each burst boundary and the final wallet showed 35 coins.

This demonstrates a win at the entry level without increased damage, dodge immunity, gear upgrades or direct boss-health changes. The runs had different shot intervals and used scripted targeting and prompt movement in response to telegraphs. Human reaction time, attack readability and difficulty on a physical device still need a playtest. Combat tuning was left as tested.

## Following a regional survey through its boss fight

Attuning a boss-region crystal now names the encounter and its level. A separate hold on the attuned crystal selects that boss guide. The shard shows Survey completed once the server credits that player's survey. Tideglass keeps its exploration-only interaction.

In the clean local Studio build, a client event observer counted zero guide messages on the first Chronos hold and one on the second. The HUD named Whispering Metronome and showed ten route markers. Setting the completion attribute in this UI check changed the prompt and a further hold left the event count at one.

A separate zero-ID combat fixture exercised the actual server completion path. The player attuned Chronos and selected its boss guide, then used a temporary level-80 profile, synthetic mic input and scripted aim. The initial shots missed with an off-viewport desktop cursor and with untracked touch-camera aim. With a fixture tracking the moving target, two sustained beams reduced Metronome from 265 to 33 to 0 HP. The defeated state, 35-coin wallet, server completion attribute and completed crystal prompt were observed. No boss health, defeat, payout or survey completion was injected in that combat run. This verifies reward wiring, not encounter balance or real player aim. Five regional handoffs and first-hold and completed-state mutations were also checked with Luau service doubles.

## Finding the crystal that unlocks a Nexus transit dial

Holding a locked dial now selects the walking guide to its crystal. The five district place entries previously ended at boss centers, 44.8 to 64.0 studs from the crystal, outside its 9-stud attunement range. The six crystal destinations now share their authored locations with the expedition. Separate boss guides and the Timber Pier destination remain selectable.

In local Studio, holding the locked Chronos dial displayed 18 route markers and a distance of 155 studs. A scripted Humanoid walk completed all 32 waypoint moves, reached the guide's Arrived state with zero remaining markers and attuned the crystal from 5.58 studs away. Holding the locked Titan dial then selected Titan. Using the unlocked Chronos dial transported the player to Chronos and preserved the selected Titan guide. Full-geometry Studio paths to all six approaches succeeded with 33 to 283 waypoints. Only Chronos was walked end to end in this check. Streamed long-distance routes and unaided navigation on physical devices remain open.

## The Beam Atelier calibration bench

The previously empty Atelier counter now holds a yellow reference beam passing through two alignment optics, with a pulse chart behind it and spare couplers on a service tray. In the first build the reference line blended into the brass apparatus. Independent review identified the revised luminous sample from the street and could follow it through the optics from the counter. [Matched cameras with the fixtures hidden and visible](images/rookie-court-2026-12-01/atelier.jpg).

All 24 fixtures are anchored, noncolliding, nonqueryable and touch-disabled. Studio found a seven-waypoint path from the avenue to the counter. A simulated hold on its existing Browse prompt opened Gear & Beam Color, including the equipped yellow base. The bench is a static display. No product or purchase was configured.

## Recognizing and checking the Nexus daily reward

Previously the receiver still offered 10 coins after the server had paid them. Its cabinet now has a tuning scale, speaker grille, antenna and elevated two-sided nameplate. At interaction distance the avatar covers much of the cabinet, but the antenna and title remain visible. [Same interaction approach, before and after](images/rookie-court-2026-12-01/daily-signal.jpg).

In zero-ID Studio the first simulated prompt hold raised the wallet from 0 to 10. The active native prompt changed from Receive daily signal to Collected today and showed Resets at 00:00 UTC. A repeat hold and another after leaving and returning kept the wallet at 10. The fixed station has 16 anchored parts and one solid, queryable cabinet. Per-player independence and the midnight transition were exercised separately with a simulated clock. Daily rewards in this stage are session-local. Physical-device input, a live midnight transition and persistent rewards were outside this check.

## Landing beside survey crystals

The Chronos return dial previously placed the player directly on the shard. After the avatar settled, Roblox counted 11 intersecting character parts and accessory handles, including the torso. All six Nexus dials now land the player five studs beside the crystal. Each regional arrival was checked against solid floor and a clear 3 by 5.7 by 3 stud standing volume.

In a fresh zero-ID Studio session a player was positioned at each interaction, attuned all six shards and returned through each matching Nexus dial using simulated holds on the normal prompts. Settled positions were 4.994 to 5.003 studs along world +Z from the crystal, with zero intersecting character parts at every destination. Floors included the Academy and Volcano plateaus, Titan and Coast island ground, Shrine Approach and the grotto shelf. The six-route regression rejects the former centered placement. Different avatar sizes and live streaming remain open.

## Finding Rookie Training from the Nexus fountain

The spawn sign now gives its gold left arrow a separate space beside the training title. Its first enlarged placement tucked the end of TRAINING behind MAP on the smaller phone. Moving the existing sign and posts 3.2 studs toward the plaza center cleared the title in both captured views. [Paired spawn views on the two landscape phone profiles](images/rookie-court-2026-12-01/phone-wayfinding.jpg).

At the stock spawn camera, projected board height rose from 16.4 to 24.7 pixels on the iPhone 17 Pro profile and from 14.9 to 23.0 on the iPhone 7 profile. The panel is noncolliding. Studio found an 11-waypoint path from spawn past the sign. Independent visual review confirmed the full arrow and title clear MAP in both final captures. The city subtitle is small on the narrower view. These checks cover Studio rendering and path computation. An unaided first-time player on a physical phone is still needed to judge whether the cue is enough to find the court.

## Seeing the beam while aiming with a controller

The stock centered camera hid much of the level 30 split beam behind the shooter when aiming up at Aurelia. With Beams ON, the controller view now shifts up to 2.3 studs to screen right. Left-stick travel and right-stick aim remain available. [Level 30 split and level 20 wave, in that order](images/rookie-court-2026-12-01/controller-beams.jpg).

In a disposable Studio Xbox One session, the first shoulder draft crossed a 0.7-stud solid wall that the centered camera cleared. At the same placement the revised camera shifted 0.91 studs and stayed on the player's side. Removing the wall restored 2.30 studs. RB disarmed Beams and returned the offset to zero. Each synthetic three-second shot against moving Aurelia delivered 13 updates and one end. HP went from 350 to 286 at level 30 and from 286 to 235 at level 20. These are observed health changes during the shots.

The image shows sampled open-space shots, with changing boss poses. Hardware controller feel, television viewing distance, real voice and fast cornering on a physical console still need a playtest.

## Recognizing the Tidekeeper

The grotto's box-shaped quest giver is now a coastal surveyor in a brass diving helmet, with a sea-glass coat, canvas sleeves and a sounding chart. In the first pass, dark fabric obscured the arms against the cave. The final palette separates the figure from its background at the pier entrance. [Original close view and revised figure](images/rookie-court-2026-12-01/tidekeeper.jpg).

Native Studio checks verified two boots on the shelf, one solid torso, 23 decorative parts and one atomic streaming model. A simulated hold on the native Talk prompt displayed the Tidekeeper's directions to the sparring deck and the return crystal. The figures and crystal share the same small alcove. A player standing directly between the camera and Keeper can obscure the figure.

## The sea-cut shelter at Tideglass

The rectangular shelter at the end of the pier is now a faceted arch around the survey crystal. Short limestone and slate shelves meet the water below the arch. A cedar chart station marks the Tidekeeper's alcove. Independent review rejected a draft whose flanks resembled tall blades, then accepted the lower solid shelves. [Before and after from the pier approach, plus the entrance and Keeper](images/rookie-court-2026-12-01/tideglass.jpg).

In local Studio, 63 upward rays across the walking corridor hit the roof at least 10.74 studs above floor level. Downward rays struck solid limestone on both outer flanks. A Humanoid walked from the pier to the crystal and from the dock to the sparring deck. Using the native prompts, the player spoke to the Keeper, attuned the shard and returned from Nexus to (106, 4.60, 649). Prompt tests used simulated holds and waited for the correct nearby prompt. The final grotto uses 67 static parts including 28 solid shoreline wedges. Lower-end device rendering and streamed multiplayer behavior still require playtesting.

## Reading the advanced sparring courts

Brawler and Elite previously drew large camera-facing cards over the Nexus gardens from the fountain. Each now has a two-sided physical sign at the shoulder of its court. Both faces display the tier's level, health, base XP and two sparring instructions. The Rookie introduction and alternate map remain available. [Same garden view before and after, with close views below](images/rookie-court-2026-12-01/training-boards.jpg).

In local Studio tablet simulation, the first board height put the avatar's head over the last line. The final panels sit 1.6 studs higher. Native rays hit both panels, and a Humanoid passed both boards walking eight studs to their side. The normal third-person approach was captured at Brawler. The updated native three-court sign probe also ran. Physical screen legibility and console viewing distance still need device testing.

## Water and gardens on the Nexus arrival route

Four curved streams carry water from the fountain rim to the lower basin. The original pavilion now has an open pergola to its west and a planted overlook to its east. [Matched Studio arrival and side views, before at left](images/rookie-court-2026-12-01/nexus-gardens.jpg).

In a local Galaxy Tab A9+ Studio simulation, all four streams connected upper outlets at Y 41.222 to landings at Y 34.230. Two fixed-camera captures showed changing foam at the landing and a stationary control patch. A Humanoid crossed each garden entrance and the adjacent approach along X -358, -242 and -329. The garden additions contain 37 parts. The original pavilion roof still aligns behind the fountain crown on the central spawn axis. Physical mobile performance and multiplayer streaming remain unmeasured.

## The concert terrace facing Meridian

From the field, the amphitheatre speakers stood over a blank, near-black face. Native rays identified the original plateau at Z -165. Four shallow slate bays now articulate its exposed foundation with grounded sills, a coping below the upper walk, and groups of three fins echoing the speakers' level meters. The bays end before the eastern supporting terrain drops away. [Matched west views and final field view](images/rookie-court-2026-12-01/concert-edge.jpg).

Studio confirmed 24 anchored decorative parts in four atomic streaming groups. Their maximum projection was 0.98 studs. None participate in collision, touch or queries. Rays through all four bays still hit the underlying plateau. A Humanoid walked about 183 studs along the base in 11.43 seconds with steady root height. Independent review inspected west, east, field and elevated views. The treatment is intentionally subdued at field distance. Partial streaming on physical hardware and GPU cost remain unmeasured.

## Entering Meridian Bowl from the Academy

The existing coral boundary and spectator canopies were visible from the promenade, but the northern entry had only a freestanding plaque beside the coach. A pair of inclined limestone sound meters now marks the approach from both directions. A shallow paved threshold joins their feet and the existing plaque to the spur leading toward the turf. The update adds 26 anchored parts. Two visible limestone shafts block movement and queries. The other 24 provide surface detail. The earlier isolated-pier candidate prompted the connecting threshold. [Matched Studio views](images/rookie-court-2026-12-01/meridian-gate.jpg).

The native geometry probe measured a 0.03-stud height difference at the promenade, a 0.60-stud join to the spur and a 0.95-stud clearance from the coral boundary. Both pier raycasts hit their visible shafts. All six center corridor rays were clear. In a disposable local Studio session, a Humanoid walked from the north promenade across the ring and back, showing ARENA / PvP ON inside and SAFE / PvP OFF outside. The player then walked to the coach and opened the dialogue with a synthesized Return press. Independent review approved the entrance in the matched views. The far-field sign can still fall behind HUD panels at some angles. Two-player PvP and physical-device frame time were not measured.

## Seeing the trainer during a tablet spar

On the Galaxy Tab A9+ Studio profile (959 x 541 usable), TALK covered the avatar's torso and the aimed trainer instruction crossed its face. The new upper-right slots place TALK beside MAP and the aimed cue below TALK. The world nameplate remains above the trainer. When a notice takes the aimed slot, the client can use its ordinary position. If the notice also covers that position, the cue waits until space is available. The regression checks actual rendered bounds and visibility at 959 x 599; this notice case was verified in a mocked renderer.

The level-one player traversed the 41 guide points and a staged microphone shot reduced Rookie health from 80 to 60 in Studio. Independent visual review confirmed that TALK, the trainer cue and the HP readout remained legible. The lower microphone meter still covers ground in this composition. Physical touch, multiple players and real voice remain open. [Tablet comparison](images/rookie-court-2026-12-01/tablet-spar.jpg).

### Recovering from a failed local microphone check

When a completed local check denies access on a touch device, the Beams button now opens Settings and reveals **Retry Voice Access**. The player chooses whether to retry. Beams stay off and the redundant microphone card clears the lower-center view.

In Studio the original card covered 145 of 512 projected sample points on an active Rookie warning disc. The revised HUD hid the card while **MOVE OR DODGE** remained visible. The existing 44-pixel Retry button fit inside the Settings scroller. The [native measurements](../tests/evidence/rookie-touch-mic-retry-2026-12-01.json) used a desktop viewport with touch layout forced, a staged local denial, and a directly invoked toggle handler. The trainer roamed independently in each run. A fresh missing-device session gave the expected Roblox Voice guidance. Physical touch, OS permission recovery and a real microphone remain untested.

## Reading trainer health while sparring

On the original iPhone layout, TALK covered the Rookie nameplate. A first correction cleared the button, but the avatar could still obscure the HP digits. The eligible trainer button now uses the upper-right rail. Trainer nameplates sit 3.7 studs above their anchor and preserve depth occlusion. Resident plates retain their 2.5-stud offset. [Studio comparison](images/rookie-court-2026-12-01/trainer-hud.jpg).

In a disposable zero-ID Studio place, the final iPhone 17 Pro and Galaxy A16 profiles each completed all 41 Guide waypoints. A staged microphone shot reduced Rookie HP from 80 to 60 on each. The usable HUD measured 750 x 323 and 685 x 280, respectively. TALK measured 78 x 44 and 45 x 44. The Galaxy's 338-pixel camera height had masked its smaller HUD during the initial simulated checks. A focus-and-Return activation on the iPhone fixture produced the server's sparring instruction. Independent review found the name, numeric HP and bar readable in both final views. Physical touch, real microphone input, other avatars and unrestricted camera angles remain open.

At the Galaxy's 685 x 280 safe area, the active training guide borrowed a 290 x 60 quest panel that covered the avatar's lower body and the ground. The guide now uses the top navigation row while that route is resolved and no quest is active. The first candidate waited for a resize; selecting the guide at a fixed size left the old panel on screen. The final client refreshes when the guide becomes eligible or clears. Studio verified the same 41-waypoint walk and an 80-to-60 Rookie hit. The compact button shared the row with NOTICE, displayed fighter progress and the dodge cue, and cleared the route on focus-and-Return. The separate distant boss label can still fall behind the navigation. [Galaxy guide during the spar](images/rookie-court-2026-12-01/galaxy-guide.jpg).

The iPhone 7 profile exposed a second TALK overlap at 666 x 316. Test Tools sat below MAP, yet both controls constrained the upper row. Using the width beside MAP moved TALK from (273, 67) to (496, 14), with a 58 x 44 target. The 41-waypoint walk and staged shot completed; Rookie health fell from 80 to 59. [Before and after in Studio](images/rookie-court-2026-12-01/iphone7-talk.jpg).

Additional Studio profiles retained the trainer nameplate. The Galaxy Tab A9+ safe area measured 959 x 541 and the staged hit reduced HP from 80 to 56. The Xbox One display profile measured 1919 x 992 and its shot reduced HP from 80 to 57. Studio reported KeyboardAndMouse and GamepadEnabled=false on that profile, so this establishes display and synthetic gameplay coverage only. Real controller navigation and stick aiming still need a controller.

## From Nexus City to the first spar

The original Rookie introduction followed the phone camera as a 280 by 76 pixel billboard. On the approach, the right-hand controls covered its instructions. The staged court now has teal slate paving, a marked entry and a world-space board on the left shoulder. Its four rows preserve the recommended level, health and base XP, beam-start instruction, and red-ring warning. Moving the first design away from the raised planter cleared its corner. Raising the face by 5.85 studs from its first design cleared the visitor's avatar and the nearby TALK button in the sampled reading views. The other two tier signs are unchanged. [Court comparison](images/rookie-court-2026-12-01/court.jpg) and [phone reading views](images/rookie-court-2026-12-01/reading.jpg).

In zero-ID Studio, a programmatically focused Guide button activated through a synthesized Return key. A level-one Humanoid walked all 41 waypoints supplied by the Guide from spawn without jumping. It arrived 1.26 studs from the Rookie target in 14.65 seconds. Two preliminary shots aimed the camera center after keyboard input had selected pointer aiming and missed. With the camera aligned to the active pointer and a staged microphone level, a beam lowered Rookie health from 80 to 59, triggered the red strike warning and ended. This verifies a mouse-aimed synthetic spar. A physical touchscreen tap, real microphone onset and first-time human wayfinding remain open.

The native check covers 33 ground probes along the entry, both post connections, planter clearance, twelve eye-to-board rays, original training-surface height and independently enabled Brawler and Elite signs. All 18 additions are anchored and decorative. Independent visual review found every line visible in both close reading cases. The HUD still covers part of the board from a distant, off-axis approach.

## Watching the Golem from Titan Stadium

The western ruin terrace crossed the spectator stairs. Without jumping, a Studio character stopped at local z55.3 on the right aisle of the 258-degree gallery. From the top row a ray toward the ring hit a sandstone pier just 7.91 studs away. The ruins now stand 32 studs farther west, behind the galleries. Bronze entry sills and silver tread edges pick out the west aisles. The final character walked up all 12 aisles without jumping and the top-row ray reached the ring. [Matched native spectator and approach views](images/titan-stadium-2026-12-01/gallery.jpg).

A slate resonator floor now covers the pale road through the ring. The plain fighting surface sits inside a dark engraved outer course. Review removed two projecting road collars to keep the perimeter continuous. Its 18 anchored decorative pieces leave the original island responsible for ground collision and queries. The Golem's existing boundary and committed warnings remain visible above it. A level-100 scripted yellow beam registered 11 updates and reduced Golem health from 435 to 195. [Fault Line and Woofer Slam in Studio](images/titan-stadium-2026-12-01/floor.jpg).

In a disposable zero-ID place, staging/master-overworld/check_titan_gallery.luau checked 432 stair samples, both approaches at each gallery, seating, sightlines, ruin footing support, floor construction, ground query identity and clearance. The original map failed the aisle check. The floor guards rejected a simulated road piercing and buried boundary. Visual review covers the captured camera positions. Physical-device FPS, multiplayer streaming and human play on the new floor remain open.

## Reading zone warnings on a landscape phone

On the iPhone 17 Pro Studio profile the warning beneath the menu used an 11 px font in a 190 by 14 box. During the Conductor encounter its instruction was visibly smaller than the controls on either side. Landscape touch viewports at least 448 pixels wide and under 540 pixels high now use 15 px text across the 242 px status rail. The full menu and pass button hitboxes end at y48, where the status begins. It ends one pixel above the health card. Independent visual review confirmed improved readability in the [matched combat captures](images/conductor-warnings-2026-12-01/compact-status.jpg).

In native Studio, 38 warning and area-status strings fitted a clone of the live label in each landscape profile: Galaxy A16 (685 by 338), iPhone 7 (666 by 374), iPhone 13 (749 by 388), iPhone 17 Pro (750 by 381), and Galaxy Tab A9+ (959 by 599). The widest test string used 196 of 242 pixels on the phones. The tablet kept its existing 190 by 14 layout and all strings fitted. These are simulated device viewports. Actual viewing distance, glancability during play, and physical touch remain to be tested.

## Crossing a Bell Cascade warning while firing

In a local Studio phone-landscape simulation, the Conductor target card said to step off the circles while the zone status said to stay in the clear. A separate synthetic test moved the avatar across a committed disk boundary while a level-100 beam fired. In 2 of 18 comparable rendered frames, the card said the player was clear while the zone warned them to move. Both directions of disagreement were observed across the two checks. [Before and after during a moving shot](images/conductor-warnings-2026-12-01/crossing.jpg).

The visible target card now updates its existing warning text when the player crosses the boundary for that boss and attack serial. Its displayed health stays intact until the next ordinary aim sample. Four fresh encounters produced zero conflicting frames out of 2, 22, 22 and 16 comparable frames respectively. Each shot hit, delivered 11 beam updates, and ended. Fixture instrumentation recorded a minimum accumulated HUD aim-sample interval of 154 ms across the runs (150 ms gate). Focused regressions cover both crossing directions, stale warnings, changed serials and absence of additional targeting rays.

A boss-tracking camera can frame the boss and sky without showing the ground; text agreement alone does not establish that a person can choose a safe path. The movement, camera pointing and microphone levels were scripted. First display and removal of the aimed warning can still take one ordinary aim sample. Physical touch, controller, real microphone and human route-choice tests remain open.

## Recognizing the Caldera–Astral viaduct

The long cream ramp was visible from the plateau but gave little indication of its grade, support or upper turn. Four paving bays now run from charcoal to plum. A sill marks the lower entrance, silver coping follows both shoulders, and a single west-facing inlay points toward the shrine. Three piers carry the deck down to the island shelf. Independent review of the [four matched native views](images/astral-viaduct-2026-12-01/viaduct.jpg) found the first dark threshold hard to separate from basalt. Exposing the coping and adding a contrasting sill resolved that finding in the final views.

All 34 additions are static, noncolliding, nontouching and nonqueryable. The original 26-stud ramp carries players. A Studio character under synthetic movement went from the lower plateau to the inner arena in 19.2 seconds and returned in 19.1 seconds. The server check covers the two original collision decks on opposite sides of the elbow, the lower ascent and its eastern tether. Making a paving bay queryable caused the added check to fail. Late streaming can expose the bare deck temporarily. Hardware frame time and human wayfinding remain open.

## Walking from the caldera to the Shrine Ascent

The summit buried the marked ramp entrance. At X450/Z−252 the bridge was at Y32.4, beneath a crater flank at Y57. A Studio character walking north from (450,32,−192) stopped near Z−228 and reached neither target in fourteen seconds. The Guide could find a detour, so a successful route calculation alone had missed this obstruction.

Moving the summit to (361,32,−163) opens the original route and leaves the eastern shrine tether visible. An intermediate placement freed the ramp but intersected several chain links and was discarded. In the final local build the character walked to Z−328 in 8.5 seconds and returned in 8.3 seconds using synthetic movement. The no-jump Guide found a 36-waypoint route with zero lateral deviation. The Conductor’s 421-part model appeared as the avatar approached. A separate walk from the upper slope to the inner arena passed the Astral crystal with the stock camera active.

Run `staging/master-overworld/check_shrine_ascent.luau` on the local staging server. It checked 130 floor rays, 64 tether parts and the Guide path. Putting the cone back at either rejected placement made the corresponding check fail. [Matched before/after and two close views](images/ascent-route-2026-12-01/lower-ascent.jpg) passed visual review. The ramp remains conspicuously plain. Human wayfinding, mobile frame time and physical touch input remain open.

## One level requirement on compact touch screens

A level-80 player aiming at the level-95 Conductor saw both a level-lock card and the overhead boss name. The compact touch layout now keeps the requirement card while it is visible, then restores the overhead label when aim moves away or the card’s host screen turns off. Eligible cover and range cues preserve the overhead HP bar. [Matched local Studio phone views](images/boss-lock-2026-12-01/aimed-level-locked.jpg)

Both gameplay screens were enabled in the 750 × 381 aim comparison. Native focus, look-away, reacquisition and aim-screen disable/enable checks passed. A controlled transfer of the card to the disabled main screen restored the overhead label on the following render frame. After layout returned the card to the visible aim screen, the label hid again. Focused simulations cover defeated bosses and cover/range cues. Physical phone behavior remains open.

## Seeing the Eclipse Shrine from the causeway

From the ascent the portal used to appear edge-on, behind a stepped crystal formation. The shrine, marquee, crystal clusters and suspended islands now frame the Conductor from the west rim. The two islands have different fractured undersides and a crystal-fed spillway apiece. [Matched approach and rim views](images/astral-shrine-2026-12-01/shrine-and-islands.jpg) show the visible destination from the entrance. [Detail views](images/astral-shrine-2026-12-01/crystal-shelves.jpg) show the two island silhouettes. Independent review approved both. Distant terrain still looks sparse, and the two crystals share a similar shape.

In the staged place the sign faces east. The closest solid arch masonry is 36.5 studs from the center of the 25-stud combat area. Five horizontal probes at different heights found no arch obstruction between the crystal and the far edge of the combat area. Native paths from the ascent and crystal returned Success with 27 and 18 waypoints. Each island has 13 anchored nonphysical parts and one Beam, adding 14 parts across the pair. Streaming arrival timing and device frame cost are unmeasured.

A separate local encounter with a simulated level-100 voice input produced eleven gold beam updates and one beam end. The Conductor went from 1,570 to 1,334 health. Real voice and human play remain open. Another phone-profile observation: an under-level player can see the Conductor’s name in both the aiming card and the overhead health label. Verify ordinary play and restore behavior before changing the HUD.

## Astral Sanctuary arrival and warning floor

The cream Shrine Approach reached halfway across the Eclipse Conductor’s arena, splitting the background underneath Bell Cascade. The staged overworld now carries the plum shrine-floor color onto that approach. The path still leads from the ascent past the Astral crystal into the arena. [Before and after from the same two Studio camera positions](images/boss-floor-warnings-2026-12-01/astral-landing.jpg) show the footprint and the entrance. The approach remains visible from the ascent, though its join with the platform has less contrast. Independent visual review approved these angles.

In local Studio, 50 downward raycasts at two-stud intervals hit the solid approach at height 64.08. Native pathfinding from the approach to the arena center returned Success with 27 waypoints. Physical-device navigation and changing lighting remain untested.

## Reading boss warnings at floor level

**Aurelia’s Anthem Lanes during a beam.** In a separate local desktop fight, a level-20 player fired the default yellow beam at Aurelia while she moved into position. Staying in the center lane cost 22 HP. On a second attempt, holding D moved the avatar 4.27 studs into the adjacent gap while the camera followed and the beam kept firing. At impact the player was 1.99 studs from the nearest lane edge, held 144 HP, and had seen the guidance change from “Step between lanes” to “Stay in the clear.” The boss took beam damage in both trials. Level, start position, mic power and aim were staged. The Beams button, keyboard movement, camera and combat ran locally through their normal paths.

The reviewers could trace the dark lane edges on the pale paving, including where the boss and beam obscured the center. The broad lane markers disappeared at impact, leaving short yellow streaks. Physical-phone readability and overlapping beams from several players are still open. [Standing and moving through the same pattern](images/boss-floor-warnings-2026-12-01/aurelia-lane-sidestep.jpg)

Typhon’s Cross and Slam used to fill the camera with pink when viewed just below the warning. [Matched low and elevated views](images/boss-floor-warnings-2026-12-01/typhon-angles.jpg) show isolated markers from a local encounter. The revised fill appears only on the upward face. Circular attacks use a circular mask. Five pale rectangular attacks also get a dark inset about 0.42 studs wide so their edges stay visible against light paving.

Studio generated all fourteen melee and ranged patterns across seven encounters. For each pattern two simulated participant positions were picked from the rendered marker geometry. Neither took damage before impact. At impact the inside position alone received damage and the warning disappeared. [First four boss pairs](images/boss-floor-warnings-2026-12-01/roster-1.jpg) and [remaining three pairs](images/boss-floor-warnings-2026-12-01/roster-2.jpg) show these markers held on their actual arena floors in a 750 × 381 emulated viewport. These fixed views isolate the footprint. Physical-phone contrast during movement, multiplayer streaming and GPU cost remain open. The six-disk Bell Cascade adds eighteen GUI descendants while active.

## Seeing the Metronome through Pendulum Sweep

From below the warning, the original cyan bar covered the screen. Changing only a copy of the live marker to magenta changed the wash to magenta. Hiding that copy revealed the boss. The revised cyan fill draws on the top face; four dark borders trace its footprint. With the marker and camera at matched transforms, high-cyan pixels occupied 71.59% of the original low view and 0.09% of the revised view. From above, the ground shows through the fill and the borders remain visible. [Matched Studio views](images/metronome-sweep-2026-12-01/views.jpg).

Two single-player Studio encounters on the 750 × 381 landscape profile used synthetic voice power and camera tracking. In the [original recording](images/metronome-sickle-2026-12-01/encounter.mp4), 15 of 66 frames exceeded 35% high-cyan coverage (peak 57.0%). In the [revised recording](images/metronome-sweep-2026-12-01/revised-encounter.mp4), none of 66 exceeded it (peak 2.7%). This is a color threshold across the whole frame, not a player visibility or performance score. Both runs produced eleven beam updates, a boss hit and a counterattack. Other moving elements differ between takes. The revised fight ended at 112/265 boss health and 357/376 player health.

The footprint stayed 5 × 66.813 studs with the original rotation logic and escape hint. The server still uses the attack shape for damage. Each live sweep adds four anchored, nonphysical edge parts, one SurfaceGui and one Frame. A low camera can still be blocked by the boss model. Human dodge comprehension, device GPU cost and real multiplayer input remain open.

## Identifying the first resident on a phone

Three fresh Studio spawns in the 750 × 381 landscape profile displayed a generic TALK prompt near Alex. In the [crowded first approach](images/resident-talk-2026-12-01/before.jpg), Alex, Sam and Jordan were 2, 5 and 9 studs away. The button obscured Alex's world label. The [revised prompt](images/resident-talk-2026-12-01/after.jpg) names Alex and outlines the selected resident in gold. At this scale, the independent visual reviewer could associate the text and the actor; some body overlap remains.

For a repeatable interaction check, the disposable server held two residents at fixed approach positions, then swapped them. The native client showed TALK / Alex and outlined Alex, then showed TALK / Sam and outlined Sam. Studio simulated touch opened the corresponding server dialogue in both cases. The keyboard T action also opened Alex's dialogue. The outline and target name cleared with the open conversation. Studio's input bridge needed calibrated coordinates to deliver the tap to the button. Physical phone touch and readability in other lighting remain open.

## Arriving without a microphone input

On a disposable Studio phone profile, the eligible client had 506 player descendants and no AudioDeviceInput. The [original toggle](images/onboarding-mic-2026-12-01/arrival-missing-device-before.jpg) still said “Waiting for mic input” at 60 seconds. In 5.016 seconds it recursively searched all 296 Heartbeats. The revised client searched 10 times in 300 Heartbeats over 5.015 seconds. This measures discovery calls only. Explicit requests probe immediately. After two seconds the [toggle](images/onboarding-mic-2026-12-01/arrival-missing-device-after.jpg) directs players to Roblox Voice.

Invoking the production toggle callback in the disposable client yielded [microphone settings and resident quest guidance](images/onboarding-mic-2026-12-01/arrival-missing-device-guidance.jpg) with Beams OFF. The arena omits the overworld quest suggestion. Simulated recovery clears queued device advice without displacing a save warning. Independent review caught a fixture bypassing the actual readiness gate; it now uses the production predicate. Visual review confirmed both lines fit in the sampled landscape layout. Physical touch, microphone connection/reconnection, proximity voice, multiplayer transport and physical-device frame time remain open.

## Seeing the Golem during a high-tier beam

From floor height, looking up at Decibel Golem during FaultLine turned the world yellow. In the [original Studio recording](images/golem-warning-2026-12-01/gold-warning-identity.mp4), changing only the warning parts to blue turned the entire wash blue. Hiding the hit flash left it yellow. The revised marker draws gold on its upper face and retains the existing perimeter, crossing footprint and dodge hint. From below, players can see the boss and read the hint; an edge-on view still hides the shape of the safe gaps. From above, the two danger lanes remain visible on either side of the beam. [Revised low camera](images/golem-warning-2026-12-01/gold-lane-fixed-low.mp4) · [Revised elevated camera](images/golem-warning-2026-12-01/gold-lane-fixed-above.mp4).

The native low-camera trial used a 750 × 381 Studio phone profile, a local level-100 profile and synthetic voice input. At 8 samples per second, gold covered over 40% of the frame in 16/55 baseline samples and 0/54 revised samples. Peak coverage fell from 49% to 1.3%. The revised real client/server path produced 11 beam updates, reduced boss health from 435 to 194 and player health from 480 to 454, then ended the shot. The camera was positioned for reproduction. The result does not establish physical-phone controls, microphone behavior or multiplayer performance.

Level 90 and 100 now taper their decorative lightning and collars away from the caster and back toward the target. A synthetic native renderer fixture sampled 30 beam ages from two cameras. The level-100 strand endpoints crossed the viewport in 30/30 firing-view and 28/30 oblique samples before the change, and 0/30 in each after it. At level 90 the other decorative endpoints crossed in 28/30 and 26/30 samples respectively, then 0/30 in both views. Level 80 served as an unchanged control. This measures projected endpoints; recognizing the equipped tier in combat is a separate playtest.

The fixed-camera Studio sequence plays levels 80, 90 and 100 for four seconds each. Its temporary renderer fixture holds source, target, power, viewer position and tint constant. The original high-tier lines cross the sky and approach the controls; the revision keeps them close to the shot. The level-80 silhouette still appears wider from this angle. [Original sequence at one frame per second](images/golem-warning-2026-12-01/gold-stage-old.jpg) · [Revised sequence](images/golem-warning-2026-12-01/gold-stage-new.jpg).

## Recognizing the gardener at work

V05, first resident encounter. Mar wore a dark beanie and her can looked like a block against her sleeve. The first revised tank and spout still read as a ball on a stick on the landscape phone. In 20 steady native samples that revision released water below the 35.4-stud soil surface. The final outfit gives Mar a broad straw hat, a light olive apron and an enamel can with an open side handle, rolled rim and brass rose. She stands to one side of the interaction point and raises the can over the soil. [Original portrait](images/garden-review-2026-12-01/mar-original.jpg) · [Revised portrait from the same camera](images/garden-review-2026-12-01/mar-revised.jpg) · [Native watering cycle](images/garden-review-2026-12-01/mar-watering.mp4).

The two portraits use cloned native actors at the same location. The video follows the actual resident on the 750 × 381 Studio landscape phone profile. WaterDrops stayed enabled through all 18 sampled frames of the close clip. In a separate 95-second observation Mar worked at all three beds. In 189 steady samples the real animated nozzle was 35.91–36.17 studs high. Calculating the trajectories from those measured transforms at both configured speed limits put the drops inside the soil within their shortest lifetime. Individual rendered particles have no measured impact event. The revised Mar has 30 parts and 29 joints versus 20 and 19, and uses the same single emitter at 12 particles per second.

Run [the opt-in native check](../tests/StudioGardenerPour.client.luau) on a zero-ID Studio client near the garden. It passed at all three beds; lowering the outlet by four studs in the disposable client failed at Flowers0. The regular Talk and Accept actions still started the garden task, and watering the middle bed advanced it to 1/3. Sentinel cleared the model and pose changes. Terra approved the revised silhouette and working motion. The Xbox One viewport profile rendered at 1919 × 1079; it reported keyboard/mouse and did not exercise a physical controller. Unassisted recognition and physical-device performance remain open.

## Finding and watering Mar's flowerbeds

V05, first resident quest. In the previous staging place, the three watering prompts were 20 studs from their visible bed centers. At the waterfront edge of the middle bed the player was 32.13 studs from the 10-stud prompt. Holding F for 1.9 seconds left the tracker at 0/3. [Previous interaction position](images/garden-review-2026-12-01/old-edge.jpg).

The three saved marker IDs now follow the waterfront edges of their actual planters. Mar works along that apron, and the garden map pin points to it. The finished beds have larger salmon, gold and lavender flowers. Each nearby sign shows FLOWERBED until the task is active, WATER BED when ready and WATERED after the player's server-confirmed progress. The sign and prompt follow the player's own state when a marker streams back in. [Garden row](images/garden-review-2026-12-01/row.jpg).

On the 750 × 381 landscape Studio profile, a fresh local player selected Guide to Mar in Quests, walked by scripted Humanoid movement and pathfinding from the Nexus spawn, used Talk and accepted the task. Each native 1.9-second F hold advanced one distinct bed. Repeating the first held at 1/3. The final ready and watered views use the same camera. Claiming awarded 80 coins and 130 XP. [Ready at 2/3](images/garden-review-2026-12-01/ready.jpg) · [Watered at 3/3](images/garden-review-2026-12-01/watered.jpg) · [Reward receipt](images/garden-review-2026-12-01/claim.jpg).

The code reviewer cleared the state and streaming behavior. Terra rejected the first visual pass because the target and its watered state were indistinct, then approved the revised signs and planting in the matched frames. The three-bed overview uses an elevated camera. Physical touch, unassisted discovery, simultaneous players and persistence across a real rejoin remain open. Full local verification passed 29 pure/synthetic suites, 170 mocked-service suites and production compilation.

## Keep voice guidance beside the Beams control on landscape phones

V06, high player impact. The routine voice toast covered the boss torso during both Typhon's Tremor Cross and the Golem's Fault Line. In compact landscape touch layouts, the visible Beams button now shows the play/talk guidance in its first line if the full title fits. Its second line retains firing, cooldown, microphone and recovery status. Small or hidden controls and other layouts use the ordinary toast; urgent warnings and reward messages keep their existing queue. [Same Typhon windup in Studio before and after](images/beam-review-2026-12-01/voice-guidance-phone.jpg).

On the iPhone 17 Pro landscape profile (750 × 381), two emulated presses on the 260 × 44 button switched OFF and ON once each and left the central toast hidden. Both titles and the long microphone recovery status fit. With synthetic ready input, the second line showed “Aim and speak,” and a staged cooldown showed “Cooldown 3.7s.” Opening and closing a menu hid and restored the full button caption. An unrelated urgent test warning remained visible through an inline toggle. The 666 × 374 iPhone 7 profile also fitted the full title. In the default 2042 × 872 desktop viewport, arming still produced the ordinary central notice. Narrow fallback and portrait/gamepad decisions were exercised in the Luau fixtures. Physical touch, assistive technology, real microphone and in-session device rotation need owner testing. Terra approved the scoped improvement in the matched native encounter.

## Decibel Golem forearm silhouette

V05, medium complexity. Terra passed the revised speaker gauntlets at close range and in Fault Line. The [asset review and native evidence](BOSS_FIDELITY_REVIEW.md#decibel-golems-speaker-gauntlets) record the rejected first revision, movement and cost. The broader shape is still subtle at long range. Physical-phone performance and player recognition remain open. In two boss encounters, the temporary voice guidance covered the torso on landscape phones. Investigate warning placement while preserving microphone guidance and critical notices.

## Find an exit from Typhon's cross on a phone

V06, high impact. While aiming a level-40 beam upward at Typhon, the stock third-person camera places the far strip behind the boss and controls. The 750 × 381 Studio landscape phone profile showed both labels saying **Clear both lines**. Holding position cost 30 HP. A scripted 4.54-stud walk out of the strip avoided the same attack.

During a targeted, committed Tremor Cross, the zone and target labels now show a camera-relative direction when a nearby route has floor, body clearance and room inside the arena. If the scan finds no route, the generic instruction remains. The guidance ends at impact and changes to **Stay in the clear** once outside both strips with a one-stud margin. The server still owns the attack footprint, timing and damage. [Matched phone captures](images/beam-review-2026-12-01/typhon-phone-direction.jpg) and [walking out of the live warning](images/beam-review-2026-12-01/typhon-phone-escape.mp4).

In a local zero-ID Studio encounter, a synthetic microphone fired a real beam. The fixture read the visible zone caption, converted it to ordinary camera-relative walking, and stopped on the clear caption. Following **Move left** traveled 6.41 studs and kept 206/206 HP. A wall on the left produced **Move right** and kept 206 HP. Introducing a local moving obstacle after the first left cue changed the label to right in 150 ms in one run. Running the same follower against the previous build produced no movement and 176/206 HP. The fixture used simulated input, with the stock camera orbit set by emulated touch drags.

One desktop Studio run in the phone profile measured 17 fresh scans, 0.171 ms median and 0.228 ms maximum. This measures the local hint calculation, not total frame time. Each scan allows up to 64 spatial queries, and cached results can briefly lag a moving obstacle. Physical touch reaction time, multiplayer crowd movement, real microphone use and device performance still need observation.

## Stormbreak cove below the harbor lookout

V04, medium complexity. The old island edge exposed three rectangular cliff ends and open water between them. The [matched Studio views](images/stormbreak-2026-12-01/shoreline.jpg) show the new terrain from the lookout, the lighthouse approach and offshore. The beach fits a 100 × 40 stud footprint. Three cliff foundations retain their footprint and bottom under the graded shore.

The first candidate left a straight material seam and a ridge up to 1.7 studs above the shelf. Lowering the upper samples and adding an irregular sandstone band brought the surface at X394/Z484 to 0.06 studs. Terra approved the revised shoreline. The offshore view still has a broad sandy foreground. A cyan strip in the first capture disappeared after streaming settled; cold-streaming behavior needs separate evaluation.

In a local Studio server, four cross-shore profiles passed dry-to-wet checks, and four exterior terrain columns retained open water. Two no-jump paths crossed between shelf and beach. An avatar walked at X397 from Z472 toward Z504 and back in 2.15 and 2.17 seconds, ending within 1.20 studs on both legs. A temporary raised block made the shelf probe fail as expected. Removing it restored the pass. The existing four gatehouse routes, deck, guards and beam clearance also passed. Run check_stormbreak_cove.luau on a loaded zero-ID staging server. Physical devices, multiplayer and frame time remain open.

## Stormbreak gatehouse and guarded shore lookout

V04, medium complexity. The first ground-level approach showed two bastions joined by a solid wall. A Studio character walked from Z451 toward Z475 at X413 and stopped at Z462.89, over 12 studs short. An agent of radius 2 and height 5 could reach the destination only by detouring to X431. The former screenshot from above water did not establish the route.

The staging gatehouse opens a 10.8-stud passage with at least 8.475 studs of headroom. A level plank deck leads to the guarded outlook. The flat-roof version passed traversal but looked like a shelter. Terra approved the revised timber gables, limestone piers and braced cargo hoist in [three player-height views](images/stormbreak-2026-12-01/gate-approaches.jpg). The gatehouse grew from 12 to 37 parts; the entire regional model grew from 40 to 65. The lighthouse and cutter keep their positions. Frame-time impact is unmeasured.

The [native walk](images/stormbreak-2026-12-01/gate-crossing.mp4) crossed the gate without jumping. Eight waypoints stayed on X413. A repeat on the [landscape phone profile](images/stormbreak-2026-12-01/phone-approach.jpg) ended 0.90 studs from the destination in 1.60 seconds. The staging server check (check_stormbreak.luau) verified opening clearance in both directions, solid flanks, deck and guards, and no-jump routes from the survey crystal to the Captain and from both to the gate. Reintroducing the old wall in the new opening caused NoPath; removing it restored all four routes. These were Studio character and geometric probes. Physical touch, multiplayer and the Captain defeat reward were not exercised. On both the first prototype and the final gate, the normal crystal prompt attuned region 4. Activating the Nexus dial from its front returned the character to X370/Z446.

The waterline beyond the new lookout still shows the straight outer island edge and gaps between slab ends. See the subsequent cove study above.

## Keep boss warnings visible on landscape phones

V06, high priority. In the 750 × 381 iPhone 17 Pro landscape Studio profile, the 230 × 84 microphone card occupied (260,227) through (490,311). During a controlled shoulder-camera approach both projected feet lay inside the card. The 260 × 44 Beams control now contains the live input rail and state. The settings recovery message includes the reason. The lower rail still shows attack time and cooldown. The touch stick, Jump, Dodge and Sprint retain their positions. On supported wider landscape layouts the standalone meter retains its prior visibility.

The [matched before/after encounter](images/beam-review-2026-12-01/phone-floor-hud.jpg) shows the avatar and Aurelia’s warning lane below the beam. The revised shot took her from 350 to 289 HP on 15 updates and one end event. The counterattack dealt 22 damage. Native text fit passed for both Beams states with the mic-access recovery caption. Two emulated presses at observed screen point (565,132) on the input rail and two at (600,150) on the button face each switched state once. These were computer-generated input and synthetic voice. Physical multi-touch, microphone transport, and other bosses’ warning readability remain open. An early Typhon trial used level 20, below his encounter level. The follow-up used temporary level 40. Terra approved the final Aurelia view; Sentinel reviewed status, control bindings and layout restoration.

## Tell players how to leave crossing attacks

Typhon’s Tremor Cross and the Golem’s Fault Line commit two perpendicular strips. The old instruction to step into a gap was difficult to interpret from the near-axis phone camera. Both attacks now say **Clear both lines**. In the 750 × 381 landscape phone profile the revised instruction appeared in the target and zone readouts for both encounters. The revised Typhon zone caption fit its label. The controlled shots recorded 15 beam updates each. Typhon took 91 damage and dealt 30; the Golem took 93 and dealt 26. Neither pattern nor damage was changed. From Typhon’s near-axis view the far strip still blends with the stage; this capture does not prove a new player can evade it. [Both local Studio encounters](images/beam-review-2026-12-01/cross-cues.jpg)

## Level 30 beam readability

The original desktop review distinguished level 20’s broad wavefronts from the narrower level-30 shaft. A later centered iPhone Studio test found that the shooter hid almost all of level 30 while aiming at a boss. The revised fork shows two gold strokes beside the avatar on the phone and Xbox profiles. Test whether players recognize this unlock on a physical phone and from a normal couch-to-TV distance. [Phone and Xbox comparisons](reviews/BEAM_MILESTONES_2026_11_16.md#level-20-and-30-on-phone-and-xbox-profiles) · [Earlier desktop review](reviews/BEAM_MILESTONES_2026_11_16.md#level-30-from-the-firing-players-camera)

## December 1 staging audit

Baseline checkout `256081b`, master-overworld local fixture with temporary progress. A one-player desktop Studio run rendered the first arrival at level 1 with 100 health, Beams OFF, a Rookie Fighters 0/3 objective and a visible minimap. Automatic graphics, client viewport reported 2042 × 872; captured frames are 1920 × 819. The runtime world folder contained 3,238 BaseParts, 19 Humanoids and two ParticleEmitters. This count excludes objects outside that folder. It does not measure frame time.

Local evidence in `build/visual-audit/`: `arrival-before.jpg`, `arrival-before.mp4` and six `*-region.jpg` captures. The region captures are from the first fountain candidate, which changed only Nexus. An earlier set named `*-before.jpg` for the regions showed the spawn repeatedly and was rejected. Region cameras used a server-side character move, client streaming request and explicit view. The coast camera is over water; the Chronos foreground and Astral boss obscure details.

Provisional visual scale: 1 = unusable, 4 = readable but generic or substantially obstructed, 6 = distinct and usable with visible gaps, 8 = cohesive across approaches and representative devices, 10 = sustained excellence across tested contexts. Independent reviewer Terra assessed the desktop evidence. Offline geometry alone cannot establish lighting or animation quality.

| Original → current baseline | Evidence and remaining verification |
|---|---|
| First impression / wayfinding 4 → 4 | The fountain orb is difficult to distinguish against the pavilion and a tall direction board competes with it. The first crown candidate touched the temporary-progress HUD. |
| Map / density 4 → 4 | Meridian has legible turf but plain stands; sparse plazas and abrupt shoreline transitions remain. Check each approach on foot. |
| Environment assets / architecture 5 → 5 | Clear lighthouse and clock silhouettes; repeated box facades, shore slabs and minimal dressing. |
| Terrain / materials / lighting 5 → 5 | Titan and Astral read as distinct regions; Inferno lava appears as straight luminous stripes. Moving-camera and small-screen comparisons remain. |
| UI 6 → 6, desktop arrival only | Health, safe state, objective, minimap and beam state visible simultaneously. Verify text, safe area and focus in other menus and devices. |
| Boss models, NPCs, combat animation, beams | Native regional stills establish visible bosses and NPCs. Tier-by-tier and encounter motion samples are needed before rating. |
| Audio, movement and combat | See BOSS_AUDIO_REVIEW and COMBAT_PLAYTEST_QA. Synthetic attack gates and preload checks cannot establish acoustic balance, human voice or controller feel. |
| Progression, quests, new-player learning | Entry objective visible. Stage survey checks cover six routes; timed first-session checkpoints through 30 minutes remain unmeasured. |
| Social, replayability, retention and monetization | Single-player material cannot establish repeat visits or cooperative play. Existing commerce fixtures use simulated stores. No purchase trials. |
| Performance, stability, security and maintainability | Existing native measurements and source checks are scoped to their fixtures. No current mobile or multiplayer benchmark; quest-writer fleet remains an open release gate. |

### Improvement queue

| ID / priority / effort | Observation, action and benefit | Owner / dependencies | Implementation, test and verdict |
|---|---|---|---|
| V01 High / medium | Give the Nexus fountain an angular musical silhouette and reduce competition from the training board. Preserve the rookie arrow, sightlines and clear routes. | Forge + Atlas; Terra and Sentinel | Rejected tall prongs and face-obstructing posts were corrected. Terra approved the low bronze cradle and readable signs at desktop spawn. Scripted character traversed 15 waypoints to within 1.26 studs of its target. |
| V02 High / medium | Give Meridian's spectators a recognizable shared architectural silhouette. Keep center turf open and combat boundaries intact. | Atlas + Forge; Terra and Sentinel | Four covered terraces, 24 decorative parts. All four deck routes returned native pathfinding Success. Terra approved the local shelter form on approach; wider field identity remains open. |
| V03 Medium / medium | Connect the clock tower plaza to the Academy walk while keeping the face visible. | Atlas / Terra | Terra approved the revised court and paved connector. All 23 pieces are decorative. Studio found a six-waypoint route from the walk to the court and a 13-waypoint route from the regional crystal to the boss. A Studio character crossed the connector and finished 0.81 studs from its target. A probe inside the tower footprint returned NoPath. |
| V04 Medium / medium | Clarify transitions at the coast and caldera. Preserve routes and the lighthouse and volcano silhouettes. | Atlas / Terra | Three caldera treatments failed native visual review. The final two-tone channels still resemble inlays. The straight dark edge matches the EastLava11Crust bank. Trial a closed basalt volume with a broken inner lip and uneven ridge before expanding it. Coast remains open. |
| V05 High / medium | Compare five boss rigs, NPCs and each yellow beam milestone during movement and impact; prioritize visible readability defects. | Volt / Forge / Terra | Fixed overhead nameplate clearance and desktop notice collisions. Terra read all five names, levels and bars in desktop frames. Early waves and the level-40 square correction passed [matched Studio gallery review](reviews/BEAM_MILESTONES_2026_11_16.md). Aurelia’s bronze lane edges and relocated wide-screen boss card passed native desktop combat review. The revised level-30 split has native desktop and constrained phone-profile evidence. Aurelia’s revised greaves passed independent pose and desktop visual review. Her revised face, crest and collar subsequently passed [field and motion review](BOSS_FIDELITY_REVIEW.md). Physical devices, NPCs and later tiers still need review. |
| V06 High / medium | Audit touch and controller layouts and regional lighting during combat. | Sentinel / Terra | Fixed the native tablet Jump overlap on iPad and Galaxy Tabs. Console controller, simultaneous physical touch and lighting in live combat remain open. |

**Touch controls.** On the iPad 10th generation profile, tapping the center of Sprint originally activated Jump once and Sprint zero times. The [old layout](images/boss-status-2026-12-01/boss-metronome-tablet-confirmed.jpg) intersected the native Jump rectangle by 5,280 square pixels for Beams, 176 for Dodge and 4,752 for Sprint. The [corrected control row](images/boss-status-2026-12-01/boss-metronome-jump-clear.jpg) has an eight-pixel gap. Four separate Studio taps registered one Touch activation each on Beams, Dodge, Sprint and Jump. The Galaxy Tab A8 and A9 profiles also cleared all three intersections. iPhone 17 Pro and Galaxy A16 retained their baseline positions. Moving Jump to a sibling frame and restoring it changed the iPad action row's x coordinate from 741 to 905 and back to 741. Scripts exercised the short-layout aim card and lifecycle cases. Physical multi-touch, simultaneous movement and real microphone activation still need hardware testing.

**Device checks.** The landscape [iPhone viewport](images/boss-status-2026-12-01/boss-metronome-iphone-final.jpg) was 750 × 381; the [Xbox viewport](images/boss-status-2026-12-01/boss-metronome-xbox.jpg) was 1919 × 1079 with no connected controller. The [initial tablet layout](images/boss-status-2026-12-01/boss-metronome-ipad.jpg) obscured the name. On the 1179 × 819 iPad simulator, moving the save badge cleared all five boss names. The final [ordinary notice](images/boss-status-2026-12-01/tablet-confirmed-normal.jpg) and [urgent warning](images/boss-status-2026-12-01/tablet-confirmed-urgent.jpg) appeared at (16,320), below the save badge at (16,284). Terra verified both messages and the Metronome health bar remained readable. No physical device, voice transport or save service was involved.

**Caldera experiment.** Terra rejected the new EastLava11 Blender bank in the matched approach. Its 98-triangle source replaced the line with a textured volume, but the 156-piece disposable Studio proxy looked like an upright blade at player height. Preserve the local master and revise how its ends and ridge enter the ground before any wider use. The offline GLB and Studio proxy are separate artifacts. The two archived Blender drafts inspected this cycle (Academy Megaphone and Tidal Foundry Props) contain 12 and 46 meshes respectively; neither supplies a finished basalt bank.

[Clock court before](images/overworld-arrival-2026-12-01/clock-court-baseline.jpg) · [Revised court](images/overworld-arrival-2026-12-01/clock-court-revision.jpg) · [Connection from Academy walk](images/overworld-arrival-2026-12-01/clock-junction-revision.jpg)

**Boss readability.** Compare the [original label](images/boss-status-2026-12-01/boss-metronome.jpg), [rejected raised label behind the HUD](images/boss-status-2026-12-01/boss-metronome-clearance.jpg) and [corrected layout](images/boss-status-2026-12-01/boss-metronome-rail.jpg). All five overworld bosses cleared review at the matched desktop cameras. The [Conductor's label](images/boss-status-2026-12-01/boss-conductor-rail.jpg) has the lowest contrast. The local server replayed a synthetic state packet for a [normal reward notice](images/boss-status-2026-12-01/boss-status-normal.jpg) and an [urgent save warning](images/boss-status-2026-12-01/boss-status-urgent.jpg). Studio reported a 640 × 44 notification at (14, 252) with both status badges visible in both cases. No save operation was involved. The original layout, deliberately lowered pose clearance, and disabled notice reservation each failed their respective regression checks.

Desktop evidence: [original arrival](images/overworld-arrival-2026-12-01/arrival-before.jpg), [revised arrival](images/overworld-arrival-2026-12-01/arrival-verified.jpg), [original bowl](images/overworld-arrival-2026-12-01/meridian-region.jpg), [revised bowl](images/overworld-arrival-2026-12-01/meridian-final.jpg), [terrace approach](images/overworld-arrival-2026-12-01/meridian-terrace.jpg). Moving NPCs differ between the two arrival frames. Functional review passed for this patch. Local aggregate passed 29 synthetic suites, 169 mocked-service suites and 99 production compiles. A fixture compared a Windows short-path alias with its resolved path; correcting that comparison restored its simulated symlink rejection check. Both stage-specific suites and the separate Rojo staging build passed. Device, multiplayer and visual-phase approval remain open.

Latest owner directions supersede earlier conflicting plans. Keep reviewable batches, reproduce before behavior fixes, preserve concurrent work/entitlements and push verified work to existing draft PR #1 when GitHub authentication is available. No publication or live DataStore access. This is a backlog, not a claim of completion or scheduled background work.

## Latest November 12 checkpoint

The status history below is chronological, not a renewed approval hold. The owner resumed map work and approved pushing saved changes to the existing draft branch. No Roblox publication is authorized. Current map work includes reviewed route/target readability, Nick goal alignment and compact ambience positioning; actual traversal, perceived mix and multiplayer/device validation remain open.

Temporary Test Tools now has a server-owned City Preview universe allowlist (10769005350), with creator validation and protected legitimate save baselines. Existing owner/Studio access remains. The release preflight explicitly blocks public release while temporary access is enabled. Historical place/universe evidence is not a fresh cloud-settings check. See PRELAUNCH_TEST_TOOLS_REVIEW.md.

Native local testing verified dismissing mic setup, moving without readiness and rejecting an unready beam toggle without hiding the minimap. A real fractional notice-height clipping issue was reproduced and corrected; normal 14px and fixture-only 24px text fit and native mouse/keyboard scrolling passed. These are not real microphone, phone, controller or OS text-preference tests. See NOTICE_LAYOUT_REVIEW.md and tests/evidence/native-input-2026-11-12.json.

| Request | Status and next evidence |
| --- | --- |
| 1. Sprint spam exploit | Implemented locally: charge granted intervals, delayed partial refill, flood-safe release, respawn reset. Full simulated checks pass. Held-sprint recovery now reasserts the existing request at a bounded half-second cadence after transient quota rejection; immediate OFF, fresh transitions, quota and stamina remain unchanged.53 helper/dispatcher assertions and five explicit controls pass; continuous saturation and real-network timing remain unproven. Native full-server movement/input validation remains. See CORE_CONTROLS_REVIEW.md. |
| 2. Remove first person | Implemented locally; V/view controls removed, Classic camera/minimum six-stud zoom. Native synthetic V/zoom and layout checks pass; obstruction/physical-device checks remain. |
| 3. Remove dodge yellow box | Implemented cosmetic-only removal: the client no longer creates its2x3x2 Neon Dodge block/fade tween. Roll physics, collision queries, protection, cooldown, animation and cue request are unchanged.127 handler assertions,4 negative controls,25 one-time protected-source checks and full builds pass. Native visual/playback rerun remains; see DODGE_EFFECT_REVIEW.md. |
| 4. +10 levels and minimap | +10 test levels implemented with cap100 and frozen legitimate baseline. Server permits Studio or verified experience owner only; ordinary live commands denied.94 command/access/sanitizer +61 synthetic UI checks,7 controls and full builds pass. Native input/layout remains. Regular-player minimap now occupies that slot, with bounded marker updates, compact MAP fallback and no server/map changes. Synthetic bounds/lifecycle tests and builds pass; native touch/readability remains unrun. Authorized testers retain TEST TOOLS. Test-session combat now excludes ordinary PvP and shared NPC damage/reset outside the guarded local fixture; immutable credit attribution prevents reward laundering across modes/rejoins.56 assertions/11 controls and simulated saves pass; native gates remain. See TEST_SESSION_REWARDS_REVIEW.md, DEVELOPER_TOOLS_REVIEW.md and MINIMAP_REVIEW.md. |
| 5. Beam audio/stat readouts | Readout corrected locally: attack-description timing removed; single current-level full-power summary, 68 DPS /54.75 nominal studs at100; synthetic authoritative and native text-fit checks pass. Audio settings now provide session-only NORMAL/LOW/OFF. NORMAL raises the non-speaking shared mix budget to0.40; LOW retains0.24, and detected local voice retains the previous budget before ducking. Original assets/pitch/caps preserved. 2,629 synthetic assertions/nine controls pass; perceived loudness, asset permissions and real mic/speaker feedback remain unverified. Current sound-settings follow-up ran161 native UI assertions with synthetic inputs/state, including allocated text fit and Settings cycles/reopen; desktop mouse/scroll actions also verified. Gameplay cue OFF is now visible even when assets remain pending. This does not establish real audio or physical-device behavior; see GAMEPLAY_CUE_SETTINGS_REVIEW.md. See BEAM_AUDIO_LEVELS_REVIEW.md. Follow-up removes the slow HUD gate from the frame-delta mixer update; 344 cadence assertions/three controls pass, without a native audio claim. See AUDIO_CADENCE_REVIEW.md. |
| 6. Smaller map | Original repository-generated city preserved at 72c886c with exact source archive and guarded place rebuilds. 720x600 compact candidate now integrates matching world/spawn/trainer/arena/quest/sports/minimap coordinates, 75% less area; object destruction is disabled. Actual-module/static reachability tests pass; native route/collision, sports play and multiplayer gates remain. Map development is paused pending owner approval. See COMPACT_CITY_INTEGRATION_REVIEW.md. |
| 7. Beams naming/style | Implemented: Beams display wording, hue-only picker, no extra sliders/preview strip/editable hex or free palette; yellow base. Server rejects new non-Gold preset requests. Saved legacy/custom colors and ownership gates preserved. 336 assertions/11 controls; native 15 synthetic layout cases pass per-label text fit. Physical input/services remain gates; see BEAMS_STYLE_REVIEW.md. |
| 8. Microphone/profanity notice | Rating-neutral setup/Settings warning implemented in unpublished source. Advises avoiding profanity, describes Roblox recording/moderation and possible restrictions, and clarifies stopping attacks does not mute voice. No game-wide recording guarantee or custom word detection. Current City Preview rating/settings and physical accessibility remain unverified. Updated client-only native fixture verifies allocated setup/Settings text fit at four synthetic frame sizes; it does not establish actual phone reachability or human comprehension. See GAMEPLAY_CUE_SETTINGS_REVIEW.md. See MICROPHONE_POLICY_REVIEW.md. Server-side account voice eligibility is now checked asynchronously with bounded retry and failclosed expiry, independent of calibrated movement/ordinary voice;117 assertions/13 controls and full builds pass. This does not authenticate client audio power. Automatic recovery now replaces terminal error exhaustion, with eight-call global capacity and paced oldest-due scheduling. Nil legacy cancellation survives quota too.934 new +117 retained assertions/24 controls pass; native service/device gates remain. See VOICE_ELIGIBILITY_REVIEW.md and VOICE_ELIGIBILITY_RECOVERY_REVIEW.md. Reported inactive input now clears readiness/capture while preserving valid calibration; observed loss requires manual rearm.33 synthetic assertions/seven controls and111 lifecycle checks pass; real device/voice behavior remains unverified. See MICROPHONE_ACTIVE_REVIEW.md. Client CHECK ACCESS now coalesces one in-flight call and uses a two-second completion cooldown;49 assertions/seven controls pass. Ten-second notice does not expire/cancel the call; permanently hung checks require waiting or session restart. See MICROPHONE_CHECK_REQUESTS_REVIEW.md. |
| 9. Five-second beam cooldown | Implemented locally: five seconds after automatic attack end, four-second maximum duration. Authoritative boundary/interruption/replay and UI regressions pass; native transport and real-device timing remain gates. Saturated-window stop follow-up prioritizes validated current-sequence stop and mic-unavailable packets without lifting start quotas or cooldowns; 89 actual-dispatcher assertions/four controls pass. See BEAM_COOLDOWN_READOUT_REVIEW.md and VOICE_STOP_RATE_LIMIT_REVIEW.md. |
| 10. Quests/training enemies | First cleanup implemented: retired destruction and overlapping Elite challenges; retained one qualifying-training challenge, dormant saved counters and all8 city quests.135 migration/fake-persistence +50 renderer +19 payout checks and5 negative controls pass. Soler presentation follow-up now shows distinct objectives before discovery; combat tasks are first, city activities explicitly optional. Original IDs/rewards/completions remain. Three trainers now roam bounded waypoints inside original pads; server combat gates/rewards remain unchanged. 1,292 synthetic assertions/11 controls and29 native physics/helper checks pass; real player collision/voice/network remains unverified. See TRAINING_ROAM_REVIEW.md. New-ID Controlled Beams and Team Effort now add separate-beam practice and meaningful PvP-assist objectives; existing eight quest identities/claims remain. Crowd copy now describes distinct NPCs over one beam.171 focused/431 renderer assertions and13 controls pass. Older-server catalogs can drop new progress/claims, so deployment/rollback compatibility and native playtests remain release gates. Inactive partial tasks now explicitly say RESTART and warn that unfinished progress resets; server attempt/reset/reward semantics are unchanged.479 renderer checks/nine controls and189 lifecycle checks/six controls pass using mocked UI and isolated persistence. See INTENT_RECOVERY_REVIEW.md, COMBAT_QUESTS_REVIEW.md and QUEST_CLEANUP_REVIEW.md. |
| 11. Boosts on purchase | Implemented locally: atomic receipt-deduplicated activation on durable delivery, absolute offline expiry and preserved legacy tokens. Actual-handler/pure/UI simulations, negative controls and full builds pass. Product IDs stay zero; real delivery/native readability remain unverified. See BOOST_PURCHASE_REVIEW.md. Separate latent pass-ownership refresh race now fences delayed responses and departure;55 coroutine assertions/nine controls pass, with IDs still zero and real-service/purchase gates unchanged. See ENTITLEMENT_REFRESH_REVIEW.md. Configured-price queries now use bounded single-flight loading and stale-response fences;96 assertions/11 controls pass after ID identity and stale purchase-callback hardening. Actual modal close/reopen paths clear and rebuild subscriptions; hidden/destroyed tab callbacks are rejected, with120 callback/cache assertions/12 controls. Native queued-event reachability remains unproven. Four hung calls remain unavailable until return/client restart; current IDs0 are unchanged. USE SAVED callbacks also reject stale generations/detachment, preserving valid XP/Coins activation;26 retained+48 full-render checks/seven controls pass. See BOOST_PURCHASE_REVIEW.md, SHOP_PRICE_REQUESTS_REVIEW.md and SHOP_MODAL_LIFECYCLE_REVIEW.md. |

Delivery update: main boost/description checkpoint `c1d700a` pushed non-force and verified remotely, including `736a82f` and `f0dc1e7`. Copy-only follow-up `4e37a44` is also pushed and remotely verified; it removes unwanted offline-timer wording.

Save availability decision: owner chose ordinary **Keep playing**, including normal combat/reward interactions while saving is unavailable. This does not relax write ownership, paid-delivery gates or developer-test isolation. See SAVE_AVAILABILITY_POLICY.md.

Panel action follow-up: rendered menu and NPC choices now reject callbacks from a closed/replaced generation, protecting newer quest attempts, earned-coin purchases, legacy color selections and calibration intent. Current commands/server rules are unchanged.38 mocked callback/helper assertions and six controls pass, with historical consequences reproduced; full25/97/60 and builds pass. Native deferred-event reachability remains unverified. See PANEL_ACTION_LIFECYCLE_REVIEW.md.

Commerce lifetime follow-up: departed Player objects cannot regain purchase caches/notifications or begin fresh work before Parent clears. Invalid waiting receipts exit without releasing the active owner's lock; already-started durable writes/retries/acknowledgements remain.60 coroutine assertions/twelve controls, retained46/five controls and full25/98/60 builds pass. Native timing/GC remains unproven and hung owning calls are not canceled. See COMMERCE_LIFECYCLE_REVIEW.md.

Current-head native follow-up: 6b859a3 actual Client UI passed 161 checks/31 scripted rows plus one manual observation, with no reported allocated-text clipping. Desktop BEAMS OFF and Shop X/B close/reopen worked. Synthetic inputs/state only; no phone/audio/network/persistence or native stale-callback proof. See NATIVE_CURRENT_UI_REVIEW.md and exact evidence. Studio closed; one minimized launch-created app-picker remains inaccessible to supported restore control.

Owner resumed on November12 with vault-informed microphone/navigation/minimap testing feedback. See MIC_NAVIGATION_REVIEW.md: final native onboarding172checks, full25/100/60 build and independent review pass; final minimap native rerun and very-short-screen long-notice layout remain. Authorized Test Tools now sits below MAP, but all-test-player access is deferred pending the intended server-bound test identity. Map work remains paused; no publication or scheduled continuation.

Beam feedback follow-up: original fixed-pool peripheral launch/accepted-hit marks now honor reduced effects and lifecycle gates without camera or aiming changes. Independent module 94/9 and Client/Controls integration 91/18 checks pass; full 25/102/61 and builds pass. Native inset/geometry fixture is build-only, not visual/device proof. Supplied clips were sampled but exact beam overlay fidelity is unestablished. See BEAM_SCREEN_FEEDBACK_REVIEW.md. Test-place identity and map approval holds remain.

Native follow-up at b165525: feedback module/inset/geometry 218 assertions / five cases and corrected minimap 195 / nine complete rows pass independently reviewed. Four detailed beam log rows are truncated; complete summary/center result retained. Synthetic times/state/viewports, not map traversal, physical controls, animation quality or real voice. Minimap uses only the short warning; full-length notices remain a short-screen blocker. Both Studio windows closed; four minimized task-created pickers remain beyond supported restore. See beam-minimap-native-2026-11-12.json.

Full-warning layout follow-up: complete strings now scroll in a bounded lane, preserving navigation and critical menu errors. Unsafe tiny nearby-NPC layouts retain text behind the existing NOTICE/Quests launcher, and current unclaimed counts restore correctly.604/16/3 focused checks, retained minimap987,778/16 and beam91/18, full25/103/63 builds pass. Queue priority remains; ignored overflow may hold it indefinitely until exposure/preemption/removal. Native full-warning scrolling/touch/font/safe-area validation is pending. No map changes or publication. See NOTICE_LAYOUT_REVIEW.md.

Beam pool coverage follow-up: actual manager/renderer/style composition passed 117,904 repeated mock assertions/seven controls independently, with 512 peak/created/destroyed Parts. Production unchanged; native instance composition and controlled baseline/normal/reduced overlapping-attack frame-time/overdraw measurements remain pending. Prior d5cc5d5 aggregate retained only; no fresh104-suite run. See BEAM_POOL_COMPOSITION_REVIEW.md.

Notice larger-text robustness: measured cue now scrolls before the body instead of covering it;615 assertions/19 controls/3 contracts independently pass, full25/104/63 and builds pass. Native largest-font/touch/keyboard/gamepad completion remains open, and no navigation success is implied. See NOTICE_LAYOUT_REVIEW.md.

Dialogue recovery follow-up: nil close now clears only the owner's current server conversation even when ordinary requests saturate the window. 18 assertions/five controls independently pass, historical dropped-close reproduced, full 25/105/63 builds pass. Conditional mocked transport, not observed ordinary traffic or native scheduling; no map change. See CONVERSATION_CLOSE_REVIEW.md. Local only awaiting push confirmation.
