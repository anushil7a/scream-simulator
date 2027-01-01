---
name: audio-engineering
description: "Diagnose Scream Beam Simulator mix levels, voice ducking, calibration silence, distance attenuation, masking, emitter limits and audio cleanup."
---

# Audio Engineering

Start with [rbx-audio-mixing](../rbx-audio-mixing/SKILL.md) and the vault note “Audio authoring and mix checks”. Use the audio check for tool verification and matched gameplay recordings for mix decisions. A clean offline render cannot establish voice intelligibility during a fight.

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Trace [beam mixing](../../../src/StarterPlayer/StarterPlayerScripts/BeamAudioMix.luau), [game cues](../../../src/StarterPlayer/StarterPlayerScripts/CueAudioMix.luau) and [ambience](../../../src/StarterPlayer/StarterPlayerScripts/Ambience.client.luau) separately. Preserve the independent category controls and calibration gates. Test near, far and offscreen emitters with concurrent local and remote casts.

Advance envelopes with actual elapsed frame time. A HUD refresh gate can starve fades. Reproduce [slot replacement and timing cases](../../../docs/AUDIO_CADENCE_REVIEW.md) before changing limits. Check one start per cast, bounded overlap, mute, voice activity, recovery, failed loads and teardown.

Compare the sum of active categories for masking or clipping and listen at unchanged system volume. Distinguish calculated gains, measured output and human intelligibility. Simulated inputs do not verify a real microphone or device.
