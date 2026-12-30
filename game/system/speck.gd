class_name Speck
extends RefCounted
## 먼지, 불티, 반딧불이처럼 떠다니는 알갱이의 모양. 가장자리가 부드럽고, 눈앞을 스치면 옅어진다.

static var _dot: GradientTexture2D
static var _cloud: ImageTexture
static var _haze: ShaderMaterial


static func mesh(size: float) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _soft_dot()
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 0.2
	material.distance_fade_max_distance = 1.0
	var speck := QuadMesh.new()
	speck.size = Vector2(size, size)
	speck.material = material
	return speck


## 먼지구름 한 덩이. 큰 알갱이에 쓴다. 가장자리가 뭉게뭉게 흩어진다
static func puff(size: float) -> QuadMesh:
	if _cloud == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var far := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var thick := clampf((1.0 - far) * 1.25 + noise.get_noise_2d(x, y) * 0.85 - 0.18, 0.0, 1.0) * smoothstep(1.0, 0.75, far)
				image.set_pixel(x, y, Color(1, 1, 1, thick * thick * (3.0 - 2.0 * thick)))
		_cloud = ImageTexture.create_from_image(image)
		_haze = ShaderMaterial.new()
		_haze.shader = load("res://effects/puff.gdshader")
		_haze.set_shader_parameter("cloud", _cloud)
	var made := QuadMesh.new()
	made.size = Vector2(size, size)
	made.material = _haze
	return made


## 시간에 따른 진하기: [때, 진하기]의 목록
static func fade(points: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(points.map(func(p: Array) -> float: return p[0]))
	gradient.colors = PackedColorArray(points.map(func(p: Array) -> Color: return Color(1, 1, 1, p[1])))
	return gradient


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 32
		_dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.gradient = fade([[0.0, 1.0], [0.3, 0.9], [1.0, 0.0]])
	return _dot
