"""업로드 전에 App Store Connect를 확인하고 팀 ID를 출력한다.

- 앱 ID(번들 ID)가 등록되어 있지 않으면 등록한다.
- App Store Connect에 앱이 아직 없으면 할 일을 알려주고 멈춘다. 앱 만들기는 API로 할 수 없다.

사용법: python3 app_store_connect.py <번들 ID> [--status]
--status는 앱 ID까지만 등록하고, 팀 ID 대신 등록 상태를 알려준다.
환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""

import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1"


def fail(message):
    # 표준 출력은 팀 ID 전용이라 오류는 표준 오류로 보낸다.
    print(f"::error::{message}", file=sys.stderr)
    sys.exit(1)


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_to_raw(der):
    """openssl의 DER 서명을 JWT가 쓰는 64바이트 형식으로 바꾼다."""
    raw = b""
    position = 2
    for _ in range(2):
        length = der[position + 1]
        number = der[position + 2 : position + 2 + length]
        raw += number.lstrip(b"\0").rjust(32, b"\0")
        position += 2 + length
    return raw


def make_token():
    now = int(time.time())
    header = {"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}
    payload = {
        "iss": os.environ["ASC_ISSUER_ID"],
        "iat": now,
        "exp": now + 600,
        "aud": "appstoreconnect-v1",
    }
    body = ".".join(b64url(json.dumps(part).encode()) for part in (header, payload))
    signed = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", os.environ["ASC_KEY_PATH"]],
        input=body.encode(),
        capture_output=True,
    )
    if signed.returncode != 0:
        fail("ASC_PRIVATE_KEY를 읽을 수 없습니다. .p8 파일 내용을 처음부터 끝까지 넣었는지 확인하세요.")
    return f"{body}.{b64url(der_to_raw(signed.stdout))}"


def call(token, method, path, body=None):
    request = urllib.request.Request(
        API + path,
        method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
    )
    for wait in (10, 20, 40, 80, None):
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code == 401:
                fail("Apple이 키를 거부했습니다. ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY가 같은 키의 값인지 확인하세요.")
            fail(f"App Store Connect 오류 {error.code}: {error.read().decode(errors='replace')}")
        except OSError as error:
            # 클라우드 Mac의 네트워크가 잠깐 끊기는 일이 있다(빌드 111). 한 시간짜리 빌드를 버리지 않게 다시 해 본다.
            if wait is None:
                fail(f"App Store Connect에 연결하지 못했습니다: {error}")
            print(f"연결이 끊겨 {wait}초 뒤에 다시 해 봅니다: {error}", file=sys.stderr, flush=True)
            time.sleep(wait)


def find(token, kind, field, bundle_id):
    query = urllib.parse.urlencode({f"filter[{field}]": bundle_id, "limit": 200})
    for item in call(token, "GET", f"/{kind}?{query}")["data"]:
        # 이 필터는 앞부분만 같은 ID도 돌려줄 수 있다.
        if item["attributes"][field if kind == "bundleIds" else "bundleId"] == bundle_id:
            return item
    return None


def main():
    bundle_id = sys.argv[1]
    token = make_token()

    registered = find(token, "bundleIds", "identifier", bundle_id)
    if registered is None:
        registered = call(token, "POST", "/bundleIds", {
            "data": {
                "type": "bundleIds",
                "attributes": {"identifier": bundle_id, "name": "Fantasy World", "platform": "IOS"},
            }
        })["data"]
        print(f"앱 ID를 등록했습니다: {bundle_id}", file=sys.stderr)

    app = find(token, "apps", "bundleId", bundle_id)
    if "--status" in sys.argv[2:]:
        print("Apple 키: 정상")
        print("앱 ID: 등록됨")
        print(f"App Store Connect 앱: {'있음' if app else '아직 없음'}")
        return
    if app is None:
        fail(f"App Store Connect에 앱이 아직 없습니다. '나의 앱'에서 번들 ID {bundle_id}로 새 앱을 만든 뒤 다시 실행하세요.")

    print(registered["attributes"]["seedId"])


if __name__ == "__main__":
    main()
