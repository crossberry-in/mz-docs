---
title: Migration
description: Moving safely between Mozhi releases and execution profiles — what stays compatible and what to re-verify.
section: Resources
icon: git
order: 29
---

Mozhi evolves incrementally, and most upgrades require no action. This page lists the verified compatibility guarantees, the checks worth re-running after an upgrade, and the boundaries between profiles that people most often trip over. The release history behind each rule is in the [releases guide](/docs/releases/).

## What is guaranteed compatible

- **The MZX format stays backward-compatible.** Containers built by an older release load in newer toolchains within the same profile; the format and ABI version are recorded in every artifact (`mz inspect` prints them) and changes to the format land as new versions, not silent rewrites.
- **Package manifests and lock files** (`mozhi.toml`, `pkg.json`, `mozhi.lock`) keep their meaning across releases of the package-manager profile; a lock file produced by an older release resolves with the newer one.
- **Installer flags and install locations** are stable: the same one-line command upgrades in place, `--uninstall` keeps working offline, and the installer never breaks an existing installation on a failed upgrade (the previous binary is restored if the smoke test fails).
- **Diagnostics** — error codes (`SRC`, `TYP`, `IMP`, `BLD`, `RT`, `MEM`, `ABI`, `IO`, `USG`) are stable identifiers; see [error intelligence](/docs/errors/).

## What to re-verify after an upgrade

Upgrades change the binary, not your knowledge of it. Five commands re-establish the facts:

```sh
mz --version            # which profile and version you actually have now
mz help                 # the offline manual compiled into THIS binary
mz verify app.mzx       # still a valid container for this runtime ABI?
mz pkg verify <pkg>     # installed packages still verify?
mz check your-lib.mz    # sources still parse and check cleanly?
```

If `mz verify` reports a profile or ABI mismatch, the artifact was built by a different toolchain generation — rebuild it from source with the current toolchain (see the [compiler guide](/docs/compiler/) for the verified build flow) rather than forcing it.

## Between profiles (the common trap)

The profiles are different binaries with different surfaces; upgrading inside one profile never moves you to another:

| From → To | What carries over | What to re-check |
| --- | --- | --- |
| Interpreter → interpreter | Full-language programs, packages, web features | Command flags via `mz help`; package scopes reinstall cleanly with `mz update --all` |
| Interpreter → experimental native | Nothing automatic — the native profile supports a scalar subset | Whether your program fits the scalar MIR subset (`mz check`); strings, arrays, objects, imports are not established native capabilities |
| Native → native | MZX package-2.0 artifacts, native executables | `mz verify app.mzx`; re-run `mz build ... --format bin --mode native` if the ABI moved |
| Any → WASM | The documented fast-VM subset only (variables, arithmetic, control flow, functions, strings, arrays, JSON built-ins) | Browser host restrictions: no filesystem, subprocesses, sockets, stdin, sleep, process exit — see the [WASM guide](/docs/wasm/) |

The [platform overview](/docs/platform-overview/) is the authoritative map of these boundaries.

## Between release channels

Source releases (`v3.20.0` on the `mozhi` repository), binary releases (`v3.18.0`-style, installer-delivered), report releases (`report-*`) and the npm/WASM package advance independently. After any upgrade, trust the version the binary reports over the release you think you installed — and pin explicitly (`install.sh --version vX.Y.Z`) when repeatability matters more than freshness.

## Breaking changes and deprecations

The project's standing policy is to avoid breaking changes: old APIs are preserved, deprecations are documented before removal, and command behavior never changes silently. When a release must break something, its release notes say so explicitly and this page gains a section describing the migration path — check the notes of every release you adopt (see the [changelog](https://github.com/crossberry-in/mozhi/blob/main/CHANGELOG.md) and [roadmap](/docs/roadmap/) for what is planned next).
