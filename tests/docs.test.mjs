import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { getDocs, getDoc, headingId, sections } from '../lib/docs.mjs';
import { families } from '../lib/error-codes.mjs';

test('documentation metadata is complete and consistently ordered', () => {
  const docs = getDocs();
  assert.equal(docs.length, 29);
  assert.equal(docs[0].slug, 'introduction');
  assert.equal(docs[0].href, '/');
  assert.equal(new Set(docs.map(d => d.slug)).size, docs.length);
  assert.equal(new Set(docs.map(d => d.order)).size, docs.length);
  for (const doc of docs) {
    assert.ok(doc.title && doc.description && doc.icon && doc.content.trim());
    assert.ok(sections.includes(doc.section));
    assert.ok(doc.headings.length > 0);
    assert.equal(new Set(doc.headings.map(h => h.id)).size, doc.headings.length);
  }
});

test('the guide set covers the everyday and packaging workflows', () => {
  const slugs = getDocs().map(d => d.slug);
  for (const slug of ['user-guide', 'mz-commands', 'understanding-coding', 'ai-diagnosis', 'mzx-build', 'performance']) {
    assert.ok(slugs.includes(slug), `${slug} must be part of the documentation`);
  }
});

test('self-hosted variable fonts are wired for display, body and code', () => {
  const layout = fs.readFileSync('app/layout.jsx', 'utf8');
  for (const font of ['inter-variable.woff2', 'space-grotesk-variable.woff2', 'jetbrains-mono-variable.woff2', 'noto-sans-tamil.ttf']) {
    assert.ok(fs.existsSync(`public/fonts/${font}`), `public/fonts/${font} must exist`);
    assert.ok(layout.includes(font), `app/layout.jsx must load ${font}`);
  }
  const css = fs.readFileSync('app/globals.css', 'utf8');
  assert.ok(css.includes('var(--font-display)'), 'headings must use the display font variable');
  assert.ok(css.includes('var(--font-mono)'), 'code must use the mono font variable');
  assert.ok(css.includes('var(--font-inter)'), 'body must use the Inter variable');
  assert.ok(css.includes('prefers-reduced-motion:reduce'), 'animations must honor reduced motion');
});

test('headings produce predictable URL fragments', () => {
  assert.equal(headingId('A note on versions'), 'a-note-on-versions');
  assert.equal(headingId('Variables & `values`'), 'variables-values');
});

test('all internal documentation links resolve', () => {
  const docs = getDocs();
  const hrefs = new Set(docs.map(d => d.href));
  // the errors app routes (app/errors) are real static pages too
  hrefs.add('/errors/');
  for (const f of families) hrefs.add(`/errors/${f.code}/`);
  // figure assets are real static files under public/images
  for (const f of fs.readdirSync('public/images')) hrefs.add(`/images/${f}`);
  // fragments must point at a real ## heading of the target page
  const headingIds = new Map(docs.map(d => [d.href, new Set(d.headings.map(h => h.id))]));
  for (const doc of docs) {
    for (const [, href] of doc.content.matchAll(/\]\((\/[^)]+)\)/g)) {
      const [path, frag] = href.split('#', 2);
      assert.ok(hrefs.has(path), `${doc.slug}: unknown link ${path}`);
      if (frag !== undefined) {
        const ids = headingIds.get(path);
        assert.ok(ids && ids.has(frag), `${doc.slug}: unknown fragment ${href}`);
      }
    }
  }
});

test('every figure asset exists, is a valid non-empty SVG, and none are orphaned', () => {
  const docs = getDocs();
  const referenced = new Set();
  for (const doc of docs) {
    for (const [, src] of doc.content.matchAll(/!\[[^\]]*\]\((\/images\/[^)]+)\)/g)) {
      referenced.add(src);
    }
  }
  assert.ok(referenced.size >= 10, 'the guides must embed their figure set');
  for (const src of referenced) {
    const file = path.join('public', src);
    assert.ok(fs.existsSync(file), `${src} must exist under public/`);
    const body = fs.readFileSync(file, 'utf8');
    assert.ok(body.startsWith('<svg'), `${src} must be an SVG document`);
    assert.ok(body.trimEnd().endsWith('</svg>'), `${src} must be a complete SVG document`);
    assert.ok(body.includes('role="img"'), `${src} must carry role=img for accessibility`);
    assert.ok(!/TODO|placeholder|lorem/i.test(body), `${src} must not contain placeholder text`);
    assert.ok(fs.statSync(file).size > 500, `${src} must not be an empty shell`);
  }
  const onDisk = new Set(fs.readdirSync('public/images').map(f => `/images/${f}`));
  for (const f of onDisk) {
    assert.ok(referenced.has(f), `${f} sits in public/images but no guide embeds it`);
  }
});

test('unknown pages are not resolved from filesystem paths', () => {
  assert.equal(getDoc('../package'), undefined);
  assert.equal(getDoc('missing'), undefined);
});

test('Cloudflare Workers static export keeps its asset configuration', () => {
  assert.ok(fs.readFileSync('.gitignore', 'utf8').includes('.repo-backup/'));
  assert.equal(fs.existsSync('public/.repo-backup'), false);
  assert.ok(fs.existsSync('public/install.sh'), 'the static export must include the installer');
  const wrangler = fs.readFileSync('wrangler.jsonc', 'utf8');
  assert.ok(wrangler.includes('"name": "mozhi-doc"'), 'Worker name must match the deployed Worker');
  assert.ok(wrangler.includes('"directory": "./out"'), 'Worker must publish the static export directory');
});

test('documentation and installer use the Cloudflare Workers canonical URL', () => {
  const expected = 'https://mozhi-doc.mozhicb.workers.dev';
  for (const file of ['README.md', 'content/installation.md', 'content/user-guide.md', 'install.sh']) {
    const source = fs.readFileSync(file, 'utf8');
    assert.ok(source.includes(expected), `${file} must use the Cloudflare Workers URL`);
    assert.ok(!source.includes('crossberry-in.github.io/mozhi-doc'), `${file} must not use the retired GitHub Pages URL`);
    assert.ok(!source.includes('mozhi-doc.enzonic.dev'), `${file} must not retain the old docs domain`);
  }
});

test('error-code registry mirror is complete and consistent', async () => {
  const { families, specific, allCodes, familyOf } = await import('../lib/error-codes.mjs');
  const codes = allCodes();
  assert.equal(codes.length, new Set(codes).size, 'no duplicate codes');
  // every member of every family is a known specific code
  for (const f of families) {
    for (const m of f.members) {
      assert.ok(specific[m], `${m} must be a registered specific code`);
      assert.equal(familyOf(m).code, f.code, `${m} must resolve to its family`);
    }
    assert.ok(f.cause && f.suggestion && f.title, `${f.code} knowledge base complete`);
  }
  // each specific code belongs to exactly one family
  let mapped = 0;
  for (const code of Object.keys(specific)) {
    assert.ok(familyOf(code), `${code} must map to a family`);
    mapped++;
  }
  assert.equal(mapped, Object.keys(specific).length);
  // the 11 unified families required by the engine spec
  for (const c of ['SRC001','SRC002','TYP001','IMP001','BLD001','RT001','RT002','MEM001','ABI001','IO001','USG001']) {
    assert.ok(families.some(f => f.code === c), `${c} family present`);
  }
});
