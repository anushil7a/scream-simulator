---
name: roblox-monetization
description: "Plan and review Scream Beam Simulator game passes, repeatable products, honest shop offers and region-aware purchase presentation."
---

# Roblox Monetization

Use the [monetization brief](../../../docs/MONETIZATION.md) for offer scope and the [economy review](../../../docs/ECONOMY_REVIEW.md) for pacing evidence.

Start from the free loop and the specific value the player can preview. Record the name, duration, exact benefit, exclusions and price hypothesis. Choose one-time access for persistent privileges and a repeatable product only for a clearly consumable benefit.

Follow the [catalog](../../../src/ReplicatedStorage/Shared/ShopCatalog.luau) through [shop controls](../../../src/StarterPlayer/StarterPlayerScripts/ShopUI.luau) and [prompt gate](../../../src/ServerScriptService/Commerce.luau). Preserve existing ownership and retired keys. Use player-specific Marketplace metadata for display, never a suggested price. Show unavailable states on missing IDs or failed lookups.

Keep each purchase voluntary. Offer a free exit and show actual benefits without fake urgency. Test partial ownership, duplicate clicks and cancellation. Keep rollout, sales, prices, IDs and hosted configuration unchanged during local work.
