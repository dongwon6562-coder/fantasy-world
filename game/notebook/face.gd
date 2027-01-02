class_name Face
extends RefCounted
## 수첩에 붙은 초상과 펜 그림을 한 장의 그림에서 잘라 준다(art/notebook/faces.py, book.py).

const FACES: Texture2D = preload("res://notebook/faces.webp")
const MARKS: Texture2D = preload("res://notebook/marks.webp")
const CELL := 200.0
const ACROSS := 8
const MARK := 96.0
const ORDER := ["adelheid", "ambros", "anni", "baker", "bea", "berta", "cat", "clemens", "doe", "dog", "dorothea", "egon", "elsa", "emil", "finn", "fritz", "gerda", "greta", "gunter",
	"gustav", "hagen", "heinrich", "helga", "hen", "hilda", "horse", "ida", "innkeeper", "irma", "isolde", "jan", "joachim", "kaspar", "katharina", "klara", "konrad", "linet", "lorenz",
	"lothar", "lotti", "luise", "luka", "marco", "mila", "mina", "neighbor", "niko", "oskar", "rosa", "samir", "sophie", "stag", "till", "valter", "vinzenz", "viola",
	"bernhard", "dorg", "izrik", "pelka", "frida", "mathilde", "richard", "ruben", "florian", "johanna", "odilia", "wolfram", "anselm", "griselda", "valeska", "alban", "brunhild", "oswald", "tamina", "hartwig", "benno", "gudrun", "walburga", "roswitha", "eckhart", "alrune", "ignaz", "velten", "bartolo", "hedwig", "runhild", "leopold", "erika", "nadira", "bruno", "agnes", "roderik", "petra", "barbara", "hauke", "jork", "wiebke", "gesa"]
const KINDS := ["leaf", "bare", "box", "ticked", "pin", "me", "star", "line"]
const BEASTS := {"deer": "stag", "fowl": "hen"}


static func of(who: String) -> AtlasTexture:
	var at := ORDER.find(BEASTS.get(who, who))
	return _cut(FACES, Rect2(at % ACROSS * CELL, at / ACROSS * CELL, CELL, CELL))


static func mark(kind: String) -> AtlasTexture:
	return _cut(MARKS, Rect2(KINDS.find(kind) * MARK, 0, MARK, MARK))


static func _cut(whole: Texture2D, part: Rect2) -> AtlasTexture:
	var made := AtlasTexture.new()
	made.atlas = whole
	made.region = part
	made.filter_clip = true
	return made
