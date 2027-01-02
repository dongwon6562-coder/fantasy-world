extends Node
## 사람들에게 들은 세상 이야기. 누구에게 무엇을 들었는지 적어 두고, 수첩의 "세상" 쪽이 이것을 읽는다.
## 소문은 서로 어긋날 수 있다. 무엇이 참인지는 여기서 말하지 않는다.

signal heard(entry: String)

const LINES := "res://people/talk/lore/%s/"
const MOODS := {"emperor": ["nod", -0.1], "caelum": ["", -0.1], "goblins": ["nod", 0.3], "aurenfeld": ["explain", 0.2], "war": ["nod", -0.15]}
## 항목: [제목, 처음 들었을 때 적는 한 줄]
const ENTRIES := {
	"emperor": ["황제", "일곱 나라를 하나로 묶었던 사람. 얼마 전에 죽었다."],
	"age": ["일곱 왕의 시대", "황제가 죽은 뒤, 왕 일곱이 저마다 제 나라를 다스린다."],
	"aurenfeld": ["아우렌펠트", "들판의 나라. 내가 사는 아벤탈도 여기에 있다. 왕은 아직 어리다."],
	"kardun": ["카르둔", "눈 덮인 산과 광산의 나라. 무쇠 왕이 다스린다."],
	"belmare": ["벨마레", "바다와 상인의 나라. 금화의 여왕이 다스린다."],
	"silvaren": ["실바렌", "깊은 숲의 나라. 가면 왕이 다스린다."],
	"azharan": ["아즈하란", "사막의 나라. 잠들지 않는 왕이 다스린다."],
	"ordenheim": ["오르덴하임", "기사와 맹세의 나라. 서약의 왕이 다스린다."],
	"urgash": ["우르가쉬", "고블린과 트롤의 나라. 뿔 없는 왕이 다스린다."],
	"caelum": ["카엘룸", "황제의 옛 도시. 지금은 빈 옥좌라고 부른다."],
	"magic": ["마법", "이곳 사람은 마법 속에 살면서도 느끼지 못한다."],
	"oldland": ["옛 나라", "유적을 지은 이들. 이름은 아무도 모른다."],
}
const KINGDOMS := ["aurenfeld", "kardun", "belmare", "silvaren", "azharan", "ordenheim", "urgash"]
## 이야기의 앞머리가 어느 항목에 드는가. 없으면 앞머리가 곧 항목이다
const HOMES := {"kings": "age", "peace": "age", "guild": "age", "envoys": "ordenheim", "war": "age", "goblins": "urgash"}
## 물어보는 말
const ASKS := {
	"emperor_sick": "황제는 어떻게 돌아가셨어요?", "emperor_night": "황제가 돌아가신 밤에 무슨 일이 있었어요?", "emperor_coin": "동전에 새긴 이 사람은 누구예요?",
	"emperor_war": "황제는 어떤 사람이었어요?", "emperor_rumors": "황제에 대한 소문이 있다면서요?", "emperor_song": "궁에서 황제를 보셨어요?", "emperor_murder": "황제가 정말 병으로 돌아가셨을까요?", "emperor_gate": "황제를 직접 보셨어요?",
	"aurenfeld_king": "이 나라의 왕은 어떤 분이에요?", "aurenfeld_nobles": "귀족들이 왕을 흔든다던데요?", "aurenfeld_banner": "파란 리본은 무슨 뜻이에요?",
	"kings_seven": "일곱 왕이 누구예요?", "peace_border": "나라가 갈라졌다면서요?", "guild_free": "길드는 어느 왕의 편이에요?", "war_muster": "병사를 뽑는다면서요?", "war_carts": "요즘 짐이 많아졌네요?", "envoys_inn": "요즘 낯선 손님이 오나요?",
	"kardun_king": "카르둔은 어떤 나라예요?", "kardun_wheat": "카르둔 사람들이 왔었다면서요?", "belmare_queen": "벨마레는 어떤 나라예요?", "belmare_sea": "이 강은 어디로 흘러가요?",
	"silvaren_mask": "실바렌은 왜 문을 닫았어요?", "azharan_king": "아즈하란은 어떤 나라예요?", "ordenheim_oath": "오르덴하임 기사들은 어때요?",
	"urgash_king": "몬스터에게도 왕이 있어요?", "urgash_road": "우르가쉬에 가 보셨어요?", "goblins_outcast": "숲의 고블린은 어디서 왔어요?", "goblins_trader": "고블린과 장사를 했다면서요?",
	"caelum_empty": "카엘룸은 어떤 곳이에요?", "caelum_bell": "그날 밤 종이 울렸다면서요?", "caelum_candles": "카엘룸에 초를 보내셨어요?",
	"goblins_voice": "밤에 고블린을 보셨다면서요?", "emperor_rider": "그날 밤 말을 탄 사람이 지나갔다면서요?", "emperor_doctor": "황제의 의사를 보셨어요?", "oldland_river": "강 밑에 뭐가 있어요?",
	"oldland_together": "유적은 누가 지었을까요?", "oldland_hum": "유적에서 무슨 소리가 난다고?", "magic_air": "마법은 어디서 오는 거예요?", "magic_outsider": "왜 저는 마법을 느끼는 걸까요?",
}
## 친해져야 들려주는 이야기
const SECRET := ["emperor_murder", "emperor_rider", "emperor_doctor"]
## 수첩에 남기는 말. "누구 이야기"로 찾는다
const NOTES := {
	"baker emperor_sick": "성에서는 병으로 죽었다고 했다. 그날 아침 반죽이 하나도 부풀지 않았다.", "baker aurenfeld_king": "즉위식 날 케이크를 두 번 먹었다.",
	"neighbor emperor_night": "황제가 죽은 밤, 하늘이 울렸다.", "neighbor peace_border": "언덕 너머가 이제는 다른 나라다.",
	"innkeeper kings_seven": "예전에는 황제의 도장 하나로 일곱 땅을 다 다녔다.", "innkeeper caelum_empty": "하얀 도시. 들어간 사람은 있는데 나온 사람이 없다고 한다.",
	"helga aurenfeld_king": "왕은 열여섯 살이다.", "helga belmare_queen": "상인들은 웃으면서 값을 올린다.",
	"linet belmare_queen": "배마다 칼을 싣느라 천을 실을 자리가 없다.", "linet azharan_king": "그 나라의 실은 밤에도 따뜻하다.",
	"gunter emperor_coin": "동전의 얼굴이 황제다. 이제는 왕마다 제 얼굴을 넣는다.", "gunter ordenheim_oath": "깨진 접시에도 제값을 더 치른 기사가 있었다.",
	"finn kings_seven": "어린 왕, 무쇠 왕, 금화의 여왕, 가면 왕, 잠들지 않는 왕, 서약의 왕, 뿔 없는 왕.", "finn kardun_king": "종이가 귀해서 쇠로 봉투를 만든다.",
	"berta oldland_together": "뿔 있는 손님과 뿔 없는 주인이 한 솥밥을 먹었다는 옛 노래가 있다.", "berta magic_air": "마법은 공기처럼 처음부터 있었다.",
	"lothar goblins_outcast": "숲의 고블린은 우르가쉬에서 쫓겨난 무리다.", "lothar aurenfeld_king": "왕은 편지를 또박또박 쓴다.",
	"gerda guild_free": "길드는 어느 왕의 것도 아니다. 황제가 그렇게 정했다.", "gerda emperor_murder": "황제는 병들 사람이 아니었다. 길드의 쇠패였다.",
	"irma magic_outsider": "바깥에서 온 사람은 마법을 바로 느낀다. 황제도 바깥에서 왔다. 나처럼.", "irma emperor_night": "황제가 품었던 마법이 쏟아져 하늘에 틈이 났고, 나는 그리로 왔다.",
	"hagen kardun_king": "왕이 직접 망치를 든다. 쇠를 주고 밀을 달라고 한다.", "hagen belmare_queen": "하겐에게 칼 백 자루를 주문하러 왔었다.",
	"ida belmare_sea": "강을 따라가면 바다다. 강어귀에 쇠사슬을 쳤다.", "niko kardun_king": "왕이 맨손으로 말굽을 편다고 한다.", "niko urgash_king": "왕은 제 뿔을 스스로 잘랐다.",
	"mina emperor_night": "그날 밤 하늘에 구멍 같은 별이 떨어졌다.", "valter kardun_wheat": "밀을 두 배로 달라고 한다. 안 주면 가지러 오겠다고 했다.", "valter aurenfeld_nobles": "세금이 왕의 이름으로 한 번, 공작의 이름으로 또 한 번 왔다.",
	"elsa aurenfeld_king": "부모를 일찍 잃었고, 황제가 아들처럼 돌봐 주었다.", "kaspar war_muster": "도시에서 귀족마다 따로 병사를 뽑는다.", "till urgash_king": "고블린이 모여 사는 진짜 나라가 있다고 한다.",
	"fritz goblins_trader": "예전에는 고블린 장수가 마을에 냄비를 팔러 왔다.", "fritz emperor_war": "싸움터 한가운데로 혼자 걸어 들어가 전쟁을 멈췄다.", "hilda goblins_trader": "그 장수의 이름은 부즈. 힐다의 반지를 고쳐 주었다.",
	"jan silvaren_mask": "숲을 닫아 나무 한 토막도 나오지 않는다.", "klara silvaren_mask": "편지가 끊겼다. 숲이 길을 옮긴다고 한다.", "lotti oldland_hum": "유적에서 둘이 부르는 노래가 들린다고 한다.",
	"greta emperor_rumors": "독, 칼, 안 죽었다는 말까지 있다. 의사들을 모두 가두었다고 한다.", "greta belmare_queen": "남편 셋이 모두 배를 탔고, 모두 돌아오지 않았다.", "bea envoys_inn": "말 없는 기사가 신분을 숨기고 여관에 묵었다.",
	"sophie aurenfeld_banner": "파란 리본은 어린 왕의 편, 붉은 리본은 공작의 편이다.", "luka war_muster": "창을 들면 은화 다섯 닢. 누구와 싸울지는 아직 정하지 않았다.",
	"isolde emperor_song": "고향으로 가는 길이 끊겼다며 외롭게 웃었다.", "isolde caelum_bell": "황제가 죽은 밤 종이 두 번 울렸다. 두 번째는 누구의 것이었을까?",
	"konrad emperor_war": "다친 고블린에게 물을 먹이고 있었다.", "konrad ordenheim_oath": "옳다고 믿어서 멈추는 법을 모른다.",
	"samir azharan_king": "모래 밑에 도서관이 있다. 왕은 황제가 맡긴 책을 읽고부터 잠을 못 잔다.", "samir urgash_road": "왕의 궁에는 옛 친구를 위한 촛불이 늘 켜져 있다.",
	"rosa aurenfeld_nobles": "공작은 왕이 스무 살이 될 때까지 대신 다스리겠다고 한다.", "rosa emperor_rumors": "황제의 방에 손님이 있었다고 말한 하인이 사라졌다.", "ambros emperor_murder": "약방 장부에 황제의 병이 없다. 장부를 가진 스승은 사라졌다.",
	"mila caelum_candles": "아무도 없는 옥좌에 아직 누가 촛불을 켠다.", "egon emperor_gate": "제 이름은 이쪽 글자로 쓸 수 없다고 했다. 뿔 없는 덩치 하나와 함께 걸어서 왔다.", "egon aurenfeld_king": "밤에 가끔 성벽 위를 혼자 걷는다.",
	"adelheid aurenfeld_nobles": "왕의 편지는 한 해에 한 번, 공작의 편지는 달마다 온다.",
	"gustav emperor_war": "진창에 빠진 수레를 뿔 없는 친구가 들고, 황제가 직접 바퀴를 끼웠다.",
	"viola goblins_voice": "양을 가져가며 우리말로 '미안'이라고 했다. 동전을 두고 갔다.",
	"joachim emperor_night": "황제가 죽은 시각, 바람도 없는데 풍차가 한 바퀴를 돌았다.",
	"dorothea emperor_rumors": "아프다는 소문이 먼저 돈 적이 없다.",
	"vinzenz emperor_rider": "검은 외투의 기수가 황제가 죽었다고 말한 다음에야 종이 울렸다.",
	"marco belmare_queen": "빈 배 한 척으로 시작했다고, 적어도 본인은 말한다.",
	"marco azharan_king": "왕이 잠을 안 자니 시장도 밤에 연다.",
	"clemens caelum_bell": "종은 큰 목숨이 질 때 스스로 울린다. 그 밤에 두 번 울렸다.",
	"clemens emperor_doctor": "황제의 의사는 '열이 없었다, 아픈 데가 없었다'는 말만 되풀이했다.",
	"heinrich oldland_river": "강바닥에 돌로 깐 길이 있다. 옛사람들이 강을 옮겼다.",
	"katharina kardun_king": "침략할 때 날짜를 적은 편지를 먼저 보낸다고 한다.",
	"mathilde emperor_rumors": "황제가 쓰러지던 달, 등불을 끈 큰 배가 거울 호수를 지나갔다.",
	"richard emperor_rumors": "궁에서 마지막으로 시킨 것은 술이 아니라 봉한 물이었다.",
	"griselda emperor_rumors": "황제의 죽음이 알려지기 사흘 전, 수도에서 온 사람이 검은 천을 찾았다.",
	"wolfram emperor_rumors": "황제가 죽던 해, 수도는 안에서만 잠기는 자물쇠 열두 개를 주문했다.",
	"brunhild emperor_rumors": "부고가 오기 사흘 전, 황실의 배가 불을 끄고 강을 내려갔다.",
	"oswald emperor_rumors": "황제의 의사가 여관에서 말했다. 아픈 데가 없는 분이셨다고. 그러고는 새벽에 떠났다.",
	"hedwig emperor_rumors": "황제에게 온천물을 전한 심부름꾼이, 병이 아니면 물도 소용없다고 중얼거렸다.",
	"runhild emperor_rumors": "무덤지기의 책에서 황제가 죽은 까닭을 적는 자리만 비어 있다.",
	"leopold emperor_rumors": "황제의 관을 실은 배가 등불을 끄고 밤에 큰 다리 밑을 지나갔다. 다리지기의 책에 적혀 있다.",
	"agnes emperor_rumors": "황제가 죽은 뒤 서쪽의 영주에게 편지 두 통이 왔다. 하나에는 병이라고 쓰여 있었고, 하나는 봉인만 있고 비어 있었다.",
	"roderik emperor_rumors": "황제를 지키던 기사들은 장례가 끝나자 서로 다른 땅으로 흩어졌다. 한 사람도 그 밤을 말하지 않는다.",
	"hauke emperor_rumors": "궁에서 나온 의원이 늪을 건너며, 황제의 맥이 멀쩡했다고 말했다.",
	"gesa emperor_rumors": "황제가 무슨 병이었는지, 증세를 대답할 수 있는 사람이 아무도 없다.",
	"petra emperor_rumors": "황제가 죽은 날 편지를 나르던 매가 아홉 마리 떠났는데, 여덟 마리만 닿았다.",
	"barbara emperor_rumors": "황제는 떠나던 날 저녁에도 죽을 두 그릇 비우고 더 찾았다. 아픈 사람의 입맛이 아니었다.",
	"nadira emperor_rumors": "황제가 죽은 날, 궁에 약재를 대던 상인들이 모두 배를 타고 떠났다.",
	"ignaz emperor_rumors": "황제가 떠난 밤, 바람도 없는데 물속의 종이 열두 번 울렸다.",
	"alrune emperor_rumors": "숲의 마녀도 황제의 병을 모른다. 서른 해 적은 공책에 없는 병이라고 한다.",
	"walburga emperor_rumors": "부고를 받은 카르둔의 왕은 기뻐하지 않았다. 사흘 동안 화로를 껐다.",
	"benno emperor_rumors": "수도에서 온 답장 세 통에 병 이름이 셋 다 달랐다. 그 자리는 비워 두었다.",
	"odilia emperor_rumors": "마지막 생신의 치즈는 칼자국 하나 없이 돌아왔다. 남이 만든 것은 드시지 않는다고.",
	"emil aurenfeld_king": "문지기보다 네 살 어린 왕.",
	"oskar war_carts": "밀가루 상자에서 쇠 부딪는 소리가 난다. 마흔두 상자.",
	"wall build": "유적의 벽: 사람과 고블린과 트롤이 함께 돌을 쌓는다.", "wall feast": "유적의 벽: 뿔 있는 이와 뿔 없는 이가 한 상에서 잔을 부딪친다.", "wall erased": "유적의 벽: 손을 잡고 선 다섯. 누군가 얼굴만 쪼아 냈다.",
}

