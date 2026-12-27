"""말, 암사슴, 수사슴: take.py가 꺼낸 살에 뼈대와 짧은 털, 갈기, 눈을 붙인다.

python hoof.py <horse|doe|stag> <작업 폴더> <그림 폴더>
"""
import sys

import cv2
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

from kit import C, Kit, linear, mix, noise, norm, sample, shade, skeleton, srgb, step

WHO, B, TEX = sys.argv[1:4]
d = np.load(f"{B}/{WHO}.npz")
SPEC = {
    "horse": dict(
        spine=[("root", 1.45, -.65), ("spine_1", 1.42, -.35), ("spine_2", 1.40, 0), ("chest", 1.42, .30), ("neck_1", 1.45, .62), ("neck_2", 1.60, 1.00), ("head", 1.72, 1.33), ("jaw", 1.55, 1.36)],
        tail=[(1.47, -.95), (1.30, -1.03), (1.06, -1.09), (.82, -1.12), (.58, -1.13), (.35, -1.12)],
        fore=[(.14, 1.45, .45), (.20, 1.15, .66), (.22, 1.00, .47), (.22, .56, .435), (.23, .22, .365), (.24, .03, .44)], hind=[(.15, 1.32, -.72), (.20, 1.02, -.52), (.20, .62, -.70), (.21, .22, -.57), (.21, .03, -.44)],
        ears=[(.066, 1.82, 1.40), (.105, 1.95, 1.50)], ear_r=.055, head_end=(0, 1.32, 1.60), jaw=lambda s: step(-.004, -.03, s[:, 1] - (1.335 + (1.60 - s[:, 2]) * .95)) * step(1.30, 1.42, s[:, 2]) * step(.0, .05, 1.62 - s[:, 1]),
        thick={"root": .30, "spine_1": .32, "spine_2": .32, "chest": .32, "neck_1": .24, "neck_2": .19, "head": .13, "thigh": .19, "shin": .09, "arm": .13, "forearm": .07, "hock": .035, "wrist": .035, "foot": .05, "paw": .05, "ftoe": .04, "htoe": .04, "*": .04},
        stiff=lambda s: step(1.30, 1.42, s[:, 2] + (s[:, 1] - 1.6) * .25), look=(.86, .05, .45), body="Plane", skin="HorseMain4k00", ao="HorseMain4k00AO00", nmap="HorseMain4k00Norm00"),
    "doe": dict(
        spine=[("root", 1.08, -.42), ("spine_1", 1.07, -.20), ("spine_2", 1.06, .04), ("chest", 1.03, .26), ("neck_1", 1.05, .45), ("neck_2", 1.17, .62), ("head", 1.37, .81), ("jaw", 1.33, .88)],
        tail=[(1.12, -.50), (1.09, -.55), (1.05, -.58), (1.01, -.585), (.97, -.58), (.93, -.57)],
        fore=[(.09, 1.05, .28), (.12, .84, .39), (.12, .72, .29), (.10, .42, .335), (.10, .12, .33), (.10, .015, .39)], hind=[(.10, 1.0, -.38), (.14, .72, -.27), (.14, .47, -.49), (.147, .12, -.42), (.155, .015, -.37)],
        ears=[(.080, 1.455, .79), (.139, 1.611, .832)], ear_r=.05, head_end=(0, 1.30, 1.10), jaw=lambda s: step(.002, -.008, s[:, 1] - 1.312) * step(.93, 1.00, s[:, 2]),
        thick={"root": .17, "spine_1": .20, "spine_2": .22, "chest": .20, "neck_1": .13, "neck_2": .10, "head": .07, "thigh": .13, "shin": .055, "arm": .08, "forearm": .045, "hock": .022, "wrist": .022, "*": .022},
        stiff=lambda s: step(.80, .88, s[:, 2] + (s[:, 1] - 1.4) * .5), look=(.93, .06, .36), body="Body", skin="doe-body", head="doe-head", nmap=None),
    "stag": dict(
        spine=[("root", 1.10, -.58), ("spine_1", 1.10, -.34), ("spine_2", 1.08, -.06), ("chest", 1.07, .20), ("neck_1", 1.08, .40), ("neck_2", 1.22, .55), ("head", 1.43, .69), ("jaw", 1.39, .80)],
        tail=[(1.12, -.70), (1.10, -.73), (1.075, -.75), (1.05, -.76), (1.025, -.76), (1.0, -.76)],
        fore=[(.10, 1.08, .22), (.14, .86, .37), (.14, .74, .28), (.14, .42, .335), (.13, .12, .32), (.13, .015, .37)], hind=[(.11, 1.04, -.55), (.15, .76, -.46), (.145, .52, -.71), (.16, .12, -.665), (.165, .015, -.62)],
        ears=[(.088, 1.50, .65), (.151, 1.566, .575)], ear_r=.045, head_end=(0, 1.40, 1.08), jaw=lambda s: step(.002, -.008, s[:, 1] - 1.392) * step(.90, .97, s[:, 2]),
        thick={"root": .19, "spine_1": .22, "spine_2": .24, "chest": .24, "neck_1": .18, "neck_2": .14, "head": .08, "thigh": .14, "shin": .06, "arm": .09, "forearm": .05, "hock": .024, "wrist": .024, "*": .024},
        stiff=lambda s: step(.70, .80, s[:, 2] + (s[:, 1] - 1.45) * .5), look=(.93, .06, .36), body="Body", skin="body", head="head", nmap="deer-body-normal", nhead="deer-head-normal"),
}[WHO]
J = skeleton(SPEC["spine"], SPEC["tail"], SPEC["fore"], SPEC["hind"], SPEC["ears"]); ear_tip = C(*SPEC["ears"][1])
K = Kit(J, {"head": SPEC["head_end"], "tail_4": (0, *SPEC["tail"][5])}, SPEC["thick"])
load = lambda n: np.asarray(Image.open(f"{B}/{WHO}_{n}.png").convert("RGB"), np.float32) / 255


