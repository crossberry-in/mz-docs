#!/bin/sh
# =============================================================================
# Mozhi Native Binary Installer
# Created by CrossberryWeb - https://crossberry.vercel.app
#
# Native releases ONLY:
#   - Accepts tags: vX.Y.Z
#   - Rejects tags: wasm-vX.Y.Z and all non-native tags
#   - Requires the platform's native binary asset in the release
#   - Verifies SHA-256 before installation
#
# Usage:
#   curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh -s -- --version v3.18.1
#
# Options:
#   --version vX.Y.Z   Install a specific Native release
#   --system           Install to /usr/local/bin
#   --prefix DIR       Install to DIR/bin
#   --with-tui         Also install mozhi-tui if present
#   --add-path         Add install directory to shell profile files
#   --no-mz            Do not create the mz shortcut
#   --uninstall        Remove installed Mozhi binaries
#   --no-banner        Accepted for compatibility
#   --no-anim          Accepted for compatibility
#   -h, --help         Show help
#
# Environment:
#   MOZHI_VERSION
#   MOZHI_INSTALL_DIR
#   MOZHI_RELEASE_BASE
#   NO_COLOR
# =============================================================================

set -eu
umask 022
LC_ALL=C
export LC_ALL

REPO="crossberry-in/mz-docs"
SITE="https://crossberry.vercel.app"
API="https://api.github.com/repos/${REPO}"

DO_TUI=0
DO_SYSTEM=0
DO_ADDPATH=0
DO_UNINSTALL=0
DO_ALIAS=1
PREFIX=""
WANT_VERSION=""

say()  { printf '%s\n' "$*" >&2; }
step() { say "==> $*"; }
ok()   { say "[OK] $*"; }
warn() { say "[WARN] $*"; }
die()  { say "[ERROR] $*"; exit 1; }

usage() {
  cat <<'EOF'
Mozhi Native Binary Installer

Usage:
  install.sh [options]

Options:
  --version vX.Y.Z   Install a specific Native release
  --system           Install to /usr/local/bin
  --prefix DIR       Install to DIR/bin
  --with-tui         Also install mozhi-tui if present
  --add-path         Add install directory to shell profile files
  --no-mz            Do not create the mz shortcut
  --uninstall        Remove installed Mozhi binaries
  --no-banner        No-op compatibility option
  --no-anim          No-op compatibility option
  -h, --help         Show this help

Environment:
  MOZHI_VERSION
  MOZHI_INSTALL_DIR
  MOZHI_RELEASE_BASE
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --version)
      [ "$#" -ge 2 ] || die "--version requires a value"
      WANT_VERSION="$2"
      shift 2
      ;;
    --version=*)
      WANT_VERSION="${1#--version=}"
      shift
      ;;
    --system)
      DO_SYSTEM=1
      shift
      ;;
    --prefix)
      [ "$#" -ge 2 ] || die "--prefix requires a directory"
      PREFIX="$2"
      shift 2
      ;;
    --prefix=*)
      PREFIX="${1#--prefix=}"
      shift
      ;;
    --with-tui) DO_TUI=1; shift ;;
    --add-path) DO_ADDPATH=1; shift ;;
    --no-mz) DO_ALIAS=0; shift ;;
    --uninstall) DO_UNINSTALL=1; shift ;;
    --no-banner|--no-anim) shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

VERSION="${WANT_VERSION:-${MOZHI_VERSION:-}}"

# A native release tag must be exactly vMAJOR.MINOR.PATCH.
is_native_tag() {
  case "$1" in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *) return 1 ;;
  esac

  # Reject suffixes, prerelease labels, and extra components.
  _rest="${1#v}"
  _major="${_rest%%.*}"
  _tail="${_rest#*.}"
  [ "$_tail" != "$_rest" ] || return 1
  _minor="${_tail%%.*}"
  _patch="${_tail#*.}"

  case "$_major:$_minor:$_patch" in
    *[!0-9:]*|::*|:*|*:) return 1 ;;
  esac
  [ -n "$_major" ] && [ -n "$_minor" ] && [ -n "$_patch" ] || return 1
  return 0
}

