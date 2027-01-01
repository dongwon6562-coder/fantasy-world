"""촘촘하게 지은 벌판(game/wilds)과 나라의 밑땅을 잇는다. 세상의 끝을 가리던 언덕 벽(aurenfeld_land.made 밖)의 높이와 그림을 밑땅의 것으로 바꾸고, 그 위에 심은 것을 걷는다.
gv python join.py <지은 그대로를 푼 폴더> <base.py cells의 폴더>   → game/wilds의 height.bin, plants.bin, 그림, plan.json. 그다음 art/wilds/pack.gd"""
import json, os, sys
from base import A, np, nd, smooth, fbm, AREA, WIDE, N, STEP, HERE, X0, Z0
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
GAME = HERE + "/../../game/wilds"


def land(folder):
    """벌판의 네모를 덮는 밑땅: 높이, 덮개(4m)"""
    i0, i1 = int((AREA[0] - X0 * 1000) // WIDE), int((AREA[2] - X0 * 1000) // WIDE) + 1; j0, j1 = int((AREA[1] - Z0 * 1000) // WIDE), int((AREA[3] - Z0 * 1000) // WIDE) + 1; H = np.zeros(((j1 - j0 + 1) * N, (i1 - i0 + 1) * N), np.float32); M = np.zeros(H.shape + (4,), np.float32)
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1): b = open(f"{folder}/{i}_{j}.bin", "rb").read(); s = np.s_[(j - j0) * N:(j - j0 + 1) * N, (i - i0) * N:(i - i0 + 1) * N]; H[s] = np.frombuffer(b[:N * N * 2], np.uint16).reshape(N, N) * .02 - 80; M[s] = np.frombuffer(b[N * N * 2:N * N * 6], np.uint8).reshape(N, N, 4) / 255
    return H, M, X0 * 1000 + i0 * WIDE, Z0 * 1000 + j0 * WIDE


def trails(path, H, K):
    """나라의 길이 지은 땅에 닿는 자리에서 안쪽의 가장 가까운 옛길까지 오솔길을 잇는다"""
    from skimage.graph import MCP_Geometric
    f = np.load(f"{A.OUT}/ways.npz"); st = 6; h = nd.gaussian_filter(H, 3)[::st, ::st]; cost = 1 + (np.hypot(*np.gradient(h, st)) * 9) ** 2; inside = K[::st, ::st] > 0; done = nd.maximum_filter(path, 5)[::2 * st, ::2 * st][:h.shape[0], :h.shape[1]] > 150; goal = done & (K[::st, ::st] > 25); i0 = 0
    for n in f["n"]:
        q = f["p"][i0:i0 + n]; i0 += n; k = A.made(q[:, 0], q[:, 1]); m = (q[:, 0] > AREA[0] + 6) & (q[:, 0] < AREA[2] - 6) & (q[:, 1] > AREA[1] + 6) & (q[:, 1] < AREA[3] - 6)
        for e in np.flatnonzero(np.diff((k > 0).astype(int)) * (m[1:] & m[:-1])):
            c = int((q[e, 1] - AREA[1]) / st), int((q[e, 0] - AREA[0]) / st); mc = MCP_Geometric(np.where(inside, cost, cost * 3)); far = mc.find_costs([c])[0]; t = np.unravel_index(np.argmin(np.where(goal, far, 1e9)), far.shape); l = nd.gaussian_filter1d(np.array(mc.traceback(t), float) * st, 2, axis=0, mode="nearest"); print("이은 길", q[e, :2].round(), "→", (t[1] * st + AREA[0], t[0] * st + AREA[1]), round(np.hypot(*np.diff(l, axis=0).T).sum()), "m"); s = np.linspace(0, len(l) - 1, len(l) * st * 2); p = np.stack([np.interp(s, np.arange(len(l)), l[:, c_]) for c_ in (0, 1)], -1)
            for r, c_ in (p * 2).round().astype(int): path[max(r - 4, 0):r + 5, max(c_ - 4, 0):c_ + 5] = np.maximum(path[max(r - 4, 0):r + 5, max(c_ - 4, 0):c_ + 5], PEN[:path.shape[0] - max(r - 4, 0), :path.shape[1] - max(c_ - 4, 0)])


PEN = (np.clip(1.5 - np.hypot(*np.mgrid[-4:5, -4:5]) / 4, 0, 1) * 235).astype(np.uint8)


