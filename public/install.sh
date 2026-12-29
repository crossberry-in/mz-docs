
#!/bin/sh
# =============================================================================
# Mozhi Native Binary Installer
# Created by CrossberryWeb - https://crossberry.vercel.app
#
# Native releases ONLY:
#   - Accepts tags: vX.Y.Z (stable) and vX.Y.Z-<prerelease> (experimental
#     alpha/beta/tera builds, installable only through an explicit
#     --version pin, e.g. --version v3.20.0-tera2)
#   - Rejects tags: wasm-vX.Y.Z and all non-native tags
#   - Requires the platform's native binary asset in the release
#   - Verifies SHA-256 before installation
#
# Usage:
#   curl -fsSL https://mozhi-doc.mozhicb.workers.dev/install.sh | sh
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh -s -- --version v3.18.1
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh -s -- --version v3.20.0-tera2
#   curl -fsSL https://cdn.jsdelivr.net/gh/crossberry-in/mz-docs@main/install.sh | sh -s -- --version tera
#
# Platform matrix for v3.20.0-tera2 (all installer platforms are published):
#   linux glibc x86_64/arm64, alpine (musl) x86_64/arm64, macOS x86_64/arm64,
#   Windows x86_64, and Termux/Android x86_64/arm64 (bionic PIE builds),
#   plus mozhi-tui for linux/macOS/Windows.
#
# Options:
#   --version vX.Y.Z[-pre]  Install a specific Native or pre-release build
#   --system           Install to /usr/local/bin
#   --prefix DIR       Install to DIR/bin
#   --with-tui         Also install mozhi-tui if present
#   --add-path         Add install directory to shell profile files
#   --no-mz            Do not create the mz shortcut
#   --uninstall        Remove installed Mozhi binaries
#   --dry-run          Show the install plan and exit
#   --no-banner        Hide the logo
#   --no-anim          Disable animations
#   --no-color         Disable colors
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
# Remember the user's locale (for Unicode detection) before forcing C.
_USER_LOCALE="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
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
DRY_RUN=0
PREFIX=""
WANT_VERSION=""

# -----------------------------------------------------------------------------
# Terminal UI (presentation only)
# -----------------------------------------------------------------------------
UI_ANIM=1
UI_BANNER=1
UI_COLOR=1
UI_PID=""
UI_CURSOR_HIDDEN=0
for _arg in "$@"; do
  case "$_arg" in
    --no-anim) UI_ANIM=0 ;;
    --no-banner) UI_BANNER=0 ;;
    --no-color) UI_COLOR=0 ;;
  esac
done
if [ ! -t 2 ] || [ "${TERM:-dumb}" = "dumb" ]; then UI_ANIM=0; UI_COLOR=0; fi
[ -z "${CI:-}" ] || UI_ANIM=0
[ -z "${NO_COLOR:-}" ] || UI_COLOR=0
# Fractional sleep is not guaranteed by POSIX; no animation without it.
sleep 0.01 2>/dev/null || UI_ANIM=0

case "$_USER_LOCALE" in
  *UTF-8*|*utf-8*|*UTF8*|*utf8*) UI_UTF=1 ;;
  *) UI_UTF=0 ;;
esac

C0="" CB="" CD="" C1="" C2="" C3="" CG="" CY="" CR=""
if [ "$UI_COLOR" -eq 1 ]; then
  _e=$(printf '\033')
  C0="${_e}[0m"; CB="${_e}[1m"; CD="${_e}[2m"
  C1="${_e}[38;5;51m"; C2="${_e}[38;5;39m"; C3="${_e}[38;5;135m"
  CG="${_e}[38;5;84m"; CY="${_e}[38;5;220m"; CR="${_e}[38;5;203m"
fi

if [ "$UI_UTF" -eq 1 ]; then
  I_STEP="▚▞" I_OK="▟▙" I_WARN="▲▲" I_ERR="▜▛"
  B_FULL="█" B_EMPTY="░" B_MID="▒" B_HI="▓"
  BX_TL="╭" BX_BL="╰" BX_V="│" BX_H="─"
  WAVE="▁ ▂ ▃ ▄ ▅ ▆ ▇ █ ▇ ▆ ▅ ▄ ▃ ▂"
  SPIN="⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏"