def grade(img):
    """사진에서 온 자줏빛을 걷고 털빛으로 맞춘다. 밝은 얼룩은 살린다"""
    c = img.copy(); l = c @ np.float32([.30, .59, .11])
    if WHO == "horse":
        base = np.stack([np.interp(l, [0, .35, .62, .85, 1], y) for y in ([.03, .30, .54, .82, .93], [.02, .175, .35, .74, .89], [.015, .10, .205, .64, .82])], -1); return np.float32(base * .82 + c * .18 * C(.8, .62, .5))
    warm = C(.98, 1.04, .86) if WHO == "doe" else C(.98, 1.06, .82); c = c * warm; g = (c @ np.float32([.30, .59, .11]))[..., None]; c = g + (c - g) * (.62 if WHO == "doe" else .74); return np.float32(np.clip(c, 0, 1) ** 1.22 * (.84 if WHO == "doe" else .86))


def ear(v, s):
    q = v * C(1 if s == "l" else -1, 1, 1); a = C(*SPEC["ears"][0]); ab = ear_tip - a; t = (q - a) @ ab / (ab @ ab); r = np.linalg.norm(q - a - np.clip(t, 0, 1.2)[:, None] * ab, axis=1); return step(-.05, .22, t) * step(SPEC["ear_r"] * 1.5, SPEC["ear_r"], r) * (q[:, 0] > 0)


tail_from = lambda v: v[:, 2] < SPEC["tail"][0][1] + .035
SKIN = {"body": grade(load(SPEC["skin"]))}
if "head" in SPEC: SKIN["head"] = grade(load(SPEC["head"]))
meshes = []
for key, part in (("body", SPEC["body"]), ("head", "Head")):
    if part + "/v" not in d.files: continue
    v, f, n, u = d[part + "/v"], d[part + "/f"], d[part + "/n"], d[part + "/u"]; meshes.append([key, v, f, n, u])
allv, alln = np.concatenate([m[1] for m in meshes]), np.concatenate([m[3] for m in meshes]); occ = shade(allv, alln); W = []
allf = np.concatenate([m[2] + o for m, o in zip(meshes, np.cumsum([0] + [len(m[1]) for m in meshes[:-1]]))])
wt = K.weights(allv, allf, tail_from, ear, SPEC["jaw"], 14 if WHO == "horse" else 8, SPEC["stiff"]); at = 0
for m in meshes:
    k = len(m[1]); m += [occ[at:at + k], wt[at:at + k]]; at += k; key, v, f, n, u, o, w = m
    K.solid("coat_" + key, v, f, n, np.c_[np.repeat(o[:, None], 3, 1), np.zeros(k)], w, u * C(1, -1) + C(0, 1))

