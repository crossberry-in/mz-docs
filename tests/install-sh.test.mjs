import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const INSTALL_SH = path.join(ROOT, 'install.sh');

const FAKE_VERSION = 'Mozhi 3.13.0';
const TAG = 'v3.13.0';
// Asset names the installer may pick, per platform. The fake binary is a shell
// script so the smoke test (`mozhi --version`) works on unix runners.
const ASSETS = [
  'mozhi-interpreter-linux-x86_64', 'mozhi-interpreter-linux-arm64',
  'mozhi-interpreter-alpine-x86_64', 'mozhi-interpreter-alpine-arm64',
  'mozhi-interpreter-macos-x86_64', 'mozhi-interpreter-macos-arm64',
  'mozhi-interpreter-android-arm64', 'mozhi-interpreter-android-x86_64',
  'mozhi-tui-linux-amd64', 'mozhi-tui-linux-arm64',
  'mozhi-tui-darwin-amd64', 'mozhi-tui-darwin-arm64',
];

function fakeBinary() {
  return Buffer.from(`#!/bin/sh\nprintf '%s\\n' '${FAKE_VERSION}'\n`);
}

// A binary that downloads fine and passes checksum verification, but fails its
// own `--version` smoke test — the shape of a bad upgrade.
function brokenBinary() {
  return Buffer.from('#!/bin/sh\nexit 7\n');
}

function checksumsFile(buffers) {
  const lines = Object.entries(buffers)
    .map(([name, buf]) => `${crypto.createHash('sha256').update(buf).digest('hex')}  ${name}`);
  return Buffer.from(lines.join('\n') + '\n');
}

function startServer({ tamper, broken } = {}) {
  const assetBuf = {};
  for (const name of ASSETS) assetBuf[name] = broken ? brokenBinary() : fakeBinary();
  // The checksums file models the *published* (honest) manifest: it is built
  // from the untampered assets BEFORE the served bytes are corrupted, so a
  // tampered download must produce a verification failure.
  const sums = checksumsFile(assetBuf);
  if (tamper) assetBuf[tamper] = Buffer.concat([fakeBinary(), Buffer.from('# tampered\n')]);
  const server = http.createServer((req, res) => {
    const send = (code, buf, type) => {
      res.writeHead(code, { 'content-type': type ?? 'application/octet-stream' });
      res.end(req.method === 'HEAD' ? undefined : buf);
    };
    const asset = req.url.split('/').pop();
    if (req.url === '/releases/latest' || req.url.startsWith('/releases/latest?')) {
      res.writeHead(302, { location: `/releases/tag/${TAG}` });
      return res.end();
    }
    if (req.url.startsWith('/releases/latest/download/')) {
      res.writeHead(302, { location: `/releases/download/${TAG}/${asset}` });
      return res.end();
    }
    if (asset === 'checksums-sha256.txt') return send(200, sums, 'text/plain');
    if (assetBuf[asset] && req.url.startsWith('/releases/download/')) return send(200, assetBuf[asset]);
    send(404, 'not found', 'text/plain');
  });
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server)));
}

function sh(args, env) {
  // Async spawn on purpose: spawnSync would block the event loop and deadlock
  // the in-process fixture HTTP server.
  return new Promise((resolve) => {
    const p = spawn('sh', args, {
      env: { ...process.env, ...env },
    });
    let out = '', err = '';
    p.stdout.on('data', (d) => (out += d));
    p.stderr.on('data', (d) => (err += d));
    p.on('close', (code) => resolve({ status: code, stdout: out, stderr: err }));
    p.on('error', (e) => resolve({ status: -1, stdout: out, stderr: String(e) }));
  });
}

async function runInstaller(args, env) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mozhi-install-'));
  const installDir = path.join(tmp, 'bin');
  fs.mkdirSync(installDir, { recursive: true });
  const r = await sh([INSTALL_SH, ...args], {
    MOZHI_INSTALL_DIR: installDir,
    ...env,
  });
  return { r, installDir, tmp };
}

function stopServer(server) {
  return new Promise((resolve) => {
    server.closeAllConnections?.();
    server.close(() => resolve());
  });
}