# Download helper.
fetch() {
  _url="$1"
  _out="$2"

  if command -v curl >/dev/null 2>&1; then
    if [ "$_out" = "-" ]; then
      curl -fsSL --retry 2 "$_url"
    else
      curl -fsSL --retry 2 -o "$_out" "$_url"
    fi
  elif command -v wget >/dev/null 2>&1; then
    if [ "$_out" = "-" ]; then
      wget -qO- "$_url"
    else
      wget -qO "$_out" "$_url"
    fi
  else
    die "curl or wget is required"
  fi
}

# Resolve only published, non-draft, non-prerelease vX.Y.Z releases
# that contain this machine's exact native binary asset.
resolve_latest_tag() {
  command -v curl >/dev/null 2>&1 || {
    warn "curl is required to discover the latest Native release."
    return 1
  }

  _page=1
  while [ "$_page" -le 20 ]; do
    _list=$(curl -fsSL \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      "${API}/releases?per_page=100&page=${_page}" 2>/dev/null) || return 1

    # GitHub's releases endpoint returns releases newest first.
    _tags=$(printf '%s\n' "$_list" |
      sed -nE 's/^[[:space:]]*"tag_name":[[:space:]]*"(v[0-9]+\.[0-9]+\.[0-9]+)",?$/\1/p')

    [ -n "$_tags" ] || {
      _page=$((_page + 1))
      continue
    }

    for _tag in $_tags; do
      is_native_tag "$_tag" || continue

      _release=$(curl -fsSL \
        -H "Accept: application/vnd.github+json" \
        -H "X-GitHub-Api-Version: 2022-11-28" \
        "${API}/releases/tags/${_tag}" 2>/dev/null) || continue

      printf '%s\n' "$_release" |
        grep -Eq '"draft":[[:space:]]*false' || continue
      printf '%s\n' "$_release" |
        grep -Eq '"prerelease":[[:space:]]*false' || continue

      # Require the exact platform binary; WASM-only releases are skipped.
      printf '%s\n' "$_release" |
        grep -Fq "\"name\": \"${PRIMARY_ASSET}\"" || continue

      printf '%s\n' "$_tag"
      return 0
    done

    _page=$((_page + 1))
  done

  return 1
}

# Platform detection.
OS_NAME=$(uname -s)
MACHINE=$(uname -m)

case "$MACHINE" in
  x86_64|amd64|AMD64) ARCH_TAG="x86_64" ;;
  aarch64|arm64|ARM64) ARCH_TAG="arm64" ;;
  *) die "Unsupported CPU architecture: $MACHINE" ;;
esac

LIBC_TAG=""
case "$OS_NAME" in
  Linux)
    if [ -r /etc/os-release ] &&
       grep -qi '^ID=alpine' /etc/os-release 2>/dev/null; then
      LIBC_TAG="musl"
    elif command -v ldd >/dev/null 2>&1 &&
         ldd --version 2>&1 | head -n 1 | grep -qi musl; then
      LIBC_TAG="musl"
    else
      LIBC_TAG="glibc"
    fi
    ;;
  Darwin) ;;
  MINGW*|MSYS*|CYGWIN*|Windows*) LIBC_TAG="windows" ;;
  *) die "Unsupported operating system: $OS_NAME" ;;
esac

PRIMARY_ASSET=""
FALLBACK_ASSET=""
TUI_ASSET=""

