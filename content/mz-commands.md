---
title: mz command reference
description: Every command, flag and environment variable in the released CLI.
section: Getting started
icon: command
order: 5
---

Mozhi has one public CLI, installed as `mozhi` with the identical short alias `mz` — same binary, same flags, same exit codes. Run `mz --version` to see what you have, and `mz help` for the built-in summary. This page documents the command surface of the released distribution; the experimental MIR toolchain exposes an additional surface (below); see [installation](/docs/installation/) to get started and the [platform overview](/docs/platform-overview/) for the profile boundaries.

## Commands

| Command | Purpose |
| --- | --- |
| `mz <file.mz>` | Run a script (no command word needed) |
| `mz run <file.mz>` | Run a script; with no file, runs the project mode from `mozhi.toml` |
| `mz new <name>` | Scaffold a project (`--template web\|minimal`) |
| `mz dev` | Run the project with auto-reload |
| `mz serve` | Run the project without auto-reload (`--host H`, `--port P`) |
| `mz test [dir]` | Run every `*.test.mz` (default `tests/`), one fresh interpreter per file |
| `mz fmt [path]` | Re-indent `.mz` files with 2-space indentation |
| `mz lint [path]` | Parse checks plus warnings (exit 1 on parse errors) |
| `mz build` | Build the project or file (see build flags below) |
| `mz import <file> --to mz` | Convert a foreign source file to Mozhi (implemented: Python `.py`) |
| `mz check <file...>` | Static verification — parse + warnings, no execution |
| `mz explain CODE` | Cause, suggestion, fix and docs URL for any error code |
| `mz doctor` | Environment health check (`--json` supported) |
| `mz fix <file>` | Preview safe automatic fixes as a diff; writes only with `--apply` |
| `mz errors` | Show the most recent recorded error; `--last`, `--history`, `--json`, `--clear`, `--code CODE` inspect the history |
| `mz bg` | Render the pixel-art MZ crest (`--json` for a descriptor) |
| `mz version` | Print the version (aliases: `--version`, `--v`, `-V`) |
| `mz help` | Built-in usage summary |
| `mz repl` | Interactive REPL (also the default with no arguments) |

### Package management

| Command | Purpose |
| --- | --- |
| `mz install <source>` / `mz i <source>` | Install from Git, a local directory or an archive (`-g` for global scope, `--root DIR` to override) |
| `mz uninstall <name>` | Remove an installed package |
| `mz update <name>` / `mz update --all` | Refresh one package or every installed package |
| `mz list` | List installed packages (local and global) |
| `mz search <term>` | Search cached registry indexes |
| `mz info <name>` | Show a package's details |
| `mz pkg create <name>` | Scaffold a new package |
| `mz pkg build [path]` | Build the package artifact (`--format mzx` for a binary container, `--format source` to validate sources) |
| `mz pkg verify <path>` | Integrity check — verify without executing anything |
| `mz pkg inspect <path>` | List the declared exports |
| `mz pkg info [name]` | Print the pkg.json registry or one package's record |
| `mz pkg clean` | Remove build output |
| `mz cache info` / `mz cache clean` | Inspect or reclaim the Git clone cache |

The [package manager guide](/docs/package-manager/) documents sources, scopes and the manifest; the [MZX build guide](/docs/mzx-build/) covers binary artifacts.

`mz doctor` sums up the installation in one screen — version, error registry, frontends and native modules:

![mz doctor output on the released CLI: version, error registry with 57 codes, python frontend and native modules all ok](/images/term-doctor.svg)

## Global options

Placed **before** the command word, on both `mz` and `mozhi`:

| Flag | Effect |
| --- | --- |
| `--json` | Machine-readable diagnostics (JSON) on stderr |
| `--no-color` / `--color` | Force plain text or ANSI colors (default: auto) |
| `--verbose` / `-v` | Also show grouped cascade diagnostics |
| `--no-ai` | Disable AI Diagnosis |
| `--ai` | Force-enable AI Diagnosis (default: interactive terminals only) |
| `--fuel N` | Execution fuel limit; exceeding it stops the run with RT002 |

`NO_COLOR` and `MOZHI_NO_COLOR` disable colors; `MOZHI_DIAG_WIDTH` bounds the output width (default 100, terminal width if smaller).

## Build flags

