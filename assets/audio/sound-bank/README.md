# Original effects for Scream Beam Simulator

[Sounds](Sounds) contains 28 mono 48 kHz PCM16 WAVs. [Effects.json](Effects.json) gives the checksum, length, peak and RMS of each tested export. These are the original local renders, with no imported game recordings, music or voice. The [playable pair](../../../rehearsal/README.md) does not require the sound design tools.

* Eleven beam launch layers run from level 1 through level 100. The character's existing beam recording remains the sustained voice.
* Seven boss strikes are named for the internal boss IDs. The original warning patterns remain tied to the encounter.
* Ten action sounds cover jump, landing, sprint, dodge, board mount and stow, menu select and back, Daily confirmation and gear feedback.

For a preview at this initial checkpoint, duplicate the Overworld file as `MixLab-d934a9f526fe.rbxl`. Inspect [StudioPreview.luau](StudioPreview.luau), run it from the Command Bar in that disposable copy in Edit mode, and select the 28 WAVs. Wait for the ready message and press Play. Close the copy without saving. Temporary Studio IDs expire and must never be published.

## Optional offline authoring

The editable recipes are [motion.py](motion.py), [boss.py](boss.py) and [beam.py](beam.py). Use a scratch copy because they replace the corresponding exports. The tested Windows environment used Python 3.13, NumPy 2.5.5, Spotify Pedalboard 0.9.26 and the signed portable Surge XT 1.4.2 x64 VST3. For beam rendering only, set `SURGE_XT_VST3` to the verified inner file `Surge XT.vst3/Contents/x86_64-win/Surge XT.vst3`. Keep the official portable data layout. The synthesizer can vary slightly between renders. Use the checked-in WAVs for exact recovery. Run `python -I -B audition.py` with NumPy installed to assemble a local reel and cue list. No installation scripts, automatic uploads or credentials are included.
