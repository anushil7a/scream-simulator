---
name: lighting-art-direction
description: "Set Scream Beam Simulator lighting, color hierarchy, atmospheric depth, material contrast and biome transitions across gameplay cameras."
---

# Lighting Art Direction

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Find the active atmosphere branch and named grade or haze objects in [World](../../../src/ServerScriptService/World.luau). Use [historical views](../../../docs/VISUAL_REFERENCES.md) to choose comparable approaches. Capture a baseline under the current build before adjusting exposure.

Separate the player, boss, warning and route by value. Keep high contrast near the action and simplify distant ridges. Check dark clothing against the sky and terrain, white stone under yellow beams and subtle material seams at entrances.

For local biome fades, blend from the current state, cancel stale transitions and restore the baseline on exit or respawn. Avoid stacking post effects. Compare both directions, low graphics and reduced motion. Check for clipped highlights, flashing and obscured targets.
