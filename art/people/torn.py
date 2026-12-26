"""옷을 찢는다. 삼각형을 0인 선을 따라 잘라 너덜너덜한 끝단과 구멍을 만든다."""
import numpy as np


def split(p, src, c, t, u, near):
    """자를 선 가까이의 삼각형을 넷으로 나눈다. 가운데 점은 변 위에 있어 틈이 보이지 않는다."""
    a, b = t[near], u[near]
    n = len(p); k = len(a)
    mid = lambda q, i, j: (q[a[:, i]] + q[a[:, j]]) / 2
    p, src, c = (np.r_[q, mid(q, 0, 1), mid(q, 1, 2), mid(q, 2, 0)] for q in (p, src, c))
    x, y, z = (n + np.arange(k) + k * i for i in range(3))
    ux, uy, uz = (b[:, 0] + b[:, 1]) / 2, (b[:, 1] + b[:, 2]) / 2, (b[:, 2] + b[:, 0]) / 2
    tri = [(a[:, 0], x, z), (x, a[:, 1], y), (z, y, a[:, 2]), (x, y, z)]
    tex = [(b[:, 0], ux, uz), (ux, b[:, 1], uy), (uz, uy, b[:, 2]), (ux, uy, uz)]
    t = np.concatenate([t[~near]] + [np.stack(q, 1) for q in tri])
    u = np.concatenate([u[~near]] + [np.stack(q, 1) for q in tex])
    return p, src, c, t, u


def tear(part, field, reach=.05, fine=.004):
    """part는 build.py의 부품. field(자리)가 0보다 큰 곳만 남긴다. reach 안쪽의 삼각형을 fine까지 잘게 나눈다."""
    name, p, f, fuv, n, c, src = part
    t = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]) if f.shape[1] == 4 else f.copy()
    u = np.concatenate([fuv[:, [0, 1, 2]], fuv[:, [0, 2, 3]]]) if f.shape[1] == 4 else fuv.copy()
    ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0]); t, u = t[ok], u[ok]
    for _ in range(4):
        s = field(p)[t]
        size = np.linalg.norm(p[t] - p[np.roll(t, 1, 1)], axis=2).max(1)
        near = (np.abs(s).min(1) < np.minimum(reach, size)) & (size > fine * 2)
        if not near.any(): break
        p, src, c, t, u = split(p, src, c, t, u, near)
    s = field(p); inside = s > 0; count = inside[t].sum(1)
    out_t, out_u, new = [t[count == 3]], [u[count == 3]], [[], [], []]
    base = len(p); edge = {}

    def cross(i, j):
        key = (min(i, j), max(i, j))
        if key not in edge:
            a, b = key; k = s[a] / (s[a] - s[b]); edge[key] = base + len(edge)
            for q, o in zip((p, src, c), new): o.append(q[a] + (q[b] - q[a]) * k)
        return edge[key]

    extra_t, extra_u = [], []
    for tri, tex in zip(t[(count > 0) & (count < 3)], u[(count > 0) & (count < 3)]):
        one = inside[tri].sum() == 1
        k = int(np.where(inside[tri] == one)[0][0]); a, b, d = tri[[k, (k + 1) % 3, (k + 2) % 3]]; ua, ub, ud = tex[[k, (k + 1) % 3, (k + 2) % 3]]
        x, y = cross(a, b), cross(a, d)
        ux, uy = ua + (ub - ua) * s[a] / (s[a] - s[b]), ua + (ud - ua) * s[a] / (s[a] - s[d])
        if one: extra_t.append((a, x, y)); extra_u.append((ua, ux, uy))
        else: extra_t += [(x, b, d), (x, d, y)]; extra_u += [(ux, ub, ud), (ux, ud, uy)]
    if extra_t: out_t.append(np.array(extra_t)); out_u.append(np.array(extra_u)); p, src, c = (np.r_[q, np.array(o)] for q, o in zip((p, src, c), new))
    t, u = np.concatenate(out_t), np.concatenate(out_u)
    used, back = np.unique(t, return_inverse=True); t = back.reshape(-1, 3)
    part[1:] = [p[used], t[:, [0, 1, 2, 2]], u[:, [0, 1, 2, 2]], None, c[used], src[used]]
    print(name, "torn", len(f), "->", len(t))


def ragged(a, seed, deep):
    """둘레의 각도 a에서 끝단이 파이는 깊이. 뾰족한 자락과 길게 찢어진 틈."""
    r = np.random.default_rng(seed); x = a / (2 * np.pi) % 1; o = np.zeros_like(x)
    for k, s in ((5, .45), (11, .35), (23, .22)):
        y = r.random(k); i = x * k; j = i.astype(int) % k; w = i - np.floor(i)
        o += s * (y[j] * (1 - w) + y[(j + 1) % k] * w)
    for _ in range(3):
        o += r.uniform(.5, 1.1) * np.maximum(0, 1 - np.abs((x - r.random() + .5) % 1 - .5) / r.uniform(.012, .03))
    return o * deep
