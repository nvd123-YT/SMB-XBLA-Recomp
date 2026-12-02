#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK_VERSION="0.12.0"
SDK_DIR="$ROOT/.tools/rexglue-sdk-$SDK_VERSION"
RECOMP="$ROOT/recomp"
GAME="$RECOMP/game"
LOGS="$ROOT/logs"
REXGLUE_BIN="${REXGLUE_BIN:-}"

fail() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Missing required command: $1"; }

for cmd in curl ditto find xxd cmake ninja xcodebuild python3; do need "$cmd"; done

XCODE_VERSION="$(xcodebuild -version 2>/dev/null | awk '/^Xcode / {print $2; exit}')"
XCODE_MAJOR="${XCODE_VERSION%%.*}"
[[ "$XCODE_MAJOR" =~ ^[0-9]+$ ]] || fail "Could not determine Xcode version. Install Xcode 26 or newer."
(( XCODE_MAJOR >= 26 )) || fail "ReXGlue 0.12.0 needs Xcode 26 or newer; found $XCODE_VERSION."

case "$(uname -m)" in
  arm64) SDK_ARCH="mac-arm64" ;;
  x86_64) SDK_ARCH="mac-amd64" ;;
  *) fail "Unsupported Mac CPU architecture: $(uname -m)" ;;
esac

if [[ -z "$REXGLUE_BIN" ]] && command -v rexglue >/dev/null 2>&1; then
  REXGLUE_BIN="$(command -v rexglue)"
fi
VERSION=""
if [[ -n "$REXGLUE_BIN" && -x "$REXGLUE_BIN" ]]; then
  VERSION="$("$REXGLUE_BIN" --version 2>&1 || true)"
fi

if [[ "$VERSION" != *"$SDK_VERSION"* ]]; then
  mkdir -p "$SDK_DIR"
  ZIP="$ROOT/.tools/rexglue-sdk-$SDK_VERSION-$SDK_ARCH.zip"
  URL="https://github.com/rexglue/rexglue-sdk/releases/download/v$SDK_VERSION/rexglue-sdk-$SDK_VERSION-$SDK_ARCH.zip"
  if [[ ! -s "$ZIP" ]]; then
    echo "Downloading ReXGlue $SDK_VERSION ($SDK_ARCH)..."
    curl -fL --retry 3 --retry-delay 2 "$URL" -o "$ZIP"
  fi
  echo "Extracting ReXGlue SDK..."
  ditto -x -k "$ZIP" "$SDK_DIR"
  REXGLUE_BIN="$(find "$SDK_DIR" -type f -name rexglue -perm -111 -print -quit 2>/dev/null || true)"
  if [[ -z "$REXGLUE_BIN" ]]; then
    REXGLUE_BIN="$(find "$SDK_DIR" -type f -name rexglue -print -quit 2>/dev/null || true)"
    [[ -n "$REXGLUE_BIN" ]] && chmod +x "$REXGLUE_BIN"
  fi
fi
[[ -n "$REXGLUE_BIN" && -x "$REXGLUE_BIN" ]] || fail "ReXGlue executable not found. Set REXGLUE_BIN to its path."
VERSION="$("$REXGLUE_BIN" --version 2>&1 || true)"
[[ "$VERSION" == *"$SDK_VERSION"* ]] || fail "Expected ReXGlue $SDK_VERSION, found: $VERSION"

SDK_PREFIX="$(cd "$(dirname "$REXGLUE_BIN")/.." && pwd)"
export REXGLUE_BIN
export CMAKE_PREFIX_PATH="$SDK_PREFIX${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export PATH="$(dirname "$REXGLUE_BIN"):$PATH"

PACKAGE="${1:-}"
if [[ -z "$PACKAGE" ]]; then
  PACKAGE="$(find "$HOME/Downloads/Super Meat Boy (World) (XBLA)" \
    -path '*/58410A5A/000D0000/*' -type f ! -name '.DS_Store' -print -quit 2>/dev/null || true)"
