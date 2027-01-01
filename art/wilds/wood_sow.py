"""고목 숲의 자리를 게임의 plan.json에 적는다. gv python wood_sow.py"""
import json, os
import wood_town as W
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/wilds/plan.json"); now = json.load(open(p)); now["laid"].update(W.LAID); json.dump(now, open(p, "w"), separators=(",", ":")); print("장소", len(W.LAID), "조각", sum(len(q[1]) for q in W.LAID.values()))
