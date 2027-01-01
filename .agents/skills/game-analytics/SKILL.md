---
name: game-analytics
description: "Define privacy-safe Scream Beam Simulator onboarding funnels, shop metrics, retention cohorts and currency analysis with local event validation."
---

# Game Analytics

Use the [monetization brief](../../../docs/MONETIZATION.md) for offer scope and the [economy review](../../../docs/ECONOMY_REVIEW.md) for pacing evidence.

Write an event dictionary with one trigger, denominator, deduplication rule, allowed values and owner per metric. Confirm reward transitions in [Bootstrap](../../../src/ServerScriptService/Bootstrap.server.luau) and purchases through [Commerce](../../../src/ServerScriptService/Commerce.luau). Distinguish impressions, voluntary prompts, cancellations, restored ownership and new grants. A restored pass cannot prove a new sale.

Use low-cardinality keys and aggregate reports. Keep raw names, messages, voice data, credentials, purchase IDs and player identifiers out of analytics fields and exported evidence. Keep transaction deduplication inside the ledger. Treat UI telemetry as untrusted and analytics failures as nonblocking.

Validate order, duplicate suppression, consent constraints and missing steps with a local capture double. Compare free progression and retention alongside purchases. Keep telemetry transmission disabled locally. Studio fixtures cannot verify published dashboards.
