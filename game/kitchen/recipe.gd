class_name Recipe
extends RefCounted
## 솥에 넣은 것으로 맛과 효과를 셈한다. 정답은 없다. 섞는 대로 이름, 맛, 배부름, 기운이 달라진다.

const MOST := 7                  ## 솥에 들어가는 재료의 수
const DONE := 0.85               ## 이만큼 끓어야 재료가 익는다
const MUSHY := 2.2               ## 이보다 오래 끓이면 흐물흐물해진다
const BURNT := 0.45              ## 이만큼 눌어붙으면 탄 맛이 난다
const TASTY := 0.66              ## 이보다 맛있으면 한동안 든든하다
const HEARTY := 420.0            ## 든든함이 이어지는 시간

const COLORS := {
	"onion": Color(0.56, 0.42, 0.20), "carrot": Color(0.68, 0.30, 0.06), "turnip": Color(0.60, 0.53, 0.38), "apple": Color(0.62, 0.42, 0.18),
	"thyme": Color(0.26, 0.28, 0.10), "root": Color(0.44, 0.31, 0.09), "bread": Color(0.60, 0.43, 0.24),
	"bolete": Color(0.34, 0.23, 0.12), "chanterelle": Color(0.62, 0.42, 0.12), "flyagaric": Color(0.56, 0.24, 0.12), "berry": Color(0.42, 0.07, 0.10), "trout": Color(0.62, 0.50, 0.36), "egg": Color(0.74, 0.60, 0.32), "venison": Color(0.34, 0.17, 0.09),
}
const MUSHROOMS := ["bolete", "chanterelle", "flyagaric"]
const VEGETABLES := ["onion", "carrot", "turnip", "apple", "bolete", "chanterelle", "flyagaric", "berry", "trout", "egg", "venison"]     ## 건더기가 되는 것
const SICK := 0.34               ## 붉은 버섯 하나를 넣은 한 그릇에 상하는 몸


## 몇 그릇이 나오는가
static func servings(contents: Array, craft := 0) -> int:
	return clampi(ceili(contents.size() / 2.0), 1, 3) + int(craft >= 3)


static func count(contents: Array, kind: String) -> int:
	return contents.count(kind)


static func color(contents: Array, done: float, scorch: float) -> Color:
	var mixed := Color(0.16, 0.16, 0.14)
	var weight := 0.9
	for kind: String in contents:
		var part := 0.55 * clampf(done, 0.12, 1.2)
		mixed += COLORS[kind] * part
		weight += part
	mixed /= weight
	return mixed.lerp(Color(0.10, 0.065, 0.04), clampf(scorch, 0.0, 1.0) * 0.7)


static func thickness(contents: Array, done: float) -> float:
	var solid := contents.size() - count(contents, "thyme") - count(contents, "root") + count(contents, "bread") * 1.6 + count(contents, "turnip") * 0.4
	return clampf(solid / 6.5 * clampf(done, 0.2, 1.3), 0.0, 1.0)


