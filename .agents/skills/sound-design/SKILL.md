---
name: sound-design
description: "Create original nonmusical Scream Beam Simulator sound effects, foley, attack and release textures, boss signatures, ambient details and UI cues."
---

# Sound Design

Start with [rbx-sound-design](../rbx-sound-design/SKILL.md) and the vault note “Audio authoring and mix checks”. Use the kit’s pinned instrument for synthesized layers and the existing effects host for processing. Preserve the chosen source and avoid arbitrary plug-in discovery.

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Map each sound to an actual event and a useful decision. Inventory the [equipped scream recordings](../../../src/ReplicatedStorage/Shared/AttackAudioConfig.luau), [boss cues](../../../src/ReplicatedStorage/Shared/BossAudioConfig.luau) and [gameplay slots](../../../src/ReplicatedStorage/Shared/GameplayAudioConfig.luau) before adding layers. Preserve owner selections and intentionally empty IDs.

For a new effect, combine original synthesis or cleared foley with a distinct onset, sustained texture and decay. Differentiate tiers through timing, timbre and movement at comparable loudness. Leave room for speech and boss warnings. Reserve hit and reward accents for confirmed outcomes.

Audition single shots, repeated casts, interruptions and a crowded scene. Check loop seams, tail cutoff and recognition with the screen hidden. Keep provenance with local source files. Upload and account permissions require separate authorization.
