"""도시 사람들의 말을 소리와 입 모양으로 만든다. 글은 lines.json에 있다.

python art/city/voices.py [모습 이름…]      (Supertonic이 있는 파이썬으로)
이미 만든 대사는 그대로 둔다. 글을 고쳤으면 그 소리와 <이름>_mouth.json의 줄을 지우고 다시 돌린다.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); GAME = f"{HERE}/../../game"
lines = json.load(open(f"{HERE}/lines.json", encoding="utf-8"))
for who in sys.argv[1:] or lines:
    voice = json.load(open(f"{GAME}/people/residents/{who}.json", encoding="utf-8"))["make"]["voice"]; out = f"{GAME}/city/talk/{who}"; os.makedirs(out, exist_ok=True)
    json.dump(lines[who], open(f"{out}/{who}.json", "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
    subprocess.run([sys.executable, f"{HERE}/../people/voice.py", f"{out}/{who}.json", voice["name"], out], env={**os.environ, "PITCH": str(voice["pitch"]), "SPEED": str(voice["speed"])}, check=True)
