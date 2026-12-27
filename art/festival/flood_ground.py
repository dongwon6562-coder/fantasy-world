"""큰비 때 물에 잠기는 아랫마을의 땅 높이를 1m 간격으로 잰다. 결과를 flood.gd가 읽어 물의 면을 만든다.

/root/bv/bin/python flood_ground.py <결과.json>
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../lower"))
import lower   # noqa: E402

X, Z = np.arange(34, 90), np.arange(-1, 56)
high = lower.ground_at(*np.meshgrid(X, -Z))
json.dump(dict(x=int(X[0]), z=int(Z[0]), wide=len(X), high=np.round(high, 3).ravel().tolist()), open(sys.argv[1], "w"))
