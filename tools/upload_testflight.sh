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

upload() {
  xcodebuild -exportArchive \
    -archivePath build/FantasyWorld.xcarchive \
    -exportPath build/export \
    -exportOptionsPlist "$WORK/ExportOptions.plist" \
    -allowProvisioningUpdates \
    -authenticationKeyPath "$ASC_KEY_PATH" \
    -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" 2>&1 \
    | sed -E 's/(Apple|iPhone) (Distribution|Development): [^"(]*/\1 \2: *** /g' \
    | tee "$WORK/upload.log"
}

# 클라우드 Mac의 네트워크가 잠깐 끊기는 일이 있다(빌드 111, 112). 한 시간짜리 빌드를 버리지 않게,
# 연결 문제로 멈췄을 때만 다시 올린다. 다른 까닭이면 바로 멈춘다.
OFFLINE='appears to be offline|did not receive a response|network connection was lost|could not be found|timed out|Could not connect to the server|-19235'
for WAIT in 30 60 120 240 300 0; do
  if upload; then exit 0; fi
  if [[ "$WAIT" == 0 ]] || grep -q 'Upload succeeded' "$WORK/upload.log" || ! grep -qE "$OFFLINE" "$WORK/upload.log"; then exit 1; fi
  echo "::warning::Apple과 연결이 끊겨 ${WAIT}초 뒤에 다시 올립니다."
  sleep "$WAIT"
  rm -rf build/export
done
