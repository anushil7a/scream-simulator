# Quest writer compatibility and restart disclosure

Base: `af8c27723d173b1274b217853526c4d2fc3ca2cd`. No production persistence/schema, quest identity/reward, map or live setting changes.

## Confirmed mixed-writer release blocker

The historical pre-additive writer `7a0b044276a368c506a08ee2ce2c13b41067cb5c` knows eight quest IDs. Its actual `Profiles.Load` sanitizes and writes the acquired record atomically. It drops unknown additive quest progress and claims **during acquisition**, before autosave. Reward currency is retained. Sequential valid ownership is enough; no concurrent lease exploit is required.

The isolated fake-store reproduction executes pinned historical Profiles/Lease/catalog source, actual current claim helpers and current acquisition/release logic:

- Controlled Beams: claim yields25 coins/60 XP callback total; old acquisition deletes claim while retaining25 coins; after release, the next current session can earn/claim again, ending50 coins/120 XP callback total.
- Team Effort: same sequence yields50 then100 coins,120 then240 XP callback total.
- Current-to-current reload retains claims and blocks repeated reward; legacy garden claim remains. XP is a callback total here, not persisted XP. Noncatalog historical configuration is substituted with current fixture methods. This is not a full historical-server/native execution or a live incident claim.

A new schema field, token or compatibility flag in the same record cannot constrain already-deployed code that ignores it. A separate claim store introduces cross-record reward atomicity/migration risk and is not added speculatively. Runtime backward compatibility is **not fixed** by this batch.

## Explicit local guard, not deployment authority

`build_candidate.py` now includes `releaseGates.questWriters` with status `BLOCKED_UNVERIFIED_WRITER_FLEET` in every normal-candidate provenance sidecar. The sidecar records required serving/rollback inventory, exclusion/cutover evidence and limits. It never declares the candidate release-ready.

`python tools/quest_writer_preflight.py --inventory <reviewed-local-inventory.json>` verifies the candidate binary, current production source, project and referenced-file hashes. It requires a candidate-bound UTC inventory with explicit completeness/exclusion declarations, evidence references, serving commit IDs and either rollback commit IDs or explicit disabled rollback. Only immutable full local Git commit IDs are accepted; there is no fetch/authentication or Roblox access. Missing evidence/history and unsupported source structures fail closed.

For every declared serving **and rollback** writer, the tool runs its exact catalog block and full Profiles/Lease code with current noncatalog configuration mocks over isolated simulated storage. Each current ID is probed in four named states: partial, completed-but-unclaimed, claimed, and discovery-only without a quest entry. Each must survive acquisition, release and current reload; discovery-only must not fabricate a quest entry. Each subprocess has a10-second cap; an error/timeout is incompatible, not a pass. This is a necessary finite regression check, not a general proof of arbitrary historical writer behavior.

Example inventory shape (placeholders, **not evidence**):

```json
{
  "candidateArtifactSha256": "<exact rebuilt artifact hash>",
  "observedAtUtc": "<UTC time of operational observation>",
  "inventoryComplete": true,
  "incompatibleWritersExcluded": true,
  "inventoryEvidence": "<reviewed record identifying all possible writers>",
  "cutoverEvidence": "<reviewed completed drain/cutover observation>",
  "rollbackEvidence": "<reviewed rollback-floor or disabled-rollback record>",
  "servingCommits": ["<40-character verified commit>"],
  "rollbackCommits": [],
  "rollbackDisabled": true
}
```

Declarations and evidence-reference strings are **not independently verified fleet telemetry**. Even exit0 means only the declared writers passed a finite simulation. Output still says release blocked pending operational review and other gates. Reverify the actual possible writers immediately before any separately authorized rollout. The tool cannot prevent manual publication, inspect an omitted writer, repair already-lost flags or grant publication permission.

### Required rollout/rollback boundary

