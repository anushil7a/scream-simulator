# Scream Evolution launch checklist

Checked December 30, 2026. The [Roblox listing](https://create.roblox.com/dashboard/creations/experiences/10787608691/game-details) now reads **Scream Evolution**. Earlier names were **Private Dec 14** and **Scream Beam Simulator**. Use universe **10787608691** to distinguish it from other copies. It remains private. The listing and Hall access setting are live. The new gameplay and release code are local. Never change the current QA installation to Public.

## What the owner does first

1. Open [Content rating](https://create.roblox.com/dashboard/creations/experiences/10787608691/content-rating). The details prerequisite is resolved. Click **Start questionnaire** and answer as the creator. The page showed **No ratings assigned**. Review the most intense content available anywhere, including the highest-level abilities, PvP, stylized damage, knockouts, boss fights, water deaths, screen flashes, chat and purchase features. Check the actual frequency and presentation. Distinguish fixed cosmetics from random paid items. Do not assume a particular rating or submit guessed answers. [Roblox content ratings](https://create.roblox.com/docs/production/publishing/content-ratings)
2. Choose the first audience. I recommend a small 16+ release after the private checks. The [Roblox publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places) lists a creator account at least two days old, in good standing, with an age check and the required rating answers. Complete any account prompts directly with Roblox. Never send identity documents or verification codes to the development team.
3. For **under 16**, [Manage audience](https://create.roblox.com/dashboard/creations/experiences/10787608691/manage-audience) showed identity verification, two-step verification, a full rating, an engaged-player milestone (0 of 100 at inspection) and a Kids and Select fee step. Roblox describes age-dependent verification, an eligible rating, evaluation and a qualifying two-month Plus or Premium subscription or fee. Check what the dashboard actually offers your account. The displayed 1,000 Robux path has refund conditions. These are wider-reach steps. No fee is required just to run these local tests. Nothing was purchased.
4. Review [Game details](https://create.roblox.com/dashboard/creations/experiences/10787608691/game-details). The saved name, gameplay description and **Simulation → Incremental Simulator** were verified after reload. Roblox limits genre changes to once every three months. Review the start-place [icon](https://create.roblox.com/dashboard/creations/experiences/10787608691/places/113152333117169/icon) and [thumbnails](https://create.roblox.com/dashboard/creations/experiences/10787608691/places/113152333117169/thumbnails). Three optional Studio captures were prepared locally. Lead with Eclipse, then Aurelia and Hall. They show a staged Test Beam and an arena view with HUD hidden. No artwork or video was uploaded. Use representative art with permission for any depicted avatar or assets. [Thumbnail standards](https://create.roblox.com/docs/production/publishing/thumbnails) · [Discovery](https://create.roblox.com/docs/discovery)
5. Confirm the production save policy. **The public build uses a separate progress store.** QA levels, XP, records, daily streaks and test grants stay in QA. A player without an existing production profile starts fresh. No QA records are deleted or imported. Existing Roblox pass ownership is checked separately. If QA progress must carry over, pause here and plan a reviewed migration.

## Verified configuration

| Area | Observed or changed | Remaining check |
| --- | --- | --- |
| Start | Overworld 113152333117169. 50 players, automatic social slots. | Confirm new join lands in Nexus City. |
| Child | Resonance Hall 140676738075387. 50 players, automatic social slots. Changed [Hall access](https://create.roblox.com/dashboard/creations/experiences/10787608691/places/140676738075387/access) to **Secure within Universe only** and verified after reload. | Direct joins and external invites to Hall are intentionally unavailable. Test server portal both ways. Test invitations from the Overworld. [Teleport access](https://create.roblox.com/docs/projects/teleport) |
| Devices | Desktop, mobile, tablet, console and VR selected. Free to play. Recommendations exclusion off. | Hardware testing remains open. Check VR comfort and controls before advertising support. Check physical Xbox and PlayStation devices and TV edge clipping. |
| Communication | Studio showed Voice Chat and camera enabled. Chat group APIs off. Cross-server text chat on, strong language off. | Test two eligible accounts and an ineligible or muted account. Turning Beams off does not mute Roblox voice. Keep native mute, block and report accessible. [Voice requirements](https://create.roblox.com/docs/chat/voice-chat) |
| Security | HTTP requests, Studio access to API services, third-party sales and third-party teleports off. No permissions changed. | Keep these off unless separately reviewed. Same-game server teleports do not require third-party teleport permission. |
| Store | Creator Shop showed 12 listed passes and both 30-minute developer products unlisted. New packages retain ownership checks and disable in-game checkout. | Leave boosts unlisted. Check for outstanding receipts before rollout. No real purchases tested. Do not enable checkout or external product sales until both places map products and pass grant, duplicate, retry and rejoin tests. [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) |

## Which build to use

| Local build | Allowed use | Progress and tools |
| --- | --- | --- |
| `453a0737780c` | Studio only, open a copy of each place separately | Zero IDs, temporary progress, Studio tools. Never publish. |
| `isolated-test-7588e902b112` | Optional private QA deployment with separate approval | Isolated QA store, owner-only Test Tools and pass trials. Keep private. |
| `public-candidate-fd44b21371a2` | Offline candidate for a private launch rehearsal after approval | Production profiles, public daily claims, Test Tools disabled for everyone including the owner, in-game checkout disabled. Never use in Studio Play. |

The legacy **--release** command targets a different universe with a different starting world. Do not use it here. Match IDs and both hashes before any approved deployment. Opening the old private game to the public would still point players to the QA store.

## Deployment gates for the development team

The offline preflight intentionally exits 1 with two unresolved operational holds. Do not silence the check. The package alone cannot prove the following.

- **WRITER_FLEET_UNVERIFIED** — Inventory all places, active public, reserved and private servers, and administrative writers for this universe. Match versions to the two candidate writers. Verify new public profiles use `ScreamSimulator_v1` with schema 6 in both worlds. Preserve `ScreamSimulator_IsolatedQA_v1`. Confirm there are no old writers or mixed routing before opening joins. Server shutdown, migration, snapshot creation and data recovery require separate authorization. [Data stores](https://create.roblox.com/docs/cloud-services/data-stores) · [Roblox updates](https://create.roblox.com/docs/projects/update-games)
- **TWO_PLACE_ROLLBACK_UNVERIFIED** — Before a cutover, record current version numbers and settings, preserve both original files, and review a compatible two-place rollback against profile acquisition, claims, ownership and pending receipts. Overworld 24 and Hall 19 were the last confirmed private QA versions. They are **not** a production rollback. Verify any proposed replacement uses the same production store, schema and reciprocal roles. If unsafe, keep access private and fix forward. Restoring a place does not restore its data. [Storage recovery](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)

After **separate approval** for each requested action, use a quiet private window. Deploy the child Hall first, then Overworld, to the existing IDs. Verify both cloud versions against the expected files, access and embedded settings. Do not open the audience between uploads. Refresh the live-server inventory. Run the following test with consenting accounts in the Roblox app, using approved test data only.

1. Join by the start page. Check voice-eligible, permission-denied, mute, voice dropout and rejoin. Try Hold with no mic on a new profile. Test full Hold in PvP with entitlement and at level 50. Confirm ordinary players and owner have no Test Tools on the public candidate.
2. Test two players together and apart. Check trainer retaliation, moving beam origin, visible boss hits, assisted kill credits, PvP safety, party restrictions and death. Check that a board survives a dry jump and a dodge follows facing.
3. Change settings, earn progress, collect one daily, then go to Hall and back. Verify progress after both joins and a full rejoin, a second claim refused, and no inventory or record duplication. Confirm portal failure leaves a recoverable character and accurate save warning. Test accessible UI scale and reduced effects with a controller and phone. [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility)
4. Check owned and unowned passes in both worlds, including revocation after a test session. Check the two soundtracks, beam sounds, boss cues and denied asset warnings on an ordinary player account. Profile a populated fight on low-end hardware. Check frame time, server/network cost and memory over repeated round trips. [Performance](https://create.roblox.com/docs/performance-optimization/improve) · [Server validation](https://create.roblox.com/docs/scripting/security/client-server-boundary)
5. Only once the gates are closed, the owner may release from **Publish settings → Manage audience → Release publicly on Roblox**. Review current account prompts, audience and region limits at that time. Keep scope narrow and monitor joins, error reports, save warnings, travel failures, receipt backlog and mobile performance. Keep a verified way to restrict access and restore the whole pair if a serious issue appears.

## Local reproduction

Use the kit environment in cmd.exe. Recheck creator and membership using Roblox before generating a new owner record. See the paired build manifest for exact file digests. The reviewed membership file under the ignored build directory contains only the following public identity fields.

```json
{"universeId":10787608691,"rootPlaceId":113152333117169,"placeIds":[113152333117169,140676738075387],"creatorType":"User","creatorTargetId":218290636}
```

```bat
..\Build.cmd --quiet
..\Verify.cmd --quiet
call ..\Tools\Environment.cmd
python -B tests\verify_lune.py --pair ..\Play\local-rehearsal-453a0737780c
python -B tools\build_world_pair.py --public-candidate 140676738075387 --verified-places build\publish-check\Dec14-public-check.json --output build\publish-check
lune run tests/lune/public_candidate.luau build/publish-check/public-candidate-fd44b21371a2
lune run tools/public_pair_preflight.luau build/publish-check/public-candidate-fd44b21371a2 --daily=on --checkout=off
```

Use newly generated directory names if sources change. Static checks on the candidate found 29 guarded Overworld executables and 24 in Hall, identical writer hashes, correct routes and no QA-only privileges. The candidate passed 18 negative controls. Local verification passed 404 commands including 155 production compiles. Another 48 offline Lune suites passed. The 24-VIP, 10-second simulation reduced repeated avatar queries from 47,664 to 4,464 at 60 Hz. Device FPS remains unmeasured. Studio rehearsals verified the settings panel, mute response, rapid volume changes and Arcade's unsaved result. The earlier UI rehearsal also verified the VIP title while sprinting and its removal after pass testing ended. Real save, purchase, voice, multiplayer and physical-device checks remain open.
