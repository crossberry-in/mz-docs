---
title: Roadmap
description: Where we are, and where we’re heading.
section: Resources
icon: route
order: 16
---
The latest documented Mozhi source release is **3.20.0** — the native backend optimizer evolution (see the [release map](/docs/releases/)). The native capability details below describe the recorded experimental baseline; they are not a full verified feature inventory for 3.20.0, and nothing on this page is a new release announcement. Check the [official releases](/docs/releases/) for changes after the recorded baselines, and the [compiler](/docs/compiler/) and [benchmarks](/docs/benchmarks/) guides for what 3.20.0 actually verified.

## Release cadence, recorded

The distribution side moved quickly across the 3.16.0 cycle — eight recorded releases in seven days, each with its own release notes:

![Release timeline from 3.13.0 to 3.16.0: public distribution, native backend, version unification, packages and MZX libraries, package repair, one-command builds, platform installs, MZX ABI v2](/images/release-timeline.svg)

The official release notes are the authoritative record; the sections below describe what each cycle set out to do.

## Current baseline

| Area | Recorded status |
| --- | --- |
| Native scalar compiler pipeline | Experimental implementation; v3.20.0 adds the optimizer evolution (O1–O3 passes, register-allocator refinements, exact 64-bit constants) — see the [compiler guide](/docs/compiler/) |
| Number, Bool, literal String | Limited implementation |
| Numeric functions | Limited implementation |
| Stdin source, checking, and build | Implemented |
| UTF-8 validation and 1 MiB limit | Implemented for stdin |
| ARM64 stdin execution | Verification pending |

## The 3.14.0 cycle

Three workstreams target the 3.14.0 release. Everything marked PLANNED is design work, not an available feature.

### Package manager and MZX library system — M1+M2 shipped in 3.14.0

A universal package layer around the existing module system and MZX 2.0 toolchain. Milestones M1 (package infrastructure) and M2 (source imports) shipped in 3.14.0, including the install scope model (`mz i <source>` for project-local `.pkg/` installs, `mz i -g` for global `~/.mozhi/packages` installs) and the auto-written `pkg.json` registries; see [package manager](/docs/package-manager/) for the full design and the honest boundary list.

| Workstream | Scope | Status |
| --- | --- | --- |
| Git installation | `mz i github:user/package`, tags, branches, commits, HTTPS URLs, local paths | Shipped in 3.14.0 |
| Install scopes + pkg.json | `<cwd>/.pkg/` local installs, `-g` global installs, auto-written `pkg.json` version registries | Shipped in 3.14.0 |
| Manifest and lock file | `mozhi.toml` package manifests and deterministic `mozhi.lock` resolution | Shipped in 3.14.0 |
| Package imports | `import pkg`, `import pkg as alias`, `from pkg import fn`, `pub fn` visibility | Shipped in 3.14.0 |
| Dependency engine | Recursive resolution, cycle detection, deduplication, conflict errors | Shipped in 3.14.0 |
| MZX libraries | `mz pkg build --format mzx` single-command builds (c/cpp/rust/go/build_command), binary-only installs of verified MZXL containers, `import` binding through ABI v1 | Shipped in 3.15.0; per-platform `[release.platforms]` artifacts + arm64 release leg in 3.15.1 |
| Portable builds | Executable MZX that bundles every dependency module for offline use | Planned |

### Graphics engine — PLANNED

The adopted specification phases target 3.14.0 through 3.16.0. Nothing described below is implemented; no graphics builtin is advertised before it runs in a published CLI.

| Phase | Scope | Target |
| --- | --- | --- |
| Phase 0 | Frame-sink host interface and scaffolding, no behavior change | 3.14.0-alpha.1 |
| Phase 1 | Terminal canvas, ASCII/Unicode block rendering, basic colors | 3.14.0-alpha.2 |
| Phase 2 | Truecolor/HEX, gradients, primitives, math helpers | 3.14.0-beta.1 |
| Phase 3 | Pixel Art Engine, Icon Creator, MZPIX/MZART/MZICON, PNG/BMP export | 3.14.0 |
| Phase 4 | Sprite engine and animation engine, GIF export | 3.15.0-alpha.1 |
| Phase 5 | CLI animation components, interactive editor, SVG | 3.15.0 |
| Phase 6 | Conversion pipelines and remaining exports | 3.16.0-alpha.1 |
| Phase 7 | Performance, ARM64, security hardening, documentation completion | 3.16.0 |

