# Beam audio frame-cadence correction

## Keeping a beam’s sound from starting twice

With all four emitter slots occupied, the local beam can displace the farthest remote beam. Replaying the original mixer with instance doubles produced two starts for the same level-20 recording at 0.22 and 1.43 seconds. The second start occurred when a slot reopened during the same attack.

The server now includes the accepted cast sequence on beam updates and ends. The mixer remembers which displaced recording actually started, including when a clipped beam or a gap in updates removes its emitter. A later pulse for that cast stays silent. A new cast can play immediately, and an unloaded clip that never started can still take a free slot. The sequence record expires at the original emitter’s maximum lifetime or clears on a matching end, departure or mixer reset.

A disposable Studio client loaded the configured level-10 recording and observed native `Sound.Played` events at zero group volume. With scripted mixer pulses, same-cast admission was rejected after eviction, clipping and timeout. New casts played, an older end left the new cast active, and teardown removed the group and emitters. This measures playback lifecycle; loudness, voice masking and internet timing require a listening playtest.

In [a two-client Studio run](../tests/evidence/beam-audio-transport-2026-12-01.json), the attacker equipped IyoPop and fired twice through the normal voice attack scheduler with synthetic microphone and aim input. The attacker and listener each received 17 updates for the first cast, 18 for the second, and both matching end events. Both clients recorded exactly one playback start per cast. The second cast started 0.318 seconds after the server's cooldown deadline. Both clients released all emitters and sequence records. The 2.112-second clip was preloaded and the sound groups were muted. This run did not measure cold startup or the audible mix.

## Reproduced issue

At `327e1dd`, the RenderStepped callback updated the beam mixer below the 0.15-second HUD gate while passing only the current frame delta. The actual-source synthetic fixture at 30 Hz produced six mixer calls and supplied 0.2 seconds of delta during one elapsed second. The mix uses delta for exponential duck/recovery smoothing, so it ran too slowly and voice/calibration changes waited for the HUD gate. A source-schedule calculation at 60 Hz over the first 0.15 seconds gives duck 0.763918 instead of the frame-driven 0.406665. Those are mix scalars, not measured loudness.

## Narrow correction

Move the existing `attackAudio:Step` call immediately above the HUD throttle, alongside gameplay audio. It now executes once per rendered frame using that frame's delta and current mic state. Leave the HUD throttle, mixer formula and its 0.25-second stall clamp unchanged. Fade/lifetime decisions still use the current clock. At most four active/fading beam emitters remain allowed. No asset, pitch, budget, server, combat, microphone capture, map or save changes.

Calibration zero gain and the detected-voice budget cap now apply on the next rendered mixer update rather than the next HUD tick. This does not eliminate microphone detection/render stalls or certify feedback prevention, comfortable volume or safe SPL. No native listening or real-device audio run was performed.

## Verification

- `tests/beam_audio_cadence.py --negative-controls`: 344 assertions and three controls. Actual callback slice and real mixer/settings under synthetic 30/60/144 Hz, jitter and stall schedules; exactly-once calls and original dt, calibration/voice state on a non-HUD-threshold frame, recovery, fade and timeout cleanup.
- Controls restore the old gate, duplicate the mixer call, or replace frame delta with 0.15. Each fails its intended assertion.
- Historical `--baseline` reproduces missing per-frame updates.
- Independent review reran focused checks and cleared the production correction. The fixture does not execute the complete UI callback or Roblox sound engine.
- Full 25 pure/synthetic + 72 mocked suites, 57 production compiles and all candidate/disposable builds pass. See `tests/evidence/audio-cadence-2026-11-11.json`.

No apps opened, publication, live DataStores or audio configuration. The three earlier inaccessible minimized app-picker dialogs were not touched. Map preservation/redesign is a separate checkpoint.
