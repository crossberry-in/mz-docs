---
title: Mozhi Tera 2 — Introduction & Benchmark Research
description: Tera 2 experimental track, TAP-1 profile, compiler milestones, full 50-run multi-language benchmark, animated performance charts and limitations.
section: Development
icon: activity
order: 31
---

# Mozhi Tera 2

**Tera 2 is an experimental development track for the next stage of the Mozhi compiler and self-hosting toolchain.** This page introduces the reported Tera 2 milestone, explains the architecture work, and records the multi-language benchmark captured on the Noxs Ubuntu ARM64 environment.

> **Release policy:** v3.20.0 remains the stable compatibility baseline. Tera 2 work is experimental and must not be presented as a stable upgrade until its release checks and acceptance criteria are complete.

## At a glance

- Benchmark: 50 measured runs per available language, after 3 warmups.
- Mozhi average: **150.929 ms**.
- Native C average: **10.146 ms** in this workload.
- Mozhi is faster than Python, Node.js, Deno, PHP and Ruby in this run.
- TAP-1: aggregate profile using interchange v3 and binary payload 1.1, reported as the Stage 6 self-compilation milestone.
- Experimental status: separate from the pinned stable v3.20.0 baseline.

## Tera 2: what is new

### TAP-1 aggregate profile

The Tera 2 Stage 6 completion update reports a **TAP-1 aggregate profile** composed of:

1. **Interchange v3** — the aggregate interchange representation used by the next compiler pipeline stage.
2. **Binary payload 1.1** — the binary payload format carried by the profile.
3. **Aggregate profile integration** — connects the interchange and binary payload into one profile instead of treating the earlier scalar-only path as the complete compiler input.
4. **Self-compilation blocker work** — the Stage 6 report describes this as lifting the two Stage 5 self-compilation blockers.

The maintainer update records Stage 6 as complete on branch tera/3.20.0-tera-stage6, with 11 commits on top of the Stage 5 tip 63481e5. This is a branch-level implementation report, not a claim that the work has been merged to stable or released as a production compiler.

<figure>
  <img src="/images/tera2-tap1-flow.svg" alt="Animated TAP-1 profile flow connecting interchange version 3 and binary payload 1.1." />
  <figcaption>TAP-1 aggregate profile concept, based on the Stage 6 maintainer update.</figcaption>
</figure>

### What the milestone means

The architectural direction is to move beyond a scalar-only interchange profile so that more of the compiler's own source can pass through the same pipeline. The aggregate profile is a compiler representation milestone; it does **not**, by itself, prove that every language feature, runtime service, native target, package operation, or complete bootstrap path is finished.

## Self-hosting and safety foundations

The source repository also documents a Mozhi-written self-host frontend and MZ-Safe verification work. These are related compiler foundations; their individual stage reports should be used for exact branch and acceptance status.

| Component | Documented capability |
|---|---|
| Lexer and parser | Mozhi-written lexer/parser with production-grammar differential coverage |
| Semantic analysis | Symbol, scope and conservative type checks |
| MIR lowering | Mozhi-written lowering; earlier scalar profile limitations are explicitly documented |
| MIR verification | Structural checks, budgets, slot typing and safety verification |
| Optimizer | O0–O3 dispatch with verification after optimization and rollback on failure |
| Reference evaluator | Executes interchange-shaped modules for equivalence checks |
| MZ-Safe | Ownership and borrow/loan verification with frozen Rust-oracle differential tests |
| Driver | Mozhi-written check/build/export/verify commands for supported profiles |
| MZX | Build and verification workflow with ABI and container checks |

### MZ-Safe: ownership and borrow checking

The documented MZ-Safe Phase 2 work adds:

- Shared and mutable borrow handles.
- borrow_shared, borrow_mut, read_ref and end_borrow MIR operations.
- Region tags with a maximum region budget of 1,024.
- Forward loan-validity analysis and backward non-lexical-lifetime (NLL) conflict relevance.
- Deterministic, fail-closed diagnostics for conflicting borrows, expired borrows, owner destruction while borrowed, and invalid escapes.
- A frozen 34-document differential corpus: 11 accepted and 23 rejected, with byte-identical Rust/Mozhi verifier verdicts in the report.

**Known limits remain:** one loan per reference slot, conservative loop handling, no in-place write through mutable references in the scalar MIR profile, and memory-bearing execution gates until the runtime/backend phases support them.

## Animated multi-language benchmark

<figure>
  <img src="/images/tera2-multilang-benchmark.svg" alt="Animated horizontal bar chart comparing average execution times for Mozhi and other programming languages. Lower is faster." />
  <figcaption>Average execution time in milliseconds. Shorter bars are faster. Animation respects reduced-motion preferences.</figcaption>
</figure>

### Full benchmark results

All timings are milliseconds (ms). The script reports 50 measured runs and 3 warmup runs for each available language.

