# Scream Evolution development checks

Run from the Git root. Use Python 3.13 with OpenCV, NumPy and Pillow. The Windows smoke test checks the same Lune 0.11.2 SHA-256 as `tests/verify_lune.py`. It accepts an explicit executable, then `LUNE_EXE`, PATH or a known workspace toolchain. A mismatched binary blocks execution. For another layout, set `$env:LUNE_EXE` to the absolute path of the verified executable in this shell. Nothing installs or runs on a schedule.

```powershell
py -3.13 -B tools/check_workflow.py
```

### During authorized development

Run focused regressions for the affected systems. Before substantial integration use the full source checks and corresponding offline pair tests. Keep each failure visible. On Windows use the verified Lune directory on this shell's PATH for the suite runner. Replace the example directory below with the actual fresh builder output. Never substitute a release build or use historical test totals for a new build.

```powershell
py -3.13 -B tests/verify_local.py --build
py -3.13 -B tools/build_world_pair.py --output ../Play
py -3.13 -I -B -X utf8 tests/verify_lune.py --pair "../Play/local-rehearsal-<digest>"
```

For selected imports only, set `$selectedModel` to the inspected file and use a trusted Lune on PATH.

```powershell
py -3.13 tools/asset_catalog.py "$env:USERPROFILE/Downloads/Scream sim" build/workflow/assets
rg -i -m 5 'tree.*obj' build/workflow/assets/catalog.jsonl
lune run tools/inspect_import.luau $selectedModel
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

A review flag exits 1. A failed command or missing evidence blocks the check. Red pixels indicate a channel change above 24. Compare the fraction above grayscale 247 for glare. Inspect differences for lost objects, intentional motion and camera drift. Pixel differences require human interpretation. Layout takes viewport [width,height] and boxes keyed by label with [x,y,width,height]. Benchmark accepts at least 300 positive frame_ms samples. Compare three matched runs and report mean FPS and p95 frame time, using these provisional p95 budgets. Allow 16.67 ms for `desktop`, `console`, `tablet` and `phone` (60 FPS), or 33.33 ms for `low-end-phone` (30 FPS). Choose the profile before capture. Record the actual hardware, graphics settings and reduced-effects mode. Collect an idle baseline, an encounter with multiple simultaneous Beams and a repeated start/stop cycle. Inspect peak instance count and residual effects after cleanup. A timing pass cannot establish visual quality. Keep measurements with the relevant review.

## Visual and sound review

- Follow [visual and audio direction](VISUAL_AUDIO.md) and [art review](ART_REVIEW.md). Use original or approved references. Block silhouette, scale, contact and player sightlines before material polish. Preserve editable sources. Inspect actual imports in Studio at gameplay distance. Compare matched captures and motion at normal speed and frame by frame. Terra reviews independently, then rechecks corrections.
- Design each cue around a confirmed event, listener distance and repetition rate. Preserve licensed sources and editable settings. For original effects compare variants at equal gain. Check peaks, clipping, tails, loop seams and cancellation. Verify permissions, Normal/Low/Off, reduced effects, speech clarity and crowded fights in both worlds. Record what was heard separately from offline signal measurements. Keep voice recordings out of evidence.

## Environments and release gates

1. Development uses the zero-ID local rehearsal with temporary profiles and restricted test controls.
2. Hosted QA requires separate current approval and the [launch checklist](PUBLIC_LAUNCH.md). Confirm the private target, owner and membership. Use the isolated QA pair with Overworld root and Hall child and separate QA profiles. Never reuse old place assignments. Test both directions and rejoin with two voice-eligible testers. Record version readbacks and environment. Keep production data out of QA.
3. Production requires explicit owner approval and the existing release preflights. Block on critical gameplay regressions, unauthorized tester access, clipping of critical controls, unreadable beam tiers, missing independent visual approval or unverified real multiplayer. Report device and performance gaps explicitly.

## Independent player review

Assign a fresh read-only critic for meaningful player-facing changes. Use a second Sol at medium effort for interaction flow or Terra for visual evidence. Give the reviewer the task, first-minute footage and build without the author's conclusions. Ask where a newcomer would hesitate, what distinguishes the next unlock, how the player reads a boss attack, whether rewards and purchases are understandable, and what would bring them back. For each finding record the timestamp, observed behavior, likely impact and smallest follow-up test. Mark hypotheses separately from player reports. Return approved, rejected or blocked with severity. Astra resolves blockers and requests a matched recheck before integration.
