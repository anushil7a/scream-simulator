# Game development tool workflows

Portable edition · December 29, 2026. Start with the player report below. The [specialist index](DEVELOPMENT_SKILLS.md) and [tool registry](../TOOL_REGISTRY.md) are available in the repository.

**On another PC**, follow [Restore the game](../rehearsal/README.md) to try the included copies in Roblox Studio. For a source check with Python, Luau, luau-compile and Rojo on PATH, run `python tests/verify_local.py --build` from the checkout per the [project README](../README.md). To produce the isolated pair, run `python tools/build_world_pair.py` with no release flags. Use the exact directory it reports. Platform and line-ending differences can change a rebuild’s fingerprint.

Commands referring to a parent directory, Windows kit launchers, dedicated bridges and Obsidian notes require the separate development kit. They are optional for opening the local rehearsal. Check actual versions and connections before relying on earlier results.

## Local Windows equivalents

On a workstation with the reviewed replacement kit, read `..\Tools-Status.md` and `..\Repository-Routing.md` first. Launch from the confirmed Git root. Use `..\Build.cmd --check` or `..\Verify.cmd --check` for a command preview. During authorized development choose Build for a local pair or Verify for the full local sequence. Verify includes its own pair build. Use the exact output path printed by the builder. The replacement does not create a Current.txt pointer.

Pulse uses `..\Audio-Setup.md` for the isolated audio interpreter. Forge can run `"..\Blender Studio.cmd" JOB.json NEW_FOLDER` for offline BLEND and GLB export or `..\NewScene.cmd NEW_FOLDER` for a blank file. Check `..\Blender-Setup.md` for the accepted fields. Sentinel can add `--crop X Y WIDTH HEIGHT` to the local OpenCV CaptureQA command. These variants do not require the other kit’s MCP bridge or rea-video modules. Check capabilities again on a new machine.

## Without the optional Windows kit

Use the [workflow checks](WORKFLOW_QA.md) and [specialist routing](DEVELOPMENT_SKILLS.md) from this checkout. Resolve tools on the active PC. Paths to parent folders, launcher commands and old example digests below describe a separate kit. Use the actual generated path for each run. Consult [Public launch](PUBLIC_LAUNCH.md) for release status.

## Choose the first test

