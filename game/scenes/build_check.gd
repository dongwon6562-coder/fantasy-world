extends Node3D
## 빌드와 TestFlight 업로드가 되는지 확인하는 임시 장면.
## 실제 게임 장면이 들어오면 지운다.

var _ball: MeshInstance3D
var _label: Label
var _touches := 0


func _ready() -> void:
	_add_world()
	_add_label()


func _process(_delta: float) -> void:
	_ball.position.y = 1.0 + absf(sin(Time.get_ticks_msec() * 0.003))
	_label.text = "%s\n버전 %s\n렌더러 %s\n%d FPS\n터치 %d번" % [
		ProjectSettings.get_setting("application/config/name"),
		ProjectSettings.get_setting("application/config/version"),
		RenderingServer.get_current_rendering_method(),
		Engine.get_frames_per_second(),
		_touches,
	]


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_touches += 1


func _add_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("4aa3ee")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.5, 6)
	camera.rotation_degrees.x = -15
	add_child(camera)

	_ball = _add_mesh(SphereMesh.new(), Color("ff9cc0"))
	var ground := PlaneMesh.new()
	ground.size = Vector2(20, 20)
	_add_mesh(ground, Color("86cf55"))


func _add_mesh(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance


func _add_label() -> void:
	_label = Label.new()
	_label.position = Vector2(24, 72)
	_label.add_theme_font_size_override("font_size", 24)
	add_child(_label)
