#!/bin/bash
# Syntax/type check with the same flags as appliance.mk, but -fsyntax-only, so it needs no
# linker and no ldid.
#
#   bash tools/check-compile.sh            check FRKit and the example appliance
#   bash tools/check-compile.sh FILE...    check only these files (paths relative to where you run it)
#
# From an app that uses FRKit as a submodule:
#   FRK_CHECK_FLAGS=-Isrc bash FRKit/tools/check-compile.sh src/*.m
#
# Environment: SDK (default FRKit/vendor/sdk/iPhoneOS9.3.sdk), FRK_CHECK_FLAGS (extra flags).
# Exit status 0 = no errors (warnings are printed but do not fail the run).
# Needs the SDK (`make sdk` in example/, or tools/setup-sdk.sh) and clang (Xcode Command Line Tools).

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${SDK:-$ROOT/vendor/sdk/iPhoneOS9.3.sdk}"
[ -d "$SDK" ] || { echo "SDK missing: run $ROOT/tools/setup-sdk.sh first (or set SDK)"; exit 1; }

FLAGS="-target armv7-apple-ios8.0 -isysroot $SDK -fobjc-arc -Os -Wall -Wno-unused-function \
-Wno-deprecated-declarations -Wno-objc-property-no-attribute -I$ROOT -I$ROOT/example/src $FRK_CHECK_FLAGS"

if [ $# -gt 0 ]; then FILES="$*"; else FILES=$(ls "$ROOT"/{Core,Debug,Media,Net,Storage,UI}/*.m "$ROOT"/example/src/*.m); fi

errors=0; warned=0; checked=0
for f in $FILES; do
  checked=$((checked + 1))
  out=$(clang $FLAGS -fsyntax-only "$f" 2>&1)
  status=$?
  if [ $status -ne 0 ]; then errors=$((errors + 1)); fi
  if [ -n "$out" ]; then
    [ $status -eq 0 ] && warned=$((warned + 1))
    echo "== $f"
    echo "$out"
  fi
done

echo
echo "checked $checked files: $errors with errors, $warned with warnings only"
[ $errors -eq 0 ]
