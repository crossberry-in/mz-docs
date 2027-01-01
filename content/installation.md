---
title: Installation
description: Install, upgrade, verify and uninstall the matching Mozhi toolchain.
section: Getting started
icon: download
order: 2
---

Mozhi is distributed through the official installer and release assets. Choose a release deliberately: the interpreter, native compiler and experimental toolchains do not have identical capabilities.

## One-line install

The canonical installer is served by the Mozhi documentation site:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh
```
### cdn 

```sh
curl -fsSL https://fastly.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | bash
```

The installer detects the supported operating system, libc and CPU architecture, resolves an available release, verifies published SHA-256 checksums, installs the matching binary and performs its configured validation. The exact release and assets are determined by the installer at the time you run it.

You can also inspect the script before running it:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh -o install.sh
head -n 8 install.sh
sh install.sh
```

## Installer options

Pass options after `sh -s --`:

| Flag | Effect |
|---|---|
| `--version vX.Y.Z` | Pin a specific native release (`vX.Y.Z` tags only; `wasm-v*` and other tags are rejected). Required together with `MOZHI_RELEASE_BASE`. |
| `--system` | Install into a system-wide binary directory; requires permission. |
| `--prefix DIR` | Install under a custom prefix (`DIR/bin`). |
| `--with-tui` | Also install the companion TUI binary when available (checksum-verified separately; a missing TUI asset is a warning, not a failure). |
| `--add-path` | Add the install directory to supported shell profile files. |
| `--no-mz` | Skip the `mz` shortcut where supported. |
| `--uninstall` | Remove the installed Mozhi binaries (no network access needed). |

The available flags can change with the installer revision. Check the current script's `--help` output before using an option.

## Supported platforms (v3.20.0)

