# Release guide

This document describes the verified release process for Mozhi — who produces which artifact, in what order, and what must be checked before publication. The authoritative records are the committed workflows: `.github/workflows/release.yml` in `crossberry-in/mozhi` (binary distribution) and the release/publish workflows in this repository.

## Channel map

| Channel | Repo | Producer | Contents |
| --- | --- | --- | --- |
| Source release `vX.Y.Z` | `crossberry-in/mozhi` | maintainer tag + GitHub release | tagged source state, release notes, report PDF |
| Binary release `vX.Y.Z[-suffix]` | `crossberry-in/mz-docs` | mozhi `release.yml` (`workflow_dispatch`, component `binaries`) | `mozhi-interpreter-*` platform binaries, TUI builds, `checksums-sha256.txt`; suffix builds are prereleases and require explicit installer pins |
| Report release `report-X.Y.Z` | `crossberry-in/mz-docs` | report publication step | the verification/benchmark report PDF |
| WASM SDK `vX.Y.Z` | `crossberry-in/mozhi-wasm` (+ npm) | WASM release pipeline | browser/Node runtime, glue, checksums |

The channels advance independently. The installer resolves the newest mz-docs release that carries the requesting platform's exact asset — report-only releases are skipped by design.

## The release sequence

1. **Version preparation** — the release note is drafted from the changelog; stable binaries use `vX.Y.Z`, while experimental binaries may use `vX.Y.Z-suffix` (for example `v3.20.0-mzregistry1`). `wasm-v*` tags are a separate channel.
2. **Tests** — the committed suites run first: `tests/native_evolution_test.py` (differential/property/boundary), interpreter suites, selfhost parity, and the documentation site suite (`npm test`) when docs change.
3. **Build** — binaries are built by the committed pipeline (Zig cross-compile per target, the Rust compiler statically linked for Linux targets; macOS/Windows remain their recorded configurations).
4. **Artifact verification** — each built binary is smoke-tested (`mz --version`, program execution) before it can be uploaded; unsupported platforms are never faked.
5. **Checksums** — `checksums-sha256.txt` is generated from exactly the uploaded assets, after any post-processing (URL rewriting, packaging), so the manifest always describes the served bytes.
6. **Git tag** — the tag names the source state; the binary release reuses the same version on the distribution repo.
7. **GitHub release** — release notes carry: what changed, what was verified, exact benchmark medians with the verification chain, known limitations. **No performance claim without a committed benchmark artifact.**
8. **Release assets** — platform binaries + TUI + checksums for binary releases; the PDF for report releases.
9. **Installer compatibility** — the default resolver requires a published, non-draft, non-prerelease stable release with the exact platform asset and checksum manifest. Experimental suffix releases are deliberately excluded from automatic stable resolution and can be installed only through an explicit `--version` pin; the same asset and checksum checks still apply.
10. **Documentation publication** — the docs site rebuilds on push to `main` (deploy workflow) and picks up new release references; the site never hardcodes a binary version that the installer does not actually resolve.

## Verification checklist (before announcing)

- [ ] `mz --version` on an installed binary matches the release intent.
- [ ] The checksum manifest covers every asset of that release and no others.
- [ ] The installer e2e tests pass (`npm test` in mz-docs).
- [ ] jsDelivr/CDN URLs referenced by docs answer 200 and their SHA-256 matches the manifest.
- [ ] The release notes contain only verified numbers, and every number points at a committed artifact.
- [ ] Documentation pages affected by the release are updated in the same push.

## What this repository must never do

- Never create placeholder or fake download URLs.
- Never claim platform compatibility without a verified asset in a published release.
- Never bypass checksum verification in the installer, tests or docs.
- Never publish a release whose notes assert unverified performance or features.

See also: [CHANGELOG.md](CHANGELOG.md) (release summaries), [MIGRATION.md](MIGRATION.md) (upgrade path), and the site's [releases](https://mozhi-doc.mozhicb.workers.dev/docs/releases/) guide (channel semantics for users).
