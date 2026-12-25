#!/bin/sh
# =============================================================================
# Mozhi installer - pixel edition.
# Mozhi is created by CrossberryWeb - https://crossberry.vercel.app (official)
#
#   curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh
#
# What it does:
#   1. Auto-detects operating system, libc (glibc/musl) and CPU architecture.
#   2. Resolves the latest release tag through GitHub's HTTP redirect (no API
#      calls, no rate limits) - or uses --version / MOZHI_VERSION if pinned.
#   3. Downloads the matching mozhi interpreter binary and the release's
#      checksums-sha256.txt, and FAILS CLOSED on any checksum mismatch.
#   4. Installs `mozhi` (and optionally `mozhi-tui` with --with-tui) into
#      ~/.local/bin by default, plus a short `mz` command that is the same
#      program (mozhi --version  ==  mz --version), then runs a smoke test.
#
# Pixel edition (terminal only; piped/CI output stays plain text):
#   - animated pixel-art Crossberry logo banner (the logo's own colors)
#   - pixel-colored status icons (step / ok / warn / error)
#   - pixel "scanner" spinner with live download size
#   - pixel check-mark success panel
#
# The installer downloads data and a checksum-verified executable. It never
# executes another script. Flags (use: curl ... | sh -s -- --system):
#   --version vX.Y.Z   pin a release (default: latest)
#   --system           install into /usr/local/bin instead of ~/.local/bin
#   --prefix DIR       install into DIR/bin (overrides --system)
#   --with-tui         also install the mozhi-tui companion binary
#   --add-path         append the install dir to shell profile files (opt-in)
#   --no-mz            do not install the `mz` shortcut
#   --uninstall        remove installed mozhi binaries (and the mz shortcut)
#   --no-anim          turn off animations (colors and icons stay)
#   --no-banner        skip the pixel logo banner
# Environment overrides:
#   MOZHI_VERSION          same as --version
#   MOZHI_INSTALL_DIR      same as --prefix DIR/bin
#   MOZHI_RELEASE_BASE     serve assets from a custom base URL (mirrors/tests)
#   MOZHI_NO_ANIM          same as --no-anim
#   MOZHI_NO_BANNER        same as --no-banner
#   NO_COLOR               disable colored output
# =============================================================================
set -eu
umask 022
LC_ALL=C
export LC_ALL
REPO=crossberry-in/mozhi-doc
SITE=https://crossberry.vercel.app
# ---- terminal capabilities (stderr only, so piping stays clean) -------------
COLOR=0 ANIM=0 SHOW_BANNER=0
if [ -t 2 ] && [ "${TERM:-dumb}" != dumb ]; then
  SHOW_BANNER=1
  if [ -z "${NO_COLOR:-}" ]; then
    case "${COLORTERM:-}:${TERM:-}" in
      *truecolor*|*24bit*) COLOR=24 ;;
      *256color*)          COLOR=256 ;;
      *)                   COLOR=8 ;;
    esac
  fi
  # animations need a real terminal, fractional sleep and a non-CI context
  if [ -z "${MOZHI_NO_ANIM:-}" ] && [ -z "${CI:-}" ] && sleep 0.01 2>/dev/null; then
    ANIM=1
  fi
fi
if [ -n "${MOZHI_NO_BANNER:-}" ]; then SHOW_BANNER=0; fi
# ---- Crossberry pixel palette (taken from the logo) ----------------------------
#   FIRE  red-orange "C"      WINE  crimson "B" top
#   SLATE grey "B" bottom     EMBER the fade between red and grey
ESC=$(printf '\033')
RESET='' BOLD='' DIM=''
if [ "$COLOR" != 0 ]; then
  RESET="${ESC}[0m" BOLD="${ESC}[1m" DIM="${ESC}[2m"
fi
case "$COLOR" in
  24)  # truecolor: exact logo colors
    N_GREEN='2;72;220;120' N_YELLOW='2;255;204;51' N_RED='2;255;85;85'
    N_FIRE='2;255;62;40'   N_WINE='2;155;29;60'    N_SLATE='2;88;92;99'
    N_EMBER='2;125;52;62'  N_DARK='2;50;53;58' ;;
  256)
    N_GREEN='5;78' N_YELLOW='5;220' N_RED='5;203'
    N_FIRE='5;202' N_WINE='5;125'   N_SLATE='5;240'
    N_EMBER='5;95' N_DARK='5;236' ;;
  8)
    N_GREEN=2 N_YELLOW=3 N_RED=1 N_FIRE=1 N_WINE=5 N_SLATE=60 N_EMBER=1 N_DARK=60 ;;
