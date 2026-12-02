#!/bin/zsh
set -eu
cd "${0:A:h}/../.."
TB_ARCHS="arm64 x86_64" ./build.sh
DRIVER="$PWD/dist/TankBridgeAudio.driver"
mkdir -p "$DRIVER/Contents/MacOS" "$DRIVER/Contents/Resources" .build-cache/driver
for arch in arm64 x86_64; do
  xcrun clang -arch "$arch" -mmacosx-version-min=12.0 -O2 -fblocks -bundle \
    '-DkDriver_Name="TankBridgeAudio"' '-DkDevice_Name="TankBridge Audio"' \
    '-DkPlugIn_BundleID="local.tankbridge.audio"' '-DkPlugIn_Icon=""' \
    -DkHas_Driver_Name_Format=false -DkNumber_Of_Channels=2 \
    vendor/blackhole/BlackHole.c -framework CoreAudio -framework CoreFoundation -framework Accelerate \
    -o ".build-cache/driver/$arch"
done
lipo -create .build-cache/driver/arm64 .build-cache/driver/x86_64 -output "$DRIVER/Contents/MacOS/TankBridgeAudio"
cp packaging/macos/driver.plist "$DRIVER/Contents/Info.plist"
cp vendor/blackhole/LICENSE "$DRIVER/Contents/Resources/LICENSE"
codesign --force --sign - "$DRIVER"
for binary in dist/TankBridge.app/Contents/MacOS/TankBridge "$DRIVER/Contents/MacOS/TankBridgeAudio"; do
  architectures="$(lipo -archs "$binary")"
  [[ " $architectures " == *" arm64 "* && " $architectures " == *" x86_64 "* ]] || { echo "Missing universal architecture: $binary ($architectures)" >&2; exit 1; }
done
STAGE="$PWD/.build-cache/pkg-root"
# Only the generated staging directory is replaced; installed apps/drivers are untouched.
rm -rf "$STAGE"
mkdir -p "$STAGE/Applications" "$STAGE/Library/Audio/Plug-Ins/HAL"
ditto dist/TankBridge.app "$STAGE/Applications/TankBridge.app"
ditto "$DRIVER" "$STAGE/Library/Audio/Plug-Ins/HAL/TankBridgeAudio.driver"
pkgbuild --analyze --root "$STAGE" .build-cache/pkg-components.plist
python3 - <<'PYCOMPONENTS'
import plistlib
from pathlib import Path
path = Path('.build-cache/pkg-components.plist')
components = plistlib.loads(path.read_bytes())
for component in components:
    component['BundleIsRelocatable'] = False
path.write_bytes(plistlib.dumps(components))
PYCOMPONENTS
pkgbuild --root "$STAGE" --component-plist .build-cache/pkg-components.plist --ownership recommended --identifier local.tankbridge.package \
  --version 2.0.0 --install-location / .build-cache/TankBridge-component.pkg
productbuild --distribution packaging/macos/distribution.xml --package-path .build-cache \
  --resources packaging/macos dist/TankBridge-2.0.0-macOS-universal.pkg
codesign --verify --deep --strict dist/TankBridge.app
codesign --verify --strict "$DRIVER"
echo 'Installer built. Requires administrator approval and restart. Not Developer ID signed or notarized.'
