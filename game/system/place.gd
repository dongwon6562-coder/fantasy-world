class_name Place
extends RefCounted
## 어떤 자리가 어디인지 알려 준다: 골목(street), 빵집(bakery), 여관의 주점(hall), 2층 복도(loft), 내 방(room), 내 손으로 지은 집(cabin), 옛 유적의 지하(ruin)와 더 깊은 곳(deep), 아랫마을의 집(home_n1~3), 모험가 길드(guild), 성 아래 큰 도시(city)와 그 가게들(shop_tv, ap, cd), 산의 산막(hut), 숲속 고목의 집(hollow), 산속의 얼음 동굴(icecave), 성의 왕좌의 방(castle)과 서재(study), 넓은 땅의 길가 여관(roadinn)과 남쪽 땅의 방들(lakehall, cellar, tomb, cave), 북쪽 산지의 방들(minehall, dairy, silvermine).

## 여관이 놓인 자리. art/alley/inn.py의 place()와 같다
const INN := Transform3D(Basis(Vector3(0.973579, 0, -0.228351), Vector3(0, 1, 0), Vector3(0.228351, 0, 0.973579)), Vector3(-3.64407, -1.20, -28.3))
const UPSTAIRS := 2.4            ## 여관에서 이보다 높으면 2층이다
const NAMES := {"bakery": "빵집 안", "hall": "여관 주점", "loft": "여관 2층", "room": "여관의 내 방", "cabin": "내 집", "crypt": "기운 종탑 아래", "guild": "모험가 길드", "ruin": "옛 유적의 지하", "deep": "유적의 깊은 곳", "hut": "목동의 산막", "hollow": "고목 속의 집", "icecave": "얼음 동굴", "castle": "왕좌의 방", "study": "왕의 서재", "roadinn": "길가 여관 안", "lakehall": "그물 주막 안", "cellar": "포도주 저장고", "tomb": "옛 무덤 굴", "cave": "물에 잠긴 동굴", "minehall": "광부 밥집 안", "dairy": "치즈 굽는 집", "silvermine": "버려진 은광"}


static func of(at: Vector3) -> String:
	if Castle.holds(at):
		return Castle.room_of(at)
	var room := Indoors.of(at)
	if room:
		return room
	if Deep.holds(at):
		return "deep"
	if FenCrypt.holds(at):
		return "crypt"
	if City.holds(at):
		var shop := CityRooms.of(at)
		return "shop_" + shop if shop else "city"
	if IceCave.holds(at):
		return "icecave"
	if Wilds.holds(at):
		return "street"
	if Mountain.on_land(at):
		return "hut" if MountainHut.holds(at) else "street"
	if at.z < Forest.GATE:
		if Ruin.holds(at):
			return "ruin"
		if Hollow.holds(at):
			return "hollow"
		return "cabin" if House.standing() and House.mine.holds(at) else "street"
	if at.x < -1.9 and at.z > -13.0 and at.z < -3.0:
		return "bakery"
	if GuildHall.holds(at):
		return "guild"
	if at.x > Homes.EDGE:
		var home := Homes.of(at)
		return home if home else "street"
	var here := in_inn(at)
	if here.x > -6.3 and here.x < (0.34 if here.y > UPSTAIRS else -0.18) and here.z < -0.1 and here.z > -8.9:
		if here.y <= UPSTAIRS:
			return "hall"
		return "room" if here.x > -4.19 and here.z > -3.98 else "loft"
	return "street"


## 세상의 자리를 여관 건물에서 본 자리로
static func in_inn(at: Vector3) -> Vector3:
	return INN.affine_inverse() * at


static func is_indoors(at: Vector3) -> bool:
	return of(at) not in ["street", "city"]


## 말소리가 막히지 않고 들리는 사이인가
static func is_together(a: Vector3, b: Vector3) -> bool:
	return of(a) == of(b)


## "빵집 안", "아치 너머"처럼 읽는 이름
static func describe(at: Vector3) -> String:
	var name := of(at)
	if name == "city" and Castle.aloft:
		return "성문 위의 망루"
	if name == "city":
		return "아우렌부르크 앞 돌다리" if not City.inside(at) else "성 앞마당" if at.z < -243.0 else "아우렌부르크의 시장" if at.z < -205.0 else "아우렌부르크의 거리"
	if name == "street" and Wilds.holds(at):
		return Wilds.name_at(at)
	if name == "street" and Mountain.on_land(at):
		return Mountain.name_at(at)
	if name == "street" and at.z < Forest.GATE and Ruin.COURT.has_point(Vector2(at.x, at.z)):
		return "숲속의 옛 유적"
	if name == "street" and Hollow.is_built() and Hollow.here.opened and Vector2(at.x - Hollow.here.middle.x, at.z - Hollow.here.middle.z).length() < 9.0:
		return "안개 속의 빈터"
	if name.begins_with("shop_"):
		return CityRooms.NAMES[name.right(2)]
	if name.begins_with("home_"):
		return Homes.NAMES[name.right(2)]
	if name == "street" and Homes.has(at):
		return "아랫마을"
	return NAMES[name] if NAMES.has(name) else "숲" if at.z < Forest.EDGE else "아벤탈 밖 들판" if at.z < Forest.GATE else "아치 너머" if at.z < -25.0 else "아벤탈 광장" if at.z > 8.0 else "골목"
