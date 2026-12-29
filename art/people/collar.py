"""옷깃을 입던 옷처럼 고친다. clothes.py로 옷을 지은 다음, build.py로 묶기 전에 한 번 돌린다.

python collar.py <작업 폴더>
셔츠의 깃은 낮고 헐겁게 눕히고, 앞을 트고 단을 덧대고 끈을 늘어뜨린다. 여인의 속옷과 겉옷은 목둘레의 각진 곳을 고르고 조금 물결치게 한다.
고친 파일에는 collar라고 적어 두어 두 번 고치지 않는다.
"""
import os
import sys
import zlib
import numpy as np
from scipy.interpolate import LinearNDInterpolator
from scipy.ndimage import gaussian_filter1d
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

B = sys.argv[1]
rng = np.random.default_rng(zlib.crc32(os.path.basename(B).encode()))
norm = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
soft = lambda a, s: gaussian_filter1d(a, s, axis=0, mode="wrap")


def pieces(v, f):
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 3]]])
    n, own = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(v),) * 2), False)
    return [np.where(own == i)[0] for i in range(n)]


def neck_band(v, f, rings):
    """목을 두른 단: 가운데에 있고 고리 수로 나누어떨어지는 가장 높은 조각"""
    found = [i for i in pieces(v, f) if len(i) > 200 and len(i) % rings == 0 and abs(v[i, 0].mean()) < .02 and np.ptp(v[i, 1]) < .16]
    return max(found, key=lambda i: v[i, 1].mean(), default=None)


def wave(k, size, coarse):
    a = soft(rng.standard_normal(k), k / coarse); return a / np.abs(a).max() * size


