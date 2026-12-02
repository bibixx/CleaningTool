#!/usr/bin/env bash
# Builds a release binary and wraps it in build/CleaningTool.app.
# The .app bundle matters: Accessibility permission is granted per app bundle.
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="CleaningTool"
BUNDLE_ID="com.bibixx.cleaningtool"
APP_DIR="build/${APP_NAME}.app"

swift build -c release --arch arm64 --arch x86_64
BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/${APP_NAME}"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN_PATH" "$APP_DIR/Contents/MacOS/${APP_NAME}"

ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"
"$BIN_PATH" --export-icon "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP_DIR/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Cleaning Tool</string>
    <key>CFBundleDisplayName</key><string>Cleaning Tool</string>
    <key>CFBundleExecutable</key><string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

# Accessibility permission is tied to the app's code signature. An ad-hoc signature
# changes with every build, so macOS would forget the permission each time. Signing
# with a real certificate keeps it stable. Override with SIGN_IDENTITY=... if needed.
SIGN_IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | grep -m1 -E '"(Apple Development|Developer ID Application)' | awk '{print $2}' || true)}"
if [[ -n "$SIGN_IDENTITY" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" "$APP_DIR"
else
    echo "warning: no signing certificate found, signing ad-hoc; Accessibility permission will reset on every rebuild" >&2
    codesign --force --sign - "$APP_DIR"
fi
echo "Built $APP_DIR"
