extends SceneTree
# 지도의 밑그림: 비스듬히 내려다본 마을을 종류, 방향, 깊이로 그린다. CITY=1이면 큰 도시를 찍는다. OUT은 그림을 둘 폴더
const X0 := -64.0; const X1 := 72.0; const Z0 := -138.0; const Z1 := 41.0; const PITCH := 52.0; const PX := 18.0
const KIND := {"cobble": 1, "tile": 2, "tileflat": 2, "thatch": 2, "shingle": 2, "plaster": 3, "timber": 4, "plank": 4, "stone": 5, "stone2": 5, "rock": 5, "leafcard": 6, "land": 7, "glass": 8, "iron": 4}
var KINDS := KIND
const SH := "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled; uniform int mode; uniform float kind; varying vec3 n; varying vec3 w; void vertex(){ n = normalize((MODEL_MATRIX*vec4(NORMAL,0)).xyz); w=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; } void fragment(){ vec3 o = mode==0 ? vec3(kind/16.0, fract((w.y+20.0)*0.1), floor((w.y+20.0)*0.1)/16.0) : normalize(cross(dFdy(w),dFdx(w)))*0.5+0.5; ALBEDO = pow(o, vec3(2.2)); }"
func _initialize():
	var t = load("res://alley/alley.tscn").instantiate(); root.add_child(t); current_scene = t
	var city := OS.get_environment("CITY") != ""
	if city:
		t.get_node("Player").set_physics_process(false); t.get_node("Player").global_position = Vector3(-10, 2, -190)
		while t.get_node("City").crowd == null: await process_frame
		KINDS = KIND.merged({"roofing": 2, "roof": 2, "front": 3, "pane": 8, "pool": 8, "street": 1, "linen": 9, "sail": 9}, true)
	for i in 60: await process_frame
	paused = true
	for l in t.find_children("*", "CanvasLayer", true, false): l.visible = false
	var sh = Shader.new(); sh.code = SH; var mats = {}; var seen = {}
	for n in t.find_children("*", "GeometryInstance3D", true, false):
		var p = str(t.get_path_to(n)); var nm = String(n.name).get_slice("__", 0); var k = 0
		var top = p.get_slice("/", 0)
		if top in ["Static", "Nature", "Square", "Lower", "Ruin", "Guild", "Animals", "Forest"] and not city or city and top == "City" and ("/Static/" in p or "/Nature/" in p or not "Town" in p):
			k = KINDS.get(nm, 0)
			if n is MultiMeshInstance3D: k = 0
			elif k == 0 and ("bark" in nm or "branches" in nm or "grass" in nm or "plant" in nm or "needle" in nm): k = 0
			elif k == 0 and n is MeshInstance3D and (n.get_active_material(0) is ShaderMaterial) and n.get_active_material(0).shader.resource_path.get_file() in ["surface.gdshader", "arms.gdshader"]: k = 9
			if top == "Animals" and n is MeshInstance3D: k = 4 if not p.contains("Skeleton") else 0
			if top == "Ruin" and n is MeshInstance3D: k = 5
			if "far_" in String(n.name) and not city: k = 0
		if n is Label3D or k == 0: n.visible = false; continue
		seen[nm + ":" + str(k)] = true
		var q = n
		while q != null and q != t:
			if q is Node3D: q.visible = true
			q = q.get_parent()
		n.visibility_range_begin = 0; n.visibility_range_end = 0
		if not mats.has(k): mats[k] = ShaderMaterial.new(); mats[k].shader = sh; mats[k].set_shader_parameter("kind", float(k))
		n.material_override = mats[k]; n.material_overlay = null
	print(seen.keys())
	var vp = SubViewport.new(); vp.world_3d = root.world_3d; root.add_child(vp)
	var tilt = deg_to_rad(PITCH); var w = X1 - X0; var h = 135.0 if city else (Z1 - Z0) * sin(tilt) + 12.0
	print("크기 ", w, " ", h)
	vp.msaa_3d = Viewport.MSAA_DISABLED; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var c = Camera3D.new(); vp.add_child(c); c.environment = env; c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.near = 1; c.far = 700; c.rotation.x = -tilt
	# 조각으로 나누어 찍는다
	var N = 3; var pw = int(w * PX / N); var ph = int(h * PX / N); vp.size = Vector2i(pw, ph); c.keep_aspect = Camera3D.KEEP_HEIGHT; c.size = h / N; c.current = true
	var mid = Vector3((X0 + X1) * .5, 0, -231.36 if city else (Z0 + Z1) * .5)
	for mode in 2:
		for m in mats.values(): m.set_shader_parameter("mode", mode)
		var all = Image.create(pw * N, ph * N, false, Image.FORMAT_RGB8)
		for i in N:
			for j in N:
				c.global_position = mid + c.global_basis.x * ((i + .5) / N - .5) * w - c.global_basis.y * ((j + .5) / N - .5) * h + c.global_basis.y * 0.0 + c.global_basis.z * 300
				for f in 3: await process_frame
				RenderingServer.force_draw(); var im = vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); all.blit_rect(im, Rect2i(0, 0, pw, ph), Vector2i(i * pw, j * ph))
		all.save_png(OS.get_environment("OUT") + "/m%d.png" % mode)
	quit()
