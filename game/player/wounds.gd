class_name Wounds
extends CanvasLayer
## 플레이어의 다친 몸. 숫자로 보여 주지 않고 화면, 소리, 걸음으로 느끼게 한다.
## 쉬거나 먹으면 낫고, 쓰러지면 마지막으로 저절로 저장된 때로 돌아간다.

const HEAL_TIME := 260.0         ## 가만히 두면 다 낫는 데 걸리는 시간(게임 속 초)
const MEAL := 0.09               ## 한 입 먹을 때 낫는 만큼
const FAINT := 0.45              ## 이보다 다치면 심장 소리가 들린다
const WAKE := 0.75               ## 쓰러졌다 돌아왔을 때 적어도 이만큼은 성하다
const WAKING := {"dragonfly": "정신이 들었다. 잠자리들은 아직 못 위를 맴돌고 있다.", "wisp": "정신이 들었다. 푸른 불빛은 아직 멀리서 흔들리고 있다.", "mudman": "정신이 들었다. 진흙밭은 아직 평평하다.", "hydra": "정신이 들었다. 웅덩이에는 아직 거품 하나 없다.",
	"scarecrow": "정신이 들었다. 허수아비들은 아직 장대에 얌전히 매달려 있다.", "cockatrice": "정신이 들었다. 손가락이 움직인다. 아직 돌이 아니다.", "stoneknight": "정신이 들었다. 석상들은 아직 석상이다.", "blackrider": "정신이 들었다. 마당에서는 아직 바람 소리만 난다.",
	"drowned": "정신이 들었다. 강물은 아직 잔잔하다.", "croc": "정신이 들었다. 통나무 하나가 아직 물낯에 떠 있다.", "rockcrab": "정신이 들었다. 물가의 바위는 아직 바위인 척하고 있다.", "riverserpent": "정신이 들었다. 소용돌이는 아직 천천히 돌고 있다.",
	"bladebird": "정신이 들었다. 새 떼는 아직 풀숲에서 모이를 쪼고 있다.", "griffin": "정신이 들었다. 날개 그림자는 아직 둥지 위를 돌고 있다.", "hillgiant": "정신이 들었다. 거인은 아직 저 언덕에서 등을 긁고 있다.", "barrowgiant": "정신이 들었다. 널 위의 뼈는 아직 누워 있다.",
	"woodspider": "정신이 들었다. 나무 사이의 줄은 아직 조용하다.", "woodbear": "정신이 들었다. 곰은 아직 굴 앞에서 냄새를 맡고 있다.", "stump": "정신이 들었다. 그루터기들은 아직 잠들어 있다.", "spidermother": "정신이 들었다. 천장의 그림자는 아직 움직이지 않는다.", "wolf": "정신이 들었다. 늑대가 울기 전이다.", "rock": "정신이 들었다. 돌무더기가 깨어나기 전이다.", "goblin": "정신이 들었다. 고블린이 덤비기 전이다.", "troll": "정신이 들었다. 돌트롤에게 맞기 전이다.", "husk": "정신이 들었다. 갑옷이 움직이기 전이다.", "warden": "정신이 들었다. 홀의 갑옷은 아직 잠들어 있다.", "lance": "정신이 들었다. 바닥돌을 밟기 전이다.", "fall": "정신이 들었다. 발을 헛디디기 전이다.", "wyvern": "정신이 들었다. 비룡이 덮치기 전이다.", "gaunt": "정신이 들었다. 서리귀가 울기 전이다.", "tusker": "정신이 들었다. 이끼엄니는 아직 진흙탕에서 자고 있다.", "boar": "정신이 들었다. 멧돼지는 아직 땅을 파고 있다.", "toad": "정신이 들었다. 늪은 아직 고요하다.", "creeper": "정신이 들었다. 호수는 아직 조용하다.", "icicle": "정신이 들었다. 고드름은 아직 매달려 있다.",
	"bandit": "정신이 들었다. 소굴의 문은 아직 저 앞에 있다.", "pike": "정신이 들었다. 소굴의 문은 아직 저 앞에 있다.", "archer": "정신이 들었다. 소굴의 문은 아직 저 앞에 있다.", "risen": "정신이 들었다. 들은 아직 조용하다. 창들만 서 있다.", "ogre": "정신이 들었다. 오우거는 아직 뼈를 뜯고 있다.", "lancer": "정신이 들었다. 말발굽 소리는 아직 멀다.", "gatekeeper": "정신이 들었다. 성문은 아직 벽처럼 서 있다.", "chief": "정신이 들었다. 두목은 아직 의자에 앉아 있다."}
