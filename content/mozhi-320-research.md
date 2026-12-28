---
title: Mozhi 3.20.0 — Architecture & Performance Research
description: Research notes for the 3.20.0 alpha and tera comparisons, compiler architecture, self-hosting progress, benchmark methodology and verified limitations.
section: Development
icon: activity
order: 27
---

This page consolidates the two reference images and the related source-level findings for Mozhi 3.20.0. It distinguishes **values transcribed from the supplied comparison image** from the independently documented **Tera benchmark report** in the Mozhi source repository. These are separate datasets and must not be blended.

> **Compatibility baseline:** v3.20.0 stable remains the pinned baseline. `v3.20.0-tera` is an experimental prerelease, not a replacement for stable. This page does not authorize upgrading the project baseline.

## 1. Alpha / Tera comparison image

![Mozhi 3.20.0 alpha.1, alpha.2 and tera benchmark comparison. Negative percentages mean faster than stable; positive percentages mean slower.](/images/mozhi-320-alpha-comparison.svg)

The chart above is a vector redraw of the supplied benchmark image. Values below are rounded percentages read from that image. The chart caption states that it compares execution-time change against 3.20.0 stable: **negative = faster; positive = slower**.

| Workload | 3.20.0-alpha.1 | 3.20.0-alpha.2 | 3.20.0-tera |
| --- | ---: | ---: | ---: |
| strings | -49% | -49% | +5% |
| startup | +5% | +3% | +63% |
| pow_int | -2% | -3% | +19% |
| recursion | ~0% | ~0% | +16% |
| int_arith | -2% | +1% | +11% |
| arrays | +3% | +1% | +9% |
| loop 10 lakh | -6% | +2% | +1% |
| funcalls | -4% | -2% | ~0% |
| float_arith | -5% | -4% | -1% |
| loop 1 crore | +2% | +5% | +8% |
| fib(30) | +2% | +3% | +2% |
| calls 20 lakh | -2% | -2% | +1% |
| float 50 lakh | -1% | -3% | +1% |

### Supplied image's measurement notes

- The image footer reports **3 warmup + 15 median repetitions**.
- It says outputs were validated and the builds were alternated during measurement.
- The recorded host is shown as **Intel Xeon 2.9 GHz, 2 vCPU, Linux x86_64**.
- The image is dated **28 Dec 2026**.
- The chart contains rounded percentages, not the raw per-run timings. It does not expose enough information to independently recompute confidence intervals or absolute runtime.

### Reading this chart carefully

- The alpha builds show a large strings improvement in this particular dataset, while most other changes are small.
- The Tera bars show notable regressions in startup, integer power and recursion in this particular dataset. This should not be interpreted as a universal Tera slowdown without matching raw data and an identical build/machine comparison.
- A percentage change near zero can be within measurement noise. The raw timing, timer resolution, repetition spread and output-validation records are needed before calling it a real regression or win.

## 2. Separate repository Tera benchmark report

The Mozhi source repository also contains [`docs/tera/BENCHMARKS_TERA.md`](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/tera/BENCHMARKS_TERA.md). That report documents a different measurement run:

- Baseline: pinned `v3.20.0` tag, clean `make -j2` build.
- Candidate: `v3.20.0-tera` feature branch at commit `1dc83dd`, clean `make -j2` build.
- Toolchain: Rust 1.85.0 embedded compiler; OpenSSL enabled.
- Host: x86_64 Linux.
- Method: 3 warmups and median of 31 repetitions per workload; stdout captured and validated; builds interleaved per repetition; sequential execution.

| Workload | Stable 3.20.0 (ms) | Tera (ms) | Reported Δ |
| --- | ---: | ---: | ---: |
| startup | 2.5 | 2.3 | -5.2% |
| int_arith | 47.5 | 47.2 | -0.5% |
| loop1m | 45.5 | 45.4 | -0.1% |
| funcalls | 35.7 | 35.5 | -0.6% |
| strings | 12.4 | 12.4 | -0.1% |
| float_arith | 74.9 | 77.3 | +3.3% |
| arrays | 15.9 | 15.3 | -4.2% |
| recursion | 5.3 | 5.3 | -1.3% |
| pow_int | 4.3 | 4.3 | ~0.0% |
| fileio | 13.2 | 13.6 | +2.4% |
| pkg_verify | 2.3 | 2.3 | +1.6% |
| pkg_build | 2.4 | 2.4 | +0.3% |