case "${LIBC_TAG}-${ARCH_TAG}" in
  windows-x86_64)
    PRIMARY_ASSET="mozhi-interpreter-windows-x86_64.exe"
    TUI_ASSET="mozhi-tui-windows-amd64.exe"
    ;;
  glibc-x86_64)
    PRIMARY_ASSET="mozhi-interpreter-linux-x86_64"
    FALLBACK_ASSET="mozhi-interpreter-alpine-x86_64"
    TUI_ASSET="mozhi-tui-linux-amd64"
    ;;
  glibc-arm64)
    PRIMARY_ASSET="mozhi-interpreter-linux-arm64"
    FALLBACK_ASSET="mozhi-interpreter-alpine-arm64"
    TUI_ASSET="mozhi-tui-linux-arm64"
    ;;
  musl-x86_64)
    PRIMARY_ASSET="mozhi-interpreter-alpine-x86_64"
    TUI_ASSET="mozhi-tui-linux-amd64"
    ;;
  musl-arm64)
    PRIMARY_ASSET="mozhi-interpreter-alpine-arm64"
    TUI_ASSET="mozhi-tui-linux-arm64"
    ;;
  -x86_64)
    PRIMARY_ASSET="mozhi-interpreter-macos-x86_64"
    TUI_ASSET="mozhi-tui-darwin-amd64"
    ;;
  -arm64)
    PRIMARY_ASSET="mozhi-interpreter-macos-arm64"
    TUI_ASSET="mozhi-tui-darwin-arm64"
    ;;
  *)
    die "No Native asset mapping for $OS_NAME/$ARCH_TAG"
    ;;
esac

# Installation directory.
if [ -n "$PREFIX" ]; then
  INSTALL_DIR="${PREFIX%/}/bin"
elif [ -n "${MOZHI_INSTALL_DIR:-}" ]; then
  INSTALL_DIR="${MOZHI_INSTALL_DIR%/}"
elif [ "$DO_SYSTEM" -eq 1 ]; then
  INSTALL_DIR="/usr/local/bin"
else
  INSTALL_DIR="${HOME}/.local/bin"
fi

# Uninstall. Handled before any release resolution: removing an installation
# must never require network access or a reachable release source.
if [ "$DO_UNINSTALL" -eq 1 ]; then
  for _file in "$INSTALL_DIR/mozhi" "$INSTALL_DIR/mozhi-tui"; do
    if [ -f "$_file" ] || [ -L "$_file" ]; then
      rm -f "$_file" && ok "Removed $_file"
    fi
  done
  if [ -L "$INSTALL_DIR/mz" ]; then
    _target=$(readlink "$INSTALL_DIR/mz" 2>/dev/null || true)
    case "$_target" in mozhi|*/mozhi) rm -f "$INSTALL_DIR/mz"; ok "Removed $INSTALL_DIR/mz" ;; esac
  elif [ -f "$INSTALL_DIR/mz" ] && [ -f "$INSTALL_DIR/mozhi" ] &&
       cmp -s "$INSTALL_DIR/mz" "$INSTALL_DIR/mozhi"; then
    rm -f "$INSTALL_DIR/mz"
    ok "Removed $INSTALL_DIR/mz"
  fi
  exit 0
fi

# Resolve the release. Explicit versions are also restricted to Native tags.
if [ -n "$VERSION" ]; then
  case "$VERSION" in v*) TAG="$VERSION" ;; *) TAG="v$VERSION" ;; esac
  is_native_tag "$TAG" || die "Rejected non-Native release tag: $TAG (expected vX.Y.Z)"
  if [ -n "${MOZHI_RELEASE_BASE:-}" ]; then
    # Mirror/offline override. Honored only together with an explicit pin, so
    # an unverified "latest" selection can never happen through this path.
    # Checksum verification still applies to whatever this base serves.
    BASE="${MOZHI_RELEASE_BASE%/}"
    step "Using pinned Native release: $TAG (release base override)"
  else
    BASE="https://github.com/${REPO}/releases/download/${TAG}"
    step "Using pinned Native release: $TAG"
  fi
elif [ -n "${MOZHI_RELEASE_BASE:-}" ]; then
  die "MOZHI_RELEASE_BASE requires --version to prevent unverified release selection"
else
  step "Searching for the latest compatible Native release..."
  TAG=$(resolve_latest_tag) || die "No compatible Native release found for ${PRIMARY_ASSET}. WASM releases are ignored."
  is_native_tag "$TAG" || die "Release resolver returned a non-Native tag: $TAG"
  BASE="https://github.com/${REPO}/releases/download/${TAG}"
  ok "Selected Native release: $TAG"