## 처음 맞았을 때, 많이 다쳤을 때 하는 말
const BLOWS := {
	"dragonfly": ["스치듯 물고 지나갔다. 팔에 줄이 그어졌다.", "귓가에서 날갯소리가 떠나지 않는다. 등을 보이면 안 된다."], "wisp": ["차가운 불이 몸을 뚫고 지나갔다.", "손끝에 감각이 없다. 등불이 켜진 데로 가야 한다."],
	"mudman": ["젖은 흙자루에 맞은 것 같다. 숨이 막힌다.", "입에서 흙 맛이 난다. 진흙밭 밖으로 나가야 한다."], "hydra": ["이빨이 갑옷째로 눌렀다 놓았다.", "머리가 몇인지 세어지지 않는다. 물가에서 물러나야 한다."],
	"scarecrow": ["녹슨 쇠스랑이 옆구리를 긁었다. 짚 냄새가 난다.", "다리에 힘이 풀린다. 등 뒤에 또 하나가 서 있는 것 같다."], "cockatrice": ["부리가 어깨를 찍었다. 맞은 자리가 차갑고 단단하다.", "손끝이 잿빛이다. 눈을 마주치면 안 된다."],
	"stoneknight": ["벽이 걸어와 부딪친 것 같다.", "팔이 올라가지 않는다. 저 돌칼 밖으로 물러나야 한다."], "blackrider": ["뜨겁다. 갑옷 속까지 불이 들어온 것 같다.", "눈앞이 붉다. 벽을 등지고 말을 끌어들여야 한다."],
	"drowned": ["얼음장 같은 손이 어깨를 긁었다. 물비린내가 난다.", "손발이 물먹은 것처럼 무겁다. 물가에서 멀어져야 한다."], "croc": ["팔뚝만 한 이빨이 박혔다 빠졌다.", "물 쪽으로 끌려가고 있다. 물에서 멀어져야 한다."],
	"rockcrab": ["집게가 뼈까지 눌렀다. 손끝이 저리다.", "옷이 찢기고 숨이 막힌다. 저 집게 앞에 서면 안 된다."], "riverserpent": ["강이 통째로 덮친 것 같다.", "귀에서 물소리가 멎지 않는다. 바위 뒤로 피해야 한다."],
	"bladebird": ["깃이 스친 자리가 면도날에 벤 것 같다.", "소매가 너덜너덜하다. 바위나 나무를 등져야 한다."], "griffin": ["갈고리 같은 앞발에 낚아채일 뻔했다. 어깨가 찢겼다.", "다리가 후들거린다. 둥지에서 물러나야 한다."],
	"hillgiant": ["집이 무너져 덮친 것 같다. 귀가 먹먹하다.", "한 번만 더 맞으면 못 일어난다. 저 다리 밑을 빠져나가야 한다."], "barrowgiant": ["산이 내려앉은 것 같다. 입안에서 흙 맛이 난다.", "눈앞이 푸르게 번진다. 기둥돌 뒤로 가야 한다."],
	"woodspider": ["송곳니가 손등에 박혔다. 살이 얼얼하다.", "다리가 굳는 것 같다. 나무를 등지고 서야 한다."], "woodbear": ["앞발에 맞아 몸이 돌아갔다. 소매가 찢겼다.", "숨을 쉬면 피 맛이 난다. 큰 나무 뒤로 물러나야 한다."],
	"stump": ["통나무에 맞은 것 같다. 이가 부딪쳤다.", "팔이 말을 듣지 않는다. 저 긴 팔 밖으로 나가야 한다."], "spidermother": ["창 같은 다리가 어깨를 꿰고 지나갔다.", "눈앞이 흐리다. 천장과 바닥의 그림자를 살펴야 한다."],
	"wolf": ["물렸다. 팔이 뜨겁다.", "피가 멎지 않는다. 더 물리면 위험하다."], "rock": ["숨이 턱 막힌다. 바위에 치인 것 같다.", "갈비뼈가 울린다. 한 번 더 받히면 못 일어난다."],
	"goblin": ["맞은 어깨가 화끈거린다.", "피가 눈으로 흘러든다. 물러서야 한다."], "troll": ["온몸이 울린다. 저걸 또 맞으면 안 된다.", "다리가 풀린다. 한 번만 더 맞으면 끝이다."],
	"husk": ["녹슨 날이 스쳤다. 뼛속까지 차갑다.", "손에 힘이 빠진다. 거리를 벌려야 한다."], "warden": ["쇳덩이에 치인 것 같다. 숨을 쉴 수가 없다.", "눈앞이 흐리다. 기둥 뒤로 숨어야 한다."],
	"wyvern": ["갈고리 같은 발톱이 어깨를 찢었다.", "피가 바람에 날린다. 바위 뒤로 피해야 한다."],
	"gaunt": ["얼음 같은 이빨이 팔에 박혔다.", "피 냄새를 맡고 더 몰려온다. 숨을 죽여야 한다."], "creeper": ["수레에 치인 것 같다. 갈비뼈가 울린다.", "한 번만 더 맞으면 못 일어난다. 기둥 뒤로 가야 한다."],
	"tusker": ["성문에 치인 것 같다. 숨이 쉬어지지 않는다.", "갈비뼈가 부러졌다. 큰 나무 뒤로 피해야 한다."],
	"boar": ["허벅지를 받혔다. 뼈까지 울린다.", "피가 신발로 흘러든다. 나무 뒤로 비켜야 한다."],
	"toad": ["썩은 물 냄새와 함께 온몸이 짓눌렸다.", "숨이 막힌다. 물에서 나가 단단한 땅에 서야 한다."],
	"icicle": ["떨어진 고드름에 어깨가 찢겼다.", "머리 위를 살펴야 한다. 또 떨어진다."],
	"bandit": ["칼끝이 어깨를 긁고 지나갔다.", "소매가 피로 젖었다. 문 쪽으로 물러서야 한다."], "pike": ["창끝이 옆구리를 스쳤다. 저건 멀리서도 닿는다.", "숨을 쉴 때마다 옆구리가 아프다. 거리를 벌려야 한다."],
	"archer": ["화살이 팔을 스쳤다. 어디서 쏘는 거지?", "또 맞으면 못 버틴다. 기둥이나 천막 뒤로 숨어야 한다."], "chief": ["대검에 치였다. 두 팔이 저리다.", "눈앞이 흐리다. 저 칼을 한 번 더 받으면 끝이다."],
	"risen": ["흙 묻은 날이 살을 파고들었다. 차갑다.", "눈앞의 불씨가 둘로 보인다. 말뚝 울 뒤로 물러나야 한다."], "ogre": ["나무에 깔린 것 같다. 갈비뼈가 운다.", "한 번만 더 맞으면 못 일어난다. 바위 뒤로 피해야 한다."],
	"lancer": ["창에 받혀 몸이 떴다. 숨이 돌아오지 않는다.", "말발굽 소리가 다시 온다. 옆으로 비켜야 한다."], "gatekeeper": ["성문에 치였다. 두 팔이 저리다.", "무릎이 꺾인다. 마당의 돌 뒤로 숨을 돌려야 한다."],
	"duel": ["칼등이 어깨를 때렸다. 저릿하다.", "숨이 차다. 다음 한 번이 셋째일지도 모른다."],
	"lance": ["벽에서 돌창이 튀어나왔다.", "또 찔렸다. 바닥을 잘 보고 걸어야 한다."],
}