Before any new one-time rewards go live, establish that every writer a player can reach preserves their IDs and that rollback cannot reintroduce an incompatible writer. A compatible bridge may retain inactive quest definitions without exposing objectives, but no bridge deployment is attempted here. Drain/exclude all incompatible instances, verify the cutover actually completed, then retain a reviewed compatible rollback floor. Preserve all existing IDs/progress and normal ownership fencing. If this cannot be established, do not release this candidate.

Roblox's [update guidance](https://create.roblox.com/docs/projects/update-games) says publishing leaves existing servers running; delayed/scheduled restarts can still admit joins before restart. A publication or scheduled restart alone is not verified exclusion. [DataStore version history](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching) captures the first write per key per UTC hour rather than every intermediate write; it is not an automatic transaction-by-transaction undo for duplicated rewards. No rollback or store repair is performed.

## NPC restart disclosure

Astra found the earlier menu-only fix did not cover the NPC dialogue route. The actual `showConversation` renderer now labels an inactive partial quest `Restart:` and appends the same explicit unfinished-progress reset warning. It uses the current profile snapshot and canonical goal because the dialogue payload omits progress/goal. Active, completed, claimed and absent/locked choices retain behavior; callbacks still send the same AcceptQuest/ClaimQuest commands. No progression semantics changed.

## Evidence and limits

Focused commands (negative controls are explicit, not implicit in aggregation):

```text
python tests/quest_dialogue_restart.py --baseline
python tests/quest_dialogue_restart.py --negative-controls
python tests/quest_writer_compatibility.py --negative-controls
python tests/quest_writer_preflight.py --negative-controls
python tests/verify_local.py --build
python tools/quest_writer_preflight.py
```

Original670948d focused results:97 dialogue assertions/four controls plus the expected baseline failure;47 replay assertions, all-ID current/historical lifecycle probes and nine controls;36 preflight assertions/four controls. Full25 pure/synthetic +91 mocked suites,60 production compiles and all builds passed. After integration, only the new probe test was hardened against shared expected-data mutation; its final controls and preflight/CLI checks were rerun without changing production or builders. Independent review reproduced the alias false positive, then verified the independent expected snapshot and destructive-writer negative control.

The last command is expected to exit2 with the unresolved inventory gate, not succeed. Synthetic CLI inventories confirmed compatible local writers exit0 but remain release-BLOCKED, and the historical incompatible rollback writer exits2. They are explicitly not operational evidence. See the batch evidence JSON for exact commands, counts, logs and final hashes. Pinned historical files include full source/slice hashes and LF attributes for cross-platform reproducibility; their bytes were independently compared with the named Git commit.

No Roblox fleet, native DataStore, real microphone/network/phone or new native layout test was performed. No app opened, map edit, live service access, product/audio configuration, publication or release merge. Map remains paused pending owner approval. This batch makes the blocker explicit and reproducible; it does not erase it.

## Four-state oracle correction after 2daa39e

Astra independently showed that the original probe could miss two destructive mutations. Every discovered ID also had a quest record, so Sanitize could reconstruct discovery even if its availability-only preservation loop was deleted. It also seeded unclaimed progress only below goal, missing a writer that zeros completed-but-unclaimed progress. Current production passed Astra's additional probes; these were test false-positive risks, not established production data-loss defects.

The final probe now independently seeds partial, completed-unclaimed, claimed and discovery-only for every current quest ID, and checks an immutable expected snapshot across writer acquisition/release and current reload/final release. Discovery-only explicitly requires the quest entry to remain absent. Exact loop-removal and completed-unclaimed-zeroing controls fail as expected. Forty-seven original replay assertions, the current/historical probes and all eleven compatibility controls pass independently. The36 preflight assertions/four controls and synthetic CLI compatible/incompatible cases were rerun; release output remains BLOCKED.

This is finite coverage of four named positive states, not exhaustive validation of every absent/false/malformed profile or arbitrary writer. There is no production/schema/save behavior change. The full25/92/60 build checkpoint is2daa39e; this test/documentation-only follow-up reran affected probes/preflight rather than pretending another native or aggregate build ran. [Follow-up evidence](../tests/evidence/quest-writer-states-2026-11-11.json). The actual writer-fleet rollout gate stays unresolved.


