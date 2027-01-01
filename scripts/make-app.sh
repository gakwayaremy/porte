#!/bin/bash
# Run on a Mac: tests, builds and bundles Porte.app.
set -euo pipefail
cd "$(dirname "$0")/.."
blood="${BLOOD:-$HOME/.blood/bin/blood}"
app="dist/Porte.app"
mkdir -p build
# Callbacks are linked whatever the target, so the Windows file is left out of
# the copy that gets built.
work=build/mac
rm -rf "$work"
mkdir -p "$work"
cp -R package.blood package.lock src assets "$work"
rm "$work/src/win.blood"
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)
(
cd "$work"
"$blood" test
"$blood" build porte.mac.main --release -o ../porte
if [ -n "${UNIVERSAL:-}" ]; then
    "$blood" build porte.mac.main --release --target macos-x64 -o ../porte-x64
fi
)
if [ -n "${UNIVERSAL:-}" ]; then
    mv build/porte build/porte-arm64
    lipo -create build/porte-arm64 build/porte-x64 -output build/porte
fi
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp build/porte "$app/Contents/MacOS/porte"
cp assets/icons/icon.icns "$app/Contents/Resources/porte.icns"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Porte</string>
    <key>CFBundleIdentifier</key><string>com.eligapris.porte</string>
    <key>CFBundleExecutable</key><string>porte</string>
    <key>CFBundleIconFile</key><string>porte</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
# There is no signing certificate, so name the app by identifier alone. Without
# this macOS ties Screen Recording permission to one build and asks every time.
codesign --force --sign - --identifier com.eligapris.porte \
    -r='designated => identifier "com.eligapris.porte"' "$app"
echo "built $app"