## 한 그릇: {title, words, good, fill, heal, hearty}. craft는 끓인 사람의 솜씨(레벨 10마다 1)
static func judge(contents: Array, done: float, scorch: float, craft := 0) -> Dictionary:
	var kinds := {}
	for kind: String in contents:
		kinds[kind] = count(contents, kind)
	var vegetables := 0
	for kind: String in VEGETABLES:
		vegetables += count(contents, kind)
	var sweet: float = kinds.get("carrot", 0) * 0.6 + kinds.get("apple", 0) + kinds.get("berry", 0) * 0.8 + kinds.get("onion", 0) * 0.4
	var bitter := maxf(kinds.get("root", 0) * 1.2 - sweet * 0.6, 0.0)
	var herby: int = kinds.get("thyme", 0)
	var good := 0.30
	good += 0.16 if kinds.has("onion") else 0.0
	good += 0.07 * int(kinds.has("carrot")) + 0.07 * int(kinds.has("turnip")) + 0.05 * int(kinds.has("apple"))
	good += 0.14 * int(kinds.has("bolete")) + 0.20 * int(kinds.has("chanterelle"))
	good += (0.22 if herby > 0 else 0.08) if kinds.has("trout") else 0.0            # 생선은 향초가 있어야 비리지 않다
	good += 0.15 if kinds.has("egg") else 0.0
	good += (0.26 if kinds.has("onion") or herby > 0 else 0.10) if kinds.has("venison") else 0.0      # 누린내는 양파나 향초가 잡는다
	good -= 0.18 if kinds.has("trout") and kinds.get("berry", 0) + kinds.get("apple", 0) > 0 else 0.0
	good += 0.08 if kinds.has("bread") else 0.0
	good += 0.16 if herby == 1 or herby == 2 else -0.12 if herby > 2 else 0.0
	good += 0.10 if kinds.size() >= 3 else -0.10 if kinds.size() == 1 else 0.0
	good -= 0.30 * bitter
	good -= 0.16 if vegetables + int(kinds.has("bread")) < 2 else 0.0
	good -= 0.14 if kinds.get("apple", 0) > 1 and kinds.has("onion") else 0.0      # 달고 매운 것이 다툰다
	good += 0.10 if craft >= 2 else 0.0
	var words := "따뜻하다. 재료 맛이 골고루 난다."
	if vegetables == 0 and not kinds.has("bread"):
		words = "쓰지만 몸이 후끈해진다." if kinds.has("root") else "향긋한 물맛이다."
	elif bitter > 0.5:
		words = "끝맛이 쓰다. 단 것을 더 넣을 걸 그랬다."
	elif herby > 2:
		words = "향초가 너무 많아서 입안이 얼얼하다."
	elif vegetables + int(kinds.has("bread")) < 2:
		words = "물이 많아서 싱겁다."
	elif good >= TASTY:
		words = "정말 맛있다! 고기가 부드럽게 풀어지고 국물이 진하다." if kinds.has("venison") else "정말 맛있다! 송어가 입에서 살살 녹는다." if kinds.has("trout") else "정말 맛있다! 달걀이 부드럽고 고소하다." if kinds.has("egg") else "정말 맛있다! 숲 냄새가 입안에 가득하다." if kinds.has("chanterelle") or kinds.has("bolete") else "정말 맛있다! 향초 향이 살아 있다." if herby > 0 else "정말 맛있다! 채소가 푹 익어 달다."
	elif kinds.has("venison") and herby == 0 and not kinds.has("onion"):
		words = "누린내가 난다. 양파나 향초를 넣을 걸 그랬다."
	elif kinds.has("trout") and herby == 0:
		words = "조금 비리다. 향초를 넣을 걸 그랬다."
	elif kinds.size() == 1:
		words = "%s 맛뿐이다. 다른 것도 넣으면 좋겠다." % name_of(contents[0])
	elif herby == 0:
		words = "먹을 만하다. 향초가 있으면 더 좋겠다."
	if done > MUSHY:
		good -= 0.15
		words = "너무 오래 끓여서 다 풀어졌다."
	if done < DONE:
		good *= 0.45
		words = "덜 익었다. 딱딱한 것이 씹힌다."
	if scorch > BURNT:
		good *= 0.35
		words = "탄 맛이 난다. 더 자주 저을 걸 그랬다."
	var poison: int = kinds.get("flyagaric", 0)
	if poison > 0:
		good *= 0.6
		words = "혀끝이 저릿하다. 뭔가 잘못 넣은 것 같다."
	good = clampf(good, 0.05, 1.0)
	var bowls := servings(contents)
	var fill: float = (vegetables * 0.17 + kinds.get("trout", 0) * 0.16 + kinds.get("egg", 0) * 0.12 + kinds.get("venison", 0) * 0.30 - kinds.get("berry", 0) * 0.09 + kinds.get("bread", 0) * 0.24 + (contents.size() - vegetables) * 0.03) / bowls + 0.10
	return {
		title = title(kinds, contents, vegetables), words = words, good = good, fill = clampf(fill * (0.75 if done < DONE else 1.0), 0.08, 0.95),
		heal = clampf(0.16 + 0.34 * kinds.get("root", 0) / bowls * 1.5, 0.0, 0.9) + (0.15 if craft >= 4 else 0.0) if poison == 0 else 0.0,
		hearty = HEARTY * (2.0 if craft >= 5 else 1.0) if good >= TASTY and poison == 0 else 0.0, sick = minf(SICK * poison / bowls * 1.5, 0.75),
	}


static func title(kinds: Dictionary, contents: Array, vegetables: int) -> String:
	if vegetables == 0:
		if kinds.has("bread"):
			return "빵죽"
		return "쓴 뿌리 달인 물" if kinds.has("root") else "향초 달인 물"
	var with := "빵을 넣은 " if kinds.has("bread") else ""
	if kinds.get("apple", 0) * 2 > vegetables:
		return with + "사과죽"
	if kinds.has("venison"):
		return with + "사슴고기 스튜"
	if kinds.has("trout"):
		return with + "송어 수프"
	var mushrooms: int = MUSHROOMS.reduce(func(sum: int, kind: String) -> int: return sum + kinds.get(kind, 0), 0)
	if mushrooms * 2 >= vegetables:
		return with + "버섯 수프"
	if kinds.get("berry", 0) * 2 > vegetables:
		return with + "산딸기죽"
	if kinds.get("egg", 0) * 2 >= vegetables:
		return with + "달걀 수프"
	var kinds_of := VEGETABLES.filter(func(kind: String) -> bool: return kinds.has(kind))
	if kinds_of.size() >= 3 or (kinds_of.size() == 2 and kinds[kinds_of[0]] == kinds[kinds_of[1]]):
		return with + "채소 수프"
	kinds_of.sort_custom(func(a: String, b: String) -> bool: return kinds[a] > kinds[b])
	return with + name_of(kinds_of[0]) + " 수프"


static func name_of(kind: String) -> String:
	return "빵" if kind == "bread" else Bag.name_of(kind)