static var _woke := ""           # 쓰러졌다가 돌아온 참이면 무엇에게 당했는가

const UNBENT := 300.0             ## 한 번 버틴 다음 다시 버틸 수 있을 때까지

var _unbent := -1.0
var health := 1.0
var fallen := false
var queasy := 0.0                ## 독버섯에 취한 정도

var _pain := 0.0                 # 방금 물린 아픔
var _side := 0.0                 # 다친 쪽
var _veil := ColorRect.new()
var _dark := ColorRect.new()
var _words: Label
var _heart := AudioStreamPlayer.new()
var _voice := AudioStreamPlayer.new()
var _beat := 0.0
var _pulse := 0.0
var _eased := true               # 다 나았다고 이미 말했다


func _ready() -> void:
	layer = 7
	for rect: ColorRect in [_veil, _dark]:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.visible = false
		add_child(rect)
	var material := ShaderMaterial.new()
	material.shader = load("res://player/wounds.gdshader")
	_veil.material = material
	_dark.color = Color(0, 0, 0, 0)
	_words = UiStyle.label(UiStyle.REGULAR, 20, UiStyle.INK)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.modulate.a = 0.0
	add_child(_words)
	_heart.stream = load("res://player/heartbeat.ogg")
	add_child(_heart)
	add_child(_voice)
	Memory.keep(self, "wounds")
	if _woke:
		var by := _woke
		_woke = ""
		health = maxf(health, WAKE)
		get_tree().call_group.call_deferred("notice", "tell", WAKING.get(_kin(by), WAKING.wolf))


