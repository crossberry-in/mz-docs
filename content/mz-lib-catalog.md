---
title: mz lib package catalogue
description: Package catalogue snapshot and verified versus unverified status from the mz lib data index.
section: Resources
icon: package
order: 18
---

This page records the package catalogue snapshot inspected from the private data index used by [mz lib](https://mzlib.vercel.app/). It is a point-in-time reference, not a replacement for the live catalogue.

<text>Snapshot metadata in the repository: 23 December 2026 · 43 records · 41 verified records · 1 sample record.</text>

The catalogue is updated independently of this documentation. Open mz lib for current versions, release assets, platform metadata, files and download information. A verified listing means that the catalog's repository and manifest checks passed; it is not a security audit.

## Package records

| Package | Version | Category | Description |
|---|---:|---|---|
| crolly | 0.2.0 | Web & Search | Search engine and web crawler MZX module. |
| datetime | 0.1.0 | Dates & Time | Sample record only; not verified. |
| geom | 1.0.0 | Math | Geometry, distances, circles, triangles, volumes and interpolation. |
| Input | 1.0.0 | Terminal & Input | Terminal input and validation helpers; MZX module. |
| linker | 0.4.0 | Machine Learning | CPU neural-network primitives; MZX module. |
| mathx | 1.0.0 | Math | GCD/LCM, integer square root, powers, digit functions, factorial and Fibonacci. |
| mozhi-thrift | 0.1.1 | Data Formats | Thrift Binary and Compact protocols; MZX module. |
| mz-http | 2.0.0 | Networking | Fail-closed HTTP client helpers; MZX module. |
| mz_array | 1.0.0 | Data Structures | Array manipulation. |
| mz_base64 | 1.0.0 | Data Formats | Base64 and URL-safe Base64 codecs. |
| mz_cli | 1.0.0 | Terminal & Input | Command-line argument parsing. |
| mz_collections | 1.0.0 | Data Structures | Stack, queue, counter and set. |
| mz_convert | 1.0.0 | Utilities | Safe number parsing, base conversion and formatting. |
| mz_csv | 1.0.0 | Data Formats | CSV state machine with quoted fields and embedded separators/newlines. |
| mz_env | 1.0.0 | System | Environment variable access. |
| mz_fs | 1.0.0 | System | Fail-closed wrappers over sandboxed filesystem access. |
| mz_hash | 1.0.0 | Security | Hash, HMAC, HKDF and comparison helpers. |
| mz_hex | 1.0.0 | Data Formats | Hexadecimal encoding and decoding. |
| mz_io | 1.0.0 | System | Line-oriented text I/O. |
| mz_iter | 1.0.0 | Data Structures | Higher-order map, filter, reduce and iteration helpers. |
| mz_json | 1.0.0 | Data Formats | Fail-closed JSON parsing, querying and merging. |
| mz_object | 1.0.0 | Data Structures | Object/map path, merge and transform utilities. |
| mz_optional | 1.0.0 | Data Structures | Option/some-none values. |
| mz_path | 1.0.0 | System | POSIX-style path manipulation. |
| mz_result | 1.0.0 | Data Structures | Ok/error result values. |
| mz_string | 1.0.0 | Data Structures | String manipulation. |
| mz_toml | 1.0.0 | Data Formats | TOML subset parser and emitter. |
| mz_url | 1.0.0 | Networking | URL parsing and building. |
| mz_uuid | 1.0.0 | Security | UUID v4 generation and helpers. |
| mz_validate | 1.0.0 | Security | Common string-format validation. |
| mz_version | 1.0.0 | Utilities | Semantic-version parsing, comparison, sorting and constraints. |
| mz_yaml | 1.0.0 | Data Formats | YAML subset parser and emitter. |
| numfun | 1.0.0 | Math | Number theory and recreational mathematics. |
| primes | 1.0.0 | Math | Prime, twin-prime, Goldbach and Mersenne-prime utilities. |
| olis | 0.1.0 | Utilities | Pure-Mozhi terminal animation effects; unverified in this snapshot. |
| cbmix-agent | 1.0.0 | Agent Tools | Cbmix session, todo, usage and provider-catalog helpers. |
| cbmix-ui | 1.0.0 | UI & Theme | Cbmix theme tokens, SSE event kinds and contrast helpers. |
| finance | 1.0.0 | Math | Compound growth, loan payments, rates, ROI and CAGR. |
| calendar | 1.0.0 | Dates & Time | Calendar arithmetic, weekdays, business days and ISO weeks. |
| stats | 1.0.0 | Math | Scalar statistics, estimators, z-scores and Gaussian functions. |
| trig | 1.0.0 | Math | Trigonometry, degree forms, hypot and law of cosines. |
| encoding | 1.0.0 | Data Formats | Numeric base conversion and digit utilities. |
| bitwise | 1.0.0 | Utilities | Bit operations, shifts, rotations, popcount and Gray code. |

## Source and MZX package types

The catalog contains different package shapes:

- **Source libraries:** include a Mozhi manifest and `.mz` entry source. They are installed from the Git repository and imported by their package/module name.
- **Binary-only MZX libraries:** declare a module name, ABI, export metadata and release artifacts. The installer must select a compatible platform artifact.
- **Monorepo packages:** may use a repository subdirectory/ref selector; the package's own manifest and source path remain authoritative.
- **Unverified/sample records:** must not be treated as approved install recommendations. Check the live record and source repository before use.

Some records in this snapshot describe libraries designed around the experimental 3.12 native scalar profile. Their descriptions do not promise compatibility with every interpreter, native compiler or WASM runtime.

## Install examples

Use the install command shown on the live package page. Examples from the inspected catalogue include:

```sh
mz i github:mozhi-cb/mz-http
mz i github:mozhi-cb/Linker
mz i github:mozhi-cb/mozhi-thrift
mz i github:mozhi-cb/olis
```

The `olis` record above was unverified in the snapshot; do not install it as a verified package on the strength of this page.

## Live catalogue and APIs

- [Browse packages](https://mzlib.vercel.app/library/)
- [Search packages](https://mzlib.vercel.app/api/search?q=)
- [Package API](https://mzlib.vercel.app/api/packages)
- [Category API](https://mzlib.vercel.app/api/categories)
- [Publisher directory](https://mzlib.vercel.app/developers/)
- [Submit a package](https://mzlib.vercel.app/submit/)

The package catalogue is managed by the mz lib application. Its private data-store credentials and internal repository details are not public documentation and must never be copied into this site.
