class_name EnvoyLand
extends Node3D
## 사신의 이야기에 따라 넓은 땅에 놓이는 것들: 불탄 짚가리와 흔적, 우물가 모임의 자리, 펠카의 약초 자리, 들판의 금, 다리를 지키는 흰 기사들.

const STONES := [Vector2(1201.2, -351), Vector2(1199.4, -268)]      ## 금이 지나는 두 끝
const APART := 3.6
const SHOP := {"village": [Vector2(861.6, -306.4), Vector2(858.0, -303.0)], "fair": [Vector2(1200.8, -254.2), Vector2(1199.8, -258.0)]}      ## 펠카가 자리를 펴는 곳과 손님이 오는 쪽
const KNIGHTS := [["city25", Vector2(1207.5, -250.0), Vector2(1190, -251)], ["city27", Vector2(1207.5, -258.4), Vector2(1190, -257)]]
const WHITE := Color(0.60, 0.58, 0.53)
const CLOTHS := [Vector2(1209.4, -248.6), Vector2(1209.4, -259.8)]
const TRACES := {"knot": Vector2(2.3, 1.1), "claw": Vector2(-1.9, 2.6), "tooth": Vector2(0.5, -2.7)}
const LOOKS := {"knot": "끈 살펴보기", "claw": "발자국 살펴보기", "tooth": "뼈 살펴보기"}

var _rick: Node3D
var _smoke: CPUParticles3D
var _lasting: Node3D             # 정해진 뒤에 놓이는 것
var _shop: Node3D
var _shape := ""
var _where := ""
var _wait := 0.0
var _moot: Spot


func _ready() -> void:
	name = "EnvoyLand"
	add_child(EnvoyCamp.new())
	Envoys.changed.connect(_dress)
	_dress.call_deferred()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	if Wilds.here == null:
		return
	if _smoke != null:
		_smoke.emitting = Day.count - Envoys.since < 2
	_open_shop()


func _dress() -> void:
	if Wilds.here == null or not is_inside_tree():
		return
	var burnt := Envoys.stage in ["fire", "siege", "moot"] or Envoys.stage == "done" and Day.count - Envoys.ended < 20 and not Envoys.clues.is_empty()
	if burnt and _rick == null:
		_burn()
	elif not burnt and _rick != null:
		_rick.queue_free()
		_rick = null
		_smoke = null
	if (Envoys.stage == "moot") != (_moot != null):
		if _moot != null:
			_moot.queue_free()
			_moot = null
		else:
			_moot = Spot.new(Wilds.on(Envoys.WELL.x, Envoys.WELL.y, 1.2), 6.5, func() -> String: return "모임에 서기" if Envoys.is_moot() and Moot.is_gathered() and not is_instance_valid(Moot.here) and not Village.locking else "")
			_moot.used.connect(Moot.start)
			add_child(_moot)
	if Envoys.end != _shape:
		_shape = Envoys.end
		if _lasting != null:
			_lasting.queue_free()
		_lasting = null
		match _shape:
			"apart": _draw_line()
			"away": _post_knights()


# ---------------------------------------------------------------- 불탄 짚가리

