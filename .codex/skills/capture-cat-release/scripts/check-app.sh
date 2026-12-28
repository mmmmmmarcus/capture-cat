#!/bin/bash
set -euo pipefail
app=${1:?Supply path to CaptureCat.app}
plist="$app/Contents/Info.plist"
read_key() { plutil -extract "$1" raw -o - "$plist"; }
codesign --verify --deep --strict --verbose=2 "$app"
identity=$(codesign -dvvv "$app" 2>&1)
grep -F 'TeamIdentifier=Q9MD524YL5' <<<"$identity"
grep -F 'Authority=Developer ID Application:' <<<"$identity"
grep -F '(runtime)' <<<"$identity"
[[ $(read_key CFBundleIdentifier) == com.marcusfei.InspectShooter ]]
[[ $(read_key CFBundleName) == CaptureCat ]]
[[ $(read_key CFBundleDisplayName) == CaptureCat ]]
[[ $(read_key CFBundleExecutable) == CaptureCat ]]
[[ $(lipo -archs "$app/Contents/MacOS/CaptureCat") == arm64 ]]
[[ $(read_key CFBundleIconName) == CaptureCat ]]
for file in Assets.car CaptureCat.icns Capso-BSL-1.1.txt; do
    test -s "$app/Contents/Resources/$file"
done
echo "CaptureCat $(read_key CFBundleShortVersionString) ($(read_key CFBundleVersion))"
if [[ ${2:-} == --publish ]]; then
    grep -F 'Timestamp=' <<<"$identity"
    test -d "$app/Contents/Frameworks/Sparkle.framework"
    while IFS= read -r -d '' file; do
        if [[ $(file -b "$file") == Mach-O* ]]; then
            [[ $(lipo -archs "$file") == arm64 ]] || { echo "Unexpected architecture in $file" >&2; exit 1; }
        fi
    done < <(find "$app/Contents" -type f -print0)
    [[ $(read_key SUFeedURL) == https://* ]]
    [[ -n $(read_key SUPublicEDKey) ]]
    xcrun stapler validate "$app"
    spctl --assess --type execute -vv "$app"
fi
