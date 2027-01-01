"""솟는 땅을 물이 오래 깎아 골짜기를 낸다. fixed인 칸은 높이가 정해진 데(강, 호수, 그대로 두는 땅)이고 물은 그리로 모인다"""
import numpy as np
from numba import njit


@njit(cache=True)
def carve(h, up, fixed, k, steps, dt, dx, m, soft):
    n, w = h.shape; N = n * w; H = h.copy().ravel(); U = up.ravel(); F = fixed.ravel()
    rec = np.arange(N); dist = np.ones(N); area = np.ones(N)
    for it in range(steps):
        # 고인 데가 없게 낮은 데부터 채우며 흐르는 쪽을 정한다
        done = np.zeros(N, np.uint8); order = np.empty(N, np.int64); cnt = 0; heap = [(0.0, np.int64(-1))]
        for i in range(N):
            if F[i]:
                heap_push(heap, (H[i], np.int64(i))); done[i] = 1; rec[i] = i
        while len(heap) > 1:
            v, i = heap_pop(heap); order[cnt] = i; cnt += 1; r, c = i // w, i % w
            for a in range(-1, 2):
                for d in range(-1, 2):
                    y, x = r + a, c + d
                    if (a or d) and 0 <= y < n and 0 <= x < w:
                        j = y * w + x
                        if not done[j]:
                            done[j] = 1; rec[j] = i; dist[j] = dx * (1.41421 if a and d else 1.0); H[j] = max(H[j], v + 1e-3); heap_push(heap, (H[j], np.int64(j)))
        area[:] = dx * dx
        for q in range(cnt - 1, -1, -1):
            i = order[q]
            if rec[i] != i: area[rec[i]] += area[i]
        for q in range(cnt):
            i = order[q]
            if not F[i]:
                g = k * area[i] ** m * dt / dist[i]
                H[i] = (H[i] + U[i] * dt + g * H[rec[i]]) / (1 + g)
        G = H.reshape(n, w).copy()
        for r in range(1, n - 1):
            for c in range(1, w - 1):
                i = r * w + c
                if not F[i]: H[i] += soft * (G[r - 1, c] + G[r + 1, c] + G[r, c - 1] + G[r, c + 1] - 4 * G[r, c])
    return H.reshape(n, w), area.reshape(n, w), rec.reshape(n, w)


@njit(cache=True)
def heap_push(h, v):
    h.append(v); i = len(h) - 1
    while i > 1 and h[i // 2][0] > h[i][0]:
        h[i // 2], h[i] = h[i], h[i // 2]; i //= 2


@njit(cache=True)
def heap_pop(h):
    top = h[1]; last = h.pop()
    if len(h) > 1:
        h[1] = last; i = 1; n = len(h)
        while 2 * i < n:
            j = 2 * i
            if j + 1 < n and h[j + 1][0] < h[j][0]: j += 1
            if h[i][0] <= h[j][0]: break
            h[i], h[j] = h[j], h[i]; i = j
    return top


@njit(cache=True)
def carve_wide(h, up, fixed, k, rain, steps, dt, dx, soft, steep, every):
    """넓은 땅의 carve. 흐르는 쪽은 every 걸음마다만 다시 정하고, k는 자리마다의 무른 정도, rain은 자리마다의 물, 비탈은 steep보다 가팔라지지 않는다"""
    n, w = h.shape; N = n * w; H = h.copy().ravel(); U = up.ravel(); K = k.ravel(); R = rain.ravel(); F = fixed.ravel(); rec = np.arange(N); dist = np.ones(N); area = np.ones(N); order = np.empty(N, np.int64); cnt = 0; key = np.empty(N + 2); who = np.empty(N + 2, np.int64); done = np.zeros(N, np.uint8)
    for it in range(steps):
        if it % every == 0:
            done[:] = 0; cnt = 0; m = 0
            for i in range(N):
                if F[i]:
                    done[i] = 1; rec[i] = i; edge = False; r, c = i // w, i % w          # 둘레가 모두 정해진 칸은 넣지 않는다
                    for a in range(-1, 2):
                        for d in range(-1, 2):
                            y, x = r + a, c + d
                            if 0 <= y < n and 0 <= x < w and not F[y * w + x]: edge = True
                    if edge: m = push(key, who, m, H[i], i)
            while m > 0:
                v, i = key[1], who[1]; m = pop(key, who, m); order[cnt] = i; cnt += 1; r, c = i // w, i % w
                for a in range(-1, 2):
                    for d in range(-1, 2):
                        y, x = r + a, c + d
                        if (a or d) and 0 <= y < n and 0 <= x < w:
                            j = y * w + x
                            if not done[j]: done[j] = 1; rec[j] = i; dist[j] = dx * (1.41421 if a and d else 1.0); H[j] = max(H[j], v + 1e-3); m = push(key, who, m, H[j], j)
            area[:] = R
            for q in range(cnt - 1, -1, -1):
                i = order[q]
                if rec[i] != i: area[rec[i]] += area[i]
        for q in range(cnt):
            i = order[q]
            if not F[i]: g = K[i] * area[i] ** .5 * dt / dist[i]; b = H[rec[i]]; H[i] = min((H[i] + U[i] * dt + g * b) / (1 + g), b + steep * dist[i])
        G = H.reshape(n, w).copy()
        for r in range(1, n - 1):
            for c in range(1, w - 1):
                i = r * w + c
                if not F[i]: H[i] += soft * (G[r - 1, c] + G[r + 1, c] + G[r, c - 1] + G[r, c + 1] - 4 * G[r, c])
    return H.reshape(n, w), area.reshape(n, w), rec.reshape(n, w)


@njit(cache=True)
def push(key, who, m, v, j):
    m += 1; i = m
    while i > 1 and key[i // 2] > v: key[i] = key[i // 2]; who[i] = who[i // 2]; i //= 2
    key[i] = v; who[i] = j; return m


@njit(cache=True)
def pop(key, who, m):
    v, j = key[m], who[m]; m -= 1; i = 1
    while 2 * i <= m:
        c = 2 * i
        if c < m and key[c + 1] < key[c]: c += 1
        if v <= key[c]: break
        key[i] = key[c]; who[i] = who[c]; i = c
    key[i] = v; who[i] = j; return m
