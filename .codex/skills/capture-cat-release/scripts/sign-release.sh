#!/bin/bash
set -euo pipefail
app=${1:?Supply the Release build path to CaptureCat.app}
identity=${2:?Supply the Developer ID Application identity hash}
bash "$(dirname "$0")/check-app.sh" "$app"
framework="$app/Contents/Frameworks/Sparkle.framework/Versions/Current"

# SwiftPM may copy universal helper binaries even when the application targets only arm64.
while IFS= read -r -d '' file; do
    if [[ $(file -b "$file") == "Mach-O universal binary"* ]]; then
        lipo "$file" -thin arm64 -output "$file"
    fi
done < <(find "$framework/" -type f -print0)

# Sign inside out with a secure timestamp and no development entitlements.
for item in "$framework"/{Autoupdate,Updater.app,XPCServices/*.xpc} "$app/Contents/Frameworks/Sparkle.framework" "$app"; do
    codesign --force --sign "$identity" --timestamp --options runtime "$item"
    codesign -dvvv "$item" 2>&1 | grep 'Timestamp='
done
bash "$(dirname "$0")/check-app.sh" "$app"
