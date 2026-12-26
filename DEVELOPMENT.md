# Development

How to develop the **Mozhi documentation site** (this repository). For the language/toolchain itself, see [DEVELOPMENT guide on the site](https://mozhi-doc.mozhicb.workers.dev/docs/development/).

## Stack

- Next.js 16, React 19, static export (`output: 'export'`, trailing slashes).
- Content: Markdown in `content/` parsed with gray-matter; navigation/outline/search derived automatically (`lib/docs.mjs`).
- Deployment: Cloudflare Workers static assets (`wrangler.jsonc`, publishes `./out`) plus a GitHub Pages workflow fallback; both read the same `out/` export.
- Fonts and figures are self-hosted under `public/`.

## Commands

| Command | Purpose |
| --- | --- |
| `npm ci` | Install pinned dependencies |
| `npm run dev` | Local server on `:3000` |
| `npm test` | Full suite: metadata, links, figures, canonical URL, installer e2e, error-code registry |
| `npm run build` | Static export to `out/` (runs the installer sync first) |
| `npm run sync` | Refresh `public/install.sh` from the root `install.sh` (mandatory after editing the installer) |
| `python3 scripts/update-activity.py` | Regenerate `public/api/*.json` (needs network; CI provides the token) |

## Content conventions

- One page = one file in `content/<slug>.md`; frontmatter carries `title`, `description`, `section`, `icon`, `order`.
- `order` values are unique across the whole site; new pages take the next free slot in their section rather than renumbering existing pages.
- The `##` headings become the page outline and the URL fragments; keep them stable — external links may point at them.
- Figures: SVG files in `public/images/`, referenced by absolute path (`/images/...`), each embedded by exactly one guide, each carrying `role="img"` and an aria label.
- Terminology discipline: interpreter profile vs experimental MIR toolchain vs bytecode VM vs WASM host are distinct; the [platform overview](https://mozhi-doc.mozhicb.workers.dev/docs/platform-overview/) is the reference map.

## Test suite map (`tests/docs.test.mjs`, `tests/install-sh.test.mjs`)

| Test | Guards |
| --- | --- |
| metadata complete & ordered | 23+ docs, unique `order`, frontmatter completeness |
| guide set coverage | the everyday-workflow guides exist |
| fonts wired | self-hosted fonts referenced by layout/CSS |
| heading fragments | predictable URL anchors |
| internal links resolve | every `/...` link in content |
| figure assets | exist, valid SVG, none orphaned |
| Cloudflare asset config | wrangler settings, `.gitignore`, `public/install.sh` present |
| canonical URL | workers.dev used; retired domains absent |
| error-code registry | mirror completeness and family mapping |
| installer e2e | platform detection, pinning, checksum fail-closed, release-base rules, uninstall, upgrade restore, `--help`, public copy byte-identity |

## Local verification before pushing

```sh
npm test && npm run build
```

Then preview `out/` (any static file server) and check: navigation, search, mobile layout, code blocks, and that every changed page renders with its figures.

## What not to do

- Do not introduce a new documentation framework or reorganize `content/` — the deployment and navigation architecture is fixed.
- Do not edit `public/install.sh` directly; edit the root `install.sh` and run `npm run sync`.
- Do not commit generated artifacts (`out/`, activity JSON, temporary files).
- Do not expose secrets — the activity workflow reads its token from repository settings at build time; nothing token-bearing belongs in this repo.