esac
if [ "$COLOR" = 8 ]; then
  _bg() { printf '%s[%sm' "$ESC" "$((40 + $1))"; }
  _fg() { printf '%s[%sm' "$ESC" "$((30 + $1))"; }
elif [ "$COLOR" != 0 ]; then
  _bg() { printf '%s[48;%sm' "$ESC" "$1"; }
  _fg() { printf '%s[38;%sm' "$ESC" "$1"; }
fi
for _n in GREEN YELLOW RED FIRE WINE SLATE EMBER DARK; do
  if [ "$COLOR" = 0 ]; then
    eval "BG_$_n='' FG_$_n=''"
  else
    eval "_v=\$N_$_n"
    eval "BG_$_n=\$(_bg \"\$_v\") FG_$_n=\$(_fg \"\$_v\")"
  fi
done
# px <NAME> - print one square pixel (two background-colored cells).
# NONE = transparent. Without color it falls back to plain ASCII shading.
px() {
  if [ "$1" = NONE ]; then printf '  '; return 0; fi
  if [ "$COLOR" = 0 ]; then
    case "$1" in
      DARK)  printf '..' ;;
      SLATE) printf '::' ;;
      EMBER) printf '++' ;;
      WINE)  printf '%s' '%%' ;;
      *)     printf '##' ;;
    esac
    return 0
  fi
  eval "_b=\$BG_$1"
  printf '%s  %s' "$_b" "$RESET"
}
# px_ch <char> - sprite alphabet:
#   . none   f fire   w wine   s slate   e ember   g green   y yellow   r red   d dark
px_ch() {
  case "$1" in
    .) px NONE ;;   f) px FIRE ;;    w) px WINE ;;   s) px SLATE ;;
    e) px EMBER ;;  g) px GREEN ;;   y) px YELLOW ;; r) px RED ;;
    d) px DARK ;;
    *) px NONE ;;
  esac
}
# row <string> - render one row of pixel art
row() {
  _s="$1"
  while [ -n "$_s" ]; do
    _ch=${_s%"${_s#?}"}
    _s=${_s#?}
    px_ch "$_ch"
  done
}
# icon <NAME> <ascii-fallback> - small pixel bullet used by the status lines
icon() {
  if [ "$COLOR" = 0 ]; then printf ' %s' "$2"; else printf ' '; px "$1"; fi
}
# ---- output helpers (stderr only, so piping stays clean) ----------------------
step() { { icon SLATE '>'; printf ' %s\n' "$*"; } >&2; }
ok()   { { icon GREEN '+'; printf ' %s\n' "$*"; } >&2; }
warn() { { icon YELLOW '!'; printf ' %s\n' "$*"; } >&2; }
die()  { { icon RED 'x'; printf ' %sMozhi: %s%s\n' "$FG_RED" "$*" "$RESET"; } >&2; exit 1; }
usage() {
  cat <<'EOF'
Mozhi installer - pixel edition
Created by CrossberryWeb - https://crossberry.vercel.app
Usage: curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh -s -- [options]
   or: curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh -s -- [options]
Installs `mozhi` and a short `mz` command (mozhi --version == mz --version).
Options:
  --version vX.Y.Z   pin a release (default: latest)
  --system           install into /usr/local/bin instead of ~/.local/bin
  --prefix DIR       install into DIR/bin (overrides --system)
  --with-tui         also install the mozhi-tui companion binary
  --add-path         append the install dir to shell profile files (opt-in)
  --no-mz            do not install the `mz` shortcut
  --uninstall        remove installed mozhi binaries (and the mz shortcut)
  --no-anim          turn off animations (colors and icons stay)
  --no-banner        skip the pixel logo banner
  -h, --help         show this help
Environment: MOZHI_VERSION, MOZHI_INSTALL_DIR, MOZHI_RELEASE_BASE,
             MOZHI_NO_ANIM, MOZHI_NO_BANNER, NO_COLOR
EOF
}
# mz_is_ours <dir> - true when <dir>/mz is Mozhi's own shortcut (a symlink to
# mozhi, or a byte-identical copy), so we never touch an unrelated `mz` tool.
mz_is_ours() {
  _md="$1"
  if [ -L "$_md/mz" ]; then
    case "$(readlink "$_md/mz" 2>/dev/null || true)" in
      mozhi|*/mozhi) return 0 ;;
    esac
    return 1
  fi
  [ -f "$_md/mz" ] && [ -f "$_md/mozhi" ] && cmp -s "$_md/mz" "$_md/mozhi"
}
# mozhi_probe <file> - true when <file> runs and announces itself as Mozhi
# (e.g. "Mozhi 3.13.0"); that line is left in $PROBE_VER. Only the file's own
# --version is run, with no input.
mozhi_probe() {
  PROBE_VER=''
  if [ ! -f "$1" ] || [ ! -x "$1" ]; then return 1; fi
  PROBE_VER=$("$1" --version </dev/null 2>&1 | head -n 1) || PROBE_VER=''
  case "$PROBE_VER" in
    [Mm]ozhi*) return 0 ;;
  esac
  return 1
}
# mz_is_mozhi <dir> - <dir>/mz is Mozhi's shortcut, an older Mozhi copy, or a
# link to another Mozhi build. Anything else called `mz` is a different
# program and is never touched.
mz_is_mozhi() {
  if mz_is_ours "$1"; then return 0; fi
  if [ -d "$1/mz" ]; then return 1; fi
  mozhi_probe "$1/mz"
}
# ---- flags ------------------------------------------------------------------
DO_TUI=0 DO_SYSTEM=0 DO_ADDPATH=0 DO_UNINSTALL=0 DO_ALIAS=1 PREFIX='' WANT_VERSION=''
while [ $# -gt 0 ]; do
  case "$1" in
    --version)   [ $# -ge 2 ] || die "--version needs a value"; WANT_VERSION="$2"; shift 2 ;;
    --version=*) WANT_VERSION="${1#--version=}"; shift ;;
    --system)    DO_SYSTEM=1; shift ;;
    --prefix)    [ $# -ge 2 ] || die "--prefix needs a value"; PREFIX="$2"; shift 2 ;;
    --prefix=*)  PREFIX="${1#--prefix=}"; shift ;;
    --with-tui)  DO_TUI=1; shift ;;
    --add-path)  DO_ADDPATH=1; shift ;;
    --no-mz)     DO_ALIAS=0; shift ;;
    --uninstall) DO_UNINSTALL=1; shift ;;
    --no-anim)   ANIM=0; shift ;;
    --no-banner) SHOW_BANNER=0; shift ;;
    --help|-h)   usage; exit 0 ;;
    *) die "unknown option '$1' (try --help)" ;;
  esac