else
  I_STEP="::" I_OK="OK" I_WARN="!!" I_ERR="XX"
  B_FULL="#" B_EMPTY="." B_MID="-" B_HI="="
  BX_TL="+" BX_BL="+" BX_V="|" BX_H="-"
  WAVE="_ . - = ^ = - ."
  SPIN='| / - \'
fi

say()  { printf '%s\n' "$*" >&2; }
step() { say "  ${C2}${I_STEP}${C0} $*"; }
ok()   { say "  ${CG}${I_OK}${C0} $*"; }
warn() { say "  ${CY}${I_WARN} $*${C0}"; }
die()  { say "  ${CR}${I_ERR} $*${C0}"; exit 1; }

# Repeat a string: ui_rep CHAR COUNT
ui_rep() {
  _s=""; _i=0
  while [ "$_i" -lt "$2" ]; do _s="$_s$1"; _i=$((_i + 1)); done
  printf '%s' "$_s"
}

ui_hide() { [ "$UI_ANIM" -eq 0 ] || { printf '\033[?25l' >&2; UI_CURSOR_HIDDEN=1; }; }
ui_show() { [ "$UI_CURSOR_HIDDEN" -eq 0 ] || { printf '\033[?25h' >&2; UI_CURSOR_HIDDEN=0; }; }

# Measure the terminal. Sets COLS, W (card width) and BW (progress bar width).
ui_width() {
  _sz=""
  [ ! -t 2 ] || _sz=$( (stty size </dev/tty) 2>/dev/null ) || _sz=""
  COLS="${_sz##* }"
  [ -n "$COLS" ] || COLS="${COLUMNS:-80}"
  case "$COLS" in *[!0-9]*) COLS=80 ;; esac
  [ "$COLS" -gt 0 ] || COLS=80
  [ "$COLS" -ge 24 ] || COLS=24
  W=$((COLS - 4)); [ "$W" -le 46 ] || W=46
  BW=$((COLS - 12)); [ "$BW" -le 32 ] || BW=32
}

# A slice of the wave: ui_wave PHASE WIDTH
ui_wave() {
  _ph="$1"; _ww="$2"; _wo=""; _wn=0
  set -f
  # shellcheck disable=SC2086
  set -- $WAVE
  shift $((_ph % $#))
  while [ "$_wn" -lt "$_ww" ]; do
    # shellcheck disable=SC2086
    [ "$#" -gt 0 ] || set -- $WAVE
    _wo="$_wo$1"; shift; _wn=$((_wn + 1))
  done
  set +f
  printf '%s' "$_wo"
}

# Rolling three-color wave that settles on its last frame.
ui_sweep() {
  [ "$UI_ANIM" -eq 1 ] || return 0
  ui_width
  _t=$((W / 3)); _k=0
  ui_hide
  while [ "$_k" -lt 14 ]; do
    printf '\r  %s%s%s%s%s%s%s' "$C1" "$(ui_wave "$_k" "$_t")" \
      "$C2" "$(ui_wave $((_k + _t)) "$_t")" \
      "$C3" "$(ui_wave $((_k + _t + _t)) $((W - _t - _t)))" "$C0" >&2
    _k=$((_k + 1))
    sleep 0.04
  done
  printf '\n' >&2
  ui_show
}

# Full redraw of the screen start (only on a real animated terminal).
ui_banner() {
  [ "$UI_BANNER" -eq 1 ] || return 0
  [ "$UI_ANIM" -eq 0 ] || printf '\033[2J\033[H' >&2
  say ""
  if [ "$UI_UTF" -eq 1 ]; then
    for _row in "${C1}██▄   ▄██" "${C1}███▄ ▄███" "${C2}██ ▀█▀ ██" \
                "${C2}██  ▀  ██" "${C3}██     ██"; do
      say "      ${_row}${C0}"
      [ "$UI_ANIM" -eq 0 ] || sleep 0.06
    done
  fi
  say "      ${CB}M O Z H I${C0}"
  say "      ${CD}by CrossberryWeb${C0}"
  ui_sweep
}

# Numbered phase heading: ui_phase N TITLE
ui_phase() {
  say ""
  say "  ${C3}[$1/4]${C0} ${CB}$2${C0}"
}

# Frosted "glass" card: ui_card TITLE "Label|Value"...
# Narrow terminals stack each value under its label.
ui_card() {
  ui_width
  _title="$1"; shift
  _line=$(ui_rep "$BX_H" "$W")
  say "  ${C2}${BX_TL}${_line}${C0}"
  say "  ${C2}${BX_V}${C0} ${C1}${B_EMPTY}${B_MID}${B_HI}${C0} ${CB}${_title}${C0}"
  for _kv in "$@"; do
    if [ "$COLS" -ge 60 ]; then
      say "  ${C2}${BX_V}${C0}   ${CD}${_kv%%|*}${C0}  ${_kv#*|}"
    else
      say "  ${C2}${BX_V}${C0}   ${CD}${_kv%%|*}${C0}"
      say "  ${C2}${BX_V}${C0}     ${_kv#*|}"
    fi
  done
  say "  ${C2}${BX_BL}${_line}${C0}"
}

# Skeleton placeholder row with a moving highlight: ui_shimmer POS WIDTH
ui_shimmer() {
  _n=0; _out=""
  while [ "$_n" -lt "$2" ]; do
    case $((_n - $1)) in
      0) _out="$_out$B_HI" ;;
      -1|1) _out="$_out$B_MID" ;;
      *) _out="$_out$B_EMPTY" ;;
    esac
    _n=$((_n + 1))
  done
  printf '%s' "$_out"
}

