# Mozhi v3.20.0 documentation audit (mz-docs)

Audit date: 2026-12-26
Auditor: documentation agent
Scope: every page in `content/`, the root guides, `install.sh` (+ `public/install.sh`),
GitHub Actions workflows, and the actual Mozhi v3.20.0 implementation
(`crossberry-in/mozhi` at tag `v3.20.0`, plus the release metadata on GitHub).

Method: every claim below was checked against a verifiable source —
the v3.20.0 source tree, the v3.20.0 GitHub releases (mozhi and mz-docs),
a locally built v3.20.0 `mz` binary (`cargo build --release -p mozhi`),
the committed benchmark JSON (`benchmarks/results/native-evolution-*/report.json`),
the committed test/benchmark scripts, and live URL checks.
Nothing in this report is derived from memory or from the release narrative alone.

## 1. Release state (verified)

| Item | Verified state | Evidence |
| --- | --- | --- |
| Source release | `v3.20.0` tag on `crossberry-in/mozhi`, published 2026-12-26, "native backend optimizer evolution" | GitHub API `releases/tags/v3.20.0` |
| v3.20.0 assets | One asset: `mozhi-3.20-release-report.pdf` (438,460 bytes). No platform binaries in the v3.20.0 release | GitHub API |
| Report mirror | `report-3.20.0` release on `crossberry-in/mz-docs` with the same PDF | GitHub API |
| Newest installer-compatible binary release on mz-docs | `v3.18.0` (12 assets: linux-x86_64/arm64, alpine-x86_64/arm64, macos-x86_64/arm64, windows-x86_64, TUI builds, `checksums-sha256.txt`) | GitHub API, all 17 releases listed |
| Binary release pipeline | `release.yml` in the mozhi repo ("Build & Push Binaries to Doc Repo", `workflow_dispatch`) builds `mozhi-interpreter-*` via Zig cross-compile (Rust compiler statically linked for Linux targets) and publishes them as mz-docs releases | workflow source |
| `mz --version` of the v3.20.0 MIR toolchain | Prints `Mozhi 3.12.0 (experimental native)` — the Cargo package version of `compiler/main`, independent of the release tag | local build at `v3.20.0` |

Consequence for documentation: v3.20.0 is a **source + report release**. The
installer resolves the newest mz-docs release that carries this machine's
platform asset, so it currently installs **v3.18.0** binaries. Documentation
must state both facts and must not claim the installer delivers v3.20.0
binaries today.

## 2. CLI audit (dynamic, against locally built v3.20.0 toolchain)

Verified working (integer-scalar program, exit 0):

1. `mz build app.mz --format mzx --mode portable -o app.mzx` → `built app.mzx (experimental)`
2. `mz inspect app.mzx` → `MZX package 2.0; name app; profile mozhi-native-scalar; minimum runtime 3.12.0; artifact MIR 1.0; integrity SHA256; unsigned` + `MZX 1.0; ABI 1; functions 1; blocks 4; instructions 18; strings 0; bytes 588`
3. `mz verify app.mzx` → `verified: MZX 1.0 runtime ABI 1`
4. `mz app.mzx` → executes (prints the program output)
5. `mz build app.mzx --format bin --mode native -o app` → `built app (experimental)`
6. `./app` → executes the produced host executable

Also verified: `mz --help` documents `-O0|-O1` (execute paths), `--backend=mozhi|rust|both`,
`--target=arm64|x86_64`, stdin source (1 MiB limit), `mz -`/`mz run -`/`mz check -`,
and the optimization levels `--opt O0..O3` of the Mozhi-written backend
(`native/main.mz build <mir> --target <t> --opt <level>` — the form the benchmark
harness `benchmarks/native_evolution.py` uses).

Verified limitations:

- String concatenation (`"sum=" + sum`) is rejected by the scalar MIR profile
  (`MIR001: instruction type/signature mismatch`) — consistent with the documented
  "dynamic strings not established" boundary.
- The package-2.0 / verify / inspect surface belongs to the experimental MIR
  toolchain (`compiler/main`, bin `mz`). The released `mozhi-interpreter-*`
  binaries (C++ engine + embedded `mozhi-fast` compiler) expose the
  interpreter-profile commands (`run`, `build`, `dev`, `serve`, `test`, `fmt`,
  `lint`, `import`, `check`, `explain`, `doctor`, `fix`, `errors`, `bg`, `repl`,
  `pkg ...`, `install/uninstall/update/list/search/info`) — verified statically in
  `interpreter/src/main.cpp`. Both profiles are real; docs must keep them separated.