done
VERSION="${WANT_VERSION:-${MOZHI_VERSION:-}}"
# ---- download tool ----------------------------------------------------------
fetch() { # fetch <url> <outfile|-> : retries, fails non-zero on HTTP error
  _url="$1" _out="$2" _i=0
  while [ "$_i" -lt 3 ]; do
    if command -v curl >/dev/null 2>&1; then
      if [ "$_out" = '-' ]; then curl -fsSL --retry 2 "$_url" && return 0
      else curl -fsSL --retry 2 -o "$_out" "$_url" && return 0; fi
    elif command -v wget >/dev/null 2>&1; then
      if [ "$_out" = '-' ]; then wget -qO- "$_url" && return 0
      else wget -qO "$_out" "$_url" && return 0; fi
    else
      die "need 'curl' or 'wget' to download Mozhi"
    fi
    _i=$((_i + 1))
    if [ "$_i" -lt 3 ]; then sleep 1; fi
  done
  return 1
}
resolve_latest_tag() { # echoes e.g. v3.13.0 by following GitHub's redirect
  command -v curl >/dev/null 2>&1 || return 1
  _tag=$(curl -fsSI -o /dev/null -w '%{url_effective}' \
    "https://github.com/${REPO}/releases/latest" 2>/dev/null \
    | sed -n 's#.*/tag/\([^/?#]*\).*#\1#p')
  if [ -z "${_tag:-}" ]; then
    # Some environments (proxies, hardened curl builds) do not follow the
    # redirect on HEAD requests; retry once with a full GET.
    _tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' \
      "https://github.com/${REPO}/releases/latest" 2>/dev/null \
      | sed -n 's#.*/tag/\([^/?#]*\).*#\1#p')
  fi
  [ -n "${_tag:-}" ] && printf '%s\n' "$_tag"
}
# ---- platform auto-detection -------------------------------------------------
OS_NAME=$(uname -s)
ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64|AMD64) ARCH_TAG=x86_64 ;;
  aarch64|arm64|ARM64) ARCH_TAG=arm64 ;;
  *) die "unsupported CPU architecture: $ARCH (supported: x86_64, arm64)" ;;
