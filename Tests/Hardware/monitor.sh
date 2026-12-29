#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p .build/MonitorCheck
cp .build/Products/Debug/Arriba3D.app/Contents/Resources/Assets.car .build/MonitorCheck/
xcrun swiftc -swift-version 6 -g -module-cache-path .build/ModuleCache \
    -F .build/Products/Debug -framework ArribaCore \
    -Xlinker -rpath -Xlinker "$PWD/.build/Products/Debug" \
    Arriba3D/{AppDelegate,MonitorModel,MonitorView,MonitorWindow,MenuIcon,AxisRow,CapView,CapRenderer,CapSurface}.swift \
    Tests/Hardware/Monitor/*.swift -o .build/MonitorCheck/MonitorCheck
exec .build/MonitorCheck/MonitorCheck "$@"
