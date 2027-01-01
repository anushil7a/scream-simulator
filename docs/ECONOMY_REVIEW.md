# Scream Beam Simulator economy review

Local candidate checked 2026-12-26. **Hold paid acceleration for a matched-playtime PvP test.** After one modeled hour, the free player has 172 HP and 27.2 maximum DPS. A player with VIP and permanent double XP has 223 HP and 36.8 maximum DPS. The passes change reward speed, which brings forward stronger stats, thicker cores and eligibility for boss rewards. Players at equal levels with equal gear and input have the same combat formulas.

## Reproduce the comparison

From the checkout in cmd.exe, run this offline fixture.

```bat
call ..\Tools\Environment.cmd
lune run tests/lune/economy_review.luau
```

The [fixture](../tests/lune/economy_review.luau) runs the reward functions from [Bootstrap](../src/ServerScriptService/Bootstrap.server.luau) with local session, entitlement and clock stand-ins. It uses actual credit splitting, challenge order, the boost ledger, gear purchases and [combat stats](../src/ReplicatedStorage/Shared/VoiceCombat.luau). It simulates full-credit solo KOs against the [recommended training fighter](../src/ReplicatedStorage/Shared/TrainingRules.luau) from level 1 with zero currency. It buys each of the six gear items in price order when affordable and unlocked, equipping one at a time.

Assumptions match the steady case in [ProgressionPacing](../tests/ProgressionPacing.luau) for input and delays. Power starts at 80%, aim uptime is 75%, and each KO consumes whole four-second casts with five seconds of cooldown per cast plus eight seconds to retarget. Rewards arrive at the end of this modeled interval. The earlier pacing study omitted gear purchases and calculated challenge XP before KO leveling. This run includes gear and lets the server code apply KO XP first. Deaths, contention, misses beyond the uptime assumption, microphone failures, menus, network and other income are excluded.

## Progression

Cumulative simulated minutes from level 1. Timed means one 30-minute XP window starting at time zero. Both means permanent double XP and VIP.

| Scenario | 10 | 20 | 30 | 40 | 50 | 60 | 70 | 80 | 90 | 100 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Free | 7.8 | 27.3 | 59.1 | 97.0 | 151.1 | 221.3 | 287.8 | 377.3 | 469.1 | 590.5 |
| VIP | 6.9 | 24.7 | 54.1 | 87.9 | 137.4 | 201.2 | 261.8 | 342.8 | 426.5 | 536.5 |
| Permanent double XP | 3.9 | 13.9 | 30.1 | 48.8 | 76.5 | 111.5 | 144.8 | 190.9 | 236.8 | 297.5 |
| Both | 3.9 | 13.0 | 28.7 | 46.2 | 73.2 | 106.2 | 138.3 | 182.0 | 225.8 | 283.4 |
| Both plus timed | 3.9 | 13.0 | 28.7 | 46.2 | 73.2 | 106.2 | 138.3 | 182.0 | 225.8 | 283.4 |
| Timed only | 3.9 | 13.9 | 30.1 | 67.5 | 123.8 | 193.1 | 259.6 | 349.5 | 441.4 | 562.3 |

Of 453,623 XP to cap, 136,109 falls between levels 90 and 100, about 30%. That final stretch takes 121.3 minutes free and 57.6 with both passes, calculated before rounding. The first gear purchase takes 8.7 minutes free or with double XP, 8.2 with VIP. At 60 minutes the free, VIP, double and combined players reach levels 30, 32, 44 and 45. The last two have 1.40-stud cores versus 1.10 for the first two. Actual win rates still need testing.

**Reward arithmetic.** VIP adds one point per ten eligible base points, with separate session remainders for coins and XP. Leaving can forfeit up to nine tenths of a point per currency. Permanent and timed XP each double the base. Together they still double it. With VIP, 100 eligible base XP pays 210 and 100 base coins pays 110, or 210 coins during a separate timed coin boost. The fixture checks all eight VIP/permanent/timed XP combinations in single-point increments, timed coin overlap, expiry, fixed XP, the billion-coin limit and truncation at level 100. Ordinary XP stops at cap. Avoid offering redundant timed XP to permanent owners and disclose the lack of benefit at cap before a purchase prompt.

## Sources and spending

| Training route | KOs | Coins earned | Gear spend | Wallet at level 100 |
|---|---:|---:|---:|---:|
| Free | 1,220 | 6,100 | 4,200 | 1,900 |
| VIP | 1,108 | 6,094 | 4,200 | 1,894 |
| Permanent double XP | 610 | 3,050 | 2,400 | 650 |
| Both, with or without timed XP | 581 | 3,195 | 2,400 | 795 |
| Timed only | 1,157 | 5,785 | 4,200 | 1,585 |

The [gear catalog](../src/ReplicatedStorage/Shared/GearCatalog.luau) costs 4,200 coins in total. The final pack unlocks at 90 and costs 1,800. Buying every earlier item leaves the two permanent XP routes short by 1,150 and 1,005 coins respectively at cap. Buyers could skip upgrades or do quests. Show those routes alongside the gear price. At 80% input the fifth item's 1.28 multiplier already reaches the 100% power ceiling, so the final item adds no damage in this model. Avoid implying every upgrade raises maximum DPS.

Separate source checks below are excluded from the training totals.

