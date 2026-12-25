---
title: mz lib
description: Discover Mozhi packages, inspect publisher and release data, use the Playground and run real Mozhi programs online.
section: Development
icon: package
order: 22
---

[mz lib](https://mzlib.vercel.app/) is the public package directory and developer platform for the **Mozhi** programming language. It provides package discovery, package verification/submission, publisher pages, package release information, an in-browser Playground and **Mz Run**.

## Main areas

- **Home:** featured packages, package categories, statistics and search.
- **Library browser:** searchable and sortable package catalogue with category filters.
- **Package pages:** package overview, install command, metadata, related packages, README, files, release assets and download history.
- **Developer directory:** publisher profiles, public repositories, published packages and community reactions.
- **Submit:** verify a public GitHub repository and submit a package record for review.
- **Playground:** browser editor with explicit Build, Run and Build & Run actions against the configured isolated Mozhi runner.
- **Mz Run:** a single-click online Mozhi source runner with real stdout, stderr, exit code, execution duration and toolchain version.

## Package record and verification

A package record can include its name, version, description, owner, category, tags, repository identity, manifest path, source entry, package type, MZX module name, ABI, supported platforms, release assets, verification state and timestamps.

Source packages and binary MZX packages are different:

- **Source package:** a Mozhi manifest and importable `.mz` source entry.
- **Binary-only MZX package:** a module name, ABI, exports and versioned release artifacts. Installation must select a compatible platform artifact.
- **Monorepo package:** a package may live in a subdirectory or selected ref of a repository.
- **Unverified or sample record:** not equivalent to a verified package and must not be presented as approved.

The verifier checks the real public GitHub repository, manifest, declared source entry and/or required MZX release assets. It does not trust package metadata supplied by the submission form. Verification is time-specific and is not a security audit. Review source code and release assets before installing.

## Browse the live package catalogue

The public site is:

- [mz lib home](https://mzlib.vercel.app/)
- [Library browser](https://mzlib.vercel.app/library/)
- [Package API](https://mzlib.vercel.app/api/packages)
- [Search API](https://mzlib.vercel.app/api/search?q=)
- [Category API](https://mzlib.vercel.app/api/categories)
- [Developer directory](https://mzlib.vercel.app/developers/)
- [Submit a package](https://mzlib.vercel.app/submit/)

The package catalogue is live and can change independently of this documentation. A point-in-time list from the inspected catalogue is available in [mz lib package catalogue](/docs/mz-lib-catalog/).

## Public JSON API

All public API responses use a consistent envelope containing `success`, `data`, `meta` and `error` where applicable. Metadata identifies the data mode and the engine used for the request.

| Method and route | Purpose |
|---|---|
| `GET /api` | API endpoint index. |
| `GET /api/health` | Health and data-mode status, including a Mozhi engine self-test. |
| `GET /api/packages` | Package records; supports a category filter. |
| `GET /api/packages/{name}` | One package record and related packages. |
| `GET /api/packages/{name}/downloads` | Release-asset download totals and recorded history. |
| `GET /api/search` | Search with query, category, sort, page and per-page parameters. |
| `GET /api/categories` | Category index. |
| `GET /api/developers` | Publisher list and package counts. |
| `GET /api/developers/{login}` | Publisher profile, public GitHub repositories and packages. |
| `GET /api/developers/{login}/reactions` | Like/dislike totals and the caller's vote. |
| `POST /api/developers/{login}/reactions` | Set a like, dislike or clear the caller's vote. |
| `POST /api/submit/verify` | Verify a repository URL and preview the package record. |
| `POST /api/submit` | Submit a verified preview for review; new submissions remain unverified until reviewed. |
| `GET /api/playground/status` | Playground runner availability and limits. |
| `POST /api/playground/execute` | Explicit Build, Run or Build & Run request. |
| `GET /api/run/status` | Mz Run availability, provider, version and limits. |
| `POST /api/run/execute` | Execute Mozhi source and return real execution results. |
| `GET /api/run/probe` | Runner capability and toolchain probe. |
| `GET /api/run/selftest` | Live provider examples and a negative test. |

Use the API's actual response and HTTP status. A failed verification, unavailable runner or provider error is not a successful package submission or execution.

### Search examples

```sh
curl -fsS https://mzlib.vercel.app/api/packages
curl -fsS 'https://mzlib.vercel.app/api/search?q=json'
curl -fsS 'https://mzlib.vercel.app/api/packages/mz-json'
curl -fsS https://mzlib.vercel.app/api/categories
```

Search supports relevance, updated and name sorting, plus pagination. The server uses the Mozhi ranking implementation where the interpreter is available and reports the Node fallback honestly when it is used.

## Submit a package

1. Open [Submit](https://mzlib.vercel.app/submit/).
2. Enter a public GitHub repository URL.
3. Run verification and inspect the returned package details.
4. Submit the verified preview.
5. The submitted record is marked unverified until reviewed.

The service re-verifies the repository on submission. A successful form submission does not mean the package has been security-audited or approved. Packages should have a valid Mozhi manifest, a valid package name and semantic version, a description, and a real source entry or valid MZX release metadata.

## Package pages and download information

Package pages group information into overview, downloads, files and releases:

- **Overview:** description, version, publisher, install command, category, tags, verification state and README.
- **Downloads:** release-asset lifetime counts and a recorded daily history. Today/week/year values are derived from recorded history; older windows are labelled from the first recorded day. Source-only packages may have no downloadable release counter.
- **Files:** repository tree, restricted to the package directory for monorepos, with links to GitHub.
- **Releases:** GitHub release notes and assets, including platform-labelled MZX artifacts.

Download numbers are GitHub release-asset counts, not a count of every source clone or package import.

## Publisher profiles and reactions

Publisher pages combine public GitHub profile information, public repositories and the packages associated with that publisher. Visitors can submit one like/dislike reaction per visitor identity and change or clear their vote. Reactions are community signals, not security or quality certification.

## MZ Playground

The [Playground](https://mzlib.vercel.app/playground/) is an in-browser editor for Mozhi programs. It offers explicit **Build**, **Run** and **Build & Run** actions and separate build output, program output and error panels.

- Editing code does not execute it.
- Execution begins only after an explicit action.
- The configured isolated runner validates the request and runs the actual Mozhi toolchain in a fresh temporary environment with resource limits.
- If the isolated runner is unavailable, the service may use its configured OnlineCompiler provider fallback. The page/status must identify the active provider; when no provider is configured, execution is unavailable rather than simulated.
- The playground examples are source files and should be tested against the real toolchain.

## Mz Run

[Mz Run](https://mzlib.vercel.app/run/) is a separate, simpler online runner. It provides a code editor, Run action, output and error panels, exit code, duration and the version reported by the real toolchain.

Request shape:

```json
{ "code": "echo(\"Hello from Mozhi\")" }
```

The execution response includes real stdout, stderr, exit code, language/runtime identity, toolchain version and duration. Source size, request rate, concurrency and provider timeouts are limited. The service rejects invalid input and reports provider/toolchain failures; it does not fabricate successful output.

## Execution safety and privacy boundaries

- Only Mozhi source is accepted by the execution endpoints; they are not general-purpose shell endpoints.
- Runs happen only after a user action, not while typing.
- The runner uses a fresh temporary workspace and enforces time/resource limits.
- The isolated runner is configured without program network access.
- Source size, request rate and concurrency are limited.
- Provider credentials and private data-store credentials remain server-side and must never be embedded in browser code or public documentation.
- Package README content is escaped before rendering.
- Public package submissions are re-verified and begin as unverified records.

## Install a package

After reviewing the package page and compatibility, use the install command shown there. Common source/MZX repository form:

```sh
mz i github:mozhi-cb/mz-http
```

The package directory provides discovery and metadata; package installation and module loading are performed by the compatible Mozhi CLI. See [Package manager](/docs/package-manager/) and [Binary modules](/docs/binary-modules/) for source installs, version pins, dependency handling and MZX ABI/platform checks.

## Related links

- [mz lib](https://mzlib.vercel.app/)
- [Playground](https://mzlib.vercel.app/playground/)
- [Mz Run](https://mzlib.vercel.app/run/)
- [Package catalogue snapshot](/docs/mz-lib-catalog/)
- [Mozhi documentation](https://mozhi-doc.mozhicb.workers.dev/)
- [Mozhi source repository](https://github.com/crossberry-in/mozhi)
- [mz lib source repository](https://github.com/crossberry-in/Library)
