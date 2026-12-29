# Scream Simulator development management

Read `docs/ROADMAP.md` at the start of work; update its status, evidence and next action before finishing.

Use the [Adaptive Swarm V3](docs/SWARM.md) workflow for authorized tasks. The current shared development checkout tracks `feature/standout-vertical-slice`. Verify the branch, upstream and intended PR before integration. Preserve contributor updates and use a normal push. Older prototype and PR references are historical.

- Core concept: microphone-powered PvP with level-based progression. Latest owner direction excludes object destruction from the compact replacement; do not reintroduce destruction or repair objectives/systems. Preserve the archived original exactly.
- Prioritize combat feel, correctness/security, progression balance, player readability and measured performance. Cosmetics, Robux products and badge configuration come later.
- Current direction: voice-triggered sustained attacks, target a maximum four-second attack and five-second cooldown per the latest November 11 playtest direction; level cap 100; one new scream style every ten levels. These timings require playtesting, not a claim of final balance.
- Do not publish/upload to Roblox, change live access/settings, merge a release, or push externally without explicit current approval for that action. Earlier blanket publishing authorization is revoked. Build/test in disposable local places; preserve collaborator changes and player progress.
- At 15% or less remaining in a reported Codex usage window, finish verifying the current change and switch to release preparation. Check remaining allowance at work checkpoints. Prepare the exact world files, test evidence and outstanding gates for owner review. Publishing requires separate owner approval.
- Current owner approval: push completed tested changes to the existing GitHub development branch (no force push or release merge). The current private PvP/Overworld candidates target universe 10776634121, root 129633453937072 and child 115277690549844. Creating the empty child and game pass assets was authorized. Uploading gameplay builds requires separate approval. City Preview 90337242377543 is an older, distinct destination.
- Work in small reviewable tasks. Prefer fixing reproduced failures over adding unrelated content. Protect navigation and quest dependencies during map changes; keep real voice transport and client-reported power limitations explicit.
- Do not discard old level/XP/style data when lowering the cap. Preserve a validated legacy snapshot and test migration/reload behavior before release.
- Tests must match their claims. Synthetic microphone/Studio tests do not establish human voice, actual phone behavior, real saves or multiplayer performance. Never store recordings or credentials.
- The owner removed the current chat's scheduled development follow-up on November 9. Work on request; do not recreate a schedule without a new request or claim background work continues. Notify the owner for a completed meaningful change, blocker or approval-ready build; stay quiet on unchanged checks.

# Development tool routing

On Sameer-PC, the primary project knowledge base is the registered Obsidian vault at `%USERPROFILE%\Downloads\Roblox`. Open `Scream Simulator Home.md` or run `python .vault-ai/vault_index.py query "your topic" --limit 5` from that folder. Refresh with `python .vault-ai/vault_index.py update` after changes. Follow relevant links and backlinks, then verify the source notes and current game behavior. Save new project research in this vault. The older checkout contains the original import.

Check `TOOL_REGISTRY.md` before adding a dependency. Astra leads and reviews changes to tools or permissions. Sol uses Rojo, the existing Luau checks and trusted offline Lune fixtures. Terra uses Studio, Blender, FFmpeg and OpenCV for visual and audio evidence. Luna uses the vault index and ripgrep for targeted retrieval. Use the Astra 6.3 dispatch table in docs/SWARM.md. Follow [workflow QA](docs/WORKFLOW_QA.md) for import checks, screenshot comparisons, timing and independent player reviews. Reuse test evidence only for identical inputs, tools and scope. Recheck the final build before integration. See `docs/TOOL_INSTALLATION.md` for the pinned Windows installation and negative control. Keep experimental binaries outside the game tree. Review downloaded scripts, models, licenses and dependency pins before executing or importing them. Keep private host inventories, keys, captures and player data out of Git.


# Specialist development skills

For each owner-authorized task, read [the Roblox development skill index](docs/DEVELOPMENT_SKILLS.md) and load only the relevant project skills from `.agents/skills/`. Use existing swarm roles, tools, scope and release gates. The skill library never overrides the roadmap, current owner directions or existing authorization limits.

## Project handoff

Read [the status instructions](.agents/skills/project-status/SKILL.md) and [STATUS.md](STATUS.md) before starting. When work changes the focus, a milestone or a blocker, update the high-level summary and checklist in the same change. Keep the generated Recent commits markers intact. Put implementation details in the existing project docs or change log. Keep private information out of summaries and commit titles.
