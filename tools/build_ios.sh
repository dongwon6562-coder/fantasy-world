#!/usr/bin/env bash
# Godot 프로젝트를 Xcode 프로젝트로 내보내고, 서명하지 않은 iOS 앱 묶음(.xcarchive)으로 빌드한다.
# 서명은 업로드할 때 tools/upload_testflight.sh에서 한다. 그래서 이 단계에는 비밀 키가 필요 없다.
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf build
mkdir -p build/ios

Godot --headless --path game --import
Godot --headless --path game --export-release iOS ../build/ios/FantasyWorld.xcodeproj

# 게임 데이터를 내용은 그대로 두고 더 촘촘히 담는다(5분쯤). 실패하면 원래의 것을 그대로 쓴다.
PCK="$(find "$PWD/build/ios" -name '*.pck' | head -1)"
test -n "$PCK"
Godot --headless --path tools/tighten -s tighten.gd -- "$PCK" || { echo "::warning::촘촘히 담지 못해 원래의 데이터를 씁니다"; rm -f "$PCK.new"; }

# 홈 화면에 보이는 앱 이름. Godot의 config/name을 바꾸지 않고 여기서만 바꾼다.
APP_NAME="아르벨론"

xcodebuild archive \
  -project build/ios/FantasyWorld.xcodeproj \
  -scheme FantasyWorld \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath build/FantasyWorld.xcarchive \
  -quiet \
  CODE_SIGNING_ALLOWED=NO \
  OTHER_LDFLAGS='$(inherited) -weak_framework MetalFX' \
  INFOPLIST_KEY_CFBundleDisplayName="$APP_NAME" \
  CURRENT_PROJECT_VERSION="${BUILD_NUMBER:-1}"

test -f build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck

echo "홈 화면의 앱 이름: $(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/Info.plist || true)"

echo "앱 크기(KB):"
du -sk build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck

echo "게임 데이터 안의 크기:"
python3 tools/pck_sizes.py build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck || true

echo "연결된 그래픽 프레임워크:"
otool -L build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld | grep -E 'Metal' || true
