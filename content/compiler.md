---
title: Compiler
description: The Mozhi compilation pipeline — MIR, the optimizer levels, register allocation, native code generation and verification.
section: Development
icon: blocks
order: 25
---

Mozhi compiles a small, explicitly-typed scalar subset of the language through an intermediate representation (MIR) into native assembly. This page documents the verified v3.20.0 architecture: the pipeline, the optimizer levels, the register allocator and the verification rules that gate code emission. For the runtime-facing view — profiles, stdin, MZX compatibility — see the [native toolchain guide](/docs/native-toolchain/).

## The compilation pipeline

Every supported program follows the same path:

```
app.mz → parse → MIR (typed, versioned) → verify → optimizer passes → register allocation → instruction selection → .s assembly → cc → executable
```

- **Parse** — the frontend reads UTF-8 source (1 MiB limit on stdin) and produces the typed intermediate representation.
- **MIR** — a linear instruction list divided into blocks; the interchange format (`mz export -o out.mir.json`) is versioned (`MIR interchange v1`) so tools and the Mozhi-written backend consume the same document.
- **Verify** — the MIR verifier (`native/mir_verify.mz`) checks instruction type/signature consistency before any pass runs. A program like `"sum=" + sum` (string concatenated with an integer) is rejected with `MIR001: instruction type/signature mismatch` — unsupported constructs fail clearly instead of falling back to another engine.
- **Optimize** — the passes below, level by level.
- **Allocate and select** — linear-scan register allocation and per-target instruction selection.
- **Emit** — GNU assembly text (`.s`), then `cc` links the host executable. Compilation is deterministic: two builds of the same input at the same level produce byte-identical assembly.

Two toolchains coexist and are easy to confuse:

| Toolchain | What it is | Surface |
| --- | --- | --- |
| Interpreter profile | The released `mozhi-interpreter-*` binaries: the C++ engine with the embedded compiler for MZX builds | `run`, `build`, `dev`, `serve`, `pkg`, `check`, `doctor`, ... (see the [command reference](/docs/mz-commands/)) |
| Experimental MIR toolchain | The `mz` binary of the experimental native profile (its `--version` reads `Mozhi 3.12.0 (experimental native)` at the v3.20.0 source state) | `build --format mzx --mode portable`, `verify`, `inspect`, `--backend=mozhi\|rust`, stdin execution |

Check `mz --version` and `mz --help` on your binary before assuming either surface.

## The verified package workflow

The v3.20.0 toolchain verifies this exact sequence end to end (each command exits 0 on a supported scalar program):

```bash
mz build app.mz --format mzx --mode portable -o app.mzx   # MZX package 2.0 (scalar MIR only)
mz inspect app.mzx    # bounded, non-executable format/MIR summary
mz verify app.mzx     # validate the MZX format and MIR, without executing
mz app.mzx            # execute the package
mz build app.mzx --format bin --mode native -o app     # host Linux standalone
./app                 # run the produced executable
```

`mz inspect` reports the container profile (`mozhi-native-scalar`), the minimum runtime, the integrity scheme (`SHA256`) and the MIR shape (`functions`, `blocks`, `instructions`, `bytes`). `mz verify` re-checks the MZX runtime ABI without executing anything.

## Optimization levels

The optimization levels are implemented by the **Mozhi-written backend** — the compiler in `native/` is `.mz` source executed by the interpreter, driven as `mz build <mir.json> --target <t> --opt <level>`. Levels are cumulative:

| Level | Passes |
| --- | --- |
| `O0` | None — direct, unoptimized lowering. Unchanged by design across releases; the baseline every level is compared against. |
| `O1` | Local: constant folding, strength reduction, copy propagation, common subexpression elimination (version-counter equivalence), dead store elimination with backward slot liveness. |
| `O2` | Global: global constant propagation as a must-analysis with holder-slot tracking (exact folds, never for division/remainder), plus constant-branch threading. |
| `O3` | Loop optimizations: loop-invariant code motion (preheader hoisting, `div`/`rem` excluded) and conservative counted-loop unrolling — main body ×4 plus an exact remainder loop, correct for every entry value — iterated to a bounded fixpoint. |

