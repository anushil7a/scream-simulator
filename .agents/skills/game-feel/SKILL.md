---
name: game-feel
description: "Coordinate Scream Beam Simulator input response, audiovisual timing, camera movement, hit confirmation, rewards and interruption feedback across systems."
---

# Game Feel

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Trace a cast from local input through launch, server contact, damage receipt and release. Align motion, flashes and sound to the same event. Immediate input feedback can acknowledge intent. Gate damage and reward reactions on confirmed outcomes.

Inspect [HitFeedback](../../../src/StarterPlayer/StarterPlayerScripts/HitFeedback.luau) for sequence and cumulative total checks. Keep [screen accents](../../../src/StarterPlayer/StarterPlayerScripts/BeamScreenFeedback.luau) presentation-only. If camera response is requested, use a bounded additive offset in the camera owner, preserve aim and restore on interruption. Honor reduced motion.

Review synchronized footage frame by frame for late, duplicate or missing reactions. Compare misses, blocked shots, continuous hits, rejected actions, defeat and rapid recasts. Check muted play and distinguish Test Beam from normal microphone control.
