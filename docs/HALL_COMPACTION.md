# Resonance Hall · December 26, 2026

The current Hall is **460 × 562 studs**. The follow-up request for another 30% reduction brought the walkable area from 343,434.92 to 240,458.78 square studs. This is 29.98% smaller than the first cut and 58.41% smaller than the original. The 4 × 4 offline clearance test retained 50 obstacles and 533 parts. Its point-sized control measured 249,526.78 square studs.

The bay columns now sit at X = 0 and ±133. The center row uses Z = −145, 0 and 136. The outside rows use −168, 0 and 156. Crossings run at ±68. The shared layout places entry at 254, the portal at 266 and rally at 221. The 32 × 34 protected apron starts at 245. The stage, galleries, towers, record bays, cabinets and desk retain their asset scale.

Studio build `ac552a565b13` confirmed 240,458.78 square studs. Timed walks at 16 studs per second took 1.99 seconds from entry to the rally, 15.81 from the east entry to desk level and 11.32 across the east lane. Baseline times were 2.00, 22.00 and 21.62 seconds. All 39 trim checks, 138 speaker mounts, 72 side sight lines and 189 return samples passed. These solo checks exclude network performance.

## First pass and baseline

The first cut saved 120 studs on the east crossing. Its historical measurements follow.

### First route changes

The Hall is 550 × 660 studs, down from 790 × 760 at `01e33bb`. The side walls moved in 120 studs each. Both ends moved in 50. The stage and galleries follow the new perimeter. The side walls now end flush at the inside faces of the end walls.

The west and east records moved from x = ±226 to ±170. The wing records at z = −202 and 184 flank the center records at −188 and 172. This stagger leaves an open approach from the center to each side. The blue crossings now run at z = ±112 between rows of cover. The nearest speakers retain their original setbacks from each bay center. The lighting rigs still stand on the two forward cabinets. The side signs moved to match the new return lanes.

The protected apron is still 32 × 34 studs. Spawn, the portal arch and the rally moved together to z = 303, 315 and 270. The portal prompt is 9 horizontal studs from spawn. The blue edge, server safety check, travel arrival, combat bounds, spawn and test destination all use the shared [layout](../prototypes/resonance-arena/Layout.luau). Neither the beam rules nor the movement settings changed.

The [map module](../prototypes/resonance-arena/Map.luau) projects the new bounds, protection, cabinets, desk and portal. Its full version adds the nine record landmarks and rally disc. The paired game still hides the Hall map and HUD minimap under its existing [menu policy](../tests/minimap_modal_transition.py). In the Hall, players follow the floor markings and signs.

## Reachable horizontal area

The [offline comparison](../tests/lune/hall_footprint.luau) runs each Hall generator with Lune's Roblox datatypes, using local doubles for player and travel events. The [same measurement](../tests/StudioHallFootprint.luau) runs against the generated Hall in a solo Studio server.

| Measure in square studs | Baseline | Candidate | Reduction |
| --- | ---: | ---: | ---: |
| Connected floor for a 4 × 4 stud body | 578,114.92 | 343,434.92 | 40.59% |
| Connected floor for a point | 589,294.78 | 353,254.78 | 40.05% |

The footprint starts inside the four perimeter walls. The protected apron counts. Exterior scenery, the detached standalone training preview, tops of cover, jumping and flight do not count. The 50 obstacles are the 46 cabinets, desk, two portal pillars and sign mast. Each intersects the lower six studs above the floor. Elevated signs, the portal header and purely visual geometry do not block this volume.

For the four-stud clearance test, inset the walls by two studs and expand each obstacle by two studs on every horizontal side. Split at every resulting rectangle edge, then flood from spawn through shared edges. Sum the reached cells once. No free pocket was disconnected in either version. The point test repeats the same calculation without padding. The 4 × 4 envelope is a conservative route check for a walking avatar. Actual character collision depends on rig and pose.

## Travel

| Marked leg | Baseline studs | New studs | Estimated walk before | Estimated walk after |
| --- | ---: | ---: | ---: | ---: |
| Spawn to gold rally | 33 | 33 | 2.06 s | 2.06 s |
| East inner lane from entry line to desk centerline | 353 | 303 | 22.06 s | 18.94 s |
| South crossing from east inner lane to outer lane | 347 | 227 | 21.69 s | 14.19 s |

Estimates divide clear lane length by the configured 16 studs per second. The [Studio traversal probe](../tests/StudioHallTraversal.luau) places a solo avatar at the start of each leg, checks a 4 × 5 × 4 sweep, then times real Humanoid movement without sprint or jump until the root is within 1.25 horizontal studs of the endpoint. It restores the previous pose and network ownership after testing.

### Recorded Studio times

The same walking fixture ran on the baseline and on 48dec9a15e5e. Spawn to rally measured 2.00 → 1.99 seconds. The desk route measured 22.00 → 18.87 seconds. The east crossing measured 21.62 → 14.13 seconds. Each is one unboosted solo trial, with the finish tolerance described above. Both servers returned the offline footprint values to two decimal places. Both builds passed the 39 trim and inlay checks, 138 speaker mount checks and 189 return sign sight lines.

## Checks

From the checkout using the development environment, run

```bat
python tests/resonance_map.py --negative-controls
python tests/resonance_portal.py --negative-controls
lune run tests/lune/hall_footprint.luau
```

The two renderer modes each passed 623 assertions plus fall routing checks. All 12 map controls and three portal controls detected their intended regressions. Portal movement and preparation passed 16 assertions. The offline Hall kept 533 parts with matching counts by name. Static display frames in the skyline and desk budget rose from 433 to 434 of 440. These checks do not measure frame rate, device performance or multiplayer behavior.

For independent Studio review, run [surface clearance](../tests/StudioHallSurfaceClearance.luau) on the server and [return sign visibility](../tests/StudioHallReturn.luau) on the client. Compare the entrance from eight studs behind the spawn line and the high overview from (0, 720, 130) looking at the origin with a 70° field of view. Keep image size and graphics settings matched across builds.
