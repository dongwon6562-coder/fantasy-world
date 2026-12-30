"""성의 네 사람이 놀랐을 때의 말(talk/harm)을 소리로 만든다. 여느 말은 art/people/resident.py <이름> voice가 만든다.

python art/castle/voices.py      (Supertonic이 있는 파이썬으로)
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); GAME = f"{HERE}/../../game/people"
LINES = {"julian": {"witness": ["그만해요!"]}, "hartmann": {"witness": ["이게 무슨 짓이오!"]}, "ottilie": {"witness": ["세상에, 여기는 성 안입니다!"]}, "siegrid": {"witness": ["물러서시오!"]}}
for who, words in LINES.items():
    v = json.load(open(f"{GAME}/residents/{who}.json", encoding="utf-8"))["make"]["voice"]
    out = f"{GAME}/talk/harm/{who}"; os.makedirs(out, exist_ok=True)
    json.dump(words, open(f"{out}/{who}.json", "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
    subprocess.run([sys.executable, f"{HERE}/../people/voice.py", f"{out}/{who}.json", v["name"], out], env={**os.environ, "PITCH": str(v["pitch"]), "SPEED": str(v["speed"])}, check=True)
