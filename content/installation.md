---
title: Installation
description: Choose the right Mozhi distribution and install the matching toolchain.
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
curl -fsSL https://fastly.jsdelivr.net/gh/crossberry-in/mozhi-doc@main/install.sh | bash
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
| `--version vX.Y.Z` | Pin a specific release where the installer supports it. |
| `--system` | Install into a system-wide binary directory; requires permission. |
| `--prefix DIR` | Install under a custom prefix. |
| `--with-tui` | Also install the companion TUI binary when available. |
| `--add-path` | Add the install directory to supported shell profile files. |
| `--no-mz` | Skip the `mz` shortcut where supported. |
| `--uninstall` | Remove the installed Mozhi binaries. |

The available flags can change with the installer revision. Check the current script's `--help` output before using an option.

## Verify the installation

```sh
mz --version
mz help
```

Create `hello.mz`:

```mozhi
echo("Hello, world!")
```

Then run it with a command supported by the installed profile:

```sh
mz hello.mz
```

If the shell cannot find the command, check that the install directory is on `PATH`. If execution fails, confirm that the binary matches the device architecture and libc.

## Version and distribution channels

The Mozhi source changelog, WASM package, native CLI releases and installer can advance independently. The source changelog records 3.19.1 for a WASM SDK packaging fix; the WASM package manifest currently declares 3.19.2. Neither number should be assumed to be the version of every native CLI asset.

Check the [official Mozhi releases](https://github.com/crossberry-in/mozhi/releases), the [documentation/release automation repository](https://github.com/crossberry-in/mz-docs), and the version reported by the installed binary. The [command reference](/docs/mz-commands/) and [platform overview](/docs/platform-overview/) explain why engine and release boundaries matter.

## Manual installation

Download the asset matching your operating system, architecture and libc from the official release page. Verify the checksum published for that exact release before executing it. Install it into a directory on your `PATH`, then run `mz --version`.

Do not rename an incompatible binary or assume a Linux x86_64 asset works on ARM64 or Android.

## Next steps

Read the [quick start](/docs/quick-start/), [imports and modules](/docs/imports/), [package manager](/docs/package-manager/) and [Mozhi platform overview](/docs/platform-overview/).
