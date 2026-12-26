# Changelog

All notable changes to the **Mozhi documentation site** (`crossberry-in/mz-docs`) are recorded here.
The Mozhi language/toolchain changelog lives in the [`crossberry-in/mozhi` repository](https://github.com/crossberry-in/mozhi/blob/main/CHANGELOG.md) and remains the authoritative record for releases; a verified summary is kept at the bottom of this file.

The site itself does not carry release tags; entries are dated.

## [Documentation evolution] — 2026-12-26 — Mozhi v3.20.0 documentation sync

### Added

- `docs/audit/mozhi-v3.20-audit.md` — the complete documentation audit (verified against the v3.20.0 source tree, release metadata, a locally built v3.20.0 CLI, the committed benchmark JSON and live URL checks).
- New guides: `releases` (release channels, verification, resolution rules), `compiler` (pipeline, MIR, optimizer levels O0–O3, register allocation, instruction selection, ARM64 notes, self-hosting, verification), `benchmarks` (committed-JSON methodology, verified medians, unsupported workloads, timeouts, reproducibility), `development` (repository layout, builds, testing methodology, change sequence), `agent-policy` (binding rules and the completion-report format), `migration` (upgrade/profile migration checks).
- Root guides: `CHANGELOG.md`, `CONTRIBUTING.md`, `DEVELOPMENT.md`, `RELEASE.md`, `ROADMAP.md`, `MIGRATION.md`.

### Changed

- `installation.md` — upgrade, uninstall, failure-recovery and troubleshooting sections; installer verification rules; the release-boundary paragraph now states the verified 3.20.0 / v3.18.0 split.
- `native-toolchain.md` — rewritten from the recorded 3.11.0 framing to the verified v3.20.0 state with the package-2.0 workflow.
- `mz-commands.md` — new "Experimental MIR toolchain surface" section documenting the dynamically verified `--format mzx --mode portable`, `inspect`, `verify`, `--format bin --mode native` and `--backend` commands.
- `performance.md` — verified 3.20.0 native-backend results (2.74x / 2.40x / 1.61x) added next to the recorded interpreter rounds.
- `roadmap.md` — 3.20.0 cycle section (verified workstreams) and a clearly separated "PROPOSED, not implemented" future-directions table.
- `platform-overview.md`, `introduction.md`, `README.md` — release-boundary updates; `quick-start.md` — stale 3.11.0 wording removed; navigation order conflict fixed (`wasm` 13 → 20).

### Fixed

- Broken `/docs/releases/` links in `roadmap.md` (the page now exists).
- Orphaned figure `term-hello.svg` is now embedded (quick start).
- `public/install.sh` re-synced with the root installer (committed copy had drifted; production was unaffected because the build re-syncs before export, verified live).
- Installer: `MOZHI_RELEASE_BASE` is honored together with an explicit `--version` (previously documented but always fatal or ignored); `--uninstall` no longer requires release resolution or network; a failed upgrade restores the previous installation.
- Tests: installer e2e assertions aligned with the real installer messages; new tests for the release-base fail-closed path and the upgrade restore.
- CI: the "Generate health and commit activity JSON" step of `deploy-pages.yml` (failing on every run since 2026-12-25) — root causes fixed: the activity script tracked the renamed repository (`crossberry-in/mozhi-doc` → `crossberry-in/mz-docs`, verified via GitHub 301) and now sends the `MOZHI_READ_TOKEN` header the workflow already injects (unauthenticated calls rate-limited with HTTP 403). Verified locally against the live API.

### Known limitations

- `https://mzlib.vercel.app/install.sh` returns HTTP 404 — it is not an installation entry point and is not advertised as one.
- No v3.20.0 platform binaries exist yet; the installer resolves v3.18.0 binaries today.
- Array/allocation native benchmark rows are unsupported (no scalar-MIR heap model), not slow.

---

## Mozhi release notes index (summary — authoritative source: the mozhi changelog)

| Version | Date | Summary | Evidence |
| --- | --- | --- | --- |
| 3.20.0 | 2026-12-26 | Native backend optimizer evolution: O1 (copy prop, CSE, DSE), O2 (global constant propagation, branch threading), O3 (LICM, conservative ×4 unrolling), instruction-granular live intervals, use-weighted spill selection, exact 64-bit constants (runtime truncation fixes, NAT005 refusal), optimization-statistics counters; benchmarks arithmetic 2.74x / lcg 2.40x / calls 1.61x (100M, O3, verified outputs); 33-check differential/property/boundary suite; selfhost dispatcher runs the evolution chain. Bytecode VM intentionally unchanged. | [release v3.20.0](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0) · [report PDF](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0) · committed JSON |
| 3.19.2 | 2026-12-25 | WASM source package manifest version (distribution fix line). | mozhi changelog |
| 3.19.1 | 2026-12-25 | WASM SDK packaging fix: SHA256SUMS regenerated after pinned-URL rewriting on the distribution repo. | mozhi changelog |
| 3.19.0 | 2026-12-25 | WASM SDK: UMD/CommonJS entry, `Mozhi.version`, `mz.diagnostics()`, `runFile()` filesystem paths, structured panic results (`exitCode: -1`), CDN primary host pinning, build hardening, new tests. | mozhi changelog · [wasm docs](https://mozhi-doc.mozhicb.workers.dev/docs/wasm/) |
| 3.18.0 | 2026-12-16 | Live Development Ecosystem; the newest release carrying installer-delivered platform binaries (12 assets + checksums). | mz-docs release v3.18.0 |
| 3.17.0 | — | MZX package manager: native fast path + terminal UI. | mozhi changelog |

Known limitations of the current release line are listed on the site's [benchmarks](https://mozhi-doc.mozhicb.workers.dev/docs/benchmarks/) and [compiler](https://mozhi-doc.mozhicb.workers.dev/docs/compiler/) pages; breaking changes have none recorded for 3.19.x–3.20.0 (MZX stays backward-compatible; command behavior unchanged).