| Player report | Start here | What would distinguish causes? |
|---|---|---|
| “I can see the beam hit a hand but the boss takes no damage.” | [Combat](#combat-and-playtesting) | Compare the animated hand, authoritative target, server health and HUD on the same cast. |
| “The high-tier beam tanks FPS.” | [Profiling](#profiling-and-captures) | Compare identical shots with one cosmetic layer disabled in a test copy. Measure frame time. |
| “A button disappears on the phone.” | [UI](#ui-and-design) | Record layout bounds, visible area, safe insets and the result of activating it. |
| “The sword bends when the captain turns.” | [Blender](#blender-and-animation) | Compare rest and attack frames. Check grip, transform and parent before remeshing. |
| “Water is louder than the boss.” | [Audio](#sound-and-music) | Check duplicate emitters and attenuation inland before editing the sample. |
| “It worked in Studio but disappeared after a rebuild.” | [Builds](#source-and-builds) | Trace the edited instance to its Rojo source or generator and inspect the fresh pair. |

The useful AI task is a testable question. Give the agent a target, a boundary and an observable result. A screenshot can show a clipped button. It cannot tell whether the server credited a kill. Use one operator for Studio and one writer per file. Keep the scope local unless the owner approves a specific external action.

## Source and builds

**On Windows with the optional kit**, open Command Prompt at the current project’s Git root. Run the environment setup in that same window. It sets paths for this shell. The kit is one directory above the checkout. A bare Git clone may lack these launchers.

~~~bat
call "..\Tools\Environment.cmd"
git --no-optional-locks status -sb
git worktree list
git rev-parse HEAD "@{upstream}"
git diff --stat
git grep -n -E "CanHit|BossPose|BossVisualData" -- src
~~~

**Human workflow.** Use [Git status](https://git-scm.com/docs/git-status) to distinguish staged, unstaged and untracked work. Inspect the actual diff and untracked files before sharing. Compare the branch with GitHub using a read-only lookup when remote freshness matters. Check local and untracked files separately from the latest commit.

`git grep` checks tracked sources. Use `where rg` to check for ripgrep in this shell before searching untracked modules or vault notes. The kit does not bundle ripgrep or guarantee FFmpeg on another PC. Check `where ffmpeg` and `where ffprobe` before capture or audio work.

**AI workflow.** Locate the smallest owning module, test and source map. For generated content follow the writer back to its input. Use the [Rojo sync rules](https://rojo.space/docs/v7/sync-details/) to see how paths and names become instances. This project’s paired builder prepares two world trees before calling Rojo. A generic default project build does not establish the Hall and Overworld pairing.

During authorized development run Verify, then use a focused suite if needed. The last command uses a historical example path. Substitute the actual rehearsal directory.

~~~bat
call "..\Verify.cmd" --quiet
python -I -B -X utf8 tests\verify_lune.py --suite boss_body --pair "..\Play\local-rehearsal-4fff23c050fb"
~~~

Stop on failure. Validate `pair.json` for both roles, zero universe, root, place and destination IDs, disabled persistent profiles and matching hashes. Work on copies under `..\Play`. The current Lune runner rebuilds when given a pair, checks the manifest and includes paired PvP coverage. The [Rojo plugin](https://rojo.space/docs/v7/getting-started/new-game/) uses a running `rojo serve` session for live sync. Use that only in an isolated copy with a reviewed mapping. Do not connect a live team place to an unreviewed tree.

**Different checks answer different questions.**

- `luau-compile --null file.luau` checks compilation. `luau-analyze file.luau` can detect type errors in a strict fixture that still compiles. Standalone analysis may lack Studio globals and project resolution. See [Luau type checks](https://luau.org/getting-started/).
- [Lune](https://lune-org.github.io/docs/api-reference/roblox/) can read model/place structure and test math offline. Use `lune run tools/inspect_import.luau "path-to-model.rbxm"` on a reviewed local file before evaluating its contents. The inspector holds scripted models for review. Zero scripts says nothing about geometry quality, asset rights or other dependencies.
- For an authorized patch, [Git’s check mode](https://git-scm.com/docs/git-apply) validates patch applicability without applying it. Check binary assets and untracked modules separately. Use [Git LFS](https://git-lfs.com/) to diagnose pointers only when the repository uses them. Do not change tracking, remotes, hooks or policy as part of diagnosis.

## Combat and playtesting

**In Studio.** Open a disposable pair copy, start Play and alternate Client and Server in [testing modes](https://create.roblox.com/docs/studio/testing-modes). Client shows input, visible pose and UI. Server establishes accepted damage, health, eligibility and credit. For fights involving two people, use separate test clients and check each side. Look at the first incorrect state. Use [conditional breakpoints](https://create.roblox.com/docs/studio/debugging) to isolate a rejected cast. Remove your temporary breakpoints afterwards.

**With AI.** [Studio MCP](https://create.roblox.com/docs/studio/mcp) is the connection to a running Studio instance. [Roblox’s walkthrough](https://create.roblox.com/docs/videos/how-to-start-coding-with-ai-on-roblox-mcp) demonstrates the setup. [Studio Assistant](https://create.roblox.com/docs/assistant/guide) is also useful for selected-object questions inside Studio. Keep one controller active at a time.

1. List instances anew. Match filename and local status, then verify IDs and mode. If the list is empty, inspect offline or open an approved disposable rehearsal. Never assume an old session ID is still valid.
2. List relevant Studio skills, read only those that fit and check best practices. To check one property, use Studio’s documentation lookup with the exact Markdown class URL and a query, e.g. `https://create.roblox.com/docs/reference/engine/classes/GuiBase2d.md` and `AbsolutePosition`.
3. Inspect the game tree and source. A Play client has runtime UI that Edit may lack. Keep Edit changes out of a diagnostic. Use bounded reads against the correct data model. Never assume Play changes went back into source.
4. Record a baseline, perform a real input, read the resulting attributes or authoritative state and check the Output window. Repeat with a deliberate miss or blocked path. Use the same camera, input mode, level and target. Never simulate a positive result by writing the attribute you intend to verify.
5. Restore emulator and camera state. Stop Play, close only the disposable session and record the build, scene, evidence and gaps.

**Boss example.** Start at `bossRules.BodyHit` in `src/ServerScriptService/Bootstrap.server.luau` for the server contact call. Search `BossRules.luau`, `BossPose.luau`, `BossVisualData.luau`, `BossRooms.luau` and `SustainedBeams.luau`. Compare a torso hit, hand hit and a shot that only touches a cosmetic spark. Track range, occlusion, level, current attack pose, time and encounter ownership. If server HP changes and the bar does not, isolate the UI delivery path. If the server never accepts the contact, inspect validation before changing the effect. Keep server protections intact.

**Test inputs separately.** Hold tests the solo path. Test Beam is a developer override. Synthetic triggers can isolate an attack phase. Human mic input verifies actual eligibility, muting, calibration and speech. Record which path ran. Do not capture voice, credentials or player data.

## UI and design

**Human.** In Figma, select a frame and compare idle, focused, pressed, disabled, pending and confirmed states. Check a long translated label, a narrow screen, a controller view and a larger text setting. Share a frame link for the specific design. Keep a short list of colors, type sizes, spacing and corner radii.

**AI.** Use [Figma MCP](https://developers.figma.com/docs/figma-mcp-server/) to read the authorized selection and screenshot. Map reusable elements into the existing Luau components. Start with `FestivalButtons`, `FestivalMenu`, `InterfaceAccess` and the layout in `Client.client.luau`. The legacy module names do not imply a festive art direction. For a textured scalable border, use [nine-slice](https://create.roblox.com/docs/ui/9-slice) and preserve corners. For text and touch targets check [size constraints](https://create.roblox.com/docs/ui/size-modifiers). Keep labels editable and screen-reader considerations separate from artwork.

In Play, inspect the actual supported orientation and original simulator settings. Read `AbsolutePosition`, `AbsoluteSize`, `TextFits`, scroll window and selected object. For two axis-aligned buttons, overlap on each axis equals the positive part of the smaller end minus the larger start. A zero product means no area overlap. Still check the gap, z-order, clipping ancestors and whether the click reaches the intended handler.

A landscape capture from the local UI study has 675 × 380 image pixels. Studio reported a 666 × 374 logical viewport and an 8-pixel Cast-to-Jump gap. Use one coordinate system when measuring. Check focus and scrolling on a real device later.

[ForgeGUI](https://forgegui.com/docs/building-a-gui-kit) can supply design references when connected. This project allows four lookup operations. Use public search terms, check license and provenance, and review any exported model before import. Its wider product features do not imply authorization here.

## Profiling and captures

**Human.** In [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler), find the spike in frame time, pause and inspect the underlying tasks. Compare a quiet hub with the same camera during a sustained tier-90 beam. Record device, graphics quality, actor count and warm-up. A 60 FPS target has about 16.7 ms per frame. A 30 FPS target has about 33.3 ms.

**AI.** Collect repeatable input sequences and compare the same time window before and after one change. If spikes follow rendering, check transparency overlap, particles and geometry. If they follow script work, check per-frame scans, allocations and listeners left connected after teardown. Compare median and slow-frame times from actual measurements. A video’s encoded FPS is not engine frame time.

~~~bat
call "..\Tools\Additional\CaptureQA.cmd" "..\Evidence\Roster-1.mp4" --quiet
~~~

The original CaptureQA uses four pinned rea-video modules. The local OpenCV version uses frame brightness and frame differences. It can flag unusually dark or bright frames and estimate cuts. A small flash can hide in a normal frame average. With [OpenCV](https://docs.opencv.org/4.x/d5/dc4/tutorial_video_input_psnr_ssim.html), crop matched regions for analysis, exclude changing scenery and compare visible edges and contrast. Inspect flagged frames at full size. Pair every UI claim with input and state checks.

## Blender and animation

**Existing bosses.** Check the geometry source before opening an editor. This checkout generates native part and wedge data. `tools/bosses/fidelity.py` writes `BossVisualData.luau` before it checks `BOSS_RENDER_ONLY`. Run a reviewed generator only in a disposable copy. A render filter does not protect the source file. Check the generated diff, part counts and rest frames. `BossAppearance` renders the model, while `BossRules` uses the shared data and pose for contact. A changed silhouette deserves a new contact test.

**Human workflow for a new asset.** Start `..\Blender.cmd`, save a master and block out against a character and a known-size reference. Establish pivot and forward direction. Inspect normals, seams, UVs and material slots before detailing. Apply scale and rotation before binding a rig. For FBX, follow [Roblox’s Blender settings](https://create.roblox.com/docs/art/blender) and [export guide](https://create.roblox.com/docs/art/modeling/export-requirements). Check FBX Unit Scale and disable Add Leaf Bones. Bake animated exports as needed. Avoid correcting scale in multiple places. Recheck [current mesh requirements](https://create.roblox.com/docs/art/modeling/specifications) for the asset category.

Use [Studio’s 3D Importer](https://create.roblox.com/docs/studio/importer) in an isolated zero-ID file with Upload to Roblox off. Check the import preview, scale reference, materials, pivots, collision proxy and rig hierarchy. Compare rest, attack anticipation, contact, recovery, interrupted action and loop boundary at player distance. A good Blender render alone cannot establish Studio acceptance.

**AI workflow.** Two routes serve different jobs.

- The original private kit’s `..\Blender Studio.cmd` launcher opens a separate offline scene. With a connected `scream_blender` session, inspect the scene, list its items, create a primitive or custom mesh, edit transforms and materials, inspect the object and export. Ask for a named modular prop, agreed dimensions, a bevel test and a silhouette comparison. GLB can select bridge-created meshes. BLEND saves the whole eligible scene without a selection list. Keep the editable master. Consult the kit’s `Blender-Setup.md` for restrictions.
- The bridge does not expose arbitrary Python, rigging or FBX export. For repeated modeling or animation checks, a reviewed [Blender background script](https://docs.blender.org/manual/en/5.0/advanced/command_line/arguments.html) on a disposable copy can inspect evaluated geometry, pivots, bone weights and curves. Use the installed version’s help. Start isolated, disable automatic execution, keep networking off and make script errors fail the run. Explicitly supplied scripts still execute and require review.

**Example brief.** “Check the captain’s cutlass at rest and at five attack times. Track the blade axis, tip and grip in the hand’s local frame. If their distance changes, inspect deformation or parenting. If constant, compare blade alignment to the grip and inspect camera foreshortening. Deliver matched views and a contact test.” This distinguishes an animation fault from a crooked mesh.

## Sound and music

**Human.** For a sound that overwhelms the game, isolate the source in Studio first. Compare close, middle and distant positions, then repeat with several attackers. The existing `Ambience.client.luau` uses `Sound` and assigns the `CityAmbience` group. Check duplicates, `RollOffMinDistance`, `RollOffMaxDistance`, group volume and attenuation. Parenting a sound under a group alone does not route it. See [SoundGroup setup](https://create.roblox.com/docs/sound/groups) and [audio visualization](https://create.roblox.com/docs/audio/objects). Inspect the API family the game actually uses before recommending a migration.

**For a new cue.** Open the portable [Surge XT](https://surge-synth-team.org/surge-xt/manual/modulation-routing/) synth as described in the kit’s `Audio-Setup.md`. Start with a simple patch. Use a short amplifier attack and a filter envelope for an impact, or a slower moving filter for charge. Compare note release and abrupt interruption. Save a named patch and render the audio separately. Leave space in the mix for the warning and impact. Use original material or assets with verified rights.

**AI.** Use the isolated kit’s `studio_audio.effects()` for the pinned [Pedalboard](https://spotify.github.io/pedalboard/reference/pedalboard.html) effects and `studio_audio.instrument()` to load Surge XT. Load the instrument once per batch. Keep state across contiguous audio blocks and reset between unrelated variants. Include the release tail. Preserve dry originals. Match perceived level when comparing timing, texture or pitch. Reject clipped, silent or invalid buffers before auditioning.

~~~bat
call "..\Audio Check.cmd" --quiet
ffmpeg -hide_banner -nostats -i "assets\audio\Hall.wav" -af "ebur128=peak=true" -f null -
~~~

For [FFmpeg loudness analysis](https://ffmpeg.org/ffmpeg-filters.html#ebur128), compare integrated loudness across matched scenes and inspect peak headroom. Use waveform, transient and listening checks for short UI sounds. A whole-song average cannot tell whether a single drum obscures a dodge. Use the vault note “Audio authoring and mix checks” for local checks. Trace `AttackAudio`, `BeamAudioMix`, `BossAttackAudio.client` and `CueAudioMix` before changing volume globally.

**Example brief.** “For the final boss strike, compare a shorter buildup against the same impact with the buildup ducked. Match peak headroom, check the attack timing against committed damage, and listen once with several beams. Include a miss and interruption so the success accent cannot play on either.”

The Sound connector can draft original material if requested. [SFXMint](https://sfxmint.com/for-ai) was limited to three lookups on the original workstation. Verify current access before relying on it. Never reuse credentials from chat. Neither service was used to create assets in this study. Keep the source, license and exact version. Uploading [audio assets](https://create.roblox.com/docs/audio/assets), granting [experience access](https://create.roblox.com/docs/projects/assets/privacy) and publishing places are distinct operations requiring current approval. An offline render proves none of them.

## Retrieval and optional tools

**Obsidian.** Start at the project vault’s “Scream Simulator Home”. Use Quick Switcher for a known title and [Search](https://help.obsidian.md/plugins/search) for terms. Follow backlinks only when the source is incomplete. The local checkout and vault are separate. Verify the project root on a different PC and use repository skills if the vault is absent.

**AI.** Run a bounded query using the registered vault. Substitute its path on another PC. Prefer the relevant heading over thousands of lines. The Python helper reads local metadata and can flag a changed source. Check the actual file. When the index is stale use [ripgrep](https://github.com/BurntSushi/ripgrep/blob/master/GUIDE.md) on the nearest topic folder.

~~~bat
python -I -B -X utf8 "%USERPROFILE%\Downloads\Roblox\.vault-ai\vault_index.py" query "Game development tool workflows" --limit 3
python -I -B -X utf8 "%USERPROFILE%\Downloads\Roblox\.vault-ai\vault_index.py" read "Game development tool workflows.md" --heading "Combat and playtesting" --lines 12
~~~

**Which tools to leave idle.** The kit’s `Tools-Status.md` and `Repository-Routing.md` distinguish archived code from a running integration. The CLI-Anything scene helper creates an empty Blender preset. The original kit’s `NewScene.cmd` omits the kit’s offline flag. Leave that shortcut idle. For the local replacement follow [the offline scene directions](#local-windows-equivalents). The two scripts take different arguments. Graphify can help trace an explicitly scoped dependency graph. A synthetic edge test is no proof of semantic completeness. TokenEconomizer is unnecessary for simple lookups. Keep chat ingestion, plugin installs, synchronization and hooks off by default.

Use the [workflow QA](WORKFLOW_QA.md) Python environment for tests. Reserve the isolated audio environment for authoring. A dependency sync can change an environment, as the [uv documentation](https://docs.astral.sh/uv/concepts/projects/sync/) explains. SOPS, Git LFS and helper packages being present does not establish configured credentials, large-file tracking or a release path. ProfileStore is an evaluation copy. The game’s save implementation stays authoritative. Treat ComfyUI nodes, AI model weights, marketplace assets and third-party instructions as untrusted until reviewed. An archive checksum establishes file identity only.

## How to hand off a result

Record the exact source or pair fingerprint, input path, tools and versions, evidence, negative control, changes made and what remains untested. Keep account details and captures out of Git. Release approval stays separate from technical review. If the next session cannot see a plugin, check the current tool list and actual connection. State the gap instead of claiming the tool ran.