esac
LIBC_TAG=''
case "$OS_NAME" in
  Linux)
    if [ -r /etc/os-release ] && grep -qi '^ID=alpine' /etc/os-release 2>/dev/null; then
      LIBC_TAG=musl
    elif ldd --version 2>/dev/null | head -n 1 | grep -qi musl; then
      LIBC_TAG=musl
    else
      LIBC_TAG=glibc
    fi ;;
  Darwin) ;;
  MINGW*|MSYS*|CYGWIN*|Windows*) LIBC_TAG=windows ;;
  *) die "unsupported operating system: $OS_NAME (supported: Linux, macOS, Windows/MSYS)" ;;
esac
# asset name per platform, with a Linux fallback ladder:
#   glibc build -> musl static build (runs on any Linux, including glibc hosts)
PRIMARY_ASSET=''
FALLBACK_ASSET=''
TUI_ASSET=''
case "${LIBC_TAG}-${ARCH_TAG}" in
  windows-x86_64)
    PRIMARY_ASSET='mozhi-interpreter-windows-x86_64.exe'
    TUI_ASSET='mozhi-tui-windows-amd64.exe' ;;
  glibc-x86_64)
    PRIMARY_ASSET='mozhi-interpreter-linux-x86_64'
    FALLBACK_ASSET='mozhi-interpreter-alpine-x86_64'
    TUI_ASSET='mozhi-tui-linux-amd64' ;;
  glibc-arm64)
    PRIMARY_ASSET='mozhi-interpreter-linux-arm64'
    FALLBACK_ASSET='mozhi-interpreter-alpine-arm64'
    TUI_ASSET='mozhi-tui-linux-arm64' ;;
  musl-x86_64)
    PRIMARY_ASSET='mozhi-interpreter-alpine-x86_64'
    TUI_ASSET='mozhi-tui-linux-amd64' ;;
  musl-arm64)
    PRIMARY_ASSET='mozhi-interpreter-alpine-arm64'
    TUI_ASSET='mozhi-tui-linux-arm64' ;;
  *)
    # macOS: no libc tag
    case "$ARCH_TAG" in
      x86_64) PRIMARY_ASSET='mozhi-interpreter-macos-x86_64'; TUI_ASSET='mozhi-tui-darwin-amd64' ;;
      arm64)  PRIMARY_ASSET='mozhi-interpreter-macos-arm64';  TUI_ASSET='mozhi-tui-darwin-arm64' ;;
    esac ;;
esac
[ -n "$PRIMARY_ASSET" ] || die "no Mozhi release asset for $OS_NAME/$ARCH_TAG"
# ---- install location ---------------------------------------------------------
if [ "$DO_UNINSTALL" = 1 ]; then
  for d in "${MOZHI_INSTALL_DIR:-}" "$HOME/.local/bin" /usr/local/bin; do
    [ -n "$d" ] || continue
    # the mz shortcut goes first (its ownership check compares it with mozhi)
    if mz_is_mozhi "$d"; then rm -f "$d/mz" && ok "removed $d/mz"; fi
    for f in "$d/mozhi" "$d/mozhi-tui"; do
      if [ -f "$f" ]; then rm -f "$f" && ok "removed $f"; fi
    done
  done
  ok "Mozhi uninstalled. Shell PATH entries were left untouched."
  exit 0
fi
if [ -n "$PREFIX" ]; then
  INSTALL_DIR="$PREFIX/bin"
elif [ -n "${MOZHI_INSTALL_DIR:-}" ]; then
  INSTALL_DIR="$MOZHI_INSTALL_DIR"
elif [ "$DO_SYSTEM" = 1 ]; then
  INSTALL_DIR=/usr/local/bin
else
  INSTALL_DIR="$HOME/.local/bin"
