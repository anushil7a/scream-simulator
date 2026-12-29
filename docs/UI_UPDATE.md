# Scream Beam Simulator · Interface update

December 29 · Local build `4fff23c050fb`. Compare with soundtrack baseline `05f7c8fbc017`. Open a copy of each [rehearsal](../rehearsal/README.md) separately in Studio. Both worlds have zero place and universe IDs, temporary progress and no real checkout or travel. The [manifest](../rehearsal/pair.json) identifies the exact pair.

## What changed

1. **Jump has its own space** — Auto places Cast, Sprint and Dodge beside or above the native Jump button. Players can also pick a side or stacked arrangement. At 819 × 1179, Cast used to cover 120 × 44 pixels of Jump. All three overlaps measured zero in the new layout.

2. **The speaker stays in view** — The first shot gets a directional cue. The objective folds when it would hide the speaker and returns after contact or Skip. The ring is still a target the player has to aim at.

3. **One clear dodge instruction** — A short command, hazard shape, boss health and countdown get priority during the windup. Secondary shortcuts return after impact. The fan matches Aurelia’s three rays.

4. **Start with a playable quest** — The training card puts Guide to Rookie first. On the portrait phone, the first action moved from 544 to 8 pixels down the list. Status, progress and rewards sit together. Credit details expand on demand.

5. **Pick a pin and go** — Training, Bosses, Activities and Travel filter the map. Pins and rows share one selection and one Guide action. All seven boss choices fit the portrait view, including Conductor’s reward requirement.

6. **Choose Hold or Mic up front** — The cast shortcut opens Input. Switch between Hold and microphone, check availability and find calibration without scrolling past audio. Choosing a mode does not arm the mic.

7. **More room on short screens** — Back, section title, scroll cue and Close replace the permanent tab strip when space runs short. The six home tiles still open the same sections.

8. **Look, sound and power** — The collection names the next tier and separates how a beam looks, what it sounds like and its power. Guide leads to the speaker when a three-second demo is unavailable.

9. **Compare stance reach** — Standard, Focus and Sweep share a scale, with single and grouped targets. At full input with base gear, level-one reach is 30, 37.2 and 22.8 studs respectively. The core shows contact width.

10. **One running hit total** — Confirmed hits accumulate at the target. A separate contact cue and a release summary keep the center clear. Live Combat Stats remain optional.

11. **Invite or form a party** — The social panel separates inviting a friend to the experience from forming a Boss Party. Review a rally before choosing Follow or Ready, and see nearby players and party health.

12. **Mastery points the way** — Seven illustrated medals show requirements and progress. Locked, Attempt and Earned distinguish eligibility from credit. Start a guide from the card and see the counter reminder on arrival.

13. **Duels & Travel** — The Hall names the same destination on the home screen and inside the menu. The duel action explains the current blocker, shows match status and keeps travel separate. Both players still have to agree.

14. **Buttons react to progress** — Home captions follow the current unlock, stance and quest. Focus, request, success and error have distinct responses. Reward accents follow confirmation. Menu audio and reduced motion are respected.

15. **Read it from the couch** — Input, Audio, HUD and Access have separate pages. Choose larger text, fitted panel scale, contrast and panel opacity. Controller prompts pair glyphs with action names and outline the focused control.

## Verification and limits

- `..\Build.cmd --quiet` and `..\Verify.cmd --quiet` passed. The final report `verification-17121-28514.json` recorded 392 commands, 144 production Luau compilations, 30 pure or synthetic suites and 190 mocked suites. All 31 offline Lune suites passed against the source fingerprint in the paired manifest. These suites overlap in scope.

- On `180fbc4b3f22`, Studio's 819 × 1179 tablet showed zero intersection with native Jump for Cast, Sprint and Dodge. The original intersections were 120 × 44, 108 × 44 and 4 × 44 pixels. The same zero-intersection result held at 1179 × 819, 374 × 666 and 666 × 374. On the portrait phone the quest list viewport grew from 312 to 528 pixels.
- On the same build a separate disposable server probe staged a level 10 player, restored health between attacks and triggered aggro. All 21 variants across seven bosses created markers, matched their impact serial, dealt damage and removed their warnings. Phone captures sampled four warnings. Counts establish server behavior, not the visibility of every variant. The simultaneous timer and warning case has layout tests only.
- A clean copy of `180fbc4b3f22` separately registered five speaker ticks and reduced Metronome from 265 to 239 HP with the normal Hold input. Studio automation positioned the character and camera for the boss. Neither run used Test Beam or human voice.
- The final adjustment after those checks was to tab spacing at increased text sizes. In `4fff23c050fb`, desktop and the Studio Xbox preset both measured 7 pixels from every visible Hall tab icon to its caption. All five labels fit. The controller view hid the Duels & Travel icon, showed the focus border and displayed controller glyphs. The phone showed an explicit mic requirement in both orientations. A fresh Overworld copy confirmed the 8-pixel tablet gap, first quest action at 8 pixels, selected boss after rotation, five speaker ticks and the same 26 damage via Hold. A short-lived speaker confirmation can temporarily occupy the title space when a compact menu is opened immediately after the hit. Back and Close remain available.
- Independent reviews covered phone quest and map actions, mastery details, sampled combat warnings, damage readout and Hall screens. The review caught a clipped counter reminder, conflicting warning shapes, a timed objective collision and a controller icon collision. The updated views and focused checks passed re-review. Offline cue comparisons are separate from a live multiplayer mix.

## Human playtest when ready

1. Start fresh without voice. Find the speaker, hold **E** on the ring, follow Rookie and reach a boss from the map without coaching. Rotate a real phone mid-guide and try moving, jumping and firing together.
2. With authorized voice access, verify the mic stays off until deliberately armed. Switch modes during a cast, reconnect, mute Roblox and check the messages. Try the beam demo near and far from the speaker.
3. With two people, distinguish friend invite from party join. Decline a rally without losing a guide, follow one, ready up and confirm damage credit. Separately test two-way duel consent in the Hall.
4. Use a physical controller at the largest text setting. Traverse and exit every section, then switch to touch. Check focus recovery, reduced motion, muted feedback and the mix under combat load. Check readability during a timed quest with several beams crossing a boss warning.

Keep hosted saves, real invitations, paid transactions and publication outside this local run.