# ---------- 털 ----------
near = lambda q, a, r: np.linalg.norm(np.abs(q * C(1, 0, 0)) + q * C(0, 1, 1) - a, axis=1) < r


def groom(q, n):
    x, y, z = q.T; k = len(q); sg = np.sign(x); f = np.tile(C(0, -.35, -1.), (k, 1)); f[:, 0] += sg * .1
    leg = step(.72, .60, y); f = mix(f, np.tile(C(0, -1., -.15), (k, 1)), leg); nk = SPEC["spine"][4]; neck = step(nk[2] - .05, nk[2] + .12, z) * step(.9, 1.0, y); f = mix(f, np.tile(C(0, -.8, -.55), (k, 1)), neck)
    hd = SPEC["spine"][6]; head = step(hd[2], hd[2] + .1, z) * step(hd[1] - .15, hd[1] - .05, y); f = mix(f, np.tile(C(0, .15, -1.), (k, 1)), head); tail = tail_from(q) & (y > .9); f[tail] = C(0, -1, -.2)
    L = np.full(k, .026); L += .012 * step(.75, .68, y) * step(.45, .3, np.abs(z)) * (y > .55)
    if WHO == "stag": L += .055 * neck * (1 - head) * step(.2, -.6, n[:, 1] - n[:, 2] * .5) + .020 * neck * (1 - head)
    L = L * (1 - leg * .45); L = L * (1 - head) + .013 * head; L[tail] = .05; return norm(f), L, head, leg


if WHO != "horse":
    for key, v, f, n, u, o, w in meshes:
        img = cv2.GaussianBlur(SKIN[key], (0, 0), 2.0)
        for layer, share, wide in (("fur_far", .055, 2.3), ("fur_near", .14, 1.5)):
            def dens(q):
                _, L, _, _ = groom(q, np.tile(C(0, 1., 0), (len(q), 1))); hoof = q[:, 1] > .075; eye = ~near(q, C(*[np.abs(d["Eyes/v"][:, 0]).mean(), *d["Eyes/v"][:, 1:].mean(0)]), .026); e = C(*SPEC["head_end"]); nose = np.linalg.norm(q - e, axis=1) > .055
                return share * np.interp(L, [.012, .026, .05, .09], [5.0, 1.9, 1.1, .9]) * hoof * eye * nose
            p, nn, uv, oc, ww = K.scatter(v, f, n, dens, (u, o[:, None], w)); fl, L, head, leg = groom(p, nn); k = len(p); L *= K.rng.uniform(.65, 1.25, k); col = linear(sample(img, uv)) * (1.05 + .22 * noise(p, 22)[:, None] * .5)
            K.ribbons(layer, p, nn, fl, L, np.interp(L, [.008, .02, .05, .09], [.0055, .0095, .016, .021]) * wide, np.full(k, .10) + .08 * (L > .04), np.clip(col, .004, .9), np.full(k, .0), ww, 2, .10, .2, np.clip(oc[:, 0], .45, 1))
