#!/usr/bin/env bash
# 빌드한 앱을 서명해서 TestFlight에 올린다.
# 필요한 환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY (GitHub Secrets에서 온다)
set -euo pipefail
cd "$(dirname "$0")/.."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export ASC_KEY_PATH="$WORK/AuthKey.p8"
(umask 077 && printf '%s\n' "$ASC_PRIVATE_KEY" > "$ASC_KEY_PATH")
unset ASC_PRIVATE_KEY

BUNDLE_ID="$(sed -n 's/^application\/bundle_identifier="\(.*\)"$/\1/p' game/export_presets.cfg)"
TEAM_ID="$(python3 tools/app_store_connect.py "$BUNDLE_ID")"
# 저장소가 공개라 로그도 공개된다. 팀 ID와 서명에 든 이름을 가린다.
echo "::add-mask::$TEAM_ID"

cat > "$WORK/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>${TEAM_ID}</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive \
  -archivePath build/FantasyWorld.xcarchive \
  -exportPath build/export \
  -exportOptionsPlist "$WORK/ExportOptions.plist" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$ASC_KEY_PATH" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID" 2>&1 \
  | sed -E 's/(Apple|iPhone) (Distribution|Development): [^"(]*/\1 \2: *** /g'