func _burn() -> void:
	WildPlaces.gather()
	_rick = Node3D.new()
	add_child(_rick)
	var at := Wilds.on(Envoys.RICK.x, Envoys.RICK.y)
	_rick.position = at
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	_rick.add_child(_ash(at))
	_rick.add_child(_heap(at))
	var black := HouseModel.material("camp_char", GoblinCamp.LOOKS.char[0], GoblinCamp.LOOKS.char[1])
	for i in 9:                      # 짚가리를 받치던 말뚝과 무너진 서까래가 숯이 되었다
		var log := MeshInstance3D.new()
		var stick := CylinderMesh.new()
		stick.height = dice.randf_range(0.7, 1.9)
		stick.bottom_radius = dice.randf_range(0.05, 0.075)
		stick.top_radius = stick.bottom_radius * dice.randf_range(0.35, 0.8)
		stick.radial_segments = 9
		log.mesh = stick
		log.material_override = black
		var a := i * 2.4
		var off := Vector2(cos(a), sin(a)) * dice.randf_range(0.2, 1.4)
		var stands := i < 3
		log.position = Wilds.on(at.x + off.x, at.z + off.y) - at + Vector3.UP * (stick.height * 0.42 if stands else 0.10 + 0.05 * (i % 3))
		log.rotation = Vector3(dice.randf_range(-0.2, 0.2), a, dice.randf_range(-0.25, 0.25)) if stands else Vector3(PI / 2 + dice.randf_range(-0.2, 0.2), a * 1.7, 0)
		_rick.add_child(log)
	_smoke = _make_smoke()
	_rick.add_child(_smoke)
	_smoke.position.y = 0.4
	for what: String in TRACES:
		var here: Vector2 = Envoys.RICK + TRACES[what]
		var spot := Spot.new(Wilds.on(here.x, here.y, 0.25) - at, 2.4, func() -> String: return LOOKS[what] if what not in Envoys.clues and Envoys.stage == "fire" else "")
		spot.used.connect(Envoys.find_clue.bind(what))
		_rick.add_child(spot)
		_rick.add_child(_trace(what, Wilds.on(here.x, here.y) - at))


## 까맣게 탄 땅. 가장자리로 갈수록 성긴 재가 된다
func _ash(at: Vector3) -> MeshInstance3D:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var turns := 40
	for j in rings + 1:
		for i in turns + 1:
			var a := i * TAU / turns
			var r := 3.7 * j / rings * (1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.09 * sin(a * 7.0))
			var x := cos(a) * r
			var z := sin(a) * r
			made.set_uv(Vector2(x, z) * 0.45)
			made.set_color(Color(1, 1, 1, 1.0 - float(j) / rings))
			made.set_normal(Vector3.UP)
			made.add_vertex(Vector3(x, Wilds.height(at.x + x, at.z + z) - at.y + 0.025 + 0.20 * pow(1.0 - float(j) / rings, 2.0), z))
	for j in rings:
		for i in turns:
			var k := j * (turns + 1) + i
			for v: int in [k, k + 1, k + turns + 1, k + 1, k + turns + 2, k + turns + 1]:
				made.add_index(v)
	made.generate_normals()
	made.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = made.commit()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://envoys/ash.gdshader")
	paint.set_shader_parameter("mud", load(GoblinCamp.LOOKS.ash[0] + ".webp"))
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 160.0
	return node


## 반쯤 타다 남은 짚더미. 한쪽은 숯이고 한쪽은 아직 누렇다
func _heap(at: Vector3) -> MeshInstance3D:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough := FastNoiseLite.new()
	rough.seed = 9
	rough.frequency = 1.1
	var rings := 16
	var turns := 44
	for j in rings + 1:
		for i in turns + 1:
			var a := (i % turns) * TAU / turns
			var t := float(j) / rings
			var r := 1.55 * t * (1.0 + 0.18 * sin(a * 2.0 + 0.6) + 0.05 * sin(a * 9.0))
			var x := cos(a) * r - 0.3
			var z := sin(a) * r + 0.2
			var up := 0.72 * (1.0 - t * t * t) * (0.75 + 0.35 * cos(a - 0.7)) + rough.get_noise_2d(x * 2.2, z * 2.2) * 0.22 * (1.0 - t) + rough.get_noise_2d(x * 9.0, z * 9.0) * 0.10 * (1.0 - t)
			made.set_uv(Vector2(i * 6.0 / turns, t * 1.6))
			made.set_color(Color(smoothstep(-0.2, 1.1, cos(a - 0.7) * t + rough.get_noise_2d(x * 3.0, z * 3.0) * 0.8), 1, 1, 1))
			made.add_vertex(Vector3(x, Wilds.height(at.x + x, at.z + z) - at.y + maxf(up, 0.0) - 0.02 * t, z))
	for j in rings:
		for i in turns:
			var k := j * (turns + 1) + i
			for v: int in [k, k + 1, k + turns + 1, k + 1, k + turns + 2, k + turns + 1]:
				made.add_index(v)
	made.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = made.commit()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://envoys/heap.gdshader")
	paint.set_shader_parameter("mud", load("res://lower/textures/straw.webp"))
	node.material_override = paint
	node.visibility_range_end = 200.0
	return node


