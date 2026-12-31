#!/usr/bin/env bash
# Bootstrap Blood 0.0.29 so the setup-blood CLI can be built.
# This script is intentionally small: checksum verification, host detection,
# and extraction only. Version resolution, caching policy, and later installs
# live in the Blood CLI.
set -euo pipefail

BOOTSTRAP_VERSION="0.0.29"
ROOT="${SETUP_BLOOD_ROOT:-$HOME/.blood}"
DEST="$ROOT/toolchains/v$BOOTSTRAP_VERSION"

host_target() {
  local platform
  platform="$(uname -sm)"
  case "$platform" in
    "Linux x86_64") printf '%s\n' "linux-x86_64" ;;
    "Linux aarch64"|"Linux arm64") printf '%s\n' "linux-arm64" ;;
    "Darwin arm64") printf '%s\n' "macos-arm64" ;;
    *)
      echo "setup-blood bootstrap: unsupported host '$platform'" >&2
      exit 1
      ;;
  esac
}

sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print tolower($1)}'
  else
    echo "setup-blood bootstrap: sha256sum or shasum is required" >&2
    exit 1
  fi
}

already_installed() {
  [ -x "$DEST/blood" ] && [ -s "$DEST/std-store/sysroot.k2" ] || return 1
  local reported
  reported="$("$DEST/blood" --version | head -n 1)"
  case "$reported" in
    "blood $BOOTSTRAP_VERSION"|"blood $BOOTSTRAP_VERSION "*) return 0 ;;
    *) return 1 ;;
  esac
}

if already_installed; then
  echo "bootstrap compiler $BOOTSTRAP_VERSION already present at $DEST"
  exit 0
fi

TARGET="$(host_target)"
ASSET="blood-$BOOTSTRAP_VERSION-$TARGET.tar.gz"
BASE="https://github.com/anomalyco/blood/releases/download/v$BOOTSTRAP_VERSION"
WORKDIR="$(mktemp -d)"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

curl -fL --proto '=https' --retry 3 -o "$WORKDIR/$ASSET" "$BASE/$ASSET"
curl -fL --proto '=https' --retry 3 -o "$WORKDIR/SHA256SUMS.txt" "$BASE/SHA256SUMS.txt"

EXPECTED="$(awk -v asset="$ASSET" '
  $2 == asset || $2 == "./" asset { print tolower($1); found=1 }
  END { if (!found) exit 1 }
' "$WORKDIR/SHA256SUMS.txt")"
ACTUAL="$(sha256_file "$WORKDIR/$ASSET")"
if [ "$ACTUAL" != "$EXPECTED" ]; then
  echo "setup-blood bootstrap: SHA-256 mismatch for $ASSET" >&2
  exit 1
fi

tar -tzf "$WORKDIR/$ASSET" > "$WORKDIR/names.txt"
while IFS= read -r member; do
  case "$member" in
    /*|[A-Za-z]:*) echo "setup-blood bootstrap: unsafe archive path $member" >&2; exit 1 ;;
  esac
  case "/$member/" in
    */../*) echo "setup-blood bootstrap: unsafe archive path $member" >&2; exit 1 ;;
  esac
done < "$WORKDIR/names.txt"

tar -tvzf "$WORKDIR/$ASSET" > "$WORKDIR/verbose.txt"
while IFS= read -r line; do
  case "$line" in
    -*|d*|"") ;;
    *) echo "setup-blood bootstrap: unsafe archive entry $line" >&2; exit 1 ;;
  esac
done < "$WORKDIR/verbose.txt"

mkdir -p "$DEST"
tar -xzf "$WORKDIR/$ASSET" -C "$DEST"
chmod +x "$DEST/blood"
if [ -f "$DEST/blood-dev" ]; then
  chmod +x "$DEST/blood-dev"
fi

REPORTED="$("$DEST/blood" --version | head -n 1)"
case "$REPORTED" in
  "blood $BOOTSTRAP_VERSION"|"blood $BOOTSTRAP_VERSION "*) ;;
  *)
    echo "setup-blood bootstrap: compiler reported '$REPORTED'" >&2
    exit 1
    ;;
esac

echo "bootstrapped blood $BOOTSTRAP_VERSION at $DEST"
