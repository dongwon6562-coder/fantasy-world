#!/usr/bin/env bash
# 클라우드 Mac에 Godot과 iOS 내보내기 템플릿을 설치한다.
# 버전을 올릴 때는 아래 체크섬도 godot-builds의 releases/*.json 값으로 바꾼다.
set -euo pipefail

VERSION="4.8"
case "$(uname -m)" in
  arm64)
    EDITOR_ARCH="arm64"
    EDITOR_SHA512="3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5"
    ;;
  *)
    EDITOR_ARCH="x86_64"
    EDITOR_SHA512="17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8"
    ;;
esac
TEMPLATES_SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"

BASE_URL="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
INSTALL_DIR="$HOME/godot"
TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates/${VERSION}.stable"

download() { # 주소, 저장할 파일, sha512
  curl --fail --silent --show-error --location --retry 3 --output "$2" "$1"
  echo "$3  $2" | shasum -a 512 --check
}

if [[ ! -d "$INSTALL_DIR/Godot.app" ]]; then
  mkdir -p "$INSTALL_DIR"
  download "$BASE_URL/Godot_v${VERSION}-stable_macos.${EDITOR_ARCH}.zip" "$RUNNER_TEMP/godot.zip" "$EDITOR_SHA512"
  unzip -q "$RUNNER_TEMP/godot.zip" -d "$INSTALL_DIR"
fi

if [[ ! -f "$TEMPLATE_DIR/ios.zip" ]]; then
  mkdir -p "$TEMPLATE_DIR"
  download "$BASE_URL/Godot_v${VERSION}-stable_export_templates.tpz" "$RUNNER_TEMP/templates.tpz" "$TEMPLATES_SHA512"
  unzip -qoj "$RUNNER_TEMP/templates.tpz" templates/ios.zip templates/version.txt -d "$TEMPLATE_DIR"
  rm "$RUNNER_TEMP/templates.tpz"
fi

echo "$INSTALL_DIR/Godot.app/Contents/MacOS" >> "$GITHUB_PATH"
