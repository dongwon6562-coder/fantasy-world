"""지도 초안들이 함께 쓰는 셈: 선까지의 거리, 산등성이의 모양, 강의 높이"""
from region import *          # noqa: F403
from scipy.spatial import cKDTree


def far(l, x, z):
    return cKDTree(curve(l, 2.)).query(np.stack([np.ravel(x), np.ravel(z)], -1))[0].reshape(np.shape(x))


def bell(d, r):
    return np.exp(-(d / r) ** 2)


def river(l, x, z):
    """강까지의 거리, 가장 가까운 데의 물 높이, 강줄기"""
    q = curve([p[:2] for p in l], 2.); a = np.array(l, float)
    k = [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in a]; y = np.interp(np.arange(len(q)), k, a[:, 2])
    d, i = cKDTree(q).query(np.stack([np.ravel(x), np.ravel(z)], -1)); return d.reshape(np.shape(x)), y[i].reshape(np.shape(x)), q
