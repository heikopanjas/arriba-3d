#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

mode=${1:-debug}
configuration=Debug
action=build
case "$mode" in
    debug) ;;
    test) action=test ;;
    release) configuration=Release ;;
    coverage) exec /usr/bin/python3 -B Tools/Coverage/run.py ;;
    *) echo "Usage: $0 [debug|test|coverage|release]" >&2; exit 2 ;;
esac

xcodegen generate
xcodebuild -quiet -project Arriba3D.xcodeproj -scheme Arriba3D \
    -destination "platform=macOS,arch=$(uname -m)" -configuration "$configuration" \
    -derivedDataPath "$PWD/.build/DerivedData" \
    "SYMROOT=$PWD/.build/Products" "OBJROOT=$PWD/.build/Intermediates" "$action"

if [[ "$mode" == release ]]; then
    /usr/bin/python3 -B Tools/Release/verify.py .build/Products/Release/Arriba3D.app
fi