fi
# ---- pixel logo banner: the Crossberry "CB" mark, revealed row by row ----------
banner() {
  if [ "$SHOW_BANNER" != 1 ]; then return 0; fi
  printf '\n' >&2
  _bi=0
  while [ "$_bi" -lt 11 ]; do
    {
      printf '   '
      case "$_bi" in
        0)  row '...fff.www..' ;;
        1)  row '..ffff.wwww.'
            printf '   %s%sMozhi%s installer' "$BOLD" "$FG_FIRE" "$RESET" ;;
        2)  row '.fff.....ww.'
            printf '   %sfast, checksum-verified, fail-closed%s' "$DIM" "$RESET" ;;
        3)  row 'fff......ww.' ;;
        4)  row 'ff.....wwww.'
            printf '   %s%-11s%s%s' "$FG_FIRE" 'created by' "$RESET" 'CrossberryWeb' ;;
        5)  row 'ff.....eees.'
            printf '   %s%-11s%s%s' "$FG_FIRE" 'website' "$RESET" "$SITE" ;;
        6)  row 'ff........ss' ;;
        7)  row 'ff........ss'
            printf '   %s%-11s%s%s / %s%s' "$FG_SLATE" 'platform' "$RESET" "$OS_NAME" "$ARCH_TAG" "${LIBC_TAG:+ ($LIBC_TAG)}" ;;
        8)  row '.fff......ss'
            printf '   %s%-11s%s%s' "$FG_SLATE" 'asset' "$RESET" "$PRIMARY_ASSET" ;;
        9)  row '..fffeessss.'
            printf '   %s%-11s%s%s' "$FG_SLATE" 'install' "$RESET" "$INSTALL_DIR" ;;
        10) row '...ffeesss..'
            printf '   %s%-11s%s%s' "$FG_SLATE" 'release' "$RESET" "${VERSION:-latest}" ;;
      esac
      printf '\n'
    } >&2
    if [ "$ANIM" = 1 ]; then sleep 0.05; fi
    _bi=$((_bi + 1))
  done
  printf '\n' >&2
}
# ---- pixel success panel (check mark sprite) --------------------------------------
success_panel() {
  _v1=$(printf '%s\n' "$VER_OUT" | head -n 1)
  printf '\n' >&2
  _bi=0
  while [ "$_bi" -lt 6 ]; do
    {
      printf '   '
      case "$_bi" in
        0) row '.......g' ;;
        1) row '......gg'
           printf '   %s%sMozhi is ready!%s' "$BOLD" "$FG_GREEN" "$RESET" ;;
        2) row 'g....gg.'
           printf '   %s/mozhi' "$INSTALL_DIR" ;;
        3) row 'gg..gg..'
           if [ -n "$_v1" ]; then printf '   %s%s%s' "$DIM" "$_v1" "$RESET"; fi ;;
        4) row '.gggg...'
           if [ "$MZ_OK" = 1 ]; then
             printf '   try:  %smozhi --version%s  or  %smz --version%s' "$BOLD" "$RESET" "$BOLD" "$RESET"
           else
             printf '   try:  %smozhi --version%s' "$BOLD" "$RESET"
           fi ;;
        5) row '..gg....'
           printf '   %sby CrossberryWeb - %s%s' "$DIM" "$SITE" "$RESET" ;;
      esac
      printf '\n'
    } >&2
    if [ "$ANIM" = 1 ]; then sleep 0.06; fi
    _bi=$((_bi + 1))
  done
  printf '\n' >&2
}
banner
# ---- temporary workspace + cleanup ----------------------------------------------------
TMPDIR_MZ=$(mktemp -d 2>/dev/null || mktemp -d -t mozhi)
JOB_RC="$TMPDIR_MZ/.job.rc"
JOB_OUT="$TMPDIR_MZ/.job.out"
JOB_ERR="$TMPDIR_MZ/.job.err"
JOB_PID=''
cleanup() {
  if [ -n "${JOB_PID:-}" ]; then kill "$JOB_PID" 2>/dev/null || true; fi
  if [ "$ANIM" = 1 ]; then printf '%s[?25h' "$ESC" >&2; fi   # show the cursor again
  rm -rf "$TMPDIR_MZ"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
# ---- animation engine ----------------------------------------------------------------------
# human_size <file> - "812 KB" / "3.4 MB"
human_size() {
  _hb=$(wc -c < "$1" 2>/dev/null | tr -d ' ') || _hb=0
  _hb=${_hb:-0}
  if [ "$_hb" -ge 1048576 ]; then
    printf '%s.%s MB' $((_hb / 1048576)) $((_hb * 10 / 1048576 % 10))
  else
    printf '%s KB' $((_hb / 1024))
  fi
}
# scan_frame <tick> - a 12-pixel bar with a bouncing fire -> ember -> wine comet
scan_frame() {
  _st=$(( $1 % 22 ))
  if [ "$_st" -lt 12 ]; then _sp=$_st; else _sp=$((22 - _st)); fi
  _sk=0
  while [ "$_sk" -lt 12 ]; do
    _sd=$(( _sk - _sp ))
    if [ "$_sd" -lt 0 ]; then _sd=$(( -_sd )); fi
    case "$_sd" in
      0) px FIRE ;;
      1) px EMBER ;;
      2) px WINE ;;
      *) px DARK ;;
    esac
    _sk=$((_sk + 1))
  done
}
# term_cols - terminal width (falls back to 80)
term_cols() {
  _c=$(tput cols 2>/dev/null || true)
  case "$_c" in
    ''|*[!0-9]*) _c=${COLUMNS:-80} ;;
  esac
  case "$_c" in
    ''|*[!0-9]*) _c=80 ;;
  esac
  printf '%s' "$_c"
}
# spin_wait <label> <progress-file|-> - animate until the background job is done
spin_wait() {
  if [ "$ANIM" != 1 ]; then
    step "$1"
    return 0
  fi
  # keep the whole line on ONE terminal row: 24 px cells + size + spacing = ~40
  _max=$(( $(term_cols) - 40 ))
  if [ "$_max" -lt 10 ]; then _max=10; fi
  _lbl=$(printf '%s' "$1" | cut -c1-"$_max")
  _wn=0
  printf '%s[?25l' "$ESC" >&2   # hide the cursor while animating
  while [ ! -f "$JOB_RC" ]; do
    {
      printf '\r%s[2K ' "$ESC"          # go to column 0 and clear the line
      scan_frame "$_wn"
      printf ' %s' "$_lbl"
      if [ "$2" != - ] && [ -f "$2" ]; then
        printf '  %s%s%s' "$DIM" "$(human_size "$2")" "$RESET"
      fi
    } >&2
    sleep 0.08
    _wn=$((_wn + 1))
  done
  printf '\r%s[2K%s[?25h' "$ESC" "$ESC" >&2
}
# job_error - show the last error line of a failed background job, dimmed
job_error() {
  [ -s "$JOB_ERR" ] || return 0
  _je=$(tail -n 1 "$JOB_ERR" 2>/dev/null | tr -d '\r')
  [ -n "$_je" ] || return 0
  _jw=$(( $(term_cols) - 6 ))
  if [ "$_jw" -lt 20 ]; then _jw=20; fi
  printf '     %s%s%s\n' "$DIM" "$(printf '%s' "$_je" | cut -c1-"$_jw")" "$RESET" >&2
}
# run_job <label> <progress-file|-> <command...>
# Runs the command in the background (stdout -> $JOB_OUT, stderr -> $JOB_ERR)
# while the pixel spinner plays, then returns the command's exit status. A
# marker file is used instead of `kill -0` so it also works in shells that do
# not reap children.
run_job() {
  _jl="$1" _jf="$2"; shift 2
  rm -f "$JOB_RC" "$JOB_RC.tmp" "$JOB_OUT" "$JOB_ERR"
  (
    _r=1
    trap 'echo "$_r" >"$JOB_RC.tmp"; mv -f "$JOB_RC.tmp" "$JOB_RC"' EXIT
    if "$@" >"$JOB_OUT"; then _r=0; fi
    exit "$_r"
  ) 2>"$JOB_ERR" &
  JOB_PID=$!
  spin_wait "$_jl" "$_jf"
  wait "$JOB_PID" 2>/dev/null || true
  JOB_PID=''
  _jrc=$(cat "$JOB_RC" 2>/dev/null || echo 1)
  if [ "$_jrc" != 0 ]; then job_error; fi
  return "$_jrc"
}
# ---- release base URL -----------------------------------------------------------
if [ -n "${MOZHI_RELEASE_BASE:-}" ]; then
  BASE="${MOZHI_RELEASE_BASE%/}"
  step "Using release base override: $BASE"
  TAG=""