**Important discrepancy:** the supplied chart reports Tera startup +63%, strings +5%, pow_int +19%, and recursion +16%, while the repository's 31-repetition report records startup -5.2%, strings -0.1%, pow_int approximately 0%, and recursion -1.3%. These results are not directly reconcilable from the currently available evidence. The repetition counts differ (15 median samples in the image vs 31 in the report), and the screenshot does not include raw timings, exact binary hashes or full workload definitions. Keep both records visible as separate runs; do not silently replace one with the other.

The repository report says the Tera changes are package-ecosystem paths rather than interpreter hot paths, and its measured interpreter workloads are within approximately ±5% noise. Its raw medians are referenced as `mozhi-3.20.0-tera-benchmarks.json` next to the report; the JSON file was not available at the audited repository revision, so this page does not reproduce unverified raw samples.

## 3. Compiler architecture reference

![Mozhi compiler and runtime architecture, redrawn from the supplied architecture reference.](/images/mozhi-320-architecture.svg)

The architecture reference depicts several related but distinct execution and compilation paths. It is an architecture overview, not proof that every box is complete or production-ready.

### Interpreter and package path

```text
CLI / npm launcher
    ↓
C++ interpreter (C++17)
    ↓
Import resolver
    ↓
Native standard library
```

The diagram also shows a package manager and a package cache under `~/.mozhi/pkg`. The interpreter path remains distinct from the experimental native compiler toolchain.

### Mozhi-written self-host compiler path

```text
Self-host frontend (.mz)
    ↓ JSON MIR interchange
Mozhi native backend (.mz)
    ↓
Verify → optimize → select → peephole → register allocation
    ↓
Assembly emission (x86_64 / ARM64 / RISC-V)
    ↓
Host C compiler / linker
    ↓
Native executable
```

The native optimizer and backend passes are written in Mozhi and run on the supported C++ interpreter host. The source documents O0–O3 optimization levels and a verify-after-optimization fail-closed policy: invalid MIR must not be emitted.

### Rust experimental toolchain path

```text
Rust mz CLI
    ↓
Scalar frontend
    ↓
MIR + optimizer
    ↓
MZX encoder
    ↓
.mzx artifact / native ELF
```

This is a separate experimental toolchain path. Do not confuse its CLI/profile with the interpreter-profile `mozhi` commands.

## 4. Verified implementation status

The source repository's [Tera phase ledger](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/tera/PHASE_STATUS.md) and [self-host frontend README](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/selfhost/frontend/README.md) report the following:

| Area | Documented status | Notes |
| --- | --- | --- |
| Lexer | Complete in Pure Mozhi | Production token set and UTF-8-safe handling documented |
| Parser + AST | Complete in Pure Mozhi | Production grammar and differential coverage documented |
| Semantic analysis | Complete in Pure Mozhi | Scope, symbol and diagnostic checks |
| MIR lowering / verification | Complete in Pure Mozhi | Scalar profile; MIR interchange and verifier |
| Optimizer O0–O3 | Complete in Pure Mozhi | Reuses native backend passes through adapter shims |
| Reference evaluator | Complete in Pure Mozhi | Used for optimizer equivalence checks |
| MZ-Safe | Phase 1 and Phase 2 components documented complete | Differential tests against frozen Rust oracle are documented |
| Compiler driver | Implemented in Pure Mozhi | `check`, `build`, `export`, `verify`, `run`, `inspect` and native build path documented |
| Native backend | Implemented in Pure Mozhi | x86_64, ARM64 and RISC-V target modules documented |
| MZX build / verify | Implemented and tested | ABI 1/2, container integrity and platform stamps |
| Runtime / interpreter / linker fully in .mz | Not complete | C++ + Rust bootstrap substrate remains |
| Package manager fully in .mz | Not complete | Existing package manager is still part of the bootstrap substrate |
| Full self-host bootstrap | Blocked / not accepted | Substrate-free two-stage bootstrap is not yet demonstrated |
| MZLib publishing | Client flow implemented; server API gap documented | Registry publish endpoint remains missing in the phase report |