## 3. Benchmark audit (source of truth: committed JSON)

From `benchmarks/results/native-evolution-baseline/report.json` (label
`baseline`) vs `native-evolution-final/report.json` (label `final`), medians
at 100,000,000 iterations, `native-O3`:

| Workload | baseline O3 | final O3 | speedup | spills O3 | C -O2 | status in docs spec |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| arithmetic | 769.7 ms | 280.6 ms | **2.74x** | — | 86.8 ms | spec says 2.74x — **matches** |
| lcg | 1644.3 ms | 685.0 ms | **2.40x** | — | 112.8 ms | spec says 2.41x — **JSON says 2.40x** |
| calls | 905.3 ms | 562.6 ms | **1.61x** | — | 191.2 ms | spec says 1.24x — **JSON says 1.61x** |

The v3.20.0 release notes agree with the JSON (2.74x / 2.40x / 1.61x).
Decision: **the committed JSON and the release notes are the source of truth**;
the task-spec numbers 2.41x and 1.24x are not present in any committed
artifact and are classified *Inaccurate* for documentation purposes.

Additional verified rows (final-ext run, `native-evolution-final-ext/report.json`):
fibonacci ~1.2-1.3x (13→6 spills), startup ~1.03x; **arrays, allocation and
recursion have no native rows at all** (scalar MIR profile has no heap model —
the harness records them as unsupported, never silently skipped). The 100M
bytecode-VM rows time out for arithmetic/lcg/calls (documented timeout cases).
Environment recorded in the JSON: `Linux-5.10.134-013.15/-013.16.2.kangaroo.al8.x86_64`,
glibc 2.41, fixed seed 20261226, verification chain
"interp == C at ≤10M; at 50M/100M the verified C output anchors native and VM";
per-case RSS KB and CPU % are recorded; O0 is unchanged by construction
(no optimizer counters fire at O0).

## 4. Documentation pages — findings

| Page | Classification | Finding |
| --- | --- | --- |
| `introduction.md` | Outdated | Version boundary paragraph stops at 3.19.2; no 3.20.0 |
| `installation.md` | Outdated / Missing | Boundary paragraph stops at 3.19.2; no upgrade/rollback, uninstall, failure-recovery or troubleshooting section |
| `quick-start.md` | Mostly verified | "experimental native 3.11.0 CLI" wording is stale |
| `mz-commands.md` | Verified for the interpreter profile | Missing the package-2.0 surface (`--format mzx --mode portable`, `verify`, `inspect`, `--format bin --mode native`) and profile labeling |
| `user-guide.md` | Verified | Version references OK |
| `variables.md`, `functions.md`, `understanding-coding.md` | Verified | 3.11-era baseline wording, acceptable as historical scope |
| `imports.md` | Verified | Interpreter-profile scope |
| `native-toolchain.md` | Outdated | Frames everything as "native 3.11.0"; no optimizer evolution, no O0-O3, no register allocation, no package-2.0 flow |
| `binary-modules.md` | Verified | MZX library flow (3.15.x) |
| `package-manager.md` | Verified | Interpreter-profile package manager |
| `mzx-build.md` | Verified | MZX container build guide |
| `performance.md` | Verified for its scope | Documents only the recorded 3.16 interpreter rounds; missing the verified 3.20 native backend results |
| `roadmap.md` | Outdated | "latest documented Mozhi release is 3.16.0"; two **broken links** to `/docs/releases/` (page does not exist) |
| `contributing.md` | Verified | Docs-site contribution flow |
| `faq.md`, `errors.md`, `ai-diagnosis.md` | Verified | Interpreter-profile scope |
| `mz-lib.md`, `mz-lib-catalog.md` | Verified | External service docs |
| `platform-overview.md` | Mostly verified | Version boundary stops at 3.19.x; needs the 3.20.0 note |
| `wasm.md` | Verified | Pinned to the published v3.18.2/v3.19.2 CDN artifacts; jsDelivr URLs re-verified live (HTTP 200) |
| `releases.md` | **Missing** | The roadmap already links to `/docs/releases/` — the page must exist |
| compiler architecture / optimization pages | **Missing** | No page documents the pipeline, MIR, optimizer levels, register allocation, instruction selection, ARM64 considerations, self-hosting, verification |
| benchmark page | **Missing** | No page documents the committed benchmark JSONs, methodology or reproducibility |
| developer guide | **Missing** | No page covers language/compiler/package development and testing methodology |
| agent policy | **Missing** | No agent development policy page |
| migration guide | **Missing** | No page covers moving between versions/profiles safely |