Explicit non-claims: no JPEG support, no Windows/macOS graphics support today, and no interactive editor before Phase 5.

### Error intelligence — in tree, targeting 3.14.0

The unified diagnostics engine is implemented in-tree and covered by tests: one central registry (SRC, TYP, IMP, BLD, RT, MEM, ABI, IO, USG families), per-code knowledge base, error IDs, the smart formatter, JSONL error history, `mz explain`, `mz check`, `mz doctor`, the safe auto-fix framework (`mz fix` previews only; `--apply` writes), and opt-in execution fuel (`RT002`). The per-code reference pages are live under [errors](/docs/errors/). LSP surfacing of unified codes is planned for 3.15.0.

## The 3.20.0 cycle — native backend optimizer evolution (verified, shipped)

3.20.0 is an incremental, measured, correctness-preserving evolution of the Mozhi-written native backend — no rewrite, no format change, no public-API change:

| Workstream | Shipped in 3.20.0 | Evidence |
| --- | --- | --- |
| O1 local passes | copy propagation, CSE (version-counter equivalence), dead store elimination with real slot liveness | build-summary counters; differential suite |
| O2 global passes | global constant propagation (must-analysis, holder-slot tracking), constant-branch threading | same |
| O3 loop passes | LICM preheader hoisting; conservative counted-loop unrolling (×4 + exact remainder loop) | same |
| Register allocator | instruction-granular live intervals, use-count-weighted spill selection, LIFO free list | spill counters per workload ([benchmarks](/docs/benchmarks/)) |
| Exact 64-bit constants | runtime `string()`/`int()` truncation fixed; backend exact rendering; NAT005 refusal for non-exact constants | boundary tests (`2^31`, `2^32`, `2^53`) |
| Verification | 33-check differential/property/boundary suite, fail-closed MIR verifier, build determinism, ARM64 lane checks | `tests/native_evolution_test.py` |

Measured medians (100M iterations, O3): arithmetic **2.74x**, LCG **2.40x**, calls **1.61x** over the pre-evolution backend, with spills reduced on every supported workload. The bytecode VM (`mozhi-fast`) is intentionally unchanged in this cycle; array/allocation native workloads remain unsupported, and every number carries its committed JSON as the source of truth. The published summary is the [`mozhi-3.20-release-report.pdf`](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0).

## Future directions — PROPOSED, not implemented

Everything in this section is a proposed development direction. Nothing below is an available feature, and no item becomes real until a published release verifies it (see the acceptance bar below).

| Area | Proposed directions |
| --- | --- |
| Compiler evolution | full self-hosting compiler; pure-Mozhi compiler components beyond the backend; advanced optimizer passes; improved register allocation; better instruction selection; additional CPU architectures; incremental and parallel compilation |
| Runtime evolution | improved memory management; advanced array support; efficient allocation; runtime profiling; improved recursion; better execution performance |
| Package ecosystem | multi-package repositories; independent `.mzx` artifacts; richer package versioning; private registries; registry APIs; dependency resolution improvements; package security verification; reusable standard libraries |
| Developer ecosystem | `mz dev` improvements; better compiler diagnostics; language-server integration; debugging support; editor integrations; terminal UI framework; build automation; documentation tooling |
| Interoperability | FFI targets; HTTP libraries; model import; Parquet support; Thrift support; additional data formats |

These are plans, not available features or promised delivery dates.

## What comes next

1. Dynamic strings, arrays, objects, and null.
2. Deterministic modules and structured errors.
3. Safe standard-library foundations.
4. Capability-based filesystem, networking, and process access.
5. Compiler optimization and MZX compatibility work.
6. Reproducible distribution, developer tools, and broader platform validation.

These are plans, not available features or promised delivery dates.

## The acceptance bar

A feature is implemented only when the frontend, MIR, verifier, native lowering, runtime, diagnostics, documentation, and relevant tests agree. Platform claims need execution evidence.

There should be no silent interpreter, JavaScript, Python, or external compiler fallback for unsupported native constructs.

A future enters user documentation as an available feature only when a published CLI runs its syntax.

## Release policy

The roadmap does not authorize a version bump, package publication, or release. Always consult the [official releases](/docs/releases/) for actual distributable artifacts.