Every asset below ships in the [v3.20.0 release](https://github.com/crossberry-in/mz-docs/releases/tag/v3.20.0) with a published SHA-256 checksum, and every status reflects verified execution — cross-compilation alone was never treated as proof:

| Platform | Asset | Status |
|---|---|---|
| Linux x86_64 (glibc) | `mozhi-interpreter-linux-x86_64` | Fully supported — built and runtime-tested on native hardware |
| Linux ARM64 (glibc) | `mozhi-interpreter-linux-arm64` | Fully supported — built and runtime-tested on native ARM64 hardware |
| Linux x86_64 (musl/Alpine, static) | `mozhi-interpreter-alpine-x86_64` | Fully supported — static musl binary |
| Linux ARM64 (musl/Alpine, static) | `mozhi-interpreter-alpine-arm64` | Fully supported — static musl binary |
| macOS Intel | `mozhi-interpreter-macos-x86_64` | Supported — cross-compiled (same pipeline as every release); CI could not execute macOS hardware here — verify with `mz --version` after install |
| macOS Apple Silicon | `mozhi-interpreter-macos-arm64` | Supported — cross-compiled (same pipeline as every release); CI could not execute macOS hardware here — verify with `mz --version` after install |
| Android ARM64 (Termux) | `mozhi-interpreter-android-arm64` | Build-verified (NDK r27d, Bionic API 24) — CI offers no Android execution (no KVM, no cross-arch emulator); verify after install with `mz --version` |
| Android x86_64 (Termux) | `mozhi-interpreter-android-x86_64` | Build-verified (NDK r27d, Bionic API 24) — CI offers no Android execution (no KVM, no cross-arch emulator); verify after install with `mz --version` |
| Windows 10/11 x86_64 | — | Not published yet: the interpreter still requires POSIX `pthread`/`sys/wait.h`; a port is pending |
| FreeBSD / Linux RISC-V 64 | — | Not supported (no verified runtime) |
| WebAssembly | — | Ships separately as the [Mozhi WASM SDK](/docs/wasm/) |

Linux and Alpine builds embed the native compiler (`mz build --mode native`). macOS and Android builds are interpreter runtimes with the same feature boundary as previous releases. Termux users install with the same one-liner — inside Termux the installer detects Bionic and selects the `android-*` asset automatically.

## What the installer verifies

- **Platform detection** — Linux, macOS and Windows (MSYS/MINGW) hosts; `x86_64` and `arm64` CPUs; glibc vs musl detection via `/etc/os-release` and `ldd`. An unsupported combination stops with an explicit error instead of installing a wrong binary.
- **Release resolution** — newest published, non-draft, non-prerelease `vX.Y.Z` release in the distribution repository that contains *your platform's exact asset*. Report-only releases are skipped by design; see [releases](/docs/releases/) for the channel map.
- **Checksum verification** — `checksums-sha256.txt` must exist and must list the downloaded asset; the SHA-256 digest must match before anything is installed. A missing manifest or a mismatch aborts the install with no side effects.
- **Install directory** — `~/.local/bin` by default, `--prefix DIR` → `DIR/bin`, `MOZHI_INSTALL_DIR` or `--system` → `/usr/local/bin`. An existing unrelated `mz` command is never overwritten.
- **Smoke test** — the installed binary must pass `mz --version`. The previous installation is preserved until this test passes; a failed upgrade restores the earlier binary.

## Upgrade

Re-run the same one-line command. The installer downloads the newest release your platform qualifies for, verifies its checksums, and replaces the previous binary only after the smoke test passes — so an interrupted or failed upgrade leaves the working installation in place. To move deliberately, pin the target first:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- --version v3.18.0
```

## Uninstall

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- --uninstall
```

This removes `mozhi`, `mozhi-tui` and an installer-created `mz` shortcut from the install directory and works offline. A `mz` binary that the installer did not create is left untouched and reported.

## Version checking

```sh
mz --version
mz help
```

The reported version is the binary's own version, which is tracked independently of the release tags — a v3.20.0 source release does not imply that installer-delivered binaries carry that number. See the [release channels](/docs/releases/#release-channels) page for the verified current state.

## Verify the installation

Create `hello.mz`:

```mozhi
echo("Hello, world!")
```

Then run it with a command supported by the installed profile:

```sh
mz hello.mz
```

If the shell cannot find the command, check that the install directory is on `PATH` (the installer tells you when it is not; `--add-path` updates supported profile files). If execution fails, confirm that the binary matches the device architecture and libc.

## Experimental pre-release channels (alpha, tera)

Experimental builds are published as **pre-releases** on the binary release page — for example [`v3.20.0-alpha.2`](https://github.com/crossberry-in/mz-docs/releases/tag/v3.20.0-alpha.2) — and as source-built tarballs on the [development repo](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0-alpha.2). The default one-line installer keeps resolving stable releases only; to install an alpha, pin the exact version and isolate it in its own prefix:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- \
  --version v3.20.0-alpha.2 --prefix "$HOME/.mozhi-alpha"
~/.mozhi-alpha/bin/mozhi --version   # → Mozhi 3.20.0-alpha.2
```

A pre-release tag such as `v3.20.0-alpha.2` is accepted **only** through an explicit `--version` pin (the installer prints a warning that this is an experimental build) and still verifies the release's SHA-256 checksum before installing, exactly as for a stable release. Do not omit `--prefix` while testing an alpha: without it the pinned install would replace a stable `~/.local/bin/mozhi`.

The **tera line** installs the same way, through an explicit pin — for example the tera prerelease [`v3.20.0-tera2`](https://github.com/crossberry-in/mz-docs/releases/tag/v3.20.0-tera2) (the full source-built tarballs with `std/` and `libs/` are on the [development repo](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0-tera2)):

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- \
  --version v3.20.0-tera2 --prefix "$HOME/.mozhi-tera"
~/.mozhi-tera/bin/mozhi --version   # → Mozhi 3.20.0-tera2
```

The `--version tera` alias is also on the install list: it selects the newest `v*.*.*-tera*` prerelease that carries your platform's binary, so the short form works on every supported platform without knowing the tag:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- --version tera
```

`v3.20.0-tera2` covers every installer platform: Linux (glibc, plus static musl builds for Alpine) x86_64/arm64, macOS x86_64/arm64, Windows x86_64, and Termux/Android x86_64/arm64 (bionic builds — inside Termux the installer is detected automatically through `TERMUX_VERSION`/`uname -o` and selects the android asset). On a platform without a matching asset the installer still stops with an explicit error instead of installing a wrong binary. On Termux itself the same one-liner with `--version tera` works out of the box (`pkg install curl` first if needed).

Alternatively, download a source-built tarball manually without the installer:

```sh
mkdir -p ~/.mozhi-alpha && cd ~/.mozhi-alpha
curl -fsSLO https://github.com/crossberry-in/mozhi/releases/download/v3.20.0-alpha.2/mozhi-3.20.0-alpha.2-linux-x86_64.tar.gz
sha256sum -c checksums-sha256.txt   # from the same release page
tar xzf mozhi-3.20.0-alpha.2-linux-x86_64.tar.gz && chmod +x mozhi
~/.mozhi-alpha/mozhi --version      # → Mozhi 3.20.0-alpha.2
```

Your stable `mz` command stays exactly where it is; the alpha is only reachable through the explicit path, and deleting `~/.mozhi-alpha` removes it completely. Alphas are for testing and bug reports, not for production use.

Alpha asset coverage at `v3.20.0-alpha.2`, two channels:

- **Binary release page** (installer): interpreter builds for linux-x86_64, linux-arm64, Alpine x86_64/ARM64 (static musl), macOS x86_64/ARM64 and Android ARM64/x86_64 (Termux/Bionic, build-verified), plus the Go TUI for five platforms, per-target test reports and `build-metadata.json`. Linux/Alpine targets were executed on native runners; macOS/Android binaries are cross-compiled and must be verified after install with `mz --version`.
- **Development-repo tarballs**: linux-x86_64 (the full native build with the embedded native compiler), linux-arm64, static musl builds for Alpine (x86_64 + ARM64 — runtime-verified, the ARM64 one under qemu emulation), and macOS x86_64/ARM64 (build-verified). Cross targets are interpreter-only — HTTPS reports the documented no-TLS error and SQLite the documented no-DB error; only the linux-x86_64 artifact embeds the native compiler.

Windows remains a documented platform gap on both channels: the interpreter threads unconditionally through pthreads and needs a real port first.

## MZLib registry integration prerelease

The MZLib Dynamic Registry Integration is distributed as the experimental source tag `v3.20.0-mzregistry1`. Its binary distribution is a separate release in this documentation repository and is published only after the native build workflow completes all target checks and uploads the matching binaries and `checksums-sha256.txt`.

When that binary release is available, install it only with an explicit version pin and an isolated prefix:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- \\
  --version v3.20.0-mzregistry1 --prefix "$HOME/.mozhi-mzregistry"
~/.mozhi-mzregistry/bin/mozhi --version
```

This prerelease is not selected by the default installer. The stable `v3.20.0` installation remains unchanged. The installer still requires the exact platform asset and a matching SHA-256 entry before installing; never bypass that check.

The binary workflow targets Linux glibc x86_64/ARM64, Alpine (static musl) x86_64/ARM64, and macOS Intel/Apple Silicon. Android assets are also built by the current pipeline; their verification level is recorded per target in the release reports. Check the actual release asset list and verification metadata before choosing a platform.

## Manual installation

Download the asset matching your operating system, architecture and libc from the official release page. Verify the checksum published for that exact release before executing it. Install it into a directory on your `PATH`, then run `mz --version`.

Do not rename an incompatible binary or assume a Linux x86_64 asset works on ARM64 or Android.

## Failure recovery

The installer is fail-closed by design — knowing where it stops tells you what to do:

| Symptom | Meaning | Recovery |
| --- | --- | --- |
| `Unsupported CPU architecture` / `Unsupported operating system` | No verified asset for this platform. | Use [manual installation](#manual-installation) only with a verified matching asset; do not force an incompatible binary. |
| `MOZHI_RELEASE_BASE requires --version` | The mirror override was set without an explicit pin. | Pass `--version vX.Y.Z` alongside `MOZHI_RELEASE_BASE`. |
| `checksums-sha256.txt is missing; refusing to install` | The release has no checksum manifest. | Nothing was installed. Choose a release that publishes checksums; never bypass the check. |
| `SHA-256 mismatch; refusing to install` | Download corruption or a tampered asset. | Nothing was installed. Re-download; compare against the release's own manifest. |
| `Installed binary failed its version test` | The new binary did not pass its smoke test. | The previous `mozhi` was restored automatically; report the release and stay on it. |
| `mz already exists; leaving it untouched` | A non-installer `mz` is on the install path. | Move it aside yourself if you want the shortcut; the installer never overwrites foreign commands. |

## Troubleshooting

- **`mz: command not found` after install** — add the install directory to `PATH` (`export PATH="$HOME/.local/bin:$PATH"`) or re-run with `--add-path`, then `hash -r`.
- **Version looks older than the latest release** — expected when the newest release carries no binary for your platform (for example a report-only release); the installer skipped it. See [releases](/docs/releases/).
- **Musl (Alpine) hosts** — the installer picks the static alpine asset automatically when it detects musl; no manual workaround is needed.
- **Nothing was installed after an error** — that is the fail-closed path working. Fix the cause (network, pinned version, checksums) and re-run; the script never leaves a half-installed state.

## Version and distribution channels

The Mozhi source changelog, WASM package, native CLI releases and installer can advance independently. The newest documented source release is **3.20.0** (native backend optimizer evolution, with the published [`mozhi-3.20-release-report.pdf`](https://github.com/crossberry-in/mozhi/releases/tag/v3.20.0)); the newest release carrying installer-delivered platform binaries is **v3.20.0** (Linux x86_64/ARM64, Alpine musl, macOS Intel/Apple Silicon, Android ARM64/x86_64 — see the [platform matrix](#supported-platforms-v3200)). Neither number should be assumed to be the version of every asset.

Check the [official Mozhi releases](https://github.com/crossberry-in/mozhi/releases), the [documentation/release automation repository](https://github.com/crossberry-in/mz-docs), and the version reported by the installed binary. The [command reference](/docs/mz-commands/), [releases](/docs/releases/) and [platform overview](/docs/platform-overview/) explain why engine and release boundaries matter.

## Next steps

Read the [quick start](/docs/quick-start/), [imports and modules](/docs/imports/), [package manager](/docs/package-manager/) and [Mozhi platform overview](/docs/platform-overview/).