elif [ -n "$VERSION" ]; then
  case "$VERSION" in v*) TAG="$VERSION" ;; *) TAG="v$VERSION" ;; esac
  BASE="https://github.com/${REPO}/releases/download/${TAG}"
else
  if run_job "Resolving latest release" - resolve_latest_tag; then
    TAG=$(cat "$JOB_OUT" 2>/dev/null || true)
  else
    TAG=''
  fi
  if [ -n "${TAG:-}" ]; then
    BASE="https://github.com/${REPO}/releases/download/${TAG}"
    ok "Latest release: ${TAG}"
  else
    # curl missing or redirect parse failed: use per-asset redirect endpoints.
    TAG=''
    BASE="https://github.com/${REPO}/releases/latest/download"
    warn "Could not resolve the release tag; using the latest/ endpoint."
  fi
fi
download_asset() { # download_asset <asset> <dest> : animated, fails non-zero
  if run_job "Downloading $1" "$2" fetch "${BASE}/$1" "$2"; then
    ok "Downloaded $1  ${DIM}$(human_size "$2")${RESET}"
  else
    return 1
  fi
}
# ---- checksum verification (fail closed) -------------------------------------------
sha_of() { # sha_of <file> -> hex digest
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -d' ' -f1
  else die "need 'sha256sum' or 'shasum' to verify the download"; fi
}
verify_checksum() { # verify_checksum <file> <asset-name>
  _f="$1" _name="$2"
  if [ ! -s "$TMPDIR_MZ/checksums-sha256.txt" ]; then
    run_job "Fetching checksums-sha256.txt" - \
      fetch "${BASE}/checksums-sha256.txt" "$TMPDIR_MZ/checksums-sha256.txt" \
      || die "could not download checksums-sha256.txt for this release"
  fi
  step "Verifying SHA-256 of ${_name}..."
  _want=$(grep "  ${_name}\$" "$TMPDIR_MZ/checksums-sha256.txt" | head -n 1 | cut -d' ' -f1)
  [ -n "$_want" ] || die "asset ${_name} is not listed in checksums-sha256.txt (refusing to install an unlisted file)"
  _got=$(sha_of "$_f")
  if [ "$_got" != "$_want" ]; then
    printf '%s\n' "  expected: $_want" >&2
    printf '%s\n' "  actual:   $_got" >&2
    die "SHA-256 mismatch for ${_name} - refusing to install"
  fi
  ok "Checksum verified"
}
# ---- download the interpreter -----------------------------------------------------
BIN_PATH="$TMPDIR_MZ/mozhi"
if ! download_asset "$PRIMARY_ASSET" "$BIN_PATH"; then
  if [ -n "$FALLBACK_ASSET" ]; then
    warn "${PRIMARY_ASSET} not available; trying the static fallback ${FALLBACK_ASSET}..."
    PRIMARY_ASSET="$FALLBACK_ASSET"
    download_asset "$PRIMARY_ASSET" "$BIN_PATH" \
      || die "download failed: ${PRIMARY_ASSET} is missing from ${TAG:-latest}"
  else
    die "download failed: ${PRIMARY_ASSET} is missing from ${TAG:-latest}"
  fi
