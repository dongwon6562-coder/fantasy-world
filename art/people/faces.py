"""서로 가장 다른 얼굴 표본을 골라 faces.npz(남자)와 faces_f.npz(여자)의 뒤에 붙인다.

python faces.py <GNM 저장소> <faces.npz> <faces_f.npz>
GNM의 표본 뽑기에서 185명을 뽑아 얼굴점의 거리가 서로 먼 열여덟 명을 고른다(실존 인물이 아니라 통계 모형이 지어낸 얼굴이다).
남자는 18번, 여자는 16번부터 새 표본이고, 차례는 유럽 아홉, 서아시아 넷, 아프리카 셋, 동아시아 둘이다.
표본 뽑기는 돌릴 때마다 다르다. 지금 주민들이 쓰는 표본은 faces_men.npz와 faces_women.npz에 담아 두었으니,
작업 폴더의 faces.npz와 faces_f.npz가 없으면 그것을 복사해 쓴다. 이 도구를 다시 돌리면 기존 주민을 똑같이 다시 만들 수 없다.
주민의 글(make.face)에는 하나를 .9쯤, 다른 하나를 .1쯤 적는다. 반반 섞으면 누구나 밋밋한 평균 얼굴이 된다.
"""
import sys
import numpy as np
sys.path.insert(0, sys.argv[1])
from gnm.shape import gnm_numpy as g, semantic_sampler as ss  # noqa: E402

WANT = {"WHITE": 9, "MIDDLE_EASTERN": 4, "BLACK": 3, "ASIAN": 2}
POOL = {"WHITE": 90, "MIDDLE_EASTERN": 40, "BLACK": 30, "ASIAN": 25}

head = g.GNM.from_remote(version=g.GNMMajorVersion.V4, variant=g.GNMVariant.HEAD)
marks = [m.split() for m in open(sys.argv[1] + "/gnm/shape/data/landmarks/head_sparse_68.txt")]
marks = [m for m in marks if len(m) >= 6]
sampler = ss.IdentitySampler()


def face_points(identity):
    v = np.asarray(head(identity=identity.astype(np.float32)), float)
    p = np.array([sum(v[int(m[2 * j])] * float(m[2 * j + 1]) for j in range(3)) for m in marks])
    return (p - p.mean(0)).ravel() * 1000


def add(file, gender, old, scale):
    faces, kind = [], []
    for people, count in POOL.items():
        faces.append(np.asarray(sampler.sample_identity(gender, ss.Ethnicity[people], num_samples=count)) * scale)
        kind += [people] * count
    faces, kind = np.concatenate(faces), np.array(kind)
    at = np.array([face_points(f) for f in faces])
    odd = np.linalg.norm(at - at.mean(0), axis=1)
    fine = odd < np.quantile(odd, .9)                    # 너무 별난 얼굴은 뺀다
    first = np.where(fine & (kind == "WHITE"))[0]
    got, left = [int(first[np.argmax(odd[first])])], dict(WANT, WHITE=WANT["WHITE"] - 1)
    while sum(left.values()):
        far = np.min([np.linalg.norm(at - at[i], axis=1) for i in got], 0)
        far[~fine] = -1
        far[got] = -1
        for people, count in left.items():
            if count == 0:
                far[kind == people] = -1
        i = int(np.argmax(far))
        got.append(i)
        left[str(kind[i])] -= 1
    got.sort(key=lambda i: list(WANT).index(kind[i]))
    data = dict(np.load(file))
    data["I"] = np.concatenate([data["I"][:old], faces[got]])
    np.savez(file, **data)
    print(file, data["I"].shape)


add(sys.argv[2], ss.Gender.MALE, 18, 1.25)
add(sys.argv[3], ss.Gender.FEMALE, 16, 1.15)
