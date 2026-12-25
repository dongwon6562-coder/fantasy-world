"""Apple이 빌드 처리를 마칠 때까지 기다렸다가 TestFlight의 '테스트할 내용'을 채운다.

사용법: python3 testflight_notes.py <번들 ID> <빌드 번호> <안내 글 파일>
환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""

import sys
import time
import urllib.parse

from app_store_connect import call, fail, find, make_token

LOCALE = "ko"
WAIT_MINUTES = 40


def find_build(app_id, number):
    query = urllib.parse.urlencode({"filter[app]": app_id, "filter[version]": number, "limit": 1})
    builds = call(make_token(), "GET", f"/builds?{query}")["data"]
    return builds[0] if builds else None


def wait_for_build(app_id, number):
    for _ in range(WAIT_MINUTES):
        build = find_build(app_id, number)
        state = build["attributes"]["processingState"] if build else "아직 목록에 없음"
        print(f"빌드 {number}: {state}", flush=True)
        if state == "VALID":
            return build
        if state in ("FAILED", "INVALID"):
            fail(f"Apple이 빌드 {number}을 받아들이지 않았습니다: {state}")
        time.sleep(60)
    fail(f"빌드 {number}의 처리가 {WAIT_MINUTES}분 안에 끝나지 않았습니다.")


def write_notes(build_id, text):
    token = make_token()
    notes = call(token, "GET", f"/builds/{build_id}/betaBuildLocalizations")["data"]
    for note in notes:
        if note["attributes"]["locale"] == LOCALE:
            call(token, "PATCH", f"/betaBuildLocalizations/{note['id']}", {
                "data": {"type": "betaBuildLocalizations", "id": note["id"], "attributes": {"whatsNew": text}}
            })
            return
    call(token, "POST", "/betaBuildLocalizations", {
        "data": {
            "type": "betaBuildLocalizations",
            "attributes": {"locale": LOCALE, "whatsNew": text},
            "relationships": {"build": {"data": {"type": "builds", "id": build_id}}},
        }
    })


def main():
    bundle_id, number, path = sys.argv[1:4]
    with open(path, encoding="utf-8") as file:
        text = file.read().strip()
    app = find(make_token(), "apps", "bundleId", bundle_id)
    build = wait_for_build(app["id"], number)
    write_notes(build["id"], text)
    print("테스트할 내용을 채웠습니다.")


if __name__ == "__main__":
    main()