def strip(path, side, width, up):
    """길을 따라 놓은 얇은 천 띠. 앞면이 바깥을 본다"""
    n = len(path); V = np.concatenate([path - side * width / 2, path - side * width / 2 * .92 + up, path + side * width / 2 * .92 + up, path + side * width / 2])
    F = np.array([[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(3) for i in range(n - 1)])
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; w = [0, .001, width, width + .001]
    U = np.array([[(w[j], s[i]), (w[j], s[i + 1]), (w[j + 1], s[i + 1]), (w[j + 1], s[i])] for j in range(3) for i in range(n - 1)])
    return V, F, U


def cord(path, thick):
    n, m = len(path), 6; t = norm(np.gradient(path, axis=0)); a = norm(np.cross(t, [0, 0, 1.])); b = np.cross(t, a); ang = np.arange(m) * 2 * np.pi / m
    r = np.full(n, thick); r[-3:] = thick * np.array([1.5, 1.7, .4])      # 끝은 매듭
    V = (path[:, None] + (a[:, None] * np.cos(ang)[None, :, None] + b[:, None] * np.sin(ang)[None, :, None]) * r[:, None, None]).reshape(-1, 3)
    F = np.array([[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(n - 1) for j in range(m)])
    q = V[F[0]]; mid = path[:2].mean(0)
    if np.cross(q[2] - q[0], q[3] - q[1]) @ (q.mean(0) - mid) < 0: F = F[:, ::-1]
    return V, F, np.tile([[0, 0], [.002, 0], [.002, .002], [0, .002]], (len(F), 1, 1)).astype(float)


def fix(name, rings, tall, lean, rough, laced):
    path = f"{B}/part_{name}.npz"
    if not os.path.exists(path): return
    z = dict(np.load(path))
    if "collar" in z: return print(name, "이미 고침")
    v, f, uv = z["v"].astype(float), z["f"], z["uv"]; at = neck_band(v, f, rings)
    if at is None: return print(name, "깃이 갑옷에 가려 없음")
    k = len(at) // rings; R = v[at].reshape(rings, k, 3).copy()
    base = R[0].copy(); rise = R - base; even = soft(base, k * .035); mid = even.mean(0); out = even - mid; out[:, 1] = 0; out = norm(out)
    hold = np.clip((np.arange(rings) + 1) / 3, 0, 1)[:, None, None]
    high = np.clip(rise[..., 1:2], 0, None); top = high.max()
    slit = np.exp(-(even[:, 0] / .013) ** 2) * (even[:, 2] > mid[2]) if laced else np.zeros(k)
    h = (tall + wave(k, .10, 9)) * (1 - .75 * slit)
    rise = rise * np.where(rise[..., 1:2] > 0, h[None, :, None], 1)
    grow = high / top
    R = base + (even - base) * hold * .85 + rise + out[None] * grow * (lean * top + wave(k, rough, 7) + wave(k, rough * .5, 17) - slit * .002)[None, :, None]
    v[at] = R.reshape(-1, 3); extra = []
    if laced:
        body = max(pieces(v, f), key=len); p = v[body]; p = p[(np.abs(p[:, 0]) < .08) & (p[:, 1] > even[:, 1].min() - .16) & (p[:, 2] > mid[2])]
        skin = LinearNDInterpolator(p[:, :2], p[:, 2]); start = even[np.argmax(slit)]; low = start[1] - .004
        on = lambda x, y, off: np.stack([x, y, np.nan_to_num(skin(x, y), nan=start[2]) + off], -1)
        for sg in (-1, 1):
            y = np.linspace(low, low - .085, 26); q = on(np.full(26, sg * .0068), y, .0012); q[:, 2] = gaussian_filter1d(q[:, 2], 2); extra.append(strip(q, np.array([1., 0, 0]), .0112, np.array([0, 0, .0013])))
            n = 30; t = np.linspace(0, 1, n); long = rng.uniform(.055, .085); x = sg * (.002 + .016 * t ** .7) + np.cumsum(rng.normal(0, .0004, n)); extra.append(cord(on(x, low - .006 - t * long, .0040 + .0010 * np.sin(t * 3)), .0011))
        for y in (.018, .036, .054):       # 트임을 엇갈려 꿴 끈
            for sg in (-1, 1):
                t = np.linspace(-1, 1, 8); extra.append(cord(on(t * .0075, low - y + sg * t * .005, .0034 + .0010 * (1 - t ** 2)), .0009))
    for V, F, U in extra:
        f = np.concatenate([f, F + len(v)]); uv = np.concatenate([uv, U]); v = np.concatenate([v, V])
    z.update(v=v.astype(z["v"].dtype), f=f.astype(z["f"].dtype), uv=uv.astype(z["uv"].dtype), collar=np.array(1)); np.savez(path, **z); print(name, "깃을 고침", len(v))


ARMOUR = os.path.exists(f"{B}/part_steel__cuirass.npz")
fix("cloth__shirt", 9, .62, .22, .0022, not ARMOUR)
def hide_under_plate():
    """가슴받이 밑의 셔츠는 보이지 않으니 덜어 낸다. 팔을 앞으로 모으면 쇠를 뚫고 나왔다"""
    path = f"{B}/part_cloth__shirt.npz"; z = dict(np.load(path)); v, f = z["v"].astype(float), z["f"]; gone = np.zeros(len(v), bool)
    for name, near, over, low, top in (("steel__cuirass", .065, .022, .03, .03), ("steel__mail", .040, .016, .035, .025)):
        if not os.path.exists(f"{B}/part_{name}.npz"): continue
        p = np.load(f"{B}/part_{name}.npz")["v"].astype(float); d, j = cKDTree(p).query(v); mid = np.array([0, p[:, 2].mean()]); r = lambda q: np.linalg.norm(q[:, [0, 2]] - mid, axis=1)
        gone |= (d < near) & (r(v) < r(p[j]) + over) & (v[:, 1] > p[:, 1].min() + low) & (v[:, 1] < p[:, 1].max() - top)
    mail = f"{B}/part_steel__mail.npz"
    if os.path.exists(mail):                 # 사슬 밑에는 소매와 목깃만 남긴다
        p = np.load(mail)["v"]; gone |= (np.abs(v[:, 0]) < np.abs(p[:, 0]).max() * .77) & (v[:, 1] > p[:, 1].min() - .12) & (v[:, 1] < p[:, 1].max() - .07)
    keep = ~gone[f].any(1) if os.path.exists(mail) else ~gone[f].all(1); z.update(f=f[keep], uv=z["uv"][keep]); np.savez(path, **z); print("가슴받이 밑에서 덜어 낸 면", int((~keep).sum()), "/", len(f))


if ARMOUR and os.environ.get("KEEP_SHIRT") is None:
    hide_under_plate()
fix("cloth__chemise", 6, 1.05, .10, .0016, False)
fix("cloth__gown", 5, 1., .10, .0008, False)


def out_normals(v, f, middle):
    """바깥을 보는 꼭짓점의 방향"""
    n = np.zeros_like(v); m = np.cross(v[f[:, 2]] - v[f[:, 0]], v[f[:, -1]] - v[f[:, 1]])
    for i in range(f.shape[1]): np.add.at(n, f[:, i], m)
    n = norm(n); n[((v - middle) * n).sum(1) < 0] *= -1
    return n


def settle_veil():
    """머릿수건을 겉옷 위로 띄우고, 수건을 뚫고 나온 머리카락을 안으로 누른다"""
    path = f"{B}/part_cloth__veil.npz"
    if not os.path.exists(path): return
    z = dict(np.load(path)); veil, f = z["v"].astype(float), z["f"]; crown = veil[:, 1].max(); middle = np.array([0, crown - .14, veil[:, 2].mean() * .5])
    under = []
    for name in [n for n in ("cloth__gown", "cloth__chemise", "cloth__shirt", "cloth__tunic") if os.path.exists(f"{B}/part_{n}.npz")]:
        g = np.load(f"{B}/part_{name}.npz"); gv = g["v"].astype(float); under.append((gv, out_normals(gv, g["f"], np.array([0, crown - .55, gv[:, 2].mean()])), cKDTree(gv)))
    d = np.load(f"{B}/body.npz"); head = d["v_smile"].astype(float)[d["g_head"] > .5]; head = head[head[:, 1] > crown - .16]; ball = cKDTree(head); hub = np.array([0, crown - .10, head[:, 2].mean()])
    e = np.concatenate([f[:, [i, (i + 1) % f.shape[1]]] for i in range(f.shape[1])]); e = np.unique(np.sort(e[e[:, 0] != e[:, 1]], 1), axis=0)
    knit = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (len(veil),) * 2).tocsr(); count = np.maximum(np.asarray(knit.sum(1)).ravel(), 1)[:, None]
    top = np.clip((veil[:, 1] - crown + .15) / .04, 0, 1)[:, None]
    for _ in range(12):         # 정수리와 뒤통수의 머리카락이 들어갈 자리를 남기고 고르게 편다
        far, j = ball.query(veil, k=4); way = norm(veil - hub); high = np.linalg.norm(veil - hub, axis=1) - np.linalg.norm(head[j] - hub, axis=2).max(1)
        veil += way * np.clip(.0130 - high, 0, .02)[:, None] * (far[:, :1] < .03) * top
        veil += (knit @ veil / count - veil) * top * .5
    low = np.clip((.055 - under[0][2].query(veil)[0]) / .03, 0, 1)[:, None]            # 어깨에 닿아 엉킨 자리만 편다
    for turn in range(60):
        veil += (knit @ veil / count - veil) * low * .6
        if turn % 4 == 3:
            for gv, gn, tree in under:
                far, j = tree.query(veil, k=6); high = ((veil[:, None] - gv[j]) * gn[j]).sum(-1).mean(1)
                veil += norm(gn[j].mean(1)) * (np.clip(.0085 - high, 0, .03) * (far[:, 0] < .04))[:, None]
    print("수건을 옮긴 거리", np.abs(veil - z["v"]).max().round(4)); z["v"] = veil.astype(z["v"].dtype); np.savez(path, **z)
    path = f"{B}/part_hair__head.npz"; z = dict(np.load(path)); h = z["v"].astype(float); vn = out_normals(veil, f, middle); d, j = cKDTree(veil).query(h)
    over = np.clip(((h - veil[j]) * vn[j]).sum(1) + .0100, 0, .03) * (d < .030); h = h - vn[j] * over[:, None]
    ray = lambda q: norm(q - hub); reach = np.linalg.norm(veil - hub, axis=1); j = cKDTree(ray(veil)).query(ray(h), k=9)[1]; long = np.linalg.norm(h - hub, axis=1); most = np.minimum(long, reach[j].min(1) - .0045)
    behind = np.clip((veil[:, 2].max() - .012 - h[:, 2]) / .012, 0, 1) * (h[:, 1] > crown - .14); h = hub + ray(h) * (long + (most - long) * behind)[:, None]; z["v"] = h.astype(z["v"].dtype)
    # 귀 밑으로 처진 가닥은 목에 붙은 털처럼 보여 뺀다
    fh = z["f"]; card = connected_components(coo_matrix((np.ones(fh.shape[0] * 3), (np.repeat(fh[:, 0], 3), fh[:, 1:4].ravel())), (len(h),) * 2), directed=False)[1]; end = np.full(card.max() + 1, 9.); np.minimum.at(end, card, h[:, 1])
    keep = end[card] > crown - .180; new = np.cumsum(keep) - 1; stay = keep[fh[:, 0]]
    z = {k: a[keep] if a.ndim and len(a) == len(h) else a[stay] if a.ndim and len(a) == len(fh) else a for k, a in z.items()}; z["f"] = new[z["f"]].astype(fh.dtype)
    np.savez(path, **z); print("누른 머리카락", int((over > 0).sum()), "뺀 띠", int((end <= crown - .180).sum()), "/", len(end))


settle_veil()