var known := {}                  ## 항목: ["누구 이야기", …] 들은 차례대로


func _ready() -> void:
	Memory.keep(self, "lore")


func remember() -> Dictionary:
	return {known = known.duplicate(true)}


func recall(kept: Dictionary) -> void:
	known = {}
	var was: Dictionary = kept.get("known", {})
	for entry: String in was:
		if ENTRIES.has(entry):
			known[entry] = was[entry].filter(func(one: String) -> bool: return NOTES.has(one) or one == "")


static func entry_of(topic: String) -> String:
	var head := topic.get_slice("_", 0)
	return HOMES.get(head, head)


func has_heard(who: String, topic: String) -> bool:
	return who + " " + topic in known.get(entry_of(topic), [])


## 이 사람에게 아직 묻지 않은 것 하나를 고를 말로 돌려준다
func topic_for(who: String, lines: Dictionary) -> Array:
	for key: String in lines:
		if key.begins_with("lo_"):
			var topic := key.trim_prefix("lo_")
			if not has_heard(who, topic) and (topic not in SECRET or Bonds.is_friend(who)):
				return [key, ASKS[topic]]
	return []


func hear(who: String, topic: String) -> void:
	_note(entry_of(topic), who + " " + topic)
	if topic == "kings_seven":
		for land: String in KINGDOMS:
			_note(land, "")
	if who == "irma" and topic == "magic_outsider":
		_note("emperor", "irma magic_outsider")


## 유적의 벽에서 읽은 것
func read_wall(name: String) -> bool:
	if "wall " + name in known.get("oldland", []):
		return false
	_note("oldland", "wall " + name)
	return true


func _note(entry: String, one: String) -> void:
	var notes: Array = known.get_or_add(entry, [])
	if one == "" or one not in notes:
		if one:
			notes.append(one)
		heard.emit(entry)


static func mood(key: String) -> Array:
	return MOODS.get(key.get_slice("_", 1), ["explain", 0.25])
