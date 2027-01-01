---
name: ui-ux-development
description: "Improve Scream Beam Simulator HUD, shop, menus, prompts, input navigation, responsive layouts and accessible feedback across screen sizes."
---

# UI UX Development

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Identify the owning screen before changing bounds. Check [notice geometry](../../../src/StarterPlayer/StarterPlayerScripts/NoticeLayout.luau), [city map](../../../src/StarterPlayer/StarterPlayerScripts/CityMap.luau) or [shop](../../../src/StarterPlayer/StarterPlayerScripts/ShopUI.luau) as relevant. Keep a consistent inset space and avoid covering the reticle, boss bar, movement controls or voice status.

Prioritize the next action. Pair color and audio with text or shape. Check long names, larger text, disabled and pending actions, controller focus return, keyboard cancellation and touch reach. Preserve state when changing input type or rotating a screen.

Capture narrow portrait and landscape, tablet, desktop and console layouts with notices and combat active. Exercise real navigation and distinguish layout emulation from device testing.
