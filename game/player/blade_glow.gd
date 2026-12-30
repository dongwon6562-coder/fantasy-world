class_name BladeGlow
extends Node3D
## 칼에 붙는 것들: 휘두른 자리에 남는 빛줄기, 칼날을 감싸는 불길, 칼에 실은 바람, 날에 앉은 서리. 칼과 함께 카메라에 붙어 있다.

const ARM_LAYER := 4
const LAST := 0.13               ## 빛줄기가 남아 있는 시간
const BETWEEN := 5               ## 한 장 사이를 이만큼 나누어 잇는다
const TONGUES := 9
const FIRE_COLOR := Color(1.0, 0.46, 0.14)
const WIND_COLOR := Color(0.45, 0.95, 0.88)
const ICE_COLOR := Color(0.55, 0.80, 1.0)

var fire := 0.0                  ## 불이 붙은 정도 0~1
var wind := 0.0                  ## 바람이 실린 정도 0~1
var ice := 0.0                   ## 서리가 앉은 정도 0~1
var art := 0.0                   ## 기술을 펼치는 정도 0~1
var hilt := 0.16                 ## 손에서 날이 시작되는 곳까지
var tip := 0.80                  ## 손에서 칼끝까지. 든 칼에 따라 다르다

var _sword: Node3D
var _marks: Array = []           # 지나간 자리: [손잡이 쪽, 칼끝, 지난 시간]
var _trail := MeshInstance3D.new()
var _mesh := ImmediateMesh.new()
var _paint := ShaderMaterial.new()
var _tongues: Array[MeshInstance3D] = []
var _flame := ShaderMaterial.new()
var _sheath := MeshInstance3D.new()  # 칼날을 감싸고 흐르는 불이나 바람
var _flow := ShaderMaterial.new()
var _lamp := OmniLight3D.new()       # 둘레를 비추는 빛
var _hand_lamp := OmniLight3D.new()  # 손과 칼을 비추는 빛
var _sparks := CPUParticles3D.new()
var _time := 0.0
var _art := 0.0


func setup(sword: Node3D) -> void:
	_sword = sword


func _ready() -> void:
	_paint.shader = load("res://player/blade_trail.gdshader")
	_trail.mesh = _mesh
	_trail.material_override = _paint
	_trail.layers = ARM_LAYER
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	add_child(_trail)
	_flame.shader = load("res://bakery/shaders/flame.gdshader")
	_flame.set_shader_parameter("speed", 2.1)
	_flame.set_shader_parameter("strength", 1.7)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.34, 0)
	for i in TONGUES:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = _flame
		tongue.layers = ARM_LAYER
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongue.visible = false
		add_child(tongue)
		_tongues.append(tongue)
	var strip := QuadMesh.new()
	_flow.shader = load("res://player/blade_sheath.gdshader")
	_sheath.mesh = strip
	_sheath.material_override = _flow
	_sheath.layers = ARM_LAYER
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheath)
	_lamp.omni_range = 8.0
	_lamp.omni_attenuation = 1.2
	_lamp.light_cull_mask = 0xFFFFF & ~ARM_LAYER
	_hand_lamp.omni_range = 1.6
	_hand_lamp.light_cull_mask = ARM_LAYER
	_sparks.emitting = false
	_sparks.amount = 26
	_sparks.lifetime = 0.55
	_sparks.local_coords = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparks.gravity = Vector3(0, 1.1, 0)
	_sparks.spread = 180.0
	_sparks.initial_velocity_max = 0.35
	_sparks.scale_amount_min = 0.4
	_sparks.color = Color(1.0, 0.45, 0.12)
	_sparks.color_ramp = Speck.fade([[0.0, 0.9], [0.5, 0.6], [1.0, 0.0]])
	_sparks.mesh = Speck.mesh(0.007)
	_sparks.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for part: Node3D in [_lamp, _hand_lamp, _sparks]:
		add_child(part)
	for part: Node3D in [_lamp, _hand_lamp]:
		part.visible = false


