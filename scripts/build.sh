#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

blood --version | grep -F "0.0.29"
blood check
blood test
blood lint
blood build setup_blood.main -o "$ROOT/setup-blood"

"$ROOT/setup-blood" detect --dir "$ROOT" | grep -Fx "0.0.29"
"$ROOT/setup-blood" matrix --versions "0.0.28,0.0.29" | grep -F '["0.0.28","0.0.29"]'

INSTALL_ROOT="$(mktemp -d)"
"$ROOT/setup-blood" install --version 0.0.29 --root "$INSTALL_ROOT" --cache true
"$INSTALL_ROOT/toolchains/v0.0.29/blood" --version | grep -F "0.0.29"
"$ROOT/setup-blood" install --version 0.0.29 --root "$INSTALL_ROOT" --cache true | grep -F "cache reuse: yes"
rm -rf "$INSTALL_ROOT"

(
  cd "$ROOT/examples/sample"
  if [ -f package.lock ]; then
    blood pkg fetch
  fi
  blood check
  blood test
  blood lint
  blood build sample.main -o ./sample
  ./sample | grep -F "setup-blood sample"
)
