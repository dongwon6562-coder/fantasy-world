#!/usr/bin/env bash
# Godot 프로젝트를 Xcode 프로젝트로 내보내고, 서명하지 않은 iOS 앱 묶음(.xcarchive)으로 빌드한다.
# 서명은 업로드할 때 tools/upload_testflight.sh에서 한다. 그래서 이 단계에는 비밀 키가 필요 없다.
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf build
mkdir -p build/ios

Godot --headless --path game --import
Godot --headless --path game --export-release iOS ../build/ios/FantasyWorld.xcodeproj

xcodebuild archive \
  -project build/ios/FantasyWorld.xcodeproj \
  -scheme FantasyWorld \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath build/FantasyWorld.xcarchive \
  -quiet \
  CODE_SIGNING_ALLOWED=NO \
  OTHER_LDFLAGS='$(inherited) -weak_framework MetalFX' \
  CURRENT_PROJECT_VERSION="${BUILD_NUMBER:-1}"

test -f build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck

echo "앱 크기(KB):"
du -sk build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck

echo "게임 데이터 안의 크기:"
python3 tools/pck_sizes.py build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld.pck || true

echo "연결된 그래픽 프레임워크:"
otool -L build/FantasyWorld.xcarchive/Products/Applications/FantasyWorld.app/FantasyWorld | grep -E 'Metal' || true