## 칼이 before에서 now로 옮겨 갔다. 휘두르는 동안에만 부른다
func sweep(path: Array[Transform3D]) -> void:
	for at in path:
		_marks.push_front([at * Vector3(0, 0, -hilt), at * Vector3(0, 0, -tip), 0.0])


func _process(delta: float) -> void:
	_time += delta
	_art = move_toward(_art, art, delta * 7.0)
	for mark: Array in _marks:
		mark[2] += delta
	while not _marks.is_empty() and _marks[-1][2] > LAST:
		_marks.pop_back()
	_draw_trail()
	var burning := fire > 0.01 and _sword.visible
	for i in TONGUES:
		var tongue := _tongues[i]
		tongue.visible = burning
		if burning:
			var t := (i + 0.5) / TONGUES
			tongue.position = _sword.transform * Vector3(0, 0, -lerpf(hilt + 0.03, tip, t))
			tongue.scale = Vector3(0.11, 0.15 + 0.05 * sin(_time * 9.0 + i * 2.1), 0.10) * lerpf(0.75, 1.1, sin(t * PI)) * smoothstep(0.0, 0.4, fire)
	_sheath.visible = (burning or wind > 0.01 or ice > 0.01) and _sword.visible
	if _sheath.visible:              # 늘 눈을 보고 선다
		var middle := _sword.transform * Vector3(0, 0, -(hilt + tip) * 0.5)
		var up := -_sword.transform.basis.z.normalized()
		var side := up.cross(-middle).normalized()
		_sheath.transform = Transform3D(Basis(side * (0.13 if burning else 0.16), up * (tip - hilt + 0.06), side.cross(up)), middle)
		_flow.set_shader_parameter("fire", fire)
		_flow.set_shader_parameter("wind", wind)
		_flow.set_shader_parameter("ice", ice)
	var glow := maxf(maxf(fire, wind * 0.4), ice * 0.45) * float(_sword.visible)
	for lamp: OmniLight3D in [_lamp, _hand_lamp]:
		lamp.visible = glow > 0.01
		lamp.position = _sword.transform * Vector3(0, 0, -0.5)
		lamp.light_color = FIRE_COLOR if fire > 0.01 else ICE_COLOR if ice > 0.01 else WIND_COLOR
	var flicker := 0.85 + 0.22 * sin(_time * 21.0) * sin(_time * 12.3)
	_lamp.light_energy = 1.7 * glow * flicker
	_hand_lamp.light_energy = lerpf(0.34, 0.10, Day.light) * glow * flicker
	_sparks.emitting = burning
	_sparks.emission_box_extents = Vector3(0.01, 0.01, (tip - hilt) * 0.5)
	_sparks.transform = _sword.transform * Transform3D(Basis(), Vector3(0, 0, -(hilt + tip) * 0.5))


func _draw_trail() -> void:
	_mesh.clear_surfaces()
	_trail.visible = _marks.size() > 2
	if not _trail.visible:
		return
	_paint.set_shader_parameter("fire", fire)
	_paint.set_shader_parameter("wind", wind)
	_paint.set_shader_parameter("art", _art)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	# 자국 사이를 둥글게 이어 준다. 빠른 칼은 한 화면 사이에 멀리 가서 그냥 이으면 각이 진다
	var last := _marks.size() - 1
	for i in last + 1:
		var a: Array = _marks[maxi(i - 1, 0)]
		var b: Array = _marks[i]
		var c: Array = _marks[mini(i + 1, last)]
		var d: Array = _marks[mini(i + 2, last)]
		var steps := clampi(int((b[1] as Vector3).distance_to(c[1]) / 0.10), 1, 8)
		for k in steps:
			var t := k / float(steps)
			var old := clampf(maxf(lerpf(b[2], c[2], t) / LAST, pow((i + t) / float(last), 3.0)), 0.0, 1.0)      # 꼬리 끝은 늘 옅다
			for side in 2:
				_mesh.surface_set_uv(Vector2(old, side))
				_mesh.surface_add_vertex((b[side] as Vector3).cubic_interpolate(c[side], a[side], d[side], t))
	_mesh.surface_end()
