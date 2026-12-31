"""기사의 갑옷: 어깨받이, 팔꿈치와 팔뚝의 판, 목받이. 이미 만든 사람의 소매에 대고 만든다. regalia.py와 art/envoys/envoy_gear.py가 불러 쓴다."""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [f"{HERE}/../guild", f"{HERE}/../people"]
from shapes import grid, norm, put, tube, turned
argv, sys.argv = sys.argv, ["cape.py", "/tmp/none"]
import cape
sys.argv = argv
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter


def knight(path, who="", trim="gold", girth=1.):
    """who는 물건 이름 앞에 붙는다. girth는 지크리트에 견준 목과 어깨의 굵기. 모형과 관절의 자리를 돌려준다"""
    m = cape.Model(path); J = {k: cape.back(q) for k, q in m.joint.items()}
    shirt = m.mesh["cloth__shirt"]; sv = cape.back(shirt[0]); arms = [i for i, n in enumerate(m.names) if any(k in n for k in ("arm", "elbow", "hand", "shoulder"))]

    def tree_for(side):
        w = shirt[2][:, [i for i in arms if m.names[i].startswith(side)]].sum(1) > .25; f = shirt[1][w[shirt[1]].any(1)]; return BVHTree.FromPolygons(sv.tolist(), f.tolist())

    def shell(thing, tree, o, ax, face, rows, spread, lift, thick=.0022, n=41, stuff="steel", rim=trim, full=False, fat=None):
        """축(o, ax)을 두르는 쇠판. rows는 축을 따라간 자리, spread는 face 쪽에서 좌우로 두르는 각도, lift는 자리마다 옷에서 뜨는 높이"""
        rows = np.asarray(rows, float); lift = np.broadcast_to(lift, len(rows)); a0 = norm(face - ax * (face @ ax)); a1 = np.cross(ax, a0); ph = np.linspace(-spread, spread, n) if not full else np.linspace(-np.pi, np.pi, n); r = np.full((len(rows), n), np.nan)
        for i, s in enumerate(rows):
            for j, q in enumerate(ph):
                d = a0 * np.cos(q) + a1 * np.sin(q); h = tree.ray_cast(Vector(o + ax * s + d * .16), Vector(-d), .155); r[i, j] = .16 - h[3] if h[0] is not None else np.nan
        mid = np.nanmedian(r); r = np.where(np.isnan(r), mid, r); r = np.clip(r, mid * .75, mid * 1.45) if fat is None else np.clip(r, fat[0], fat[1]); r = gaussian_filter(r, (1.2, 3), mode=("nearest", "wrap" if full else "nearest")); r += lift[:, None]
        edge = 1 if full else np.sqrt(np.clip(1 - np.abs(ph / spread) ** 8, 0, 1)); D = a0 * np.cos(ph)[:, None] + a1 * np.sin(ph)[:, None]; at = lambda q: o + ax * rows[:, None, None] + q[..., None] * D[None]
        P = np.concatenate([at(r), at(r - thick * edge)[::-1], at(r)[:1]]); U = np.stack([np.repeat((ph * mid)[None], len(P), 0), np.repeat(np.r_[rows, rows[::-1], rows[:1]][:, None], n, 1)], -1) * 5
        out = grid(P, U, False); put(thing, stuff, out, worn=.35, sharp=35)
        for i in (0, -1) if full else (-1,): put(thing, rim, tube(at(r)[i], .0024, 6, 1., (0, 1, 0)), worn=.5, sharp=80)
        return at(r), r

    for side, sg in (("left", 1), ("right", -1)):
        t = tree_for(side); s0, e, h = J[side + "_arm"], J[side + "_elbow"], J[side + "_hand"]; up = norm(e - s0); low = norm(h - e); L0, L1 = np.linalg.norm(e - s0), np.linalg.norm(h - e); name = who + "plates_" + side
        face = norm(np.array([sg * 1., .55, .05]))
        q = np.linspace(0, 1, 9)
        shell(name + "_up", t, s0, up, face, -.052 + .088 * q, 1.95, .010 + .030 * np.sin(np.pi * np.clip(q * .78 + .16, 0, 1)) ** .7, fat=(.035, .085))      # 둥근 어깨
        for k in range(3): shell(name + "_up", t, s0, up, face, .026 + .030 * k + .042 * np.linspace(0, 1, 5), 1.78 - .14 * k, np.linspace(.020, .025, 5) - .003 * k, fat=(.035, .080))
        c = s0 + up * .002 + face * .092; put(name + "_up", trim, turned([(.0002, .010), (.006, .009), (.010, .005), (.016, .004), (.019, .000), (.0002, -.002)], 18, c, face), worn=.6, sharp=45)
        shell(name + "_low", t, e, low, np.array([sg * 1., 0, 0]), np.linspace(.050, L1 - .020, 12), 0, .0065 + .012 * np.linspace(1, 0, 12) ** 4 + .009 * np.linspace(0, 1, 12) ** 6, full=True)       # 팔뚝
        back_ = norm(-(norm(s0 - e) + norm(h - e)) + np.array([sg * .5, 0, 0])); hit = t.ray_cast(Vector(e + back_ * .16), Vector(-back_), .2); tip = np.array(hit[0]) if hit[0] is not None else e + back_ * .045
        z = np.linspace(0, 1, 9); put(name + "_low", "steel", turned([(.0002, .021), *[(.046 * np.sin(k * np.pi / 2), .021 * np.cos(k * np.pi / 2) ** .8 + .001) for k in z[1:]], (.050, -.006), (.046, -.008), (.0002, -.004)], 28, tip - back_ * .004, back_), worn=.35, sharp=35)       # 팔꿈치
        put(name + "_low", trim, turned([(.0002, .005), (.004, .004), (.007, 0), (.0002, -.001)], 12, tip + back_ * .016, back_), worn=.6, sharp=45)
    # 목받이
    whole = [m.mesh[k] for k in ("skin_head", "cloth__shirt")]; k0 = len(whole[0][0]); vv = np.concatenate([cape.back(whole[0][0]), sv]); ff = np.concatenate([whole[0][1], whole[1][1] + k0]); keep_ = (vv[ff][:, :, 1].max(1) < J["neck"][1] + .075); t = BVHTree.FromPolygons(vv.tolist(), ff[keep_].tolist())
    o = J["neck"] + np.array([0, 0, .004]); s = np.array([.052, .040, .026, .010, -.006, -.022, -.040, -.058]); r = np.zeros((len(s), 73)); ph = np.linspace(-np.pi, np.pi, 73)
    for i, y in enumerate(s):
        for j, q in enumerate(ph):
            d = np.array([np.sin(q), 0, np.cos(q)]); hit = t.ray_cast(Vector(o + [0, y, 0] + d * .3), Vector(-d), .3); r[i, j] = .3 - hit[3] if hit[0] is not None else .07
    r = np.minimum(r, np.array([.074, .074, .078, .086, .100, .122, .150, .172])[:, None] * girth); r = np.maximum(gaussian_filter(r, (1, 3), mode=("nearest", "wrap")), .058) + np.array([.013, .009, .008, .010, .012, .014, .016, .018])[:, None]
    P = np.stack([o + [0, y - .020 * np.cos(ph).clip(0) * (y < 0), 0] if False else np.stack([o[0] + np.sin(ph) * r[i], np.full(73, o[1] + y) - .012 * np.cos(ph), o[2] + np.cos(ph) * r[i]], -1) for i, y in enumerate(s)]); I = P.copy(); I[..., [0, 2]] = o[[0, 2]] + (P[..., [0, 2]] - o[[0, 2]]) * .965
    Q = np.concatenate([P, I[::-1], P[:1]]); U = np.stack([np.repeat((ph * .09)[None], len(Q), 0), np.repeat(np.r_[s, s[::-1], s[:1]][:, None], 73, 1)], -1) * 5; put(who + "gorget", "steel", grid(Q, U, False), worn=.35, sharp=35)
    for i in (0, -1): put(who + "gorget", trim, tube(P[i], .0028, 6, 1., (0, 1, 0)), worn=.5, sharp=80)
    return m, J
