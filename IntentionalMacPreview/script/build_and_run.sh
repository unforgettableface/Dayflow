#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mode="${1:-run}"
APP="$ROOT/dist/Intentional.app"
swift build --jobs 3
BIN="$(swift build --show-bin-path)/IntentionalMac"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/IntentionalMac"
cp "$ROOT/../LICENSE" "$APP/Contents/Resources/Dayflow-LICENSE.txt"
xcrun actool --compile "$APP/Contents/Resources" --platform macosx --minimum-deployment-target 14.0 --target-device mac --app-icon AppIcon --output-partial-info-plist "$ROOT/dist/Intentional-icon-info.plist" "$ROOT/AppIcon.icon"
test -s "$APP/Contents/Resources/AppIcon.icns"
test -s "$APP/Contents/Resources/Assets.car"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleExecutable</key><string>IntentionalMac</string>
<key>CFBundleIdentifier</key><string>local.intentional.mac.preview</string>
<key>CFBundleName</key><string>Intentional</string>
<key>CFBundleDisplayName</key><string>Intentional</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIconName</key><string>AppIcon</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
codesign --force --sign "${INTENTIONAL_SIGN_IDENTITY:--}" "$APP"
codesign --verify --strict "$APP"
if [[ "$mode" == "--build-only" ]]; then exit 0; fi
# Only stop the separate preview (never stock Dayflow).
pkill -x IntentionalMac >/dev/null 2>&1 || true
if [[ "$mode" == "--fixture" ]]; then open -n "$APP" --args --fixture; else open -n "$APP"; fi
if [[ "$mode" == "--verify" ]]; then sleep 2; pgrep -x IntentionalMac; fi
