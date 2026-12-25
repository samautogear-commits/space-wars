class_name Qa extends Node
# Tests.  SpaceWars.exe -- --qa=<scene>.  They never catch the mouse and write only into the folder that APPDATA points to.
var fails := 0
func _ready() -> void:
	await get_tree().process_frame
	if not has_method("t_" + G.qa):
		print("FAIL no scene ", G.qa)
		get_tree().quit(1)
		return
	await call("t_" + G.qa)
	print("QA DONE ", G.qa, " fails ", fails)
	get_tree().quit(1 if fails else 0)
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("PASS " if ok else "FAIL ", what)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(OS.get_environment("SHOTS"))
	im.save_jpg(OS.get_environment("SHOTS") + "/" + n + ".jpg", 0.9)
	print("SHOT ", n)
func stage() -> Camera3D:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.20, 0.23, 0.28)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.environment.ambient_light_energy = 0.55
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.glow_enabled = true
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-38, 150, 0)
	l.light_energy = 1.7
	l.shadow_enabled = true
	add_child(l)
	var f := Geo.new()
	f.set_mat(G.DECK, Color.WHITE, 0, 3)
	f.box(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	add_child(Kit.inst(f.mesh(), G.mat("surf")))
	var c := Camera3D.new()
	c.fov = 40
	add_child(c)
	c.current = true
	return c
func t_men() -> void:
	var c := stage()
	var L := [["assault", "lancer"], ["heavy", "thunder"], ["officer", "argent"], ["specialist", "longwatch"]]
	var rs := []
	for i in 8:
		var r := Rig.new()
		add_child(r)
		var side := i / 4
		r.build({"side": side, "cls": L[i % 4][0]})
		var o := Kit.outfit(L[i % 4][1], side)
		r.arm(o[0], o[1])
		r.position = Vector3((i - 3.5) * 1.05, 0, 0)
		r.rotation.y = PI - 0.25
		rs.append(r)
	c.look_at_from_position(Vector3(0, 1.5, 8.2), Vector3(0, 0.95, 0))
	for i in 40:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("men_a")
	c.look_at_from_position(Vector3(-2.6, 1.55, 2.6), Vector3(-2.6, 1.15, 0))
	rs[0].aim = 1.0
	rs[2].aim = 1.0
	rs[1].vel = Vector3(0, 0, -5)
	for i in 30:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("men_b")
	c.look_at_from_position(Vector3(2.6, 1.55, 2.6), Vector3(2.6, 1.15, 0))
	for r: Rig in rs.slice(4): r.crouch = 1.0 if r == rs[5] else 0.0
	rs[7].sprint = 1.0
	rs[7].vel = Vector3(0, 0, -7)
	for i in 30:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("men_c")
func t_heroes() -> void:
	var c := stage()
	var ks: Array = Data.HEROES.keys()
	var rs := []
	for i in 12:
		var r := Rig.new()
		add_child(r)
		var h: Dictionary = Data.HEROES[ks[i]]
		r.build({"side": h.side, "hero": ks[i]})
		var o := Kit.outfit(h.wp, h.side, ks[i])
		r.arm(o[0], o[1])
		r.position = Vector3((i % 6 - 2.5) * 1.2, 0, -30.0 * (i / 6))
		r.rotation.y = PI - 0.2
		rs.append(r)
	for p in 2:
		c.look_at_from_position(Vector3(0, 1.5, 7.4 - 30 * p), Vector3(0, 1.0, -30 * p))
		for i in 40:
			for r: Rig in rs: r.tick(0.016)
			await get_tree().process_frame
		await shot("heroes_%d" % p)
	for i: int in [0, 1, 2, 3, 5, 7, 10, 11]:
		var r: Rig = rs[i]
		var z := r.position + Vector3(-0.15, 1.62 * r.S, 0)
		c.fov = 20
		c.look_at_from_position(z + Vector3(-0.05, 0.05, 1.6), z)
		await wait(0.1)
		await shot("face_%d" % i)
	c.fov = 40
	c.look_at_from_position(Vector3(0, 1.5, 7), Vector3(0, 0.8, 0))
	for i in 6: rs[i].play(["cut0", "cut1", "cut2", "stab", "throw", "push"][i], 0.8)
	for i in 26:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("strike")
	for r: Rig in rs: r.die(Vector3(randf_range(-3, 3), 3, -5), 0.0, true)
	for i in 20:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("fall_a")
	for i in 90:
		for r: Rig in rs: r.tick(0.016)
		await get_tree().process_frame
	await shot("fall_b")
func fight(m: String, mode: String, n := 0, extra := {}) -> Battle:
	var b := Battle.new()
	add_child(b)
	b.hud = Hud.new()
	b.add_child(b.hud)
	var c := {"map": m, "mode": mode, "side": 0, "size": n if n else Data.MODES[mode].size, "mission": -1}
	c.merge(extra, true)
	var t0 := Time.get_ticks_msec()
	await b.start(c)
	print("INFO loaded %s in %d ms, cells %d covers %d" % [m, Time.get_ticks_msec() - t0, Array(b.map.walk).count(1), b.map.covers.size()])
	return b
func t_first() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var b := await fight("frost", "supremacy", 20)
	b.pilot.free = true
	b.cam.look_at_from_position(Vector3(40, 45, 120), Vector3(0, 0, 20))
	await wait(4)
	await shot("frost_a")
	b.cam.look_at_from_position(Vector3(-10, 14, 118), Vector3(0, 2, 60))
	await wait(1)
	await shot("frost_b")
	b.pilot.free = false
	b.me.wait_t = 0
	print("INFO deploy ", b.rules.deploy(b.me, "assault", 0))
	await wait(1.5)
	await shot("me_a")
	b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8}
	await wait(6)
	var t0 := Time.get_ticks_usec()
	var f0 := Engine.get_process_frames()
	var pr0 := Battle.prof.duplicate()
	await wait(4)
	var pr := []
	for q: String in Battle.prof: pr.append("%s %.2f" % [q, (Battle.prof[q] - pr0.get(q, 0)) * 0.001 / (Engine.get_process_frames() - f0)])
	print("INFO per frame ", pr, " bolts ", b.bolts.size(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objs ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	print("INFO fps %.1f gpu %.1f cpu %.1f ms script %.1f" % [(Engine.get_process_frames() - f0) * 1e6 / (Time.get_ticks_usec() - t0), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), Performance.get_monitor(Performance.TIME_PROCESS) * 1000])
	b.pilot.auto = {"btn": 3}
	await wait(1)
	await shot("me_b")
	var k := 0
	for m in b.men: k += m.kills
	check(k > 0, "people fall: %d" % k)
	print("INFO posts ", b.rules.posts.map(func(o: Dictionary) -> int: return o.own), " score ", b.rules.score)
func tour(l: Array) -> void:  # every place from above and from the ground
	for m: String in l:
		var b := await fight(m, "stars" if m == "space" else "supremacy" if m not in ["cruiser"] else "tdm", 12, {"watch": true})
		b.pilot.free = true
		b.hud.hide_ = true
		var v: Array = {"cruiser": [Vector3(3, 3.2, 14), Vector3(0, 1.5, 0), Vector3(-50, 3, 8), Vector3(-66, 1.5, -4)], "yard": [Vector3(70, 60, 120), Vector3(0, 0, 0), Vector3(6, 3, 44), Vector3(0, 4, 0)], "space": [Vector3(60, 60, 620), Vector3(0, 0, 780), Vector3(-90, 50, -500), Vector3(40, 0, -780)]}.get(m, [Vector3(60, 48, 112), Vector3(0, 0, 0), Vector3(14, 3.5, 26), Vector3(-4, 3.5, 0)])
		if not b.map.inside:
			for i: int in [2]: v[i].y += b.map.gy(v[i].x, v[i].z)
		await wait(3.0)
		b.cam.look_at_from_position(v[0], v[1])
		await wait(0.8)
		await shot(m + "_1")
		b.cam.look_at_from_position(v[2], v[3])
		await wait(0.8)
		await shot(m + "_2")
		b.queue_free()
		await wait(0.2)
func t_tour1() -> void: await tour(["jungle", "desert", "lava"])
func t_tour2() -> void: await tour(["city", "coast", "temple"])
func t_tour3() -> void: await tour(["cruiser", "yard", "space"])
func t_edge() -> void:
	var b := await fight("desert", "tdm", 1, {"watch": true})
	b.pilot.free = true
	b.hud.hide_ = true
	b.cam.look_at_from_position(Vector3(60, 48, 112), Vector3.ZERO)
	await wait(1)
	var e := b.map.env
	for k: String in ["post", "ssao", "ssr", "vol", "shadow"]:
		match k:
			"post": b.cam.compositor = null
			"ssao": e.ssao_enabled = false
			"ssr": e.ssr_enabled = false
			"vol": e.volumetric_fog_enabled = false
			"shadow": b.map.sun.shadow_enabled = false
		await wait(0.4)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image().get_region(Rect2i(200, 560, 500, 160))
		im.save_png(OS.get_environment("SHOTS") + "/edge_" + k + ".png")
	b.pilot.free = true
	b.cam.look_at_from_position(b.map.on(0, 8, 1.7), b.map.on(0, -5, 1.2))
	for i in 5: b.fx.put("glow", b.map.on(-4 + i * 2, 0, 1), Vector3.ZERO, [0.1, 0.25, 0.5, 1.0, 2.0][i], Color(0.25, 0.75, 1))
	b.fx.hit(b.map.on(1, 4, 1), Vector3.UP, Color(1, 0.3, 0.1))
	b.fx.boom(b.map.on(-6, -8, 0.5), 5.0)
	await wait(0.12)
	await shot("bits")
func t_menu() -> void:
	var m := Menu.new()
	add_child(m)
	await wait(1.5)
	await shot("menu_home")
	for q: Array in [["play", m.play], ["camp", m.camp], ["multi", m.multi], ["deeds", m.deeds], ["opts", m.opts], ["gear", m.gear]]:
		m.open_(q[1], m.home)
		await wait(0.7)
		await shot("menu_" + q[0])
		check(m.page != null and m.page.get_child_count() > 0, "page " + q[0])
	for k: String in ["sela", "halcyon", "strider", "fighter"]:
		m.who = k
		m._gear()
		await wait(0.9)
		await shot("gear_" + k)
	m.back()
func t_deploy() -> void:
	G.main.battle({"map": "city", "mode": "supremacy", "side": 0, "size": 12})
	await wait(0.6)
	await shot("loading")
	while G.main.load_ != null or G.b == null or not G.b.ready_: await get_tree().process_frame
	await wait(3)
	check(G.b.hud.deploy.visible, "deploy screen open")
	await shot("deploy")
	G.b.me.wait_t = 0
	G.b.hud.deploy.deploy()
	await wait(1.0)
	check(not G.b.me.dead, "player in the battle")
	check(not G.b.hud.deploy.visible, "deploy screen closed")
	await shot("city_me")
	G.b.pilot.first = true
	G.b.pilot.auto = {"btn": 2}
	await wait(0.7)
	await shot("city_fp")
	G.main.stop()
	await wait(0.4)
	await shot("pause")
	G.main.resume()
	G.b.finish(0)
	await wait(6.5)
	await shot("end")
	G.main.film(Data.CAMP[1].pre, "pre_1")
	await wait(1)
	await shot("film_a")
	G.main.cine.next.emit()
	await wait(1.5)
	await shot("film_b")
func t_lines() -> void:  # what the voices have to say: file, person, speed, pitch, text
	var o: Array[String] = []
	var d := ProjectSettings.globalize_path("res://sound/v/")
	var tone := {"orin": [0.92, 1.0], "brakk": [0.95, 0.96], "nyx": [0.9, 1.0], "dross": [0.95, 0.92], "halcyon": [0.95, 1.06], "rhule": [0.95, 1.0]}
	var put := func(k: String, who: String, t: String) -> void:
		var h := ""
		for x: String in Data.HEROES: if Data.HEROES[x].n.begins_with(who) or x == who.to_lower(): h = x
		var q: Array = tone.get(h, [1.0, 1.0])
		var p: int = Data.HEROES[h].v if h != "" else 100 if who == "Narrator" else 94
		if h == "" and not who in ["Narrator", "Commander"]: print("WHO ", who)
		o.append("%s%s.wav\t%d\t%.2f\t%.2f\t%s" % [d, k, p, q[0] if who != "Narrator" else 0.92, q[1], t])
	for h: String in Data.HEROES: for i in Data.HEROES[h].lines.size(): put.call("%s_%d" % [h, i], h, Data.HEROES[h].lines[i])
	for i in Data.CAMP.size():
		for w: String in ["pre", "post"]: for k in Data.CAMP[i][w].size(): put.call("%s_%d_%d" % [w, i, k], Data.CAMP[i][w][k][0], Data.CAMP[i][w][k][1])
		for k in Data.CAMP[i].get("mid", []).size(): put.call("mid_%d_%d" % [i, k], "Commander", str(Data.CAMP[i].mid[k]))
	for q: Array in [["board_0", "Transports are away! Get aboard their flagship!"], ["board_1", "They are boarding our flagship! Everyone to the reactor!"], ["core", "Both generators are down! Now the reactor!"], ["shield_0", "Their shield is failing! Hit the flagship!"], ["shield_1", "Our shield is failing! Protect the flagship!"]]: put.call(q[0], "Commander", q[1])
	for k in 2:
		var f := FileAccess.open(OS.get_environment("SHOTS") + "/jobs%d.txt" % k, FileAccess.WRITE)
		for i in o.size(): if i % 2 == k: f.store_string(o[i] + "\n")
	print("INFO lines ", o.size())
func t_nhost() -> void:
	G.main.host({"mode": "supremacy", "map": "desert", "side": 0, "size": 8})
	while G.b == null or not G.b.ready_: await get_tree().process_frame
	var n: Net = G.b.net
	for i in 200:
		await wait(0.2)
		if n.people.size() > 0 and n.people.values()[0].man != null and not n.people.values()[0].man.dead: break
	check(n.people.size() == 1, "a guest has joined")
	if n.people.is_empty(): return
	var m: Soldier = n.people.values()[0].man
	check(m != null and not m.dead, "the guest is in the battle")
	if m == null: return
	var p := m.global_position
	await wait(4)
	print("INFO guest on host at ", m.global_position, " moved ", m.global_position.distance_to(p), " side ", m.side, " gun ", m.gun, " fps ", Engine.get_frames_per_second())
	check(m.global_position.distance_to(p) > 5, "the guest walks")
	m.hurt(60, null, Vector3.ZERO)
	await wait(2)
	m.st.erase("invul")
	m.hurt(9999, null, Vector3.ZERO)
	check(m.dead, "the guest falls")
	await wait(5)
func t_njoin() -> void:
	await wait(9)
	var found := await Lobby.find(self)
	check(found.size() == 1, "battle found in the network")
	G.main.to_menu()
	G.main.join("127.0.0.1")
	for i in 200:
		await wait(0.2)
		if G.b and G.b.ready_ and G.b.me: break
	check(G.b != null and G.b.me != null, "the guest has a fighter")
	if G.b == null or G.b.me == null: return
	var b := G.b
	print("INFO side ", b.my_side, " me side ", b.me.side)
	for i in 30:
		await wait(0.2)
		if b.me.wait_t <= 0: break
	b.net.ask("assault", 0, null)
	for i in 30:
		await wait(0.2)
		if not b.me.dead: break
	check(not b.me.dead, "guest begins")
	b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8, "yaw": b.me.yaw}
	await wait(3)
	await shot("net_guest")
	var alive := b.men.filter(func(m: Soldier) -> bool: return not m.dead).size()
	print("INFO alive ", alive, " vehicles ", b.vehs.size(), " me ", b.me.global_position, " hp ", b.me.hp, " posts ", b.rules.posts.map(func(o: Dictionary) -> int: return o.own))
	check(alive > 6, "others are seen")
	var d := 0
	for i in 40:
		await wait(0.2)
		if b.me.dead: d = 1
		if d: break
	check(d == 1, "the host decides about life")
