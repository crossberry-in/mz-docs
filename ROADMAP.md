# Roadmap

The user-facing roadmap lives on the site: [content/roadmap.md](content/roadmap.md) (rendered at [/docs/roadmap/](https://mozhi-doc.mozhicb.workers.dev/docs/roadmap/)). This file is the repository-level summary for contributors and agents.

## Where the project is (verified)

- Newest documented **source release: 3.20.0** (2026-12-26) — native backend optimizer evolution: O1/O2/O3 passes, register-allocator refinements, exact 64-bit constants, verification suite, measured medians (arithmetic 2.74x, LCG 2.40x, calls 1.61x at 100M iterations, committed JSON as source of truth).
- Newest **binary release: v3.18.0** — the assets the installer resolves today; v3.20.0 is a source + report release until platform binaries are published.
- The bytecode VM (`mozhi-fast`) and the interpreter profile were intentionally untouched by 3.20.0.

## Proposed directions (not implemented)

| Area | Proposed directions |
| --- | --- |
| Compiler evolution | full self-hosting compiler; pure-Mozhi compiler components beyond the backend; advanced optimizer passes; improved register allocation; better instruction selection; additional CPU architectures; native backend improvements; incremental compilation; parallel compilation |
| Runtime evolution | improved memory management; advanced array support; efficient allocation; runtime profiling; improved recursion; better execution performance |
| Package ecosystem | multi-package repositories; independent `.mzx` artifacts; package versioning; private registries; registry APIs; dependency resolution; package security verification; reusable standard libraries |
| Developer ecosystem | `mz dev` improvements; improved compiler diagnostics; language server integration; debugging support; editor integrations; terminal UI framework; build automation; documentation tooling |
| Interoperability | FFI targets; HTTP libraries; model import; Parquet support; Thrift support; additional data formats |

These are proposed development directions. No item is an available feature, and no item enters user documentation until a published release verifies it — the acceptance bar on the site's roadmap page (frontend, MIR, verifier, backend, runtime, diagnostics, documentation, tests all agree) is the gate.

## Standing priorities

1. Dynamic strings, arrays, objects, and null on the native profile (the recorded "what comes next" list).
2. Closing the remaining native-vs-C gaps with proven-safe optimizations (e.g. magic-number division for the LCG remainder path).
3. Platform-binary releases catching up with source releases so the installer delivers current toolchains.
4. Keeping documentation, changelog and release notes synchronized with what actually ships.
