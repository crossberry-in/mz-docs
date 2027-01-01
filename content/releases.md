---
title: Releases
description: Where Mozhi releases live, what each release type contains, and how to verify one.
section: Resources
icon: git
order: 21
---

Mozhi is released through several channels that advance independently. This page maps the channels, records what the current release actually contains, and shows how to verify an artifact before you trust it. The [official release notes](https://github.com/crossberry-in/mozhi/releases) are the authoritative record; this page explains the structure around them.

## Release channels

| Channel | Location | Contains |
| --- | --- | --- |
| Source releases | `crossberry-in/mozhi` GitHub releases | Tagged source state (`vX.Y.Z`), release notes, and — starting with 3.20.0 — the published PDF report |
| Binary releases | `crossberry-in/mz-docs` GitHub releases | `mozhi-interpreter-*` platform binaries, TUI builds, and a `checksums-sha256.txt` manifest; these are the assets the [installer](/docs/installation/) downloads |
| Report releases | `crossberry-in/mz-docs` (`report-X.Y.Z` tags) | The verification/benchmark report PDF for a source release |
| WASM SDK | `crossberry-in/mozhi-wasm` and npm `@crossberry/mozhi-wasm` | Browser/Node.js WebAssembly runtime, documented in the [WASM guide](/docs/wasm/) |

A single version number does not span all channels. The source release, the binary release, the report release and the npm package each carry their own version, and a release in one channel does not imply the others moved.

## The current release state

The newest documented source release is **v3.20.0** — "native backend optimizer evolution" (published 26 December 2026). It contains the optimizer work described in the [compiler guide](/docs/compiler/) and the verified results in the [benchmarks guide](/docs/benchmarks/); its published report is [`mozhi-3.20-release-report.pdf`](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0).

v3.20.0 carries **platform binaries** for Linux x86_64/ARM64 (glibc), Alpine x86_64/ARM64 (static musl), macOS Intel/Apple Silicon and Android ARM64/x86_64 (Bionic) — see the [platform matrix](/docs/installation/) for the per-platform verification level. The source release on `crossberry-in/mozhi` additionally publishes the PDF report. The installer resolves the newest release that contains your machine's exact asset. Run `mz --version` after installing to see what you actually have — the binary version and the release tag are tracked independently.

## How the installer resolves a release

1. It detects the operating system, libc (glibc or musl) and CPU architecture, and picks the exact asset name for that platform.
2. It walks the mz-docs release list newest-first and selects the first published, non-draft, non-prerelease `vX.Y.Z` release that contains that asset. Releases without platform binaries (such as `report-3.20.0`) are skipped by design.
3. It downloads the binary and `checksums-sha256.txt`, and verifies the SHA-256 digest before anything is installed. A missing checksum manifest or a mismatch aborts the install.
4. It keeps the previous binary until the new one passes its `mz --version` smoke test; a failed upgrade restores the previous installation.

You can pin a stable release with `--version vX.Y.Z`. Experimental native prereleases use an explicit full tag such as `--version v3.20.0-mzregistry1`; they are never selected by the default stable resolver. `wasm-v*` tags are rejected by the native installer. See the [installation guide](/docs/installation/) for the MZLib registry prerelease example, full option list and [troubleshooting](/docs/installation/#troubleshooting).

## Verifying a release artifact

Manual installation follows the same rules as the installer:

```sh
# download the binary and the checksum manifest for the same release
curl -fsSLO https://github.com/crossberry-in/mz-docs/releases/download/v3.20.0/mozhi-interpreter-linux-x86_64
curl -fsSLO https://github.com/crossberry-in/mz-docs/releases/download/v3.20.0/checksums-sha256.txt

# the digest of your download must match the manifest line for that exact asset
sha256sum mozhi-interpreter-linux-x86_64
grep mozhi-interpreter-linux-x86_64 checksums-sha256.txt

chmod +x mozhi-interpreter-linux-x86_64
./mozhi-interpreter-linux-x86_64 --version
```

Rules that keep this honest:

- Never mix a checksum manifest from one tag with binaries from another.
- Never execute a binary whose digest is not listed in the manifest of the same release.
- `report-*` releases carry documentation artifacts only — there is nothing executable to install from them.

## Reading the release notes

Each source release note records what changed, what was verified, and what remains open. For example, the v3.20.0 notes list the optimizer changes, the exact benchmark medians with their verification chain, the test suite that guards them, and the known gaps (magic-number division, bytecode VM untouched). When a release note and this documentation disagree, the release note wins — and please [open an issue](https://github.com/crossberry-in/mozhi-doc/issues/new) so the docs can catch up.

## Where to go next

- [Installation](/docs/installation/) — install, upgrade, uninstall and recover.
- [Compiler](/docs/compiler/) — what the optimizer evolution release actually changed.
- [Benchmarks](/docs/benchmarks/) — the verified numbers and how to reproduce them.
- [Roadmap](/docs/roadmap/) — what is planned versus what is implemented.
