# First session, combat and replay

Local candidate `6bfe95429a9a` on `feature/standout-vertical-slice`. Open the [Overworld](../rehearsal/MasterOverworld-LocalRehearsal.rbxl) and [Hall](../rehearsal/ResonanceHall-LocalRehearsal.rbxl) separately. Both are temporary, zero-ID games. Real travel, receipts, hosted saves and analytics delivery are outside this rehearsal. Keep owner Test Beam results separate from ordinary voice and Hold controls.

## What to try

| # | Player action | Expected result and limits |
|---|---|---|
| 1 | Face the gold ring just left of the fountain. | Five confirmed server samples light the speaker and point to Rookie. No coins, boss credit or bystander damage. Skip to keep exploring. |
| 2 | Select mic input in Settings. Calibrate in quiet, then speak comfortably. | Context hints cover arm, signal, obstruction and range. Turning beams off does not mute social voice. No voice samples enter journey events. |
| 3 | Choose Hold in Settings or start without voice. Aim and hold E, the shoulder control or PvE button. | Only the cabinet, training and solo boss encounters outside PvP. Same cast clock, shared cooldown, bounded power. Leavers and boundary crossings cancel. Parties and PvP still require voice for combat. |
| 4 | At 10 open Menu → Beams, compare Tiny Aah and Echo Pop. Try by the speaker. | Moving three-second preview, older appearance available for this visit only. Cosmetic preview cannot deal damage. Core size still reflects actual combat stats. |
| 5 | Train against Rookie, Brawler and Elite. | Track Rookie through recovery, sidestep the locked lane, find the open gap between Elite strikes. |
| 6 | Watch the weapon before each attack. | All seven bosses have three readable attack poses and recovery. Captain raises the cutlass, Typhon lifts his drums and Conductor draws in and turns the baton. Impacts stay tied to the server serial. |
| 7 | Cross a warning with three nearby advanced beams. | Less remote decoration and shorter victory effects, visible striking cores, motion and taper retained. Violet hazard insets have a light edge. |
| 8 | Move around either world, then trigger a warning and try the music slider. | Music covers the world and ducks while important sounds play. Overworld uses its existing fallback and Hall plays a local three-voice interpretation of the original. Full [masters](../assets/audio/world-scores.json) need approved IDs. Never upload bundled samples. |
| 9 | Leave the cyan apron and compare the middle with either wing. | Gold points forward, blue marks the return. Direct line 186 studs, flanks 326.7. Longest modeled exposed section drops from 177 to 45 at level 1 and 36.9 at 100. |
| 10 | In Boss Party propose a boss, check eligibility and reward lock. | Ready and Follow are separate choices. Decline keeps the existing guide. No forced travel, shared PvP or reward split changes. |
| 11 | Find Mic Volley via the map. Select Duo and trade three returns. | Landing cue follows the actual flight. Duo hang time accommodates alternating normal casts. No combat reset or currency. |
| 12 | Claim Boardwalk Dash once. Return to the west post and hold the prompt. | Shared countdown, four splits, visit-best line and separate Standard and Boosted records. No repeat payout. |
| 13 | Open Boss Mastery from the map. Counter a marked attack, then land the next legal cast. | Seven cosmetic medals and rotating weekly trio. Requires level, participation and server-confirmed counter. Test mode cannot earn medals. |
| 14 | Compare Standard, Focus and Sweep in Gear. | Free starter and Megaphone choices. Focus trades width for 24% more reach. Sweep gives up 24% reach. Alternative stances split the damage budget and revert for PvP. |
| 15 | From Hall safe spawn with mic ready, open Teleport and request a friendly duel. | Both players agree. Equal level 30, movement and combat stats, no gear or pass advantage, side swaps and optional rematch. No progress rewards. Leave, timeouts, death and disconnect restore ordinary play. |
| 16 | Follow the server journey in the offline fixture. | The first accepted activity sets Voice, Hold or Solo. An input preference is never reported as microphone availability. |

## Measurement and safe rollout

Server-only instrumentation in `Journey.luau` runs on a writable, linked game outside Studio, QA and tools previews. Bootstrap calls it after validated actions, actual credits, positive damage and authoritative arrivals. The daily coin-only path also signals its first grant. Profiles accept only fixed flags and a three-value first route. No new remotes, free text, voice recordings, user IDs in custom fields, coordinates or external analytics services.

The one-time entry step and five independent funnels cover nine markers. FirstAction counts route and contact or completed solo quest. FirstReward and FirstStyle count first XP or coins and crossing 10 independently. FirstEncounter counts boss damage and contributed defeat. RoundTrip counts Hall entry and same-game return from the paired source. Independent branches avoid Roblox inferring skipped actions. Fixed first-session key per player and persisted markers suppress repeats. Successful API calls do not prove dashboard delivery. Verify on an authorized hosted cohort before interpreting drop-off. See [Roblox funnel events](https://create.roblox.com/docs/production/analytics/funnel-events).

Schema 5 adds bounded mastery and journey fields. The prior guarded v4 writer rejects v5. Pre-guard writers can silently strip fields. Before deployment, verify **both** places, all active writers and rollback builds read and preserve v5. A schema 4 rollback can strand saves. Keep the old-server gate closed until drains and isolated rejoin, travel and rollback tests pass.

## Review and remaining checks

Eight workers handled onboarding, controls, trainers and bosses, stances and VFX, audio, Hall, parties and mastery, and the coast. The lead integrated, added journey events, reviewed and ran Studio. Cross-review caught a device reconnect canceling Hold, a duel availability failure, stale notices, course timing and late trail data, mixed-schema risk, contradictory starter guidance and low-contrast warnings. Targeted tests cover the corrections.

Run `..\Build.cmd --quiet`, `..\Verify.cmd --quiet` and in the kit environment `python tests/verify_lune.py --pair ../Play/local-rehearsal-6bfe95429a9a`. These cover source, compilation, simulated services and offline geometry. They cannot establish production multiplayer, real microphone transport or physical-device performance.

Human playtest priorities remain first-minute success unaided, comfortable voice and reconnect behavior, phone and controller reach, identifying each dodge while muted, three high-tier beams across a boss warning, two people completing a rally, four-person routing, mobility parity and duel restoration. Compare both full music masters with warnings on phones and headphones before a hosted release.
