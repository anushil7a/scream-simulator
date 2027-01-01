---
name: environment-design
description: "Design Scream Beam Simulator terrain, buildings, biome boundaries, landmarks, routes and playable space in the Overworld and PvP hall."
---

# Environment Design

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Trace each route from spawn at eye height and overhead. Check the active layout branch in [World](../../../src/ServerScriptService/World.luau). The Overworld uses [CompactLayout](../../../src/ReplicatedStorage/Shared/CompactLayout.luau) for Map10 landmarks and [Map10Finish](../../../src/ServerScriptService/Map10Finish.luau) for material treatment and structural details.

Move complete groups at avatar scale. Support ordinary architecture, bury cliff bases, align paving courses and use threshold strips where surfaces change. Keep visible water gaps between climbable chain links. Decorative connectors must never become footholds.

Trace doors, arena entries, sightlines and recovery space both ways. Recheck respawns, portals, minimap markers, safe zones and hazard contacts. Report comparable reachable area and travel time separately for each changed world, including excluded scenery.