| Language | Average ms | Median ms | Minimum ms | Maximum ms | Status |
|---|---:|---:|---:|---:|---|
| **Mozhi** | **150.929** | **150.213** | **142.107** | **166.168** | Measured |
| Python | 273.833 | 271.229 | 253.314 | 336.133 | Measured |
| Node.js | 223.625 | 216.771 | 178.145 | 373.023 | Measured |
| Bun | 94.743 | 91.975 | 77.539 | 133.323 | Measured |
| Deno | 194.043 | 194.383 | 172.094 | 248.734 | Measured |
| Rust | 19.324 | 20.140 | 12.402 | 30.247 | Measured |
| C | 10.146 | 9.900 | 9.544 | 14.488 | Measured |
| C++ | 13.877 | 13.627 | 12.892 | 23.026 | Measured |
| Go | 18.960 | 18.334 | 16.699 | 24.039 | Measured |
| Java | — | — | — | — | Skipped: not installed |
| PHP | 365.401 | 386.736 | 160.011 | 579.382 | Measured |
| Ruby | 809.832 | 809.825 | 449.458 | 1630.860 | Measured |
| Lua | 34.871 | 35.154 | 26.802 | 44.288 | Measured |
| Perl | 130.240 | 129.691 | 109.791 | 188.665 | Measured |
| Swift | — | — | — | — | Skipped: not compiled |
| Zig | — | — | — | — | Skipped: not compiled |

### What this run tells us

- Mozhi's average of **150.929 ms** is lower than Python (273.833 ms), Node.js (223.625 ms), Deno (194.043 ms), PHP (365.401 ms) and Ruby (809.832 ms).
- Bun is faster in this run at 94.743 ms.
- Lua is faster at 34.871 ms.
- C, C++, Go and Rust are substantially faster on this workload.
- Java, Swift and Zig are **not measurements**. They were skipped and must not be plotted as zero or included in rankings.

### Relative comparison

| Comparison | Result from these averages |
|---|---:|
| Python vs Mozhi | Mozhi is about 1.81× faster |
| Node.js vs Mozhi | Mozhi is about 1.48× faster |
| Deno vs Mozhi | Mozhi is about 1.29× faster |
| Mozhi vs Bun | Mozhi takes about 1.59× as long |
| Mozhi vs Lua | Mozhi takes about 4.33× as long |
| Mozhi vs Rust | Mozhi takes about 7.81× as long |
| Mozhi vs C | Mozhi takes about 14.88× as long |

These ratios are calculated from the reported averages. They describe only this benchmark run, not the overall speed of each language.

## Benchmark methodology and limitations

The supplied terminal output states:

- **50 measured runs** per available language.
- **3 warmup runs** per available language.
- Average, median, minimum and maximum are reported.
- Runtime environment: Noxs Ubuntu Linux on Android, aarch64 (ARM64), as identified in the benchmark environment.
- Deno was made available by adding the Deno binary directory to PATH.

The terminal output does not include the full benchmark source, exact compiler flags for every language, CPU frequency/thermal state, binary hashes, or per-run raw samples. Those should be captured before using the results as a release-grade performance claim.

**Fairness checklist for the next run:**

1. Use the same input algorithm and output checksum in every language.
2. Verify each program's output before recording its timing.
3. Record exact compiler/runtime versions and optimization flags.
4. Separate process startup time from steady-state execution time.
5. Keep the device cool and avoid background workloads.
6. Save all 50 raw samples and report median plus spread (IQR or standard deviation).
7. Run the same suite on a second machine/architecture before making general performance claims.

## Performance roadmap

| Priority | Optimization area | Why it matters |
|---|---|---|
| 1 | Startup and interpreter dispatch | Reduce fixed overhead in short programs |
| 2 | Parser and frontend allocations | Reduce compile/execute setup cost |
| 3 | Integer arithmetic and loop execution | Improve common compute workloads |
| 4 | MIR optimization | Remove redundant operations while preserving semantics |
| 5 | Bytecode/native backend dispatch | Reduce per-instruction overhead |
| 6 | Runtime and memory model | Enable broader workloads without unsupported fallbacks |
| 7 | Reproducible benchmark harness | Ensure every performance claim is measurable and repeatable |

Optimization must preserve output correctness. Every performance change should pass the relevant tests and be compared against the same pinned baseline.

## Stable vs experimental

| Channel | Meaning |
|---|---|
| v3.20.0 | Stable compatibility baseline; keep unchanged |
| Tera / Tera 2 branches | Experimental development and verification work |
| Future stable release | Only after acceptance tests, compatibility checks and reproducible release evidence pass |

Do not install or advertise an experimental branch as the stable release. Do not treat an unmerged branch report as a published binary release.

## References

- [Mozhi source repository](https://github.com/crossberry-in/mozhi)
- [Tera phase and verification documentation](https://github.com/crossberry-in/mozhi/tree/main/docs/tera)
- [Self-host frontend documentation](https://github.com/crossberry-in/mozhi/tree/main/selfhost/frontend)
- [MZ-Safe design and limitations](https://github.com/crossberry-in/mozhi/blob/main/docs/MZ_SAFE.md)
- [MZLib package directory](https://mzlib.vercel.app/)

---

*Benchmark data transcribed from the terminal output supplied for this documentation update on 29 Dec 2026. Tera 2 milestone details reflect the maintainer's Stage 6 completion update; branch-level status is not a stable-release claim.*
