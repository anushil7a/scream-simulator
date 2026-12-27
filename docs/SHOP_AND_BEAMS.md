# Shop, color pass and level-based beam effects

Creator Hub lists all eleven permanent pass assets in the owner's private experience. All were Offsale on December 1, 2026. The store resolves prices and entitlements at runtime. The paired gameplay builds await deployment. [Private build handoff](RELEASE_HANDOFF.md#private-two-place-build)

## Owner-approved behavior

- One permanent Spectrum pass unlocks the hue-only beam-color picker. Yellow is the new/default base; retired free preset choices are no longer selectable. Existing saved legacy auras and exact custom shades are preserved. Explicit hue edits use full saturation/brightness; simply opening Style does not normalize saved colors. Ownership is checked on the server before equipping or broadcasting a custom color; a saved selection alone grants no entitlement.
- Double XP and Double Coins are separate repeatable developer products. Each new confirmed receipt atomically activates 30 minutes from the later of current time or existing expiry, including time offline. Duplicate receipts do not add more time. Previously saved inventory tokens remain manually usable; the multiplier stays 2x. XP and coin timers are independent.
- Freerunner grants extra jumps and consecutive rolls in both worlds. Extra rolls do not extend dodge immunity. Personal cosmetics stay active across PvP boundaries. Guide markers preserve the PvP warning.
- The shop shows Unavailable for offers without configured IDs. Configured prices come from Roblox for the current player.

### Movement passes · December 27

DoubleSpeed doubles walk and sprint speed in both worlds. An owner can switch to regular speed for precise jumps. EchoBoard is a permanent Overworld ride for travel over land. Its owner can ride or dismount from the store. The Hall only shows ownership. Review speed differences in equal-time PvP and test mounted route access before activating sales.

Private Dec 14 has separate IDs for eleven permanent passes, including both movement passes. The next approved build checks website purchases through server ownership on join in Hall 113152333117169 and Overworld 140676738075387, both in universe 10787608691. A player already in a server may need to rejoin after buying. The private store disables all in-game checkout. Both developer product IDs remain zero. The original experience keeps its own pass mapping. Studio and zero-ID rehearsals do not grant ownership from these IDs.

