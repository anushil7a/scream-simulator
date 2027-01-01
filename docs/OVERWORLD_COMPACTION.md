# Master Overworld compaction

The latest measured Overworld has **665,728 reachable square studs**, down **39.05%** from 1,092,208. In the local Studio server on `ac552a565b13`, 650,800 were connected by walking. Another 14,928 are the sampled chain pads and offshore island. There is no walkable road to the Conductor. The crossing requires 15 jumps over lethal water.

On that build the unboosted Studio avatar took 5.12 seconds on the north bridge, 3.45 on the Garden descent and 3.93 at the pier. The original bridge and Garden legs took 13.09 and 6.27 seconds. The Studio server completed 23 geometry checks, including 114 top rays and six side probes on the three filled ramps. Navigation reached the launch approach at Z = −246. See the kit’s `Evidence/Measured-Overworld-ac552a565b13.json`.

The [Hall comparison](HALL_COMPACTION.md) measures a separate place with a different floor model. Each rehearsal ID below is the first 12 hex digits of the source hash in its local `pair.json`. Both place IDs and the universe ID must be zero.

## Reachable area

| Studio server rehearsal | Qualifying top faces in square studs | Cells connected to spawn | Connected area in square studs | Reduction from baseline |
| --- | ---: | ---: | ---: | ---: |
| Baseline `03afb284e432` | 1,131,456 | 68,263 | 1,092,208 | — |
| First pass `d7f6f6b53c46` | 780,480 | 45,730 | 731,680 | 33.01% |
| Second pass `92dceec4e271` | 713,824 | 41,709 | 667,344 | 38.90% |
| Reviewed build `5ce9c857d97e` | 713,712 | 41,702 | 667,232 | 38.91% |
| Island route `ac552a565b13` | 738,400 | 41,608 including the jump course | 665,728 | 39.05% |

The reviewed build retains 61.09% of the baseline. This leaves 11,907 square studs above the 60% target. Narrowing the island shelves and eastern rim preserved the full boardwalk run, playable sports surfaces and boss positions from the first pass. The development kit stores the before and after readings in `Evidence/Overworld-baseline-area.txt` and `Evidence/Overworld-after-area.txt`. Intermediate readings are named `Overworld-<rehearsal ID>-area.txt`.

The [server probe](../tests/StudioOverworldFootprint.luau) samples the same 320 × 340 grid in both builds. Each sample represents 4 × 4 horizontal studs. X ranges from −638 to 638 and Z from −638 to 718. A downward ray from Y = 250 to −2 takes the first collidable surface in the generated world or terrain. Water is ignored. A sample qualifies if the hit is at Y ≥ −0.5 and the surface normal has a Y component ≥ 0.7.

The seed is the sample whose surface plus four vertical studs comes closest to spawn. The flood crosses shared cell edges with at most four studs of height difference. Each reached cell counts once, including accessible ramps, protected areas, boardwalks and arena floors. The calculation excludes isolated surfaces, steep slopes and submerged beds. It misses lower decks beneath overhead surfaces and can count a low rooftop or a narrow ledge. It estimates horizontal connectivity without modelling body clearance, jumping, swimming or flight. Terrain, props or moving colliders can change a few samples between runs.

For the island revision, [the footprint probe](../tests/StudioOverworldFootprint.luau) adds an isolated flood from the landing plus the pad samples after checking the launch path. The area does not include the water gaps. Confirm reachability separately with [the traversal probe](../tests/StudioChainTraversal.luau). The route table below predates the move offshore.

## Earlier travel from Nexus

The probe finds the closest connected XZ sample to each destination and reports the shortest four-direction grid route to that sample. In these readings, the endpoint is within 2.8 studs of each target to one decimal place. Times assume 16 studs per second without sprint or pauses. A player can cut diagonally, encounter obstacles or stop before the boss center. These are route estimates. A one-cell change on an unchanged route can result from equally close samples.

| Destination | Baseline studs | Reviewed studs | Baseline seconds | Reviewed seconds |
| --- | ---: | ---: | ---: | ---: |
| Whispering Metronome | 188 | 188 | 11.75 | 11.75 |
| Aurelia | 512 | 516 | 32.00 | 32.25 |
| Decibel Golem | 832 | 832 | 52.00 | 52.00 |
| Typhon | 460 | 332 | 28.75 | 20.75 |
| Pyro-Tenor Ignis | 832 | 656 | 52.00 | 41.00 |
| Seagull Siren Captain | 1,400 | 1,096 | 87.50 | 68.50 |
| Eclipse Conductor | 1,092 | 988 | 68.25 | 61.75 |
| Meridian Bowl | 580 | 496 | 36.25 | 31.00 |
| Café pickup | 636 | 588 | 39.75 | 36.75 |
| Timber pier delivery | 1,696 | 1,508 | 106.00 | 94.25 |

In a separate Studio server check, Roblox pathfinding returned `Success` on all six routes from spawn with jumping and climbing disabled. The west shore, Bowl, café, beach, pier and shrine turn used 121, 101, 130, 200, 236 and 200 waypoints respectively. The last waypoint was within three studs of each destination after rounding. This verifies route planning. Walking each route with a player and measuring elapsed time remains a separate check. See `Evidence/Overworld-Paths.txt`.

## Layout and routes

The [staging pass](../staging/master-overworld/compact_island.py) cuts the island shelves, terrace edges and paving in the generated copy. Districts move in groups so their buildings and characters keep their scale. The same pass updates the map bounds, roads, region fills, landmarks, survey destinations, delivery stops, NPC positions and sports rules. Coordinates below are X and Z in studs.

