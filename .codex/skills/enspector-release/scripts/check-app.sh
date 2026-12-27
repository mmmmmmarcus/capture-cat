#!/bin/bash
set -euo pipefail
app=${1:?Supply path to Enspector.app}
plist="$app/Contents/Info.plist"
read_key() { plutil -extract "$1" raw -o - "$plist"; }
codesign --verify --deep --strict --verbose=2 "$app"
identity=$(codesign -dvvv "$app" 2>&1)
grep -F 'TeamIdentifier=Q9MD524YL5' <<<"$identity"
grep -F 'Authority=Developer ID Application:' <<<"$identity"
grep -F '(runtime)' <<<"$identity"
[[ $(read_key CFBundleIdentifier) == com.marcusfei.InspectShooter ]]
[[ $(read_key CFBundleIconName) == Enspector ]]
for file in Assets.car Enspector.icns Capso-BSL-1.1.txt; do
    test -s "$app/Contents/Resources/$file"
done
echo "Enspector $(read_key CFBundleShortVersionString) ($(read_key CFBundleVersion))"
if [[ ${2:-} == --publish ]]; then
    grep -F 'Timestamp=' <<<"$identity"
    test -d "$app/Contents/Frameworks/Sparkle.framework"
    [[ $(read_key SUFeedURL) == https://* ]]
    [[ -n $(read_key SUPublicEDKey) ]]
    xcrun stapler validate "$app"
    spctl --assess --type execute -vv "$app"
fi
