#!/usr/bin/env python3
"""그림마다 iPhone에서 쓸 형식을 고른다. 티가 안 나는 그림만 작은 형식으로 담는다.

쓰는 법: python3 press.py <잰 결과> [--write]    먼저 press.gd로 잰다. 적은 다음에는 다시 가져온다(--import).
한 화소에 4x4는 8비트, 6x6은 3.6비트, 8x8은 2비트다. 어긋남은 PSNR(dB)이고 클수록 원본에 가깝다.
"""
import collections, os, re, sys

GAME = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game")) + "/"
BITS = {1: 8, 2: 3.56, 3: 2}
FACE, OTHER, HOLES = 43, 40, 38      # 얼굴의 색은 더 까다롭게, HOLES는 비치는 부분의 기준


def pick(name, clear, now, marks):
    want, worst = (FACE, 45) if name.endswith("head_color.webp") else (OTHER, 64)
    best = None if now == 4 else 1
    for way in (2, 3):
        psnr, most, alpha = marks[way - 1]
        same = now == 4 and psnr >= marks[3][0] - 0.3 and most <= marks[3][1] * 1.3      # 지금(ETC2)보다 나쁘지 않다
        good = same or (psnr >= want and most <= worst)
        if good and (not clear or alpha >= HOLES) and BITS[way] < BITS.get(best, now):
            best = way
    return best


def main():
    tally, before, after = collections.Counter(), 0, 0
    for line in open(sys.argv[1]):
        word = line.split()
        name = word[1].split("/game/", 1)[1]
        wide, high, clear = map(int, word[2:5])
        marks = [tuple(map(float, x.split("/"))) for x in word[5:]]
        path = GAME + name + ".import"
        text = open(path).read()
        raw = "compress/mode=0" in text
        now = 8 if raw or clear or "high_quality=true" in text else 4
        way = pick(name, clear, now, marks)
        size = wide * high * 4 / 3 / 8 / 2**20
        before += size * now
        after += size * (BITS[way] if way else now)
        tally[way] += 1
        if "--list" in sys.argv:
            print(way, name, marks)
        if way is None or "--write" not in sys.argv:
            continue
        if way == 1 and now == 8 and not raw and "high_quality=true" in text:
            continue                    # 이미 그 형식이다
        for key, value in (("compress/mode", 2), ("compress/high_quality", "true"), ("compress/high_quality_mode", way), ("mipmaps/generate", "true")):
            text = re.sub(rf"^{key}=.*$", f"{key}={value}", text, flags=re.M)
        open(path, "w").write(text)
    print(f"{before:.0f} -> {after:.0f} MiB", dict(tally))


main()
