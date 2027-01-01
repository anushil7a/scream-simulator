# Redesign asset inventory

Source inspection: October 2, 2026. Applies to `feature/microphone-city-redesign`, not the historical published version 32.

## Nexus tree models on the current development branch

The six plaza trees use Kay Lousberg’s `Tree_1_C_Color1`. The three pines on the east overlook use `Tree_3_C_Color1`. Both come from the owner-supplied *KayKit Forest Nature Pack 1.0 FREE*. Its included license grants CC0 use. The source OBJ SHA-256 hashes are `b9d9fa054391177a411c7705ca9ccde0012a383a6dfdc0ea6da166c2bc69fbf7` and `c66d6b71fccf6900d6b9bb1090529e70032bed312aa95600bc99ef3ae9b1e791`, respectively. [Kay Lousberg](https://kaylousberg.com/) · [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)

Blender reduced the plaza and overlook source meshes from 1,364 and 2,228 triangles to 172 and 181 respectively before the Studio bake. Each template contains one bark union, one foliage union and one trunk collider. The nine planted models use 27 parts in total. Both templates live in `staging/master-overworld/CivicTrees.rbxm`. The Overworld builder includes them in ServerScriptService. The district script plants them at varied heights and rotations. The eight feather-leaved date palms are original Roblox geometry. [Date palm reference](https://ask.ifas.ufl.edu/publication/ST439)

### Nexus and Stormbreak coastal palms

The 17 crowns share one original two-layer Studio model. Seven follow the west bridge, four stand beside the shade court and six line the harbor roads. The lower layer has seven split fronds. Five shorter, unbroken fronds form the upper layer. The trunks still determine collision, tilt and scale.

Run `tools/bake_coastal_palm.luau` once in the Edit command bar of a disposable Studio place with both IDs zero. Save only `ServerStorage.CoastalPalmCrown` as a local model. Inspect the export with `tools/inspect_import.luau` under Lune. Expect one model, two anchored unions and zero scripts. Check the pivot at the trunk collar, both layers and beam clearance in the rebuilt Overworld with `staging/master-overworld/check_civic_trees.luau`.

The reviewed `staging/master-overworld/CoastalPalmCrown.rbxm` is 58,263 bytes, SHA-256 `c34e44fdba004f293c1ce130966151d0c2660bef92cb875a6830c762c22683d6`. For the previous [Kenney palms](PLAYTEST_BACKLOG.md#coastal-palms-on-the-harbor-road), see commit 7799ca9. `tools/prepare_coastal_palm.py` reproduces that older design from the supplied CC0 Nature Kit 2.1, and is unnecessary for the current bake.

### Plaza and Academy shrubs

The six circular plaza planters and four rectangular Academy beds share KayKit's CC0 `Bush_1_F_Color1.obj` from the same pack. The source SHA-256 is `95e4727b92c30eff063cabc9557ffe667599d9bea3ceb7a869d1065bec3256e9`. Four differently sized crowns form a single shrub. Blender reduced the four crowns from 576 triangles to 224 while retaining each crown's bounds. The final local template weighs 222,336 bytes, compared with 541,173 for the initial bake. Both Overworld packages embed the geometry. Each of the ten planted shrubs has four anchored visual unions with collision, touch and spatial queries disabled.

To reproduce the geometry, run the following with the owner's Forest Nature Pack ZIP and local Blender executable. Execute the generated Luau in a disposable zero-ID Studio place, then export `ServerStorage.CivicShrubs` as a local model. The committed model is `staging/master-overworld/CivicShrubs.rbxm`, SHA-256 `3af0e6dc70245359f139981dbaffae3f45441ddd670ee2c3f3c7dc11b5c5d656`. The geometry script is reproducible. Studio serialization can produce different binary identifiers on a fresh bake.

```powershell
python tools/prepare_civic_shrub.py "<path-to-Forest-Nature-Pack.zip>" "build/civic-shrub-bake.luau" --blender "<path-to-blender.exe>"
```

## Authored geometry and visuals

- `src/ServerScriptService/City.luau`: city buildings, storefronts, courtyards, roads, promenade, beach furniture, lookout, pier, soccer court, terrain water and coastal backdrop. Geometry is generated from Roblox primitives and built-in materials. No imported city mesh pack is referenced by current source.
- `src/ServerScriptService/World.luau`: resident rigs, clothing geometry, work props, vehicles and lighting. Residents use generated character geometry; variation is driven by source configuration and seeded choices.
- Resident faces use Roblox's bundled `rbxasset://textures/face.png` texture. This is a platform dependency, not an authored face or uploaded external texture.
- `src/ServerScriptService/Equipment.luau`: original micro-speaker assembled from welded primitive parts. Separate R6/R15 hand selection exists; both final avatar presentations still need physical-device review.
- `src/ServerScriptService/SoccerChallenge.luau`: personal challenge props and targets. `Residents.client.luau` supplies Nick's non-gameplay practice ball visual.
- `src/StarterPlayer/StarterPlayerScripts/ScreamEffects.luau`: generated beam ribbons, rings, strands and particles with bounded pools. These are visual effects, not uploaded audio or animation assets.
- `src/StarterPlayer/StarterPlayerScripts/Client.client.luau`: native Roblox UI, fonts, color styling and transient dodge/destruction effects.

## Animation ownership and dependencies

- `RunAnimation.client.luau` applies authored additive joint poses for player movement and combat. It relies on Roblox's normal character animation underneath. There is no custom uploaded AnimationId in current source.
- `Residents.client.luau` implements local joint animation for generated resident rigs, occupational routines, reading/resting and Nick's practice behavior. Work/action timing comes from server attributes.
- The absence of custom animation IDs avoids a missing-upload dependency; it does **not** establish finished animation quality or compatibility with every avatar. R6/R15 physical controls, blending, interruption and equipment grips remain release checks.
- Player avatars and Roblox's injected character scripts may reference platform assets at runtime. A source-only scan does not inventory each player's accessories or the platform's default animation assets.

## Current beam template textures

The standalone City build packages Starter Beam, FireBeam and Hollow Purple. The table reports cloned effects from the current renderer at levels 1, 50 and 100. It covers the central Hollow Purple example used in play.

| Family | Successful native texture requests | Distinct texture IDs |
| --- | ---: | ---: |
| Starter Beam | 25 / 25 | 16 |
| FireBeam | 53 / 53 | 19 |
| Hollow Purple | 9 / 9 | 9 |

All 44 distinct IDs also fetched when attached to temporary Decals after the main probe. Hollow Purple's named core layers fetched as `107624017803706` (CoreSpine) and `13135259077` (CoreFlow). These are local zero-ID Studio fetch results. Verify permission and reuse rights for the actual destination before release. [IDs, source hashes and local results](../tests/evidence/beam-texture-fetch-native-2026-11-30.json)

The [blank-place warning](ROADMAP.md#november-30-preserve-the-authored-timing-of-custom-gameplay-sounds) for `203785492` came from Rojo 7.7.1 preloading its notification sound as a bare ID. In Studio the bare ID failed and a Sound instance loaded successfully. [Rojo 7.8.0](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.0) fixed this. The verified 7.8.1 Studio plugin cleared the warning in a blank place and both local worlds. Reinstalling the plugin from an older CLI can bring it back.

Roblox renders a solid line while a Beam texture is invalid or loading. The game also retains a procedural spine. Fetch success leaves rendered contrast, cold-client latency and published experience permissions open. [Roblox Beam texture behavior](https://create.roblox.com/docs/reference/engine/classes/Beam#Texture)

## Audio

- November 9 owner-selected attack audio: ten external Roblox IDs are mapped to equipped tiers 10 through 100 in `AttackAudioConfig`. The [audio inventory and exact mapping](../assets/audio/README.md) records durations and playback behavior. All ten passed silent Studio preload/IsLoaded checks in a disposable local place; [evidence](../tests/evidence/attack-audio-assets-2026-11-09.json). Creator/licensing metadata, City Preview universe access, gameplay playback and human voice balance remain unverified. Runtime creates only local Sound/emitter objects from source; no downloaded model or embedded asset scripts are imported. These effects accompany live voice.
- The earlier generated WAV loop/audition and deterministic generator are retained as superseded drafts, unused by runtime. Their original-synthesis provenance and audio measurements apply only to those drafts, not the selected Roblox recordings.

- The original November 6 shoreline and stage setup has been superseded. `Ambience.client.luau` plays a single moving coastal breeze through CityAmbience. Surf 9119677305 is retired. The existing Roblox guitar loop is now the map-wide fallback in `WorldMusicConfig.luau`. `WorldMusic.client.luau` owns the only music emitter. City audio and Music have separate controls.
- [Surf Ocean Wave Impact On Zuma Beach 4 (SFX)](https://create.roblox.com/store/asset/9119677305), publisher ProSoundEffects, courtesy of Pro Sound Effects. Free Creator Store audio result; permitted use is through Roblox under applicable Creator Store/platform terms, not an assertion of unrestricted off-platform licensing. Audio-only insertion yielded a Sound with zero children. Native client preload succeeded; duration 40.224 seconds.
- [Roblox_UI_Loop_Guitar_Acoustic](https://create.roblox.com/store/asset/15675051846), publisher Roblox. Free Creator Store audio result. Same platform-use scope; no downloaded model or embedded scripts. Native client preload succeeded; duration approximately 11.971 seconds. Creator Store lookup used the verified-creator filter for both candidates.
- Temporary review Sound instances were removed. Source defines the runtime objects. Published destination asset access, human listening balance and coexistence with two-person live voice remain unverified. These sounds never activate attacks or replay recorded screams.

- `Microphone.luau` uses Roblox audio objects and analyzer readings. The Rojo project enables Audio API/default voice settings. Actual account eligibility, input permissions and two-account proximity voice behavior remain unverified release gates.
- Current `src/` contains no literal uploaded SoundId, TextureId, MeshId, AnimationId or `rbxassetid` references found by the October 2 source scan. This is scoped to repository source, not a claim about all runtime-injected assets.
- No prerecorded attack-scream pack is bundled. Live microphone audio must remain on Roblox-supported transport; do not introduce custom recording storage as an asset pipeline.

## External references and additions

- `research/BARCELONA_PLAN.md` and `research/github-review.json` record earlier design/reference and repository review work. References are not installed dependencies or ownership grants for downloadable art.
- Current generated geometry does not require a downloaded city package. Any future imported mesh, texture, sound or animation must record its source, creator/license, platform ID, ownership/access status, permitted use and script inspection here before being included in a release build.
- Game-pass and badge identifiers remain owner configuration work. They are not substitute placeholder asset IDs and should not be represented as purchasable/redeemable content until configured and tested.

## EastLava11 basalt bank study

The [Blender authoring script](../staging/master-overworld/author_caldera_bank.py) produces an editable master, a GLB, triangle data and a zero-ID Studio preview in a fresh output directory. Run its documented background command from the project root. The broader caldera remains in development.

The first [upright bank](images/caldera-study-2026-12-01/lava-basalt-bank.jpg) looked like a fence. Two lower, interrupted shelves and six rubble pieces replaced it. Terra accepted this localized shape in the [approach](images/caldera-study-2026-12-01/lava-shelves.jpg) and [oblique view](images/caldera-study-2026-12-01/lava-oblique-shelves.jpg). The GLB has eight closed meshes and 140 triangles. Studio rendered a disposable 224-wedge proxy from the visible faces. All proxy pieces were anchored with collision, touch and query disabled. The route across the bank returned seven waypoints both before and after insertion, and a character crossed to within 0.98 studs of its target. The production map does not instantiate this study. The channel still needs work on the transition between molten surface and rock.

## Release handoff

Build from source using the root README. Generated place files under `build/` are not committed assets. Before publication, verify actual experience ownership/access for any newly added asset IDs, inspect runtime dependencies, and complete the device, animation and live-audio checks in `IMPLEMENTATION_STATUS.md`.
