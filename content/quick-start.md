---
title: Quick start
description: From an empty file to your first Mozhi program.
section: Getting started
icon: zap
order: 3
---
Start with a compatible installation and a text editor. These examples focus on the small scalar baseline, not advanced legacy interpreter features.

## Say hello

Create a file named `hello.mz`:

```mozhi
echo("Hello from Mozhi!")
```

Run it with `mz hello.mz`, or `mozhi hello.mz` if that is your installed command.

![A terminal window running mz hello.mz with the released CLI, printing Hello from Mozhi!](/images/term-hello.svg)

## Work with numbers

Use `let` to give a value a name:

```mozhi
let width = 12
let height = 8
let area = width * height

echo(area)
```

The output is `96`. Read the variables guide for more about the scalar value model.

![A terminal window running the numbers program with the released CLI, printing 96](/images/term-numbers.svg)

## Write a function

Named functions group a calculation so you can reuse it:

```mozhi
fn square(n) {
    return n * n
}

echo(square(7))
```

Function bodies use braces, not a Python-style colon.

## Run from stdin

The experimental native CLI supports source on stdin:

```bash
mz - <<'MZ'
echo("Hello from stdin")
let answer = 21 * 2
echo(answer)
MZ
```

Source must be valid UTF-8 and fit within the 1 MiB source limit. Stdin support and its exact command surface depend on the installed profile — run `mz --help` on your binary and see the [command reference](/docs/mz-commands/) and the [native toolchain guide](/docs/native-toolchain/).

## Keep exploring

Read [variables and values](/docs/variables/) next, or visit the [roadmap](/docs/roadmap/) to understand the boundary between current support and future plans.