### Important scope limits

- The self-host frontend's MIR lowering is a **scalar profile**, not the entire dynamic language. The README documents unsupported constructs as `SHM001`.
- The Rust bytecode VM (`mozhi-fast`) was audited but not modified in the documented 3.20 work. The native backend is a separate path.
- The native scalar profile does not yet model heap allocation; arrays and allocation workloads may be unsupported on that native path.
- The documented runtime and linker still depend on the bootstrap substrate. A Pure Mozhi frontend and backend do not, by themselves, mean the entire compiler/runtime is self-hosted.

## 5. Native optimizer findings

The source's [Native optimization report](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/NATIVE_OPTIMIZATION.md) documents these passes in `native/opt_*.mz`:

- Copy propagation with redefinition-aware facts.
- Common-subexpression elimination with commutativity normalization and per-slot versions.
- Dead-store elimination using backward liveness and terminator reads.
- Global constant propagation as a must-analysis.
- Loop-invariant code motion restricted to provably safe, non-trapping computations.
- Counted-loop unrolling with a main loop and remainder loop.
- Instruction-granular live intervals and use-weighted spill selection.

The documented optimizer runs the MIR verifier after each pass/chain and rolls back to the last verified state on failure. O0 is intended to leave MIR unchanged.

### Recorded native backend results

The source report records these 100M-iteration results for the native backend O3 run:

| Workload | Baseline O3 | Final O3 | Speedup |
| --- | ---: | ---: | ---: |
| arithmetic | 769.7 ms | 280.6 ms | 2.74x |
| LCG | 1644.3 ms | 685.0 ms | 2.40x |
| calls | 905.3 ms | 562.6 ms | 1.61x |

These are native-backend measurements, not interpreter or VM speedups. The report's extended run records recursion, arrays and allocation limitations separately; unsupported rows must not be treated as zero-time or omitted silently.

## 6. Reproduction and verification

For the Tera interpreter comparison, the report identifies `scripts/perf_suite.py` and its 3-warmup / 31-repetition / median / output-validation method. Re-run the exact harness from the exact candidate and baseline revisions, on the same host, before making a new performance claim.

For the native optimizer report, the documented harness is `benchmarks/native_evolution.py`; the differential suite is `tests/native_evolution_test.py` (33 checks). The self-host frontend README also lists the component-level `.mz` test commands.

A responsible comparison should retain:

1. Exact source commit and binary SHA-256 for each build.
2. CPU model, architecture, core allocation, kernel and libc.
3. Full command line and workload source/hash.
4. Warmup count and every raw timing sample, not only a rounded percentage.
5. Median, spread (for example IQR), and timer resolution.
6. Per-run stdout validation and exit status.
7. Alternated/interleaved candidate order to reduce thermal and drift bias.
8. Explicitly recorded unsupported, failed and timed-out cases.

## 7. Source references

- [Mozhi source repository](https://github.com/crossberry-in/mozhi)
- [Tera benchmark report](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/tera/BENCHMARKS_TERA.md)
- [Tera phase status](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/tera/PHASE_STATUS.md)
- [Self-host frontend README](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/selfhost/frontend/README.md)
- [Native optimizer report](https://github.com/crossberry-in/mozhi/blob/8c86fb4c69e773634dd4e22bc5314864d4cdd437/docs/NATIVE_OPTIMIZATION.md)

The supplied chart and architecture reference images were provided in the documentation request on 28 Dec 2026. The SVGs in this site are redrawn versions for responsive display; the benchmark values are transcribed and explicitly labeled as screenshot-derived.
