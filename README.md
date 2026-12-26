# Mozhi

**Mozhi (மொழி)** is a programming language built around a simple idea: code should be easy to read, write, and understand.

This README is a language user guide. It covers installing Mozhi, writing programs, using the CLI, and understanding the current execution engines. The latest documented Mozhi source release is **3.20.0** (native backend optimizer evolution); the newest release carrying installer-delivered platform binaries is **v3.18.0** — always check the [release map](https://mozhi-doc.mozhicb.workers.dev/docs/releases/) for what each channel actually contains.

## Install Mozhi

Install the latest published release:

```sh
curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh
```

The jsDelivr CDN serves the installer from the `main` branch of the `crossberry-in/mz-docs` repository. Cloudflare Worker origin fallback:

```sh
curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh
```

The installer detects the operating system, libc, and CPU architecture, verifies the downloaded binary with SHA-256 checksums, and installs `mozhi` and the `mz` shortcut into `~/.local/bin` by default.

After installation, open a new terminal or refresh your shell command lookup:

```sh
hash -r
mz --version
mozhi --version
```

If the command is not found, ensure `$HOME/.local/bin` is in your `PATH`.

## Your first program

Create a file named `hello.mz`:

```mozhi
echo("Hello, world!")

let answer = 6 * 7
echo(answer)
```

Run it:

```sh
mz hello.mz
```

You can use `mozhi` instead of `mz` if that is the command available in your installation.

Expected output:

```text
Hello, world!
42
```

## Variables and values

Use `let` to declare a variable:

```mozhi
let width = 12
let height = 8
let area = width * height

echo(area)
```

The current experimental native scalar baseline includes:

- **Number** — numeric values and scalar arithmetic.
- **Bool** — boolean values.
- **String** — literal strings, including printing a string literal.

Example arithmetic:

```mozhi
let subtotal = 20 + 5
let doubled = subtotal * 2
let average = (10 + 20) / 2

echo(doubled)
echo(average)
```

Use parentheses to make the intended order of calculations clear. Exact overflow, division, and numeric edge-case behavior may depend on the execution engine and release.

## Functions

Define a function with `fn`, parameters, braces, and `return`:

```mozhi
fn add(a, b) {
    return a + b
}

echo(add(3, 4))
```

A function can call another function:

```mozhi
fn square(n) {
    return n * n
}

fn sum_of_squares(a, b) {
    return square(a) + square(b)
}

echo(sum_of_squares(3, 4))
```

Function bodies use braces. Do not put a Python-style colon after the parameter list.

## Run source from stdin

The experimental native 3.11.0 CLI supports reading source from standard input:

```sh
mz - <<'MZ'
echo("Hello from stdin")
let answer = 21 * 2
echo(answer)
MZ
```

You can also pipe a file:

```sh
cat program.mz | mz -
mz - < program.mz
```

The native stdin source must be valid UTF-8 and fit within the 1 MiB source limit.

## MZX portable workflow

For a toolchain version that supports the portable MZX commands, the workflow is:

```sh
# Build a portable MZX artifact
mz build app.mz --format mzx --mode portable -o app.mzx

# Inspect and verify the artifact
mz inspect app.mzx
mz verify app.mzx

# Run the portable artifact
mz app.mzx

# Build a native executable from the artifact
mz build app.mzx --format bin --mode native -o app

# Run the executable
./app
```

MZX format and ABI compatibility depend on the producing and consuming toolchain. Inspect and verify artifacts before relying on them across versions or platforms.

## Imports and packages

A complete module and package workflow is a planned part of Mozhi's development.

The experimental native 3.11.0 toolchain does **not** currently establish local imports, remote Git package installation, or package imports as supported features. Do not assume commands such as `mz install` or `mz pkg add` are available in your installed release. Check that release's CLI help and documentation before using them.

The intended package design includes Git sources, version tags or pinned commits, a manifest, a lock file, and a local package cache. Fetching a dependency should be explicit; importing a module should not silently access the network.

## Know your execution engine

Mozhi has distinct execution environments:

- **Experimental native 3.11.0:** a limited scalar implementation using a compiler, typed MIR, verification, and native execution pipeline.
- **Historical interpreter releases:** a separate runtime with a different feature set. Features shown in legacy interpreter examples are not automatically supported by the native compiler.

The native scalar baseline does not establish support for general arrays, objects, first-class null, dynamic strings, imports, exceptions, filesystem APIs, subprocesses, HTTP, or JSON. Closures, callbacks, dynamic dispatch, default arguments, and variadic functions are also not established native 3.11.0 capabilities.

Unsupported features should produce clear errors. Do not assume the compiler silently switches to another runtime.

## Learn more

- [Mozhi documentation](https://mozhi-doc.mozhicb.workers.dev/)
- [Installation guide](https://mozhi-doc.mozhicb.workers.dev/docs/installation/)
- [Quick start](https://mozhi-doc.mozhicb.workers.dev/docs/quick-start/)
- [Variables and values](https://mozhi-doc.mozhicb.workers.dev/docs/variables/)
- [Functions](https://mozhi-doc.mozhicb.workers.dev/docs/functions/)
- [Native toolchain](https://mozhi-doc.mozhicb.workers.dev/docs/native-toolchain/)
- [Imports and modules](https://mozhi-doc.mozhicb.workers.dev/docs/imports/)
- [Package manager](https://mozhi-doc.mozhicb.workers.dev/docs/package-manager/)
- [mz lib — package directory](https://mzlib.vercel.app/)
- [mz lib guide](https://mozhi-doc.mozhicb.workers.dev/docs/mz-lib/)
- [Roadmap](https://mozhi-doc.mozhicb.workers.dev/docs/roadmap/)

## Contributors

- [crossberry-in](https://github.com/crossberry-in)
- [mozhi-cb](https://github.com/mozhi-cb)