[Roblox passes](https://create.roblox.com/docs/production/monetization/passes) and [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService) were checked on December 27. The [mapping test](../tests/private_universe_passes.py) uses simulated server responses for both places and checks revocation, fixture exclusion and disabled checkout. Rejoin, respawn and two-way travel with an existing owner still require a hosted check. No pricing or sales changes are part of the local integration.

## Configuration before release

Use the following suggested base prices when setting up approved products under the intended experience. Prices in the live UI come from Roblox product information for the current player.

| Offer | Type | Proposed base price | Benefit |
| --- | --- | ---: | --- |
| Spectrum | Pass | 149 Robux | Full beam hue picker |
| Freerunner | Pass | 99 Robux | Extra jumps and consecutive rolls |
| Encore | Pass | 79 Robux | VIP title and bonus rewards |
| Afterimage | Pass | 99 Robux | Dodge trail |
| City Glow | Pass | 59 Robux | Personal gold outline |
| Signal Deck | Pass | 69 Robux | Personal Beam Collection theme |
| City Crest | Pass | 49 Robux | Personal City map trim |
| Pulse Frame | Pass | 49 Robux | Personal beam HUD trim |
| Route Lights | Pass | 39 Robux | Personal guide marker accents |
| Harbor Badge | Pass | 49 Robux | Private overhead badge |
| Sprint Ribbon | Pass | 69 Robux | Private sprint trail |
| Double XP | Repeatable product | 39 Robux | 30 minutes of double XP |
| Double Coins | Repeatable product | 29 Robux | 30 minutes of double coins |

The private pass mapping is in [ShopCatalog](../src/ReplicatedStorage/Shared/ShopCatalog.luau) with Freerunner configured in [Config](../src/ReplicatedStorage/Shared/Config.luau) via `MovementPassId`. Use a unique ID within each offer type. If two passes share an ID, both are disabled for pricing, checkout, and ownership refresh, including collisions with the Freerunner override. Ambiguous product IDs cannot be purchased or fulfilled until corrected. Retain old developer product IDs for any receipts that can still arrive. A zero ID displays **COMING SOON** and disables checkout.

Before enabling sales, use an approved test experience to verify pass ownership, regional price display, a real purchase receipt, activation, leave/rejoin and unavailable-data retries. Local mocks do not verify Roblox payment delivery or real datastores. Products remain disabled in Studio, disposable fixtures, temporary profiles and developer test sessions.

## Purchase persistence

`Commerce` is the only ProcessReceipt owner. It returns PurchaseGranted only after an atomic UpdateAsync both extends the absolute boost expiry and records its receipt ID (without minting a new inventory token). Failed or unknown receipts remain NotProcessedYet. Prompt close events never grant products. All transforms are retry-safe, including a write that succeeds while its response is lost.

Paid inventory, expiry timestamps and receipt IDs use `ScreamSimulator_Purchases_v1`, separate from gameplay saves. Normal profile autosaves and the test-session baseline cannot overwrite purchases. Legacy saved-token activations atomically consume a token and extend expiry; temporary operation IDs prevent retries from consuming it twice. Per-user locks, prompt/activation/refresh limits and server eligibility checks bound requests. Gameplay progress retains its existing session lease.

Receipt IDs are never pruned. At 8,000 receipts per user, new prompts/grants fail closed pending a reviewed ledger migration; duplicates still acknowledge safely. There is no background job or schedule. A datastore error invalidates the local purchase cache; reopening the shop retries loading (15-second throttle). Already stored purchases remain in the ledger.

## Beam presentation and performance limits

The sustained attack now uses an animated rig instead of a single thin line. White cores sit inside translucent colored cylinders. Traveling rings increase with level; level 40 adds a spiral, level 80 a second strand, and level 90 increases the spiral winding and ring count. The endpoint corona gains rays at levels 20 and 70. Width and core size grow between these milestones. Level comes from the server's latched attack, independent of the selected sound.

Combat damage, target geometry, 4-second duration and the owner's quiet beam SFX are unchanged. The November 11 core-game batch changes the automatic beam cooldown to five seconds after attack end. Rings/coronas are cosmetic and stay within beam width. There is no added camera shake, flashing light or extra audio. Reduced effects retain the core and endpoint only; distant attacks drop decoration beyond 110 studs and stop rendering beyond 180.

The existing manager caps attackers at 24 and expires stale pulses after 0.5 seconds. Rigs reuse parts across pulses and attacks. Allocation is capped at 512 Parts; decoration reserves five core slots per attacker. Animation updates at most 30 Hz before the slower HUD query throttle. These are bounded allocations, not a measured FPS improvement or a multiplayer performance claim.

## Reproduce local checks

Run `python tests/verify_local.py --build` with Luau and Rojo on PATH. Open `build/SustainedLocalPlay.rbxl` for the current game; press Play. Open `build/BeamReview.rbxl` for the six-tier showcase and geometry/pool audit. Open `build/ShopReviewVerified.rbxl` for the mocked UI layout audit at portrait 390x844, landscape 844x390 and desktop 1280x720. Preview purchase buttons send no real purchase requests. None of these review fixtures should be published.

Useful later cosmetic ideas: KO finishers, spawn trails, player titles and saved color presets. They are not sold or implemented in this change. Avoid paid direct damage/health purchases while validating the existing level advantage.

Roblox references: [developer product receipt handling](https://create.roblox.com/docs/production/monetization/developer-products), [purchase data persistence](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing), [regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing).

Current behavior and limits: [boost delivery](BOOST_PURCHASE_REVIEW.md), [hue-only controls](BEAMS_STYLE_REVIEW.md). Historical HSV/manual-token claims are superseded.