func remember() -> Dictionary:
	return {health = health}


func recall(kept: Dictionary) -> void:
	health = clampf(kept.get("health", 1.0), 0.1, 1.0)
	_eased = health > 0.95


## 묻힌 병사는 직책이 달라도 같은 말을 한다
static func _kin(by: String) -> String:
	return "risen" if by.begins_with("risen") else by


func words() -> String:
	return "다친 데가 없다" if health > 0.95 else "조금 욱신거린다" if health > 0.7 else "여기저기 아프다" if health > 0.4 else "크게 다쳤다"


## 성한 정도에 따라 걸음이 느려진다
func pace() -> float:
	return lerpf(0.55, 1.0, smoothstep(0.1, 0.75, health))


func limp() -> float:
	return 1.0 - smoothstep(0.25, 0.85, health)


## foe는 때린 이. 방패로 막으면 덜 다치고, 때맞춰 쳐 내면 foe가 비틀거린다
func hurt(amount: float, from: Vector3, by := "wolf", foe: Node = null) -> void:
	var blade: Blade = get_parent().blade
	if fallen or blade.finishing or blade.arts.parries(from, foe) or get_parent().sidestep.evades(foe):
		return
	amount = get_parent().blade.take(amount, from, foe)
	if amount < 0.01:
		return
	Gear.rub("armor", amount * 0.10)
	if by != "guard":                 # 벌은 고른 세기와 상관없다
		amount *= Settings.harm()
	amount *= 1.0 - Gear.worth("armor", "ward", 0.0)
	amount *= (0.85 if Skill.on_path("warrior", 1) else 1.0) * (0.5 if Skill.has("unmoved") and get_parent().blade.is_swinging_great() else 1.0)
	amount *= Foe.taken(foe, by) / Skill.body() * blade.arts.armor() * (1.0 - Skill.gift("veil") * float(Magic.is_fresh()))
	blade.stung()
	if amount >= health and by != "guard" and Skill.gift("unbent") > 0.0 and Time.get_ticks_msec() * 0.001 > _unbent:
		_unbent = Time.get_ticks_msec() * 0.001 + UNBENT
		amount = maxf(health - 0.12, 0.0)
		health = maxf(health, 0.12)
		get_tree().call_group("notice", "tell", "무릎이 꺾였지만 버텼다.")
	if by == "duel":                  # 겨루기에서는 쓰러뜨리지 않는다
		amount = clampf(amount, 0.0, maxf(health - 0.18, 0.021))
	var first := health > 0.95
	health = maxf(health - amount, 0.0)
	_pain = 1.0
	_eased = false
	var player: Node3D = get_parent()
	var way: Vector3 = player.global_basis.inverse() * (from - player.global_position)
	_side = clampf(way.x, -1.0, 1.0)
	player.jolt(Vector3(0.16, 0.10 * _side, 0.14 * signf(_side + 0.001)), player.global_position - from)
	Input.vibrate_handheld(180)
	_say("gasp")
	if health <= 0.0 and by == "guard":   # 경비병은 죽이지 않고 가둔다
		fallen = true
		health = 0.3
		_say("collapse")
		get_parent().fall()
		Village.lock_up()
	elif health <= 0.0:
		Settings.falls += 1
		_collapse(by)
	elif by == "guard":
		get_tree().call_group("notice", "tell", "경비병에게 맞았다. 버티면 더 맞는다.")
	elif first:
		get_tree().call_group("notice", "tell", BLOWS[_kin(by)][0])
	elif health < FAINT:
		get_tree().call_group("notice", "tell", BLOWS[_kin(by)][1])


