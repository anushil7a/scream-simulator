---
name: rbx-data-management
description: Implement Roblox profiles, DataStores, migrations, session leases and save recovery.
---

# data management

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Inspect schemas, lease ownership and rollback policy. Use bounded retries, conflict-safe writes, schema versions, idempotent reward/receipt handling and safe defaults; never write real profiles in local tests. Preserve legacy data and test-baseline separation.

## Acceptance evidence
Test failed loads/saves, stale leases, concurrent sessions, migration, shutdown, rejoin, travel, rollback and duplicate rewards with isolated fixtures. Never claim mock success proves real saves.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
