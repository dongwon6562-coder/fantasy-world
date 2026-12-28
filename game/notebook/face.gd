class_name Face
extends RefCounted
## 수첩에 붙은 초상과 펜 그림을 한 장의 그림에서 잘라 준다(art/notebook/faces.py, book.py).

const FACES: Texture2D = preload("res://notebook/faces.webp")
const MARKS: Texture2D = preload("res://notebook/marks.webp")
const CELL := 200.0
const ACROSS := 8
const MARK := 96.0
const ORDER := ["ambros", "baker", "bea", "berta", "cat", "doe", "dog", "egon", "elsa", "finn", "fritz", "gerda", "greta", "gunter", "hagen", "helga", "hen", "hilda", "horse", "ida",
	"innkeeper", "irma", "isolde", "jan", "kaspar", "klara", "konrad", "linet", "lothar", "lotti", "luka", "mila", "mina", "neighbor", "niko", "oskar", "rosa", "samir", "sophie", "stag", "till", "valter"]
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
