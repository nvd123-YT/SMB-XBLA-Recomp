#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RECOMP="$ROOT/recomp"
LOGS="$ROOT/logs"
REXGLUE_BIN="${REXGLUE_BIN:-}"

fail() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

[[ -f "$RECOMP/SuperMeatBoy_manifest.toml" ]] || fail "Run scripts/bootstrap-macos.sh first."
[[ -f "$RECOMP/CMakeLists.txt" ]] || fail "ReXGlue CMake project not found."
for cmd in cmake ninja find uname sysctl; do command -v "$cmd" >/dev/null 2>&1 || fail "Missing command: $cmd"; done

if [[ -z "$REXGLUE_BIN" ]] && command -v rexglue >/dev/null 2>&1; then
  REXGLUE_BIN="$(command -v rexglue)"
fi
if [[ -z "$REXGLUE_BIN" ]]; then
  REXGLUE_BIN="$(find "$ROOT/.tools" -type f -name rexglue -perm -111 -print -quit 2>/dev/null || true)"
fi
[[ -n "$REXGLUE_BIN" && -x "$REXGLUE_BIN" ]] || fail "ReXGlue not found. Run bootstrap or set REXGLUE_BIN."
VERSION="$("$REXGLUE_BIN" --version 2>&1 || true)"
[[ "$VERSION" == *"0.12.0"* ]] || fail "Expected ReXGlue 0.12.0, found: $VERSION"

SDK_PREFIX="$(cd "$(dirname "$REXGLUE_BIN")/.." && pwd)"
export CMAKE_PREFIX_PATH="$SDK_PREFIX${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export PATH="$(dirname "$REXGLUE_BIN"):$PATH"

case "$(uname -m)" in
  arm64) PRESET="mac-arm64" ;;
  x86_64) PRESET="mac-amd64" ;;
  *) fail "Unsupported Mac CPU architecture." ;;
esac

mkdir -p "$LOGS"
echo "Configuring $PRESET and building Release..."
if ! (
  cd "$RECOMP"
  cmake --preset "$PRESET"
  cmake --build --preset "$PRESET-release" --parallel "$(sysctl -n hw.ncpu)"
) 2>&1 | tee "$LOGS/build-macos.log"; then
  fail "macOS build failed. Send logs/build-macos.log."
fi

APP="$(find "$RECOMP/out/build/$PRESET" -type d -name SuperMeatBoy.app -print -quit 2>/dev/null || true)"
[[ -n "$APP" ]] || fail "Build completed but SuperMeatBoy.app was not found."
printf '\nBuild complete:\n%s\n\nLaunch with:\nopen "%s"\n' "$APP" "$APP"