fi
verify_checksum "$BIN_PATH" "$PRIMARY_ASSET"
# ---- optional TUI -----------------------------------------------------------------
if [ "$DO_TUI" = 1 ]; then
  TUI_PATH="$TMPDIR_MZ/mozhi-tui"
  if download_asset "$TUI_ASSET" "$TUI_PATH"; then
    verify_checksum "$TUI_PATH" "$TUI_ASSET"
  else
    warn "${TUI_ASSET} missing in this release; skipping the TUI."
    TUI_PATH=''
  fi
else
  TUI_PATH=''
fi
# ---- install ------------------------------------------------------------------------
if [ ! -d "$INSTALL_DIR" ]; then
  mkdir -p "$INSTALL_DIR" 2>/dev/null || die "cannot create $INSTALL_DIR (choose another location with --prefix)"
fi
if [ ! -w "$INSTALL_DIR" ]; then
  die "$INSTALL_DIR is not writable. Re-run with --prefix \"\$HOME/.local/bin\" or use sudo for --system."
fi
chmod 755 "$BIN_PATH"
# Is there already an `mz` here, and is it ours? (checked before mozhi is replaced)
MZ_STATE=none MZ_OK=0 MZ_PRESENT=0 MZ_OURS=0 MZ_OLD=''
if [ -e "$INSTALL_DIR/mz" ] || [ -L "$INSTALL_DIR/mz" ]; then
  MZ_PRESENT=1
  if mz_is_ours "$INSTALL_DIR"; then
    MZ_OURS=1
  elif mz_is_mozhi "$INSTALL_DIR"; then
    # an older Mozhi copy (or a link to another Mozhi build): replace it with
    # a shortcut to the new mozhi so mz and mozhi are always the same command
    MZ_OURS=1 MZ_OLD="$PROBE_VER"
  fi
fi
if [ -f "$INSTALL_DIR/mozhi" ] || [ -L "$INSTALL_DIR/mozhi" ]; then
  step "Replacing existing mozhi in $INSTALL_DIR..."
fi
mv -f "$BIN_PATH" "$INSTALL_DIR/mozhi" || cp "$BIN_PATH" "$INSTALL_DIR/mozhi"
ok "Installed $INSTALL_DIR/mozhi"
if [ -n "${TUI_PATH:-}" ]; then
  chmod 755 "$TUI_PATH"
  mv -f "$TUI_PATH" "$INSTALL_DIR/mozhi-tui" || cp "$TUI_PATH" "$INSTALL_DIR/mozhi-tui"
  ok "Installed $INSTALL_DIR/mozhi-tui"
