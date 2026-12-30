class_name EventStage
extends Node3D
## 큰 사건이 벌어지는 무대. Happenings가 정한 날이 되면 그 사건의 장면을 뒤에서 불러와 보이지 않을 때 세우고, 지나가면 거둔다.

const PREPARE := 0.30            ## 노을의 이만큼까지 광장이 비지 않으면 보는 앞에서라도 세운다

var fair: Fairground
var feast: Feast
var raid: Raid
var flood: Flood
var vote: Vote
var banners: Banners

var _files := PackedStringArray()     # 뒤에서 읽는 파일
var _asked := false
var _look_in := 0.0
var _player: Node3D


func _ready() -> void:
	add_to_group("event_stage")
	Happenings.slept.connect(_on_slept)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.4
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_keep_feast()
	_keep_raid()
	_keep_flood()
	_keep_vote()


## 광장이 보이지 않는가
func _is_square_unseen() -> bool:
	var at := _player.global_position
	return Place.is_indoors(at) or Wilds.holds(at) or not SquareRoute.has(at) and at.z < 2.0 or Homes.has(at) and at.x > 24.0


# ---------------------------------------------------------------- 축제
func _keep_feast() -> void:
	var wanted := Happenings.is_today("feast") or Happenings.is_on("feast")
	if fair == null:
		if wanted and _fetch(Fairground.needs()) and (_is_square_unseen() or Happenings.is_on("feast") or Day.part == 0 and Day.through() > PREPARE or Day.part in [1, 2]):
			_build_feast()
	elif not wanted and _is_square_unseen():
		feast.queue_free()
		fair.queue_free()
		feast = null
		fair = null


func _build_feast() -> void:
	for file in _files:
		ResourceLoader.load_threaded_get(file)
	_asked = false
	fair = Fairground.new()
	get_node("../Square").add_child(fair)
	feast = Feast.new()
	feast.fair = fair
	add_child(feast)


# ---------------------------------------------------------------- 고블린의 밤
func _keep_raid() -> void:
	var near := _player.global_position.z > -60.0 and not City.holds(_player.global_position)
	if raid == null:
		if Happenings.is_on("raid") or Happenings.is_today("raid") and Day.part in [1, 2] and near:
			if _fetch(Raid.needs()):
				_asked = false
				raid = Raid.new()
				add_child(raid)
	elif Happenings.is_on("raid") or Happenings.is_today("raid"):
		if not raid.began and Raid.is_time() and near and not _player.wounds.fallen:
			raid.begin()
		elif raid.began and not near:           # 싸움을 두고 멀리 떠났다
			raid.pass_by()
	elif Day.part >= 3:
		raid.queue_free()
		raid = null


# ---------------------------------------------------------------- 큰비
func _keep_flood() -> void:
	var today := Happenings.kind == "flood" and Happenings.day == Day.count
	var pour := today and (Day.part in [4, 5] or Day.part == 0 and Day.through() < 0.4)
	var gloom := Happenings.is_tomorrow("flood") and Day.part in [0, 1, 2, 3]
	var weather := "rain" if pour else "cloudy" if gloom else ""
	if weather != Weather.held:
		Weather.hold(weather)
	if flood == null:
		if today and (Happenings.stage == "over" or Day.part == 5) and Day.part != 3 and _fetch(Flood.needs()):
			_asked = false
			flood = Flood.new()
			add_child(flood)
	elif not today:
		flood.queue_free()
		flood = null


# ---------------------------------------------------------------- 깃발을 정하는 저녁
func _keep_vote() -> void:
	if banners == null and get_node_or_null("../Square") != null:
		banners = Banners.new()
		get_node("../Square").add_child(banners)
	if not is_instance_valid(vote):
		vote = null
		if Flags.stage == "open" and Flags.is_vote_evening() and not Happenings.is_on() and Village.wanted() == "":
			vote = Vote.new()
			add_child(vote)
	if vote != null and (not is_instance_valid(vote) or vote.is_queued_for_deletion()):
		vote = null


## 플레이어가 잠들면 벌어지던 일은 자는 사이에 끝난다
func _on_slept() -> void:
	if raid != null and raid.began:
		raid.pass_by()
	if flood != null and flood.began:
		flood.pass_by()
	if is_instance_valid(vote) and not vote.ended:
		vote._show(Flags.settle(""), false)


## 쓸 파일을 뒤에서 읽는다. 다 읽었으면 참
func _fetch(files: PackedStringArray) -> bool:
	if not _asked or _files != files:
		_files = files
		_asked = true
		for file in files:
			ResourceLoader.load_threaded_request(file)
		return false
	for file in files:
		if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true
