---
name: rbx-security
description: Review and harden Roblox remotes, exploit surfaces, purchase and tester permissions.
---

# security

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Map trust boundaries and threat model; validate all privileged decisions server-side, enforce rate and resource bounds, verify owner/tester scope and reject bypasses. Keep secrets, player data and private fixtures out of Git. Review provenance before running third-party scripts.

## Acceptance evidence
Use negative controls and abuse cases for damage, movement, currency, purchases and test tools. Verify deny-by-default outside authorized environments; document residual risk and release blockers.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