## 매듭진 끈, 진흙의 발자국, 뼈
func _trace(what: String, at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	match what:
		"knot":
			var rope := MeshInstance3D.new()
			rope.mesh = _cord()
			rope.material_override = Banners.wood(Vector3(0.1, 0.02, 0.02), 2.0)
			rope.material_override.set_shader_parameter("hue", Vector3(0.23, 0.13, 0.055))
			root.add_child(rope)
			rope.position.y = 0.05
		"claw":
			for k in 4:
				var print_mark := Decal.new()
				print_mark.texture_albedo = _claw_print()
				print_mark.size = Vector3(0.24, 0.5, 0.36)
				print_mark.position = Vector3(0.16 * (1 if k % 2 else -1), 0.0, -0.62 * k + 0.5)
				print_mark.rotation.y = 0.12 * (1 if k % 2 else -1)
				print_mark.cull_mask = 1
				print_mark.distance_fade_enabled = true
				print_mark.distance_fade_begin = 14.0
				root.add_child(print_mark)
			root.rotation.y = 1.1
		"tooth":
			WildPlaces.gather()
			if WildPlaces.pieces.has("bones"):
				for stuff: String in WildPlaces.pieces.bones:
					var bone := MeshInstance3D.new()
					bone.mesh = WildPlaces.pieces.bones[stuff]
					bone.material_override = WildPlaces.look(stuff)
					bone.scale = Vector3.ONE * 0.22
					root.add_child(bone)
	return root


## 왼쪽으로 감긴 매듭 하나와 늘어진 두 끝
func _cord() -> ArrayMesh:
	var line := Curve3D.new()
	line.add_point(Vector3(-0.42, 0, 0.12))
	line.add_point(Vector3(-0.22, 0.01, -0.02))
	for i in 15:
		var a := -i * TAU / 7.0
		line.add_point(Vector3(-0.09 + i * 0.012 + cos(a) * 0.02, 0.035 + cos(a) * 0.035, sin(a) * 0.045))
	line.add_point(Vector3(0.20, 0.01, 0.05))
	line.add_point(Vector3(0.40, 0, -0.10))
	line.add_point(Vector3(0.50, 0, 0.06))
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(0)
	var long := line.get_baked_length()
	var steps := 90
	for i in steps + 1:
		var t := line.sample_baked_with_rotation(long * i / steps, true)
		for k in 8:
			var a := k * TAU / 7.0
			made.set_uv(Vector2(k / 7.0 * 0.1, long * i / steps))
			made.add_vertex(t.origin + (t.basis.x * cos(a) + t.basis.y * sin(a)) * 0.017)
	for i in steps:
		for k in 7:
			var n := i * 8 + k
			for v: int in [n, n + 8, n + 1, n + 1, n + 8, n + 9]:
				made.add_index(v)
	made.generate_normals()
	return made.commit()


static var _print_mark: ImageTexture

## 발톱 넷이 깊게 찍힌 맨발 자국
static func _claw_print() -> ImageTexture:
	if _print_mark != null:
		return _print_mark
	var paper := Image.create(64, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 64:
			var p := Vector2(x - 32, y - 48) / 48.0
			var deep := smoothstep(1.0, 0.6, (p - Vector2(0, 0.42)).length() / 0.26)
			deep = maxf(deep, smoothstep(1.0, 0.6, ((p - Vector2(0, 0.02)) / Vector2(0.30, 0.34)).length()))
			for i in 4:
				var root := Vector2(-0.27 + i * 0.18, -0.36 - 0.10 * (1.0 - absf(i - 1.5) / 1.5))
				deep = maxf(deep, smoothstep(1.0, 0.5, ((p - root) / Vector2(0.075, 0.13)).length()))
				deep = maxf(deep, smoothstep(1.0, 0.3, ((p - root - Vector2(0, -0.24)) / Vector2(0.030, 0.15)).length()) * 1.0)
			paper.set_pixel(x, y, Color(0.035, 0.026, 0.018, deep * 0.82))
	paper.generate_mipmaps()
	_print_mark = ImageTexture.create_from_image(paper)
	return _print_mark


func _make_smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.amount = 26
	smoke.lifetime = 9.0
	smoke.preprocess = 9.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 1.0
	smoke.direction = Vector3(0.25, 1, 0.05)
	smoke.spread = 9.0
	smoke.gravity = Vector3(0.10, 0.02, 0.0)
	smoke.initial_velocity_min = 0.9
	smoke.initial_velocity_max = 1.5
	smoke.angle_max = 360.0
	smoke.scale_amount_min = 1.1
	smoke.scale_amount_max = 1.9
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 2.6))
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.20, 0.19, 0.18, 0.0))
	fade.add_point(0.12, Color(0.16, 0.155, 0.15, 0.55))
	fade.set_color(fade.get_point_count() - 1, Color(0.45, 0.45, 0.46, 0.0))
	smoke.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(1.2, 1.2)
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = _puff()
	puff.material = paint
	smoke.mesh = puff
	smoke.visibility_range_end = 420.0
	return smoke


