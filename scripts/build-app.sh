#!/usr/bin/env bash
# Builds build.noindex/BingPaper.app for Apple Silicon and signs it for this Mac.
# The .noindex folder keeps Spotlight from listing this copy next to the installed one.
# Usage: scripts/build-app.sh [--install]
#   --install  also copies the app to /Applications (replaces an earlier build of this fork only).
set -euo pipefail

cd "$(dirname "$0")/.."

BUNDLE_ID="io.github.greyhord.BingPaper"
APP="build.noindex/BingPaper.app"
INSTALLED="/Applications/BingPaper.app"

swift build -c release --arch arm64 --product BingPaper
BIN_DIR="$(swift build -c release --arch arm64 --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/BingPaper" "$APP/Contents/MacOS/BingPaper"
cp Support/Info.plist "$APP/Contents/Info.plist"
iconutil --convert icns Support/AppIcon.iconset --output "$APP/Contents/Resources/AppIcon.icns"
cp Support/StatusBar/StatusBarIcon*.png "$APP/Contents/Resources/"

# Ad-hoc signature: enough to run on this Mac; a locally built app is not quarantined.
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    if [[ -e "$INSTALLED" ]]; then
        existing_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INSTALLED/Contents/Info.plist" 2>/dev/null || true)"
        if [[ "$existing_id" != "$BUNDLE_ID" ]]; then
            echo "$INSTALLED is another app ($existing_id). Move it to the Trash first, then run again." >&2
            exit 1
        fi
        osascript -e 'tell application id "'"$BUNDLE_ID"'" to quit' >/dev/null 2>&1 || true
        rm -rf "$INSTALLED"
    fi
    ditto "$APP" "$INSTALLED"
    echo "Installed $INSTALLED"
fi