## 5. Installer audit (`install.sh`, 468 lines)

Verified behavior (source-read + e2e tests):

- Native releases only: rejects `wasm-v*` and non-`vX.Y.Z` tags; requires the
  exact platform asset in the release before selecting it.
- Platform detection: Linux/Darwin/Windows; x86_64/arm64; glibc vs musl
  (os-release + ldd probe); per-target asset names incl. alpine fallback.
- Checksums: `checksums-sha256.txt` is mandatory — "missing; refusing to
  install"; SHA-256 mismatch aborts before anything is installed; TUI asset
  checksum-verified separately; `sha256sum`/`shasum` requirement handled.
- Install dir: `--prefix DIR` → `DIR/bin`; `MOZHI_INSTALL_DIR`; `--system` →
  `/usr/local/bin`; default `~/.local/bin`.
- `mz` shortcut: symlink/copy, never overwrites an unrelated existing `mz`.
- `--add-path` appends to `~/.profile`, `~/.bashrc`, `~/.zshrc` (guarded).
- Smoke test: runs `mozhi --version` after install.
- Uninstall: removes `mozhi`, `mozhi-tui` and an installer-owned `mz` only.
- No tokens/secrets are read, printed or transmitted. `--no-banner`/`--no-anim`
  accepted for compatibility.

Gaps and defects found:

1. **`MOZHI_RELEASE_BASE` is broken**: it is documented in `--help` and in the
   e2e tests, but the current script *dies* when it is set without `--version`,
   and *ignores* it when `--version` is given (BASE is unconditionally
   `https://github.com/...`). Committed e2e tests expect the "custom base +
   explicit pin" behavior — classified **Inaccurate** and fixed in this
   evolution (override honored only together with an explicit `--version`).
2. **Failed-upgrade recovery**: the new binary is moved over the old one
   *before* the version smoke test, so a failed upgrade destroys the previous
   installation — violates the documented requirement to preserve the existing
   installation on failure. Fixed in this evolution (backup + restore).
3. **`public/install.sh` had drifted** from the root installer (an older
   generation copy committed while the root script evolved). Production was
   *not* affected: the build pipeline runs the sync step before export, so the
   canonical workers.dev URL serves the root `install.sh` as of the last
   deployment (verified live: the deployed copy equals the committed root
   installer). The drift was a repository-hygiene and test issue (byte-identity
   assertion failing), fixed by running the sync step.
4. The installer header/usage does not mention the workers.dev canonical URL
   (the docs-site test requires it; also true and useful).

## 6. Website / repo audit

- Framework: Next.js 16 static export (`output: 'export'`, trailing slash),
  Cloudflare Workers deployment (`wrangler.jsonc`, assets `./out`) + GitHub
  Pages workflow (with a `*/5 * * * *` schedule). Navigation is derived
  automatically from `content/*.md` frontmatter (`section`, `order`, `icon`).
- `tests/docs.test.mjs` enforces: 23 docs, unique order values, all internal
  links resolve, all figures embedded and non-orphaned, canonical URL usage,
  error-code registry consistency.
- **8 pre-existing test failures on `main`** (none caused by this audit):
  1. duplicate nav order (`mzx-build.md` and `wasm.md` both `order: 13`);
  2. broken `/docs/releases/` link (roadmap.md);
  3. orphaned figure `term-hello.svg`;
  4. canonical-URL assertion (install.sh lacks the workers.dev URL);
  5-7. three installer e2e tests failing against the hardened
     `MOZHI_RELEASE_BASE` behavior (tests were never updated);
  8. `public/install.sh` no longer byte-identical to the root installer.
- `README.md` says "latest documented Mozhi release is **3.17.0**" — Outdated.
- Workflow note: `deploy-pages.yml` regenerates `public/api/*.json` with the
  `MOZHI_READ_TOKEN` secret at build time; the token is not stored in the repo.
- **Pre-existing CI failure (root-caused during this audit, fixed here)**:
  the "Generate health and commit activity JSON" step of `deploy-pages.yml`
  had failed on every run since 2026-12-25. Two verified causes:
  (1) `scripts/update-activity.py` pointed at `crossberry-in/mozhi-doc`,
  which has been **renamed** to `crossberry-in/mz-docs` (GitHub 301 verified);
  (2) the script never sent the `MOZHI_READ_TOKEN` the workflow already
  injects, so the unauthenticated `/commits` call rate-limited (HTTP 403 on
  shared runners). With the current repo name plus the token header the script
  succeeds (verified locally against the live API).
