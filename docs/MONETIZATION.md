# Scream Beam Simulator monetization brief

**Local design and review only · 26 December 2026.** Keep every beam tier, boss, route and PvP encounter accessible through play. Make the premium choice visible in the player's style. Preserve existing purchases, free progression and server authority. This document does not activate a sale or authorize publishing, hosted changes, expenditure or a permission grant.

**Hold new paid acceleration pending equal-playtime PvP review.** In the [offline economy study](ECONOMY_REVIEW.md), one modeled hour put a free player at level 30 with 172 HP and 27.2 maximum DPS. VIP plus permanent Double XP brought a player to level 45 with 223 HP and 36.8 maximum DPS. Both used the same training assumptions. These are simulated stats. Actual match outcomes remain unknown. Preserve existing owner benefits while evaluating the gap.

## Voice Mastery · December 29, 2026

The [Voice Mastery listing](https://create.roblox.com/dashboard/creations/experiences/10787608691/passes/2134762111/sales) was set to 499 Robux with owner approval. The Dec 14 pair was subsequently deployed privately. December 30 Creator Shop inspection showed all twelve passes listed and both consumable boosts unlisted. In-game checkout remains disabled. See [launch checks](PUBLIC_LAUNCH.md) before any deployment.

Everyone earns full-power Hold at level 50. The pass grants early access and a signature charge and aura that stay exclusive after level 50. Describe only the remaining cosmetic benefit to players who already earned Hold. Keep the free unlock visible before purchase. Never prompt on microphone failure.

The server checks level or pass ownership on each cast and during use. Hold reaches the same ceiling as a maximum-power voice cast, with the same four-second limit and five-second cooldown. It works in both worlds, including arena PvP and equal-level friendly duels. Parties remain PvE-only. Basic solo Hold stays free for the speaker, training and bosses. Compare accuracy and sustained damage against human microphone players before public release. Ease of holding full power may affect win rates even with identical caps.

## Offer design

First show the free player what their next unlock looks and sounds like. Then let them compare a cosmetic against that same unlocked beam at the same angle, level, age and lighting. Show who will see the change, where it works and whether it persists across visits. Closing a preview restores the prior choice without a purchase prompt. Never prompt from a defeat, a daily claim, a level-up or microphone setup.

The following amounts are **Robux hypotheses for internal evaluation**. They have no effect on existing prices. They must never replace a player-specific Marketplace quote, including on an error screen. Treat the rows as acceptance criteria. Use the [catalog](../src/ReplicatedStorage/Shared/ShopCatalog.luau) and [economy review](ECONOMY_REVIEW.md) to check which parts of each offer are implemented.

| Permanent pass | Key | Hypothesis | Benefit and acceptance test |
|---|---|---:|---|
| Beam Customization Spectrum | `Spectrum` | 149 | Keep the existing color entitlement. Default yellow works without payment. Server rejects invalid or unauthorized custom colors. |
| Premium Beam Styles | `PremiumBeam` | 299 | Lead with a side-by-side preview of distinct animated treatments on an earned tier. Keep core size, taper, targeting, intensity limits and hit timing identical. A style never grants Spectrum. |
| VIP | `Encore` | 399 | Preserve the existing VIP title and 10% of eligible base XP and coins. Tell owners exactly what carries forward. Reassess value before testing this price. |
| Permanent Double XP | `DoubleXP` | 249 | Double eligible base XP. Explain the cap, fixed-grant exclusions and timed-boost interaction before checkout. Hold for progression and PvP fairness review. |
| Aura Collection | `AuraCollection` | 199 | Offer selectable cosmetic auras. Existing City Glow owners qualify through their previous pass. Show an owned state and suppress repurchase. |
| Custom Dodge Afterimage | `Afterimage` | 149 | Retain the previous pass across all zones. Preview the trail without changing distance, cooldown, vulnerability or opponent visibility. |
| Extra Loadouts | `Loadouts` | 99 | Save combinations of owned styles. Disclose the actual slot count and persistence. Revalidate each component on recall, including after a permission change. |
| Finishers | `Finishers` | 249 | Add optional presentation after a confirmed victory. Never advance defeat, alter rewards or replay on a duplicate event. Preserve a quiet reduced-motion outcome. |
| 2× Move Speed | `DoubleSpeed` | Unset | Permanent walk and sprint speed toggle in both worlds. Compare pursuit and escape rates at equal level before activation. |
| Echo Board | `EchoBoard` | Unset | Permanent land transport in the Overworld. Validate dismount, combat restrictions, parkour and water boundaries before activation. |

Start with premium beam presentation and accessible cosmetics. Treat VIP and XP as pacing changes with indirect combat consequences. Reject paid damage, health, range, aim assistance, wider contact, exclusive winning equipment, protected progression routes and paid counters to intentionally created frustration. Avoid fake urgency, pretend discounts, undisclosed dependencies, paid chance and forced bundles. Keep the free style, preview exit and close controls as legible as the purchase action.

## Integration boundaries

The current [shop preview](../src/StarterPlayer/StarterPlayerScripts/PassPreview.luau) illustrates choices without equipping them. The [style preferences](../src/ReplicatedStorage/Shared/StyleKit.luau) pair Pulse and Helix with Spectrum, Serrated and Twin Comet with Premium Beam Styles, Solar and Frost with Aura Collection, Lightning and Ember with Afterimage, and Starfall and Rift with Finishers. Extra Loadouts offers four presets. Each saved choice still requires its underlying entitlement. Check both [owner-only energy](../src/StarterPlayer/StarterPlayerScripts/PassEnergy.client.luau) and [legacy cosmetics](../src/StarterPlayer/StarterPlayerScripts/PassCosmetics.client.luau) before promising what other players will see. A preview illustration cannot verify the effect in combat.

- **Identity and access.** Reuse [ShopCatalog](../src/ReplicatedStorage/Shared/ShopCatalog.luau), [Entitlements](../src/ServerScriptService/Entitlements.luau) and [Commerce](../src/ServerScriptService/Commerce.luau). Preserve existing universe-scoped mappings, including retired owner benefits. Spectrum, Encore and Afterimage are existing keys. The other five proposals have zero IDs in the local catalog. The earlier Movement offer and legacy owner-only cosmetics remain separate. Keep Studio, zero-ID rehearsals, invalid or duplicate mappings, unavailable saves and closed sessions out of checkout.
- **Presentation.** Keep price retrieval in [ShopUI](../src/StarterPlayer/StarterPlayerScripts/ShopUI.luau). Resolve the correct item kind and ID on the viewing client with `GetProductInfoAsync`. Display only current, valid, on-sale `PriceInRobux`. Bind a lookup to its card and item identity. Discard late results after a close, refresh or item change. Disable spending while checking, offline or off sale. Distinguish ownership, preview, equip and purchase. Allow cancellation without a repeated prompt. Verify narrow touch layouts, text clipping, controller focus return and keyboard dismissal.
- **Server authority.** Accept an allowlisted key, resolve the ID server-side and check session, eligibility, cooldown, existing ownership and incompatible benefits before prompting. A client request cannot set ownership or reward quantity. Check pass ownership on join and refresh after a recognized successful pass prompt. Preserve the last confirmed state across a transient lookup failure. Never infer a fresh grant from an error. Invalidate stale asynchronous work on departure, reconnect or a newer refresh.
- **Permanent versus repeatable.** Keep `DoubleXP` distinct from `XP`, the existing 30-minute developer product. Keep `Coins` separate too. Preserve active timers, stored boosts and valid pending receipts. Block redundant new purchases during conflicting or unresolved ownership. Explain any unrecoverable overlap before considering sale. A late receipt still needs resolution independently of new prompt eligibility.
- **Durable grants.** Review [BoostLedger](../src/ReplicatedStorage/Shared/BoostLedger.luau) and the single receipt route in Commerce. Link the transaction to the expected player and mapped developer product. Commit the grant and `PurchaseId` marker together. Return `PurchaseGranted` only after durable success or a confirmed prior grant. Use `NotProcessedYet` on unresolved outcomes and investigate unknown products. Do not clear old deduplication markers to free space. A full ledger should block new sales before prompting. Keep receipt identifiers inside transaction handling.

## Free progression and economic review

Use [Progression](../src/ReplicatedStorage/Shared/Progression.luau), the reward path in [Bootstrap](../src/ServerScriptService/Bootstrap.server.luau) and the [pacing fixture](../tests/ProgressionPacing.luau). On an eligible 100 XP base award, expect 100 free, 110 with VIP, 200 with either XP multiplier and 210 with both VIP and one XP multiplier. Timed and permanent Double XP together still give 200 before VIP. Check small awards for per-currency remainder carry and test session boundaries. Verify fixed grants bypass bonuses and final XP credit stops at the level cap.

Use the [offline economy simulation](../tests/lune/economy_review.luau) to compare free, VIP, timed XP, permanent XP and combinations with consistent inputs. Add separate scenarios for travel, quests, KOs and session breaks when the fixture does not model them. Record minutes and encounters to each unlock, cap waste, coin sources, spending and time to first affordable gear. Vary accuracy, power, idle time and player skill. Test what happens when players meet earlier in PvP with different earned levels. A paid speedup can affect level-derived health or damage even with identical same-level combat. Preserve a satisfying free path if any paid offer is removed. Record assumptions and measured or simulated results separately in the [economy review](ECONOMY_REVIEW.md).

## Retention and measurement

Return goals should come from an earned beam, a discoverable quest or a new encounter. A returning player should understand where to resume even after missing days. Keep daily reward dates and duplicate prevention authoritative. Allow a complete free session without opening a shop.

Use this measurement plan only when approved. A local event collector or fixture can verify event shape and ordering. It cannot establish real sales, return rates or production telemetry delivery.

| Question | Measurement | Guardrail |
|---|---|---|
| Does the free loop work? | First successful cast, eligible hit, earned reward and first tier unlock per eligible first-time cohort | Separate normal microphone use from Test Beam, automation and unavailable voice. |
| Is the offer clear? | Unique eligible shop visits, previews and voluntary prompt requests by offer and version | Treat cancellation as a normal outcome. Do not count ownership restoration as a sale. |
| Does delivery work? | Confirmed grants, unresolved transactions and processing errors by offer category | Keep transaction retry counts separate from unique grants. Check refunds and revenue only against authorized platform reporting. |
| Is progression healthy? | Aggregate earned and spent coins, milestone times and cap waste | Distinguish free and paid pathways. Avoid interpreting self-selection as a causal effect. |
| Do players return? | Day 1, 7 and 30 return rates grouped by first visit and build | Report only mature cohorts with denominators. A short rehearsal cannot measure retention. |

Use allowlisted, low-cardinality fields. Avoid raw identifiers, voice, speech transcripts, chat, payment details, device fingerprints and player-entered text in custom analytics or review files. Keep analytics failures off the reward path. Do not send events, access live player histories or change dashboards during a local review.

## Release and rollback rehearsal

1. Record the exact local build, catalog keys, migration assumptions and tested session. Use disposable zero-ID places. Run the kit verification and compilation suites and review any failures. Match [shop price handling](../tests/shop_price_requests.py), [ownership refresh](../tests/entitlement_refresh.py), [commerce lifecycle](../tests/commerce_lifecycle.py) and [receipt tests](../tests/boost_ledger.luau) to current behavior.
2. Exercise unowned, already owned, grandfathered, missing ID, off-sale, mismatched metadata, interrupted lookup, duplicate click and cancellation. Reopen the shop through touch, keyboard and controller. Check previews in both worlds, including the eleven default unlocks, without granting paid benefits in the test build.
3. Use isolated fixtures for synthetic ownership and receipts. Include concurrent delivery, lost response, cap, shutdown, saved boost, purchase overlap, rejoin and stale callback. Compare the same cast, dodge and reward with and without a cosmetic. Keep real checkouts and production rights checks open.
4. Stop rollout on duplicate rewards, ownership loss, a mismatched quote, unearned functionality, impaired visibility or a combat advantage. In the rehearsal, disable new prompts, restore the last compatible behavior and keep rightful access, existing timers, ledger records and outstanding receipt processing available. Verify that older saves and newer data remain readable. Never roll player history back as a substitute for fixing code.
5. Have independent reviewers inspect code, shop copy, regional price failure states, gameplay and evidence. Record the corrected build and repeat any failed check. An authorized operator must separately approve any hosted offer, ID, pricing, data or release change. Approval for one action does not cover the others.

## Project skills

Use [Roblox monetization](../.agents/skills/roblox-monetization/SKILL.md) for store design and [game economy](../.agents/skills/game-economy/SKILL.md) for pacing. Use [cosmetic development](../.agents/skills/cosmetic-development/SKILL.md) for appearance choices and [purchase security](../.agents/skills/purchase-security/SKILL.md) for ownership and delivery. Use [player retention](../.agents/skills/player-retention/SKILL.md) for return play, [game analytics](../.agents/skills/game-analytics/SKILL.md) for measurement and [live operations](../.agents/skills/live-operations/SKILL.md) for launch and recovery.

## Official Roblox sources checked 26 December 2026

- [Passes](https://create.roblox.com/docs/production/monetization/passes) cover one-time privileges. [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) cover repeatable purchases. [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService) documents ownership checks, product metadata and receipt handling.
- [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing) and [price optimization](https://create.roblox.com/docs/production/monetization/price-optimization) explain dynamic pricing and checking displayed prices. No regional policy, price test or offer setting was changed here.
- [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items) have separate requirements. This plan uses deterministic benefits.
- [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events) and [economy events](https://create.roblox.com/docs/production/analytics/economy-events) require a published server for production collection. [Retention](https://create.roblox.com/docs/production/analytics/retention) defines the day-based cohorts used above.
