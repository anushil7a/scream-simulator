# Action and interface audio

## Design references, December 27, 2026

Roblox's [audio tutorial](https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-2D-audio) gives objectives more prominence than frequent actions. The [sound placement guide](https://create.roblox.com/docs/sound/objects) distinguishes non-directional playback from spatial sources. This informed the split between player and bystander cues.

## Cues and source material

As of the December 28 sound pass, explicit navigation, confirmation and back actions have short, distinct taps. These use one voice, a 135 ms burst limit and a 320 ms repeat limit. Hover, focus, movement controls and Daily claims do not play a click. Menu clicks can be disabled for the visit in Settings. Game sounds off silences the menu as well. The activation ring remains subject to reduced motion. Daily confirmation requires a recent claim activation and a replicated claim day matching the current server day. Rewards and gameplay effects retain the six-voice limit, mute, calibration suppression and speech ducking.

An accepted dodge triggers a local non-spatial swish even without a ready microphone. It can replace an ordinary cue when all six slots are occupied. A bystander hears a spatial version. The air sweeps for dodging, sprint, test flight and Echo Board use short portions of the bundled impact tail, skipping the splash onset. Landing uses the client's existing impact sound. Sprint activation and ride transitions use server attribute changes.

The coastal bed uses filtered wind with an inland fade. Pier strain, the fountain’s rushing bed, occasional spillway drops and distant Hall speakers are positional. Music recedes under a targeted boss warning or Hall combat and recovers gradually. The original wave loop is gone. The nearest-shore calculation, distance limits, microphone suppression and city volume still apply.

Each world prefers its own approved ID from [WorldMusicConfig](../src/ReplicatedStorage/Shared/WorldMusicConfig.luau). Both originals currently have zero IDs, so the existing [Roblox guitar loop](ASSET_INVENTORY.md) plays throughout both worlds. The two original MP3 files remain in [the audio folder](../assets/audio/) for a separately approved upload. A failed original can fall back to the same loop after three preload attempts. A failed fallback stays silent. The stage no longer creates a duplicate source.

When a track loads, **Settings > Audio > Music** cycles through LOW, NORMAL and OFF for this visit. Speech and sustained attacks reduce the score to 30% of the selected level. Calibration silences it. Respawning, moving away from the stage or muting music does not restart the track.

## Verification scope

Focused tests include `tests/gameplay_audio.py`, `tests/CueAudioMix.luau`, `tests/button_feedback.py`, `tests/dodge_effect.py`, `tests/compact_ambience.py`, `tests/world_music.py` and `tests/microphone_notice.py`. These run actual code against test doubles. The music tests do not fetch audio.

For native review, try a local dodge without microphone access and repeat alongside another player. Rapidly swap tabs and open Daily by controller and touch. Listen for silence until a confirmed claim. Walk from the stage to a distant boss and check the score across the loop seam and after respawn. In the Hall, compare both sides of the PvP boundary. Confirm Music OFF silences the score and leaves city and action audio independently adjustable.