| Source and conditions | Base XP | Base coins | Interpretation |
|---|---:|---:|---|
| Nine active quests, one claim each | 2,830 | 1,680 | Both passes give 5,943 XP and 1,848 coins. The hidden soccer quest accounts for 1,200 base coins. Retired tasks excluded. |
| Seven bosses, one full eligible share each | 1,715 | 510 | Both give 3,601 XP and 561 coins in one session. Level 95 starting point for this basket. No assumption about boss uptime, shared damage or repeat eligibility. |
| Four equal-level PvP KOs at level 50 against one opponent, 60s apart | 682 | 35 | The fourth pays zero. Preserve per-opponent cooldowns and taper before applying boosts. |
| Five eligible resident KOs during one cast | 15 | 25 | Initial hits and KO top-ups share a cap. Repeated observations and a sixth target add nothing. |
| 28 daily claims, below cap throughout | 3,224 | 1,248 | [Daily Signal](../staging/master-overworld/DailySignalClaim.luau) bypasses reward multipliers. At cap throughout the same schedule yields 2,054 coins and zero XP. Missed days pause progress. |

The first seven claims now pay 30 coins, 60 XP, 40 coins, 120 XP, 50 coins, 160 XP and a chest with 120 coins plus 280 XP. A returning player can afford the 100-coin Academy Megaphone by claim five without buying anything or earning additional coins. The base week totals 240 coins and 620 XP. Each of the next three weeks adds 20% of that base, then Tier 4 repeats at 384 coins and 992 XP. This puts the first 28 claims at 29.7% of the gear catalog price, up from 23.5%. The conversion at level 100 is one coin per four XP. The wallet cap still applies.

The [simulation](../tests/lune/economy_review.luau) compares visits spaced 1, 4 and 30 days apart. Each earns 1,632 coins and 4,216 XP over 35 claims with no missed-day payouts. These are tuning targets. The game has no measured retention outcome for the change. The QA builds use shared progress across the two places. Local rehearsals keep only session progress. The original release build keeps its claims disabled until its older-save compatibility checks are complete.

Research checked December 27, 2026. [Roblox onboarding](https://create.roblox.com/docs/production/game-design/onboarding) emphasizes an early reward and a clear next goal. [Adopt Me’s streak FAQ](https://upliftgames.zendesk.com/hc/en-us/articles/39533852927892-Daily-Streak-FAQ) describes a visible streak with restore options. Here the next prize stays visible after a claim and every player keeps their place automatically.

After gear completion, training still awards coins. Before adding another currency multiplier, test a repeatable, optional cosmetic coin sink such as earned stage-banner variants. Preserve gear affordability and free yellow beam readability. Track wallets by level and by time since the last useful purchase.

## Eight pass hypotheses awaiting validation

Values are planning inputs from [ShopCatalog](../src/ReplicatedStorage/Shared/ShopCatalog.luau), in Robux. Price approval and live offer availability remain unverified. Use platform pricing when eligible. Each row proposes a test before enabling sales.

| Pass key | Planning value | Hypothesis and validation |
|---|---:|---|
| Spectrum | 149 | Color ownership matters more when players can preview their current tier. Check yellow defaults, contrast and entitlement enforcement on reload. |
| Encore (VIP) | 79 | A title and modest reward bonus retain value after cap through coin income. Check title visibility settings, tiny rewards and whether late players have useful spending options. |
| Afterimage | 99 | Dodge styling feels expressive. Test reduced effects and opponent readability without changing dodge timing or protection. |
| AuraCollection | 199 | Persistent avatar styling is distinguishable from beam colors. Verify legacy City Glow access before showing another purchase option. |
| PremiumBeam | 299 | Alternate visuals are appealing without obscuring tier or hit boundaries. Blind-test tier recognition and compare hit geometry at equal level. |
| DoubleXP | 249 | A shorter grind may improve completion but widen PvP gaps. Hold until matched-time win rates, late engagement and redundant timed purchases are reviewed. |
| Loadouts | 99 | Switching saved styles offers convenience. Confirm that restoring a preset rechecks each underlying entitlement and grants no locked styles. |
| Finishers | 249 | Confirmed victories can feel more rewarding without changing credit. Check shared kills, reduced effects, duplicate events and defeat visibility. |

## Validation plan and sources

Official Roblox guidance checked 2026-12-26. [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding) recommends early progression and a clear core loop. Time first KO, first gear and level 10 separately. [Retention](https://create.roblox.com/docs/production/analytics/retention) highlights the risk of exhausting content too quickly. Compare return rates and activity after level 90 alongside completion speed. [Passes](https://create.roblox.com/docs/production/monetization/passes) distinguishes permanent privileges from repeatable boosts. Explain duration, overlap and audience before checkout. [Economy events](https://create.roblox.com/docs/production/analytics/economy-events) describes tracking income, spending and balances on published servers. No telemetry was sent.

Next compare equal-time and equal-level matches across input types, separating earned gear, skill, party size and repeat opponents. If accelerated accounts dominate at equal time, test level bands or normalized competitive stats before launch. Validate human progression, purchase authorization, entitlement refresh, receipt handling and save/rejoin behavior separately in approved environments. This fixture used no live data, purchases, Roblox Studio sessions or human playtests.
