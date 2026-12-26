---
title: User's guide
description: The everyday workflow — running scripts, projects, tests, packages, and getting help.
section: Getting started
icon: compass
order: 4
---

This page walks through a normal day with Mozhi: writing and running a script, keeping a project tidy, installing a package when you need one, and knowing where everything lives on your machine. For the complete list of commands and flags, read the [mz command reference](/docs/mz-commands/).

## Run a script

The smallest unit of work is a single `.mz` file:

```bash
mz hello.mz
```

`mz` and `mozhi` are the same command — install.sh puts both on your PATH. Anything after the file name is passed to the script as its arguments, so `mz report.mz draft` runs `report.mz` with `draft` available to the program.

With no arguments at all, `mz` starts the interactive REPL. Type an expression, see the result, press Ctrl-C to leave.

## Check before you run

`mz check` parses a file and reports problems without executing it:

```bash
mz check hello.mz
```

When something is wrong, Mozhi does not print a bare stack trace. Every error carries a stable code, a caret pointing at the position, a suggested fix and a documentation link — the [error intelligence guide](/docs/errors/) explains the layout and the error history commands. If an error still puzzles you, the CLI attaches a free **AI Diagnosis** explanation in interactive terminals; see [AI Diagnosis](/docs/ai-diagnosis/).

![A real structured diagnostic from the released CLI: error NAME001 with caret position, reason, suggested fix and docs link](/images/term-error-name001.svg)

## Work on a project

A project is a directory with a `mozhi.toml` manifest. Create one with the scaffolder:

```bash
mz new myproject              # web template: routes, views, tests
mz new mytool --template minimal
```

Inside a project directory, commands pick up `mozhi.toml` automatically:

| Command | What it does |
| --- | --- |
| `mz run` | Runs the project entry using the configured build mode |
| `mz dev` | Runs it with auto-reload: edits to the entry file, `mozhi.toml` or views restart the server |
| `mz serve` | Same, without auto-reload |
| `mz test` | Runs every `*.test.mz` under `tests/`, each in a fresh interpreter |
| `mz build` | Verifies the project and emits the build artifact |

`mz dev` and `mz serve` read the host and port from `mozhi.toml`, from `MOZHI_HOST`/`MOZHI_PORT`, or from `--host`/`--port` flags — CLI flags win.

## Keep code tidy

Two small tools keep a codebase consistent:

```bash
mz fmt src/        # re-indent .mz files with 2 spaces, trim trailing whitespace
mz lint src/       # parse every file, warn about assignments inside if conditions
```

`mz fmt` respects string, char and comment literals; only layout changes. `mz lint` exits non-zero when a file does not parse, so it works as a cheap pre-commit gate.

## Install a package you need

Packages come from Git repositories — GitHub or any other host:

```bash
mz i github:user/package          # project-local: lands in ./.pkg/
mz i -g github:user/package       # global: lands in ~/.mozhi/packages
mz i github:user/package@v1.0.0   # pin a release tag
```

Every install writes a `pkg.json` registry so `mz list`, `mz update` and `mz uninstall` know what is there. The [package manager guide](/docs/package-manager/) covers sources, scopes, the lock file and the full authoring workflow. Binary (MZX) module packages work the same way — `mz install @user/repo` downloads a verified, prebuilt container; see [binary modules](/docs/binary-modules/) and the [MZX build guide](/docs/mzx-build/).

## Where things live

```text
./                          # your project: main.mz or mozhi.toml, .pkg/, pkg.json
~/.local/bin/mozhi          # the CLI (mz is the same binary)
~/.mozhi/packages/          # globally installed packages
~/.mozhi/pkg.json           # global package registry
~/.cache/mozhi/errors.jsonl # recent error history (mz errors)
```

Nothing outside these locations is written without an explicit command asking for it.

## Upgrade and uninstall Mozhi itself

The installer can pin or remove the toolchain:

```bash
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh    # latest
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- --version v3.16.0
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- --uninstall
```

A failed upgrade never leaves you without a working binary — the installer restores the previous installation if the new one does not pass its smoke test. Which release each channel actually delivers is mapped in the [releases guide](/docs/releases/); what to re-check after an upgrade is in [migration](/docs/migration/).

## Exit codes

Scripts and CI only need two numbers: `0` means success, `1` means a runtime error, parse error, test failure, unresolved import or bad usage. Everything else — the reason, the position, the suggested fix — is in the diagnostics on stderr.
