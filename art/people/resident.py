"""주민 만드는 도구. game/people/residents/<이름>.json에 적은 대로 얼굴, 몸, 옷, 털, 목소리를 만들어 게임에 넣는다.

/root/gv/bin/python resident.py <이름> [body skin cloth hair voice build]   (적지 않으면 모두)
/root/gv/bin/python resident.py --draw <새 이름> [씨앗]                       (주사위를 굴려 새 주민의 글을 쓴다)

make에 child(나이)를 적으면 어른으로 만든 다음 아이의 비율로 바꾼다(child.py).
글 하나에 만드는 법(make), 옷감과 털의 색, 하루 일(day), 집(home), 대사(lines)가 모두 들어 있다.
살갗의 UV는 누구나 같은 자리를 가리키므로, 사진은 손으로 만든 사람(빵집 주인, 마르타)의 것을 다시 쓰고 요철은 살결마다 한 벌을 나눠 쓴다.
환경 변수: BUILD(작업 폴더들이 있는 곳), HUM(GNM과 MakeHuman이 있는 곳), BPY와 TTS(각각의 파이썬)
"""
import json
import os
import random
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.environ.get("GAME_PEOPLE") or os.path.abspath(f"{HERE}/../../game/people")
BUILD, HUM = os.environ.get("BUILD", "/root/build"), os.environ.get("HUM", "/root/hum")
BPY, TTS = os.environ.get("BPY", "/root/bv/bin/python"), os.environ.get("TTS", "/root/tts/v/bin/python")
STEPS = ("body", "skin", "cloth", "hair", "voice", "build")


def run(cmd, log, **env):
    with open(log, "w") as f:
        code = subprocess.run([str(c) for c in cmd], stdout=f, stderr=subprocess.STDOUT, cwd="/tmp", env={**os.environ, "OPENBLAS_NUM_THREADS": "1", **env}).returncode
    if code:
        sys.exit(f"{log}\n" + "".join(open(log).readlines()[-12:]))


def squeeze(path):
    """게임이 그림을 눌러 담게 적어 둔다. 적지 않으면 한 장이 메모리를 4배로 쓰고 멀리서 자글거린다."""
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w") as f:
            f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
                    f'compress/high_quality={"false" if "_orm" in path else "true"}\nmipmaps/generate=true\n')