fi

TMPDIR_MZ=$(mktemp -d 2>/dev/null || mktemp -d -t mozhi) ||
  die "Could not create temporary directory"
cleanup() { rm -rf "$TMPDIR_MZ"; }
trap cleanup EXIT HUP INT TERM

say ""
say "Mozhi Native installer"
say "  Platform : $OS_NAME / $ARCH_TAG ${LIBC_TAG:+($LIBC_TAG)}"
say "  Asset    : $PRIMARY_ASSET"
say "  Release  : $TAG"
say "  Install  : $INSTALL_DIR"
say ""

# Download native binary, with the existing Linux musl fallback.
BIN_PATH="$TMPDIR_MZ/mozhi"
step "Downloading $PRIMARY_ASSET..."
if ! fetch "${BASE}/${PRIMARY_ASSET}" "$BIN_PATH"; then
  [ -n "$FALLBACK_ASSET" ] || die "Native binary not found: $PRIMARY_ASSET"
  warn "$PRIMARY_ASSET unavailable; trying $FALLBACK_ASSET"
  PRIMARY_ASSET="$FALLBACK_ASSET"
  fetch "${BASE}/${PRIMARY_ASSET}" "$BIN_PATH" ||
    die "Native binary not found: $PRIMARY_ASSET"
fi
[ -s "$BIN_PATH" ] || die "Downloaded binary is empty"

