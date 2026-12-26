# Contributing

Thanks for improving Mozhi. This guide covers both halves of the project: the documentation site (this repository) and the language/toolchain repository (`crossberry-in/mozhi`). The binding rules for AI coding agents are in the [agent development policy](https://mozhi-doc.mozhicb.workers.dev/docs/agent-policy/) — human contributors are expected to follow the same sequence.

## The change sequence (every contribution)

1. Inspect the existing implementation.
2. Identify the affected components.
3. Preserve existing APIs, routes, URLs and formats.
4. Implement the smallest compatible change.
5. Add tests.
6. Run the regression tests.
7. Verify package compatibility where relevant.
8. Update the documentation.
9. Update the changelog.
10. Prepare the release notes (maintainers, via the release process).

Breaking changes are avoided; when one is unavoidable it needs a migration path ([MIGRATION.md](MIGRATION.md)) and explicit release-notes language. Command behavior never changes silently.

## Documentation site (this repository)

```sh
npm ci
npm run dev      # local server on :3000
npm test         # metadata, links, figures, installer e2e, error registry
npm run build    # static export to out/
```

Content lives in `content/*.md` with frontmatter `title`, `description`, `section` (one of `Getting started`, `Language`, `Development`, `Resources`), `icon` and `order` (unique across all pages). The navigation, search index and page outlines are generated from these files; the introduction is the home page.

Rules the test suite enforces (and writers should keep anyway):

- every internal link resolves (`/docs/<slug>/`, `/images/...`, `/errors/...`);
- every figure under `public/images/` is embedded by exactly one guide;
- headings are `##`-level and produce unique URL fragments;
- the installer (`install.sh`) and `public/install.sh` stay byte-identical (`npm run sync` after editing the root script);
- the canonical workers.dev URL is used, not retired domains;
- no planned feature is documented as implemented; performance claims cite committed evidence.

## Language and toolchain (`crossberry-in/mozhi`)

Start with the [development guide](https://mozhi-doc.mozhicb.workers.dev/docs/development/) — the verified repository layout, build commands, testing methodology and the optimizer/backend invariants. In short:

- prefer `.mz` for new core functionality (the native backend and selfhost frontend are the pattern);
- differential/property tests for optimizer work, boundary tests for numeric work;
- a MIR verification failure emits no artifact — fail closed;
- performance claims require a committed benchmark run (`benchmarks/native_evolution.py`);
- run `python3 tests/native_evolution_test.py` before proposing backend changes.

## Issues and pull requests

[Open an issue](https://github.com/crossberry-in/mozhi-doc/issues/new) with the affected page or component, the problem, and the expected behavior. For language runtime issues include the exact release (`mz --version`), platform, and a minimal example. Pull requests keep the change sequence above and list which tests were executed — a PR note like "tests pass" without the commands is not reviewable evidence.

## Changelog discipline

User-facing changes update the relevant `content/` page and this repository's [CHANGELOG.md](CHANGELOG.md). Language/toolchain changes are recorded in the mozhi repository's changelog; the site's changelog only mirrors verified summaries with links.
