---
title: Package manager
description: Package sources, Git-based installation, and package publishing workflow.
section: Development
icon: git
order: 11
---
Mozhi package management is being developed as a layer around the language's module system and the MZX 2.0 packaging toolchain. The documentation distinguishes the desired workflow from commands that are already present in a released CLI.

## Registry integration (publisher-qualified installs)

Since the dynamic registry integration, `mz pkg add <name|publisher/name[@ver]>`
installs through the public registry with **official-first resolution**
(the official publisher comes from the registry configuration document),
lists alternative verified publishers for an explicit choice when the
official package is missing (and never installs one automatically), and
`mz registry show|status|refresh|verify` manages the dynamic registry
configuration. Full details: [MZ registry](/docs/mz-registry/).

## Current status

Package management milestones **M1 and M2 shipped in [Mozhi 3.14.0](https://github.com/crossberry-in/mozhi-doc/releases/tag/v3.14.0)** (the first stable package-manager release). That release includes:

- `mz install` (short alias **`mz i`**) from Git (`github:<user>/<repo>`, `@vX.Y.Z` tags, `#branch`, `#<commit>`, HTTPS URLs, local directories, local `.tar.gz` archives) with two install **scopes**: the default installs project-locally into the command directory's `.pkg/`; `-g` installs globally into `~/.mozhi/packages`.
- Every install **auto-writes a `pkg.json` registry** — the project's `./pkg.json` for local installs, `~/.mozhi/pkg.json` for global ones — registering each package's name, version, source, ref, resolved commit and install time. Uninstall and update keep it in sync.
- `mz uninstall`, `mz update`, `mz list`, `mz search`, `mz info`, `mz pkg create/build/verify/inspect/info/clean`, and `mz cache info/clean`.
- `mozhi.toml` manifests, a Git clone cache, a legacy `~/.mozhi/installed.toml` mirror, and a project `mozhi.lock` with resolved commits.
- Package imports in the interpreter: `import pkg`, `import pkg as alias`, and `from pkg import fn`, with `pub fn` export visibility — private symbols are a PKG011 error, missing exports a PKG010 error, and PKG001–PKG016 are registered with `mz explain`.
- Recursive dependency installation with cycle detection (PKG006) and conflict detection (PKG015).

Library **MZX artifacts** shipped in the 3.15.x line — `mz pkg build --format mzx` produces a verified binary container today (with a one-command `[build]` pipeline, see [binary modules](/docs/binary-modules/) and the [MZX build guide](/docs/mzx-build/)); `--format source` validates the package sources. Still PLANNED for a later patch: portable MZX bundling of package dependencies, and registry-backed `mz list --available` beyond the cached index. The interpreter is the first execution target; other engines follow the same milestone rules.

Install the reference package with the released CLI:

```bash
# project-local: packages land in <cwd>/.pkg/, project gets pkg.json
mz i github:crossberry-in/mz-math

# global: packages land in ~/.mozhi/packages, registry ~/.mozhi/pkg.json
mz i -g github:crossberry-in/mz-math
```

```text
import math
print(math.add(10, 20))     # 30
print(math.multiply(5, 6))  # 30
```

## CLI surface

| Command group | Commands | Purpose |
| --- | --- | --- |
| Package management | `mz install` / `mz i`, `mz uninstall`, `mz update`, `mz list`, `mz search`, `mz info` | Install from Git or local sources, inspect, update, remove |
| Package authoring | `mz pkg create`, `mz pkg build`, `mz pkg verify`, `mz pkg inspect`, `mz pkg info`, `mz pkg clean` | Scaffold, build, verify, inspect packages; print the pkg.json registry |
| Cache | `mz cache clean`, `mz cache info` | Inspect and reclaim the local package cache |

## Install scopes

The install scope decides where packages live and which registry file records them:

| Command | Packages land in | Registry (written automatically) |
| --- | --- | --- |
| `mz i <source>` | `<cwd>/.pkg/<name>/` | `<cwd>/pkg.json` |
| `mz i -g <source>` | `$MOZHI_PACKAGES` or `~/.mozhi/packages/<name>/` | `~/.mozhi/pkg.json` (legacy `~/.mozhi/installed.toml` kept in sync) |
| `mz i --root DIR <source>` | `DIR/<name>/` | `<cwd>/pkg.json` |

`pkg.json` is a plain, reviewable JSON file:

```json
{
  "version": 1,
  "scope": "local",
  "packages": [
    {"name": "math", "version": "1.0.0",
     "source": "github:crossberry-in/mz-math",
     "repo": "https://github.com/crossberry-in/mz-math.git",
     "commit": "f12ec46…", "installed_at": "2026-12-09T09:47:41Z"}
  ]
}
```

The registry is the version record behind `mz pkg info` (summary: `NAME VERSION SCOPE SOURCE`), `mz pkg info <name>` (full record: version, source, commit, scope, exports) and `mz list` (local and global sections). Both scopes can hold the same package at once; imports prefer the local `.pkg` copy.

Imports resolve installed packages through a fixed order: `./.pkg/<name>` first (also probed on every ancestor of the importing script's directory), then the legacy project roots, then the global `~/.mozhi/packages`, so a local install shadows a global one and any installed package shadows the standard library.

## Package sources

The installer accepts these source forms:

| Form | Example | Resolves to |
| --- | --- | --- |
| GitHub shorthand | `github:user/package` | Default branch of the repository |
| At-shorthand | `@user/package` or `@user/package@v1.0.0` | Same as the `github:` forms |
| Tag pin | `github:user/package@v1.0.0` | The release tag |
| Branch pin | `github:user/package#main` | The branch head at install time |
| Commit pin | `github:user/package#<sha>` | The exact commit |
| HTTPS URL | `https://git.example.com/user/package.git` | The repository |
| Prefixed URL | `git+https://…` | The repository, Git transport forced |
| Local directory | `./my-package` | A source tree on disk |
| Local archive | `./my-package.tar.gz` | A packaged source tree |

Version pins are preferred over moving branches: reproducible builds need immutable revisions.

Binary (MZX) releases install with live feedback on a terminal — colored step icons and a realtime `[####      ] 55%` download bar (stderr-only; scripts, CI and `--json` runs get the same quiet output as before, `MZ_NO_UI=1` disables it). When the release declares per-platform artifacts (`[release.platforms]` in `mozhi.toml`, see [Binary modules](/docs/binary-modules/)), the installer picks the artifact built for THIS machine automatically and refuses foreign-platform containers with PKG013 before installing them.

## Manifest and layout

Every package declares itself with a `mozhi.toml` manifest:

```toml
[package]
name = "math"
version = "1.0.0"
description = "Math utilities"
main = "src/main.mz"
type = "library"

[dependencies]
```

The manifest is validated before use: package name, semantic version, entry point, and dependency declarations are checked, and a malformed manifest is rejected with a structured error instead of a partial install. Optional fields stay optional.

Since **3.14.1** the entry field is accepted under both spellings — `main`
(the scaffolder's canonical form) and `entry` (the form public packages
such as `github:crossberry-in/Random` use) — and the manifest-not-found
diagnostic names both spellings plus the exact manifest paths that were
searched (`mozhi.toml`, `package.toml`), so a PKG002 can no longer look
like a schema mismatch.

Installed packages live in one of two roots. A project-local install keeps everything inside the project; a global install (`-g`) uses the per-user root (configurable through an environment variable, never a hard-coded absolute path):

```text
<project>/                # mz i <source>  (default, local scope)
├── .pkg/<package>/
│   ├── mozhi.toml
│   └── src/
└── pkg.json              # auto-written registry

~/.mozhi/                 # mz i -g <source>  (global scope)
├── packages/<package>/
│   ├── mozhi.toml
│   └── src/
├── cache/git/            # Git clone cache
├── registry/             # cached official registry index
├── pkg.json              # auto-written registry
└── installed.toml        # legacy mirror of pkg.json
```

## Package imports

Once a package is installed, the module resolver finds it through a fixed priority: `./.pkg/<name>` first, then the other project-local roots, then the global `~/.mozhi/packages` — so a package named `math` shadows the builtin `math` module until the package is uninstalled. Network registry lookup stays the last resort. The import forms:

```text
import math                    # namespace: math.add(10, 20)
import math as m               # alias: m.add(10, 20)
from math import add, multiply # selective import of named functions
```

Only public symbols cross the package boundary. A `pub fn` is importable; a plain `fn` is private to its module, and importing it is a structured error, not a silent success. Export metadata lists public symbols only.

## Build artifacts

Two artifact kinds share the existing MZX 2.0 container format rather than introducing a second one. Library MZX builds are available today; portable bundling is planned:

- **Library MZX** — shipped. `mz pkg build math --format mzx` produces `build/math.mzx`: package name and version, format and runtime ABI versions, module metadata, an export symbol table with function signatures, and integrity information. Import resolution can use the verified library artifact directly; the [MZX build guide](/docs/mzx-build/) walks through the full pipeline.
- **Portable executable MZX** — planned. `mz build app.mz --format mzx --mode portable` will bundle the application plus every package module and transitive dependency, so the app runs offline on a machine without `~/.mozhi/packages`.

A build writes its artifact atomically: a failed build never replaces the last good artifact. Verification checks integrity and runtime ABI compatibility before an artifact is used; an executable MZX is never imported as a library.

## Dependencies and the lock file

Dependency resolution is recursive and deterministic: tags and commits resolve to exact revisions, cycles are detected and reported (PKG006), duplicate requirements are deduplicated, and conflicts produce structured errors instead of guesses (PKG015). The result is recorded in the scope's `pkg.json` (plus the legacy `~/.mozhi/installed.toml` for global installs) with name, version, source, resolved commit, and install time; projects get a `mozhi.lock` pinning the packages installed during that run. A project with a lock file rebuilds the same dependency tree from any machine. Binary MZX artifacts carry their own integrity and runtime-ABI checks at install and import time — see [binary modules](/docs/binary-modules/).

## Update and uninstall

`mz update <package>` refreshes one package; `mz update --all` refreshes every installed package; both act on the scope that owns the package and say so in their output. Uninstalling a package that another installed package depends on is refused with a clear error, and the removal is mirrored into that scope's `pkg.json`.

Since **3.14.1** update invalidates only the affected source's own Git-cache
entry (it no longer deletes the whole cache), and every cache entry is
validated before use: an entry is used only when git resolves its HEAD and
the entry is a non-bare clone with a checked-out worktree. Degraded states
— a partially initialized or empty directory, a bare clone, a snapshot
without `.git`, even a regular file at the cache path — are repaired by
re-cloning that entry only; other cache entries and installed packages are
never touched. Updates install through the same staging + atomic-rename
transaction as installs, so a failed update always preserves the previous
installation. The root-cause analysis for the 3.14.0 PKG002 reports lives
in the compiler repository at `docs/PKG002_ROOT_CAUSE.md`.

## Publishing workflow

Publishing stays a manual Git operation — the toolchain never pushes on your behalf:

1. `mz pkg create mypackage` scaffolds the manifest, source, and tests.
2. Implement the package and its tests.
3. Build and verify locally: `mz pkg build`, `mz pkg verify`, `mz pkg inspect`.
4. Commit and tag the repository (`v1.0.0`).
5. Push to GitHub or any Git host.

Consumers then run `mz i github:user/mypackage@v1.0.0` (or `mz i -g …` for a machine-wide install). A repository may also ship a pre-built MZX artifact; the installer verifies its manifest, integrity, format, and ABI before preferring it over a source build, and falls back to a source build when the artifact is missing or incompatible.

## Security rules

Package installation must never execute arbitrary repository scripts as part of fetching or resolving a package. Concretely: package source code, shell scripts, install hooks, and manifest-provided commands are never run automatically. Git URLs are validated, archive extraction rejects path traversal and unsafe entries, installed trees are checked for unexpected symlinks, installs are atomic, MZX artifacts are integrity- and ABI-checked before use, and error messages never expose credentials or tokens.

## Error reference

Structured package errors follow the unified diagnostics registry, each with a code, a cause, and a suggested fix:

| Code | Meaning |
| --- | --- |
| PKG001 | Installation failed |
| PKG002 | Invalid manifest |
| PKG003 | Package not found |
| PKG004 | Dependency resolution failed |
| PKG005 | Version not found |
| PKG006 | Circular dependency |
| PKG007 | Git unavailable |
| PKG008 | Package already installed |
| PKG009 | Package import failed |
| PKG010 | Exported symbol not found |
| PKG011 | Private symbol access |
| PKG012 | MZX verification failed |
| PKG013 | Runtime ABI mismatch |
| PKG014 | Invalid library package |
| PKG015 | Dependency conflict |
| PKG016 | Package integrity failure |

## Implementation milestones

| Milestone | Scope | Status |
| --- | --- | --- |
| M1 Package infrastructure | Manifest parser, package roots (`./.pkg` + `~/.mozhi/packages`), pkg.json registries, Git URL parser and installer, CLI commands | Shipped in 3.14.0 |
| M2 Source imports | Module resolution, `pub` visibility, namespace, alias, and selective imports, dependency resolution | Shipped in 3.14.0 |
| M3 MZX libraries | Library artifacts, export symbol metadata, ABI checks, loaders | Shipped in 3.15.x |
| M4 Build integration | Source and MZX package builds, native builds with dependencies, portable bundling, offline execution | Partial: source builds and offline install shipped; MZX bundling planned |
| M5 Quality and release | Security tests, platform validation, performance, documentation, regression, version bump | In progress |

Core test suites (32 package-manager checks plus the 23-check resolver suite) use temporary local Git repositories, so the package tests do not require network access.

## Related documentation

Read [mz lib](/docs/mz-lib/) to discover and review community packages, [imports and modules](/docs/imports/) for the language-level module interface, [errors](/docs/errors/) for the structured diagnostics registry, and [installation](/docs/installation/) for installing a Mozhi distribution.
