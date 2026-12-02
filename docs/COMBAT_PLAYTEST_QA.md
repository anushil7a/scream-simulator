# Combat integration QA, November 16

Read current roadmap, boss encounter review, supporting NPC review and actual Equipment/Boss source. Reused previously consulted actual vault Boss Fight Design Patterns and canonical boss/gear/NPC guidance; no new concepts or balance changes introduced.

## Two players against Whispering Metronome

Two local Studio clients independently attuned the Chronos shard using its normal hold prompt, then fired at the same boss. The temporary level-30 players landed 24 server-confirmed hits each. One dealt 134 of 265 HP and earned 50 XP and 17 coins. The other dealt 131 and earned 49 XP and 17 coins. Each received one reward callback, completed their own survey, and had a reward cooldown. Each client received exactly one combined message during the observation window. Its amounts matched that player's wallet and XP changes. Reward shares round down per player.

The fixture supplied aim, focus and microphone power. It captured received messages before rendering. This run covered one defeat on a local machine with unsaved profiles. Voice hardware, internet play and reconnect behavior need separate checks. [Studio result](../tests/evidence/metronome-coop-2026-12-01.json)

## Reproduced and fixed

Actual-source `tests/boss_service.py` instrumentation counted 500 label Text assignments for five idle bosses over 100 scheduled ticks. New failing assertion caught this baseline. Cached static label strings, change-only property assignments, second-granularity countdown strings and reusable per-boss target arrays reduce this to five initial assignments for the same trace. Five arrays replace 500 empty table allocations; fully idle encounters skip target work. KO clears the retained arrays to release player/context references. No timings, damage, reward, opt-in or geometry rules changed.

Focused service/callback tests now pass 170 assertions plus combat wiring contracts. Existing catalog/assist/overkill/session/escape/dodge/protection/reset/respawn tests preserved. Actual Equipment template/fallback/weld/respawn tests and 133 support NPC model/route assertions passed; no additional concrete defect found in that bounded review. This is not exhaustive validation.

Full local verification: 27 pure/synthetic +149 mocked suites, production compilation and disposable builds. Native Studio, mesh import, real microphone, phone and multiplayer performance remain outside this QA. Reduced property-write/allocation counts are deterministic mock evidence, not measured Roblox network or frame-time savings.
