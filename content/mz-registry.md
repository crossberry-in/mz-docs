---
title: MZ registry
description: Dynamic registry configuration, publisher-qualified package identity and `mz pkg add` resolution.
section: Development
icon: server
order: 23
---

Mozhi's public package registry (MZLib) is configured dynamically: the
registry the CLI talks to is described by a small version-controlled JSON
document, and packages are identified by **publisher-qualified identities**
(`publisher/name`), never by a bare package name. This page documents the
registry configuration, the resolution rules and the commands shipped with
the `mz` CLI (native toolchain line 3.20.x, `mz pkg add` and `mz registry`).

## Dynamic registry configuration

The registry configuration document lives in the `mz-docs` repository at
[`registry.json`](https://raw.githubusercontent.com/crossberry-in/mz-docs/main/registry.json):

```json
{
  "schema_version": 1,
  "registry": {
    "name": "MZLib",
    "package_url": "https://mzlib.vercel.app",
    "enabled": true
  }
}
```

- `schema_version` — this client implements schema **1**; documents with a
  different version are rejected with a clear error.
- `registry.package_url` — the registry API base. **https only**, public
  DNS host (IP literals, single-label hosts, `.local`/`.internal` style
  reserved suffixes and private/loopback ranges are refused).
- `registry.enabled` — when `false`, package operations report `REG002`
  instead of talking to the registry.
- `registry.default_publisher` — optional; the official publisher
  namespace (the client uses `crossberry-in` when the field is absent).
- `registry.name` — display name used in CLI output.

Because the API domain comes from this document, a registry domain change
is a one-line JSON edit — no client release is required, and no MZLib
domain is hardcoded into package operations.

### Resolution and caching

Each CLI process resolves the configuration once, in this order:

1. **`MOZHI_MZLIB_URL`** — explicit API base override (hermetic tests and
   local development; it wins over everything).
2. **The live config document** — fetched from the bootstrap URL above,
   validated against the rules in this page, and cached with a TTL.
3. **The last known-good config** — the most recent *validated* document
   is kept under `$MOZHI_HOME/cache/registry-config-validated.json` and
   used when the live document is unreachable or invalid. A live document
   that fails validation never overwrites this file, so a broken config
   update cannot poison offline machines.
4. **Built-in default** — the legacy `https://mzlib.vercel.app` base, so
   behavior of CLIs from before the dynamic configuration never regresses.

`mz registry show` reports which source is in effect (live, cached,
offline or built-in default).

## Publisher-qualified package identity

A package identity is `publisher/name` — for example
`crossberry-in/datetime`, `developer-x/datetime` and `user-y/datetime`
are **three different packages**. The publisher namespace comes from the
registry record's verified owner field; package identity is therefore
unique and immutable per record, and GitHub usernames or repository URLs
alone never imply package ownership.

The official publisher is `crossberry-in` (from the registry
configuration, not hardcoded into command logic).

### Install resolution rules (`mz pkg add`)

| Command | Behavior |
| --- | --- |
| `mz pkg add datetime` | Resolves the official identity `crossberry-in/datetime` first. When it exists and is verified, the full install pipeline runs. |
| `mz pkg add datetime` (official missing) | Searches the registry for other **verified** publishers of `datetime`, lists them, and installs **nothing**. Exit code **3** means "choose a publisher explicitly and re-run". |
| `mz pkg add developer-x/datetime` | Resolves exactly that identity. Never falls back to another publisher; when the identity does not exist, the error names the exact identity (`PKG017`). |
| `mz pkg add developer-x/datetime@1.2.0` | Same, with a version pin. The registry serves the latest released version metadata; a pin that does not match reports `PKG019`. |
| `mz pkg add ./local-dir` / `pkg.mz.pkg.zip` / local paths | Routed to the classic installer unchanged. |

The alternatives report looks like:

```text
Official package not found: crossberry-in/datetime
Alternative packages found:
  1. developer-x/datetime v0.9.1 (verified)
     datetime helpers by developer-x
     platforms: linux-aarch64, linux-x86_64
  2. user-y/datetime v0.8.0 (verified)
     datetime helpers by user-y

Nothing was installed. Alternative publishers are never installed
automatically — choose one explicitly.
To install: mz pkg add developer-x/datetime
```

Unverified publishers are excluded from the alternatives list. Installing
an unverified record requires an explicit `--allow-unverified` flag
(`PKG018` otherwise). When no verified package exists for a name, the CLI
reports `Package not found: <name>` and `No verified packages were found.`

### Install pipeline

After the identity resolves, `mz pkg add` hands the exact identity to the
**existing** package-manager pipeline — release resolution, platform
artifact selection, SHA-256 verification (`PKG016`), manifest/container
identity checks and atomic installation are unchanged:

- registry metadata is checked against this machine **before download**:
  declared platforms must include the runtime's platform id (`PKG013`)
  and the artifact ABI must match the runtime ABI (`PKG020`);
- the install source is taken from the registry record's documented
  GitHub install string (`github:<owner>/<repo>[#ref]`), matching the
  registry's GitHub data mode;
- any pipeline failure is fail-closed: nothing reports success.

## Registry commands

```bash
mz registry show      # resolved configuration: name, API base, official
                      # publisher, schema, source and offline mode
mz registry status    # configuration + live health probe
mz registry refresh   # re-fetch and re-validate the configuration
mz registry verify    # trust checklist (schema, https, host, enabled,
                      # publisher, reachability)
```

## Search filters

`mz search` keeps its existing output and adds publisher-scoped filters:

```bash
mz search datetime                    # installed hits + all publishers
mz search datetime --official         # only the official publisher
mz search datetime --publisher developer-x
mz search datetime --all              # explicitly every publisher
```

Registry rows always carry the publisher identity
(`publisher/name`), and rows from the official publisher sort first.

## Configuration errors

| Code | Meaning |
| --- | --- |
| `REG001` | registry configuration invalid or unreachable on refresh (the last known-good config stays in effect) |
| `REG002` | registry disabled by its configuration |
| `REG003` | registry unreachable during a package operation |
| `PKG017` | exact publisher/name identity not found (explicit installs never fall back) |
| `PKG018` | registry record is not verified (override: `--allow-unverified`) |
| `PKG019` | requested version is not the version the registry serves |
| `PKG020` | artifact ABI is not compatible with this runtime |

The configuration document carries no credentials — it is public registry
metadata only.
