---
title: Mozhi platform overview
description: A repository-backed map of the Mozhi language, execution engines, tools, packages, integrations and current capability boundaries.
section: Resources
icon: book
order: 23
---

This page is the broad technical map of the **Mozhi** project, based on the `crossberry-in/mozhi` source repository, its changelog and tests, the separate `mz-docs` documentation project, and the `mz lib` application. It separates implemented source components from features proven in a particular released toolchain. A file or module existing in the repository does not, by itself, mean every CLI profile supports it.

## Project map

| Project | Responsibility | Public location |
|---|---|---|
| Mozhi language and toolchain | Language, interpreter, compiler experiments, runtime, CLI, package formats, native modules, WASM source | [crossberry-in/mozhi](https://github.com/crossberry-in/mozhi) |
| Documentation website | Guides, installation script, release automation and public docs | [Mozhi documentation](https://mozhi-doc.mozhicb.workers.dev/) · [source](https://github.com/crossberry-in/mz-docs) |
| mz lib | Package discovery, package pages, publisher pages, playground and online runner | [mz lib](https://mzlib.vercel.app/) |
| WASM distribution | Release-tagged browser/Node.js WebAssembly assets and SDK distribution | [WASM npm package](https://www.npmjs.com/package/@crossberry/mozhi-wasm) · [distribution repository](https://github.com/crossberry-in/mozhi-wasm) |

The repositories are separate products. The documentation site describes the language and links to mz lib; mz lib is a package catalog and execution service, not the language compiler itself.

## Version and engine boundaries

The source changelog records **3.19.1 on 25 December 2026** as a WASM SDK packaging fix, following the 3.19.0 WASM SDK additions; the newest documented source release is **3.20.0** (26 December 2026, native backend optimizer evolution — see the [compiler](/docs/compiler/) and [benchmarks](/docs/benchmarks/) guides). These source changelog versions must not be interpreted as proof that every native CLI binary, npm CLI package, WASM binary and website installer has the same version.

Mozhi has multiple execution profiles:

- **Interpreter/runtime:** the established full-language runtime and its built-in modules, project workflows and web features.
- **Native compiler/JIT work:** a separate compiler and runtime path with its own supported language subset, target requirements and MZX compatibility. The 3.20.0 optimizer evolution (O0–O3 levels, register-allocator refinements) belongs to this profile — see the [compiler guide](/docs/compiler/).
- **mozhi-fast VM:** a distinct VM used by the WASM build and other fast-runtime work. Its feature set and host capabilities are not identical to the interpreter, and it is intentionally untouched by the 3.20.0 backend work.
- **WASM host:** executes in browser or Node.js with WebAssembly; browser-only restrictions apply to OS features.
- **MZX consumers:** require compatible container format, module ABI, target platform and runtime support.

Always check `mz --version`, `mz help`, the selected release notes and the matching engine guide before relying on a command or syntax. Do not mix examples from historical npm interpreter releases with experimental native toolchains.

## Language and source structure

The source tree contains the following language and compiler areas:

- **Frontend:** lexer, parser, AST, semantic analysis, diagnostics and source handling.
- **Intermediate representation:** MIR, safety checking, ownership/borrow/loan analysis and MIR interchange.
- **Optimization:** optimizer crate and Mozhi-source optimization passes, including constant folding, dead-code and loop-related work.
- **Backends:** C, LLVM, native and WebAssembly backend work. The presence of backend scaffolding is not a guarantee that every backend is production-ready.
- **Runtime:** interpreter objects, environments, built-ins and modules; a separate native runtime/engine; async/runtime work.
- **Developer tools:** formatter, linter, debugger, REPL, language-server and terminal UI source areas. Treat placeholder `.gitkeep` files and scaffolds as incomplete until their commands are present in the selected release.
- **Self-hosting:** `.mz` lexer, parser, semantic, MIR, safety, borrow/loan, optimizer, driver and parity tests under `selfhost/frontend/`. The project has staged self-host audits and differential fixtures; this is an ongoing migration, not a claim that the entire compiler is already self-hosted.

The interpreter implementation includes C++17-owned runtime sources and native helper modules. Other Rust/C/C++/Go sources in the repository include compiler components, ABI glue, platform integration, generated code, test or build tooling. The source layout is not a claim that all runtime code is written in Mozhi today.

## Interpreter and built-in modules

The interpreter source includes modules for:

- **Filesystem:** sandboxed file access and path protections.
- **HTTP:** HTTP client/server-related functionality, subject to build and TLS configuration.
- **Database:** SQLite integration.
- **JSON:** parsing and serialization.
- **Math:** numeric helpers.
- **Hashing:** hash and cryptographic helper integration.
- **Native modules:** loading and calling compatible native modules.
- **Templates:** template rendering.
- **Web/runtime helpers:** background work, diagnostics, output, live reload, file watching, diffing and terminal UI support.

The repository also contains Mozhi standard-library source modules under `std/`: collections, core, crypto, datetime, HTTP, JSON, math, OS, path, random, regex, string and testing. Availability depends on the selected interpreter/compiler profile and the release's bundled standard library.

The legacy interpreter documentation describes a web platform with routing, path parameters, middleware, static files, cookies, request limits, error handlers, graceful shutdown, templates, JSON, sandboxed filesystem operations, SQLite and outbound HTTP. Those examples belong to the interpreter profile; do not assume the same APIs work in the native scalar or browser WASM runtime.

## CLI and developer workflow

The repository includes CLI source and workflows for commands/features such as:

- Running source files and reading source from standard input.
- Help, version, diagnostics and project commands.
- Checking, verifying and inspecting source or packaged artifacts.
- Building source into portable MZX or native executable formats where supported by that toolchain.
- Package installation, listing, search, update, uninstall, package authoring, verification and cache management in the interpreter package-manager profile.
- Live development/watch mode with streamed output, generation-aware restarts and diagnostics.
- Error explanation, doctor and safe fix-preview workflows in the interpreter diagnostics system.
- App scaffolding/build/install/open commands in the older application workflow.
- TUI companion distribution and optional installer support.

Command availability is release-specific. Run `mz help` on the installed binary rather than assuming every command above exists in every profile.

## MZX and binary modules

MZX is Mozhi's binary package/container family. The repository documents container structure, integrity checks, module metadata, ABI versions, export symbols, and library/executable distinctions.

Typical portable artifact workflow for a toolchain that supports it:

```sh
mz build app.mz --format mzx --mode portable -o app.mzx
mz inspect app.mzx
mz verify app.mzx
mz app.mzx
```

A native executable workflow is available only where the selected toolchain supports the relevant target and build mode:

```sh
mz build app.mzx --format bin --mode native -o app
./app
```

Do not confuse:
- A **library MZX** module, imported through its module name and compatible ABI.
- An **executable MZX** artifact, run as a program.
- An older `.mz.pkg.zip` source/tool package archive.
- An application `.pkg` archive, which is not an Android APK.

The package manager and MZX guides document the exact release-specific commands and compatibility rules.

## WebAssembly

The WASM build compiles the **mozhi-fast VM** for `wasm32-unknown-unknown`. It includes JavaScript glue, ESM and classic-script entries, worker support, TypeScript declarations, examples, SDK helpers, checksums and smoke tests.

The browser runtime supports the documented fast-VM subset: variables, arithmetic, control flow, functions, strings, arrays, JSON built-ins and captured `print`/`echo` output. OS-dependent operations such as filesystem access, subprocesses, sockets/network calls, stdin, sleep and process exit are unavailable in the browser host and return structured errors. Use the dedicated [WASM guide](/docs/wasm/) for the SDK API, worker mode, CDN pinning, integrity checks, self-hosting and Node.js behavior.

## Language bindings and integration

The source repository contains:

- **C:** public C header and a C package-runner example.
- **C++:** public C++ header and example application.
- **Node.js:** binding and example.
- **Python:** package binding and example.
- **Rust:** crate and example application.
- **MZX/native module examples:** portable MZX and native-module examples.

These are separate integration surfaces. Check each binding's README and integration tests for supported operations and build requirements.

## Testing and quality evidence

The repository has tests for interpreter behavior, language features, diagnostics, filesystem sandboxing, HTTP/JSON/hash behavior, packages, MZX modules, native builds, stdin, live development, performance, WASM runtime behavior, bindings and self-host parity.

WASM-specific checks include smoke tests, CDN asset checks, memory stress, multiple-instance isolation, TypeScript declaration structure, UMD/CommonJS loading and panic-result handling. A passing test suite proves only the tested path and commit; it is not universal platform certification.

Benchmark results are stored under `benchmarks/`. Results depend on the recorded workload, host, compiler flags and comparison method. Do not turn a single benchmark into a universal performance guarantee.

## Package ecosystem

Mozhi source packages and binary modules can be discovered in [mz lib](https://mzlib.vercel.app/). The catalog includes pure-Mozhi source libraries and binary-only MZX modules. The catalog's verified status means repository/manifest checks passed at the recorded time; it is not a security audit. Review source, ABI and platform compatibility before installation.

The [mz lib guide](/docs/mz-lib/) explains catalog browsing, package records, publishing, publisher profiles, reactions, Playground and Mz Run.

## Project status and non-claims

- Repository source may be newer than the latest downloadable native CLI.
- A changelog entry for the WASM SDK does not mean the native CLI received the same change.
- A compiler/backend directory may be scaffolding or experimental.
- A standard-library source file does not guarantee that every engine bundles or supports it.
- A package being listed or verified does not guarantee its code is safe or compatible with every Mozhi version.
- Browser WASM cannot provide native OS capabilities merely because the same language has those capabilities in the interpreter.
- Roadmap items, design documents and future-facing specifications are not released features.

## Primary references

- [Mozhi source repository](https://github.com/crossberry-in/mozhi)
- [Mozhi changelog](https://github.com/crossberry-in/mozhi/blob/main/CHANGELOG.md)
- [Mozhi docs repository](https://github.com/crossberry-in/mz-docs)
- [mz lib](https://mzlib.vercel.app/)
- [mz lib source repository](https://github.com/crossberry-in/Library)
- [WASM npm package](https://www.npmjs.com/package/@crossberry/mozhi-wasm)