else:
    v, n, w = meshes[0][1], meshes[0][3], meshes[0][6]; tree = cKDTree(v); rng = K.rng
    def hang(root, way, L, seg, off, pull):
        """살갗에 닿으면 그 위로 흐르는 가닥의 길"""
        q = root.copy(); t = norm(way); pts = [q]; N = [norm(q - v[tree.query(q)[1]] + C(0, 1e-3, 0))]
        for s in range(seg):
            q = q + t * (L / seg)[:, None]; i = tree.query(q)[1]; h = ((q - v[i]) * n[i]).sum(1); push = np.maximum(off - h, 0); q = q + n[i] * push[:, None]; pts.append(q); N.append(n[i]); t = norm(t * (1 - pull) + C(0, -1, 0) * pull + n[i] * .02)
        return np.stack(pts, 1), np.stack(N, 1)
    # 갈기: 목 등줄기를 따라 오른쪽으로 넘어간다
    z = np.linspace(.50, 1.40, 60); crest = []
    for a in z: m = (np.abs(v[:, 2] - a) < .03) & (np.abs(v[:, 0]) < .05); crest.append(v[m][np.argmax(v[m][:, 1])] * C(0, 1, 0) + C(0, 0, a))
    crest = np.array(crest); k = 1300; s = rng.uniform(0, 1, k); i = s * 58; j = i.astype(int); root = crest[j] + (crest[j + 1] - crest[j]) * (i - j)[:, None] + np.c_[rng.normal(-.004, .010, k), rng.uniform(-.012, .004, k), np.zeros(k)]
    L = np.interp(s, [0, .15, .8, 1], [.14, .30, .36, .30]) * rng.uniform(.65, 1.15, k); side = np.where(rng.random(k) < .30, 1, -1); way = np.c_[side * rng.uniform(.35, 1.1, k), rng.uniform(.35, 1.0, k), rng.normal(-.12, .20, k)]; L = np.where(side > 0, L * .72, L)
    pts, N = hang(root, way, L, 6, .008 + .012 * rng.random(k), .42); hair = linear(C(.50, .37, .24)); dark = linear(C(.20, .13, .08)); g = rng.random(k); col = mix(np.tile(dark, (k, 1)), hair, .25 + .75 * g)
    ww = w[tree.query(pts.reshape(-1, 3))[1]].reshape(k, 7, -1); ww = .35 * ww + .65 * ww[:, :1]
    K.ribbons("mane_far", root, N, None, L, rng.uniform(.018, .034, k), None, col, np.zeros(k), ww, 6, path=pts, occ=np.interp(g, [0, 1], [.75, 1]), thin=.5)
    # 앞머리
    k = 90; top = crest[-1] + C(0, 0, .02); root = top + rng.normal(0, 1, (k, 3)) * C(.018, .004, .015); L = rng.uniform(.16, .26, k); pts, N = hang(root, np.c_[rng.normal(0, .35, k), np.full(k, .2), np.ones(k)], L, 5, .008 + .01 * rng.random(k), .35); g = rng.random(k)
    K.ribbons("mane", root, N, None, L, rng.uniform(.014, .024, k), None, mix(np.tile(dark, (k, 1)), hair, .3 + .7 * g), np.zeros(k), K.one(k, "head"), 5, path=pts, thin=.5)
    # 안장 위에서 내려다볼 때의 가는 갈기. 다발로 뭉쳐 오른쪽으로 흘러내린다
    own = np.random.default_rng(21); k = 6800; s = own.uniform(0, 1, k); i = s * 58; j = i.astype(int); lock = (s * 46 + own.normal(0, .16, k)).round(); turn, sag, tone = [own.normal(0, 1, 80)[np.int64(np.clip(lock, 0, 60))] for _ in range(3)]
    root = crest[j] + (crest[j + 1] - crest[j]) * (i - j)[:, None] + np.c_[own.normal(.0, .009, k), own.uniform(-.008, .006, k), np.zeros(k)]; side = np.where(own.random(k) < .16 + .10 * (turn > 1.1), 1, -1)
    L = np.interp(s, [0, .15, .8, 1], [.17, .34, .42, .34]) * own.uniform(.55, 1.12, k) * (1 + .12 * sag); L = np.where(side > 0, L * .62, L); way = np.c_[side * own.uniform(.55, 1.0, k), own.uniform(.35, .85, k), -.10 + .22 * turn + own.normal(0, .10, k)]
    pts, N = hang(root, way, L, 6, .006 + .022 * own.random(k) ** 1.6, .40); mid = (lock / 46 * 58).clip(0, 58); m0 = mid.astype(int); to = crest[m0][:, 2] + .10 * turn * .3 - .03; pull = np.linspace(0, 1, 7)[None] ** 1.5 * .55
    pts[..., 2] += (to[:, None] - pts[..., 2]) * pull; pts += np.sin(np.linspace(0, 5, 7)[None, :, None] + own.uniform(0, 6, (k, 1, 1))) * own.normal(0, .004, (k, 1, 3)) * np.linspace(0, 1, 7)[None, :, None]
    g = np.clip(own.random(k) * .75 + .16 * tone + .12, 0, 1); col = mix(np.tile(dark, (k, 1)), linear(C(.56, .42, .275)), .34 + .56 * g); ww = w[tree.query(pts.reshape(-1, 3))[1]].reshape(k, 7, -1); ww = .35 * ww + .65 * ww[:, :1]
    K.ribbons("mane_near", root, N, None, L, own.uniform(.0035, .0085, k), None, col, np.zeros(k), ww, 6, path=pts, occ=np.interp(g, [0, 1], [.62, 1]), thin=.45)
    # 꼬리
    k = 620; dock = np.array([(0, *a) for a in SPEC["tail"]]); s = rng.uniform(0, .42, k) ** 1.2; i = s * 2.4; j = np.minimum(i.astype(int), 1); root = dock[j] + (dock[j + 1] - dock[j]) * (i - j)[:, None] + rng.normal(0, 1, (k, 3)) * C(.022, .01, .018); L = rng.uniform(.65, 1.02, k) * (1 - s * .25)
    pts = [root]; t = norm(np.c_[rng.normal(0, .22, k), -np.ones(k) * .8, rng.uniform(-.9, -.35, k)]); q = root
    for a in range(7): q = q + t * (L / 7)[:, None]; pts.append(q); t = norm(t * .62 + np.c_[-q[:, 0] * 1.2, -np.ones(k), rng.normal(.02, .05, k)] * .38)
    pts = np.stack(pts, 1); g = rng.random(k); mid = C(0, .9, -1.10); N = norm((pts - C(0, 0, -1.07)) * C(1, 0, 1) + C(0, .15, 0)); tw = np.zeros((k, 8, len(K.names))); hh = np.clip((1.47 - pts[..., 1]) / 1.12 * 5, 0, 4)
    for b in range(5): tw[..., K.id[f"tail_{b}"]] = np.clip(1 - np.abs(hh - b), 0, 1)
    K.ribbons("mane", root, N, None, L, rng.uniform(.022, .042, k), None, mix(np.tile(dark, (k, 1)), hair, .2 + .8 * g), np.zeros(k), tw, 7, path=pts, occ=np.interp(np.linalg.norm(pts[:, 3] - C(0, 1.0, -1.09), axis=1), [0, .12], [.55, 1]), thin=.45)
    # 발목의 긴 털
    for a, b in (("paw", .30), ("foot", .30)):
        for g_ in (1, -1):
            c = K.P[f"{a}_{'l' if g_ > 0 else 'r'}"]; m = np.where((np.linalg.norm((v - c) * C(1, .6, 1), axis=1) < .10) & (v[:, 1] > .13) & (v[:, 1] < .30))[0]; k = 420; i = rng.choice(m, k); L = rng.uniform(.045, .095, k) * (1 + .4 * (n[i, 2] < 0)); K.ribbons("mane", v[i], n[i], np.tile(C(0, -1, -.25), (k, 1)), L, rng.uniform(.018, .030, k), np.full(k, .14), mix(np.tile(hair, (k, 1)), linear(C(.62, .52, .40)), rng.uniform(0, 1, k)), np.zeros(k), w[i], 3, .1, .5)

