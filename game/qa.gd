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
