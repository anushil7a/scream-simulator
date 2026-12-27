---
name: cosmetic-development
description: "Develop Scream Beam Simulator premium beam styles, color customization, auras, dodge afterimages, cosmetic loadouts and finishers."
---

# Cosmetic Development

Use the [monetization brief](../../../docs/MONETIZATION.md) for offer scope and the [economy review](../../../docs/ECONOMY_REVIEW.md) for pacing evidence.

Map each appearance choice to an explicit entitlement and a free fallback through [Entitlements](../../../src/ServerScriptService/Entitlements.luau) and [StyleKit](../../../src/ReplicatedStorage/Shared/StyleKit.luau). Keep [preview illustrations](../../../src/StarterPlayer/StarterPlayerScripts/PassPreview.luau) separate from [owner-only effects](../../../src/StarterPlayer/StarterPlayerScripts/PassEnergy.client.luau) and [legacy cosmetics](../../../src/StarterPlayer/StarterPlayerScripts/PassCosmetics.client.luau). Validate keys, color and slot bounds on the server, including when restoring a saved preset.

Follow [art and audio direction](../../../docs/VISUAL_AUDIO.md). Preserve yellow by default and Spectrum for custom colors. Premium silhouettes can change edge motion or texture while the shared [combat core](../../../src/ReplicatedStorage/Shared/VoiceCombat.luau) and warnings remain readable. Trigger finishers only after confirmed defeat.

Compare free, preview, owned, interrupted and stale ownership states. Check reduced motion, repeated equip, respawn, distant observers and crowded effects. Keep cosmetic parts out of targeting and collision. Verify no additional hit width, concealment, dodge frames or damage.
