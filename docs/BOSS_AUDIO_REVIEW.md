# Boss attack audio

## Strike emphasis and the third variant

Each of the seven bosses now has three distinct warning rhythms. The seven new styles use two to five pulses in sync with their ground marks. A missed or cancelled warning does not replay and the strike still requires a fresh server impact. Existing access, range and mute settings stay in force.

The current group volume is 3. Four concurrent voices share 0.08 before the group, with an aggregate ceiling of 0.24 or 0.06 while ducked. To make the last hit clearer, the clock and drum setups are quieter. Each fallback strike keeps its attack for the first 60 ms, then drops in pitch and gain over 180 ms. The short drum and gong excerpts still end before a second hit can play. Approved custom recordings keep their original playback envelope.

The regression test uses peaks and the strongest 50 ms windows from the earlier local Studio comparison at `49665c7f7035` to estimate the relative change. It checks a margin of at least 4 dB after adjusting for each source's gain. This estimate excludes pitch changes, camera attenuation and concurrent attacks. Listen again on the target hardware before judging the perceived balance.

## December 17 boss volume

The owner selected 8 times the original boss gain overall. Only QuietBossAttacks changed, from 0.5 to 4. Four simultaneous cues still share 0.08 before the group. The combined nominal gain is 0.32, or 0.08 while speaking or when the microphone state is unknown. Gameplay SFX off and calibration still silence attacks. Distances, timing, assets, EQ and other sound groups are unchanged.

In the disposable Overworld f4e55f557d14, all 14 loaded emitters used group volume 4. The Studio Test Beam triggered the actual local boss logic. On each boss's first ranged attack, the correct warning played in windup and the correct impact played on the confirmed serial. The first warning starts followed attack start by 34 to 83 ms and impact starts followed confirmation by 34 to 83 ms. All 14 registered nonzero engine meters. The voice-reduced setting was active, with single-cue Sound.Volume 0.02. Meter peaks do not establish final speaker output, perceived loudness or absence of clipping. Check Golem impacts and the much softer Conductor warning with voice on a phone and headphones before release.

## December 8 Studio rehearsal

A nearby player hears a spatial warning during windup and a different cue when the server confirms the attack. The Metronome uses three short taps spaced 0.34 seconds apart and a lower tock on impact. Ignis draws in with a whoosh and releases a burst of fire. If the server cancels the windup, the warning stops and the impact stays silent. The visual warnings still work with gameplay SFX off.

