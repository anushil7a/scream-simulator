# Boss contact and rewards

## Simultaneous solo and shared encounters

On 9a0113e55532, four Studio clients visited all seven boss sites together. The party and active solo player each dealt 4,985 damage to separate copies. The observer’s private boss finished every sampled wave at full HP. The party received 503 coins and 1,708 XP in total after individual rounding. The solo player received 510 coins and 1,715 XP. All 21 receipts and all 43 automatic casts reconciled. No Test Beam use or foreign damage was recorded. See `Evidence/SameArena.html` and `Evidence/CheckSameArena.py` in the kit. The probe staged player levels, positions, aim and synthetic RMS. It tested local replication and party remotes on one PC.

## December 26 · contact and credit checks

The kit’s `Evidence/Latest77.html` covers all seven bosses at every unlock level on 0d2e327cf637. The normal automatic client, using scripted RMS and aim, produced 447 server HP drops from 77 casts. Each cast had five or six drops, with 462 total beam events. The final health bars, client HP and damage totals agreed. These short casts tested contact. See the separate four-player defeat and cooldown results in `Evidence/PartyRaid.json`.

`Evidence/Region70.html` records 70 separate level-one automatic casts on 6b48cb9848b9 across four private Studio encounters. For each boss the targeting script aimed at the head, hands, arms, feet, legs and chest. All 70 casts produced repeated damage (367 drops, 1,180 HP). Each cast had at least two server beam directions aligned with recent animated aim samples. A targeted part can sit behind another part. This test does not classify which surface a ray intersected first.

On 9a0113e55532, a new two-client ordinary resident check retained earned credit through an involuntary kick. Subsequent cooldown-spaced casts on a separate resident paid only one full base budget. The full client used synthetic power with temporary profiles and staged targets. See `Evidence/CreditLive.json` and `Evidence/HallCurrent.json`. Production source comparisons are in `Evidence/PanelScriptHashes.json` and `Evidence/CreditScriptHashes.json`. Manual voice and physical devices remain open.

## Personal encounters and opt-in parties

[BossRooms](../src/ServerScriptService/BossRooms.luau) gives each solo player a separate simulation. [PartyRoster](../src/ServerScriptService/PartyRoster.luau) groups consenting players in one server. Each participant gets a private view of the same authoritative party encounter. Player-specific reward cooldowns survive changing groups. [PartyNpcRewards](../src/ServerScriptService/PartyNpcRewards.luau) splits an ordinary NPC's remaining reward budget by eligible damage. The [party guide](PARTY_RESEARCH.md) records current rules and optional features.

A 77-cast Studio rerun on `09c8f26287f6` used normal automatic controls with synthetic voice power and the private boss display. On `0d2e327cf637`, two scripted Studio clients confirmed isolated solo HP, shared party credit, rejection of a repeated invite and PvP protection through leaving inside Meridian Bowl. The 350 HP Aurelia split 180/170 and paid 25/24 coins and 77/72 XP. The second player landed the final hit. An NPC took 42/18 damage and paid 4/1 coins. The solo control after returning to the Bowl dealt 97 damage. See the kit’s `Evidence/Party77.html`, `BAND0D2.log` and `CheckParty.py`.

## Local rerun on 066a43833bd6

In the disposable Overworld the seven bosses and eleven tiers yielded 77 automatic casts, 445 descending HP updates and 4,389 displayed damage. Server health and client indicators agreed. These casts used scripted microphone power. A separate level-one Test Beam sweep recorded hits in 70 aim windows across 21 casts. The moving Captain hand received 21 damage in seven updates with the torso hidden. The cutlass alone received zero.

Two separate Play runs in the same zero-ID Studio window started from fresh level-95 profiles. The regular and simulated cosmetic variants each used 16 casts, defeated all seven, and received 510 coins and 1,715 XP. No Test Beam commands or persistent saves were used. The kit records both server and client observations in `Evidence/FinalSurveySeven.json` and `Evidence/FinalPassCombat.json`. See `Evidence/CheckCandidate.py` for the checks. Real microphones, contribution splits across human players, network latency and persistent rewards remain separate tests.

## Finding

A solo Studio session on the zero-ID Overworld at 03afb284e432 reproduced the complaint. From inside the Metronome ring, the level-one Test Beam produced 14 effect frames and no health loss at 100% power. MaxLevel at the same location changed HP from 265 to 113 in six updates. This reproduced a level-dependent rejection. The client and server checked the reward level before targeting the encounter.

