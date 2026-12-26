---
title: Introduction
description: A small language. A world of possibilities.
section: Getting started
icon: book
order: 1
---
Welcome to **Mozhi** — a programming language and toolchain built around a simple idea: code should be easy to read, write, and understand. Whether you're exploring your first program, building a package, embedding the WebAssembly runtime or experimenting with native compilation, you're in the right place.

## Meet Mozhi

Mozhi (மொழி) means “language” in Tamil. These docs help you understand the language, its execution engines, the CLI, package ecosystem and current capability boundaries.

## Your first program

Save the following as `hello.mz`:

```mozhi
# A small beginning.
echo("Hello, world!")

let answer = 6 * 7
echo(answer)
```

Run it with a compatible Mozhi installation:

```bash
mz hello.mz
```

You should see `Hello, world!` followed by `42`. The exact command surface depends on the CLI profile installed.

## Find your path

- New to Mozhi? Start with [installation](/docs/installation/) and the [quick start](/docs/quick-start/).
- Learning the language? Read the [user guide](/docs/user-guide/), [variables](/docs/variables/) and [functions](/docs/functions/).
- Building modules? Read [imports](/docs/imports/), the [package manager](/docs/package-manager/) and [binary modules](/docs/binary-modules/).
- Embedding Mozhi in a browser or JavaScript application? Read the [WebAssembly SDK guide](/docs/wasm/).
- Discovering reusable libraries? Visit [mz lib](https://mzlib.vercel.app/) and its [documentation](/docs/mz-lib/).
- Need the full project map? Read the [Mozhi platform overview](/docs/platform-overview/).

## Version and engine note

Mozhi has multiple execution engines and distribution channels. Interpreter, native compiler/JIT, mozhi-fast VM, MZX consumers and browser WASM do not automatically share identical capabilities or release versions.

The source changelog records version **3.19.1** on 25 December 2026 for a WASM SDK packaging fix; the newest documented source release is **3.20.0** (26 December 2026, native backend optimizer evolution). These source-side version values do not prove that every native CLI release has the same version. Use `mz --version`, `mz help`, the selected distribution's release notes and the matching engine guide before relying on a feature — the [releases guide](/docs/releases/) maps the channels.

See the [Mozhi platform overview](/docs/platform-overview/) for the source map, engine differences, modules, bindings, MZX, WASM and known limitations.
