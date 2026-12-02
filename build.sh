#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build-cache/clang .build-cache/swift dist
export CLANG_MODULE_CACHE_PATH="$PWD/.build-cache/clang"
export SWIFTPM_MODULECACHE_OVERRIDE="$PWD/.build-cache/swift"
ARCHS=(${=TB_ARCHS:-arm64 x86_64})
BINARIES=()
for arch in $ARCHS; do
  swift build --disable-sandbox --build-system native -c release -debug-info-format none \
    --arch "$arch" --scratch-path ".build/$arch" --cache-path "$PWD/.build-cache" \
    -Xswiftc -module-cache-path -Xswiftc "$PWD/.build-cache/swift"
  BINARIES+=(".build/$arch/release/TankBridge")
done
APP="$PWD/dist/TankBridge.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create $BINARIES -output "$APP/Contents/MacOS/TankBridge"
cp Info.plist "$APP/Contents/"
cp LICENSE THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
echo "Built: $APP"
