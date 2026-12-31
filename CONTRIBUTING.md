# Contributing to Scream Evolution

## Start here

1. Read [project guidance](AGENTS.md) and [the active objective](docs/ROADMAP.md#active-development-goal). Confirm the Git root and inspect pending work with `git status -sb`. Check the upstream with `git fetch --no-tags origin feature/standout-vertical-slice` and `git rev-list --left-right --count HEAD...FETCH_HEAD`. First count is local-only, second is remote-only. Record the exact base SHA.
2. Use the reviewed current branch or an isolated branch based on the verified tip. If work overlaps, keep the old tree intact. Never force-sync pending work. Follow [Swarm V4](docs/SWARM.md) and choose one [project specialist](docs/DEVELOPMENT_SKILLS.md).
3. For authorized gameplay work edit the owning source or generator. The paired builder combines `src/`, `staging/master-overworld/` and `prototypes/resonance-arena/`. Keep the original archive intact. Follow [workflow QA](docs/WORKFLOW_QA.md) for rebuilding both worlds and [the rehearsal guide](rehearsal/README.md) for local Play.

## Main files

- `tools/build_world_pair.py` prepares separate worlds. Check staging overrides before changing a base layout.
- `src/ServerScriptService/World.luau`: residents, movement, traffic, lighting.
- `src/ServerScriptService/Bootstrap.server.luau`: server combat, progression, quests, sprint and dodge.
- `src/ServerScriptService/CombatRules.luau`: targeting and collision calculations.
- `src/ReplicatedStorage/Shared/Config.luau`: balance, scream tiers, health, arena bounds.
- `src/StarterPlayer/StarterPlayerScripts/Client.client.luau`: menus, HUD and effects.
- `src/StarterPlayer/StarterPlayerScripts/RunAnimation.client.luau`: running and rolling animations.
- `src/ServerScriptService/Profiles.luau`: sanitized player persistence.

## Test your change

Use copies of the local zero-ID rehearsal only. Preserve existing Studio sessions. Keep temporary fixtures out of production scripts. Mark synthetic, native, hardware and hosted results separately.

Use the explicitly guarded disposable local fixtures for temporary profiles. Normal candidate builds retain normal profile handling; do not assume every Studio build is a save sandbox. Never publish disposable fixtures or connect experiments to production player data.

Check Test Tools and profile isolation against the exact build mode in [Public launch](docs/PUBLIC_LAUNCH.md#which-build-to-use). Never infer permissions from the presence of a menu.

For relevant gameplay changes check:

- Test both Hold and Mic. Confirm quiet or interruption stops a Mic cast, cooldown is enforced, and turning Beams off preserves ordinary voice. Check aim, cover, encounter ownership and protection.
- Rolling preserves cooldown and collision behavior against current static cover.
- Traffic and destruction/repair belong to historical layouts, not the pedestrian compact candidate; do not reintroduce them.
- Residents remain grounded and walk through usable routes.
- Menus remain readable on desktop and phone; quests can still be completed.

Run the checks appropriate to the diff. For gameplay changes, rebuild and test the affected worlds before submission.

## Submit work

Review the exact patch, untracked files and `git diff --cached --check`. Verify upstream again. Obtain separate approval for each push, PR or merge. Use the current development branch as the review base. Include the tests run, unresolved checks and relevant evidence without private captures, recordings or credentials.

Publishing the live experience remains the owner's responsibility. GitHub access does not grant Roblox Studio collaboration permissions. Never commit account cookies, API keys, credentials, or player saves.