Every pass reports counters (`folds`, `strength`, `copies`, `cse`, `stores`, `global`, `rewrote`, `hoisted`, `unrolled`, `dead`, `cfg`, `iters`, `rollback`) in the build summary and the JSON build artifact, so an optimization can always be traced to its effect on a specific program.

## Register allocation

The allocator is a linear-scan design with three v3.20.0 refinements:

- **Instruction-granular live intervals** — liveness is computed per instruction, not per block, so a value that dies early releases its register sooner.
- **Use-count-weighted spill selection** — when a register must be freed, the candidate whose remaining uses are fewest is spilled, not simply the one furthest from its next use.
- **LIFO free list** — freed registers are reused in reverse allocation order, improving locality.

Spill counts are reported per build (`spills N` in the summary) and recorded per workload in the [benchmark data](/docs/benchmarks/). The v3.20.0 evolution reduced spills on every supported workload (for example arithmetic 19→13, calls 27→15, fibonacci 13→6 at O3).

## Instruction selection and the ARM64 backend

Instruction selection is per-target. The verified targets are `x86_64` and `arm64`; the backend keeps them in lockstep through shared tests. v3.20.0 hardening that applies to both:

- **Exact 64-bit integer constants end to end** — runtime number formatting and backend constant rendering were fixed to be int64-exact, and the backend refuses (`NAT005`) to emit a constant it cannot render exactly. This replaced silent `%g` float text that would SIGFPE at runtime.
- **ARM64 `movz`/`movk` lane expansion** — multi-lane constants now decompose from the lowest lane up; the previous highest-lane-first expansion silently dropped lower lanes.
- **x86_64 immediates** — the imm32/`movabs` decision handles negative constants written as text correctly.

ARM64 support is verified at the assembly-text level in the current environment (the lane decomposition is checked against the exact 16-bit pattern of known constants); execution evidence on ARM64 hardware must come from the platform test pipeline, not from this documentation.

## Self-hosting progress

Self-hosting is staged, not declared. The `.mz` frontend (lexer, parser, semantic, MIR, safety, borrow/loan analysis) lives under `selfhost/frontend/`; the native backend itself is Mozhi source in `native/` (about twenty modules: MIR model, types, verifier, optimizer passes, object writer, ELF emission, assembly formatting). A dispatcher runs the same optimizer evolution chain through the `native/opt_evolution.mz` adapter, and the selfhost suites are executed alongside the native differential tests. What this buys: every optimizer change is written in the language it optimizes, and parity between the toolchain and the selfhost components is continuously testable.

## Compiler verification

The verification gates, all enforced by committed tests:

1. **MIR verification before emission** — malformed or type-inconsistent MIR is refused with a diagnostic and **no artifact is written** (fail-closed; checked by `tests/native_evolution_test.py`).
2. **Differential testing** — 25 seeded random programs executed under O0–O3 must produce byte-identical output to the interpreter; integer boundaries (`2^31`, `2^32`, `2^53-1`, `2^53+1`, negatives), nested loops and recursion are covered explicitly.
3. **Determinism** — same input, same level → byte-identical assembly.
4. **ARM64 constant checks** — the `movz`/`movk` decomposition of known constants is verified as text.
5. **Benchmark output verification** — every timed run in the benchmark harness checks program output against the interpreter or a verified C anchor before a timing is recorded.

Rule of thumb: an optimization that cannot prove equivalence (overflow, sign, float semantics, loop-exactness) must not transform the code — the backend refuses instead. See [benchmarks](/docs/benchmarks/) for how the results are measured and [releases](/docs/releases/) for where each release and its report live.
