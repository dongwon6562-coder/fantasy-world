"""구운 빛을 다듬는 도구. 빵집과 여관이 함께 쓴다."""
import numpy as np


def calm(a):
    """둘레보다 유난히 밝은 점(반딧불 잡티)을 둘레의 밝기로 누른다."""
    near = np.stack([np.stack([np.roll(a, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]) ]).reshape(8, *a.shape)
    near = np.sort(near.sum(-1), axis=0)[5]
    own = a.sum(-1)
    k = np.where((own > near * 1.35) & (near > 0), near * 1.1 / np.maximum(own, 1e-6), 1)
    return a * k[..., None]