def main(was, cells):
    H, M, ox, oz = land(cells); w, h = AREA[2] - AREA[0] + 1, AREA[3] - AREA[1] + 1; F = np.fromfile(was + "/height.bin", np.float32).reshape(h, w); out = F.copy(); old = {k: np.asarray(Image.open(f"{was}/{k}.png")) for k in ("relief", "cover", "sunny", "path", "crop", "cells")}; new = {k: v.copy() for k, v in old.items()}; K = np.zeros((h, w), np.float32)
    for r in range(0, h, 512):                                  # 띠로 나눠 셈한다
        z, x = np.meshgrid(np.arange(r, min(r + 512, h)) + AREA[1], np.arange(w) + AREA[0], indexing="ij"); s = np.s_[r:r + 512]; k = A.made(x, z); K[s] = k; at = [(z - oz) / STEP, (x - ox) / STEP]; low = nd.map_coordinates(H, at, order=1); rough = .22 * fbm(x * .09, z * .09, 971, 4) * smooth(0, -30, k) * smooth(0, 12, np.minimum.reduce([x - AREA[0], AREA[2] - x, z - AREA[1], AREA[3] - z])); out[s] = np.where(k >= 40, F[s], low + rough + (F[s] - low) * smooth(0, 40, k))
        t = smooth(2, 26, k)[..., None]; m = np.stack([nd.map_coordinates(M[..., c], at, order=1) for c in range(4)], -1); m[..., 3] *= k < 2; land_ = np.stack([m[..., 0] / .9, m[..., 1], m[..., 2], 1 - .72 * m[..., 0]], -1) * 255; new["cover"][s] = land_ + (old["cover"][s] - land_) * np.concatenate([t, t, smooth(-5, 3, k)[..., None], t], -1); lit = np.array([0, 255, 128.]); new["sunny"][s] = lit + (old["sunny"][s] - lit) * t; new["crop"][s] = np.where(k[..., None] < 14, 0, old["crop"][s])
        z, x = np.meshgrid(np.arange(r * 2, min(r * 2 + 1024, 2 * h - 1)) * .5 + AREA[1], np.arange(2 * w - 1) * .5 + AREA[0], indexing="ij"); k = A.made(x, z); m = nd.map_coordinates(M[..., 3], [(z - oz) / STEP, (x - ox) / STEP], order=1) * (k < 2) * 255; t = smooth(2, 14, k); s = np.s_[r * 2:r * 2 + 1024]; new["path"][s] = m + (old["path"][s] - m) * t
    trails(new["path"], out, K)
    gz, gx = np.gradient(out); l = 1 / np.sqrt(1 + gx ** 2 + gz ** 2); sky = np.clip(.88 + (out - nd.gaussian_filter(out, 9)) * .06, .4, 1); t = smooth(4, 40, K)[..., None]; q = np.stack([.5 - gx * l * .5, .5 - gz * l * .5, sky], -1) * 255; new["relief"] = (q + (old["relief"] - q) * t).clip(0, 255).astype(np.uint8); far = np.asarray(Image.fromarray((K > 0).astype(np.uint8) * 255).resize(old["cells"].shape[::-1])) > 100; new["cells"] = np.where(far, old["cells"], 0).astype(np.uint8)
    for k, v in new.items(): Image.fromarray(v).save(f"{GAME}/textures/{k}.png")
    out.astype(np.float32).tofile(GAME + "/height.bin"); plan = json.load(open(was + "/plan.json")); rows, gone = [], 0
    for kind in plan["plants"]:
        p = np.fromfile(f"{was}/plant_{kind}.bin", np.float32).reshape(-1, 6); a = K[(p[:, 2] - AREA[1]).round().astype(int).clip(0, h - 1), (p[:, 0] - AREA[0]).round().astype(int).clip(0, w - 1)]; keep = a > 6; p = p[keep].copy(); a = a[keep]; q = [p[:, 2] - AREA[1], p[:, 0] - AREA[0]]; p[:, 1] += (nd.map_coordinates(out, q, order=1) - nd.map_coordinates(F, q, order=1)) * (a < 42); gone += (~keep).sum(); plan["plants"][kind] = int(p.size); rows.append(p.ravel())
    np.concatenate(rows).astype(np.float32).tofile(GAME + "/plants.bin"); json.dump(plan, open(GAME + "/plan.json", "w"), ensure_ascii=False, separators=(",", ":")); np.save(cells + "/fine.npy", out); print("걷은 것", gone, "바뀐 높이", np.abs(out - F).max().round(1), "바뀐 넓이", round(float((K < 40).mean()), 3))


if __name__ == "__main__": main(*sys.argv[1:])
