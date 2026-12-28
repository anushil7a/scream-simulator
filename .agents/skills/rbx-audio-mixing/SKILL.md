---
name: rbx-audio-mixing
description: Mix, route, master and validate Roblox game audio and accessibility controls.
---

# audio mixing

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Use the vault notes “Audio authoring and mix checks” and “Roblox Creator Docs on demand”. Diagnose repeated events, attenuation, ducking and concurrency before processing source files. Compare matched captures with the existing FFmpeg tools. Use the [verified offline effects](../../../TOOL_REGISTRY.md) for source edits. Keep before and after measurements separate from listening judgments.

Inventory existing audio categories; use available runtime routing/groups, sensible gain staging, EQ, ducking and peak headroom. Preserve user volume preferences and keep voice/chat intelligible; prioritize critical gameplay cues and cap simultaneous playback.

## Acceptance evidence
Measure peaks and compare representative exploration, combat, boss and UI mixes. Test repeated abilities, two clients, muted categories, respawn and travel. Check both headphones and speakers where available.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
