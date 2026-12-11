# Development checks on Sameer-PC

Run from the development checkout. The workflow is manual and stays idle between requests. Use Python 3.13 for the existing OpenCV, NumPy and Pillow environment. Run the fixture suite after changing these utilities.

```powershell
$lune = '../../../work/toolchain/lune/0.11.2/lune.exe'
py -3.13 tools/check_workflow.py $lune
py -3.13 tools/asset_catalog.py "$env:USERPROFILE/Downloads/Scream sim" build/workflow/assets
rg -i -m 5 'tree.*obj' build/workflow/assets/catalog.jsonl
& $lune run tools/inspect_import.luau $selectedModel
```

## Asset intake

Forge uses the local catalog and packages.jpg for selection. Each JSON line identifies a local file or ZIP member. Previews come from supplied images. License filenames are leads. Check actual rights, author, attribution, original SHA-256 and intended usage against [approved assets](ASSET_INVENTORY.md). OBJ triangle counts use face triangulation. Texture sizes come from image headers. Limits of 8 MB per image or OBJ and 128 MB per archive apply to detailed inspection. Review missing measurements, nested packs, executables, scripts and unsupported formats manually. Originals remain outside Git.

Use an inspected copy for Blender with auto-run disabled. Record evaluated triangle counts, texture dimensions, export scale and collider count before and after export. Guardian runs the Lune command above for every selected RBXM, RBXMX, RBXL or RBXLX before import. Supply the full selected file path. Any parser failure or embedded script blocks automatic acceptance. A clean scan still needs provenance, external reference and Studio collision checks. Terra inspects the actual import independently.

## Matched capture and performance

Terra uses Studio MCP screen_capture on a disposable Play client. Record camera transform, FOV, viewport, graphics level, lighting, build and animation phase. Use a matched clean crop for moving scenes and save each original separately. Preserve approved references. Capture a fresh baseline when the original camera or resolution is unknown. Use [the reference list](VISUAL_REFERENCES.md) for coverage.

Run tools/studio_review_probe.luau through execute_luau in that client. The default call returns camera data. In the submitted snippet only, replace the final call with `return sample({health=healthCard, menu=menuButton}, nil)` using actual visible GuiObjects with the same inset origin and no intended overlap. Verify ancestor visibility and convert different inset origins to viewport coordinates first. For timing, warm up the scene, then use `return sample({}, {profile="desktop", build="commit", scene="Hall", device="test PC", graphics=5, workload="duel"})` with real values. Save the returned JSON locally. For a physical low-end phone use measured frame times in the same format with profile low-end-phone. Never label emulation as physical device evidence.

```powershell
py -3.13 tools/review_capture.py compare build/workflow/before.png build/workflow/after.png build/workflow/diff.png
py -3.13 tools/review_capture.py layout build/workflow/hud.json
py -3.13 tools/review_capture.py benchmark build/workflow/timing.json
```

A review flag exits 1. A failed command or missing evidence blocks the check. Red pixels indicate a channel change above 24. Compare the fraction above grayscale 247 for glare. Inspect differences for lost objects, intentional motion and camera drift. Pixel differences require human interpretation. Layout takes viewport [width,height] and boxes keyed by label with [x,y,width,height]. Benchmark accepts at least 300 positive frame_ms samples. Compare three matched runs and report mean FPS and p95 frame time, targeting at most 16.67 ms desktop and 33.33 ms low-end phone. Keep measurements with the relevant review.

## Environments and release gates

1. Development uses the zero-ID local rehearsal with temporary profiles and restricted test controls.
2. Hosted QA requires a distinct owner-approved private universe with Hall root and Overworld child. Follow [the existing isolated builder](RELEASE_HANDOFF.md#build-for-an-isolated-two-player-test). Validate actual membership and access in Creator Hub before saving build/qa-places.json. The invented-membership fixture is ineligible. Use two voice-eligible testers and separate QA data for round trips, interruption, permissions and rejoin. Record actual configuration and build hashes.
3. Production requires explicit owner approval and the existing release preflights. Block on critical gameplay regressions, unauthorized tester access, clipping of critical controls, unreadable beam tiers, missing independent visual approval or unverified real multiplayer. Report device and performance gaps explicitly.

## Independent player review

Assign a fresh read-only critic for meaningful player-facing changes. Use a second Sol at medium effort for interaction flow or Terra for visual evidence. Give the reviewer the task, first-minute footage and build without the author's conclusions. Ask where a newcomer would hesitate, what distinguishes the next unlock, how the player reads a boss attack, whether rewards and purchases are understandable, and what would bring them back. For each finding record the timestamp, observed behavior, likely impact and smallest follow-up test. Mark hypotheses separately from player reports. Return approved, rejected or blocked with severity. Astra resolves blockers and requests a matched recheck before integration.
