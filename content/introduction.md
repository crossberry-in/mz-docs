---
title: Introduction
description: A small language. A world of possibilities.
section: Getting started
icon: book
order: 1
---
Welcome to **Mozhi** — a programming language built around a simple idea: code should be easy to read, write, and understand. Whether you're exploring your first program or experimenting with native compilation, you're in the right place.

## Meet Mozhi

Mozhi (மொழி) means “language” in Tamil. It's a space for curious minds to turn ideas into programs, one small step at a time.

These docs help you find your way around the language, understand the current toolchain, and build a strong foundation before going further.

## Your first program

A little code goes a long way. Save the following as `hello.mz`:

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

You should see `Hello, world!` followed by `42`. No project scaffolding required.

![A terminal window running mz hello.mz with the released 3.16.0 CLI, printing Hello, world! followed by 42](/images/term-hello.svg)

## Find your path

Start with installation if you're new here. Already have Mozhi on your machine? Jump into the quick start and write something small. The [user's guide](/docs/user-guide/) covers the everyday workflow, and [understanding Mozhi code](/docs/understanding-coding/) shows how the language fits together. To embed Mozhi in a browser or JavaScript application, see the [WebAssembly SDK guide](/docs/wasm/).

## A note on versions

The latest documented Mozhi release is **3.16.0**. Mozhi has more than one execution engine, and release numbers alone do not imply that every execution engine has the same feature set.

The limited scalar native baseline recorded in these pages is the experimental **3.11.0** toolchain. This is a historical, verified baseline—not a claim that 3.16.0 has identical capabilities. Check the release notes and CLI help for the exact features included in your installed 3.16.0 distribution. See the roadmap before choosing an execution engine.
