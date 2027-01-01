"""바람 언덕의 자리를 게임의 plan.json에 적는다. gv python wind_sow.py"""
import json, os
import wind_town as W
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/plan.json"); now = json.load(open(p)); now["laid"].update(W.LAID); json.dump(now, open(p, "w"), separators=(",", ":")); print("장소", len(W.LAID), "조각", sum(len(q[1]) for q in W.LAID.values()))

import wood_town as W3          # 나무를 비우는 터는 나라의 giants.json에
q = os.path.join(os.path.dirname(p), "../country/giants.json"); g = json.load(open(q)); g["bare"] = W3.BARE + W.BARE; json.dump(g, open(q, "w"), separators=(",", ":"))
