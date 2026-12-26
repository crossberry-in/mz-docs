# Migration guide

User-facing version: [content/migration.md](content/migration.md) (rendered at [/docs/migration/](https://mozhi-doc.mozhicb.workers.dev/docs/migration/)). This file is the contributor-level summary.

## Guarantees that hold across releases

- **MZX format backward compatibility** — containers built by older releases load in newer toolchains of the same profile; format/ABI versions are recorded in every artifact and are inspectable (`mz inspect`).
- **Stable error-code families** (`SRC`, `TYP`, `IMP`, `BLD`, `RT`, `MEM`, `ABI`, `IO`, `USG`) — tooling keyed on codes keeps working.
- **Installer stability** — the same one-line command upgrades; `--uninstall` works offline; a failed upgrade restores the previous binary (verified by e2e test).
- **No silent behavior changes** — command behavior changes require release-notes language and, when breaking, a migration path documented here and on the site.

## When a change needs a migration section

A change needs migration documentation when any of the following shifts:

1. a command's flags, outputs or exit codes;
2. an artifact format or its minimum runtime/ABI;
3. a profile's supported language subset;
4. an install or package layout (scopes, directories, lock files);
5. a documented performance characteristic (claims must be re-measured, not assumed).

The migration section states: what changed, how to detect the old state, the exact commands to move forward, and how to verify the result. Anything less detectable than `mz --version` output is documented in the release notes instead.

## For agents and automation

- Read the [agent policy](https://mozhi-doc.mozhicb.workers.dev/docs/agent-policy/) first; it forbids silent behavior changes and requires a completion report.
- After any toolchain change, re-run the five verification commands listed on the site's migration page (`mz --version`, `mz help`, `mz verify`, `mz pkg verify`, `mz check`) and record the results.
- Never paper over a breaking change with documentation-only fixes — if the release notes do not announce it, the change is not done.

## Current state (verified)

- 3.19.x → 3.20.0: no breaking changes recorded; MZX stays backward-compatible; the bytecode VM and interpreter profile are unchanged; the experimental native profile gains the optimizer levels (`--opt O0..O3` on the Mozhi-written backend path).
- Installer-delivered binaries: v3.18.0 line until a newer binary release is published; pin with `--version` when repeatability matters.
