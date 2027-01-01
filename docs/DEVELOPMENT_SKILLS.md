# Roblox development skill library

Project-scoped specialist instructions, staged by task rather than all loaded together. The existing AGENTS.md, ROADMAP.md, SWARM.md and TOOL_REGISTRY.md remain authoritative. This kit does not authorize work, live publishing, pricing changes, schedules, or spending. Setup alone leaves development idle.

Match the outcome to one primary row. Open the linked `SKILL.md` directly if discovery is unavailable. A skill name is optional. Use its workflow, acceptance checks and evidence requirements. Respect explicit-only settings, including optional tools and older adaptations. Do not bulk-load skills or notes.

| Skill | Use for |
|---|---|
| [rbx-ui-ux](../.agents/skills/rbx-ui-ux/SKILL.md) | Design and implement Roblox UI, HUDs, menus, responsive layouts and accessibility. |
| [rbx-blender-modeling](../.agents/skills/rbx-blender-modeling/SKILL.md) | Create and optimize original Blender game meshes, geometry, materials and exports. |
| [rbx-visual-effects](../.agents/skills/rbx-visual-effects/SKILL.md) | Build original Roblox combat VFX, beams, particles, trails, shaders and reactive effects. |
| [rbx-sound-design](../.agents/skills/rbx-sound-design/SKILL.md) | Create or edit original and authorized game SFX, Foley, ambience and ability audio. |
| [rbx-audio-mixing](../.agents/skills/rbx-audio-mixing/SKILL.md) | Mix, route, master and validate Roblox game audio and accessibility controls. |
| [rbx-lighting-art](../.agents/skills/rbx-lighting-art/SKILL.md) | Establish original art direction, lighting, atmosphere and visual consistency across game worlds. |
| [rbx-animation-rigging](../.agents/skills/rbx-animation-rigging/SKILL.md) | Rig and animate Roblox characters, enemies, bosses and combat actions with Blender/Studio. |
| [rbx-world-design](../.agents/skills/rbx-world-design/SKILL.md) | Design Roblox maps, biomes, modular architecture, landmarks and traversal. |
| [rbx-character-boss-art](../.agents/skills/rbx-character-boss-art/SKILL.md) | Develop original character and boss silhouettes, themed models, rigs and encounter presentation. |
| [rbx-brand-marketing](../.agents/skills/rbx-brand-marketing/SKILL.md) | Create original Roblox branding, game icons, thumbnails, trailers and store art. |
| [rbx-gameplay-design](../.agents/skills/rbx-gameplay-design/SKILL.md) | Design core Roblox gameplay loops, mechanics, objectives and game feel. |
| [rbx-combat](../.agents/skills/rbx-combat/SKILL.md) | Implement server-authoritative Roblox beams, damage, hitboxes, cooldowns and combat feedback. |
| [rbx-boss-ai](../.agents/skills/rbx-boss-ai/SKILL.md) | Build and balance enemy AI, boss attacks, telegraphs, pathfinding and counterplay. |
| [rbx-progression-balance](../.agents/skills/rbx-progression-balance/SKILL.md) | Design XP, levels, scaling, upgrades, ability tiers, rewards and difficulty. |
| [rbx-pvp-multiplayer](../.agents/skills/rbx-pvp-multiplayer/SKILL.md) | Design fair competitive PvP, arena boundaries, matchmaking and multiplayer interactions. |
| [rbx-quests-missions](../.agents/skills/rbx-quests-missions/SKILL.md) | Design and implement distinct quests, NPC interactions, objectives and rewards. |
| [rbx-movement-camera](../.agents/skills/rbx-movement-camera/SKILL.md) | Implement responsive movement, sprint, dodge, camera and cross-input aim. |
| [rbx-social-systems](../.agents/skills/rbx-social-systems/SKILL.md) | Design social interaction, parties, groups, communication, trading and leaderboards. |
| [rbx-onboarding-retention](../.agents/skills/rbx-onboarding-retention/SKILL.md) | Improve first-session learning, tutorials, daily rewards, retention and goals. |
| [rbx-luau-architecture](../.agents/skills/rbx-luau-architecture/SKILL.md) | Implement maintainable Roblox Luau modules, services, state and lifecycle management. |
| [rbx-networking](../.agents/skills/rbx-networking/SKILL.md) | Implement Roblox multiplayer networking, remote validation, replication and latency resilience. |
| [rbx-data-management](../.agents/skills/rbx-data-management/SKILL.md) | Implement Roblox profiles, DataStores, migrations, session leases and save recovery. |
| [rbx-security](../.agents/skills/rbx-security/SKILL.md) | Review and harden Roblox remotes, exploit surfaces, purchase and tester permissions. |
| [rbx-performance](../.agents/skills/rbx-performance/SKILL.md) | Profile and optimize Roblox rendering, scripts, memory, network and asset performance. |
| [rbx-cross-platform](../.agents/skills/rbx-cross-platform/SKILL.md) | Adapt Roblox gameplay and UI for desktop, mobile, tablet and console. |
| [rbx-monetization-economy](../.agents/skills/rbx-monetization-economy/SKILL.md) | Design Roblox passes, developer products, cosmetics, store, entitlements and balanced economy. |
| [rbx-analytics](../.agents/skills/rbx-analytics/SKILL.md) | Design privacy-conscious Roblox event analytics, funnels, metrics and experiments. |
| [rbx-live-operations](../.agents/skills/rbx-live-operations/SKILL.md) | Plan Roblox seasonal events, content cadence, operations and safe releases. |
| [rbx-qa-testing](../.agents/skills/rbx-qa-testing/SKILL.md) | Plan and execute Roblox automated and native playtests, regressions and independent review. |
| [rbx-automation-tools](../.agents/skills/rbx-automation-tools/SKILL.md) | Integrate and automate Roblox Studio, Blender, Rojo, GitHub and approved MCP tools. |
| [rbx-version-release](../.agents/skills/rbx-version-release/SKILL.md) | Manage safe Roblox repository integration, builds, release handoffs, and rollback. |
| [rbx-swarm-management](../.agents/skills/rbx-swarm-management/SKILL.md) | Coordinate authorized Roblox development workers and independent specialist reviews. |
| [rbx-trust-safety](../.agents/skills/rbx-trust-safety/SKILL.md) | Review Roblox age-appropriate experiences, moderation, accessibility and privacy. |

