---
name: rbx-qa-testing
description: Plan and execute Roblox automated and native playtests, regressions and independent review.
---

# qa testing

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Define reproduction, expected behavior, scope and evidence before tests. Use existing suite, negative controls that fail before fix, isolated fixtures, native Studio and manual checks; track Passed/Failed/Blocked/Not tested. Match comparison camera and settings. Independently inspect diff and evidence; fix material findings before approval.

## Acceptance evidence
Verify exact candidate build/hash, relevant regression, two clients and physical devices when possible. Mark synthetic, simulated, native, hosted and real voice separately; never publish fixtures or claim unrun tests.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