# Skeleton loader plus wave while a background PID runs: ui_skeleton PID LABEL
ui_skeleton() {
  ui_width
  _s1=$((COLS - 10)); [ "$_s1" -le 28 ] || _s1=28
  _s2=$((_s1 * 2 / 3))
  _f=0
  ui_hide
  printf '  %s%s%s %.*s\n\n\n\n' "$C1" "$I_STEP" "$C0" $((COLS - 6)) "$2" >&2
  while kill -0 "$1" 2>/dev/null; do
    _p=$((_f * 2 % (_s1 + 4) - 2))
    printf '\033[3A' >&2
    printf '\r\033[K  %s%s  %s%s\n' "$CD" "$B_MID$B_MID" "$(ui_shimmer "$_p" "$_s1")" "$C0" >&2
    printf '\r\033[K  %s%s  %s%s\n' "$CD" "$B_MID$B_MID" "$(ui_shimmer "$_p" "$_s2")" "$C0" >&2
    printf '\r\033[K  %s%s%s\n' "$C2" "$(ui_wave "$_f" $((_s1 + 4)))" "$C0" >&2
    _f=$((_f + 1))
    sleep 0.08
  done
  printf '\033[3A\r\033[J' >&2
  ui_show
}

# Size of the final response after redirects; 0 if unknown.
ui_remote_size() {
  command -v curl >/dev/null 2>&1 || { echo 0; return 0; }
  curl -fsSIL --max-time 10 "$1" 2>/dev/null | tr -d '\r' |
    awk 'tolower($1) == "content-length:" { n = $2 } END { print n + 0 }'
}

ui_kb() { echo "$((($1 + 1023) / 1024)) KB"; }

