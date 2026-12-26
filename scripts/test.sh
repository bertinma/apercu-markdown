#!/bin/bash
# Lance les tests avec les seuls Command Line Tools (sans Xcode).
# Compile hors du projet : iCloud ajoute dans Documents des attributs que la signature refuse.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f Resources/vendor/mermaid.min.js ] || scripts/vendor.sh
tools="$(xcode-select -p)"
exec swift test --scratch-path "$HOME/Library/Caches/apercu-markdown/tests" \
  -Xswiftc -plugin-path -Xswiftc "$tools/usr/lib/swift/host/plugins/testing" \
  -Xlinker -rpath -Xlinker "$tools/Library/Developer/Frameworks" \
  -Xlinker -rpath -Xlinker "$tools/Library/Developer/usr/lib" "$@"
