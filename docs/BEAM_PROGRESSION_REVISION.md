# Beam progression · December 26, 2026

## What changed

The earlier side view showed nearly flat, bright ends at levels 70 through 100. In the revised full-detail effect, the shaft narrows to a point. Paired triangular strokes carry the equipped color around a paler core. Their shoulders travel along the beam as the attack opens. The relative depth of each shoulder and the direction of its motion change at each unlock.

| Unlock | What to look for | Test Tools level |
| --- | --- | --- |
| 1 | A single needle pulses under the traveling collar | 1 |
| 10 | A raised barb rides one open wave | 11 |
| 20 | Two separate crests move out of phase | 21 |
| 30 | Swept-back prongs open on opposite sides of the fork | 31 |
| 40 | A steep upper strike reverses into a longer lower bolt | 41 |
| 50 | A star opens near the target from a single narrow base | 51 |
| 60 | An asymmetric scythe sweeps past its shorter return | 61 |
| 70 | Three twisted facets rotate as a triangular prism | 71 |
| 80 | Two sets of opposing fins leave a pinched center | 81 |
| 90 | Three forward points rise near the muzzle with a long low lance | 91 |
| 100 | Two pairs of blades wind in opposite directions around the helix | 100 |

The heading “unlock” refers to the start of a ten-level band. Test Tools adds ten levels from level 1 and caps at 100. It has no arbitrary level setter. The comparison fixture uses the exact unlock levels.

### Readability and scope

The gameplay diameter now comes from [VoiceCombat](../src/ReplicatedStorage/Shared/VoiceCombat.luau). It changes at the same eleven unlocks as the visuals. In increasing level order the diameters are **0.52, 0.62, 0.82, 1.10, 1.40, 1.82, 2.23, 2.75, 3.32, 4.15 and 5.10 studs**. The level 90 core is 6.69 times as wide as level 10. The old 4–7 stud contact width was substantially wider than the visible early beam. A player who used to graze a target with empty space around that beam will need to aim more precisely.

The server accepts contacts up to half the transmitted diameter from the centerline through 88% of the clipped length. That radius then falls linearly to zero. [BeamVisuals](../src/StarterPlayer/StarterPlayerScripts/BeamVisuals.luau) uses the same boundary for a camera-facing band and pointed tip. A brighter pair of tapered strokes sweeps inside the band. The moving highlights and gaps between them are cosmetic. A held beam has a stable server boundary even if a frame renders late. The outer blades retain their own envelope, taper and motion. They add no damage radius.

- A broad translucent rectangle was visible behind the first revision. A moving pair of narrow crests now marks the edge. The brighter stroke travels between 28% and 64% of the length. The remaining flat glint fades for a fully detailed caster beam. Short, crowded and end-on views ease the contrast. Reduced motion holds the current still.
- The default is gold. Both the core and the outer strokes take the equipped tint. Entitlements remain on the existing authorization path. No new asset, remote, color-picker privilege, camera shake or damage multiplier is involved.
- The contact animation requires a confirmed local hit. Its 0.28-second lifetime, open center, position and cooldown are independent of the decorative arcs.
- The existing budget of 512 pooled parts excludes Beam and Attachment instances. Each active cast can add four core Beams and four attachments to a pooled part. Culling and teardown dispose of these before releasing the part. The template also owns up to nine tapered edges and eighteen attachments in full detail. These are reused, including the spare template per family.
- Check [the renderer regression](../tests/beam_milestone_native.py) for diameter, taper, motion, pooling, re-entry and negative controls. The [actor fixture](../tests/lune/core_contact.luau) and [boss fixture](../tests/lune/boss_body.luau) exercise the server envelope with real vector math and simulated game objects. Native Studio comparisons and their scope are in the development kit.

## Reproduce the visuals

Use a fresh, solo, zero-ID Hall rehearsal in **Play** mode with normal effects, default gold and a landscape viewport. Stop Play between procedures. All fixture code is outside the game tree.

1. Run [StudioBeamComparison](../tests/StudioBeamComparison.luau) in the **Client** context. It frames a 30-stud, 0.84-second pose for all eleven levels, with the same full-detail renderer used by the shooter. Textures and particles remain live. The two columns use separate module copies so simultaneous specimens do not compete for detail slots. This is a visual fixture, unsuitable for measuring gameplay performance. For reduced motion, repeat in a fresh session with the fixture's local `reduced` flag set to true.
2. Run [StudioTestBeamSequence](../tests/StudioTestBeamSequence.luau) in a fresh **Client** session. It enters the temporary test session at the Hall rally point, waits for spawn protection and prepares index zero. It pins the camera and holds aim down the lane. This script uses the existing server-validated Test Tools commands. No microphone, human input or simulated hit is used.
3. For each index 0 through 10, call `return game.Players.LocalPlayer.PlayerGui.BeamProof.Prepare:Invoke(index)` with the actual integer. Start video capture, call `return game.Players.LocalPlayer.PlayerGui.BeamProof.Shoot:Invoke()`, then stop recording. Each cast requests 100% power for about 2.2 seconds. Preparation waits for the real cooldown. The return value reports the actual level, server effect packets, observed beam-part frames, distances, camera, lighting and times in seconds since the setup script started. Inspect the recordings in addition to these counters. A packet alone does not establish a visible effect.
4. To record a continuous range including cooldowns, use `Batch:Invoke(first,last)` on the same folder instead. Check the video manifest for duration limits. Stop Play to release the fixture camera, UI and listeners.

## Focused verification

[The native-builder test](../tests/beam_milestone_native.py) runs the production renderer with Instance doubles. It checks each normalized profile over 61 frames, the launch opening, counter-rotation, blade bounds and taper, recoloring, suppression, cache reuse, cleanup and confirmed-hit marks. Mutation checks ensure broken behaviors fail. The initial launch check caught a clamped starter width, now corrected by applying the opening after limiting the core width.

Run in the kit's DevShell from the repository root.

```bat
python tests\beam_milestone_native.py
python tests\beam_tier_silhouettes.py --negative-controls
python tests\beam_contact_visuals.py --negative-controls
python tests\beam_pool_composition.py --negative-controls
python tests\beam_native_budget.py
python tests\beam_silhouette.py --negative-controls
```

All six focused commands passed locally. The native-builder tests exercised 12,329 existing and 32,602 new checks with 84 existing and ten additional negative controls. The authored geometry tests exercised 247,094 checks. The 25-attacker pressure fixture reached the 512-part cap and released its pool.

In the local Hall on `ac552a565b13`, eleven solo Studio casts used staged levels, fixed aim, the same equipped scream and synthetic RMS through automatic combat. Each clip had one acknowledged start, normal release and cooldown, no Test Beam events and changing energy. The sustained band measured 9, 12, 16, 25, 30, 34, 36, 55, 59, 70 and 79 pixels in the matched 844-pixel-high frames. This measures persistent warm pixels, including any overlapping decorative energy. Only the shared gameplay diameters and taper govern contact. Camera alignment accounts for a 49-stud shift of the rally toward the center.

Each cast has an individual gain contour and equalization. The selected scream dips under that cast’s accents. Late entry restores the held contour without replaying the attack. The eleven mixed clips had no full-scale samples. Listening with speech, human tier identification and hardware volume remain open.
