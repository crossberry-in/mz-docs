---
title: WebAssembly
description: Run Mozhi in browsers and Node.js with the @crossberry/mozhi-wasm SDK.
section: Development
icon: code
order: 13
---

The **`@crossberry/mozhi-wasm`** package provides a WebAssembly SDK for running Mozhi from JavaScript. It is separate from the native `mz` / `mozhi` command-line installer: installing or using the WASM SDK does not replace the native CLI or change its release channel.

- npm: [`@crossberry/mozhi-wasm`](https://www.npmjs.com/package/@crossberry/mozhi-wasm)
- Distribution repository: [`crossberry-in/mozhi-wasm`](https://github.com/crossberry-in/mozhi-wasm)
- Source and release workflow: [`crossberry-in/mz-docs`](https://github.com/crossberry-in/mz-docs)

## Install from npm

For Node.js projects or bundler-based applications:

```bash
npm install @crossberry/mozhi-wasm
```

Use the package's published README and TypeScript declarations for the exact entry points and options of the installed version. Keep the package version pinned in production applications.

## Browser usage from a CDN

The SDK can also be loaded directly in a browser without npm, a bundler, a Node.js server, or a backend. Use version-pinned jsDelivr URLs so an application does not silently change when a new release is published.

UMD / classic script example:

```html
<script src="https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.18.2/dist/mozhi.min.js"></script>
<script>
  Mozhi.create({
    wasmURL: "https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.18.2/dist/mozhi.wasm"
  }).then(async (mz) => {
    const result = await mz.run('print("Hello Mozhi!")');
    console.log(result.stdout);
    console.error(result.stderr);
  }).catch(console.error);
</script>
```

Replace `v3.18.2` with a published SDK release tag. The URL above illustrates the release layout documented by the release pipeline; verify that the selected tag and assets exist before deploying.

ES module example:

```js
import { Mozhi } from
  "https://cdn.jsdelivr.net/gh/crossberry-in/mozhi-wasm@v3.18.2/dist/mozhi.mjs";

const mz = await Mozhi.create();
const result = await mz.run('print("Hello from Mozhi WASM!")');
console.log(result.stdout);
```

## SDK API

The documented runtime factory is:

```js
const mz = await Mozhi.create({
  wasmURL,   // optional URL for the .wasm binary
  worker,    // optional worker configuration
  integrity // optional integrity configuration
});
```

The created runtime exposes these operations:

| Method | Purpose |
| --- | --- |
| `run(source)` | Execute Mozhi source and return the execution result, including stdout and stderr. |
| `runFile(...)` | Run a file through the SDK's file interface. Consult the installed version's type declarations for the exact argument shape. |
| `loadPackage(...)` | Load a package supported by the SDK. Consult the installed version's type declarations for the exact argument shape. |
| `reset()` | Reset runtime state. |
| `dispose()` | Release runtime resources when the instance is no longer needed. |

The SDK also documents helper functions such as `createFromCDN` and `verifyIntegrity`. Their exact signatures are version-specific; use the package's `mozhi.d.ts` and SDK declarations as the source of truth.

## Runtime support

The release workflow targets modern browsers and Node.js 18 or newer for the WebAssembly runtime. Because WebAssembly is portable, the same WASM build can be used across supported browser and Node.js environments; it is not a native executable for a particular CPU architecture.

The browser distribution includes JavaScript glue, the `.wasm` binary, TypeScript declarations, and worker assets. When self-hosting these files, serve the WASM asset with the `application/wasm` media type and configure the appropriate CORS policy for your deployment.

## WASM SDK vs native CLI

| Capability | WebAssembly SDK | Native CLI |
| --- | --- | --- |
| Main use | Embed Mozhi in a browser or JavaScript application | Run and build Mozhi programs from a terminal |
| Distribution | npm package or version-pinned CDN assets | Platform-specific release binary and installer |
| Platform model | Browser / Node.js WebAssembly runtime | OS and CPU-specific executable |
| Browser page integration | Yes | Not directly |
| Replaces `mz` installer | No | The CLI's own installer |

Use the [installation guide](/docs/installation/) for the native CLI. The WASM SDK is an additional integration option, not a change to the native installer.

## Integrity and release checks

Prefer version-pinned release URLs over floating branches. The release pipeline publishes SHA-256 checksums and runs a smoke test against the built WASM binary; use the matching `SHA256SUMS` file to verify downloaded distribution assets where your deployment process supports checksum verification.

For the latest published package version, API signatures, examples, and release assets, check the [npm package page](https://www.npmjs.com/package/@crossberry/mozhi-wasm) and [WASM distribution releases](https://github.com/crossberry-in/mozhi-wasm/releases).
