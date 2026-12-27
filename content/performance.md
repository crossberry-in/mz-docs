---
title: Performance
description: What the interpreter speed rounds actually measured — workloads, numbers, and the guards that keep them honest.
section: Development
icon: activity
order: 14
---

Mozhi ships one public CLI backed by the C interpreter. Across the 3.16.0 development cycle that interpreter went through three recorded optimization rounds: identifier interning and guarded fast paths, architecture-specific assembly hot-ops, and an exact-integer `pow` path. This page documents what those rounds measured, on which workload, and how the numbers are protected against regressions. Every figure here comes from a commit-recorded measurement run, not a marketing target.

## The workload

The loop benchmark is deliberately boring: a checksum-verified `while` loop counting from 1 to 1,000,000. The checksum makes the timing honest — an optimization cannot pass the benchmark by skipping the work. The same workload scales to 10,000,000 iterations for the second measurement. Timings are 10-run means on the dev container.

![Interpreter loop optimization waterfall: baseline 104.02 ms, interning 100.50 ms, -O3 86.39 ms, guarded fast paths 56.20 ms, assembly hot-ops 55.98 ms, with CPython at about 154 ms](/images/perf-loop-1m.svg)

The stack is cumulative, so each bar shows the whole program cost at that stage:

1. **baseline (-O2)** — 104.02 ms; the shipped 3.13-era build configuration.
2. **+ identifier interning** — 100.50 ms; identifier tokens are interned process-wide, so scope-chain lookups compare canonical pointers before falling back to `strcmp`.
3. **+ -O3 default** — 86.39 ms; the Makefile default moves from -O2 to -O3.
4. **+ guarded fast paths** — 56.20 ms; fused integer assignment, inline operand reads and raw-int64 loop guards, each falling back to the generic evaluator on any deviation so semantics and diagnostics stay identical.
5. **+ fast_ops.S (assembly hot-ops)** — 55.98 ms; hand-written x86_64 and AArch64 comparison and power primitives wired behind a parity gate.

Net effect on this workload: **1.86x faster than its own baseline** — 46.2% off the wall time — and roughly **2.75x faster than CPython** running the same loop on the same machine. The compiled-C reference for the same loop is about 0.4 ms; Mozhi remains a dynamically-typed interpreter, and this page does not claim otherwise.

## Scaling the same loop to 10 million

![The 10,000,000-iteration loop: baseline 984.7 ms versus optimized 543.0 ms](/images/perf-loop-10m.svg)

At 10M iterations the baseline recorded 984.7 ms and the optimized build 543.0 ms — the ratio holds at about 1.81x, which is what you want to see: the speed-up is the loop engine getting faster, not a fixed overhead disappearing.

## What the assembly adds

The final step wires `native/fast_ops.S` into the evaluator: comparison primitives for loop guards on x86_64 and AArch64, and an exact int64 `fast_pow_ov` that replaces a libm `pow()` call on the integer `**` path — recorded at 3.2x faster than Python on the `pow_int` workload in the second round. Assembly is always guarded:

- `MZ_NO_ASM_OPS=1` (or `MOZHI_ASM=0`) builds force the portable C fallback — and the fallback build is itself tested, after a link bug in the first knob was caught and fixed.
- Overflow, negative exponents and the historical promotion window keep the documented double semantics; division by zero semantics are preserved rather than delegated to hardware traps.
- `tests/asm_ops_test.py` runs an assembly-vs-C parity grid over edge values in both backend modes, and CI executes it on both `ubuntu-24.04` and `ubuntu-24.04-arm` before any benchmark job.

## The native backend evolution (3.20.0)

A second, separately-verified measurement track covers the Mozhi-written **native backend** (the compiler described in the [compiler guide](/docs/compiler/)). The v3.20.0 optimizer evolution was measured by the committed harness with fixed seed and verified outputs; at 100,000,000 iterations (medians, O3):

| Workload | Before | After | Speedup | Spills |
| --- | ---: | ---: | ---: | --- |
| arithmetic | 769.7 ms | 280.6 ms | **2.74x** | 19 → 13 |
| lcg | 1644.3 ms | 685.0 ms | **2.40x** | 17 → 12 |
| calls | 905.3 ms | 562.6 ms | **1.61x** | 27 → 15 |

