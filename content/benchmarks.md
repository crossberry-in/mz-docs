---
title: Benchmarks
description: The verified native backend measurements — workloads, medians, spill counts, unsupported cases and how to reproduce every number.
section: Development
icon: activity
order: 26
---

Every performance number on this page comes from a commit-recorded measurement run in the `crossberry-in/mozhi` repository — `benchmarks/results/native-evolution-*/report.json` and `report.md` — produced by the committed harness `benchmarks/native_evolution.py` with a fixed seed. Nothing here is a marketing target, and no number on this page was computed by hand: the tables below are the committed JSON medians.

## What was measured (v3.20.0)

The v3.20.0 release ("native backend optimizer evolution") measured the Mozhi-written native backend before and after the optimizer work. Each label (`baseline`, `final`, `final-ext`) is a self-contained run: the backend is built fresh per label, so a run is a before/after pair on the same host.

Environment recorded in the JSON: `Linux-5.10.134-013.15.kangaroo.al8.x86_64` (baseline/final) and `-013.16.2` (final-ext), glibc 2.41, fixed seed `20261226`, medians of repeated samples with warmups excluded, randomized order, raw samples retained. Workload scale: 1M / 10M / 50M / 100M iterations.

### The headline result — native backend O3, 100,000,000 iterations

Baseline run vs final run, medians in milliseconds, spill slots reported by the backend:

| Workload | Before (baseline O3) | After (final O3) | Speedup | Spills O3 | Verification |
| --- | ---: | ---: | ---: | --- | --- |
| arithmetic (sum loop) | 769.7 | 280.6 | **2.74x** | 19 → 13 | verified every run |
| lcg (32-bit LCG) | 1644.3 | 685.0 | **2.40x** | 17 → 12 | verified every run |
| calls (call-heavy loop) | 905.3 | 562.6 | **1.61x** | 27 → 15 | verified every run |
| fibonacci | 1.0 | 0.8 | 1.29x | 13 → 6 | verified every run |
| startup (N=0) | 0.4 | 0.3 | 1.07x | 0 → 0 | — |

The v3.20.0 release notes report the same 2.74x / 2.40x / 1.61x; if any future document quotes different ratios, treat the committed JSON as the source of truth and the document as stale.

### Optimization levels on the same workload (100M, final run)

| Workload | O0 | O1 | O2 | O3 |
| --- | ---: | ---: | ---: | ---: |
| arithmetic | 627.6 | 346.6 | 346.0 | 280.6 |
| lcg | 1499.9 | 1097.6 | 1111.8 | 685.0 |
| calls | 914.2 | 567.5 | 569.7 | 562.6 |

O0 is unchanged by design (no optimizer counters fire at that level); its median moves a little between runs, which is exactly why every claim on this page is tied to one recorded label rather than averaged across them.

### Cross-engine context (final-ext run, 100M)

All engines on the same host; medians in ms. The `native` column is the Mozhi-written backend at O3; `interp` is the C++ interpreter; `vm` is the bytecode VM (`mozhi-fast`, MZX path); `c` is a `cc -O2` reference translation of the identical algorithm; `python` is CPython.

| Workload | native O3 | interp | vm | c -O2 |
| --- | ---: | ---: | ---: | ---: |
| arithmetic | 281.1 | 10197.3 | timed out | 86.8 |
| lcg | 682.7 | 8668.7 | timed out | 112.8 |
| calls | 733.0 | timed out | timed out | 191.2 |
| fibonacci | 0.8 | 24.0 | timed out | 0.5 |
| recursion | 6707.2 | timed out | timed out | 1298.1 |
| arrays | unsupported | 20791.6 | timed out | 339.6 |
| allocation | unsupported | timed out | timed out | 422.5 |
| startup | 1.6 | 3.9 | 1.8 | 1.6 |

Honest reading of the gap to C: arithmetic 3.2x, calls 3.8x, lcg 6.1x. The LCG gap is dominated by the `idivq`-based remainder; magic-number division is documented as future work, not as an existing speedup. Note also that the two independent runs (`final` and `final-ext`) recorded 562.6 and 733.0 for the calls workload — run-to-run and host variance is real, which is why medians and same-host before/after pairs are the only comparisons made here.

## What is *not* measured

- **Arrays and allocation are unsupported on the native profile**, not slow: the scalar MIR profile has no heap model, so the harness records those rows as `unsupported` (never skipped silently) and measures them on interp/vm/c/python only.
- **The bytecode VM is intentionally unchanged in v3.20.0.** The VM rows exist to separate MZX/VM results from native backend results; no VM speedup is claimed by this release.
- **Timeouts are reported as timeouts.** Several 100M-iteration VM and interpreter rows exceed the harness timeout and are recorded as `timeout` — they are not extrapolated, averaged or dropped.

## Measurement methodology

Per timed run the harness:

1. builds the workload for the engine in question (the native backend emits `.s` assembly, `cc` links it; compilation time is recorded separately from execution time);
2. verifies the program output before recording a timing — against the interpreter at ≤10M, and at 50M/100M against the verified C output anchor (the verification chain is recorded in the JSON);
3. takes the median of its samples, excludes warmups, and randomizes the run order with the fixed seed;
4. records, separately from the timed medians, one rusage profile pass per engine: peak RSS (KB) and CPU utilization (%) — for example arithmetic 100M: interp RSS 4,180 KB, native O3 RSS 1,044 KB, C RSS 1,080 KB;
5. records build metadata per case: spill slots, `.s` size in bytes, and the per-pass optimizer counters (`folds`, `strength`, `copies`, `cse`, `stores`, `global`, `hoisted`, `unrolled`, `dead`, `cfg`, `iters`, `rollback`).

Identical algorithms are used for every engine in a row; the workload sources are committed under `benchmarks/`.

## Reproducing the numbers

```sh
# inside a checkout of crossberry-in/mozhi at v3.20.0
python3 benchmarks/native_evolution.py --label myrun       # writes benchmarks/results/native-evolution-myrun/
python3 tests/native_evolution_test.py                     # the 33-check differential/property/boundary suite
```

The harness prints its requirements (interpreter binary, VM binary, `cc`, CPython) and writes `report.json` + `report.md` next to the committed labels, so a local run can be diffed against `native-evolution-final`. The published summary for this release, including the verification chain and the exact medians above, is [`mozhi-3.20-release-report.pdf`](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0) on the [v3.20.0 release](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0); the [releases page](/docs/releases/) explains how the report releases relate to the binary releases.

## Interpreting benchmarks responsibly

- A median from one container on one kernel says nothing about your machine. The guards (`make test-speed` for the interpreter rounds, output verification for every native run) protect against regressions, not against hardware differences.
- VM medians, interpreter medians and native medians measure different engines; do not mix them. The [platform overview](/docs/platform-overview/) explains the engine boundaries.
- Workloads are deliberately boring (sum loops, LCG, calls, recursion) so an optimization cannot pass by skipping work: every timed run must produce the verified output.
