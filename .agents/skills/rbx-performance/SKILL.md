---
name: rbx-performance
description: Profile and optimize Roblox rendering, scripts, memory, network and asset performance.
---

# performance

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Measure baseline in representative scenes with fixed workload, device, quality, player count and duration. Profile frame time, memory, draw/particle cost, script spikes and replication; fix measured bottlenecks via pooling, culling, batching, cheaper collision or bounded updates without losing core readability.

## Acceptance evidence
Repeat equivalent benchmark after change, test long sessions and load/unload, verify no gameplay regression. Report actual metrics, device and scope; emulator not physical hardware.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