# ---------- 뿔과 눈 ----------
if WHO == "stag":
    a = d["Horns/v"]; K.solid("antler", a, d["Horns/f"], d["Horns/n"], np.c_[np.ones((len(a), 3)), np.zeros(len(a))], K.one(len(a), "head"), d["Horns/u"] * C(1, -1) + C(0, 1))
if WHO == "horse": e = d["Sphere/v"]
else: e = d["Eyes/v"]; e = e[e[:, 0] > 0]
c = (e.min(0) + e.max(0)) / 2; r = np.linalg.norm(e - c, axis=1).max(); print("눈", c.round(3), round(float(r), 4)); K.eye(c, r, SPEC["look"])
K.save(f"{B}/{WHO}_parts.npz")

# ---------- 그림 ----------
def keep(a, name, size, q=86): a = cv2.resize(np.float32(a), (size, size), interpolation=cv2.INTER_AREA); Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(f"{TEX}/{name}.webp", quality=q, method=6)
for k, img in SKIN.items():
    if WHO == "horse": img = img * (.45 + .55 * load(SPEC["ao"]))
    keep(img, f"{WHO}_{k}", 1024)
if SPEC.get("nmap"): keep(load(SPEC["nmap"]), f"{WHO}_body_n", 1024, 90)
if SPEC.get("nhead"): keep(load(SPEC["nhead"]), f"{WHO}_head_n", 512, 90)
if WHO == "stag": keep(load("deer-antlers"), "antler", 512)
