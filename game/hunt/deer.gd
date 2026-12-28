class_name Deer
extends RefCounted
## 숲에 사는 야생 사슴 한 마리. 가까이 있을 때만 몸(Creature)을 꺼내고, 멀리서는 자리와 발자국만 옮긴다.

const WALK := 1.0
const RUN := 8.5
const VITAL := 0.15              ## 가슴 가운데에서 이 안에 맞으면 깊은 상처다
const BLEED := 0.012            ## 1초에 흘리는 피

var id := ""
var kind := "doe"
var at := Vector3.ZERO
var yaw := 0.0
var herd: Herd
var band := 0                    ## 어느 무리인가
var path: Array[Vector3] = []
var fast := 0.0                  ## 가는 빠르기 0 걷기 ~ 1 뛰기
var hurt := 0.0                  ## 상처 0~1. 1이면 죽는다
var bleeding := 0.0              ## 피가 나는 정도
var dying := -1.0                ## 이만큼 더 뛰다 쓰러진다
var dead := false
var fled := 0.0                  ## 다친 채로 온 거리
var resting := false             ## 다쳐서 누웠다
var body: Creature
var arrows: Array[Shaft] = []    ## 몸에 박힌 화살

var _strode := 0.0
var _dripped := 0.0
var _side := 1.0


func is_hurt() -> bool:
	return hurt > 0.0 and not dead


## 지금 낼 수 있는 빠르기
func speed() -> float:
	return lerpf(WALK, RUN, fast) * (lerpf(1.0, 0.34, hurt) if dying < 0.0 else 0.95)


func go(to: Array[Vector3], quick: float) -> void:
	path = to.duplicate()
	fast = quick
	resting = false
	if body != null:
		body.go(path.duplicate(), 0.0)
		body._fast = speed()


func stop() -> void:
	path.clear()
	if body != null:
		body.stay("stand", 1.0)


## 가던 길을 몸 없이 따라간다
func drift(delta: float) -> void:
	if path.is_empty():
		return
	var left := speed() * delta
	while left > 0.0 and not path.is_empty():
		var gap := path[0] - at
		gap.y = 0.0
		var step := minf(left, gap.length())
		if gap.length() > 0.01:
			yaw = atan2(gap.x, gap.z)
			at += gap.normalized() * step
		left -= step
		tread(step, 0.0)
		if gap.length() - step < 0.05:
			path.pop_front()


## 몸이 간 만큼 자국을 남긴다
func follow() -> void:
	var was := at
	at = body.global_position
	yaw = body.heading()
	tread(Vector2(at.x - was.x, at.z - was.z).length(), 0.0)
	path = body._path.duplicate()


func tread(gone: float, ago: float) -> void:
	if gone <= 0.0:
		return
	_strode += gone
	_dripped += gone
	var running := fast > 0.4 and hurt < 0.5
	if _strode > (2.3 if running else 0.50):
		_strode = 0.0
		var front := Vector3(sin(yaw), 0, cos(yaw))
		var right := Vector3(-front.z, 0, front.x)
		if running:                  # 네 발이 한데 모여 깊이 찍힌다
			for i in 4:
				herd.tracks.leave(Tracks.PRINT, at + front * (0.34 * i - 0.5 + randf() * 0.06) + right * (0.11 if i % 2 else -0.10), yaw + randf_range(-0.15, 0.15), self, 1.12, ago)
		else:
			_side = -_side
			herd.tracks.leave(Tracks.PRINT, at + right * 0.105 * _side, yaw + randf_range(-0.12, 0.12) + 0.08 * _side, self, 0.92, ago)
			if randf() < 0.4:        # 뒷발은 거의 앞발 자리를 밟는다
				herd.tracks.leave(Tracks.PRINT, at - front * 0.09 + right * 0.10 * _side, yaw + randf_range(-0.12, 0.12) + 0.08 * _side, self, 0.75, ago)
	if bleeding > 0.0 and _dripped > lerpf(2.4, 0.8, bleeding):
		_dripped = 0.0
		herd.tracks.leave(Tracks.BLOOD, at + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), yaw, self, 1.0, ago)


## 화살이 지나간 자리와 몸이 닿았는가: [맞은 곳, 깊은 정도]. 아니면 빈 목록
func touched(from: Vector3, to: Vector3) -> Array:
	if body == null or not body.visible or dead:
		return []
	var tall: float = body.body.size
	var girth: float = body.TRAITS[kind].girth
	var chest: Vector3 = body.body.spot("chest") - Vector3(0, 0.13 * tall, 0)
	var back: Vector3 = body.body.spot("root") - Vector3(0, 0.10 * tall, 0)
	var neck: Vector3 = body.body.spot("neck_2")
	var head: Vector3 = body.body.spot("head") + body.global_basis.z * 0.08
	var best := []
	for part: Array in [[chest, back, girth * 0.92, 0.60], [body.body.spot("neck_1"), neck, 0.12, 1.05], [neck, head, 0.11, 1.25]]:
		var pair := Geometry3D.get_closest_points_between_segments(from, to, part[0], part[1])
		if pair[0].distance_to(pair[1]) < part[2]:
			var deep: float = part[3]
			if part[2] > 0.15 and pair[1].distance_to(chest) < VITAL * 1.6 and pair[0].distance_to(pair[1]) < VITAL:
				deep = 1.15          # 심장과 허파가 있는 곳
			if best.is_empty() or deep > best[1]:
				best = [pair[0], deep]
	return best


## 맞았다. 깊으면 얼마 못 가 쓰러지고, 얕으면 피를 흘리며 달아난다
func wound(much: float) -> void:
	hurt = minf(hurt + much, 1.0)
	bleeding = clampf(maxf(bleeding, much), 0.25, 1.0)
	if hurt >= 1.0 and dying < 0.0:
		dying = 0.15 if much > 1.35 else randf_range(1.6, 3.2)


## 넘어져 옆으로 눕는다
func drop() -> void:
	dead = true
	path.clear()
	if body == null:
		return
	body.stay("stand", 9999.0)
	body.plan = Callable()
	body.held = true
	if body.solid != null:
		body.solid.process_mode = Node.PROCESS_MODE_DISABLED
		body.solid.get_child(0).disabled = true
	var four: FourBody = body.body
	var side := 1.0 if randf() < 0.5 else -1.0
	four.slump = side
	var tall: float = four._rest.chest.y * four.size * 0.80
	var fall := body.create_tween()
	fall.tween_method(func(t: float) -> void:
		four.fallen = t
		var lean := smoothstep(0.12, 0.95, t) * 1.50 * side
		four.rotation.z = lean
		four.position = Vector3(sin(lean) * tall, absf(sin(lean)) * body.TRAITS[kind].girth * 0.90 - 0.02, 0), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		herd.thud(body.global_position)
		for i in 3:
			herd.tracks.leave(Tracks.BLOOD, at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), randf() * TAU, self, 1.0))


## 그 자리에 몸을 꺼낸다
func show(plan: Callable) -> void:
	body = Creature.make(kind, id)
	herd.add_child(body)
	body.put(at, yaw)
	body.plan = plan
	body.sure = true
	body.body.stepped.connect(func(_where: Vector3) -> void:
		if body != null and body._speed > 4.0:
			herd.hoof(body.global_position))
	if not path.is_empty():
		body.go(path.duplicate(), 0.0)
		body._fast = speed()


func hide() -> void:
	if body != null:
		body.queue_free()
		body = null
