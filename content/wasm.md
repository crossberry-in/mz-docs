---
title: WebAssembly
description: Run Mozhi in browsers and Node.js with the @crossberry/mozhi-wasm SDK.
section: Development
icon: code
order: 13
---

The **`@crossberry/mozhi-wasm`** package provides a WebAssembly runtime and JavaScript SDK for running Mozhi source in browsers and Node.js. It is separate from the native `mz` CLI installer. Installing the WASM package does not replace, upgrade or modify the native CLI.

- npm package: [`@crossberry/mozhi-wasm`](https://www.npmjs.com/package/@crossberry/mozhi-wasm)
- Mozhi source: [`crossberry-in/mozhi`](https://github.com/crossberry-in/mozhi/tree/main/wasm)
- Primary CDN distribution: [`crossberry-in/mozhi-wasm`](https://github.com/crossberry-in/mozhi-wasm)
- Legacy source mirror: [`crossberry-in/mozhi`](https://github.com/crossberry-in/mozhi/tree/main/wasm)
- Release automation and documentation: [`crossberry-in/mz-docs`](https://github.com/crossberry-in/mz-docs)

The source package manifest currently identifies version **3.19.2** and Node.js **18 or newer**. For the version actually published to npm, use the npm page and lock the version in your application.

## Install from npm

```sh
npm install @crossberry/mozhi-wasm
```

ES module usage:

```js
import Mozhi from "@crossberry/mozhi-wasm";

const mz = await Mozhi.create();
const result = await mz.run('print("Hello from Mozhi!")');

console.log(result.stdout);
if (!result.ok) console.error(result.error);
await mz.dispose();
```

For the SDK helper entry:

```js
import { Mozhi, createFromCDN, verifyIntegrity } from "@crossberry/mozhi-wasm/sdk";
```

Use the package's installed TypeScript declarations as the exact API contract for the version in your lockfile.

## Browser usage from a CDN

The SDK supports classic script/UMD, ES modules and Web Workers. Pin an exact published tag; do not use a floating `latest` URL.

Classic script:

```html
<script src="https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.19.2/dist/mozhi.min.js"></script>
<script>
  Mozhi.create().then(async (mz) => {
    const result = await mz.run('print("Hello Mozhi!")');
    console.log(result.stdout);
    if (!result.ok) console.error(result.error);
    await mz.dispose();
  }).catch(console.error);
</script>
```

ES module:

```js
import { Mozhi } from
  "https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.19.2/dist/mozhi.mjs";

const mz = await Mozhi.create();
const result = await mz.run('print("Hello from Mozhi WASM!")');
console.log(result.stdout);
```

SDK helper with explicit version pinning:

```js
import { createFromCDN } from
  "https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.19.2/sdk/mozhi-sdk.mjs";

const mz = await createFromCDN({ version: "v3.19.2", worker: true });
const result = await mz.run('print("Worker runtime")');
console.log(result.stdout);
```

Before deploying, confirm that the selected tag exists and contains the requested assets. The CDN distribution uses the root `dist/` layout; the legacy source mirror uses `mozhi/wasm/dist/`.

## Runtime API

`Mozhi.create(options?)` returns a promise for a runtime instance.

| Method/property | Purpose |
|---|---|
| `run(source)` | Compile and execute source; returns a structured result. |
| `runFile(url)` | Fetch a `.mz` file and execute it; Node.js also accepts filesystem paths. |
| `loadPackage(data)` | Register virtual package source for package imports. |
| `reset()` | Clear registered packages and captured output. |
| `diagnostics()` | Report WASM/SDK versions, worker status, memory size and present ABI exports. |
| `dispose()` | Terminate the worker when worker mode is enabled. |
| `version` | Version reported by the WASM binary. |
| `isWorker` | Whether execution is running in a Web Worker. |
| `Mozhi.version` | Static SDK JavaScript release version. |

The result includes `ok`, `stdout`, `error`, `value`, `exitCode` and `durationMs`. A compile/runtime failure sets `ok: false`. Since 3.19.0, a WASM trap is also converted into a structured failure result with `exitCode: -1`, rather than escaping as an unhandled JavaScript exception.

## Runtime options

| Option | Type | Purpose |
|---|---|---|
| `wasmURL` | string | Override the WASM binary URL. |
| `wasmBinary` | ArrayBuffer or Uint8Array | Supply preloaded binary bytes and skip fetching. |
| `worker` | boolean | Run the VM in a Web Worker; default is false. |
| `workerURL` | string | Override the worker script location. |
| `integrity` | string | Supply the Subresource Integrity hash for the WASM binary. |
| `timeoutMs` | number | WASM fetch timeout; default is 30000 ms. |

The SDK's `createFromCDN({ version, ... })` requires an exact version tag and rejects `latest`. It constructs the pinned binary and worker URLs. `verifyIntegrity(binary, { version })` checks the binary against the `SHA256SUMS` manifest for that release.

## Virtual package loading

`loadPackage()` accepts one `{ name, source }` record, an array of records, or a name-to-source object. The VM registers and compiles the virtual modules so that source imports can resolve without relying on a browser filesystem.

The current mozhi-fast VM can compile and execute a loaded module's top-level statements, but cross-module function calls are not yet supported. Treat this as a constrained package bridge, not full parity with the native interpreter package manager.

## What works in the browser

The WASM build runs the **mozhi-fast VM**. The documented subset includes:

- Variables and arithmetic.
- Control flow and functions.
- Strings and arrays.
- JSON built-ins.
- `print` and `echo`, captured into `result.stdout`.
- Virtual package registration through `loadPackage()`, with the module-call limitation described above.

The browser host does not provide native operating-system capabilities. Filesystem calls, subprocess execution, sockets/network operations, stdin/input, sleep, process exit and host clock built-ins such as `now` / `timestamp` are unavailable in the browser runtime and return structured errors. This is a runtime boundary, not a bug in the native CLI.

## Node.js support

The package targets Node.js 18 or newer. It provides ESM and CommonJS entry support. The CommonJS/UMD `dist/mozhi.js` entry exposes the ready/create interface under Node.js. In Node.js, `runFile()` can read local filesystem paths; URL inputs continue to use fetch.

Worker mode is intended for browser hosts with Web Worker support. Do not enable `worker: true` in Node.js or another host without a browser Worker environment.

## Self-hosting

Copy the complete `dist/` directory and, when using SDK helpers, the `sdk/` directory to a static host. No runtime backend or local interpreter binary is required.

The host should:

- Serve `.wasm` with `Content-Type: application/wasm` for streaming instantiation.
- Send suitable CORS headers when the page and assets use different origins.
- Keep the runtime, WASM binary and worker assets from the same pinned release.

If streaming instantiation cannot be used because of MIME or response constraints, the loader falls back to ArrayBuffer instantiation.

## Integrity and release validation

Use version-pinned URLs and the matching `SHA256SUMS` from the same release. The SDK offers an integrity option and `verifyIntegrity()`; the repository's tests also cover runtime smoke behavior, CDN asset status/checksums, CommonJS loading, multi-instance isolation, memory stress, TypeScript declaration structure and worker/runtime behavior.

Do not mix a checksum file from one tag with assets from another tag. The source changelog records the 3.19.0 SDK features and the 3.19.1 distribution checksum-order fix; the source package manifest currently declares 3.19.2. The exact published release and npm version should always be confirmed from their live release pages.

## WASM SDK versus native CLI

| Capability | WASM SDK | Native CLI |
|---|---|---|
| Main use | Embed Mozhi in browser/JavaScript applications | Run, inspect, build and manage Mozhi projects from a terminal |
| Runtime | WebAssembly mozhi-fast VM | Selected native/interpreter toolchain |
| Browser integration | Yes | Not directly |
| OS filesystem/process/network access | Restricted by browser host | Depends on selected CLI/runtime and permissions |
| Distribution | npm, pinned CDN or self-hosted static files | Platform-specific binary and installer |
| Replaces native `mz` | No | This is the CLI |

For native installation, use the [installation guide](/docs/installation/). For the complete language and engine boundaries, see [Mozhi platform overview](/docs/platform-overview/).
