# Overworld and Resonance Hall · map update

The [paired rehearsal](../rehearsal/pair.json) uses local build `79db22bd458a` based on development commit `222c4a4`. Open copies of the two files separately in Studio. Progress is temporary. Purchases, saves to live profiles and live travel remain off. Do not publish these files.

## Overworld

1. The plaza camera and gold ring emphasize the sound check for beginners. The Hall portal stays usable and returns to normal after contact or Skip.
2. The three training pavilions have distinct roof courses, tuning-fork crests and matching threshold patterns. Trainer boards retain level, stats and a short counter hint.
3. Offshore terrain now has a western inlet, weathered shelves, a lower northern saddle behind training and broken eastern basalt. The outline stays off the playable island.
4. Eleven ground dials repeat destination symbols at the plaza and nearby junctions, including homeward directions.
5. Map → Survey reads six crystals and the timber spur from the staged catalog. Pins show discovery and attunement. Only the server grants progress. Astral guidance starts at the jumping route.
6. Four counters sit on stone aprons. The three southern stalls share a paved arcade, two shaded seating areas and planters. The café interaction stays on the safe promenade. Beyond the coral boundary, the market terrace still uses the existing PvP rules.
7. Inward chevrons and shield symbols use the actual PvP predicate. Their placement checks the tile center, corners and edge midpoints. This caught a shield partly hidden by the north gate plinth.
8. Limestone transitions, trident crests, columns and brass inlays frame Aurelia’s approaches.
9. Server-confirmed counters trigger a personal, short venue response for Aurelia and Typhon. Reduced effects and attack windup suppress full motion.
10. The caldera has a recessed western flank, split columns, crust over the glowing channels and narrower hot seams. The cliff above the garden has a staggered edge.
11. Astral Chains keeps 16 separated platforms and 15 fatal-water gaps. Landing lips and rest cuffs carry the visual guidance. The small water warning replaces the explanatory sign. There are no numbered platform labels. Following a verified fall, a one-use prompt at normal respawn offers a return to dry land before the first jump. Decline or ignore it to stay at spawn.
12. The pier gained timber supports and a marker buoy. Sand drifts, stone abutments and wet shelves soften the shore while keeping the sprint lane and deliveries clear.

## Resonance Hall

13. Each of the eight eligible duel bays has two mirrored speaker baffles. Their stagger leaves the 24-stud opening sightline clear. The center stays open for general PvP.
14. Match placement checks nearby and approaching players before choosing an unreserved bay. An all-busy response leaves players in place. Roaming players can enter later.
15. Four staggered stage stacks allow a detour behind cover. The direct path remains faster. The longer route reduces head-on exposure but can still draw fire from other angles.
16. Bass, Pulse and Echo plus one to three bars distinguish the nine records. Speaker markings and gallery motifs repeat the calls. All 66 gameplay cabinets use the reference pair’s violet or cyan double drivers, gold trim and flanking meters, including their reverse faces. Large venue arrays use the same design language. Distant, camera-facing versions use simpler flat geometry.

## Evidence

- Both worlds were built from the same input fingerprint and tested as disposable zero-ID copies. The production verification report `verification-32400-21428.json` covered 392 commands (144 production compilations, 30 pure/synthetic and 190 mocked suites). An independent paired rebuild matched both binary hashes and passed 33 Lune suites. The two suite lists overlap.
- Overworld Studio checks covered 657 sampling points across 73 paving symbols, the three southern stall approaches, two shaded seating areas, the new caldera details and the chain gaps. The opening speaker registered five ticks via normal Hold. Selecting Astral on the phone emulator showed its route. The 16-platform approach uses only the tread surfaces for collision. A staged avatar walked off a platform, died from water, respawned, pressed F and reached (214, 35.8, −243) on dry land. The retry cleared after use. Native inspection found a missed walk-off when the root left a plate before the feet. Regression tests now preserve recent contact only for the brief transition. Ordinary sprint and speed-pass misses also have simulated trajectory tests.
- Hall Studio probes covered eight opening sightlines, 192 dodge paths, 32 blocked shots, 32 flank paths, two rear crossings and both returns. The 4 × 4 proxy reaches 237,611 square studs after the cover changes. The layout retains the 460 × 562 exterior. Offline tests exercised concurrent and all-busy reservations. Physical matches, live travel and real voice were not tested.
- Independent reviews covered map silhouettes, authority, NPC/venue interactions and speaker rendering. The counter signal has server fixture coverage. Simulated counter timestamps in the Studio client triggered both arena responses and restored the original state. The Hall floor now has more renderable detail than the previous build. At the same staged mid-floor camera the previous Hall measured 171 draw calls, the earlier full-detail prototype 617 and the final distance-aware cabinets 375. Check frame timing and memory on target devices before rollout.

## Next playtest

- Follow the starting ring, training and return symbols without a guide. Check keyboard, touch and a physical controller, including long labels, low graphics and reduced motion.
- Cross each marked boundary at sprint speed. Try the coastal race, board, pier, pickup and delivery. Look for hidden marks, blocked camera movement, terrain seams or signs that repeat obvious information.
- Miss an ordinary jump and a sprint jump. Confirm a fresh spawn, one shore offer, dismissal, expiration and no reward. Try a fall elsewhere. Walk the full route without using the retry.
- In multiplayer, test an active crowded Hall, bilateral duel consent and traffic outside a match. Compare both starting sides and hits around the speakers. Use real eligible microphone input with permission. Check low-end device frame time, memory and rapid camera turns.

No hosted-data, release, purchase, voice, physical-device or competitive-balance approval is implied by the local checks.
