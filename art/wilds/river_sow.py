"""큰 강과 다리 도시의 자리를 게임의 plan.json에 적는다. gv python river_sow.py"""
import json, os
import river_town as R
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/plan.json"); now = json.load(open(p)); now["laid"].update(R.LAID); json.dump(now, open(p, "w"), separators=(",", ":")); print("장소", len(R.LAID), "조각", sum(len(q[1]) for q in R.LAID.values()))

import wood_town as W3, wind_town as W4          # 나무를 비우는 터는 나라의 giants.json에
q = os.path.join(os.path.dirname(p), "../country/giants.json"); g = json.load(open(q)); g["bare"] = W3.BARE + W4.BARE + R.BARE; json.dump(g, open(q, "w"), separators=(",", ":"))