static func _puff() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	var paper := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var r := Vector2(x - 47.5, y - 47.5).length() / 47.5
			var thick := clampf(1.0 - r, 0.0, 1.0)
			thick = smoothstep(0.0, 0.75, thick) * clampf(0.62 + noise.get_noise_2d(x, y) * 1.1, 0.0, 1.0)
			paper.set_pixel(x, y, Color(1, 1, 1, thick))
	paper.generate_mipmaps()
	return ImageTexture.create_from_image(paper)


# ---------------------------------------------------------------- 펠카의 자리

func _open_shop() -> void:
	var now := "village" if Envoys.is_so("village") else "fair" if Envoys.is_fair() else ""
	if Day.PARTS[Day.part][0] not in ["morning", "day"]:
		now = ""
	if now == _where:
		return
	_where = now
	if _shop != null:
		_shop.queue_free()
		_shop = null
	if now == "":
		return
	WildPlaces.gather()
	_shop = Node3D.new()
	add_child(_shop)
	var at: Vector2 = SHOP[now][0]
	var way: Vector2 = SHOP[now][1] - at
	_shop.position = Wilds.on(at.x, at.y)
	_shop.rotation.y = atan2(way.x, way.y)
	_lay_cloth()
	for one: Array in [["basket", Vector3(-0.70, 0, -0.22), 0.3, "thyme"], ["basket", Vector3(-0.14, 0, -0.30), 1.4, "chanterelle"], ["basket", Vector3(0.42, 0, -0.22), 2.2, "thyme"], ["crate", Vector3(1.02, 0, -0.34), 0.2, ""]]:
		var box := _sunlit(Kit.piece(one[0], "loads"))
		box.position = one[1] + Vector3(0, 0.03, 0)
		box.rotation.y = one[2]
		_shop.add_child(box)
		for k in (9 if one[3] else 0):       # 바구니마다 수북이 담는다
			var a := k * 2.4
			var r := 0.13 * sqrt(k / 9.0)
			var sprig := _sunlit(Kit.food(one[3]))
			sprig.position = one[1] + Vector3(cos(a) * r, 0.20 - r * 0.3, sin(a) * r)
			sprig.rotation = Vector3(0.5 * sin(a), a, 0.5 * cos(a))
			sprig.scale = Vector3.ONE * (1.5 if one[3] == "thyme" else 1.2)
			_shop.add_child(sprig)
	for i in 14:                     # 천 위에 줄지어 놓은 약초 다발과 버섯
		var kind: String = ["bolete", "thyme", "chanterelle", "thyme", "berry", "thyme", "bolete"][i % 7]
		var one := _sunlit(Kit.food(kind))
		one.position = Vector3(-0.90 + (i % 7) * 0.30, 0.05, 0.22 + 0.24 * (i / 7))
		one.rotation.y = i * 1.9
		one.scale = Vector3.ONE * (1.7 if kind == "thyme" else 1.15)
		_shop.add_child(one)