# Pick spinner frame N from the remaining arguments into $FRAME.
set_frame() {
  _n=$(($1 % ($# - 1)))
  shift
  shift "$_n"
  FRAME="$1"
}

# fetch() with a live progress bar. Same arguments and success/failure result.
ui_fetch() {
  if [ "$UI_ANIM" -eq 0 ]; then
    fetch "$1" "$2"
    return
  fi
  _total=$(ui_remote_size "$1") || _total=0
  _log="$TMPDIR_MZ/fetch.log"
  fetch "$1" "$2" 2>"$_log" &
  UI_PID=$!
  _f=0
  ui_width
  _t0=$(date +%s)
  ui_hide
  printf '\n\n' >&2
  while kill -0 "$UI_PID" 2>/dev/null; do
    _have=0
    [ ! -f "$2" ] || _have=$(($(wc -c <"$2")))
    set -f
    # shellcheck disable=SC2086
    set_frame "$_f" $SPIN
    set +f
    _el=$(($(date +%s) - _t0)); [ "$_el" -gt 0 ] || _el=1
    _speed=$((_have / _el))
    if [ "${_total:-0}" -gt 0 ]; then
      _pct=$((_have * 100 / _total))
      [ "$_pct" -le 100 ] || _pct=100
      _fill=$((_pct * BW / 100))
      _bar="$C2$(ui_wave "$_f" "$_fill")$CD$(ui_rep "$B_EMPTY" $((BW - _fill)))$C0"
      _bar="$_bar $(printf '%3s%%' "$_pct")"
      _info="$(ui_kb "$_have") / $(ui_kb "$_total")  $(ui_kb "$_speed")/s"
      # Narrow screens keep only speed and time left.
      [ "$COLS" -ge 44 ] || _info="$(ui_kb "$_speed")/s"
      if [ "$_speed" -gt 0 ] && [ "$_total" -gt "$_have" ]; then
        _info="$_info  $(((_total - _have) / _speed + 1))s left"
      fi
    else
      _bar="$C2$(ui_wave "$_f" "$BW")$C0"
      _info="$(ui_kb "$_have")  $(ui_kb "$_speed")/s"
    fi
    printf '\033[2A\r\033[K  %s%s%s %s\n' "$C1" "$FRAME" "$C0" "$_bar" >&2
    printf '\r\033[K    %s%.*s%s\n' "$CD" $((COLS - 5)) "$_info" "$C0" >&2
    _f=$((_f + 1))
    sleep 0.1
  done
  _rc=0
  wait "$UI_PID" || _rc=$?
  UI_PID=""
  printf '\033[2A\r\033[J' >&2
  ui_show
  if [ "$_rc" -eq 0 ]; then
    [ ! -f "$2" ] || ok "Downloaded $(ui_kb $(($(wc -c <"$2"))))"
  else
    cat "$_log" >&2
  fi
  return "$_rc"
}

usage() {
  cat <<'USAGE'
Mozhi Native Binary Installer

Usage:
  install.sh [options]

Options:
  --version vX.Y.Z[-pre] | tera
                     Install a specific Native release; a pre-release label
                     such as v3.20.0-tera2 is only installable through
                     this explicit pin. The alias "tera" selects the newest
                     published v*.*.*-tera* experimental build for this
                     platform (Linux glibc/musl, macOS, Windows, Termux)
  --system           Install to /usr/local/bin
  --prefix DIR       Install to DIR/bin
  --with-tui         Also install mozhi-tui if present
  --add-path         Add install directory to shell profile files
  --no-mz            Do not create the mz shortcut
  --uninstall        Remove installed Mozhi binaries
  --dry-run          Show the install plan and exit
  --no-banner        Hide the logo
  --no-anim          Disable animations
  --no-color         Disable colors
  -h, --help         Show this help

Environment:
  MOZHI_VERSION
  MOZHI_INSTALL_DIR
  MOZHI_RELEASE_BASE
  NO_COLOR
USAGE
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
    --dry-run) DRY_RUN=1; shift ;;
    --no-banner|--no-anim|--no-color) shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

VERSION="${WANT_VERSION:-${MOZHI_VERSION:-}}"

# A native release tag must be exactly vMAJOR.MINOR.PATCH.
_numeric_triple() {
  # $1 must be exactly MAJOR.MINOR.PATCH, all-numeric, no empty fields.
  _major="${1%%.*}"
  _tail="${1#*.}"
  [ "$_tail" != "$1" ] || return 1
  _minor="${_tail%%.*}"
  _patch="${_tail#*.}"

  case "$_major:$_minor:$_patch" in
    *[!0-9:]*|::*|:*|*:) return 1 ;;
  esac
  [ -n "$_major" ] && [ -n "$_minor" ] && [ -n "$_patch" ] || return 1
  return 0
}

is_native_tag() {
  case "$1" in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *) return 1 ;;
  esac

  _numeric_triple "${1#v}"
}

