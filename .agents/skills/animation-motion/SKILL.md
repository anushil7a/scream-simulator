---
name: animation-motion
description: "Improve Scream Beam Simulator player, resident and boss poses, stride, anticipation, attack timing and recovery on articulated rigs."
---

# Animation Motion

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

For bosses, keep [BossPose](../../../src/ReplicatedStorage/Shared/BossPose.luau) and [BossBody](../../../src/ReplicatedStorage/Shared/BossBody.luau) on the same rest frames, clock and limb groups. Check shoulder and knee arcs, ground contact, held gear and readable windup. Verify limb contact during motion. Decorations stay outside the damage body.

For players, inspect [additive motion](../../../src/StarterPlayer/StarterPlayerScripts/RunAnimation.client.luau). Remove the previous offset before applying the next. Preserve default locomotion. Check [resident behavior](../../../src/ServerScriptService/SupportingNPCs.luau) before timing a gesture or prop.

Record idle, stride, stop, turn, interrupt, respawn and reduced motion. The [rig fixture](../../../tests/StudioRigPose.client.luau) uses synthetic states and disables default Animate. Test blending and multiplayer replication separately.