# Fetch and verify checksums. No installation occurs before verification.
CHECKSUM_FILE="$TMPDIR_MZ/checksums-sha256.txt"
step "Downloading release checksums..."
fetch "${BASE}/checksums-sha256.txt" "$CHECKSUM_FILE" ||
  die "checksums-sha256.txt is missing; refusing to install"

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL=$(sha256sum "$BIN_PATH" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL=$(shasum -a 256 "$BIN_PATH" | awk '{print $1}')
else
  die "sha256sum or shasum is required"
fi

EXPECTED=$(awk -v name="$PRIMARY_ASSET" '$2 == name {print $1; exit}' "$CHECKSUM_FILE")
[ -n "$EXPECTED" ] || die "$PRIMARY_ASSET is not listed in checksums-sha256.txt"
[ "$ACTUAL" = "$EXPECTED" ] || die "SHA-256 mismatch; refusing to install"
ok "SHA-256 verified"

# Optional TUI download and checksum verification.
TUI_PATH=""
if [ "$DO_TUI" -eq 1 ]; then
  TUI_PATH="$TMPDIR_MZ/mozhi-tui"
  if fetch "${BASE}/${TUI_ASSET}" "$TUI_PATH" && [ -s "$TUI_PATH" ]; then
    TUI_EXPECTED=$(awk -v name="$TUI_ASSET" '$2 == name {print $1; exit}' "$CHECKSUM_FILE")
    [ -n "$TUI_EXPECTED" ] || die "$TUI_ASSET is not listed in checksums-sha256.txt"
    if command -v sha256sum >/dev/null 2>&1; then
      TUI_ACTUAL=$(sha256sum "$TUI_PATH" | awk '{print $1}')
    else
      TUI_ACTUAL=$(shasum -a 256 "$TUI_PATH" | awk '{print $1}')
    fi
    [ "$TUI_ACTUAL" = "$TUI_EXPECTED" ] || die "TUI SHA-256 mismatch"
    ok "TUI checksum verified"
  else
    warn "TUI asset not available; continuing without TUI"
    TUI_PATH=""
  fi
fi

# Install only after successful checksum verification. The previous binary is
# kept beside the install until the smoke test passes, so a failed upgrade
# leaves the working installation in place.
mkdir -p "$INSTALL_DIR" || die "Cannot create install directory: $INSTALL_DIR"
[ -w "$INSTALL_DIR" ] || die "Install directory is not writable: $INSTALL_DIR"

BACKUP_PATH=""
if [ -f "$INSTALL_DIR/mozhi" ] && [ ! -L "$INSTALL_DIR/mozhi" ]; then
  if cp "$INSTALL_DIR/mozhi" "$INSTALL_DIR/.mozhi.upgrade-backup" 2>/dev/null; then
    BACKUP_PATH="$INSTALL_DIR/.mozhi.upgrade-backup"
  fi
fi
restore_backup() {
  if [ -n "$BACKUP_PATH" ] && [ -f "$BACKUP_PATH" ]; then
    if mv -f "$BACKUP_PATH" "$INSTALL_DIR/mozhi"; then
      warn "Version test failed; previous $INSTALL_DIR/mozhi restored"
    fi
  fi
}

chmod 755 "$BIN_PATH"
if ! mv -f "$BIN_PATH" "$INSTALL_DIR/mozhi"; then
  cp "$BIN_PATH" "$INSTALL_DIR/mozhi" || die "Could not install mozhi"
  chmod 755 "$INSTALL_DIR/mozhi"
fi
ok "Installed $INSTALL_DIR/mozhi"

if [ -n "$TUI_PATH" ]; then
  chmod 755 "$TUI_PATH"
  if ! mv -f "$TUI_PATH" "$INSTALL_DIR/mozhi-tui"; then
    cp "$TUI_PATH" "$INSTALL_DIR/mozhi-tui" || die "Could not install mozhi-tui"
    chmod 755 "$INSTALL_DIR/mozhi-tui"
  fi
  ok "Installed $INSTALL_DIR/mozhi-tui"
fi

# Create mz shortcut without overwriting an unrelated existing command.
if [ "$DO_ALIAS" -eq 1 ]; then
  if [ -e "$INSTALL_DIR/mz" ] || [ -L "$INSTALL_DIR/mz" ]; then
    _ours=0
    if [ -L "$INSTALL_DIR/mz" ]; then
      _link=$(readlink "$INSTALL_DIR/mz" 2>/dev/null || true)
      case "$_link" in mozhi|*/mozhi) _ours=1 ;; esac
    elif [ -f "$INSTALL_DIR/mz" ] && cmp -s "$INSTALL_DIR/mz" "$INSTALL_DIR/mozhi"; then
      _ours=1
    fi
    [ "$_ours" -eq 1 ] || warn "$INSTALL_DIR/mz already exists; leaving it untouched"
    if [ "$_ours" -eq 1 ]; then
      rm -f "$INSTALL_DIR/mz"
      ln -s mozhi "$INSTALL_DIR/mz" 2>/dev/null ||
        cp "$INSTALL_DIR/mozhi" "$INSTALL_DIR/mz"
      ok "Installed $INSTALL_DIR/mz"
    fi
  else
    ln -s mozhi "$INSTALL_DIR/mz" 2>/dev/null ||
      cp "$INSTALL_DIR/mozhi" "$INSTALL_DIR/mz"
    ok "Installed $INSTALL_DIR/mz"
  fi
fi

# Optional PATH update.
case ":${PATH:-}:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    warn "$INSTALL_DIR is not currently on PATH"
    if [ "$DO_ADDPATH" -eq 1 ]; then
      for _rc in "$HOME/.profile" "$HOME/.bashrc" "$HOME/.zshrc"; do
        if [ -f "$_rc" ] && ! grep -qF "$INSTALL_DIR" "$_rc" 2>/dev/null; then
          printf '\nexport PATH="%s:$PATH"\n' "$INSTALL_DIR" >> "$_rc"
          ok "Updated $_rc"
        fi
      done
    else
      say "Add it with: export PATH=\"$INSTALL_DIR:\$PATH\""
    fi
    ;;
esac

# Smoke test.
step "Running Mozhi version test..."
if "$INSTALL_DIR/mozhi" --version; then
  rm -f "${BACKUP_PATH:-}" 2>/dev/null || true
  ok "Mozhi Native installation completed"
else
  restore_backup
  die "Installed binary failed its version test"
fi

if [ -x "$INSTALL_DIR/mz" ] && "$INSTALL_DIR/mz" --version >/dev/null 2>&1; then
  ok "mz shortcut works"
fi

say ""
say "Created by CrossberryWeb - $SITE"