- Nexus spawn stays at (−300, −260). Training, the Hall gate, Chronos, Aurelia's colosseum, Titan Stadium and the west shore pier retain their approach routes.
- Meridian Bowl moves from (0, 20) to (−92, 20). Its 58-stud radius, north coach and protected threshold travel together. The café pickup moves to (−122, 116). The terrace and walk cuts define the Garden PvP edges used by the server, ground markings and map.
- The [eastern pass](../staging/master-overworld/east_compact.py) brings Typhon to (8, −282), Ignis to (162, −70) and the Conductor to (162, −410). The northern caldera crossing shortens from 210.24 to 82.73 horizontal studs. The southern ramp gains eight studs of run to reach the raised shelf. The shrine keeps its 32-stud rise.
- The Garden descent meets the coastal walk at (−9, 204). A paved turn continues to (35, 258). Volleyball centers on (−88, 218) and the football pitch on (144, 192). The boardwalk starts at (−268, 276). The pier delivery moves to (132, 466) and the Tideglass crystal to (58, 505). The Captain moves to (240, 292), with the fort, gate, survey target and cove.

## Reproduce the checks

From the checkout in `cmd.exe`, run the staging checks and local rehearsal build.

```bat
call ..\Tools\Environment.cmd
python -B staging\master-overworld\check_arena.py
python -B staging\master-overworld\check_expedition.py
call ..\Build.cmd --quiet
call ..\Verify.cmd --quiet
type ..\Play\Current.txt
```

The two Python checks passed against staged Luau, including 17 supported surfaces, the Garden's 60,593.88 square studs of PvP rectangles, safe approaches, map projection, six survey destinations and delivery location. They use simulated services or GUI objects.

Open only the disposable `MasterOverworld-LocalRehearsal.rbxl` in the indicated `Play` directory. Confirm its hash against `pair.json`. Start solo Play, wait for terrain and the city to load, and select the server. Run the [footprint probe](../tests/StudioOverworldFootprint.luau) once with combat idle. Each destination array contains the horizontal miss in studs, route length in studs and estimated seconds. Run each of these [staging scripts](../staging/master-overworld) separately as a server command.

| Area | Server probes |
| --- | --- |
| West | `check_west_shore.luau`, `check_chronos_frontage.luau`, `check_chronos_roof.luau`, `check_anthem_colosseum.luau`, `check_titan_gallery.luau` |
| Nexus and Gardens | `check_nexus_storefronts.luau`, `check_rookie_court.luau`, `check_civic_trees.luau`, `check_meridian_entry.luau` |
| East and south | `check_shrine_ascent.luau`, `check_stormbreak_approach.luau`, `check_stormbreak.luau`, `check_stormbreak_cove.luau`, `check_pier_beach.luau`, `check_signal_pier.luau` |

To repeat the six route queries in the same server, run the following command. Stop Play and close the disposable session without saving after the checks.

```luau
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning())
assert(game.GameId == 0 and game.PlaceId == 0)
assert(workspace.ScreamSimulatorWorld:FindFirstChild("MasterOverworld"))
local layout = require(game.ReplicatedStorage.Shared.CompactLayout)
local routes = {
    West = Vector3.new(-528, 3, 69),
    Bowl = layout.Teleports.Arena,
    Cafe = layout.CafePickup,
    Beach = layout.Teleports.Beach,
    Pier = layout.DeliveryStops[3].position,
    ChainDeparture = layout.ShrineStart + Vector3.new(0, 3, 4),
}
local result = {}
for name, destination in routes do
    local path = game:GetService("PathfindingService"):CreatePath({
        AgentCanJump = false, AgentCanClimb = false, AgentRadius = 2, AgentHeight = 5,
        Costs = {Water = math.huge},
    })
    path:ComputeAsync(layout.Spawn, destination)
    local points = path:GetWaypoints()
    local miss = points[1] and math.round((points[#points].Position - destination).Magnitude)
    result[name] = {path.Status.Name, #points, miss}
    path:Destroy()
end
return game:GetService("HttpService"):JSONEncode(result)
```

## Findings from Studio

- In `d7f6f6b53c46`, Studio returned 777 west shore samples, 270 approach samples, 130 shrine ramp samples, 12 landfall samples and 36 shrine path waypoints. Four fort routes and both cove dry paths passed. The Meridian probe passed after its crossing check followed the new Bowl axis. The beach step at (−144, 386) and slipway grade at (116, 427.5) failed. See `Evidence/Geometry-d7f6f6b53c46.txt` and `Evidence/Geometry-entry.txt`.
- In `92dceec4e271`, the revised beach passed the shore profiles. All 660 pier samples and 2,304 boardwalk support samples passed. A five-stud-wide sweep on the eastern swim return contacted dune terrain at (149.5, 1, 343.92). See `Evidence/Geometry-92dceec4e271.txt`.
- In `5ce9c857d97e`, the dune tapers before the eastern swim return. The watch and outrigger sit on the shortened beach. Benches and planters clear the race lane. **All 15 server probes passed**, including 902 beach samples, both swim returns, the 660 pier samples, 2,304 road samples and a 16-stud-wide sweep of the 440-stud sprint. See `Evidence/Geometry-5ce9c857d97e.txt`. A `nil` result records an assertion-only script that returned without an error.
