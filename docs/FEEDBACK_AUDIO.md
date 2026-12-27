# Action and interface audio

## Design references, December 27, 2026

Roblox's [Platformer and Gingerbread House examples](https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-2D-audio) give objectives a more prominent sound than frequent actions. A successful Daily claim should stand out against a tab click. The [Island of Move feedback lesson](https://create.roblox.com/docs/education/build-it-play-it-island-of-move/animations-and-feedback) explains why an attack without an audiovisual response can feel broken. Here a confirmed roll triggers both the trail and the sound. The [sound placement guide](https://create.roblox.com/docs/sound/objects) distinguishes non-directional UI playback from spatial sources. This informed the split between player and bystander cues.

## Cues and source material

Game sounds retains its group, six-voice limit, mute, calibration suppression and speech ducking. Menu actions reshape the Roblox client's bundled volume control tone. They no longer reuse footsteps or jumps. Open rises, Close falls and tabs make a shorter pulse. Daily has a longer rise. Its confirmation requires a recent claim activation and a replicated claim day matching the current server day. Opening the UI, losing a response or loading a saved claim should never announce a reward.

The old roll sound required a ready microphone. It also shared one cooldown with other players and attenuated with camera distance. The server's accepted dodge event now dispatches a local non-spatial swish with its own cooldown. At the six-source limit it can replace an older ordinary cue. Nearby rolls remain spatial. The air sweeps for rolls, sprint, test flight and Echo Board use short, pitch-shaped portions of the bundled impact tail, skipping the splash onset. Landing uses the client's existing impact sound. Sprint activation and ride transitions use server attribute changes. No animation predicts an award or grants an ability.

The coastal bed now uses slowed bundled wind. The original wave loop is gone. The nearest-shore calculation, distance limits, microphone suppression and city volume still apply.

Each world selects a separate approved numeric audio asset in `WorldMusicConfig.luau`. Zero means no music for that world. A loaded track reveals **Settings → Audio → Music** on the next menu draw, starts at LOW and cycles through NORMAL, OFF and LOW. Levels apply for this visit. A loaded score silences the street musician, including while Music is OFF. A missing or failed score leaves street performance intact. Beam activity and voice reduce the score to 30% of the selected level. Calibration silences it. A voice change or respawn does not restart the track.

## Verification scope

Focused tests include `tests/gameplay_audio.py`, `tests/CueAudioMix.luau`, `tests/button_feedback.py`, `tests/dodge_effect.py`, `tests/compact_ambience.py`, `tests/world_music.py` and `tests/microphone_notice.py`. These run actual code against test doubles. The music tests do not fetch audio.

Local dry auditions used a 60 Hz approximation of the production pitch and gain envelopes, 24 kHz mono, full gameplay group gain and no voice. Peaks before Roblox EQ were −45.0 dBFS for a click, −41.3 for Daily open, −38.6 for Daily confirmation and −37.8 for a local dodge. The audition used one common listening gain. These are estimates from the installed samples, not measurements of Roblox output. No stock sound files were added to the project.

For native review, try a local roll without microphone access, then two simultaneous players. Zoom out and check that the local roll remains clear. Rapidly swap tabs, open Daily by controller and by touch, claim once, then revisit. Check mute and calibration during a roll. At the coast compare a pier, an inland street and an active performer. For each loaded score check the loop seam and the mix during conversation, while firing and after respawn. Confirm that switching Music OFF leaves wind and action cues independently adjustable.