| Boss | Warning | Impact |
| --- | --- | --- |
| Whispering Metronome | [Dominoes Smack 6](https://create.roblox.com/store/asset/9114125864) | [Dominoes Smack 18](https://create.roblox.com/store/asset/9114126496) |
| Aurelia | [Harp Glissando (A)](https://create.roblox.com/store/asset/1840525342) | [Shield clang](https://create.roblox.com/store/asset/9119072660) |
| Golem | [Cracking rock](https://create.roblox.com/store/asset/9125869504) | [Rock Impact Large Hit Scrape 1](https://create.roblox.com/store/asset/9118617342) |
| Typhon | [Single tom strike](https://create.roblox.com/store/asset/9125514674) | [Bass Drum Various Hits 3](https://create.roblox.com/store/asset/9113343286) |
| Ignis | [Fire Whoosh 15](https://create.roblox.com/store/asset/9114446852) | [Pyro Fire Ball Burst 7](https://create.roblox.com/store/asset/9117985933) |
| Seagull Siren Captain | [Boat Horn Short Long Blasts 1](https://create.roblox.com/store/asset/9113467357) | [Saber clang](https://create.roblox.com/store/asset/9119742466) |
| Conductor | [Soft chime cluster](https://create.roblox.com/store/asset/9116394545) | [Gong Hit Resonant Trail 1](https://create.roblox.com/store/asset/9114630316) |

The defaults use published, free Roblox Creator Store assets from ProSoundEffects and APMOfficial. The project references their IDs. Its fourteen original WAV files remain available as optional overrides. An uploaded original uses its own rhythm. [Original source files](../assets/audio/bosses/README.md) · [Roblox audio asset guidance](https://create.roblox.com/docs/audio/assets)

The client preloads silent Sound instances once per distinct asset, with up to three attempts. In the disposable local place, bare URL preloads failed for three sampled IDs. All fourteen Sound instance preloads succeeded and produced nonzero engine meter readings when played separately. That test sampled the first 1.05 seconds at volume 0.015. The actual clip lengths included 0.215 seconds for the first clock tap and 1.931 seconds for Ignis's fire burst. The game limits each cue to its attack window.

A native attack exposed a second loading issue. A fresh playback Sound could miss the short onset window even after a different Sound with the same ID preloaded successfully. In two Metronome attacks the first tick was missing. One had no impact sound. In a real Ignis attack the player dropped from 240 to 205 HP and the warning never started. Check the production listener with a cold join, then a second cast, an interrupted cast and gameplay SFX OFF. Count actual playback starts on the emitter and compare them with the server phase.

Each unique ID now keeps its own loaded Sound on a local, invisible spatial anchor. The mixer moves that anchor to the attack, plays the same Sound that loaded, and stops, silences and rewinds it after use. At most fourteen emitters are retained for these defaults. A simultaneous request for the same busy asset is dropped, and teardown releases the anchors. The cold-instance regression covers both the first tick and Ignis's warning. The isolated suite exercised 125 adapter checks, 31 event checks and fifteen mutation controls.

In the rebuilt Studio Overworld, two actual Metronome kicks each played three taps and one impact on the retained Sounds. The interrupted kick played its first two taps and no impact. Gameplay SFX OFF produced no starts. Forcing the derived voice-active flag changed the tell's Sound.Volume from 0.08 to 0.02 under the same 0.5 group. A real Ignis cast started both loaded Sounds. The engine meter first registered the fire burst about 0.215 seconds into playback. These observations use Studio's playback events and meter. Listening with a real microphone, speakers or headphones in the hosted experience remains open.

The first warning playback began 50 ms after Metronome entered windup, 49 ms for Ignis, and 33 ms for the Captain. Metronome's three tap starts were spaced 350 ms and 333 ms apart. The server confirmed hits of 23, 35 and 47 HP respectively. In five separate synthetic encounters, the production listener received staged boss attributes for Aurelia, Golem, Typhon, the Captain and Conductor. Each warning and impact started on a loaded Sound and produced nonzero engine-meter output. The three combat trials used actual local boss logic with a staged player.

The mixer allows four concurrent cues within 70 studs. Gameplay SFX OFF and calibration silence them. Speaking or an unknown microphone state reduces their combined gain to one quarter. Check the clock rhythm, warning lead time and speech clarity with headphones and a physical phone in the intended private experience.

## Earlier implementation history

The following notes describe the November build and its packaged substitutes.

### November 30 Studio audio availability

All six configured packaged URLs returned `AssetFetchStatus.Failure` in one disposable Windows Studio session, and a staged Golem cue sequence allocated no emitters. The configured themes are Metronome, Golem, Ignis, Captain, and Conductor. Aurelia and Typhon each have [two original WAV sources](../assets/audio/bosses/README.md) ready for local audition. Their runtime entries and asset IDs are pending. The staging run exercised the event module separately with recording callbacks. It verified single delivery after an impact timestamp arrived, with no playback or listening claim.

Use the owner-approved asset IDs and verify access in the intended isolated Roblox experience before evaluating cue audibility and balance. The playtest should include an eligible voice listener and actual headphones or speakers.

### Themes / ownership

Fourteen original synthesized 24 kHz mono 16-bit WAVs in `assets/audio/bosses`, generated by `tools/make_boss_audio.py` (stdlib, deterministic, no recordings/downloads). Each of seven bosses has separate warning and impact sources. Metronome ticks; Golem rounded stone/bass; Ignis organ/fire; stable ID `leviathan` is **Seagull Siren Captain**, maritime horn/cutlass rather than a sea creature; Conductor harmonic bells. Alternate attack serials use modest6% pitch variation. Generation check confirms peak<=.46, |DC|<.00001 and silent endpoints, not listening quality.

Actual vault notes reviewed via reference research: Combat Sound Design and Feedback; Sound Design Pitfalls - Reused Ids Onsets and Layered Loops; sound-cue-audition. Followed distinct tell/impact, visual twins, warning priority, spectral/envelope identity instead of loudness and per-source caps. Existing beam audio/mix notes and source inspected. Authored attack timing/damage is unchanged.

### What can play now

**Original WAVs are not uploaded and cannot be shared-game SoundIds directly.** BossAudioConfig leaves custom AssetIds empty. Approved upload and destination experience permission are required to enable them. Assign each source file to matching two pattern variant cue IDs; uploaded originals use authored pitch1/1.06 rather than fallback tuning.

Fallback paths were inventoried in the official installed Studio `content/sounds` directory (November16), not guessed asset IDs:

- `volume_slider.ogg`: clock/conductor warning or bell-like placeholder.
- `action_jump_land.mp3`: clock impact.
- `action_get_up.mp3`: Golem/Captain warning placeholder.
- `impact_explosion_03.mp3`: Golem/Ignis impact.
- `action_jump.mp3`: Ignis warning placeholder.
- `impact_water.mp3`: Captain impact placeholder.

These are **generic packaged substitutes**, not the original bespoke organ/horn/bell cues. File existence is verified; decoded listening, native playback, current/mobile packaging and destination availability are **unverified**. Adapter requires PreloadAsync Success before allocating a Sound; unavailable assets stay silent. Six unique fallback paths are preloaded once each, at most3 attempts/path. No loads occur in the attack loop. No creator-store purchases, audio uploads or external action performed.

### Runtime / safety

Independent BossAttackAudio client script consumes BossAttackSerial/At plus BossAttackImpactSerial/At supplied by server actual attack resolution. Windup is the exact production state name. Initial streaming state never replays history; repeated serials deduplicate; split attribute delivery retries briefly; impact freshness is capped at 0.25 seconds. If impact confirmation arrives before the matching attack number, it can play once the number catches up within that window. Impact confirmations observed while audio is suppressed stay silent even if their timestamps arrive after re-enable. Removed/replaced source cancels its emitters; aborted tell cancels warning; polling/one-shot bounds prevent spam. Visual reduced-effects does not mute useful audio.

The current mix budget is listed above. Speaking or unknown microphone readiness reduces the gain to 25%; no-device spectators remain audible at that conservative level. Quiet/voice calibration suppresses all boss cues. These ceilings are not measured SPL or feedback prevention. Warnings replace a decorative impact when full, never another warning. Range 70, near 38 since December 12. Camera offset can still put a listener beyond the near distance. Anchors noncollidable/nontouchable/nonqueryable. One-shots expire within1.15s, mute/character loss/script teardown clean them. Original camera/microphone/voice transport remains untouched.

Existing GAMEPLAY SFX LOW/OFF now accurately labels the shared mute rather than claiming all cues pending. Its extra info distinguishes packaged boss fallbacks and pending custom gameplay cues. Local-only preference attributes change only when their values change. Existing four-cue not-ready suppression remains unchanged; boss spectator policy is separate.

### Evidence and remaining gate

- `tests/boss_audio.py`: actual adapter with fake engine validates preload success gate, unique bounded retries/misses, mute/calibration/voice duck, priority/concurrency/aggregate budgets, expiry/cancel/destroy. Actual event gate validates duplicates, split metadata, stale/join suppression and cancellation. Actual preference function validates absent mic audibility, calibration silence and change-only attributes.
- `tools/make_boss_audio.py --check`: all fourteen source files and audits reproduce.
- Local aggregate compilation is not native playback. Parent integrates Astra's server metadata and VFX; this branch alone has no metadata producer change.
- Native tests still required: all ten stage events, canceled attacks, mute/re-enable, no microphone, calibration, reduced visuals, streamed boss replacement, desktop/mobile packaged asset success and actual listening with headphones/speakers. Obtain upload approval for true bespoke originals; don't report fallback as the final themed audio.
