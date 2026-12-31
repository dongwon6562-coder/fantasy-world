extends SceneTree
## 아무 데나 가서 아무 단추나 누르고 아무 말이나 고르며 숨은 고장을 찾는다. SCRIPT ERROR, BAD(추락), OVER(글씨와 단추가 겹침), OUT(화면 밖의 단추)을 적는다.
## 사용: RICH=1 XDG_DATA_HOME=<빈 폴더> godot --headless --fixed-fps 30 --path game -s ../tools/monkey.gd -- <씨앗> <초>   (RICH=1이면 활, 마법, 동료, 큰 사건까지)
func _initialize():
	var a=OS.get_cmdline_user_args(); seed(int(a[0])*101+7)
	var sc=load("res://alley/alley.tscn").instantiate(); root.add_child(sc); current_scene=sc; var pl=sc.get_node("Player"); var day=root.get_node("Day")
	root.size=Vector2i(844,390); root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP; for i in 20: await process_frame
	root.get_node("Purse").coins=60 if root.has_node("Purse") else 0

	var rich=OS.has_environment("RICH")
	if rich:
		root.get_node("Purse").coins=400; root.get_node("Requests").joined=true; var M=root.get_node("Magic")
		for k in ["knows_wind","knows_ice","knows_heal"]: M.set(k,true)
		var G=root.get_node("Gear")
		for t in get_nodes_in_group("talkers"):
			var w=t.get("who"); 
			for g in t.get_groups(): root.get_node("Bonds").points[String(g)]=40.0
		for i in 3: G.gain({"hide":4,"fang":4,"pelt":4,"horn":3} if false else {"pelt":4,"antler":2,"scrap":5,"leather":5,"fang":3,"blue":2})
		G.receive("ash",1); G.wear("ash"); G.arrows=20; G.receive("sword",1)
		for w in ["spear","lance","great","tomb","dirk","sliver","rime"]: G.receive(w,randi()%3)
		G.wear(["sword","spear","lance","great","tomb","dirk","sliver"].pick_random())
		var K=root.get_node("Skill")
		for a2 in K.skill: K.skill[a2]=[0.0,10.0,30.0,60.0,100.0].pick_random()
		var H=root.get_node("Hearts"); H.befriend_all(); H.since=0
		for w in H.ARCS: if randf()<.5: H.arcs[w]={step=randi()%6,day=-1}
		if randf()<.6:
			H.love=H.AGES.keys().pick_random(); H.walks[H.love]={times=randi()%3,day=-1,slow=false}; H.date={who=H.love,day=day.count}
			load("res://house/house.gd").mine.recall({mine=true,stones=6,done=["floor","frame","roof","bed"],walls=["wall","door","window","wall","wall","window","wall","wall","wall","window","wall","wall","window","wall"]}); H.home=randf()<.6
		root.get_node("Requests").call_deferred("notify_property_list_changed")
	var ov={}
	var log=[]; var t0=Time.get_ticks_msec(); var n=0
	while Time.get_ticks_msec()-t0<int(a[1])*1000:
		n+=1; var r=randf(); var what=""
		while current_scene==null or not current_scene.has_node("Player") or not current_scene.get_node("Player").is_inside_tree(): await process_frame
		sc=current_scene; pl=sc.get_node("Player")
		if r<.18:
			var ts=get_nodes_in_group("talkers").filter(func(t): return t.owner is Node3D and t.owner.visible)
			if ts:
				var t=ts.pick_random(); pl.global_position=t.owner.global_position+Vector3(randf_range(-1,1),.15,1.1); what="사람 "+str(t.owner.name)
		elif r<.30:
			var sp=root.find_children("*","Node3D",true,false).filter(func(x): return x is Spot and x.is_visible_in_tree() and x.label.is_valid() and x.label.call()!="")
			if sp:
				var s=sp.pick_random(); pl.global_position=s.global_position+Vector3(.4,.2,.4); what="자리 "+str(s.label.call())
		elif r<.72:
			var bs=root.find_children("*","BaseButton",true,false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not (b is Button and (b.text.begins_with("FPS") or b.text.begins_with("처음부터"))))
			if bs:
				var b=bs.pick_random(); what="단추 "+(b.text if b is Button else "")+" "+str(b.name); await tap(b)
		elif r<.86: pl._set_stick(Vector2.from_angle(randf()*TAU)); pl.rotation.y=randf()*TAU; what="걷기"
		elif r<.90: day.skip_to(day.PARTS[randi()%6][0],randf()*.8); what="때 "+str(day.part)
		elif r<.92: root.get_node("Weather").set_kind(["clear","rain","mist","drizzle","cloudy"].pick_random(),60.0); what="날씨"
		elif r<.94 : day.count+=1; what="다음 날"
		else: what="기다림"; for i in 40: await process_frame
		if rich and randf()<.012 and true:
			var ev=["feast","raid","flood"].pick_random(); what+=" 사건 "+ev; root.get_node("Happenings").call_up(ev)
		if rich and randf()<.02:
			var cp=sc.get_node_or_null("Company"); if cp and cp.who=="": cp.join(["konrad","luka","isolde"].pick_random(),true); what+=" 동료"
		if rich and randf()<.06:
			pl.global_position=[Vector3(-12,12,-212),Vector3(-160,60,-66),Vector3(0,-19.8,-138),Vector3(23,3,-119),Vector3(-15,12,-190),Vector3(-222,76,-117.5),Vector3(-245,63,-91),Vector3(-268,48,-55),Vector3(-206,78,-116),Vector3(222,14,104),Vector3(300,25,-122),Vector3(330,9,104),Vector3(482,31,-160),Vector3(512,33,56),Vector3(384,7,108),Vector3(95,7,41),Vector3(400,9,12),Vector3(817,3,638),Vector3(1506,40,730),Vector3(1932,46,944),Vector3(330,30,962),Vector3(1306,52,1122),Vector3(1836,18,560),Vector3(392,30,560),Vector3(1722,40,1131),Vector3(1001,4,630),Vector3(460,57,-1112),Vector3(1622,88,-1156),Vector3(292,68,-1332),Vector3(645,0,-1562),Vector3(1950,0,-1440),Vector3(872,0,-1722),Vector3(1114,0,-1196)].pick_random()
			if pl.global_position.z<-900.0: pl.global_position.y=load("res://wilds/wilds.gd").height(pl.global_position.x,pl.global_position.z)+.4
			what+=" 먼 곳"
		if rich and randf()<.03: var g2=["sword","spear","lance","great","tomb","dirk","sliver"].pick_random(); root.get_node("Gear").wear(g2); what+=" 무기 "+g2
		if rich and randf()<(.35 if OS.has_environment("TUSK") else .05):           # 이끼엄니: 의뢰를 맡고, 깨우고, 주저앉히고, 등에 올린다
			var tk=sc.find_child("Tusker",true,false); var rq=root.get_node("Requests")
			if tk.state=="away": rq.taken["tusker"]={since=day.count,got=0,ready=false}; rq.changed.emit()
			if tk.state!="away" and pl.perch==null and not pl.riding.is_on():
				pl.global_position=tk.global_position+Vector3([-4.0,4.0].pick_random(),1.0,2.0); what+=" 이끼엄니 "+tk.state
				for i in 12: await process_frame
				if is_instance_valid(tk) and tk._body!=null and tk.state!="dead" and tk.state!="ridden":
					if not tk.is_hunting(): tk._rouse()
					elif randf()<.6: tk._kneel_down(); tk._time=1.0; pl.blade.draw(); tk._mount()
		if rich and randf()<(.5 if OS.has_environment("ROAD") else .06):           # 길 위의 일, 쉼터, 숨은 곳, 나그네
			var F=load("res://roads/road_folk.gd").here
			if F!=null and F.is_inside_tree() and not root.get_node("Village").locking and pl.perch==null and not pl.riding.is_on() and load("res://wilds/indoors.gd").now()=="":
				var q=randf(); var line=F.line().lines["king"]; var k=randi_range(60,line.size()-60)
				if q<.25: pl.global_position=load("res://roads/hidden.gd").place(load("res://roads/hidden.gd").PLACES.keys().pick_random()).origin+Vector3(randf_range(-2,2),1.2,randf_range(-2,2)); what+=" 숨은 곳"
				elif q<.45: pl.global_position=load("res://roads/road_camps.gd").place(load("res://roads/road_camps.gd").CAMPS[randi()%4])*Vector3(randf_range(-1,1),.6,2.6); what+=" 쉼터"
				elif q<.6 and F.is_open_for_business() and F.walkers.size()>0: var w3=F.walkers.pick_random(); pl.global_position=Vector3(w3.at.x+1.2,F.ways.ground(w3.at)+.3,w3.at.y); what+=" 나그네 곁"
				elif q<.75 or not F.is_open_for_business(): pl.global_position=Vector3(line[k].x,F.ways.ground(line[k])+.3,line[k].y); what+=" 큰길"
				elif F.events.kind=="":
					var kd=["cart","wounded","purse","ambush","toll"].pick_random(); var at2=line[k]; pl.global_position=Vector3(line[k-9].x,F.ways.ground(line[k-9])+.3,line[k-9].y); F.events.begin(kd,["king",k]); what+=" 길의 일 "+kd
				else: var h2=F.player_at(); if F.events._one!=null: pl.global_position=Vector3(F.events._one.at.x+1.0,F.ways.ground(F.events._one.at)+.3,F.events._one.at.y); what+=" 길의 사람 "+F.events.kind
		if what: print("> ",what," [",Time.get_ticks_msec()/100,"]")
		if n%3==0: over(ov,what)
		for i in randi_range(4,24): await process_frame
		if what.begins_with("사람"):
			for i in 50: await process_frame
		if not is_instance_valid(pl) or not pl.is_inside_tree(): continue
		if not pl.global_position.is_finite() or pl.global_position.y<-45: print("BAD 추락 ",what," ",pl.global_position); pl.global_position=Vector3(0,.3,12)
		if n%12==0:
			for q in root.find_children("*","Button",true,false):
				if q.is_visible_in_tree() and q.text in ["닫기","또 봐요.","그만두기"]: q.pressed.emit(); break
	print("END ",n); quit()

