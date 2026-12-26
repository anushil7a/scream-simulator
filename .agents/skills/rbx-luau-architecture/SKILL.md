---
name: rbx-luau-architecture
description: Implement maintainable Roblox Luau modules, services, state and lifecycle management.
---

# luau architecture

Use within an owner-authorized Roblox task. Read applicable repository AGENTS.md, roadmap and existing implementation first; current owner decisions take precedence over examples below. Consult official documentation for version-sensitive APIs.

## Workflow
Inspect current project conventions, dependencies, Rojo mappings and existing tests. Prefer small composable modules with explicit contracts and types, clear ownership, bounded loops and connection cleanup; preserve API compatibility and avoid broad rewrites. Write focused tests including failure paths.

## Acceptance evidence
Run existing Luau compile/type/lint and unit/integration checks as available; test initialization ordering, repeated lifecycle, nil/malformed input and cleanup. Review actual diff and no unauthorized unrelated changes.

Report files/assets changed, actual evidence, limitations, independent review findings and next action. Do not expand scope or publish by invoking this skill.