fi
# the short `mz` command: a symlink to mozhi (a plain copy where symlinks fail)
if [ "$DO_ALIAS" = 1 ]; then
  if [ "$MZ_PRESENT" = 1 ] && [ "$MZ_OURS" != 1 ]; then
    warn "$INSTALL_DIR/mz already exists and is not Mozhi - left untouched (no mz shortcut)."
    warn "Rename or remove it and run the installer again to get the mz shortcut."
  else
    if [ -n "$MZ_OLD" ]; then
      step "Replacing the older mz (${MZ_OLD}) so mz and mozhi stay the same..."
    fi
    rm -f "$INSTALL_DIR/mz"
    if ln -s mozhi "$INSTALL_DIR/mz" 2>/dev/null; then
      MZ_STATE=link
    elif cp "$INSTALL_DIR/mozhi" "$INSTALL_DIR/mz" 2>/dev/null; then
      MZ_STATE=copy
    fi
    if [ "$MZ_STATE" = none ]; then
      warn "could not create the mz shortcut; use mozhi instead."
    else
      ok "Installed $INSTALL_DIR/mz  ${DIM}(short for mozhi)${RESET}"
    fi
  fi
fi
# ---- PATH guidance -------------------------------------------------------------------
case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *)
    warn "$INSTALL_DIR is not on your PATH."
    printf '%s\n' "    Add it:  export PATH=\"$INSTALL_DIR:\$PATH\"" >&2
    if [ "$DO_ADDPATH" = 1 ]; then
      for rc in "$HOME/.profile" "$HOME/.bashrc" "$HOME/.zshrc"; do
        if [ -f "$rc" ] && ! grep -qF "$INSTALL_DIR" "$rc" 2>/dev/null; then
          printf '\nexport PATH="%s:$PATH"\n' "$INSTALL_DIR" >> "$rc"
          ok "Added PATH entry to $rc"
        fi
      done
    fi ;;
esac
if [ "$MZ_STATE" != none ]; then
  _other=$(command -v mz 2>/dev/null || true)
  if [ -n "$_other" ] && [ "$_other" != "$INSTALL_DIR/mz" ]; then
    warn "another 'mz' is already on your PATH ($_other); the one listed first in PATH wins."
  fi
fi
# ---- smoke test ------------------------------------------------------------------------
step "Smoke test: mozhi --version"
SMOKE_OK=0 VER_OUT=''
if VER_OUT=$("$INSTALL_DIR/mozhi" --version 2>&1); then
  SMOKE_OK=1
  ok "Mozhi is ready: $INSTALL_DIR/mozhi"
else
  if [ "$OS_NAME" = "Darwin" ]; then
    warn "The binary did not run (macOS Gatekeeper may block unsigned downloads)."
    printf '%s\n' "    Allow it:  xattr -d com.apple.quarantine $INSTALL_DIR/mozhi" >&2
  else
    if [ -n "$VER_OUT" ]; then printf '%s\n' "$VER_OUT" >&2; fi
    die "the installed binary failed to run - please report the issue at https://github.com/${REPO}/issues"
  fi
fi
# mz must behave exactly like mozhi (mz --version)
if [ "$SMOKE_OK" = 1 ] && [ "$MZ_STATE" != none ]; then
  if "$INSTALL_DIR/mz" --version >/dev/null 2>&1; then
    MZ_OK=1
  elif [ "$MZ_STATE" = link ]; then
    # some builds dislike being started through a symlink: use a plain copy
    rm -f "$INSTALL_DIR/mz"
    if cp "$INSTALL_DIR/mozhi" "$INSTALL_DIR/mz" 2>/dev/null \
       && "$INSTALL_DIR/mz" --version >/dev/null 2>&1; then
      MZ_OK=1 MZ_STATE=copy
    fi
  fi
  if [ "$MZ_OK" = 1 ]; then
    ok "mz works too: $INSTALL_DIR/mz --version"
  else
    rm -f "$INSTALL_DIR/mz"
    MZ_STATE=none
    warn "the mz shortcut did not run, so it was removed. Use mozhi."
  fi
fi
# ---- finish ----------------------------------------------------------------------------------
if [ "$SMOKE_OK" = 1 ] && [ "$SHOW_BANNER" = 1 ]; then
  success_panel
else
  if [ "$SMOKE_OK" = 1 ] && [ -n "$VER_OUT" ]; then printf '%s\n' "$VER_OUT" >&2; fi
  if [ "$MZ_OK" = 1 ]; then
    printf '%s\n' "${BOLD}  Done. Try:  mozhi --version   or   mz --version${RESET}" >&2
  else
    printf '%s\n' "${BOLD}  Done. Try:  mozhi --version${RESET}" >&2
  fi
  printf '%s\n' "${DIM}  Created by CrossberryWeb - ${SITE}${RESET}" >&2
fi
