---
title: Development guide
description: How to work on the Mozhi language, compiler, packages and tests — the verified repository layout and workflows.
section: Development
icon: compass
order: 27
---

This guide is for contributors and agents changing the Mozhi toolchain itself. It documents the verified repository layout, the build entry points, the testing methodology and the change sequence that keeps releases incremental and honest. User-facing workflow documentation lives in the [user's guide](/docs/user-guide/); packaging is covered by the [package manager](/docs/package-manager/) and [MZX build](/docs/mzx-build/) guides.

## Repository layout (verified)

The `crossberry-in/mozhi` tree separates the language core, the runtime, the tools and the self-hosting components:

| Area | Contents |
| --- | --- |
| `compiler/` | Frontend and MIR toolchain: `lexer`, `parser`, `ast`, `semantic`, `optimizer`, `codegen`, `mir` (MIR + interchange), `mzx` (container format), `frontend`, `main` (the `mz` binary), `diagnostics`, and the `backend/` experiments (`native`, `c`, `llvm`, `wasm`) |
| `interpreter/` | The C++17 engine behind the released `mozhi-interpreter-*` binaries, with its native modules (math/json/web/http/fs/db/template) and embedded compiler linkage |
| `mozhi-fast/` | The Rust bytecode VM and MZX path used by the WASM build (`wasm/`) |
| `native/` | The **Mozhi-written** native backend: MIR model, types, verifier, optimizer passes, register allocation, instruction selection, ELF/object writer — all `.mz` source |
| `selfhost/` | The staged self-hosting components (`.mz` lexer, parser, semantic, MIR, safety, borrow/loan analysis, parity tests) |
| `runtime/`, `std/`, `libs/`, `pkgs/` | Runtime engine areas, Mozhi standard-library sources, packaged libraries |
| `cli/`, `repl/`, `debugger/`, `linter/`, `formatter/`, `language-server/`, `editor/`, `cmd/mozhi-tui` | Tool surfaces (some are scaffolds; treat a placeholder directory as incomplete until its command ships) |
| `tests/`, `benchmarks/` | The committed test suites and the benchmark harness with its recorded results |
| `install.sh`-adjacent workflows | `.github/workflows/` — release, binary distribution, platform verification |

The build preference is explicit: new compiler/backend functionality is written in **Mozhi (`.mz`)** first — the native backend and selfhost frontend prove the pattern — while Rust/C/C++ remain for the existing native integrations and temporary build tooling. A new `.gitkeep`-only directory is not a feature.

## Building and running locally

The experimental MIR toolchain builds with Cargo from a tag checkout:

```sh
cargo build --release -p mozhi          # produces target/release/mz
target/release/mz --version             # e.g. "Mozhi 3.12.0 (experimental native)"
target/release/mz help                  # offline manual (no network needed)
```

The version string comes from the Cargo manifest and advances independently of release tags — never infer a release number from it (see [releases](/docs/releases/)). Release binaries for the interpreter profile are produced by the committed CI pipeline (Zig cross-compilation with the embedded compiler linked in); local full-interpreter builds follow the `interpreter/` Makefile the pipeline invokes.

For documentation work on this site, `npm test` and `npm run build` (see [contributing](/docs/contributing/)).

## Language and compiler development

The verified change surface for compiler work:

- **Frontend** — `compiler/lexer`, `parser`, `ast`, `semantic`; the selfhost `.mz` mirrors under `selfhost/frontend/` must keep parity (the parity tests are part of the suite).
- **MIR** — `compiler/mir` defines the representation and the versioned interchange; `native/mir_model.mz`, `mir_types.mz` and `mir_verify.mz` model and verify it on the backend side. A MIR document that fails verification is refused with a diagnostic and no artifact is written.
- **Optimizer** — passes live in `native/opt_*.mz` and are composed per level (O0 none; O1 local folds/CSE/DSE; O2 global constant propagation and branch threading; O3 LICM and conservative unrolling). Every pass reports counters into the build summary; see the [compiler guide](/docs/compiler/) for the level table.
- **Backend** — register allocation and instruction selection in `native/`; targets `x86_64` and `arm64`. Keep both targets in lockstep: the shared test suite checks ARM64 constant expansion as text even where no ARM64 assembler is available.
- **Verification before optimization** — an optimization that cannot prove equivalence (overflow, sign, float semantics, loop-exactness) must refuse to transform. Fail-closed beats fast.

## Package development

The verified packaging flow, from source to a verified artifact:

```sh
mz pkg create mylib            # scaffold (package-manager profile)
mz pkg build . --format mzx    # build the binary container
mz pkg verify <artifact>       # integrity check, no execution
mz pkg inspect <artifact>      # list declared exports
```

Manifests (`mozhi.toml`, `pkg.json`), scopes (project-local `.pkg/` vs `-g` global), lock files and the registry workflow are documented in the [package manager guide](/docs/package-manager/); the container format and the publishing pipeline are in the [MZX build guide](/docs/mzx-build/). Reusable language-level functionality should land as `.mz` packages so it stays toolchain-independent.

## Testing methodology

The repository distinguishes test kinds deliberately — a change should know which ones guard it:

| Kind | Where | What it proves |
| --- | --- | --- |
| Unit / integration | `tests/`, per-component suites | Command and runtime behavior of the interpreter profile |
| Differential | `tests/native_evolution_test.py` (25 seeded random programs × O0–O3) | Backend output is byte-identical to the interpreter |
| Property | the same suite (seeded random integer-subset programs) | Optimizer equivalence across generated shapes |
| Boundary | integer edges `2^31`, `2^32`, `2^53-1`, `2^53+1`, negatives; nested loops; recursion | The exact-constant and unrolling invariants |
| Fail-closed | verifier-refusal checks | Malformed input produces a diagnostic and **no artifact** |
| Regression | committed suites re-run in CI (e.g. `tests/native311_fuzz_smoke.py`) | Fixed bugs stay fixed |
| Performance | `benchmarks/native_evolution.py` (+ interpreter `make test-speed`) | Measured medians with verified outputs; committed JSON is the record |

Run the native evolution suite and the benchmark harness exactly as documented in the [benchmarks guide](/docs/benchmarks/). A test run you have not executed is not evidence — report only what you ran.

## The change sequence

Every change to the language, compiler or packages follows the same order:

1. Inspect the existing implementation before writing anything.
2. Identify the affected components and their tests.
3. Preserve existing APIs and formats — MZX stays backward-compatible, command behavior never changes silently.
4. Implement the smallest compatible change; prefer `.mz` for new core functionality.
5. Add tests (differential/property for optimizer work, boundary for numeric work).
6. Run the regression suites that cover the surface you touched.
7. Verify package compatibility (`.mzx` build + verify still pass).
8. Update the documentation pages affected.
9. Update the changelog and prepare release notes with the verified evidence.
10. Only then tag/publish through the existing release pipeline (see [releases](/docs/releases/)).

## Where to go next

- [Compiler](/docs/compiler/) — pipeline, optimizer levels, register allocation, ARM64 notes.
- [Benchmarks](/docs/benchmarks/) — methodology and the committed results.
- [Agent policy](/docs/agent-policy/) — the mandatory rules for AI coding agents.
- [Roadmap](/docs/roadmap/) — proposed directions, clearly separated from shipped features.
