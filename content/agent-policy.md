---
title: Agent development policy
description: The binding rules for AI coding agents working on Mozhi — audit first, preserve structure, verify everything, report honestly.
section: Development
icon: sparkles
order: 28
---

AI coding agents (and human contributors following an agent workflow) change Mozhi under the same constraints as any other contributor, plus a few binding rules that exist because agents fail differently than humans do. This page is the policy; the [development guide](/docs/development/) is the workflow it refers to.

## Before changing anything

An agent working on Mozhi must:

1. **Read the documentation before modifying code** — the [compiler guide](/docs/compiler/), [native toolchain](/docs/native-toolchain/), [command reference](/docs/mz-commands/) and [package manager](/docs/package-manager/) describe verified behavior; contradictions with reality are audit findings, not license to improvise.
2. **Audit the existing implementation** — inspect the repositories, the current branch, the remote state and the actual release before the first change.
3. **Understand the current architecture** — MIR, optimizer levels, backend, MZX format, selfhost components and the profile boundaries.
4. **Preserve the existing repository structure** — no reorganization, no framework replacement, no deletion of existing documentation to simplify work.
5. **Avoid unnecessary rewrites** — incremental, measured, correctness-preserving changes only.
6. **Reuse existing functionality** — search for an existing pass, command or library before adding one.

## While changing things

7. **Prefer Mozhi `.mz`** for new core functionality wherever feasible; the native backend (`native/*.mz`) and the selfhost frontend prove the pattern.
8. **Create reusable `.mz` packages** for reusable features so they stay toolchain-independent.
9. **Build and verify `.mzx` packages** (`mz pkg build` → `mz pkg verify`) when touching the package surface.
10. **Use Rust/C/C++ only when necessary** — for external packages or temporary build tooling, not for replacing verified Mozhi components.
11. **Move core/runtime functionality toward Mozhi itself when feasible** — staged self-hosting is the accepted direction (see the [roadmap](/docs/roadmap/)).
12. **Add regression tests** alongside every fix; differential and boundary tests for optimizer and numeric work.
13. **Update documentation with every user-facing change** — a feature without a documentation update is not done.
14. **Never report unverified success** — a command you did not run, a test you did not execute, and a URL you did not fetch are not results.
15. **Never fabricate test results** — committed benchmark JSON and executed test output are the only accepted evidence; where the spec's expectations and the measured data disagree, the data wins and the discrepancy is reported.
16. **Never expose secrets** — tokens from the environment, chat history or previous sessions must not be printed, committed or embedded in workflows; secrets belong in repository settings.

## Preserved invariants

These are never negotiable, regardless of the task:

- the MZX format stays backward-compatible;
- existing public APIs and command behavior are preserved (breaking changes require explicit justification and a [migration](/docs/migration/) path);
- verification failure means **no executable artifact is emitted** (fail-closed);
- optimization claims require committed benchmark evidence;
- planned features are never documented as implemented.

## Required completion report

Every agent task ends with a report containing all of the following — "not applicable" is an acceptable value, silence is not:

| Field | Meaning |
| --- | --- |
| Files inspected | What was read during the audit (directories count as inspection only if actually opened) |
| Files changed | The complete change set, including tests and docs |
| Features implemented | What new behavior now exists |
| Tests executed | The exact commands run |
| Tests passed / failed | Counts and, for failures, the failing assertions |
| Known limitations | What the change does not do |
| Documentation updated | Pages or root guides touched |
| Git commits | Hashes and messages |
| Release status | Whether anything was tagged/published, and why or why not |

## Reviewing agent work

A completion report is checkable by construction: every claimed command has a reproducible invocation, every claimed number points at a committed artifact, and every changed page builds (`npm test` / `npm run build` on the docs side). Reports that cannot be checked are returned to the agent — see the [change sequence](/docs/development/#the-change-sequence) for the expected order of operations.
