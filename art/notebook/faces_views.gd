extends SceneTree
# 초상의 밑그림: 비스듬한 얼굴을 흰 바탕에
func wait(n): for i in n: await process_frame
func _initialize():
	var o = "/root/nb/port"; DirAccess.make_dir_recursive_absolute(o); var sc = Node3D.new(); root.add_child(sc); current_scene = sc
	RenderingServer.render_loop_enabled = false
	var env = WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = 1; env.environment.background_color = Color(1,1,1); env.environment.ambient_light_source = 2; env.environment.ambient_light_color = Color(.8,.8,.8); env.environment.ambient_light_energy = .35; env.environment.tonemap_mode = 0; sc.add_child(env)
	var sun = DirectionalLight3D.new(); sun.rotation = Vector3(-.75, .95, 0); sun.light_energy = 1.15; sc.add_child(sun)
	var fl = StaticBody3D.new(); var cs = CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); fl.add_child(cs); sc.add_child(fl)
	var pl = CharacterBody3D.new(); sc.add_child(pl); pl.add_to_group("player")
	var c = Camera3D.new(); sc.add_child(c); c.current = true
	root.get_node("FpsOverlay").visible = false; root.get_node("Quality").set_process(false)
	for l in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	await process_frame
	var x = 0.0
	for who in OS.get_environment("W").split(","):
		var head; var span = .30; var from = Vector3(.55, .02, 1.0); var made
		if who.begins_with("@"):
			who = who.substr(1); made = load("res://beasts/creature.gd").make(who, who); sc.add_child(made); made.global_position = Vector3(x, 0, 0); var b = made.body
			b.set_process(false); b.move(.1); await wait(3); await wait(1); head = b.spot("head") if who != "hen" else Vector3(x, .40, .11)
			span = {horse = .95, dog = .42, cat = .27, hen = .44, doe = .75, stag = 1.25}[who]
			from = {horse = Vector3(.95, .05, .75), hen = Vector3(1, .12, .45)}.get(who, Vector3(.75, .12, 1.0))
			head += {horse = Vector3(0, -.12, .08), dog = Vector3(0, -.04, .02), cat = Vector3(0, -.02, 0), hen = Vector3(0, -.05, -.05), doe = Vector3(0, -.10, 0), stag = Vector3(0, .12, 0)}[who]
		else:
			var own = "res://people/%s.tscn" % who; made = load(own if ResourceLoader.exists(own) else "res://people/resident.tscn").instantiate()
			if not ResourceLoader.exists(own): made.who = who
			for k in ["Errand", "Talk"]: if made.has_node(k): made.get_node(k).process_mode = 4
			sc.add_child(made); made.global_position = Vector3(x, 0, 0); pl.position = Vector3(x + .5, 0, 2.0)
			for i in 900:
				await process_frame
				made.visible = true; made.global_position = Vector3(x, 0, 0)      # 도시 사람은 도시 밖에서 숨는다
				if not "_parts" in made or not made._parts.is_empty(): break
			var b = made.get_node("Body"); b.asleep = false; if "walk" in b and b.walk: b.walk.stand_at(Vector3(x, 0, 0), 0.0)
			await wait(16); head = b.eye_position() + Vector3(0, -.035, -.02)
		for n in made.find_children("*", "GeometryInstance3D", true, false): if n.visibility_range_begin > 0.0: n.visible = false
		for n in made.find_children("*", "Node3D", true, false): if is_instance_valid(n) and n.get_script() and n.get_script().resource_path.ends_with("spot.gd"): n.free()
		var fov = 16.0; c.fov = fov; c.position = head + from.normalized() * span / (2 * tan(deg_to_rad(fov) / 2)); c.look_at(head)
		RenderingServer.render_loop_enabled = true; await wait(4); RenderingServer.force_draw(); root.get_texture().get_image().save_png(o + "/%s.png" % who); RenderingServer.render_loop_enabled = false
		made.queue_free(); x += 6.0; await wait(2)
	quit()
