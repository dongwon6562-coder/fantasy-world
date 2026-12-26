"""음유시인의 류트와 그 가락. 모형도 가락도 새로 만든다.

bv python lute.py model    game/people/models/lute.glb
gv python lute.py tune     game/people/sounds/lute_1.ogg, lute_2.ogg (줄을 뜯는 소리를 계산해서 만든다. 가락은 이 게임을 위해 지었다)
"""
import os
import subprocess
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../game/people")


def model():
    """목이 +x, 앞판이 +z를 보는 류트. 몸통 가운데가 0이다."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)

    def mesh(name, V, F, UV):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(x, -z, y) for x, y, z in V], [], F)          # 게임의 y 위, z 앞으로 나가게
        uv = me.uv_layers.new()
        for lp in me.loops:
            uv.data[lp.index].uv = UV[lp.vertex_index]
        me.shade_smooth()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        return ob

    def grid(P, UV, flip=False):
        h, w = P.shape[:2]
        i = np.arange(h * w).reshape(h, w)
        F = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        return P.reshape(-1, 3).tolist(), (F[:, ::-1] if flip else F).tolist(), UV.reshape(-1, 2).tolist()

    t = np.linspace(0, 1, 22)
    x = -.20 + .42 * t
    half = .155 * np.sin(np.pi * np.clip(t, 0, 1) ** .72) ** .62 * (1 - .10 * t)      # 배 모양의 너비
    half[-1] = .022
    half = np.maximum(half, np.where(t > .8, .022, 0))
    # 등: 갈빗대를 이어 붙인 둥근 통
    a = np.linspace(-np.pi / 2, np.pi / 2, 28)
    rib = 1 + .018 * np.abs(np.sin((a + np.pi / 2) * 9 / 2))
    P = np.stack([np.broadcast_to(x[:, None], (22, 28)), half[:, None] * np.sin(a) * rib, -half[:, None] * np.cos(a) * .92 * rib], -1)
    mesh("wood__back", *grid(P, np.stack(np.broadcast_arrays(a[None] * .25, t[:, None] * .6), -1), True))
    s = np.linspace(-1, 1, 9)
    P = np.stack([np.broadcast_to(x[:, None], (22, 9)), half[:, None] * s, np.full((22, 9), .002)], -1)
    mesh("wood__board", *grid(P, np.stack(np.broadcast_arrays(s[None] * .2, t[:, None] * .6), -1)))

    def box(name, lo, hi, bend=0.):
        c = np.array([[x_, y_, z_] for x_ in (lo[0], hi[0]) for y_ in (lo[1], hi[1]) for z_ in (lo[2], hi[2])], float)
        c[4:, 2] += bend
        F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        V = [c[i] for f in F for i in f]
        UV = [(V[k][0] * .8 + V[k][2], V[k][1] * 2) for k in range(24)]
        ob = mesh(name, [v.tolist() for v in V], [tuple(range(k, k + 4)) for k in range(0, 24, 4)], UV)
        ob.data.shade_flat()

    def ring(name, r0, r1, z, n=26):
        b = np.linspace(0, 2 * np.pi, n)
        P = np.stack([np.stack([.045 + r * np.cos(b), r * np.sin(b), np.full(n, z)], -1) for r in (r0, r1)])
        mesh(name, *grid(P, P[..., :2] * 2))

    ring("wood__dark", .001, .034, .0035)                      # 울림구멍
    ring("wood__neck", .034, .040, .0040)
    box("wood__dark2", (.10, -.021, .002), (.50, .021, .010))   # 지판
    box("wood__neck2", (.18, -.020, -.026), (.50, .020, .002))
    box("wood__neck3", (.495, -.019, -.022), (.63, .019, .004), -.10)       # 뒤로 꺾인 줄감개집
    box("wood__dark3", (-.135, -.050, .002), (-.120, .050, .012))           # 줄걸이
    for k in range(6):
        for sg in (-1, 1):
            u = .52 + k * .018
            z = -.012 - (u - .495) / .135 * .10
            box(f"wood__peg{k}{sg}", (u - .004, min(sg * .018, sg * .045), z - .004), (u + .004, max(sg * .018, sg * .045), z + .004))
    for k in range(7):
        y = -.015 + k * .005
        box(f"steel__string{k}", (-.128, y - .0006, .0125), (.50, y + .0006, .0137))
    # 재질이 같은 것끼리 합친다
    for kind, start in (("wood__back", ("wood__back",)), ("wood__board", ("wood__board",)), ("wood__neck", ("wood__neck",)), ("wood__dark", ("wood__dark", "wood__peg")), ("steel__string", ("steel__string",))):
        obs = [o for o in bpy.data.objects if o.name.startswith(start)]
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        if len(obs) > 1:
            bpy.ops.object.join()
        obs[0].name = kind
    bpy.ops.export_scene.gltf(filepath=f"{GAME}/models/lute.glb", export_format="GLB", export_materials="NONE", export_animations=False, export_yup=True)


SR = 32000


def pluck(f, long, power, rng, bright=.5):
    """줄 하나를 뜯는다(카플러스와 스트롱의 방법)."""
    n = int(SR * long)
    p = SR / f - .5
    N = int(p)
    frac = p - N
    b = rng.uniform(-1, 1, N + 2)
    for _ in range(2):                            # 손끝으로 뜯어 부드럽다
        b = b * (.4 + .3 * bright) + np.roll(b, 1) * (.6 - .3 * bright)
    pick = max(1, int(N * .17))
    b = b - np.roll(b, pick) * .8
    y = np.zeros(n + N + 2)
    y[: N + 2] = b
    loss = .9965 - .0000035 * f * 4
    # 한 주기씩 묶어서 셈한다
    i = N + 2
    while i < len(y):
        j = min(i + N - 1, len(y))
        k = np.arange(i, j)
        a = y[k - N] * (1 - frac) + y[k - N - 1] * frac
        c = y[k - N - 1] * (1 - frac) + y[k - N - 2] * frac
        y[k] = loss * (.5 * a + .5 * c)
        i = j
    y = y[N + 2:][:n]
    y *= power * np.minimum(1, np.arange(n) / 40) * np.minimum(1, (n - np.arange(n)) / (SR * .15))
    return y / max(np.abs(y).max(), 1e-6) * power


# 음이름: 라 단조에 가까운 도리아 선법. 숫자는 라(220Hz)에서 센 반음
A, B, C, D, E, Fs, G = 0, 2, 3, 5, 7, 9, 10
TUNES = {
    # 느린 세 박자: (가락 [(음, 길이)], 낮은 줄)
    "lute_1": (72, [
        ([(E, 2), (G, 1)], A - 12), ([(A + 12, 2), (G, 1)], C - 12), ([(E, 1), (D, 1), (C, 1)], D - 12), ([(D, 3)], G - 24),
        ([(C, 1), (D, 1), (E, 1)], A - 12), ([(G, 1.5), (E, .5), (D, 1)], C - 12), ([(B, 1), (C, .5), (B, .5), (A, 1)], E - 24), ([(A, 3)], A - 12),
        ([(A + 12, 2), (B + 12, 1)], A - 12), ([(C + 12, 1.5), (B + 12, .5), (A + 12, 1)], C - 12), ([(G, 1), (Fs, 1), (E, 1)], D - 12), ([(Fs, 3)], D - 12),
        ([(G, 1), (E, 1), (C, 1)], C - 12), ([(D, 1), (E, .5), (D, .5), (C, 1)], G - 24), ([(B, 2), (G - 12, 1)], E - 24), ([(A, 3)], A - 12)]),
    # 조금 빠른 춤곡
    "lute_2": (118, [
        ([(D, 1), (E, .5), (Fs, .5), (G, 1)], D - 12), ([(A + 12, 2), (Fs, 1)], D - 12), ([(G, 1), (E, 1), (C, 1)], C - 12), ([(E, 2), (D, 1)], C - 12),
        ([(D, 1), (E, .5), (Fs, .5), (G, 1)], G - 24), ([(A + 12, 1), (B + 12, 1), (A + 12, 1)], D - 12), ([(G, 1), (Fs, .5), (E, .5), (C, 1)], A - 12), ([(D, 3)], D - 12),
        ([(A + 12, 1), (A + 12, .5), (B + 12, .5), (C + 12, 1)], A - 12), ([(B + 12, 1), (A + 12, 1), (G, 1)], G - 24), ([(A + 12, 1), (Fs, 1), (D, 1)], D - 12), ([(E, 3)], C - 12),
        ([(G, 1), (Fs, .5), (G, .5), (A + 12, 1)], C - 12), ([(Fs, 1), (E, 1), (D, 1)], D - 12), ([(C, 1), (E, 1), (C, 1)], A - 12), ([(D, 3)], D - 12)]),
}


def tune():
    os.makedirs(f"{GAME}/sounds", exist_ok=True)
    for name, (pace, bars) in TUNES.items():
        rng = np.random.default_rng(len(name) + pace)
        beat = 60 / pace
        whole = np.zeros(int(SR * (beat * 3 * len(bars) * 2 + 4)))

        def put(at, note, long, power, bright=.5):
            s = pluck(220 * 2 ** (note / 12), long, power, rng, bright)
            i = int(SR * max(0, at + rng.normal(0, .007)))
            whole[i:i + len(s)] += s[: len(whole) - i]
        for turn in range(2):
            for b, (line, low) in enumerate(bars):
                at = (turn * len(bars) + b) * beat * 3
                put(at, low, 2.6, .55, .35)
                third = 3 if low % 12 in (A, B, E, Fs) else 4
                if turn or b % 4 != 3:                      # 두 번째에는 가운데 줄도 뜯는다
                    put(at + beat, low + 7, 1.8, .24, .4)
                    put(at + beat * 2, low + 12 + (third if turn else 0), 1.6, .22, .4)
                t = at
                for note, long in line:
                    put(t, note, min(2.4, long * beat + 1.1), .50 * rng.uniform(.85, 1.08), .6)
                    if turn and long >= 2 and b % 2 == 0:       # 꾸밈음
                        put(t - .07, note + 2, .25, .18, .6)
                    t += long * beat
        # 통의 울림과 가벼운 방의 울림
        f = np.fft.rfftfreq(len(whole), 1 / SR)
        S = np.fft.rfft(whole)
        S *= 1 + 1.1 * np.exp(-((f - 118) / 30) ** 2) + .9 * np.exp(-((f - 235) / 55) ** 2) + .4 * np.exp(-((f - 460) / 110) ** 2)
        S *= 1 / (1 + (f / 5200) ** 4)
        whole = np.fft.irfft(S, len(whole))
        wet = np.zeros_like(whole)
        for d, g in ((.023, .22), (.037, .18), (.053, .13), (.079, .09), (.113, .06)):
            k = int(SR * d)
            wet[k:] += whole[:-k] * g
        x = whole + wet
        x = x / np.abs(x).max() * .82
        path = f"/tmp/{name}.wav"
        with wave.open(path, "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", f"{GAME}/sounds/{name}.ogg"], check=True)
        print(name, round(len(x) / SR, 1), "초", os.path.getsize(f"{GAME}/sounds/{name}.ogg") // 1024, "KB")


if __name__ == "__main__":
    {"model": model, "tune": tune}[sys.argv[1]]()