def make(name, steps):
    spec = f"{GAME}/residents/{name}.json"
    whole = json.load(open(spec, encoding="utf-8"))
    me = whole["make"]
    lady = me["sex"] == "woman"
    base = f"{BUILD}/{'neighbor' if lady else 'baker'}"      # 피부 사진을 옮겨 둔 사람
    box = f"{BUILD}/resident_{name}"
    os.makedirs(box, exist_ok=True)
    log = lambda s: f"{box}/{s}.log"
    if "body" in steps:
        run([sys.executable, f"{HERE}/body.py", f"{HUM}/gnm", f"{HUM}/faces{'_f' if lady else ''}.npz", f"{box}/body.npz", spec], log("body"))
        shutil.copy(f"{base}/lm_px.npy", box)
        os.makedirs(f"{GAME}/residents/measure", exist_ok=True)
        size = json.load(open(f"{box}/measure.json"))
        if me.get("tall"):
            size.update(eyes=[round(a * me["tall"], 4) for a in size["eyes"]], height=round(size["height"] * me["tall"], 3), stance=round(size["stance"] * me["tall"], 4))
        json.dump(size, open(f"{GAME}/residents/measure/{name}.json", "w"))
        print(name, open(f"{box}/measure.json").read())
    if "skin" in steps:
        run([sys.executable, f"{HERE}/skin_maps.py", f"{base}/body.npz", f"{base}/skinuv2048.npz", f"{HUM}/mh/x", box, "head", spec], log("skin"))
        for kind, q in (("normal", 93), ("orm", 88)):
            mine = kind == "normal" and "lines" in me["skin"]        # 주름을 따로 그린 사람은 요철도 제 것을 쓴다
            out = f"{GAME}/textures/{name}_head_normal.webp" if mine else f"{GAME}/textures/skin_{me['skin']['kind']}_{kind}.webp"
            if mine or not os.path.exists(out):
                Image.open(f"{box}/head_{kind}.png").resize((768, 768) if mine else (1024, 1024), Image.LANCZOS).save(out, quality=q, method=4)
                squeeze(out)

    def cloth():
        if "cloth" in steps:
            for f in os.listdir(box):
                if f.startswith(("part_cloth", "part_leather", "part_steel")):
                    os.remove(f"{box}/{f}")
            for part in me["wear"]:       # 겉옷은 속옷 위에 입히므로 차례로
                run([BPY, f"{HERE}/clothes.py", box, "smile", part], log(part), **me["settings"])

    def hair():
        if "hair" in steps:
            for f in os.listdir(box):
                if f.startswith(("part_hair", "part_lash")):
                    os.remove(f"{box}/{f}")
            run([sys.executable, f"{HERE}/hair.py", box, "smile", f"{GAME}/textures/hair.webp", spec], log("hair"))

    def voice():
        if "voice" in steps:
            talk = f"{GAME}/talk/{name}"
            os.makedirs(talk, exist_ok=True)
            json.dump(whole["lines"], open(f"{talk}/{name}.json", "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
            v = me["voice"]
            run([TTS, f"{HERE}/voice.py", f"{talk}/{name}.json", v["name"], talk], log("voice"), PITCH=str(v["pitch"]), SPEED=str(v["speed"]))

    with ThreadPoolExecutor(3) as pool:
        for job in [pool.submit(f) for f in (cloth, hair, voice)]:
            job.result()
    if "build" in steps:
        run([sys.executable, f"{HERE}/collar.py", box], log("collar"))
        run([BPY, f"{HERE}/build.py", box, f"{GAME}/models/{name}.glb", "smile", ",".join(me["leave_out"]) or "-", *([me["child"]] if me.get("child") else [])], log("build"), TALL=str(me.get("tall", 1)))
        glb = f"{GAME}/models/{name}.glb"
        run([sys.executable, f"{HERE}/../light/pack.py", glb], log("pack"))
        run([sys.executable, f"{HERE}/waist.py", name], log("waist"))
        if not os.path.exists(glb + ".import"):       # 그림자는 <이름>_light.res가 드리우므로 그림자용 모양을 따로 담지 않는다
            with open(glb + ".import", "w") as f:
                f.write('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\nmeshes/create_shadow_meshes=false\n')
        print(name, os.path.getsize(f"{GAME}/models/{name}.glb") // 1000, "KB")


def draw(name, seed):
    """어울리는 것끼리 묶어 둔 표에서 골라, 말과 하루는 비워 둔 주민의 글을 쓴다."""
    r = random.Random(seed)
    lady, age = r.random() < .5, r.choices(("young", "middle", "old"), (4, 4, 2))[0]
    if age == "old" and not lady:
        age = "middle"
    faces = r.sample(range(25 if lady else 27), 2)
    k = r.uniform(.5, .75)
    grey = {"young": r.uniform(.05, .2), "middle": r.uniform(.15, .6), "old": r.uniform(.8, 1)}[age]
    dark, bright = r.choice((((.06, .038, .025), (.17, .105, .065)), ((.115, .05, .022), (.36, .165, .07)), ((.17, .095, .04), (.44, .28, .13)), ((.16, .085, .045), (.36, .21, .12)), ((.03, .025, .022), (.09, .07, .055))))
    dye = lambda: [round(c * r.uniform(.85, 1.15), 3) for c in r.choice(((.150, .055, .040), (.050, .080, .150), (.060, .080, .045), (.095, .070, .095), (.105, .075, .050), (.075, .125, .125), (.16, .11, .04)))]
    wool = lambda: ["wool", dict(tint=dye(), stain=[.10, .08, .06], stain_amount=round(r.uniform(.25, .6), 2), sheen=.45)]
    if lady:
        head = "veiled" if age != "young" or r.random() < .4 else "bun"
        wear, gown = ["gown", "skirt"] + (["veil"] if head == "veiled" else []) + ["shoes"], wool()
        clothes = dict(cloth__gown=gown, cloth__skirt=gown if r.random() < .6 else wool())
        beard = "none"
    else:
        hat = r.random() < .4
        head = "capped" if hat else "back" if age == "middle" and r.random() < .3 else "short"
        beard = r.choice(("none", "stubble") if age == "young" else ("full", "whiskers", "stubble", "none"))
        wear = ["trousers", "shirt"] + (["vest"] if r.random() < .5 else []) + ["shoes"] + (["hat"] if hat else [])
        clothes = dict(cloth__trousers=wool(), cloth__vest=wool(), cloth__hat=wool())
    tan = r.uniform(.84, 1.02)
    make_ = dict(sex="woman" if lady else "man", stand="old" if age == "old" else "woman" if lady else "man", face={str(faces[0]): round(k, 2), str(faces[1]): round(1.06 - k, 2)},
                 body=[round(r.gauss(0, .7), 2), round(r.uniform(.9, 1.2) * (1 if lady else -1), 2), round(r.gauss(0, .5) - (1 if age == "old" else 0), 2)], seed=seed, smile=round(r.uniform(.5, 1.1), 2),
                 skin=dict(kind=("woman_" if lady else "man_") + age, red=round(r.uniform(.5, 1.1), 2), tone=[round(tan, 3), round(tan ** 1.4, 3), round(tan ** 1.8, 3)], freckles=round(max(0, r.gauss(-.2, .5)), 2)),
                 hair=dict(head=head, beard=beard, grey=round(grey, 2)), wear=wear, leave_out=["cloth__waistapron"] if lady and r.random() < .5 else [], settings=dict(NECK=".070"), eye=r.choice(("brown", "blue", "green", "grey")),
                 voice=dict(name=("F" if lady else "M") + str(r.randint(1, 5)), pitch=round(r.uniform(.94, 1.05), 2), speed=.9 if age == "old" else round(r.uniform(.97, 1.08), 2)))
    out = f"{GAME}/residents/{name}.json"
    if os.path.exists(out):
        sys.exit(f"{out}가 이미 있다")
    json.dump(dict(title=name, make=make_, hair=[dark, bright, [round((a + .45) / 2, 3) for a in bright]], clothes=clothes, day=[], home={}, topics=[], lines={}, moods={}, chats=[]), open(out, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
    print("썼다:", out)


if __name__ == "__main__":
    if sys.argv[1] == "--draw":
        draw(sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else random.randrange(10 ** 6))
    else:
        make(sys.argv[1], sys.argv[2:] or STEPS)
