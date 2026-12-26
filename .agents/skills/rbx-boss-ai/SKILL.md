---
name: rbx-boss-ai
description: Build and balance enemy AI, boss attacks, telegraphs, pathfinding and counterplay.
---

# boss ai

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Define state machines for idle, acquisition, movement, telegraph, commit, recovery and disengage; server owns targets and damage. Bound path/retry work, handle unreachable targets and streaming, avoid range abuse. Make encounter patterns themed, readable and counterable.

## Acceptance evidence
Test all bosses, melee/range, line of sight, damage both directions, telegraph matching actual hit volumes, late join, target handoff, death, resets, knockback and two-player interactions.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
