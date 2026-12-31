class_name EnvoyErrand
extends SettlerErrand
## 말하는 고블린의 사신과 그 식구, 이들을 내쫓으러 온 기사의 하루. 어디에 있을지는 이야기가 어디까지 왔는지(Envoys)에 달려 있다.
## 칼을 빼어 들고 천막에 다가가면 고블린은 천막에 숨는다. 습격의 밤에 구해 준 사람 앞에서는 숨지 않는다.

const SCARE := 17.0              ## 이만큼 가까이에서 칼을 빼면 숨는다

var staff: EnvoyStaff
var _stage := ""


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	if owner.who == "izrik":
		staff = EnvoyStaff.new()
		add_child(staff)
		staff.setup(body)
	Envoys.changed.connect(_turn)


func _is_so(what: String) -> bool:
	return Envoys.is_so(what)


func _fits(index: int) -> bool:
	var place: Dictionary = day[index]
	if Envoys.is_siege() and Day.night > 0.3 and owner.who in ["izrik", "pelka"]:       # 습격의 밤에는 천막에 숨는다
		return false
	if place.has("relief") and Envoys.stage == "moot" and Envoys.night == "saved" and Day.count - Envoys.since == 0:      # 밤을 넘긴 새벽에는 모두 나와 있다
		return true
	return super(index)


## 이야기가 넘어가면 하던 일을 접고 새 자리를 찾는다
func _turn() -> void:
	if Envoys.stage + Envoys.end != _stage:
		_stage = Envoys.stage + Envoys.end
		_stay = minf(_stay, randf_range(0.2, 2.5))


## 칼을 빼어 든 사람이 다가왔다
func hide_from_blade() -> void:
	if doing == "day" and _scared <= 0.0 and not _talk.is_busy() and not Envoys.is_siege() and Envoys.night != "saved" and Envoys.end == "" and not Envoys.is_moot():
		flee(25.0)
		get_tree().call_group("notice", "tell", "칼을 보고 천막 안으로 숨었다. 칼을 넣고 기다리면 다시 나올 것이다.")