## November 12 operational rollout decision

Rechecked at `0004c77`: the existing fake-store replay still reproduces both duplicate-reward paths, while the current writer preserves the four tested states for all ten IDs. The 47 replay assertions/11 controls and 36 preflight checks/four controls pass. No new persistence defect, migration or production change is claimed.

**Preferred next step: establish the real writer boundary, not add a second save mechanism.** Current Profiles uses `ScreamSimulator_v1` outside Studio, with no explicit scope argument. Roblox data stores are shared between places in the same experience. Inventory must therefore identify the universe, every reachable place/version, public/private/reserved instances, rollback artifacts, and any administrative/Open Cloud writer touching the same store/key space. A familiar place name, one recent join, an empty public-server list, or the absence of recent errors is not a complete inventory. No live inventory has been collected here.

A separately authorized maintenance cutover can be considered only with all of these gates:

1. Bind candidate and compatible rollback artifacts to exact source/bytes. Every possible writer must preserve the canonical ten quest IDs, goals, discovery-only, partial, completed-unclaimed and claimed state, plus the existing economy and lease semantics. Run the declared-writer preflight; its pass is necessary but not operational proof.
2. Arrange and verify a controlled join/write boundary across the affected experience and tools before additive gameplay can run. Any access restriction, restart, publication or live inspection needs separate authorization. Do not assume the current candidate can safely serve during old-server bleed-off.
3. Exclude/drain incompatible instances and verify completion, including invite/teleport/private/reserved paths and external writers. A scheduled restart time, publication success, or one empty server does not prove exclusion. If the supported controls cannot establish this boundary, stop the rollout.
4. Admit players only to the verified compatible candidate after that boundary. Keep a compatible rollback floor; never roll back to the eight-ID writer after additive state exists. An emergency that cannot retain compatibility requires another controlled stop, not an unreviewed older save writer.
5. Review actual runtime/save health under a separately approved test/release plan. This document does not authorize that work and does not declare a release ready.

A preservation-only bridge is an alternative when an exact deployed source is identified: retain all ten canonical quest states through acquisition/sanitize/save, but do not expose or accept the new objectives/rewards. It can establish a compatible rollback floor. It **does not** constrain still-running older code, remove the initial exclusion requirement, or reconstruct already-erased claims. No bridge artifact is generated against a guessed published version. A direct controlled cutover is simpler if a compatible rollback artifact and complete boundary can be established.

Rejected shortcuts: a new marker/schema/lease that deployed code ignores; changing the DataStore name or defaulting profiles; copying an old whole-place version over newer saves; blanket claim/reward grants; and a separate claim ledger without a reviewed cross-record reward transaction. Saved-version history is not evidence for reconstructing every lost claim. Keep the current runtime unchanged until the operational facts support a concrete safe step.