```bash
mz build                          # verify the project, emit dist/<name>.mz bundle
mz build app.mz --mode native -o dist/release/app --release
mz build app.mz --standalone -o app   # embed the program + lazy JIT in a host executable
mz pkg build . --format mzx           # package a library as an MZX container
```

| Flag | Meaning |
| --- | --- |
| `--mode interpreter\|native` | Bundle source (`dist/<name>.mz`) or build a native executable |
| `-o path` | Output path (native builds without `--standalone` need it; interpreter builds default to `dist/`) |
| `--release` / `--debug` | Optimization settings for native mode |
| `--profile name` | Named build profile |
| `--standalone` | Self-contained host executable (not AOT) |
| `--format mzx\|source` | `mz pkg build` artifact kind |

An `.mzx` artifact is a verified container, not a Linux executable — run it with `mz run`, never `./`.

## Experimental MIR toolchain surface

The experimental native profile (its `mz --version` reports its own toolchain version, independent of release tags — see [releases](/docs/releases/)) verifies this exact command set against v3.20.0 source:

```bash
# MZX package 2.0 — portable, scalar MIR only
mz build app.mz --format mzx --mode portable -o app.mzx
mz inspect app.mzx      # bounded non-executable format/MIR summary
mz verify app.mzx       # validate the MZX format and MIR, without executing
mz app.mzx              # execute the package

# host Linux standalone from a package
mz build app.mzx --format bin --mode native -o app
./app
```

| Flag | Meaning |
| --- | --- |
| `--format mzx` + `--mode portable` | Build a verified MZX package 2.0 container (scalar MIR subset; unsupported constructs are rejected, e.g. string/number mixing fails with `MIR001`) |
| `--format bin` + `--mode native` | Emit a host Linux executable from a package or source |
| `--backend=mozhi\|rust\|both` | Drive the Mozhi-written backend (`native/`), the Rust backend, or both — `--mode native` required, `--target=arm64\|x86_64` selects the architecture |
| `-O0` / `-O1` | Optimization level for `run`/`build`/`check` on this profile (O1 enables local constant/CFG optimization) |

The offline manual ships in the binary: `mz help TOPIC` (topics include `build`, `run`, `mzx`, `compiler`, `standalone`, `stdin`). The pipeline behind these commands — MIR, verifier, optimizer levels O0–O3, register allocation — is documented in the [compiler guide](/docs/compiler/), and the MZX format rules in the [MZX build guide](/docs/mzx-build/).

## Source on stdin

Every core command accepts bounded UTF-8 source on stdin (limit 1 MiB):

```bash
mz - <<'MZ'
echo("Hello from stdin")
MZ

mz run -
mz check -
mz build - -o program.mzx
```

## Environment variables

| Variable | Effect |
| --- | --- |
| `NO_COLOR`, `MOZHI_NO_COLOR` | Disable colored output |
| `MOZHI_DIAG_WIDTH` | Bound diagnostic output width |
| `MOZHI_HOST`, `MOZHI_PORT` | Server host/port for `dev`/`serve` |
| `MOZHI_FUEL` | Default execution fuel limit (RT002) |
| `MOZHI_NO_AI` | Strongest AI Diagnosis off switch |
| `MOZHI_AI` | Force AI Diagnosis even in scripts and CI |
| `MOZHI_AI_TIMEOUT_MS` | AI Diagnosis request timeout (default 20000) |
| `MOZHI_AI_ENDPOINT` | Override the AI Diagnosis service endpoint |
| `MOZHI_AI_MODEL` | Override the model id sent to the service |
| `MOZHI_AI_MAX_CONTEXT` | Max source-context bytes sent (default 1200) |
| `MOZHI_ERROR_LOG` | Error history file path, or `off` to disable |
| `MOZHI_NO_ERROR_HISTORY` | Set to `1` to disable error history |
| `MOZHI_BG` | `0` disables the pixel-art background in `doctor`/`errors` |
| `MZ_NO_UI` | Disable installer progress UI (scripts and CI get quiet output anyway) |

## Exit codes

`0` success. `1` runtime error, parse error, test failure, unresolved import, or bad usage. Diagnostics go to stderr and program output to stdout, so both can be piped independently.

## Where to go next

The [user's guide](/docs/user-guide/) shows these commands in a working session, the [error intelligence guide](/docs/errors/) explains the diagnostics layout and history, and [AI Diagnosis](/docs/ai-diagnosis/) covers the LLM-assisted explanations.
