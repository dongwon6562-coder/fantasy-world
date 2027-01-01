"""벌판의 떡갈나무와 깊은 숲의 큰 나무. 가지를 하나씩 뻗어 만든다.

gv python oak.py cards    잎 무더기 그림(textures/canopy.webp)
gv python oak.py trees    나무마다 세 단계(models/trees.glb)
"""
import sys

import numpy as np

from plan import *          # noqa: F403
import glb

UP = np.array([0, 1., 0])


def cards():
    """잔가지를 찍은 그림 넷을 작게 여러 겹 겹쳐 빽빽한 잎 무더기 네 장을 만든다"""
    from PIL import Image
    src = Image.open(os.path.join(HERE, "../../game/alley/textures/leafcard.webp")).convert("RGBA")
    parts = [src.crop((x, y, x + 512, y + 512)) for x in (0, 512) for y in (0, 512)]
    g = np.random.default_rng(5)
    sheet = Image.new("RGBA", (1024, 1024), (46, 66, 30, 0))
    for k in range(4):
        tile = Image.new("RGBA", (512, 512), (46, 66, 30, 0))
        n = 15
        for i in range(n):
            deep = 1 - i / (n - 1)                      # 뒤에 있는 것은 어둡다
            p = parts[g.integers(4)]
            s = int(g.uniform(190, 250) * (1.12 - .2 * deep))
            p = p.resize((s, s), Image.LANCZOS).rotate(g.uniform(0, 360), expand=True, resample=Image.BICUBIC)
            a = np.asarray(p).astype(float)
            a[..., :3] *= .42 + .62 * deep
            a[..., :3] = a[..., :3] * [1.04, 1.0, .80] * g.uniform(.88, 1.1)
            p = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
            r, t = 118 * np.sqrt(g.random()) * (1.15 - .25 * deep), g.uniform(0, 6.28)
            at = (int(256 + r * np.cos(t) - p.size[0] / 2), int(256 + r * np.sin(t) - p.size[1] / 2))
            tile.alpha_composite(p, (max(at[0], 0), max(at[1], 0))) if min(at) >= 0 else tile.alpha_composite(p.crop((max(-at[0], 0), max(-at[1], 0), *p.size)), (max(at[0], 0), max(at[1], 0)))
        a = np.asarray(tile).copy()
        yy, xx = np.mgrid[0:512, 0:512]
        a[..., 3] = a[..., 3] * (np.maximum(abs(yy - 256), abs(xx - 256)) < 250)
        sheet.paste(Image.fromarray(a), ((k % 2) * 512, (k // 2) * 512))
    from textures import bleed
    a = np.asarray(sheet)
    rgb = bleed(a[..., :3].astype(np.float32), a[..., 3])
    rgb = np.asarray(rgb)
    import textures as T
    T.T = f"{GAME}/textures"
    T.save("canopy", np.dstack([rgb[..., :3], a[..., 3]]).astype(np.uint8), 88)
    Image.fromarray(np.dstack([rgb[..., :3], a[..., 3]]).astype(np.uint8)).save(f"{OUT}/canopy.png")


def bark():
    import textures as T
    T.T = f"{GAME}/textures"
    T.surface("oak", "jolcham_oak_bark_01", 1024, lambda a: a * np.array([.92, .90, .86], np.float32))


def norm(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Tree:
    """가지 하나는 점과 굵기의 줄이다"""

    def __init__(self, seed, **k):
        self.g = np.random.default_rng(seed)
        self.k = dict(high=6.0, r=.62, fork=5, spread=1.0, rise=.34, limb=7.5, lean=.06, flare=1.9, wild=.17, depth=3, low=0)
        self.k.update(k)
        self.limbs, self.tips = [], []
        self.grow()

    def walk(self, at, way, long, r0, r1, wild, rise, step=.5):
        """구불거리며 뻗는 가지. rise는 끝으로 갈수록 하늘을 보는 정도"""
        n = max(int(long / step), 3)
        P, D, bend = [at], way, self.g.normal(0, 1, 3)
        for i in range(n):
            bend = bend * .78 + self.g.normal(0, 1, 3) * .62
            D = norm(D + bend * wild * .55 + UP * rise * step * (.3 + i / n))
            P.append(P[-1] + D * long / n)
        t = np.linspace(0, 1, n + 1)
        return np.array(P), r0 + (r1 - r0) * t ** .8

    def grow(self):
        g, k = self.g, self.k
        P, R = self.walk(np.array([0, -.5, 0]), norm(np.array([g.normal(0, k["lean"]), 1, g.normal(0, k["lean"])])), k["high"] + .5, k["r"], k["r"] * .72, k["wild"] * .5, .1)
        R = R * (1 + (k["flare"] - 1) * np.exp(-np.maximum(P[:, 1], 0) / .55))
        self.limbs.append((P, R, 0))
        turn = g.uniform(0, 6.28)
        for i in range(k["fork"]):
            a = turn + i * 2.4 + g.normal(0, .25)
            f = 1.0 - .34 * (i % 3) / 2 * (k["fork"] > 4)
            j = int((len(P) - 1) * f)
            tilt = (.35 if i == 0 else g.uniform(.75, 1.15)) * k["spread"]
            way = norm(np.array([np.cos(a) * np.sin(tilt), np.cos(tilt), np.sin(a) * np.sin(tilt)]))
            self.branch(P[j], way, k["limb"] * g.uniform(.82, 1.15), R[j] * (.62 if i else .74), 1)
        for i in range(k["low"]):          # 줄기 아래쪽의 작은 가지
            j = g.integers(len(P) // 2, len(P))
            a = g.uniform(0, 6.28)
            self.branch(P[j], norm(np.array([np.cos(a), .25, np.sin(a)])), g.uniform(1.5, 3), .07, 3)

    def branch(self, at, way, long, r, level):
        g, k = self.g, self.k
        P, R = self.walk(at, way, long, r, max(r * .34, .018), k["wild"] * (1 + .35 * level), k["rise"] * (.5 if level == 1 else .32))
        self.limbs.append((P, R, level))
        if level >= k["depth"]:
            for t in np.arange(.35, 1.01, .22):
                self.tips.append((P[int((len(P) - 1) * t)], norm(P[-1] - P[0]), level))
            return
        n = int(long / (.82 if level == 1 else .72)) + 1
        a = g.uniform(0, 6.28)
        for i in range(n):
            f = .28 + .72 * (i + g.uniform(.1, .9)) / n
            j = min(int((len(P) - 1) * f), len(P) - 1)
            D = norm(P[min(j + 1, len(P) - 1)] - P[max(j - 1, 0)])
            s = norm(np.cross(D, UP + g.normal(0, .1, 3))); u = np.cross(s, D)
            a += 2.4 + g.normal(0, .4)
            out = norm(D * g.uniform(.5, .9) + (s * np.cos(a) + u * np.sin(a) * .7) + UP * .18)
            self.branch(P[j], out, long * g.uniform(.34, .52) * (1.18 - .5 * f), R[j] * .56, level + 1)
        self.tips.append((P[-1], norm(P[-1] - P[-2]), level))

    def wood(self, sides, keep, step):
        """가지를 둘러싼 통. 굵은 줄기에는 골과 뿌리 밑동을 준다"""
        V, T, U, N, C = [], [], [], [], []
        base = 0
        tips = np.array([t[0] for t in self.tips])
        top, wide = tips[:, 1].max(), np.percentile(np.hypot(tips[:, 0], tips[:, 2]), 90)
        turn = self.g.uniform(0, 6.28, 9)
        for P, R, level in self.limbs:
            if R[0] < keep:
                continue
            i = np.unique(np.append(np.arange(0, len(P) - 1, max(1, step * (1 if level == 0 else 2) // 1)), len(P) - 1))
            P, R = P[i], R[i]
            m = max(int(sides * (1 if level == 0 else .62 if level == 1 else .4)), 3)
            a = np.linspace(0, 2 * np.pi, m + 1)
            D = norm(np.gradient(P, axis=0))
            s = norm(np.cross(D, np.array([.31, .05, .95]))); u = np.cross(s, D)
            ring = np.cos(a)[None, :, None] * s[:, None] + np.sin(a)[None, :, None] * u[:, None]
            r = np.repeat(R[:, None], m + 1, 1)
            if level == 0:
                y = np.maximum(P[:, 1:2], 0)
                foot = np.exp(-y / .7)
                lobe = sum(np.cos((3 + q) * a + turn[q]) * w for q, w in ((0, .5), (2, .5), (4, .3)))
                r = r * (1 + .30 * foot * lobe + .055 * np.cos(7 * a + turn[5] + y) + .04 * np.cos(11 * a + turn[6] - y * .7))
            v = P[:, None] + ring * r[..., None]
            run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
            around = max(round(2 * np.pi * R.mean() / 1.15), 1) if R.mean() > .12 else max(2 * np.pi * R.mean() / 1.15, .25)
            uv = np.stack(np.broadcast_arrays(a[None] / 6.2832 * around, run[:, None] / 1.5 + level * .37), -1)
            h = len(P)
            idx = base + np.arange(h * (m + 1)).reshape(h, m + 1)
            T.append(np.concatenate([np.stack([idx[:-1, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 3), np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:]], -1).reshape(-1, 3)]))
            dv, da = np.gradient(v, axis=0), np.gradient(v, axis=1)
            da[:, 0] = da[:, -1] = (v[:, 1] - v[:, -2]) / 2
            n = norm(np.cross(da, dv)); n *= np.sign((n * ring).sum(-1, keepdims=True))
            deep = np.clip(np.hypot(v[..., 0], v[..., 2]) / wide, 0, 1)
            ao = np.where(v[..., 1] < top * .35, .95, .45 + .5 * deep)
            ao = ao * np.clip(.55 + v[..., 1] * .6, .5, 1)
            V.append(v.reshape(-1, 3)); U.append(uv.reshape(-1, 2)); N.append(n.reshape(-1, 3)); C.append(np.stack([ao, ao * 0, ao * 0 + .5, ao * 0 + 1], -1).reshape(-1, 4))
            base += h * (m + 1)
        t = np.concatenate(T)
        v, n = np.concatenate(V), np.concatenate(N)
        q = v[t]
        f = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        bad = (f * n[t[:, 0]]).sum(1) < 0
        t[bad] = t[bad][:, ::-1]
        return v, t, np.concatenate(U), n, np.concatenate(C)

    def leaves(self, share, size, seed=3):
        """가지 끝마다 잎 무더기 카드. 법선은 가지 뭉치에서 바깥쪽을 본다"""
        from scipy.cluster.vq import kmeans2
        g = np.random.default_rng(seed)
        c = np.array([t[0] for t in self.tips]); w = np.array([t[1] for t in self.tips])
        c = c + w * .25 + g.normal(0, .16, c.shape)
        pick = np.sort(g.permutation(len(c))[:int(len(c) * share)])
        mid = np.array([np.median(c[:, 0]), np.percentile(c[:, 1], 30), np.median(c[:, 2])])
        ext = np.percentile(np.linalg.norm(c - mid, axis=1), 92)
        lob, which = kmeans2(c, c[np.random.default_rng(1).choice(len(c), 26, replace=False)], iter=9, minit="matrix")
        local = c - lob[which]
        reach = np.sqrt((local ** 2).sum(1).mean()) * 1.4
        out = (c - mid) / ext
        far = np.linalg.norm(out, axis=1)
        n = norm(out * .55 + local / reach * .8 + g.normal(0, .14, c.shape) + [0, .16, 0])
        ao = (.26 + .74 * np.clip(far, 0, 1.05) * (.76 + .34 * np.clip(out[:, 1], -1, 1))) * (.80 + .32 * np.clip((local * norm(out + [0, .6, 0])).sum(1) / reach, -.7, 1))
        c, n, ao, up = c[pick], n[pick], np.clip(ao, .16, 1)[pick], out[pick]
        V, T, U, N, C = [], [], [], [], []
        for i in range(len(c)):
            face = norm(n[i] * .5 + g.normal(0, .55, 3) + UP * .35)
            s = norm(np.cross(face, g.normal(0, 1, 3))); u = np.cross(face, s)
            z = size * g.uniform(.78, 1.22) / 2
            k = g.integers(4)
            v = c[i] + np.array([-s - u, s - u, s + u, -s + u]) * z
            uv = (np.array([[0, 1], [1, 1], [1, 0], [0, 0]]) + [k % 2, k // 2]) / 2
            b = len(V) * 4
            V.append(v); U.append(uv); T.append([[b, b + 1, b + 2], [b, b + 2, b + 3]])
            N.append(norm(n[i] + (v - c[i]) / z * .28))
            C.append(np.tile([ao[i], .5 + .5 * min(far.max(), 1), g.random(), 1], (4, 1)))
        return np.concatenate(V), np.concatenate(T), np.concatenate(U), np.concatenate(N), np.concatenate(C)


# 이름: 씨앗과 생김새, [단계마다 (통의 면, 남길 굵기, 마디 건너뛰기, 잎의 몫, 카드 크기)]
KINDS = {
    "oak_a": (dict(seed=11, high=3.7, r=.60, fork=7, spread=1.02, limb=8.4, rise=.33, wild=.22), [(18, .045, 1, 1.0, 1.35), (9, .13, 3, .42, 2.0)]),
    "oak_b": (dict(seed=23, high=3.1, r=.50, fork=6, spread=.78, limb=7.8, rise=.44, wild=.24, lean=.14), [(18, .045, 1, 1.0, 1.3), (9, .13, 3, .42, 1.95)]),
    "elder_a": (dict(seed=37, high=10.5, r=.92, fork=7, spread=.92, limb=9.5, rise=.30, wild=.17, flare=2.1, low=3), [(24, .06, 1, .72, 1.9), (11, .17, 3, .30, 2.8)]),
    "elder_b": (dict(seed=41, high=8.2, r=.78, fork=6, spread=1.0, limb=9.0, rise=.26, wild=.22, flare=2.2, lean=.13, low=2), [(24, .06, 1, .78, 1.85), (11, .17, 3, .32, 2.7)]),
}


def trees():
    m = glb.Model()
    for name, (k, levels) in KINDS.items():
        t = Tree(**k)
        for i, (sides, keep, step, share, size) in enumerate(levels):
            w = t.wood(sides, keep, step)
            l = t.leaves(share, size)
            m.add(f"{name}_wood__{i}", *w); m.add(f"{name}_leaf__{i}", *l)
            print(name, i, "wood", len(w[1]), "leaf", len(l[1]), "size", (l[0].max(0) - l[0].min(0)).round(1), "top", l[0][:, 1].max().round(1))
        np.savez_compressed(f"{OUT}/{name}.npz", **{f"w{i}": a for i, a in enumerate(t.wood(*levels[0][:3]))}, **{f"l{i}": a for i, a in enumerate(t.leaves(*levels[0][3:]))})
    m.save(f"{GAME}/models/trees.glb")


def far(sheet_="far", model="far_trees"):
    """멀리서는 그림 두 장을 엇갈려 세운 나무로 그린다: textures/far.webp와 models/far_trees.glb"""
    cols = len(KINDS)
    from PIL import Image, ImageDraw
    import textures as T
    card = Image.open(f"{OUT}/canopy.png")
    tiles = [card.crop((x, y, x + 512, y + 512)).resize((128, 128), Image.LANCZOS) for y in (0, 512) for x in (0, 512)]
    side = 512
    sheet = np.zeros((side * 2, side * cols, 4), np.float32)
    m = glb.Model()
    for k, name in enumerate(KINDS):
        d = np.load(f"{OUT}/{name}.npz")
        V, C, N = d["l0"].reshape(-1, 4, 3), d["l4"].reshape(-1, 4, 4), d["l3"].reshape(-1, 4, 3)
        uv = d["l2"].reshape(-1, 4, 2)
        size = max(np.abs(V[..., [0, 2]]).max() * 2, V[..., 1].max()) * 1.06
        for turn in range(2):
            see, deep = (0, 2) if turn == 0 else (2, 0)
            sgn = 1 if turn == 0 else -1
            big = side * 2
            px = lambda v: np.stack([(v[..., see] * sgn / size + .5) * big, (1 - v[..., 1] / size) * big], -1)
            im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
            draw = ImageDraw.Draw(im)
            w, wt, wc = d["w0"], d["w1"], d["w4"]
            z = w[wt][..., deep].mean(1)
            zs = V[..., deep].mean(1)
            jobs = sorted([(a, 0, i) for i, a in enumerate(z)] + [(a, 1, i) for i, a in enumerate(zs)])
            pw, pv = px(w), px(V)
            for _, kind, i in jobs:
                if kind == 0:
                    c = 74 * wc[wt[i], 0].mean() * (.75 + .3 * abs(d["w3"][wt[i], deep].mean()))
                    draw.polygon([tuple(q) for q in pw[wt[i]]], fill=(int(c * .98), int(c * .86), int(c * .70), 255))
                    continue
                q = pv[i]
                a = q[0]; e1, e2 = q[1] - q[0], q[3] - q[0]
                det = e1[0] * e2[1] - e1[1] * e2[0]
                if abs(det) < 260:
                    continue
                lo, hi = np.floor(q.min(0)).astype(int), np.ceil(q.max(0)).astype(int)
                inv = np.array([[e2[1], -e2[0]], [-e1[1], e1[0]]]) / det * 128
                o = inv @ (lo - a)
                t = tiles[int(uv[i, :, 0].min() > .4) + 2 * int(uv[i, :, 1].min() > .4)]
                # 그림의 위아래: 카드의 첫 모서리는 (0, 1)이다
                t = t.transpose(Image.FLIP_TOP_BOTTOM)
                p = t.transform(tuple(hi - lo), Image.AFFINE, (*inv[0], o[0], *inv[1], o[1]), Image.BILINEAR)
                light = C[i, 0, 0] * (.80 + .35 * max(N[i, :, 1].mean(), -.4))
                b = np.asarray(p).astype(np.float32).copy(); b[..., :3] *= light
                p = Image.fromarray(np.clip(b, 0, 255).astype(np.uint8), "RGBA")
                im.alpha_composite(p.crop((max(-lo[0], 0), max(-lo[1], 0), *p.size)), (max(lo[0], 0), max(lo[1], 0)))
            a = np.asarray(im.resize((side, side), Image.LANCZOS))
            sheet[turn * side:(turn + 1) * side, k * side:(k + 1) * side] = a
        v, t, u, n, c = [], [], [], [], []
        for turn in range(2):
            b = len(v) * 4
            s = np.array([1., 0, 0]) if turn == 0 else np.array([0, 0, -1.])
            h = size / 2
            v.append(np.array([-s * h, s * h, s * h + [0, size, 0], -s * h + [0, size, 0]]))
            x0, y0 = k / cols, turn / 2
            g = .0045                    # 옆 그림이 번져 들어오지 않게 가장자리를 조금 들인다
            u.append([[x0 + g, y0 + .5], [x0 + 1 / cols - g, y0 + .5], [x0 + 1 / cols - g, y0 + g], [x0 + g, y0 + g]])
            t.append([[b, b + 1, b + 2], [b, b + 2, b + 3]])
            n.append(norm(np.array([-s * .8 + [0, .15, 0], s * .8 + [0, .15, 0], s * .6 + [0, .9, 0], -s * .6 + [0, .9, 0]])))
            c.append(np.tile([1, 0, .5, 1], (4, 1)))
        m.add(f"{name}_far__2", np.concatenate(v), np.concatenate(t), np.concatenate(u), np.concatenate(n), np.concatenate(c))
    T.T = f"{GAME}/textures"
    a = sheet[..., 3]
    rgb = np.where(a[..., None] > 0, sheet[..., :3], 0)
    full = np.vstack([np.hstack([np.asarray(T.bleed(rgb[j:j + side, i:i + side].astype(np.float32), a[j:j + side, i:i + side]))[..., :3] for i in range(0, side * cols, side)]) for j in (0, side)])
    T.save(sheet_, np.dstack([full, a]).astype(np.uint8), 88)
    Image.fromarray(np.dstack([rgb, a]).astype(np.uint8)).save(f"{OUT}/{sheet_}.png")
    m.save(f"{GAME}/models/{model}.glb")


if __name__ == "__main__":
    globals()[sys.argv[1]]()