# Experimental pre-release tag: vX.Y.Z-<suffix> (e.g. v3.20.0-alpha.2).
# Installable only through an explicit --version pin; the default
# resolver keeps resolving stable releases exclusively.
is_prerelease_tag() {
  case "$1" in
    v[0-9]*.[0-9]*.[0-9]*-*) ;;
    *) return 1 ;;
  esac

  _core="${1%%-*}"
  _numeric_triple "${_core#v}" || return 1

  _suf="${1#*-}"
  case "$_suf" in
    *[!0-9A-Za-z.-]*) return 1 ;;
  esac
  [ -n "$_suf" ] || return 1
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

  # Fast path: GitHub's redirect resolves the newest release with zero API
  # calls, so shared IPs and CI runners never hit the unauthenticated rate
  # limit. If the newest release lacks this platform's asset, the redirect
  # 404s and the API scan below takes over (it skips releases that do not
  # carry the exact asset).
  _loc=$(curl -fsSI -o /dev/null -w '%{redirect_url}' \
    "https://github.com/${REPO}/releases/latest/download/${PRIMARY_ASSET}" 2>/dev/null) || _loc=""
  printf '%s\n' "$_loc" | grep -Eq '/releases/download/v[0-9]+\.[0-9]+\.[0-9]+/' || _loc=""
  if [ -n "$_loc" ]; then
    _tag=${_loc#*releases/download/}
    _tag=${_tag%%/*}
    if is_native_tag "$_tag"; then
      printf '%s\n' "$_tag"
      return 0
    fi
  fi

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

# Resolve the newest published tera prerelease (vX.Y.Z-teraN) that carries
# this machine's exact native binary asset. Drafts are skipped; the release
# is expected to be flagged prerelease, so the default stable resolver and
# GitHub's "latest" never select a tera build implicitly.
resolve_tera_tag() {
  command -v curl >/dev/null 2>&1 || {
    warn "curl is required to discover the latest tera prerelease."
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
      sed -nE 's/^[[:space:]]*"tag_name":[[:space:]]*"(v[0-9]+\.[0-9]+\.[0-9]+-tera[0-9]+)",?$/\1/p')

    [ -n "$_tags" ] || {
      _page=$((_page + 1))
      continue
    }

    for _tag in $_tags; do
      _release=$(curl -fsSL \
        -H "Accept: application/vnd.github+json" \
        -H "X-GitHub-Api-Version: 2022-11-28" \
        "${API}/releases/tags/${_tag}" 2>/dev/null) || continue

      printf '%s\n' "$_release" |
        grep -Eq '"draft":[[:space:]]*false' || continue

      # Require the exact platform binary before selecting a tera build.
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

# Android/Termux detection: Termux exports TERMUX_VERSION, plain Android
# kernels report "Android" for uname -o. Bionic builds are Termux-native.
IS_ANDROID=0
if [ -n "${TERMUX_VERSION:-}" ]; then
  IS_ANDROID=1
elif [ "$(uname -o 2>/dev/null)" = "Android" ]; then
  IS_ANDROID=1
elif case "${PREFIX:-}" in *com.termux*) true ;; *) false ;; esac; then
  IS_ANDROID=1
fi

case "$MACHINE" in
  x86_64|amd64|AMD64) ARCH_TAG="x86_64" ;;
  aarch64|arm64|ARM64) ARCH_TAG="arm64" ;;
  *) die "Unsupported CPU architecture: $MACHINE" ;;
esac

LIBC_TAG=""
case "$OS_NAME" in
  Linux)
    if [ "$IS_ANDROID" -eq 1 ]; then
      LIBC_TAG="bionic"
    elif [ -r /etc/os-release ] &&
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
  bionic-arm64)
    PRIMARY_ASSET="mozhi-interpreter-android-arm64"
    TUI_ASSET="mozhi-tui-linux-arm64"
    ;;
  bionic-x86_64)
    PRIMARY_ASSET="mozhi-interpreter-android-x86_64"
    TUI_ASSET="mozhi-tui-linux-amd64"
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
  if [ "$DRY_RUN" -eq 1 ]; then
    ok "Dry run: would uninstall from $INSTALL_DIR"
    exit 0
  fi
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

START_TIME=$(date +%s)
TMPDIR_MZ=$(mktemp -d 2>/dev/null || mktemp -d -t mozhi) ||
  die "Could not create temporary directory"
cleanup() {
  [ -z "$UI_PID" ] || kill "$UI_PID" 2>/dev/null || true
  ui_show
  rm -rf "$TMPDIR_MZ"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

ui_banner
ui_width
ui_phase 1 "Release"

# Resolve the release. Explicit pins accept stable and pre-release Native
# tags; the default resolver stays stable-only.
if [ -n "$VERSION" ]; then
  case "$VERSION" in
    tera|TERA|Tera)
      # tera channel alias: newest tera prerelease carrying this platform's
      # asset. Mirror overrides stay pinned to exact tags, fail closed here.
      [ -z "${MOZHI_RELEASE_BASE:-}" ] ||
        die "MOZHI_RELEASE_BASE requires an explicit tag; the tera alias only works with live release discovery"
      step "Resolving the latest tera prerelease..."
      TAG=$(resolve_tera_tag) ||
        die "No tera prerelease with $PRIMARY_ASSET found; pin one explicitly, e.g. --version v3.20.0-tera2"
      ok "Selected tera prerelease: $TAG"
      ;;
    v*) TAG="$VERSION" ;;
    *) TAG="v$VERSION" ;;
  esac
  if is_native_tag "$TAG"; then
    :
  elif is_prerelease_tag "$TAG"; then
    warn "Experimental pre-release $TAG — intended for testing, not production installs"
  else
    die "Rejected non-Native release tag: $TAG (expected vX.Y.Z or vX.Y.Z-<prerelease>)"
  fi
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
  _rc=0
  if [ "$UI_ANIM" -eq 1 ]; then
    resolve_latest_tag >"$TMPDIR_MZ/tag" 2>"$TMPDIR_MZ/resolve.log" &
    UI_PID=$!
    ui_skeleton "$UI_PID" "Finding latest release"
    wait "$UI_PID" || _rc=$?
    UI_PID=""
    cat "$TMPDIR_MZ/resolve.log" >&2
  else
    step "Searching for the latest compatible Native release..."
    resolve_latest_tag >"$TMPDIR_MZ/tag" || _rc=$?
  fi
  [ "$_rc" -eq 0 ] || die "No compatible Native release found for ${PRIMARY_ASSET}. WASM releases are ignored."
  TAG=$(cat "$TMPDIR_MZ/tag")
  is_native_tag "$TAG" || die "Release resolver returned a non-Native tag: $TAG"
  BASE="https://github.com/${REPO}/releases/download/${TAG}"
  ok "Selected Native release: $TAG"
fi

say ""
ui_card "Mozhi Native installer" \
  "Platform|$OS_NAME / $ARCH_TAG ${LIBC_TAG:+($LIBC_TAG)}" \
  "Asset   |$PRIMARY_ASSET" \
  "Release |$TAG" \
  "Install |$INSTALL_DIR"
say ""

if [ "$DRY_RUN" -eq 1 ]; then
  ok "Dry run: nothing downloaded or installed"
  exit 0
fi

# Download native binary, with the existing Linux musl fallback.
BIN_PATH="$TMPDIR_MZ/mozhi"
ui_phase 2 "Download"
step "Downloading $PRIMARY_ASSET..."
if ! ui_fetch "${BASE}/${PRIMARY_ASSET}" "$BIN_PATH"; then
  [ -n "$FALLBACK_ASSET" ] || die "Native binary not found: $PRIMARY_ASSET"
  warn "$PRIMARY_ASSET unavailable; trying $FALLBACK_ASSET"
  PRIMARY_ASSET="$FALLBACK_ASSET"
  ui_fetch "${BASE}/${PRIMARY_ASSET}" "$BIN_PATH" ||
    die "Native binary not found: $PRIMARY_ASSET"
fi
[ -s "$BIN_PATH" ] || die "Downloaded binary is empty"

# Fetch and verify checksums. No installation occurs before verification.
CHECKSUM_FILE="$TMPDIR_MZ/checksums-sha256.txt"
ui_phase 3 "Verify"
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
  if ui_fetch "${BASE}/${TUI_ASSET}" "$TUI_PATH" && [ -s "$TUI_PATH" ]; then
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
ui_phase 4 "Install"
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
ui_sweep
ui_card "Ready" \
  "Version |$TAG" \
  "SHA-256 |$(printf '%.16s' "$ACTUAL")..." \
  "Time    |$(($(date +%s) - START_TIME))s" \
  "Run     |mozhi --version"
say ""
say "  ${CD}Created by CrossberryWeb - $SITE${C0}"
