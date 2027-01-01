#!/usr/bin/env bash
# Godot 프로젝트를 Xcode 프로젝트로 내보내고, 서명하지 않은 iOS 앱 묶음(.xcarchive)으로 빌드한다.
# 서명은 업로드할 때 tools/upload_testflight.sh에서 한다. 그래서 이 단계에는 비밀 키가 필요 없다.
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf build
mkdir -p build/ios

Godot --headless --path game --import
Godot --headless --path game --export-release iOS ../build/ios/FantasyWorld.xcodeproj

# 게임 데이터를 내용은 그대로 두고 더 촘촘히 담는다(5분쯤). 올리기 전에 멈춰야 하므로, 실패하면 빌드도 실패한다.
PCK="$(find "$PWD/build/ios" -name '*.pck' | head -1)"
test -n "$PCK"
WHOLE="$PWD/build/whole.pck"
cp -c "$PCK" "$WHOLE" 2>/dev/null || cp "$PCK" "$WHOLE"
Godot --headless --path tools/tighten -s tighten.gd -- "$PCK"

# 다시 담은 데이터의 그림, 모형, 소리를 모두 읽어 보고, 게임을 600프레임 켜서 담기 전과 견준다.
# 망가진 데이터를 읽다 멈춰 설 수 있어서 15분이 지나면 끊는다.
CHECK="$PWD/tools/tighten/check.gd"
limited() { perl -e 'alarm 900; exec @ARGV or die' "$@"; }
boot() { (cd "$(dirname "$WHOLE")" && limited Godot --headless --main-pack "$1" --quit-after 600 2>&1 || echo "ERROR: 켜 보다가 끝나 버림") | grep -E 'ERROR|읽지 못함' | sed -E 's/[0-9]+/N/g' | sort -u || true; }
(cd build && limited Godot --headless --main-pack "$PCK" -s "$CHECK")
boot "$WHOLE" > build/boot_before.txt
boot "$PCK" > build/boot_after.txt
echo "켜 본 기록의 오류: 담기 전 $(wc -l < build/boot_before.txt)줄, 담은 뒤 $(wc -l < build/boot_after.txt)줄"
head -20 build/boot_after.txt | cut -c1-200
NEW_ERRORS="$(comm -13 build/boot_before.txt build/boot_after.txt)"
if [[ -n "$NEW_ERRORS" ]]; then echo "::error::다시 담은 데이터에서 새 오류가 나옵니다"; echo "$NEW_ERRORS" | head -40; exit 1; fi
rm -f "$WHOLE"

# 앱이 모르는 사이에 커지는 것을 막는다. 일부러 키우는 것이면 이 숫자를 올린다.
LIMIT_MIB=1900
SIZE_MIB=$(( $(wc -c < "$PCK") / 1048576 ))
if (( SIZE_MIB > LIMIT_MIB )); then echo "::error::게임 데이터가 ${SIZE_MIB}MiB로 한도 ${LIMIT_MIB}MiB를 넘습니다"; exit 1; fi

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
