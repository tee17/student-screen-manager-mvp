#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="$ROOT_DIR/StudentScreenManagerMac"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
RESOURCE_DIR="$APP_DIR/Resources"
APP_NAME="StudentScreenManagerMac"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
DMG_PATH="$DIST_DIR/$APP_NAME-1.0.0.dmg"
DMG_STAGING="$BUILD_DIR/dmg-root"
ICONSET="$BUILD_DIR/AppIcon.iconset"

mkdir -p "$BUILD_DIR" "$DIST_DIR"

swiftc -O \
  -framework SwiftUI \
  -framework AppKit \
  -framework Combine \
  "$APP_DIR"/*.swift \
  -o "$BUILD_DIR/$APP_NAME"

rm -rf "$BUILD_DIR/Resources"
mkdir -p "$BUILD_DIR/Resources"
cp -R "$RESOURCE_DIR/." "$BUILD_DIR/Resources/"
chmod 644 "$BUILD_DIR/Resources/congcong_questions.json" \
  "$BUILD_DIR/Resources/congcong-school-LICENSE.txt" \
  "$BUILD_DIR/Resources/AppIcon.png"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_CONTENTS/MacOS" "$APP_CONTENTS/Resources"
cp "$BUILD_DIR/$APP_NAME" "$APP_CONTENTS/MacOS/$APP_NAME"
chmod 755 "$APP_CONTENTS/MacOS/$APP_NAME"
cp "$APP_DIR/Info.plist" "$APP_CONTENTS/Info.plist"
cp -R "$RESOURCE_DIR/." "$APP_CONTENTS/Resources/"
chmod 644 "$APP_CONTENTS/Resources/congcong_questions.json" \
  "$APP_CONTENTS/Resources/congcong-school-LICENSE.txt" \
  "$APP_CONTENTS/Resources/AppIcon.png"

rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$RESOURCE_DIR/AppIcon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -z "$((size * 2))" "$((size * 2))" "$RESOURCE_DIR/AppIcon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP_CONTENTS/Resources/AppIcon.icns"

plutil -lint "$APP_CONTENTS/Info.plist"
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"
rm -f "$DMG_PATH"
hdiutil create -volname "Student Screen Manager" -srcfolder "$DMG_STAGING" -ov -format UDZO "$DMG_PATH"
hdiutil verify "$DMG_PATH"

shasum -a 256 "$DMG_PATH" > "$DMG_PATH.sha256"

echo "Built app: $APP_BUNDLE"
echo "Built dmg: $DMG_PATH"
echo "Resources: $APP_CONTENTS/Resources"
