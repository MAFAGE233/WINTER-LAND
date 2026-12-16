#!/usr/bin/env bash
set -euo pipefail
umask 077
[[ "$TEAM" != TEAMID0000 && -n "$PROVISION" && -n "$CERT" && -n "$KC_PASSWORD" ]]
kc="$RUNNER_TEMP/winter.keychain-db"
printf '%s' "$CERT" | base64 -D > "$RUNNER_TEMP/winter.p12"
printf '%s' "$PROVISION" | base64 -D > "$RUNNER_TEMP/winter.mobileprovision"
security create-keychain -p "$KC_PASSWORD" "$kc"
security set-keychain-settings -lut 18000 "$kc"
security unlock-keychain -p "$KC_PASSWORD" "$kc"
security import "$RUNNER_TEMP/winter.p12" -P "$CERT_PASSWORD" -A -t cert -f pkcs12 -k "$kc"
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$KC_PASSWORD" "$kc"
security list-keychains -d user -s "$kc"
security cms -D -i "$RUNNER_TEMP/winter.mobileprovision" > "$RUNNER_TEMP/profile.plist"
UUID=$(/usr/libexec/PlistBuddy -c 'Print UUID' "$RUNNER_TEMP/profile.plist")
export UUID
echo "$UUID" > "$RUNNER_TEMP/uuid"
dest="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$dest"
cp "$RUNNER_TEMP/winter.mobileprovision" "$dest/$UUID.mobileprovision"
python3 tools/ios.py
xcodebuild -project build/ios/WinterLand.xcodeproj -scheme WinterLand -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$PWD/build/WinterLand.xcarchive" \
  CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_IDENTITY="Apple Distribution" \
  PROVISIONING_PROFILE="$UUID" archive
xcodebuild -exportArchive -archivePath "$PWD/build/WinterLand.xcarchive" \
  -exportPath "$PWD/build/export" -exportOptionsPlist build/ExportOptions.plist