## 높은 데서 떨어졌다. 막거나 비킬 수 없다
func tumble(amount: float) -> void:
	if fallen or amount < 0.01:
		return
	health = maxf(health - amount, 0.0)
	_pain = 1.0
	_side = 0.0
	_eased = false
	get_parent().jolt(Vector3(0.22, 0, 0.16), Vector3.ZERO)
	Input.vibrate_handheld(260)
	_say("gasp")
	if health <= 0.0:
		_collapse("fall")
	else:
		get_tree().call_group("notice", "tell", "바위에 부딪히며 굴러떨어졌다.")


## 독버섯을 먹었다. 죽을 만큼은 아니지만 한동안 어지럽고 아프다
func sicken(amount: float) -> void:
	health = maxf(health - amount, minf(health, 0.18))
	_eased = false
	queasy = 1.0
	Input.vibrate_handheld(120)
	_say("gasp")
	get_tree().call_group("notice", "tell", "속이 뒤집힌다. 그 붉은 버섯 때문이다.")


func heal(amount: float) -> void:
	if not fallen:
		health = minf(health + amount, 1.0)


func _process(delta: float) -> void:
	_pain = move_toward(_pain, 0.0, delta * 0.8)
	queasy = move_toward(queasy, 0.0, delta / 75.0)
	if health < 1.0 and Skill.gift("mend") > 0.0:
		heal(delta * 0.004)
	if health < 1.0 and not fallen and not get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()):
		heal(delta * Day.hurry / HEAL_TIME * get_parent().hunger.mending())
	if health > 0.97 and not _eased:
		_eased = true
		get_tree().call_group("notice", "tell", "이제 아프지 않다.")
	_follow_heart(delta)
	var weak := 1.0 - smoothstep(0.15, 0.9, health)
	_veil.visible = weak > 0.01 or _pain > 0.01
	if _veil.visible:
		_veil.material.set_shader_parameter("weak", weak)
		_veil.material.set_shader_parameter("pain", _pain * _pain)
		_veil.material.set_shader_parameter("pulse", _pulse)
		_veil.material.set_shader_parameter("side", _side)


func _follow_heart(delta: float) -> void:
	_pulse = move_toward(_pulse, 0.0, delta * 2.2)
	if health > FAINT or fallen:
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = lerpf(0.62, 1.05, health / FAINT)
		_pulse = 1.0
		_heart.volume_db = lerpf(2.0, -9.0, health / FAINT)
		_heart.play()


func _collapse(by: String) -> void:
	fallen = true
	Memory.risky = true
	_say("collapse")
	get_parent().fall()
	_dark.visible = true
	var fade := create_tween()
	fade.tween_interval(0.7)
	fade.tween_property(_dark, "color:a", 1.0, 1.9)
	await fade.finished
	_words.text = "눈앞이 캄캄해졌다."
	var show_words := create_tween()
	show_words.tween_property(_words, "modulate:a", 1.0, 0.6)
	show_words.tween_interval(1.6)
	await show_words.finished
	_woke = by
	Memory.go_back()


func _say(sound: String) -> void:
	_voice.stream = load("res://player/%s.ogg" % sound)
	_voice.play()
