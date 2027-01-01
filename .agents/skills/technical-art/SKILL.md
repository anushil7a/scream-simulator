---
name: technical-art
description: "Integrate and profile Scream Beam Simulator art systems, native geometry, render budgets, pooling, streaming, replication and asset lifetime."
---

# Technical Art

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Follow a costly asset from its authoring data to construction, updates and cleanup. For bosses compare [native appearance](../../../src/StarterPlayer/StarterPlayerScripts/BossAppearance.luau) with [controller handoff](../../../src/StarterPlayer/StarterPlayerScripts/BossVisualController.luau) and [body contacts](../../../src/ReplicatedStorage/Shared/BossBody.luau). Keep decorative geometry outside gameplay queries and respect stale-build cancellation.

Profile a repeatable Studio view before reducing quality. Record build, device, graphics setting, camera, active actors, frame times, memory and allocation changes. Count native parts separately from mesh triangles, pooled objects and draw calls.

Change one measured bottleneck. Repeat the same view and stress handoffs, streaming, cancellation and teardown. The [overlap fixture](../../../tests/StudioBeamPerformance.client.luau) measures synthetic visual load. Keep actual combat, networking and device performance as separate checks.