Array and allocation workloads are **unsupported** on the scalar MIR native profile (no heap model) — they are recorded as unsupported, not timed, and the bytecode VM is intentionally untouched by that release. The full methodology, cross-engine table, timeout cases and reproducibility instructions live in the [benchmarks guide](/docs/benchmarks/); the committed JSON files under `benchmarks/results/` in the source repository are the source of truth for every number, and the published summary is the [v3.20.0 release report](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0).

## Keeping the numbers honest

`make test-speed` runs a speed regression suite on every build: it verifies program output, guards the optimized/baseline ratio at no worse than 1.25, and fails if the loop exceeds 300 ms. The second and third rounds added a differential harness (`make test-fastops`) that runs the real assembly over a 61x64 grid plus `2^63` and `INT64_MIN` edge cases, and recorded `-16%` int arithmetic, `-18%` float arithmetic and `-12%` loop time against the -O2 baseline.

These measurements come from one specific container and one specific compiler. Treat them as a verified record of what changed, not a promise for your machine — run `make test-speed` locally if wall time matters to you.

## 3.20.0-alpha.1 — the interpreter performance round (experimental)

The `perf/3.20-optimizations` branch (kept as experimental pre-release [`v3.20.0-alpha.1`](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0-alpha.1) — the optimization pull request remains open and stable 3.20.0 is untouched) made three interpreter-runtime changes, all semantics-preserving:

1. **Lazy OpenSSL loading** — `libssl`/`libcrypto` are `dlopen()`ed on the first HTTPS request instead of being linked into every binary, so CLI startup no longer pays the dynamic-loader and OpenSSL init cost (~1.2 ms per invocation). HTTPS behavior is unchanged when the libraries exist and degrades to the documented no-TLS error when they do not.
2. **Single-allocation string concatenation** — string `+` performs one allocation and two exact copies instead of an allocate/format/duplicate/free chain.
3. **Immutable string returns and a faster call path** — returning a string hands over the immutable shell instead of duplicating it, and call arguments take a guarded operand-fast dispatch.

Results below are medians of 31 measured runs with 3 warm-ups from `bench/perf_suite.py` on one x86_64 container; every workload's output is verified before any timing is accepted, and raw per-run data ships with the release (`mozhi-3.20.0-alpha.1-benchmarks.json`). Four builds were measured on identical sources: 3.18.0 (commit `fec6666`), the 3.20.0 original (`v3.20.0`), the optimized branch, and 3.20.0-alpha.1.

| workload (ms, median) | 3.18.0 | 3.20.0 | 3.20.0-alpha.1 | α vs 3.20.0 |
|---|---|---|---|---|
| startup | 3.082 | 3.344 | 2.171 | −35.1% |
| int_arith (1M) | 47.987 | 48.413 | 46.571 | −3.8% |
| loop100k | 7.533 | 7.701 | 6.787 | −11.9% |
| loop1m | 46.185 | 46.322 | 45.560 | −1.6% |
| funcalls (200k) | 36.103 | 36.131 | 34.208 | −5.3% |
| strings (20k concats) | 13.265 | 13.303 | 6.716 | −49.5% |
| jsonops | 7.977 | 7.963 | 6.875 | −13.7% |
| fileio | 13.768 | 13.596 | 12.200 | −10.3% |
| pkg build | 3.606 | 3.402 | 2.173 | −36.1% |
| pkg verify | 3.409 | 3.196 | 2.052 | −35.8% |
| `mz test` (fixture) | 4.015 | 3.982 | 2.912 | −26.9% |

Peak RSS stayed flat at ~11.9 MB on the script workloads (±0.4%) and dropped 11.6% on the function-call workload (20040 → 17712 KiB). Two honest caveats: the big CLI-total wins (startup, pkg, test) include the shared startup reduction, and the per-iteration compute floor (int_arith, loop1m) barely moves — meaningful further gains need a bytecode VM, which is documented as future work rather than smuggled into a compatibility-preserving round. The same-machine reproduction found no measurable 3.18.0 → 3.20.0 regression (both within noise), consistent with the two-file interpreter diff between those releases.