fi
if [[ -z "$PACKAGE" ]]; then
  PACKAGE="$(find "$HOME/Downloads" -path '*/58410A5A/000D0000/*' \
    -type f ! -name '.DS_Store' -print -quit 2>/dev/null || true)"
fi
[[ -n "$PACKAGE" && -f "$PACKAGE" ]] || fail "XBLA package not found. Pass its full path as the first argument."
PACKAGE="$(cd "$(dirname "$PACKAGE")" && pwd)/$(basename "$PACKAGE")"

MAGIC="$(dd if="$PACKAGE" bs=1 count=4 2>/dev/null || true)"
case "$MAGIC" in
  LIVE|PIRS|"CON ") ;;
  *) fail "Not an Xbox STFS package (LIVE/PIRS/CON): $MAGIC" ;;
esac
TITLE_ID="$(xxd -p -s 0x360 -l 4 "$PACKAGE" | tr '[:lower:]' '[:upper:]' | tr -d '\n')"
[[ "$TITLE_ID" == "58410A5A" ]] || fail "Wrong STFS title ID: $TITLE_ID (expected 58410A5A)."

echo "Verified Super Meat Boy XBLA package: $PACKAGE"
mkdir -p "$RECOMP" "$LOGS"

# Reuse any previous extraction, including one with nested package folders.
XEX="$(find "$GAME" -type f -iname default.xex -print -quit 2>/dev/null || true)"
if [[ -z "$XEX" ]]; then
  if [[ -d "$GAME" ]] && [[ -n "$(find "$GAME" -type f -print -quit 2>/dev/null || true)" ]]; then
    fail "$GAME already contains files but no default.xex. Move that folder aside and retry."
  fi
  echo "Extracting package with ReXGlue..."
  "$REXGLUE_BIN" vfs dump "$PACKAGE" "$GAME"
  XEX="$(find "$GAME" -type f -iname default.xex -print -quit 2>/dev/null || true)"
fi
[[ -n "$XEX" ]] || fail "Package extraction completed, but no default.xex was found under $GAME."

XEX_REL="${XEX#"$RECOMP"/}"
GAME_ROOT="$(dirname "$XEX_REL")"
if [[ ! -f "$RECOMP/SuperMeatBoy_manifest.toml" ]]; then
  [[ ! -e "$RECOMP/CMakeLists.txt" ]] || fail "A CMakeLists.txt exists without an SMB manifest. Move recomp/ aside and retry."
  (cd "$RECOMP" && "$REXGLUE_BIN" init --project-name SuperMeatBoy --xex-path "$XEX_REL" --game-root "$GAME_ROOT" --scan-dll)
fi

# Convert the generated executable target into a Finder-launchable macOS app bundle.
python3 - "$RECOMP/CMakeLists.txt" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
anchor = "rexglue_setup_target(SuperMeatBoy)"
if anchor not in text:
    raise SystemExit(f"Expected ReXGlue target not found in {path}")
if "MACOSX_BUNDLE TRUE" not in text:
    text += """

if (APPLE)
  set_target_properties(SuperMeatBoy PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_BUNDLE_NAME "Super Meat Boy Recompiled"
    MACOSX_BUNDLE_GUI_IDENTIFIER "com.nvd123.smbxblarecomp"
    MACOSX_BUNDLE_SHORT_VERSION_STRING "0.1.0"
    MACOSX_BUNDLE_BUNDLE_VERSION "0.1.0"
  )
endif ()
"""
    path.write_text(text)
PY

echo "Running ReXGlue code generation..."
if ! (cd "$RECOMP" && "$REXGLUE_BIN" codegen SuperMeatBoy_manifest.toml --log-file "$LOGS/codegen.log"); then
  echo "Code generation failed. Recent log output:" >&2
  tail -80 "$LOGS/codegen.log" 2>/dev/null || true
  fail "Send logs/codegen.log. Do not use --force to bypass validation."
fi

echo "Code generation succeeded. Building the native Mac app..."
"$ROOT/scripts/build-macos.sh"
