---
title: Native toolchain
description: Understand the experimental native execution pipeline — profiles, stdin, MZX compatibility and current limits.
section: Development
icon: terminal
order: 9
---
The native toolchain is experimental. Its verified baseline supports scalar source through the compiler, MIR, verifier, and native execution pipeline; the v3.20.0 release added the optimizer evolution described in the [compiler guide](/docs/compiler/). Unsupported constructs should fail clearly rather than silently falling back to another engine.

## The compilation pipeline

Source passes through parsing and semantic analysis into typed MIR, then verification, optimizer passes and native lowering. The exact passes and levels (O0–O3) are documented in the [compiler guide](/docs/compiler/); the verified end-to-end package workflow is:

```bash
mz build app.mz --format mzx --mode portable -o app.mzx
mz inspect app.mzx
mz verify app.mzx
mz app.mzx
mz build app.mzx --format bin --mode native -o app
./app
```

These commands belong to the experimental MIR toolchain. A released interpreter binary may expose a different command surface — run `mz --help` on your binary, and see the [command reference](/docs/mz-commands/) and the [platform overview](/docs/platform-overview/) for the profile boundaries.

## Source from stdin

Use `-` to read a program from standard input:

```bash
cat program.mz | mz -
mz - < program.mz
mz check - < program.mz
mz build - -o program.mzx < program.mz
```

## Safety limits

The stdin implementation validates UTF-8 and applies a shared **1 MiB source limit**. `-` bypasses project configuration; it is a source channel, not a filename or an MZX detector. Platform support must be backed by execution evidence — check the release notes of the binary you installed before assuming ARM64 (or any platform) behavior, and see [releases](/docs/releases/) for how binary releases are tracked.

## MZX compatibility

MZX artifacts carry their profile, minimum runtime and integrity scheme; `mz inspect` and `mz verify` read them without executing anything. A serialized artifact built by one toolchain is not automatically compatible with another — check the format and ABI requirements before running it, and keep the [package manager](/docs/package-manager/) and [MZX build](/docs/mzx-build/) guides' rules in mind for library artifacts.

## Unsupported features

Dynamic strings, general arrays, objects, null, imports, exceptions, filesystem APIs, subprocesses, HTTP, and JSON are not established native-profile capabilities — the scalar MIR verifier rejects them (for example, `"sum=" + sum` fails with `MIR001`, and the array/allocation benchmark workloads are recorded as unsupported rather than timed). Review the [roadmap](/docs/roadmap/) and the honest boundary list in the [compiler guide](/docs/compiler/) before building on those features.
