# Opt-in local route renderer

## December 27 · Turns, slope and arrival

The previous square markers carried no heading. A turn on the next waypoint and a route cut short by streaming looked alike. At the new sprint speeds a character can pass a waypoint during one 150 ms terrain check. A scripted corner reproduced a backward movement cue during that interval.

* A static arrow points to the next piece of checked ground. At a bend the head turns toward the exit. The cursor advances each frame and the camera-relative movement cue skips completed waypoints. The terrain and obstruction scans retain their existing 150 ms cadence.
* A short square ends an incomplete trail. Only a checked destination inside the arrival radius earns side brackets and a diamond. A red crossbar replaces the center stroke on PvP ground, including between arrival brackets. Route Lights tint the wings cyan while preserving this warning. Missing support, lethal water and unverified gaps do not get arrows.
* Local parts follow the hit normal and respect normal world occlusion. There is no through-wall overlay, animated pulse, additional ray, texture upload or light. The 18 center parts can each retain two inert arms after first use, at most 54 parts in a single disposable folder. Native draw cost has not been profiled.

Research checked on December 27, 2026. Roblox's [pathfinding guide](https://create.roblox.com/docs/characters/pathfinding) informed the waypoint progression check. The [raycasting guide](https://create.roblox.com/docs/workspace/raycasting) explains hit normals and missed geometry with streaming. The marker uses [CFrame.fromMatrix](https://create.roblox.com/docs/reference/engine/datatypes/CFrame) to turn the projected heading into an orthogonal frame. The distinct warning bar and endpoint follow the [Game Accessibility Guidelines on color cues](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-colour-alone/).

Focused offline evidence includes 404 mocked guide checks and negative controls in `tests/navigation_guide.py --negative-controls`, 96 heading and slope combinations with Lune in `tests/lune/guide_chevrons.luau`, production compilation, navigation UI, navigation layout and catalog tests. Next, in a zero-ID Studio rehearsal compare a corner on pale paving, a steep descent, the end of an unobstructed path, a PvP crossing with and without Route Lights, full sprint, a streaming interruption and the Astral chain. Check the landscape phone view with the HUD visible, controller view and reduced motion. The earlier notes below describe the preceding implementation.

## Earlier marker implementation

Local candidate, November 16. `NavigationGuide` accepts an explicitly chosen world position. It creates eighteen small static gold ground markers, no GUI controls, arrows through walls, lights, pulsing, character movement, remotes or save fields. Existing decorative city guidance is untouched. Static presentation is also the reduced-motion presentation.

`new(ownerGui)`, `SetTarget({position,label})`, `Clear()`, `Step(root,now,visible)`, `Destroy()`. `GetStatus()` returns status text, distance in studs, and cardinal bearing (world north = -Z). The owning UI supplies selection and clear controls. Arrival hides the trail without changing the user's choice.

Successful paths alone produce dots. Async requests are single-flight with generation guards, three-second minimum retries, eight-second route age and twenty-stud deviation invalidation. Current streamed geometry is ray checked on each displayed segment at most every 150ms; missing ground stops the visible trail. Failed or incomplete paths show honest unavailable status and distance/bearing, not a fabricated straight path. Character replacement, owner destruction, stale completion and path blockage are handled locally.

Relevant guidance: project AGENTS/ROADMAP, carried vault map-marker and small-screen guidance in SMALL_SCREEN_MAP_REVIEW, and COMPACT_GUIDANCE_REVIEW. Existing quest/world coordinates are supplied by the separate catalog. Creator Hub pathfinding documents StreamingEnabled client limitations: https://create.roblox.com/docs/characters/pathfinding . Client computation can fail for distant streamed-out goals; distance/bearing is informational, not a guaranteed traversable direction.

Evidence: 29 deterministic production-module tests with Roblox service/vector doubles; production Luau compile. Tests cover no default target, async supersession, failure, blocked wall, missing ground, root replacement, owner destruction, allocation bound, arrival, invalid input, throttling, stable path retention, expiry and deviation. This does not establish native pathfinding success or actual collision/streaming behavior. Before release: disposable Studio walk-through with obstacles, distant streaming, respawn, phone/touch and both accessibility settings. No upload/publication or external push.

## Import/playtest QA follow-up

Three targeted production-module regressions were reproduced before fixing them:

- Deferred path computation lasting over eight seconds immediately expired on the next frame because route age started at request time. Age now starts at the latest observed client frame at completion; the normal eight-second refresh remains.
- A newly streamed low barrier between dots was invisible to the original chest-height segment ray. A second, foot-height ray now rejects that trail. This is conservative point-ray clearance, not a native humanoid/capsule collision proof; stairs/uneven terrain still require Studio acceptance.
- The identical exclusion list was rebuilt every draw. It now changes only when the character identity changes (and resets on clear). Draw cadence remains 150ms with eighteen markers and at most 54 rays per full draw, including floor checks. No native performance speedup is claimed.

Evidence: 38 production-module mocked checks, 20 actual selection lifecycle checks, catalog checks and production Luau compile pass. Deferred computation, low-wall and filter-reuse tests each failed before their fixes. Existing corner, supersession, clear, respawn and no-default-selection checks remain passing. No desktop session, upload, publication or external push.

Remaining UI finding passed to integration owner: touch landscape 844×390 hides the selected-guide HUD because `trackedY+118=278` exceeds the reserved bottom boundary `390-260=130`. On a failed distant route this also hides distance/bearing; users can still clear/change via the full Map. No Client layout was changed in this route-only patch. Next: provide non-overlapping short-viewport feedback and validate real streamed corners/stairs with native Studio.