## 부엌에서 쓰는 모형을 햇빛 아래의 재질로 바꾼다
func _sunlit(root: Node3D) -> Node3D:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 45.0
		for i in mesh.mesh.get_surface_count():
			var stuff: String = mesh.mesh.surface_get_material(i).resource_name
			if stuff.begins_with("w") and Kit.SURFACES.has(stuff):
				mesh.set_surface_override_material(i, HouseModel.material("envoy_" + stuff, Kit.SURFACES[stuff][0], {tint = Color(0.82, 0.72, 0.56)}))
	return root


## 바닥에 편 무늬 천
func _lay_cloth() -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := Vector2i(22, 14)
	var size := Vector2(2.3, 1.35)
	for j in many.y + 1:
		for i in many.x + 1:
			var uv := Vector2(float(i) / many.x, float(j) / many.y)
			var at := Vector3((uv.x - 0.5) * size.x, 0, (uv.y - 0.5) * size.y)
			var there := _shop.global_transform * at
			at.y = Wilds.height(there.x, there.z) - _shop.position.y + 0.03 + 0.012 * sin(at.x * 9.0 + at.z * 4.0) + 0.008 * sin(at.z * 13.0)
			made.set_uv(uv * size)
			made.add_vertex(at)
	for j in many.y:
		for i in many.x:
			var k := j * (many.x + 1) + i
			for v: int in [k, k + 1, k + many.x + 1, k + 1, k + many.x + 2, k + many.x + 1]:
				made.add_index(v)
	made.generate_normals()
	made.generate_tangents()
	var cloth := MeshInstance3D.new()
	cloth.mesh = made.commit()
	cloth.material_override = HouseModel.material("envoy_cloth", GoblinCamp.INN + "wool", {tint = Color(0.36, 0.115, 0.075), normal_depth = 1.2})
	cloth.visibility_range_end = 60.0
	_shop.add_child(cloth)


# ---------------------------------------------------------------- 들판의 금

## 도르그가 놓은 낮은 돌. 아이도 넘을 만큼 낮다
func _draw_line() -> void:
	WildPlaces.gather()
	_lasting = Node3D.new()
	add_child(_lasting)
	var way: Vector2 = STONES[1] - STONES[0]
	var many := int(way.length() / APART)
	var kinds := ["menhir_a", "menhir_b", "menhir_c"]
	var body := StaticBody3D.new()
	_lasting.add_child(body)
	for i in many + 1:
		var at: Vector2 = STONES[0] + way * i / many
		var spot := Wilds.on(at.x, at.y)
		if Wilds.depth(spot) > 0.0:
			continue
		var kind: String = kinds[(i * 7) % 3]
		var size := 0.24 + 0.03 * ((i * 5) % 3)
		for stuff: String in WildPlaces.pieces[kind]:
			var stone := MeshInstance3D.new()
			stone.mesh = WildPlaces.pieces[kind][stuff]
			stone.material_override = WildPlaces.look(stuff)
			stone.transform = Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * size), spot - Vector3.UP * 0.05)
			stone.visibility_range_end = 220.0
			_lasting.add_child(stone)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.45, 0.7, 0.45)
		shape.shape = box
		shape.position = spot + Vector3.UP * 0.25
		body.add_child(shape)


# ---------------------------------------------------------------- 다리를 지키는 기사들

func _post_knights() -> void:
	_lasting = Node3D.new()
	add_child(_lasting)
	for one: Array in KNIGHTS:
		var guard := Sentry.new(one[0], Wilds.on(one[1].x, one[1].y), Wilds.on(one[2].x, one[2].y))
		guard.coat = WHITE
		_lasting.add_child(guard)
	for at: Vector2 in CLOTHS:
		var post := MeshInstance3D.new()
		var wood := CylinderMesh.new()
		wood.top_radius = 0.045
		wood.bottom_radius = 0.06
		wood.height = 4.4
		post.mesh = wood
		post.material_override = Banners.wood(Vector3(0.1, 4.4, 0.1), at.y)
		post.position = Wilds.on(at.x, at.y, 2.1)
		_lasting.add_child(post)
		var cloth := Banners.hang("white", 0.9, 2.4)
		cloth.position = Wilds.on(at.x - 0.08, at.y, 4.15)
		cloth.rotation.y = -PI / 2
		_lasting.add_child(cloth)
