---
name: rbx-ui-ux
description: Design and implement Roblox UI, HUDs, menus, responsive layouts and accessibility.
---

# ui ux

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Inventory screens and states; map player journeys and prioritize necessary information. Establish reusable tokens, text hierarchy, spacing, components, focus and animation behavior. Prototype with realistic content; use native Roblox ScreenGui/layout/constraints, safe insets, scrolling and input-specific controls rather than fixed desktop coordinates. Preserve existing state and remote contracts.

## Acceptance evidence
Test mouse, keyboard, touch and gamepad focus; short landscape and portrait, safe insets, long labels, scale/rotation, loading/empty/error/disabled states. Verify minimap with beams off, quest HUD, boss warnings, purchase states and toast occlusion. Capture matched screenshots and test actual interactions; evaluate contrast and reduced motion.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
