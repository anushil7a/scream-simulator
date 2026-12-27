# Roblox development skill library

Project-scoped specialist instructions, staged by task rather than all loaded together. The existing AGENTS.md, ROADMAP.md, SWARM.md and TOOL_REGISTRY.md remain authoritative. This kit does not authorize work, live publishing, pricing changes, schedules, or spending. Setup alone leaves development idle.

Use the table to load only the relevant skill files from the repository root. Skill names are also suitable for explicit invocation where supported. Each skill specifies acceptance checks and evidence to collect; existing game directives take precedence. Use the existing swarm dispatch and independent review workflow; do not invent unavailable models or assign overlapping writers.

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

## Example dispatch

Start from the change the owner wants, even when the request contains no skill names. Open the linked SKILL.md before looking up the matching topic in the development kit’s `../Reference/Handoff/Vault/Roblox Specialist Routes.md`. Read the most relevant note and use its references as needed. Follow [swarm dispatch](SWARM.md#match-skills-to-the-task) for ownership and review. The 33 baseline skills stay in the checkout, so an unavailable vault or an incomplete host skill list does not block direct access.

For “the shop clips on my phone,” use `rbx-ui-ux` first, then the vault’s responsive UI and short-screen notes. Use `rbx-cross-platform` to check touch and insets. For “the shop granted the same purchase twice,” start with `rbx-security` and the purchase receipt note, then check persistence. A shared screen name does not imply a shared implementation task.

- UI overhaul: UI/UX + cross-platform + QA. Sol implements, Terra reviews visuals, Sentinel checks actual inputs.
- Map reduction: world design + Blender modeling + performance + QA; audit both worlds and quest/portal/minimap coordinates.
- Boss damage bug: combat + boss AI + security + QA; first reproduce and prove hit resolution, then correct and independently test.
- Beam tiers: VFX + audio + animation + combat + performance; preserve yellow base and milestone behavior.
- Shop: monetization/economy + UI/UX + data + security; no live product changes without approval.
- Release: QA + version/release + security; no live upload without explicit approval.

## Handoff
After syncing the authorized branch, read AGENTS.md and this index in the active Codex chat; explicitly load the selected SKILL.md when automatic discovery is not available. Existing active work or unsaved changes must be preserved; never reset a checkout just to load skills.