func shown(c):
	var a=1.0; var x=c
	while x is CanvasItem: a*=x.modulate.a*(x.self_modulate.a if x==c else 1.0); x=x.get_parent()
	return a>.25
func over(seen,what):
	var all=[]
	for c in root.find_children("*","Control",true,false):
		if not c.is_visible_in_tree() or not shown(c) or c.get_canvas_layer_node() and c.get_canvas_layer_node().is_in_group("bag_menu"): continue
		if c is Label and c.text.strip_edges()!="" or c is RichTextLabel and c.get_parsed_text()!="" or c is Button and c.text!="" :
			var r=c.get_global_rect()
			if c is Label:
				var fo=c.get_theme_font("font"); var fs=c.get_theme_font_size("font_size"); var w=0.0
				for l in c.text.split("\n"): w=maxf(w,fo.get_string_size(l,0,-1,fs).x)
				w=minf(w,r.size.x)
				if c.horizontal_alignment==1: r.position.x+=(r.size.x-w)/2
				elif c.horizontal_alignment==2: r.position.x+=r.size.x-w
				r.size.x=w
			var p=c.get_parent(); var inside=true
			while p:
				if p is Control and (p.clip_contents or p is ScrollContainer): r=r.intersection(p.get_global_rect())
				p=p.get_parent()
			if r.size.x<4 or r.size.y<4: continue
			var L=c.get_canvas_layer_node(); all.append([c,r,L])
	var walls=[]
	for c in root.find_children("*","Control",true,false):
		if c.is_visible_in_tree() and c.mouse_filter==0 and c.get_global_rect().get_area()>250000 and shown(c): walls.append([lay(c),c])
	all=all.filter(func(A): return not walls.any(func(w): return w[0]>lay(A[0]) and not w[1].is_ancestor_of(A[0])))
	for i in all.size():
		for j in range(i+1,all.size()):
			var A=all[i]; var B=all[j]
			if A[0].is_ancestor_of(B[0]) or B[0].is_ancestor_of(A[0]): continue
			var x=A[1].intersection(B[1]); var s=minf(A[1].get_area(),B[1].get_area())
			if x.get_area()>s*.2:
				var k=tag(A[0])+" × "+tag(B[0])
				if not seen.has(k) and not k.begins_with("fps") and not "× fps" in k: seen[k]=1; print("OVER ",k," ",A[1]," ",B[1]," 뒤 ",what)
	for A in all:
		if A[0] is Button and (A[1].position.x<-2 or A[1].end.x>846 or A[1].position.y<-2 or A[1].end.y>392):
			var k="밖 "+tag(A[0])
			if not seen.has(k): seen[k]=1; print("OUT ",k," ",A[1])
func tag(c):
	var s=c; var h=""
	while s and h=="": 
		if s.get_script(): h=s.get_script().resource_path.get_file()
		s=s.get_parent()
	return h+":"+(c.get_parsed_text() if c is RichTextLabel else c.text).replace("\n"," ").left(18)

func lay(c): 
	var L=c.get_canvas_layer_node(); return (L.layer if L else 0)*100000+(c.get_index() if false else 0)+order(c)
func order(c):
	var x=c; var top=c
	while x and not (x is CanvasLayer): top=x; x=x.get_parent()
	return top.get_index()
func tap(b):
	var at=root.get_final_transform()*(b.get_global_rect().get_center())
	for down in [true,false]:
		var e=InputEventScreenTouch.new(); e.index=0; e.pressed=down; e.position=at; Input.parse_input_event(e); await process_frame; await process_frame
