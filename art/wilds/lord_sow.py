"""서쪽 영주의 땅의 자리를 게임의 plan.json과 giants.json에 적는다. gv python lord_sow.py"""
import json, os
import lord_town as L, river_town as R, wood_town as W3, wind_town as W4
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/plan.json"); now = json.load(open(p)); now["laid"].update(L.LAID); json.dump(now, open(p, "w"), separators=(",", ":")); print("장소", len(L.LAID), "조각", sum(len(q[1]) for q in L.LAID.values()), "집", len(L.TOWN_))
q = os.path.join(os.path.dirname(p), "../country/giants.json"); g = json.load(open(q)); g["bare"] = W3.BARE + W4.BARE + R.BARE + L.BARE; json.dump(g, open(q, "w"), separators=(",", ":"))
