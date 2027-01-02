extends SceneTree
# 나라의 밑땅이 밟는 땅보다 높은 데를 찾는다
func _initialize():
	var sc = load("res://alley/alley.tscn").instantiate(); root.add_child(sc); current_scene = sc
	var C = null
	while C == null: await process_frame; C = root.find_child("Country", true, false)
	var pl = sc.get_node("Player"); pl.set_physics_process(false)
	var R = {"city": "-62,-306,72,-170,2,city", "wood": "-62,-170,72,-36,2,wood", "village": "-62,-36,72,66,1,village", "mount": "-442,-272,-54,152,5,mount"}[OS.get_environment("P")].split(","); var step = float(R[4]); var out = FileAccess.open("/tmp/bury_%s.csv" % R[5], FileAccess.WRITE)
	pl.global_position = Vector3((float(R[0]) + float(R[2])) / 2, 30, (float(R[1]) + float(R[3])) / 2)
	for i in 40: await physics_frame
	var sp = root.get_world_3d().direct_space_state; var n = 0
	var x = float(R[0])
	while x < float(R[2]):
		var z = float(R[1])
		while z < float(R[3]):
			var c = C._high(x, z); var skip: Array[RID] = []; var best = null; var who = ""
			for k in 12:
				var q = PhysicsRayQueryParameters3D.create(Vector3(x, c + 1.9, z), Vector3(x, c - 3.0, z)); q.exclude = skip
				var h = sp.intersect_ray(q)
				if h.is_empty(): break
				skip.append(h.rid)
				if h.normal.y > .6 and not C.is_ancestor_of(h.collider): best = h.position.y; who = String(h.collider.get_path()).right(60)
			if best != null and best < c - .04: out.store_line("%.0f,%.0f,%.2f,%.2f,%s" % [x, z, c, best, who]); n += 1
			z += step
		x += step
	print("ok   " if n == {"wood": 71, "mount": 7}.get(R[5], 0) else "FAIL ", "묻힌 점 ", n); print("DONE"); quit()
