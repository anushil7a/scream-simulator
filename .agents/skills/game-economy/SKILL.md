---
name: game-economy
description: "Model Scream Beam Simulator XP pacing, coin sources and sinks, multipliers, reward caps and free versus paid progression."
---

# Game Economy

Use the [monetization brief](../../../docs/MONETIZATION.md) for offer scope and the [economy review](../../../docs/ECONOMY_REVIEW.md) for pacing evidence.

Trace the reward through [Progression](../../../src/ReplicatedStorage/Shared/Progression.luau) and the authoritative award functions in [Bootstrap](../../../src/ServerScriptService/Bootstrap.server.luau). Separate fixed grants from eligible rewards. Track caps, rounding, remainder carry, expiry and level transitions before changing a multiplier.

Compare the [pacing fixture](../../../tests/ProgressionPacing.luau) and [economy simulation](../../../tests/lune/economy_review.luau). Include a free baseline, each proposed benefit alone and combinations with existing VIP or timed boosts. Vary accuracy, travel, session length and reward size. Report assumptions, milestone time, median and tail when samples support them, currency inflow and outflow, and affordability of free gear.

Keep all eleven tiers earnable. Check indirect PvP effects when XP accelerates level-dependent health or damage. Compare combat at matching level and equipment. Treat simulated outcomes as estimates and keep legacy payouts intact.
