class_name PersonFeel
extends RefCounted
## 마음과 그때 짓는 얼굴. 얼굴은 art/people/body.py가 만든 표정(grin 옅은 웃음, glad 크게 웃음, lift 눈썹을 올림, knit 찌푸림,
## sour 입꼬리를 내림, worry 눈썹 안쪽만 올림)을 섞어 만든다.

const FACES := {
	"": {},
	"joy": {grin = 0.60, glad = 0.30, lift = 0.30},
	"laugh": {glad = 0.82, open = 0.42, lift = 0.35},
	"surprise": {lift = 1.8, open = 0.38},
	"fear": {lift = 1.1, worry = 1.4, open = 0.25, wide = 0.15},
	"anger": {knit = 1.5, sour = 0.80},
	"stern": {knit = 0.85, sour = 0.35},
	"sad": {worry = 1.7, sour = 0.80},
	"pain": {knit = 1.3, worry = 0.7, wide = 0.45},
	"care": {worry = 1.0, grin = 0.15},
	"doubt": {lift = 0.8, knit = 0.7, sour = 0.30},
	"proud": {lift = 0.55, grin = 0.50},
}
## 얼굴에 오르는 빠르기. 놀람은 곧바로, 슬픔은 천천히
const SPEED := {"surprise": 16.0, "fear": 12.0, "laugh": 9.0, "pain": 14.0, "anger": 7.0, "sad": 3.5}

## 대사 이름의 앞머리에 어울리는 마음. 없으면 몸짓과 웃는 정도로 짐작한다
const WORDS := {
	"harm_pain": "pain", "harm_beg": "fear", "harm_saved": "care", "harm_witness": "fear", "harm_murder": "fear", "harm_fear": "fear", "harm_victim": "anger",
	"harm_sorry": "stern", "harm_unforgiven": "anger", "harm_wounded": "pain", "harm_hero": "joy", "harm_mourn": "sad", "harm_kin": "anger", "harm_go": "fear",
	"fire_close": "fear", "fire": "surprise", "howl": "fear", "shelter": "fear", "wind": "surprise", "light": "surprise", "hurt": "care", "close": "doubt",
	"ev_feast": "joy", "ev_raid_soon": "fear", "ev_raid_won": "proud", "ev_raid_lost": "sad", "ev_flood_soon": "care", "ev_flood_saved": "joy", "ev_flood_flooded": "sad",
	"he_a1": "sad", "he_ra": "care", "he_rb": "care", "he_ask": "care", "he_a2": "care", "he_a3": "joy", "he_d1a": "joy", "he_d1b": "joy", "he_d2": "care", "he_yes": "joy", "he_dear": "joy", "he_hug": "joy", "he_move": "joy", "he_eve": "joy", "he_morn": "joy", "he_end": "sad", "he_slow": "care",
	"wolf_won": "joy", "friend": "joy", "story": "care", "eve_song": "joy", "eve_star": "joy",
}


static func of(key: String, mood: Array) -> String:
	var topic := key.rsplit("_", true, 1)[0]
	while topic:
		if WORDS.has(topic):
			return WORDS[topic]
		topic = topic.rsplit("_", true, 1)[0] if "_" in topic else ""
	var move: String = mood[0]
	var warm: float = mood[1]
	if move == "laugh" or warm >= 0.88:
		return "laugh"
	if move == "startle":
		return "surprise" if warm > -0.35 else "fear"
	if warm >= 0.65:
		return "joy"
	if warm >= 0.38:
		return "proud" if hash(key) % 3 == 0 else ""
	if warm < -0.25:
		return "sad" if hash(key) % 2 == 0 else "stern"
	if warm < 0.12:
		return ["stern", "care", "doubt"][hash(key) % 3]
	return ""