A second problem remained after opening encounters to every combat level. The visible boss is a client-built, animated model with non-queryable parts. Server geometry consisted of three vertically spaced samples relative to an invisible root. The camera selected that root's box. Aiming at an extended limb could miss even with a clear line of sight. The first seven-cast sweep on d7f6f6b53c46 confirmed just 37 of 49 regions, including misses on the Metronome's gauntlets and the Golem's fists.

## Changes

- [BossService](../src/ServerScriptService/BossService.luau) validates combat context, level, ring, height, PvP participation and boss availability. A valid level from 1 to 100 can fight. [BossRules](../src/ReplicatedStorage/Shared/BossRules.luau) records all successful hits for retaliation. Only damage inflicted at or above the boss's reward level counts towards the existing contribution threshold and payout. Gaining a level during a fight does not credit earlier hits. Tests still grant no progress.
- [BossBody](../src/ReplicatedStorage/Shared/BossBody.luau) derives boxes from the existing Blender-authored components. It follows [shared animation](../src/ReplicatedStorage/Shared/BossPose.luau) at the server's root transform and attack times, including a resting pose for reduced-motion users. It includes fingers, the Captain's hook, peg and boots. Weapons, shields and detached effects do not extend the hit area.
- The camera selects the nearest body contact. The muzzle uses the actual beam width and clipped range. The server repeats geometry and line-of-sight checks with server data. All three combat dispatch paths resolve at most one hit per boss per tick. No client part identifiers, additional remotes, collision groups or published assets are required.
- Body component boxes approximate curved surfaces and triangles. Rendering can interpolate moving poses between server updates. Coverage is intentionally forgiving at the resting pose. Very close tangents, camera grazing angles and network latency remain worth testing. A supplemental isolated-boot stress case from below ground missed a tangent. It did not reproduce on the intact model at normal eye height.

## Reproduction and regression

The follow-up [core width change](BEAM_PROGRESSION_REVISION.md) replaces the original fixed tolerance. The server calculates contact against the full core and the final 12% tapered cone. Aimed actors use their standing torso-to-head and torso-to-feet axis with a one-stud body radius. When the offset brings an actor into range, the root and the contact height must both have a clear sightline. Bosses still use articulated boxes. An outward cosmetic stroke crossing cover cannot turn a miss into damage.

Use the kit's DevShell from the checkout.

~~~bat
python tests/boss_service.py --negative-controls
python tests/boss_aim.py --negative-controls
python tests/free_aim.py --negative-controls
python tests/test_beam_damage.py --negative-controls
python tests/boss_pose.py
lune run tests/lune/boss_body.luau
lune run tests/lune/core_contact.luau
~~~

The geometry suite exercises all seven rigs and 14 attack patterns. It checks 5,940 tier projections, 2,160 four-sided rays, 540 isolated components, 540 reduced-motion cases, 360 prop exclusions, 82 boundary cases and 420 miss or invalid cases. A separate Studio server execution with native datatypes returned zero errors. These checks exercise geometric computations with synthetic poses. They cannot establish remote damage or player control.

For native QA, use separate fresh solo Play sessions on disposable, zero-ID Overworld copies. Keep the client in focus during the number checks. Run the indicated server file before its matching client. End Play to discard each fixture.

| Check | Files under tests | Evidence |
|---|---|---|
| All tiers | StudioBossMatrix.server.luau and StudioBossMatrix.client.luau | Server HP steps, actual Test Beam events, client damage totals, health bars and visible number |
| Body regions | StudioBossBody.server.luau and StudioBossBody.client.luau | Two passes, 14 casts, 49 targets including both arms, hands, feet and head |
| Defeats | StudioBossMatrixDefeat.client.luau | Full HP to zero, hidden bar, respawn countdown and unchanged test balances |
| Reward isolation | StudioBossMatrixRewards.server.luau | Real service with simulated participants and time. No player profile writes |

On 92dceec4e271 the first revised sweep confirmed 48 regions. One right-boot tick came too early after an aim change to attribute confidently. The follow-up kept the 100 ms guard and used longer dwells in two passes. On 5ce9c857d97e all 49 passed, including seven outside the old sample envelope. The final 48dec9a15e5e rehearsal added both legs and chest in a third pass using the kit's FullBody70 probes. All 70 aim windows registered damage. These samples measure successful shots in each direction. The server does not identify the first surface struck. All seven defeats were repeated on the same build. The automatic client also registered 12 damage ticks from a moving gauntlet to a boot using synthetic input. A separate level-95 temporary profile earned seven correct receipts through 22 ordinary attacks driven by simulated microphone input on 48dec9a15e5e. Metronome paid nothing during its five-minute cooldown, then granted 35 coins and 100 XP once after expiry. Saving was disabled. The service test covers simulated splits separately. See the kit's Results.md and Evidence folder for raw data, exact builds and caveats.
