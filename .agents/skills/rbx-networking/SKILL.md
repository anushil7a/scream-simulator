---
name: rbx-networking
description: Implement Roblox multiplayer networking, remote validation, replication and latency resilience.
---

# networking

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Server owns outcomes; treat clients as untrusted intent. Use bounded rate limits, validated types/ranges, sequence or idempotency keys where needed, replication scope and lifecycle cleanup. Account for out-of-order events, streaming and remote observers.

## Acceptance evidence
Test malformed/repeated packets, stale events, latency/jitter, disconnects, respawn, late joins and cross-world transfers. Use two-client Studio and hosted only when authorized, label measured limits.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