const BIN_SPAWN_OPTS = (env) => ({ env: { ...process.env, ...env } });

function runBinary(file, env = {}) {
  return new Promise((resolve) => {
    const p = spawn(file, [], BIN_SPAWN_OPTS(env));
    let out = '';
    p.stdout.on('data', (d) => (out += d));
    p.stderr.on('data', (d) => (out += d));
    p.on('close', (code) => resolve({ code, out }));
    p.on('error', () => resolve({ code: -1, out }));
  });
}

test('install.sh passes shell syntax check', async () => {
  const r = await sh(['-n', INSTALL_SH], {});
  assert.equal(r.status, 0, r.stderr);
});

test('auto-detects platform, follows redirects and installs a pinned release', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/latest/download`;
  try {
    // The installer refuses MOZHI_RELEASE_BASE without an explicit pin
    // ("prevent unverified release selection"); the pin exercises the same
    // platform detection, redirect resolution and checksum verification path.
    const { r, installDir, tmp } = await runInstaller(['--version', TAG], { MOZHI_RELEASE_BASE: base });
    assert.equal(r.status, 0, r.stderr);
    assert.match(r.stderr, /release base override/);
    assert.match(r.stderr, /SHA-256 verified/);
    assert.match(r.stderr, /Mozhi Native installation completed/);
    const bin = path.join(installDir, 'mozhi');
    assert.ok(fs.existsSync(bin));
    assert.ok(fs.statSync(bin).mode & 0o111, 'installed binary must be executable');
    const out = await runBinary(bin);
    assert.equal(out.out, FAKE_VERSION + '\n');
    assert.ok(!fs.existsSync(path.join(installDir, '.mozhi.upgrade-backup')), 'no backup file may survive a successful install');
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('--version pins the tag and --with-tui installs both binaries', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/download`;
  try {
    const { r, installDir, tmp } = await runInstaller(['--version', TAG, '--with-tui'], { MOZHI_RELEASE_BASE: `${base}/${TAG}` });
    assert.equal(r.status, 0, r.stderr);
    assert.ok(fs.existsSync(path.join(installDir, 'mozhi')));
    assert.ok(fs.existsSync(path.join(installDir, 'mozhi-tui')));
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('prerelease pin on the tera line installs with the experimental warning', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/download`;
  const PRERELEASE = 'v3.20.0-tera2';
  try {
    const { r, installDir, tmp } = await runInstaller(['--version', PRERELEASE], { MOZHI_RELEASE_BASE: `${base}/${PRERELEASE}` });
    assert.equal(r.status, 0, r.stderr);
    assert.match(r.stderr, /Experimental pre-release v3.20.0-tera2/);
    assert.ok(fs.existsSync(path.join(installDir, 'mozhi')));
    const out = await runBinary(path.join(installDir, 'mozhi'));
    assert.equal(out.out, FAKE_VERSION + '\n');
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('MOZHI_RELEASE_BASE without --version fails closed', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/download`;
  try {
    const { r, tmp } = await runInstaller([], { MOZHI_RELEASE_BASE: base });
    assert.notEqual(r.status, 0);
    assert.match(r.stderr, /MOZHI_RELEASE_BASE requires --version/);
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('Termux detection selects the Bionic android asset', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/latest/download`;
  try {
    const { r, installDir, tmp } = await runInstaller(['--version', TAG], {
      MOZHI_RELEASE_BASE: base,
      TERMUX_VERSION: '0.118.0',
    });
    assert.equal(r.status, 0, r.stderr);
    assert.match(r.stderr, /mozhi-interpreter-android-(arm64|x86_64)/);
    assert.ok(fs.existsSync(path.join(installDir, 'mozhi')));
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('checksum mismatch fails closed', async () => {
  const server = await startServer({ tamper: 'mozhi-interpreter-linux-x86_64' });
  const base = `http://127.0.0.1:${server.address().port}/releases/latest/download`;
  try {
    const { r, tmp } = await runInstaller(['--version', TAG], { MOZHI_RELEASE_BASE: base });
    assert.notEqual(r.status, 0);
    assert.match(r.stderr, /SHA-256 mismatch/);
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('--uninstall removes installed binaries', async () => {
  const server = await startServer({});
  const base = `http://127.0.0.1:${server.address().port}/releases/latest/download`;
  try {
    const { installDir, tmp } = await runInstaller(['--version', TAG, '--with-tui'], { MOZHI_RELEASE_BASE: base });
    const u = await sh([INSTALL_SH, '--uninstall'], { MOZHI_INSTALL_DIR: installDir });
    assert.equal(u.status, 0, u.stderr);
    assert.ok(!fs.existsSync(path.join(installDir, 'mozhi')));
    assert.ok(!fs.existsSync(path.join(installDir, 'mozhi-tui')));
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(server);
  }
});

test('failed upgrade restores the previous installation', async () => {
  const good = await startServer({});
  const goodBase = `http://127.0.0.1:${good.address().port}/releases/download`;
  let broken;
  // both installs share one install directory so the second run is a real upgrade
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mozhi-upgrade-'));
  const installDir = path.join(tmp, 'bin');
  fs.mkdirSync(installDir, { recursive: true });
  const env = () => ({ MOZHI_INSTALL_DIR: installDir });
  try {
    const first = await sh([INSTALL_SH, '--version', TAG], {
      ...env(),
      MOZHI_RELEASE_BASE: `${goodBase}/${TAG}`,
    });
    assert.equal(first.status, 0, first.stderr);
    const bin = path.join(installDir, 'mozhi');
    assert.equal((await runBinary(bin)).out, FAKE_VERSION + '\n');

    broken = await startServer({ broken: true });
    const brokenBase = `http://127.0.0.1:${broken.address().port}/releases/download`;
    const second = await sh([INSTALL_SH, '--version', TAG], {
      ...env(),
      MOZHI_RELEASE_BASE: `${brokenBase}/${TAG}`,
    });
    assert.notEqual(second.status, 0, second.stderr);
    assert.match(second.stderr, /previous .*mozhi restored/);

    // the working installation survived the failed upgrade
    assert.equal((await runBinary(bin)).out, FAKE_VERSION + '\n');
    assert.ok(!fs.existsSync(path.join(installDir, '.mozhi.upgrade-backup')),
      'the backup must be consumed by the restore, not left behind');
    fs.rmSync(tmp, { recursive: true, force: true });
  } finally {
    await stopServer(good);
    if (broken) await stopServer(broken);
  }
});

test('--help exits successfully and prints usage', async () => {
  const r = await sh([INSTALL_SH, '--help'], {});
  assert.equal(r.status, 0);
});

test('usage documents the tera channel alias', async () => {
  const r = await sh([INSTALL_SH, '--help'], {});
  assert.equal(r.status, 0);
  assert.match(r.stdout, /--version vX\.Y\.Z\[-pre\] \| tera/);
  assert.match(r.stdout, /The alias "tera" selects the newest/);
});

test('MOZHI_RELEASE_BASE with the tera alias fails closed (explicit tags only)', async () => {
  const { r, tmp } = await runInstaller(['--version', 'tera'], {
    MOZHI_RELEASE_BASE: 'http://127.0.0.1:1/unreachable',
  });
  assert.notEqual(r.status, 0, r.stderr);
  assert.match(r.stderr, /MOZHI_RELEASE_BASE requires an explicit tag/);
  assert.ok(!fs.existsSync(path.join(tmp, 'bin', 'mozhi')), 'nothing may be installed');
  fs.rmSync(tmp, { recursive: true, force: true });
});

test('public/install.sh is an executable, byte-identical copy of the root installer', () => {
  const root = path.join(ROOT, 'install.sh');
  const served = path.join(ROOT, 'public', 'install.sh');
  assert.ok(fs.existsSync(served), 'run `npm run sync` to refresh public/install.sh');
  assert.ok(fs.readFileSync(root).equals(fs.readFileSync(served)));
  assert.ok(fs.statSync(served).mode & 0o111);
});
