# Scream Evolution tool registry

## Current checkout and optional kit

The [project index](docs/DEVELOPMENT_SKILLS.md) selects a primary skill from 33 tracked specialists. No separate skill install is needed for those files. Optional host skills, private repositories, vault notes and Windows launchers are separate from Git. Use [workflow QA](docs/WORKFLOW_QA.md) for the portable path. Confirm executable paths, pins and usable connections on each PC. Missing kit files do not authorize downloads or configuration changes.

Pulse can use a reviewed local copy of [sfx-skill 0.5.2](https://github.com/owoevan-dev/sfx-skill/tree/c28bc08c4242a95b73c959f5f8fca47b953f7ab7/skills/sound-effects) with the local offline entry point when available. MIT with bundled notices. Use only inspected synthetic inputs. The offline guard limits accidental integrations and is no security sandbox. Confirm the entry point before use. No sample downloads or external music hosts are required for WAV output.

## Local audio authoring · reviewed December 28, 2026

The Windows kit includes [Pedalboard](https://github.com/spotify/pedalboard) for offline processing and [Surge XT](https://github.com/surge-synthesizer/surge) for synthesis. Both are GPL-3.0 projects. These optional authoring tools run outside the Roblox game. From the checkout use `call "..\Audio Check.cmd" --quiet` in cmd.exe where the kit is present. See the kit’s `Audio-Setup.md` and the vault note “Audio authoring and mix checks” for the local verification record. Do not assume other workstations have this setup.

[DawDreamer](https://github.com/DBraun/DawDreamer) duplicates VST3 hosting for the current workflow. Reassess for a specific Faust or graph-rendering need. Use [Creator Hub](https://create.roblox.com/docs/llms.txt) and the vault note “Roblox Creator Docs on demand” for online documentation.

The optional local equivalent pins Pedalboard 0.9.26 and NumPy 2.4.6 in a separate Python 3.13 environment with [Surge XT 1.4.2](https://github.com/surge-synthesizer/surge/releases/tag/v1.4.2) under `../toolchain/audio-1.4.2-pb0.9.26`. The wheel hashes, portable archive checksum and Windows plugin signatures were checked. Pulse can use the local `studio_audio` helper after checking that environment. The first instrument load took about 71 seconds. Reuse it within a batch. See [local Windows equivalents](docs/GAME_DEVELOPMENT_TOOLS.md#local-windows-equivalents) for Blender and capture workflows. Keep binaries, paths specific to a user profile and credentials out of Git.

## Previous inventory

Reviewed December 1, 2026. GitHub counts are a dated snapshot. Each link identifies the upstream owner. The installation column describes what was found in the inspected development environments. “Future,” “defer,” and “redundant” indicate no verified project installation. A cached package, example or MCP wrapper is separate from an operational upstream tool.

[Maintenance, installation surfaces, rights and public vulnerability evidence](docs/TOOL_UPSTREAM_AUDIT.md) · [Pinned installation and smoke checks](docs/TOOL_INSTALLATION.md). The private host inventory is in the enclosing Codex workspace under `outputs/ToolAudit/TOOL_ENVIRONMENT.md`. Host-specific package inventories stay outside this game repository.


## Roblox development

| Upstream | Stars | License | Installation / decision | Agent | Use and limits |
|---|---:|---|---|---|---|
| [Roblox/roblox-studio-agent-plugin](https://github.com/Roblox/roblox-studio-agent-plugin) | 55 | MIT | Separate plugin unverified; StudioMCP bridge present | Sol | Keep existing bridge; this agent plugin adds skills and tool access. |
| [Roblox/creator-docs](https://github.com/Roblox/creator-docs) | 924 | CC-BY-4.0 | Online reference | Luna | Use official creator documentation for API and policy lookups; skip its website build. |
| [JohnnyMorganz/luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) | 579 | MIT | Future | Sol | Trial editor diagnostics with a Rojo sourcemap before adding a second checker. |
| [lune-org/lune](https://github.com/lune-org/lune) | 1,004 | MPL-2.0 | 0.11.2 · workspace work/toolchain/lune/0.11.2 · tested | Sol | Run trusted CFrame and RBXM fixtures; reviewed dependency notices apply. |
| [Kampfkarren/selene](https://github.com/Kampfkarren/selene) | 851 | MPL-2.0 | Future | Sol | Lint Luau after agreeing a project rule set and measuring existing findings. |
| [UpliftGames/wally](https://github.com/UpliftGames/wally) | 525 | MPL-2.0 | Defer | Sol | No Wally manifest in the game; adopting package resolution adds a supply chain. |
| [Roblox/testez](https://github.com/Roblox/testez) | 210 | Apache-2.0 | Archived; defer | Sol | Existing tests cover the game; avoid introducing an archived test framework. |
| [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | 371 | Apache-2.0 | 1.0.3 · isolated work/toolchain/ProfileStore · compiled and built | Astra | Separate RBXM for evaluation; the existing save path remains active. |
| [1ForeverHD/TopbarPlus](https://github.com/1ForeverHD/TopbarPlus) | 255 | MPL text plus credit terms | Redundant | Terra | Existing grouped HUD and console navigation already have controllers. |
| [MaximumADHD/Roblox-Client-Tracker](https://github.com/MaximumADHD/Roblox-Client-Tracker) | 580 | No repo-wide license found | Reference only | Luna | Investigate API drift; no repository-wide redistribution license established. |

## Blender and assets

| Upstream | Stars | License | Installation / decision | Agent | Use and limits |
|---|---:|---|---|---|---|
| [microsoft/TRELLIS](https://github.com/microsoft/TRELLIS) | 14,438 | MIT | Unsupported on native Windows for upstream recipe | Terra | Pinokio references only; Linux/CUDA setup and model terms require a separate asset trial. |
| [Stability-AI/stable-fast-3d](https://github.com/Stability-AI/stable-fast-3d) | 1,968 | Stability AI Community License | Isolated sf3d-runtime · Windows CUDA inference tested | Terra | Reconstruct a textured GLB from a transparent prop image. Inspect silhouette and triangle budget before Studio import. |
| [Comfy-Org/ComfyUI](https://github.com/Comfy-Org/ComfyUI) | 149,472 | GPL-3.0 | Desktop 0.8.24.0 / backend 0.18.0 · desktop app | Terra | Installed; GPU generation and custom nodes unverified. Review node code and each weight license. |
| [zeux/meshoptimizer](https://github.com/zeux/meshoptimizer) | 9,007 | MIT | Future | Terra | Try mesh simplification on copies with collision and silhouette comparisons. |
| [donmccurdy/glTF-Transform](https://github.com/donmccurdy/glTF-Transform) | 2,113 | MIT | Future | Terra | Inspect and reduce glTF asset sizes before Studio import; test materials and rigs. |
| [BlenderKit/Blendkit](https://github.com/BlenderKit/Blendkit) | 298 | GPL-2.0 | Future; below threshold | Terra | Addon and asset licenses differ; check individual asset provenance. |
| [JacquesLucke/animation_nodes](https://github.com/JacquesLucke/animation_nodes) | 2,399 | GPL-3.0-or-later | Compatibility unverified | Terra | Blender 5.2 compatibility unestablished; keep out of the active Blender profile. |
| [Auburn/FastNoiseLite](https://github.com/Auburn/FastNoiseLite) | 3,574 | MIT | Defer | Sol | Only evaluate when procedural terrain needs runtime noise beyond current methods. |
| [FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) | 68,620 | LGPL/GPL by build | 9.0.2 · Codex tools/ffmpeg/bin · tested; imageio bundle 7.1 also found | Terra | Compare local captures and audio. Restrict older 7.1 to trusted inputs. |
| [git-lfs/git-lfs](https://github.com/git-lfs/git-lfs) | 14,635 | MIT | 3.8.1 · Git for Windows/PATH · tested | Sol | Inspect pointers for large assets; changing tracking and remote storage needs review. |

## Testing and automation

| Upstream | Stars | License | Installation / decision | Agent | Use and limits |
|---|---:|---|---|---|---|
| [opencv/opencv](https://github.com/opencv/opencv) | 91,794 | Apache-2.0 | OpenCV headless 4.13.0.92 · Python 3.13; 4.14.0.94 and 5.0.0 in video environments | Terra | Tested PNG round-trip with 4.13 and grayscale with 4.14. Keep environments separate. |
| [BoboTiG/python-mss](https://github.com/BoboTiG/python-mss) | 1,294 | MIT | Redundant | Terra | Desktop capture already available; revisit for a measured frame capture need. |
| [pywinauto/pywinauto](https://github.com/pywinauto/pywinauto) | 6,480 | BSD-3-Clause | Defer | Terra | Use existing Studio integration first. Desktop automation can act on other windows. |
| [pytest-dev/pytest](https://github.com/pytest-dev/pytest) | 14,818 | MIT | 9.1.1 · Python 3.13/PATH · tested | Sol | Run authored offline fixture tests with plugin autoload disabled. |
| [microsoft/playwright](https://github.com/microsoft/playwright) | 101,494 | Apache-2.0 | 1.62.1 · Codex primary runtime/node_modules/playwright · API tested | Terra | Local API context checked; scope is browser interfaces. Browser launch unverified. |

## Agent efficiency

| Upstream | Stars | License | Installation / decision | Agent | Use and limits |
|---|---:|---|---|---|---|
| [BurntSushi/ripgrep](https://github.com/BurntSushi/ripgrep) | 70,606 | MIT / Unlicense | 15.2.0 · PATH · tested | Luna | Locate exact source, notes and call sites before reading whole files. |
| [ast-grep/ast-grep](https://github.com/ast-grep/ast-grep) | 16,801 | MIT | Defer | Sol | Verify Luau grammar coverage before any structural rewrite. |
| [astral-sh/uv](https://github.com/astral-sh/uv) | 92,813 | MIT / Apache-2.0 | 0.13.7 · Codex tools/.venvs/uv · tested | Sol | Use isolated pinned environments; avoid syncing into game or other working environments. |
| [astral-sh/ruff](https://github.com/astral-sh/ruff) | 51,637 | MIT | 0.15.22 cache only; no approved CLI | Sol | Consider for Python fixture maintenance after reviewing a compatible pin. |
| [simonw/llm](https://github.com/simonw/llm) | 12,877 | Apache-2.0 | Redundant | Astra | Existing model routing covers this workflow. Adding providers changes credential exposure. |

## Security and releases

| Upstream | Stars | License | Installation / decision | Agent | Use and limits |
|---|---:|---|---|---|---|
| [gitleaks/gitleaks](https://github.com/gitleaks/gitleaks) | 31,469 | MIT | 8.30.1 rejected for untrusted archive scanning | Astra | Manifest contains affected archive readers. Default Git-scan reachability undetermined. |
| [pre-commit/pre-commit](https://github.com/pre-commit/pre-commit) | 15,724 | MIT | 4.7.0 · work/toolchain/pre-commit/v4.7.0/venv · tested | Astra | Local staged-patch hook scoped to this worktree. Clean commit passed; trailing whitespace blocked. |
| [getsops/sops](https://github.com/getsops/sops) | 23,939 | MPL-2.0 | 3.13.3 · work/toolchain/sops/v3.13.3 · tested | Astra | Disposable age-key JSON round-trip passed and a wrong key failed. Team recipients and recovery remain unconfigured. |

## Exceptions and verification limits

Lune met the 1,000-star preference. Nine Roblox repositories and BlenderKit fell below it. Their inclusion records the owner's comparison request. No below-threshold tool was newly installed. The official Creator Docs remain useful for direct reference. See the upstream audit for repository-specific caveats and licensing conditions.

Sol owns deterministic implementation checks, Terra checks visuals and presentation, Luna retrieves targeted evidence, and Astra leads and reviews. Keep test fixtures outside the Rojo deployment tree. Use a disposable Studio session for replication, streaming, collisions, gamepad navigation and rendering. A desktop, CLI or simulation check cannot establish phone performance, real microphone behavior, live save integrity or actual purchases.

## Local review utilities

[Workflow QA](docs/WORKFLOW_QA.md) uses Python 3.13 with existing OpenCV, NumPy and Pillow for comparison, timing, HUD bounds and local ZIP inspection. Forge and Guardian use Lune 0.11.2 for offline script detection. Fixture checks passed on December 11. Terra’s Studio review probe compiled and awaits a disposable client run. Keep local catalogs and captures under ignored build/workflow.