- `https://mzlib.vercel.app/install.sh` returns **HTTP 404** (verified live).
  The installation entry points that actually work are the jsDelivr CDN URL
  and the workers.dev URL. Documentation must not advertise the mz lib
  installer URL as functional.
- CDN cache note (verified post-deployment): the canonical
  `mozhi-doc.mozhicb.workers.dev/install.sh` serves the updated installer
  immediately; the jsDelivr `@main` URL is edge-cached
  (`s-maxage=43200`, up to 12 h) and converges after its cache window — the
  purge endpoint was called, but edge propagation is not instant. Both URLs
  are documented, and the workers.dev one is canonical.

## 7. Disposition (what this evolution does)

Fixed in-place (no redesign, no route changes):

- unique nav order for `wasm.md`; broken roadmap links point to the new
  `releases` page; `term-hello.svg` embedded where it belongs (quick start);
  canonical URL added to the installer header; public installer re-synced;
  installer e2e tests updated to the verified hardened behavior; installer
  gains `--version`-gated `MOZHI_RELEASE_BASE` and upgrade restore.

Added compatibly (new pages in the existing sections/navigation):

- `releases.md` (release channels, boundaries, verification),
- `compiler.md` (pipeline, MIR, optimizer levels O0-O3, register allocation,
  instruction selection, ARM64, self-hosting, verification),
- `benchmarks.md` (committed-JSON methodology, verified numbers, unsupported
  workloads, timeout cases, reproducibility),
- `development.md` (developer guide: language, compiler, packages, testing),
- `agent-policy.md` (agent development policy + completion report),
- `migration.md` (moving between releases and profiles safely),
- root guides: `CHANGELOG.md`, `CONTRIBUTING.md`, `DEVELOPMENT.md`,
  `RELEASE.md`, `ROADMAP.md`, `MIGRATION.md`.

Updated in place: `installation.md`, `native-toolchain.md`, `mz-commands.md`,
`performance.md`, `platform-overview.md`, `roadmap.md`, `introduction.md`,
`quick-start.md`, `README.md`.

Explicit non-claims retained: mzlib.vercel.app/install.sh is not functional;
no v3.20.0 platform binaries exist yet; array/allocation/recursion native
benchmarks are unsupported, not slow; the interpreter profile and the
experimental MIR toolchain are different binaries with different surfaces.


## 8. Binary release addendum (2026-12-26, binaries agent)

Post-release verification of the v3.20.0 binary program (commit
bd5f33c in crossberry-in/mozhi, run 52013726921, publish re-run
attempt 2 after the stale MOZHI_DOCS_TOKEN environment secret was
replaced and the fallback repo-level secret took over):

- mz-docs release `v3.20.0`: 23 assets — 8 interpreter binaries
  (linux-x86_64/arm64, alpine-x86_64/arm64 static musl, macos-x86_64/arm64,
  android-arm64/x86_64), 5 TUI builds, `checksums-sha256.txt`,
  `build-metadata.json`, 8 per-target test reports.
- Downloaded and re-verified locally: SHA-256 matches the published
  manifest for every sampled asset; linux-x86_64 and alpine-x86_64
  report `Mozhi 3.20.0`, run hello-world and `tests/math.test.mz`;
  android-arm64 is a Bionic API 24 PIE (`/system/bin/linker64`).
- Per-target honest verification levels: linux + alpine runtime-verified
  on native runners (version/help/hello/math/json/map/closure, MZX
  build-and-run, pkg pipeline, native-backend differential vs an
  independent oracle); macOS and Android build-verified (GitHub offers
  this repository no macOS jobs and neither KVM nor a cross-arch Android
  emulator — three dispatches proved it), recorded per asset in
  `test-report-*.json` with `runtime_verified: false`.
- Installer: Termux detection maps Bionic devices to the android assets;
  the failed-smoke-test path restores the previous installation; latest
  resolution gained a zero-API redirect fast path after the unauthenticated
  rate limit was observed live skipping the newest release. Verified
  sequence: install v3.18.0 -> upgrade to v3.20.0 -> rollback to v3.18.0
  -> uninstall, all against the published releases.
- Windows remains unpublished (POSIX pthread + sys/wait.h port pending);
  FreeBSD and Linux RISC-V64 remain unsupported (no verified runtime).
