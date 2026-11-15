#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build-cache/clang .build-cache/swift
export CLANG_MODULE_CACHE_PATH="$PWD/.build-cache/clang"
export SWIFTPM_MODULECACHE_OVERRIDE="$PWD/.build-cache/swift"
swift build --disable-sandbox --build-system native -c release -debug-info-format none --cache-path "$PWD/.build-cache" -Xswiftc -module-cache-path -Xswiftc "$PWD/.build-cache/swift"
APP="$PWD/dist/TankBridge.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/TankBridge "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
echo "Собрано: $APP"
