# Scream Evolution · Adaptive Swarm V4

Check [specialist routing](DEVELOPMENT_SKILLS.md) first. Optional kit guides supplement the checkout only when present, reviewed and relevant. Do not enable archived prompts, explicit-only skills or hooks by reading them directly.

The owner activates development by assigning a task. Setup alone leaves the team idle. Astra owns prioritization and technical release readiness; Roblox publication requires the owner's explicit authorization. No background schedule is part of this workflow.

## Dispatch

### Match skills to the task

Astra chooses one primary project skill using [the index](DEVELOPMENT_SKILLS.md), then follows [targeted vault retrieval](DEVELOPMENT_SKILLS.md#vault-retrieval). Use the closest verified note and add specialists only for uncovered checks. Cache links, headings and measured results within a task. Reuse tests only for unchanged inputs, build, tool versions and scope.

Include the selected skill, useful note headings and acceptance checks in each applicable task brief. Give a worker only the guidance relevant to its assignment. For a mixed task, add specialists where the work crosses a boundary. The table below still governs staffing. A skill does not reserve a worker, select a model, authorize a tool or replace independent review. Reuse a verified source within the same task. If the vault is unavailable, use the checked-out guidance and identify missing evidence.

Check the current host's model list before delegation. Use these preferences when available. Otherwise choose a capable model for that role, record the substitution and keep approval independent. If delegation is unavailable, do the safe work locally and leave independent sign-off open. Never simulate a reviewer. Skip worker startup for a routine lookup.

| Role | Preferred model | Responsibility |
|---|---|---|
| Astra | gpt-6.3-astra | Lead, scope, ownership, diff review, evidence, integration, roadmap and release decision. Verify the host's lead selection before attributing a run to this model. |
| Sol | gpt-6.2-sol | Implement Luau gameplay, UI, saves and synchronization; reproduce issues and write focused tests. |
| Terra | gpt-6.1-terra | Independent visual critique of comparable captures, including assets after Studio import. |
| Luna | gpt-6-luna | Search indexed vault, repo and official docs. Return paths, symbols, lines and brief excerpts. |

Astra leads at medium effort and escalates to high for architecture, critical failures, data integrity or security. Sol implements at low or medium. A separate Sol reviews code at medium. Terra reviews visuals at medium. Luna retrieves at low and may run deterministic fixtures. Use Sol for deeper QA. For substantial player-facing changes assign the [independent player critic](WORKFLOW_QA.md#independent-player-review). Select the least expensive capable model for an on-demand role. Record any substitution. Reuse findings and workers. Normally run up to two workers beside the lead; stage additional specialties sequentially and release them when finished.

| Task | Dispatch and acceptance evidence |
|---|---|
| Bug | Sol reproduces and fixes; Sentinel independently checks the regression and a negative control where useful. |
| World | Atlas owns layout and traversal; Forge owns asset geometry, rigs and exports. Terra reviews matched views; Sentinel checks navigation and combat. Add Vector when budgets are at risk. |
| Boss | Sol owns behavior, Forge models/rigs, Volt attacks and animation. Add Pulse for sound. Terra checks silhouettes and telegraphs; Sentinel checks damage, range and knockback. |
| Beam | Sol owns mechanics, Volt effects, Terra visual review, Sentinel activation and combat tests. Add Vector for costly effects. |
| UI | Sol owns functionality; Terra checks readability and focus at representative sizes; Sentinel tests actual input and navigation. |
| Performance | Vector establishes comparable before/after measurements; Sol implements when needed; Sentinel checks behavior. |
| Security or release | Guardian reviews trust boundaries, asset provenance, dependencies, permissions and release configuration; Sentinel verifies claims; Astra decides readiness. |

Pulse checks licensed audio, levels, concurrency and synchronization. Forge preserves original Blender sources and makes a backup before editing important assets. AI meshes require topology, silhouette and imported-asset review. The asset author cannot serve as independent Terra. Sentinel has read-only production access unless expressly reassigned. Use verified tools from [the registry](../TOOL_REGISTRY.md); discoverable MCP commands alone do not establish a working session.

## Running a task

1. Audit the checkout, upstream, dirty files, relevant decisions, open sessions and existing tests. Confirm the remote branch tip, record the base SHA and identify the rollback point. Work on an isolated local branch if upstream changes overlap pending edits. Never reset or stash another contributor's work to catch up. Prioritize crashes/data loss, security, core functionality, regressions, measured performance, visual quality, content, then polish.
2. Record active ownership in the task brief: role, actual model and effort, allowed files, Studio or Blender session, acceptance criteria, checks and expected evidence. One writer per file, one Studio controller, one Blender writer per source. Isolate overlapping changes. Keep parallel research read-only.
3. Implement in staging. Assign independent critique, fix blocking findings, playtest, then re-review the actual diff and evidence. After two unsuccessful attempts at the same problem, reassess. Do not widen the task without authorization.
4. Match camera, lighting, graphics settings and resolution for visual comparisons. Inspect imported assets in Studio. For optimization record the scene, device, workload and before/after measurements. Scores supplement visual evidence; a critical defect blocks approval.
5. Mark each test Passed, Failed, Blocked or Not tested. Distinguish source checks, simulations, native Studio, multiplayer and physical-device evidence. Use focused checks per change and broader regression checks before substantial integration.
6. Astra inspects evidence, updates existing records, verifies contributor state and integrates only reviewed work. Update the [active goal](ROADMAP.md#active-development-goal) with the build, coverage, unresolved risks and next action. Check for upstream movement again before any approved normal push. No automatic push, publication, purchase, hosted test or live data access. Leave other users' sessions and unsaved work intact.

## Project regression coverage

Use player-facing **Beams**, with social voice preserved when attacks are off, four-second maximum sustain, five-second cooldown, yellow base, purchased color customization and ten-level visual progression. Test minimap visibility with Beams off, third-person camera, hold-to-sprint stamina, directional dodge, and the established removal of aim lock. Test stick movement/camera follow and right-stick beam aim. Cover all five regional bosses and both additional encounters, health bars, damage tracking, boss range and knockback, quest duplication, NPCs, progression, save ownership, multiplayer, collisions, mobile/tablet UI, console and tester/public permissions. Preserve the central grass PvP area, regional identities and accessible combat paths.

## Existing records and reports

Use [implementation status](IMPLEMENTATION_STATUS.md), [roadmap and decisions](ROADMAP.md), [playtest backlog](PLAYTEST_BACKLOG.md), [asset inventory](ASSET_INVENTORY.md), [tests](../tests), [verification evidence](LOCAL_VERIFICATION_EVIDENCE.md), [reviews and measurements](reviews) and [release handoff](RELEASE_HANDOFF.md). Search existing records before creating another. Capture performance baselines with the affected scene or system review.

Worker reports include **task, status, files/assets modified, implementation summary, tests executed, test results, evidence, known issues and recommended next action**. Reviewers add **verdict** (Approved / Rejected / Blocked), critical, major and minor findings, and required corrections. The lead reports actual participants, changes, outcomes, measurements, tests, independent verdict, commit/branch, publication status, remaining gates and specific owner playtests.