References checked November 12: [Roblox data-store scope and Studio warning](https://create.roblox.com/docs/cloud-services/data-stores), [update/restart behavior](https://create.roblox.com/docs/projects/update-games). Targeted vault reading: `04 Data and Persistence/Schema Migrations - Worked Case Studies.md`, Case 6; `41 Multiplayer Services/Server Shutdowns Soft Updates and Migration.md`, sections 1-3. Their newer-reader guidance cannot be retrofitted into already-running old writers.

Review outcome: independent source/design review agrees this is an operational release blocker. No schema/namespace, live data, game access, map, publication or rollback action changed. Exact rerun evidence is in `tests/evidence/quest-writer-revisit-2026-11-12.json`.


## December 2 private pair

The December 2 [release handoff](RELEASE_HANDOFF.md#december-2-private-test-candidate) pins both files from the owner ZIP. To check that pair, supply the directory containing `pair.json` and the independently recorded digests, in Hall then Overworld order. Run from the repository root with Lune 0.11.2.

```powershell
lune run tests/lune/release_pair_writers.luau build/world-pair/private-release-d6ee69384af3 6692e537ae58e2cf9bd084a29dec6f7cdc99fc79886059b34016badababa2907 5d950b394eac4b39b7678b408111c01c422e023ca48d4064b8a307b1ab3ddec6
```

The test executes the packaged save modules against a single in-memory store with separate server identities. Both three-visit routes passed with all ten quest IDs seeded as partial, completed and unclaimed, claimed, or discovered only. Across 24 acquisitions and releases (16 cross-place handoffs), the checked quest state, level, XP, coins, two purchased gear items and equipped selection survived. A released writer's save was refused. Removing the Hall's persistence quest catalog lost the first discovery flag and tripped the control. A wrong digest, swapped digests and reversed manifest roles were also rejected. An independent reviewer reran the positive test and the built-in catalog-loss control.

The older `quest_writer_preflight.py --inventory` checks the single-place `AutomaticVoiceCandidate.rbxl` and its provenance. Its source parser rejects the Hall's separate persistence and gameplay quest catalogs. Use the pair command above for these place files. Neither offline check identifies deployed writers or exercises Roblox storage, teleports, or concurrent sessions.

On December 2 at about 06:06 Eastern, Creator Hub's **Show published only** filter showed start place v27 (November 27 at 9:33 p.m. Eastern), preceded by v24, v23, v20 and v2. Nexus Overworld showed only v2 (December 1 at 11:35 p.m. Eastern). These are publication records for universe 10776634121. They do not identify Git commits, running server versions, external writers, or an approved rollback floor. Before public access, map each allowed serving and rollback version to reviewed source or authenticated place bytes, and document how incompatible writers are excluded. [Start place version history](https://create.roblox.com/dashboard/creations/experiences/10776634121/places/129633453937072/version-history) · [Overworld version history](https://create.roblox.com/dashboard/creations/experiences/10776634121/places/115277690549844/version-history)

### Published revisions in universe 10776634121

On December 2, Studio opened each published revision listed above by universe ID, place ID and version. Each copy was saved locally without playing or restoring it. The digests below identify those local Studio exports. The source comparison used script paths and source content with normalized line endings. It covers scripts only. [Roblox revision selection](https://create.roblox.com/docs/studio/cli)

| Place and version | Observed scripts | Save handoff result | Local export SHA-256 |
| --- | --- | --- | --- |
| Start v27 | 99/99 matched `5111a87` | Passed | `819ec0ee6739feaa78a3b03d805b3432f1892152d669955b0e06f5571f229173` |
| Start v24 | 98/98 matched `382b5bf` | Passed | `e4cfe791225a2718aebf87093763076fa1c8b022e9d7dc97acbe1255ded93527` |
| Start v23 | Same 98 as v24 plus `Workspace.GithubService` | Selected save modules passed | `989e425227e26b580940348c5ee04ba03db58636061a8a7e7c2f8e4b638e5d61` |
| Start v20 | 98 matched `73e1edf` plus `Workspace.GithubService` | Selected save modules passed | `8ba10077ac58e293a286b5a9e0f1b7159c60ea333d520256b3dd6297151bf2db` |
| Start v2 | 64/64 matched `ab0c2a0` | **Failed. Acquisition removed earned Megaphone ownership from storage. Exclude from rollback.** | `84521057b2d53ecf9125952decf5d677e7e7b829c8cc7b8ebb409b8d47c650cd` |
| Nexus Overworld v2 | Zero scripts or package links | No game save writer in this export | `95e010b941059a428e7e5fd26a1c40f6dbb42ce3b062dafccc5b97c2e61edbb5` |

To repeat a historical check, append the reviewed start-place export path and its digest from the table to the Lune command above. For example, the v27 export is `build/release-preflight/Hall-published-v27-Studio-export.rbxl`. Each passing run tested 48 simulated cross-place handoffs, including 32 between that historical writer and one of the two candidates. A wrong historical digest was rejected before loading any module. The fixture only executes its named save dependencies. The extra ModuleScript in v20 and v23 was excluded from execution and has no counterpart in the matched Git sources.

Use v27 as the first **profile-compatible rollback candidate** to evaluate. Its BoostLedger, Commerce and Profiles scripts also match the current game source. The old start place has no route to the new Overworld, so restoring it would require a gameplay and travel plan. The prior Nexus v2 is an empty destination. Before release, identify any still-running older servers or external writers, verify their exclusion, and rehearse the two-place rollback and persistence on isolated storage. These local tests did not access either Roblox store or enumerate live servers.

### First two-place rollout and rollback

For game commit `6636da32dc6d`, an offline rehearsal ran the packaged portal code with simulated transport and checked what each destination revision could do. The portal selects a place ID. Roblox can still have more than one server revision at that ID. The archived start v27 recognizes a same-universe transfer when loading the profile, but has no portal to the Overworld. The archived Overworld v2 has a spawn and no scripts.

| Start serving the player | Overworld serving the player | What the rehearsal established |
| --- | --- | --- |
| v27 | v2 | Neither place provides an in-game route to its peer. |
| v27 | New Overworld | The Overworld requests the start place. A v27 arrival uses normal legacy City spawning and has no in-game return route. |
| New Hall | v2 | The Hall requests the correct child ID, but v2 has no gameplay or return route. Avoid this combination. |
| New Hall | New Overworld | Each place requested its peer and ran the expected landing handler with simulated join data. A simulated failed profile preparation prevented departure. |

The retained pair `private-release-d6ee69384af3` also passed reciprocal travel with either new role substituted, and its tested profile handoffs with v27 passed. It predates the owner Test Tools fix. Treat it as a candidate for a hosted fallback rehearsal if the fault is specific to a newer build.

**Deployment order for a separately approved private test.** First rehearse the change in the isolated QA experience. When deploying to the original experience, record both current published versions and confirm the player-data writer and rollback checks above. With admissions controlled, deploy and verify the playable **Overworld first**. Confirm that an arriving player reaches a gameplay server before enabling travel from the new Hall. Then deploy the **Hall**, verify the serving versions, and test the trip both ways with an admitted player. A successful source-side teleport request alone does not prove arrival.

**If a rollback is necessary**, keep a working Overworld available while any Hall server can still send players there. If returning the start to v27, migrate the affected Hall servers and verify that players already in the Overworld can leave, rejoin the legacy City, and recover their earned progress. Keep the child playable until occupants and in-flight transfers are accounted for. If the child itself is unsafe to serve, contain admissions and use a separately verified playable child or an operator-assisted recovery before reopening. Exclude start v2 from all player-data rollback paths.

Restoring a revision creates a saved version that must be published to take effect. Publishing leaves existing servers running; during a delayed restart, invites and teleports can still reach a retiring server. Recheck actual serving versions and writer eligibility after migration. The local rehearsal did not publish, restart a server, observe a hosted arrival or access live storage. [Roblox version history](https://create.roblox.com/docs/projects/version-history) · [Roblox server updates and restarts](https://create.roblox.com/docs/projects/update-games)

## Earned gear in the rollback probe

The historical record ties City Preview v19 to Git snapshot `1111917ce846a2b77a42d75aae26a0b826ae4c8f` through the contemporaneous Studio source-match audit. The writer from that snapshot failed the existing quest probe. With only its quest catalog replaced by the current one, the previous probe passed in simulated storage. A level-20 profile that had spent 400 coins on the Academy Megaphone and Mosaic Studio Mic lost both upgrades and its equipped selection in that same simulated acquisition. The coin balance and quest claim stayed intact. A quest-catalog-only bridge cannot qualify as the rollback floor.

The preflight now exercises these two earned purchases using the current Gear action. It checks retention at writer acquisition and release and at current reload and release. When the declared writer uses the supported gear catalog binding, the probe runs that commit's exact GearCatalog and reports its hash. Other noncatalog configuration remains mocked with current fixture values. These are finite checks on two gear items and the tested quest states. They leave operational writer exclusion, full profile compatibility, Roblox client access, and a live rollback rehearsal open.