## Vault retrieval

1. After the primary skill, locate the registered project vault. Sameer-PC uses `%USERPROFILE%/Downloads/Roblox`. The optional kit may include `../Reference/Handoff/Vault`. Use current verified sources by topic. Never auto-sync copies or assume a path from another PC exists.
2. Use `Scream Simulator Home.md` for orientation when needed. Find the selected row in the kit’s verified `Roblox Specialist Routes.md` or, if missing or stale, the other verified route map. Read the closest source section from either verified vault first. Follow links or backlinks only to fill a gap. Resolve skill paths against this checkout even if vault links point elsewhere.
3. From a verified vault root, a reviewed, current index supports `python .vault-ai/vault_index.py query "topic" --limit 5`. Check hits against the actual notes. If entries, routes or the index are missing, unsafe or stale, search the relevant folder with `rg -n -i -g "*.md" "topic"` or Obsidian search. Without a usable vault, continue with repository skills, docs and source. Report material gaps.
4. Save authorized project research in the confirmed project vault. Only after authorized note edits and script review, refresh its index with `python .vault-ai/vault_index.py update` when available. Never run updates for lookup alone.

## Optional local helpers

Use a project skill first. Add a locally verified helper only for a capability the task needs. Check its invocation policy, version and access before use. Avoid loading both copies of overlapping guidance. The 33 project specialists are tracked here. The local helpers below are optional and may be absent on another machine.

| Primary task | Additional capability when available |
|---|---|
| Combat, bosses, network | `roblox-debugging-bugfix` for reproduction, `roblox-combat-systems` or `roblox-networking` for server decisions. |
| Gameplay QA, performance | `roblox-playtest-qa` and `roblox-performance` for matched evidence and [offline checks](WORKFLOW_QA.md). |
| Visual effects, UI | `roblox-vfx` for moving layers and cleanup, `roblox-ui` for viewport bounds and focus. |
| Modeling, animation | `roblox-blender-assets` for mesh round trips, `roblox-animation` for contact measurement, `roblox-cutscenes` for interruption and camera restoration. |
| Sound design, mixing | `sound-effects` for offline original WAVs, `roblox-audio` for playback and routing, `roblox-animation-audio-feedback` for timing. |

## Example dispatch

The first entry is primary. Other entries indicate possible dependencies or reviews, not automatic bundles. Each short name below has the `rbx-` prefix in the table.

- HUD or a clipped shop panel → `ui-ux`, then `cross-platform` for insets and `qa-testing` for input. Sol implements, Terra checks readability and Sentinel tests navigation.
- Bosses take no damage → `combat`. Reproduce and trace hits before changing code. Check `boss-ai`, `security` and `qa-testing` for independent validation.
- Distinct beam tiers → `visual-effects`. Preserve yellow and milestone progression. Check `combat`, `sound-design`, `animation-rigging` and `performance` as affected.
- Map quality and cost → `world-design`, then `blender-modeling`, `performance` and `qa-testing`. Check both worlds, traversal, quest, portal and minimap coordinates. For FPS diagnosis start with `performance` and profile before narrowing.
- Blender models → `blender-modeling`. Add `character-boss-art` for silhouettes, `animation-rigging` for deformation or `performance` for budgets.
- Gamepasses → `monetization-economy`. Check server-side ownership with `security`, persistence with `data-management` and presentation with `ui-ux`. For duplicate developer-product grants start with `security` and check receipt persistence.
- Mobile controls → `cross-platform` for touch handling, `ui-ux` for layout, `movement-camera` for control behavior and `qa-testing` for device checks.
- Combat sounds → `sound-design` for cue identity, `audio-mixing` first for masking or levels. Check `combat` for trigger timing.
- Release validation → `qa-testing`, `version-release` and `security`. Apply the current owner approval gates.

## Handoff

Follow [swarm dispatch](SWARM.md) and [workflow QA](WORKFLOW_QA.md). Give each worker only its scope, relevant skill and note headings, checks and expected evidence. Use verified roles and tools, disjoint assignments, one writer per file and independent review. Reuse guidance while inputs and scope match. Never load the whole library or vault. Reuse test evidence only for identical inputs, tools and scope. After an authorized sync, recheck changed instructions and [handoff](../AGENTS.md#project-handoff). Never reset work to load skills.
