---
name: rbx-combat
description: Implement server-authoritative Roblox beams, damage, hitboxes, cooldowns and combat feedback.
---

# combat

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Trace input → intent → server qualification → hit resolution → damage → replication. Reproduce before fixing; validate finite inputs, range, line of sight, team/zone/target rules, rate limits and lifecycle. Keep cosmetic effects separate from actual damage; preserve beam off/social voice, established cooldown and tier rules unless changed by owner.

## Acceptance evidence
Test boss/player damage, range abuse, valid/invalid targets, obstruction, cooldown, cancellation, death/respawn, bypassed remotes and simultaneous hits. Use negative controls and observer clients; synthetic voice does not prove real voice.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
