class_name Qa extends Node
# Tests.  GalacticOverrun.exe -- --qa=<scene>.  They never catch the mouse and write only into the folder that APPDATA points to.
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
func t_cars() -> void:  # every vehicle and every gun from near by
	var c := stage()
	var i := 0
	for k: String in ["tank", "speeder", "strider", "fighter", "interceptor", "bomber", "carrier", "colossus"]:
		if not Data.VEH.has(k): continue
		for s in 2:
			var v := Vehicle.new()
			v.kind = k
			v.side = s
			v.d = Data.VEH[k]
			v.k = v.d.k
			v.body = Node3D.new()
			v.add_child(v.body)
			v._shape()
			v.set_physics_process(false)
			add_child(v)
			v.position = Vector3(-7.0 + 14.0 * s, 0.2, -i * 60)
			v.rotation.y = 2.5
		var far := 26.0 if k in ["strider", "colossus"] else 17.0
		c.look_at_from_position(Vector3(0, far * 0.34, far - i * 60), Vector3(0, far * 0.09, -i * 60))
		await wait(0.4)
		await shot("car_" + k)
		i += 1
	var j := 0
	for k: String in ["rifle", "smg", "lmg", "rotary", "sniper", "pistol"]:
		for s in 2:
			var n := Kit.gun(k, s, G.BOLT[s])
			add_child(n)
			n.position = Vector3(-0.75 + 1.5 * s, 1.75 - j * 0.27, 12)
			n.rotation = Vector3(0, PI * 0.5 + 0.25, 0)
		j += 1
	c.look_at_from_position(Vector3(0, 1.15, 14.6), Vector3(0, 1.05, 12))
	await wait(0.4)
	await shot("car_guns")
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
	if G.b and is_instance_valid(G.b):
		G.b.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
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
		var v: Array = {"frost": [Vector3(70, 34, 110), Vector3(0, 4, 0), Vector3(8, 2.4, 40), Vector3(0, 4, 0)], "cruiser": [Vector3(3, 3.2, 14), Vector3(0, 1.5, 0), Vector3(-50, 3, 8), Vector3(-66, 1.5, -4)], "yard": [Vector3(70, 60, 120), Vector3(0, 0, 0), Vector3(6, 3, 44), Vector3(0, 4, 0)], "space": [Vector3(60, 60, 620), Vector3(0, 0, 780), Vector3(-90, 50, -500), Vector3(40, 0, -780)]}.get(m, [Vector3(60, 48, 112), Vector3(0, 0, 0), Vector3(14, 3.5, 26), Vector3(-4, 3.5, 0)])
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
func t_toura() -> void: await tour(["frost"])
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
func _lobby_host(url: String) -> void:  # a battle alone, then the switch in the pause menu
	if url == "live":  # the real meeting point, found the way the game finds it
		var q := G.qa
		G.qa = ""
		url = await Relay.address(self)
		G.qa = q
		check(url.begins_with("wss:"), "the address was found")
	Relay.test_url = url
	Lobby.far_only = url != ""
	G.main.battle({"mode": "supremacy", "map": "desert", "side": 0, "size": 8, "mission": 0, "free": "assault"} if url == "" else {"mode": "assault", "map": Data.MODES.assault.maps[0], "side": 0, "size": 8})
	while G.b == null or not G.b.ready_ or G.main.load_ or G.main.cine:
		if G.main.cine: G.main.cine.skip = true if "skip" in G.main.cine else false
		await get_tree().process_frame
	await wait(3)
	G.main.stop()
	check(get_tree().paused, "alone the pause stops the battle")
	await shot("lobby_off_" + G.qa)
	(G.main.pause.find_child("Lobby", true, false) as Button).pressed.emit()
	await wait(2.5)
	check(G.b.net != null and not get_tree().paused, "lobby on, the battle runs")
	if url != "": check(G.b.net.listed, "the internet list has it")
	await shot("lobby_on_" + G.qa)
	var n: Net = G.b.net
	for i in 300:
		await wait(0.2)
		if n.people.size() > 0 and n.people.values()[0].man != null and not n.people.values()[0].man.dead: break
	check(n.people.size() == 1, "a guest has joined")
	if n.people.is_empty(): return
	var m: Soldier = n.people.values()[0].man
	check(m != null and not m.dead, "the guest is in the battle")
	if url != "": check(n.far.size() == 1, "the guest came over the meeting point")
	if m == null: return
	var p := m.global_position
	await wait(4)
	check(m.global_position.distance_to(p) > 4, "the guest walks")
	await shot("lobby_guest_" + G.qa)
	print("INFO fps ", Engine.get_frames_per_second(), " moved ", m.global_position.distance_to(p))
	(G.main.pause.find_child("Lobby", true, false) as Button).pressed.emit()
	await wait(1)
	check(G.b.net == null and get_tree().paused and not m.human and m.brain != null, "lobby off, the computer takes over")
	G.main.resume()
	await wait(3)
	check(G.b.ready_ and not get_tree().paused, "the battle goes on alone")
	G.main.lobby(true)
	await wait(1.5)
	check(G.b.net != null, "and can be opened again")
func _lobby_join(url: String) -> void:
	if url == "live":  # the real meeting point, found the way the game finds it
		var q := G.qa
		G.qa = ""
		url = await Relay.address(self)
		G.qa = q
		check(url.begins_with("wss:"), "the address was found")
	Relay.test_url = url
	Lobby.far_only = url != ""
	G.main.to_menu()
	G.main.menu.open_(G.main.menu.multi, G.main.menu.home)
	var o: Button
	for i in 400:
		await wait(0.2)
		var l: Node = G.main.menu.page.find_child("Lobbies", true, false)
		if l and l.get_child_count() > 0 and not l.get_child(0).is_queued_for_deletion():
			o = l.get_child(0)
			break
	check(o != null and not o.disabled, "the lobby stands in the Multiplayer menu")
	if o == null: return
	print("INFO ", o.text.replace("\n", " / "))
	await shot("lobby_list_" + G.qa)
	o.pressed.emit()
	for i in 200:
		await wait(0.2)
		if G.b and G.b.ready_ and G.b.me: break
	check(G.b != null and G.b.me != null, "one click and the guest has a fighter")
	if G.b == null or G.b.me == null: return
	var b := G.b
	check((b.net.relay != null) == (url != ""), "the right way was taken")
	for i in 60:
		await wait(0.2)
		if b.me.wait_t <= 0: break
	b.net.ask("assault", 0, null)
	for i in 40:
		await wait(0.2)
		if not b.me.dead: break
	check(not b.me.dead, "guest begins")
	var at := b.me.global_position
	b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8, "yaw": b.me.yaw}
	await wait(3)
	await shot("lobby_play_" + G.qa)
	print("INFO moved ", b.me.global_position.distance_to(at), " alive ", b.men.filter(func(m: Soldier) -> bool: return not m.dead).size(), " vehicles ", b.vehs.size())
	check(b.men.filter(func(m: Soldier) -> bool: return not m.dead).size() > 6, "others are seen")
	for i in 150:
		await wait(0.2)
		if G.main.b == null: break
	check(G.main.b == null and G.main.menu != null, "lobby closed: back in the menu")
func t_lhost() -> void: await _lobby_host("")
func t_ljoin() -> void: await _lobby_join("")
func t_addr() -> void:  # finds the meeting point several times, the way the game does
	G.qa = ""
	var n := 0
	for i in 5:
		Relay.known_t = -1e9
		var t := Time.get_ticks_msec()
		var u := await Relay.address(self)
		if u != "": n += 1
		print("INFO ", u.length(), " letters in ", Time.get_ticks_msec() - t, " ms")
		await wait(1)
	G.qa = "addr"
	check(n >= 4, "address found %d of 5 times" % n)
func t_rhost() -> void: await _lobby_host(OS.get_environment("SW_URL") if OS.get_environment("SW_URL") != "" else "ws://127.0.0.1:%d" % Server.PORT)
func t_rjoin() -> void: await _lobby_join(OS.get_environment("SW_URL") if OS.get_environment("SW_URL") != "" else "ws://127.0.0.1:%d" % Server.PORT)
func t_update() -> void:  # the real way from GitHub, into a test folder
	var u := Updater.new()
	G.main.up = u
	G.main.add_child(u)
	check(Updater.newer("1.10.0", "1.9.9") and not Updater.newer("1.2.0", "1.2.0") and not Updater.newer("1.1.9", "1.2.0"), "versions are compared")
	check(not Updater.plain("1.2/../x") and Updater.plain("1.2.0"), "odd versions are refused")
	G.main.to_menu()
	await wait(1)
	u.now_v = "99.0.0"
	await u.start()
	check(u.say.begins_with("You have the newest"), "newest: " + u.say)
	await shot("update_newest")
	var dead := TCPServer.new()  # somebody who takes the call and never says a word
	dead.listen(47650, "127.0.0.1")
	u.stall = 3000
	var t := Time.get_ticks_msec()
	var r := await u._ask("http://127.0.0.1:47650/x", OS.get_user_data_dir() + "/x.tmp")
	check(r[0] != HTTPRequest.RESULT_SUCCESS and Time.get_ticks_msec() - t < 6000, "a frozen download is given up")
	u.stall = 45000
	u.now_v = "1.0.0"
	u.where = OS.get_user_data_dir() + "/up"
	u.launch = ["--headless", "--", "--qa=none"]
	u.start()
	var mid := false
	for i in 7200:
		await wait(0.25)
		if not mid and u.part > 0.3 and u.part < 0.9:
			mid = true
			print("INFO ", u.say)
			await shot("update_half")
		if not u.busy: break
	print("INFO ", u.say, "  ", u.ready_exe.get_file())
	check(mid, "progress is shown")
	check(FileAccess.file_exists(u.ready_exe) and FileAccess.file_exists(u.ready_exe.get_base_dir() + "/GalacticOverrun.pck"), "the new version is installed")
	check(u.say.begins_with("Opening"), "the new version was opened")
	await shot("update_done")
	var bad := Updater._unpack(u.ready_exe, "00", u.where + "/x", "1.0.0")
	check(bad.contains("damaged"), "a damaged download is refused")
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
func _arena(map: String, mode: String, n: int) -> Battle:
	var b := await fight(map, mode, n, {})
	b.hud.hide_ = false
	return b
func t_powers() -> void:
	var b := await _arena("lava", "showdown", 4)
	b.rules.goal_ = 999
	var l: Array = []
	for h: String in Data.HEROES: for a: String in Data.HEROES[h].ab + [Data.HEROES[h].ult]: l.append([h, a])
	for c: String in Data.CLASSES: for a: String in Data.CLASSES[c].ab: l.append([c, a])
	var m := b.me
	var done := {}
	var bad := []
	var A0 := b.map.on(0, 6, 0.1)
	for q: Array in l:
		if done.has(q[1]): continue
		done[q[1]] = true
		for x in b.men: if x != m: x.wait_t = 999
		if not m.dead: m.die(null, Vector3.ZERO, false, "fall")
		m.spawn(q[0], A0, 0.0)
		var foe: Soldier = b.men.filter(func(x: Soldier) -> bool: return x.side != m.side)[0]
		if not foe.dead: foe.die(null, Vector3.ZERO, false, "fall")
		foe.spawn("assault", A0 + Vector3(0, 0, -6), PI)
		foe.st.clear()
		foe.brain = null
		b.pilot.auto = {"btn": 0, "yaw": 0.0}
		await wait(0.12)
		var h0 := foe.hp
		var st0 := str(m.st, m.hp, m.extra, b.gads.size(), b.bombs.size())
		var g0 := b.gads.size() + b.bombs.size() + b.jobs.size()
		Powers.use(m, q[1])
		await wait(0.55)
		var did: bool = foe.hp != h0 or foe.st.size() > 0 or b.gads.size() + b.bombs.size() + b.jobs.size() != g0 or str(m.st, m.hp, m.extra, b.gads.size(), b.bombs.size()) != st0 or m.global_position.distance_to(A0) > 1.5
		if not did: bad.append(q[1])
		if q[1] in ["u_blades", "u_quake", "zap", "u_storm", "dome", "stasis", "u_barrage", "flame"]: await shot("pow_" + q[1])
	print("INFO abilities ", done.size(), " quiet ", bad)
	check(done.size() >= 36, "abilities used")
	check(bad.is_empty(), "every ability does something")
func t_drive() -> void:
	var b := await _arena("frost", "supremacy", 8)
	var m := b.me
	for k: String in ["tank", "strider", "colossus", "speeder", "carrier", "fighter", "interceptor", "bomber"]:
		if not m.dead: m.die(null, Vector3.ZERO, false, "fall")
		m.wait_t = 0
		m.bp = 9999
		b.pilot.auto = {}
		var e := b.rules.deploy(m, k, 0)
		check(e == "" and m.veh != null and m.veh.kind == k, "enter %s %s" % [k, e])
		if m.veh == null: continue
		var v := m.veh
		v.hp = 99999
		var p := v.global_position
		b.pilot.auto = {"mv": Vector2(0, 1), "btn": 1, "yaw": v.yaw, "pitch": 0.0 if v.k != "fly" else 0.1}
		await wait(0.5)
		var n := b.bolts.filter(func(x: Battle.Bolt) -> bool: return x.who == m).size()
		await wait(1.3)
		await shot("drive_" + k)
		if is_instance_valid(v): check(v.global_position.distance_to(p) > 2.0, "%s moves %.1f" % [k, v.global_position.distance_to(p)])
		check(n > 0 or k == "bomber", "%s fires" % k)
		if k == "tank" and is_instance_valid(v):
			b.pilot.first = true
			await wait(0.4)
			await shot("cockpit")
			b.pilot.first = false
			b.pilot.auto = {"btn": 2048}
			await wait(0.3)
			check(m.veh == null, "gets out")
func t_blades() -> void:
	var b := await _arena("temple", "showdown", 4)
	var m := b.me
	for x in b.men: if x != m: x.wait_t = 999
	if not m.dead: m.die(null, Vector3.ZERO, false, "fall")
	m.spawn("sela", b.map.on(0, 4, 0.1), 0.0)
	var foe: Soldier = b.men.filter(func(x: Soldier) -> bool: return x.side != m.side)[0]
	if not foe.dead: foe.die(null, Vector3.ZERO, false, "fall")
	foe.spawn("vexis", b.map.on(0, 1.6, 0.1), PI)
	foe.st.clear()
	foe.brain = null
	var h0 := foe.hp
	for i in 3:
		b.pilot.auto = {"btn": 1, "yaw": 0.0}
		await wait(0.18)
		if i == 1: await shot("blade")
		b.pilot.auto = {"btn": 0, "yaw": 0.0}
		await wait(0.35)
	print("INFO blade took ", h0 - foe.hp)
	check(foe.hp < h0, "a blade cuts")
	foe.global_position = b.map.on(0, -14, 0.1)
	b.pilot.auto = {"btn": 2, "yaw": 0.0}
	await wait(0.5)
	m.st.clear()
	var hp := m.hp
	var x := b.bolt(foe.eye() + Vector3(0, 0, 1), (m.mid() - foe.eye()).normalized() * 200, foe, 30, 30, Color.RED)
	await wait(0.4)
	check(m.hp >= hp, "a block stops a bolt")
	check(x != null, "bolt")
	await shot("block")
	b.pilot.auto = {"btn": 0, "yaw": 0.0}
	for x2 in b.men: x2.wait_t = 0.1
	await wait(9)
	await shot("showdown")
	print("INFO score ", b.rules.score)
func _run(map: String, mode: String, n: int, extra: Dictionary, sec: float, prep: Callable) -> Battle:
	var b := await fight(map, mode, n, extra)
	b.pilot.free = false
	Engine.time_scale = 2.0
	prep.call(b)
	var t := 0.0
	while t < sec and b.over_t <= 0:
		await get_tree().process_frame
		t += get_process_delta_time() / 2.0
	print("INFO %s %s score %s lives %s stage %d wave %d over %s won %d  kills %d" % [mode, map, str(b.rules.score), str(b.rules.lives), b.rules.stage, b.rules.wave, b.over_t > 0, b.won, b.men.reduce(func(a: int, m: Soldier) -> int: return a + m.kills, 0)])
	Engine.time_scale = 1.0
	return b
func t_modea() -> void:
	var b := await _run("desert", "tdm", 12, {"watch": true}, 14, func(x: Battle) -> void: x.rules.goal_ = 12)
	check(b.over_t > 0, "team deathmatch ends")
	b = await _run("temple", "showdown", 4, {"watch": true}, 16, func(x: Battle) -> void: x.rules.goal_ = 3)
	check(b.rules.score[0] + b.rules.score[1] > 0, "heroes fall")
	b = await _run("coast", "hold", 10, {"watch": true}, 14, func(_x: Battle) -> void: pass)
	check(b.rules.score[0] + b.rules.score[1] > 0, "capture and defend counts")
func t_modeb() -> void:
	var b := await _run("space", "stars", 10, {"watch": true}, 14, func(_x: Battle) -> void: pass)
	check(b.vehs.size() > 10, "ships fly")
	await shot("stars")
	b = await _run("jungle", "coop", 4, {"watch": true}, 16, func(_x: Battle) -> void: pass)
	check(b.rules.wave >= 1, "waves come")
	await shot("coop")
func t_modec() -> void:
	var b := await _run("lava", "assault", 14, {"watch": true}, 22, func(_x: Battle) -> void: pass)
	print("INFO deaths ", [0, 1].map(func(s: int) -> int: return b.men.reduce(func(a: int, m: Soldier) -> int: return a + (m.deaths if m.side == s else 0), 0)))
	check(b.rules.lives[b.rules.att] < 70, "fresh soldiers fall")
	b.rules.posts[2].own = b.rules.att
	for p in b.map.props: if p.kind == "gen" and not p.gone: p.burst(null)
	await wait(2)
	print("INFO stage ", b.rules.stage)
	check(b.rules.stage >= 1, "second stage opens")
func t_moded() -> void:
	var b := await _run("city", "supremacy", 12, {"watch": true}, 8, func(_x: Battle) -> void: pass)
	b.rules.score = [99.9, 0.0]
	for o: Dictionary in b.rules.posts: o.own = 0
	for i in 60:
		await wait(0.25)
		if b.rules.ship and not b.rules.busy: break
	check(b.rules.ship and b.map.id == "cruiser", "the battle goes aboard")
	await wait(7)
	await shot("aboard")
	for p in b.map.props: if p.kind == "gen" and not p.gone: p.burst(null)
	await wait(1.5)
	check(b.rules.stage == 1, "the reactor opens")
	b.rules.posts[0].own = b.rules.att
	await wait(0.5)
	check(b.over_t > 0, "supremacy can be won")
func t_ult() -> void:
	var b := await _arena("lava", "showdown", 4)
	b.rules.goal_ = 999
	var A0 := b.map.on(0, 6, 0.1)
	var m := b.me
	for x in b.men: if x != m: x.wait_t = 999
	for h: String in ["sela", "orin", "juno"]:
		if not m.dead: m.die(null, Vector3.ZERO, false, "fall")
		m.spawn(h, A0, 0.0)
		var foe: Soldier = b.men.filter(func(x: Soldier) -> bool: return x.side != m.side)[0]
		if not foe.dead: foe.die(null, Vector3.ZERO, false, "fall")
		foe.spawn("assault", A0 + Vector3(0, 0, -6), PI)
		foe.brain = null
		await wait(0.12)
		Powers.use(m, Data.HEROES[h].ult)
		for i in 6:
			print("INFO ", h, " ", i, " me ", m.global_position.round(), " dead ", m.dead, " foe ", foe.global_position.round(), " dead ", foe.dead)
			await wait(0.1)
func _floor(l: Array) -> void:
	for k: String in l:
		var b := await fight(k, "tdm" if k != "cruiser" else "hold", 2, {"watch": true})
		await get_tree().physics_frame
		var miss := 0
		var where := []
		var n := 0
		var drop := 0
		for c in b.map.walk.size():
			if b.map.walk[c] != 1: continue
			n += 1
			var p := b.map.mid(c)
			var h := b.ray(p + Vector3.UP * 1.2, p - Vector3.UP * 1.2, 1 | 8)
			if h.is_empty():
				miss += 1
				if where.size() < 8: where.append(p.round())
		# people stand where the map says there is floor
		var m := b.men[0]
		m.human = true
		m.brain = null
		b.quiet = true
		for i in 14:
			var c := -1
			while c < 0 or b.map.walk[c] != 1: c = randi() % b.map.walk.size()
			var p := b.map.mid(c) if i > 0 else b.map.on(0, 2, 0.1)
			if not m.dead: m.die(null, Vector3.ZERO, false, "fall")
			m.spawn("assault", p + Vector3.UP * 0.1, 0)
			m.btn = 0
			m.mv = Vector2.ZERO
			await wait(0.35)
			if m.global_position.y < p.y - 1.5:
				drop += 1
				where.append("fell %s" % p.round())
		print("INFO floor ", k, " cells ", n, " without floor ", miss, " fell ", drop, " ", where)
		check(miss < 4 and drop == 0, "floor of " + k)
func t_floora() -> void: await _floor(["lava", "jungle", "frost", "temple", "cruiser"])
func t_floorb() -> void: await _floor(["city", "desert", "coast", "yard"])
func t_play() -> void:  # as the player sees it, and how fast it runs
	for q: Array in [["jungle", "supremacy"], ["lava", "assault"]]:
		var b := await fight(q[0], q[1], 20)
		b.me.wait_t = 0
		b.rules.deploy(b.me, "assault", 0)
		b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8, "yaw": b.me.yaw}
		await wait(3)
		b.command()
		b.command()
		await wait(3)
		await shot("play_%s_1" % q[0])
		var near := b.men.filter(func(m: Soldier) -> bool: return not m.dead and m != b.me and m.squad == b.me.squad and m.side == b.me.side and m.global_position.distance_to(b.me.global_position) < 30).size()
		print("INFO order ", b.order, " squad near ", near)
		b.pilot.auto = {"btn": 3, "yaw": b.me.yaw, "pitch": 0.02}
		await wait(0.6)
		await shot("play_%s_2" % q[0])
		b.pilot.auto = {}
		Battle.prof.clear()
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await wait(4)
		var n := float(Engine.get_frames_drawn() - f0)
		var o := ""
		for k: String in Battle.prof: o += "%s %.2f  " % [k, Battle.prof[k] / 1000.0 / n]
		print("INFO %s fps %.1f gpu %.1f cpu %.1f draws %d   %s" % [q[0], n * 1000.0 / (Time.get_ticks_msec() - t0), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), o])
func t_big() -> void:
	for q: Array in [["frost", 32], ["city", 32]]:
		var b := await fight(q[0], "supremacy", q[1])
		b.me.wait_t = 0
		b.rules.deploy(b.me, "heavy", 0)
		b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8, "yaw": b.me.yaw}
		await wait(9)
		Battle.prof.clear()
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		var worst := 0.0
		while Time.get_ticks_msec() - t0 < 6000:
			await get_tree().process_frame
			worst = maxf(worst, get_process_delta_time())
		var n := float(Engine.get_frames_drawn() - f0)
		var o := ""
		for k: String in Battle.prof: o += "%s %.2f  " % [k, Battle.prof[k] / 1000.0 / n]
		print("INFO %s 32v32 fps %.1f worst %.0f ms gpu %.1f draws %d size %s   %s" % [q[0], n * 1000.0 / (Time.get_ticks_msec() - t0), worst * 1000, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), get_viewport().get_visible_rect().size, o])
func t_camp() -> void:
	G.main.mission(1)
	await wait(1)
	while G.main.load_ != null or G.b == null or not G.b.ready_: await get_tree().process_frame
	await wait(1)
	pass
	var b := G.b
	for i in 30:
		await wait(0.2)
		if b.hud.deploy.visible: break
	check(b.hud.deploy.visible and b.hud.deploy.pick == "specialist", "the mission offers its fighter")
	b.me.wait_t = 0
	b.hud.deploy.deploy()
	await wait(1)
	check(not b.me.dead, "in the mission")
	b.finish(0)
	await wait(1)
	check(G.prog.camp >= 2, "next mission opens %d" % G.prog.camp)
	G.main.film(Data.CAMP[1].pre, "pre_1")
	await wait(0.7)
	b.hud.c.visible = false
	await wait(0.5)
	await shot("film_a")
	G.main.cine.next.emit()
	await wait(1.6)
	await shot("film_b")
	G.main.cine.next.emit()
	await wait(1.6)
	await shot("film_c")
	G.main.cine.skip = true
	G.main.cine.next.emit()
	for i in 24:
		await wait(0.4)
		if G.main.pause: break
		if G.main.cine:
			G.main.cine.skip = true
			G.main.cine.next.emit()
	check(G.main.pause != null, "end buttons")
	await shot("film_end")
	G.main.mission(5)
	while G.main.load_ != null or G.b == null or G.b == b or not G.b.ready_: await get_tree().process_frame
	await wait(1.5)
	check(G.b.map.id == "space", "space mission")
	G.b.me.wait_t = 0
	G.b.hud.deploy.open_()
	G.b.hud.deploy.deploy()
	await wait(2.5)
	check(G.b.me.veh != null, "in the fighter")
	await shot("space_me")
func t_exe() -> void:  # one battle from the menu to the end, as a player would do it
	G.main.to_menu()
	await wait(1)
	check(G.main.menu != null, "menu")
	check(Snd.get_("mus_menu") != null and Snd.get_("shot0") != null and Snd.get_("v/sela_0") != null, "sounds are inside")
	var miss := []
	for k: String in ["shot0","shot1","shot2","shot3","shot4","shot5","orb","swing","swish","clash","cut","thud","deflect","whizz","ping","clink","boom1","boom2","cannon","rocket","flame","zap","push","dash","horn","scan","heal","place","field","flash","vent","cool","roll","jump","land","fall","crash","glass","stomp","engine","tick","tick2","level","step_snow","step_sand","step_mud","step_hard","far1","far2","flyby","loop_hum","loop_jet","loop_walk","amb_wind","amb_jungle","amb_lava","amb_rain","amb_sea","amb_ship","mus_calm","mus_war","mus_win","mus_lose","mus_menu","click","hover","deny","v/board_0","v/board_1","v/core","v/shield_0","v/shield_1"]: if Snd.get_(k) == null: miss.append(k)
	for h: String in Data.HEROES: for i in 4: if Snd.get_("v/%s_%d" % [h, i]) == null: miss.append(h + str(i))
	for i in Data.CAMP.size(): for w: String in ["pre", "post"]: for k in Data.CAMP[i][w].size(): if Snd.get_("v/%s_%d_%d" % [w, i, k]) == null: miss.append("%s_%d_%d" % [w, i, k])
	print("INFO missing sounds ", miss)
	check(miss.is_empty(), "all sounds and voices")
	G.main.battle({"mode": "tdm", "map": "coast", "side": 1, "size": 12})
	while G.main.load_ != null or G.b == null or not G.b.ready_: await get_tree().process_frame
	await wait(1)
	G.b.me.wait_t = 0
	G.b.hud.deploy.pick = "heavy"
	G.b.hud.deploy.deploy()
	await wait(2)
	check(not G.b.me.dead, "playing")
	await shot("exe_play")
	var n0 := G.b.bolts.size()
	G.b.pilot.auto = {"btn": 1}
	await wait(0.5)
	check(G.b.me.heat > 0, "the gun fires")
	G.b.rules.goal_ = 1
	for i in 60:
		await wait(0.3)
		if G.main.pause: break
	check(G.main.pause != null, "end screen")
	await shot("exe_end")
	G.main.to_menu()
	await wait(0.6)
	check(G.main.menu != null and G.b == null, "back in the menu")
	check(FileAccess.file_exists("user://progress.save"), "progress saved")
func t_faces() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.13, 0.17)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(h)
	for k: String in ["sela", "orin", "juno", "nyx", "ilya", "vexis", "brakk", "rhule"]:
		var d := Doll3.new()
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.size_flags_vertical = Control.SIZE_EXPAND_FILL
		h.add_child(d)
		d.close = 0.75
		d.turn = 0.2
		d.show_(k, Data.HEROES[k].side)
	await wait(1.6)
	await shot("faces")
func t_giant() -> void:  # does the big walker really walk, from every side and map
	for q: Array in [["frost", 0], ["frost", 1], ["desert", 0]]:
		var b := await fight(q[0], "supremacy", 4, {"side": q[1]})
		var m := b.me
		m.wait_t = 0
		m.bp = 9999
		var e := b.rules.deploy(m, "colossus", 0)
		if m.veh == null:
			print("INFO giant none here ", q, " ", e)
			continue
		var v := m.veh
		v.hp = 99999
		var o := ""
		var p := v.global_position
		b.pilot.auto = {"mv": Vector2(0, 1), "yaw": v.yaw}
		for i in 8:
			await wait(1)
			for c in v.get_slide_collision_count():
				var h := v.get_slide_collision(c)
				var w := h.get_collider() as Node3D
				print("INFO touch %d: %s %s at %s, me %s, normal %s, top %.1f" % [i, w.get_class(), str(w.get_script().get_global_name() if w.get_script() else w.name), str(h.get_position().snappedf(0.1)), str(v.global_position.snappedf(0.1)), str(h.get_normal().snappedf(0.1)), h.get_position().y - v.global_position.y])
			o += "%.1f " % v.global_position.distance_to(p)
		print("INFO giant %s side %d metres after each second: %s" % [q[0], q[1], o])
		check(v.global_position.distance_to(p) > 10.0, "colossus walks %s %d" % q)
func t_holds() -> void:  # when do the points begin
	for map: String in ["coast", "frost"]:
		var b := await fight(map, "hold", 10, {"watch": true})
		b.pilot.free = false
		Engine.time_scale = 2.0
		var t := 0.0
		var first := -1.0
		while t < 80.0 and b.over_t <= 0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if first < 0 and b.rules.score[0] + b.rules.score[1] > 0: first = t
			if first > 0 and t > first + 12: break
		Engine.time_scale = 1.0
		print("INFO hold %s first point after %.0f game seconds, score %s, posts %s" % [map, first, str(b.rules.score), str(b.rules.posts.map(func(x: Dictionary) -> Array: return [x.own, x.n]))])
		check(first > 0, "points are counted " + map)
func _room(maps: Array) -> void:  # every ground machine must be able to drive away, wherever it appears
	for map: String in maps:
		var b := await fight(map, "supremacy", 2, {"watch": true})
		for v in b.vehs.duplicate(): v.queue_free()
		b.vehs.clear()
		await wait(0.3)
		var bad := []
		var n := 0
		var slow := 0
		for round in 2:
			for side in 2:
				for k: String in ["colossus", "tank", "strider", "carrier", "speeder"]:
					var face := 0.0 if side == 0 else PI
					var t0 := Time.get_ticks_usec()
					var p := b.rules.drop_big(k, side, b.map.bases[side], face)
					slow = maxi(slow, Time.get_ticks_usec() - t0)
					if not b.rules.fits(k, p, face): bad.append([k, side, "no room", p.snappedf(1)])
					var v := b.add_veh(k, side, p, face)
					await get_tree().physics_frame
					v.velocity = Vector3.ZERO
					for i in 150:
						v._walk(1.0 / 60, Vector2(0, 1), face, 0) if v.k.begins_with("walk") else v._hover(1.0 / 60, Vector2(0, 1), face, 0)
						if i % 10 == 0: await get_tree().physics_frame
					n += 1
					if v.global_position.distance_to(p) < 3.0: bad.append([k, side, "stuck %.1f" % v.global_position.distance_to(p), p.snappedf(1)])
					b.vehs.erase(v)
					v.queue_free()
					await get_tree().physics_frame
		print("INFO room %s tried %d bad %s slowest search %.1f ms" % [map, n, str(bad), slow / 1000.0])
		check(bad.is_empty(), "machines have room " + map)
func t_rooma() -> void: await _room(["frost", "desert", "city"])
func t_roomb() -> void: await _room(["lava", "jungle"])
func t_roomc() -> void: await _room(["coast", "temple"])
func t_roomno() -> void:
	var b := await fight("frost", "supremacy", 2)
	await wait(0.5)
	check(not b.rules.fits("colossus", Vector3(-1.3, 0.1, -137.1), PI), "the old bad place is refused")
	check(b.rules.fits("speeder", b.map.bases[1] + Vector3.UP * 0.1, PI) , "a speeder fits at the base")
	var m := b.me
	for i in 6:
		b.pilot.auto = {}
		m.wait_t = 0
		m.bp = 9999
		if m.veh: m.veh.leave(m, true)
		if not m.dead: m.hurt(99999, null, Vector3.UP, false, "")
		await wait(0.4)
		m.wait_t = 0
		b.rules.deploy(m, "colossus", 0)
		if m.veh == null:
			print("INFO no walker this time")
			continue
		var v := m.veh
		var p := v.global_position
		b.pilot.auto = {"mv": Vector2(0, 1), "yaw": v.yaw}
		await wait(3)
		check(v.global_position.distance_to(p) > 4.0, "bought walker goes %.1f" % v.global_position.distance_to(p))
func _holds(map: String, times: int) -> void:
	for r in times:
		var b := await fight(map, "hold", 10, {"watch": true})
		b.pilot.free = false
		Engine.time_scale = 2.0
		var t := 0.0
		var first := -1.0
		var o := ""
		var nx := 0.0
		while t < 60.0 and first < 0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if b.rules.score[0] + b.rules.score[1] > 0: first = t
			if t > nx:
				nx += 6.0
				var z: Dictionary = b.rules.posts[b.rules.zone]
				o += "%d-%d " % [z.n[0], z.n[1]]
		Engine.time_scale = 1.0
		print("INFO hold %s run %d first point %.0f s, people in the zone every 6 s: %s" % [map, r, first, o])
		check(first > 0, "points come %s %d" % [map, r])
func t_holda() -> void: await _holds("coast", 3)
func t_holdb() -> void: await _holds("temple", 3)
func t_holdc() -> void:  # just as in modea, but telling more
	for pre: bool in [true, false, false]:
		if pre: await _run("temple", "showdown", 4, {"watch": true}, 16, func(x: Battle) -> void: x.rules.goal_ = 3)
		var g0 := [0.0, 0.0]
		var b := await _run("coast", "hold", 10, {"watch": true}, 14, func(_x: Battle) -> void: g0[0] = Time.get_ticks_msec())
		var o := ""
		for m in b.men: if not m.dead: o += "%d:%.0f " % [m.side, m.global_position.distance_to(b.rules.posts[b.rules.zone].p)]
		print("INFO holdc real %.1f s, battle clock %.1f zone %d t %.1f score %s, metres to the zone: %s" % [(Time.get_ticks_msec() - g0[0]) / 1000.0, 80.0 - b.rules.zone_t, b.rules.zone, b.rules.zone_t, str(b.rules.score), o])
func _speed(sets: Array, map := "jungle") -> void:
	var b := await fight(map, "supremacy", 20)
	b.me.wait_t = 0
	b.rules.deploy(b.me, "assault", 0)
	b.me.hp = 1e9
	b.pilot.auto = {"mv": Vector2(0, 1), "btn": 8, "yaw": b.me.yaw}
	for q: int in sets:
		Look.preset(q)
		Look.apply(get_viewport(), b.map.env, b.map.sun)
		await wait(5)
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await wait(4)
		var vp := get_viewport()
		print("INFO speed %s %s window %s scale %.2f fps %.1f gpu %.1f ms" % [map, Look.SETS[q], str(DisplayServer.window_get_size()), vp.scaling_3d_scale, (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0), RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())])
		await shot("speed_%d" % q)
func _cost(map: String) -> void:  # what every part of the picture costs, one after the other
	Look.preset(2)
	var b := await fight(map, "supremacy", 12, {"watch": true})
	b.pilot.free = true
	b.hud.hide_ = true
	G.cfg.dyn = 0
	b.cam.look_at_from_position(Vector3(14, 3.5 + b.map.gy(14, 26), 26), Vector3(-4, 3.5, 0))
	var vp := get_viewport()
	var ms := func() -> float:
		await wait(0.35)
		var t := 0.0
		for i in 25:
			await get_tree().process_frame
			t += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		return t / 25
	Look.apply(vp, b.map.env, b.map.sun)
	if DisplayServer.window_get_size().x > 2000:
		vp.scaling_3d_scale = 0.6
	await wait(1.5)
	var o := "all %.1f  " % await ms.call()
	var plants: Array = b.map.find_children("*", "MultiMeshInstance3D", true, false)
	for k: String in ["aa", "glow", "eye", "lens", "touch", "ao", "mist", "shad", "mirror"]:
		var w := Look.v(k)
		G.cfg[k] = 0
		Look.apply(vp, b.map.env, b.map.sun)
		o += "-%s %.1f  " % [k, await ms.call()]
		G.cfg[k] = w
	Look.apply(vp, b.map.env, b.map.sun)
	vp.scaling_3d_scale = 0.3
	o += "tiny %.1f  " % await ms.call()
	b.map.env.background_mode = Environment.BG_COLOR
	o += "tiny no sky %.1f  " % await ms.call()
	b.map.env.background_mode = Environment.BG_SKY
	vp.scaling_3d_scale = 0.6
	if b.map.patch:
		b.map.patch.scale = Vector3.ZERO
		o += "-raised %.1f  " % await ms.call()
		b.map.patch.scale = Vector3.ONE
	for p: Node3D in plants: p.visible = false
	o += "-plants %.1f  " % await ms.call()
	for p: Node3D in plants: p.visible = true
	if b.map.sky:
		b.map.sky.set_shader_parameter("vol", 0.0)
		o += "-clouds %.1f  " % await ms.call()
		b.map.sky.set_shader_parameter("vol", 1.0)
	var pr: Array = b.map.find_children("*", "ReflectionProbe", true, false)
	for p: Node3D in pr: p.visible = false
	o += "-probes %.1f  " % await ms.call()
	var kinds := {}
	var stack: Array = [b.map]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		stack.append_array(nd.get_children())
		if nd is MeshInstance3D and nd.material_override is ShaderMaterial and nd.visible:
			var kn: String = (nd.material_override as ShaderMaterial).shader.resource_path.get_file()
			if not kinds.has(kn): kinds[kn] = []
			kinds[kn].append(nd)
	for kn: String in kinds:
		var tri := 0
		for nd: MeshInstance3D in kinds[kn]:
			for q in nd.mesh.get_surface_count(): tri += nd.mesh.surface_get_array_index_len(q) / 3 if nd.mesh is ArrayMesh else 0
			nd.visible = false
		o += "\n   -%s (%d pieces, %dk corners) %.1f " % [kn, kinds[kn].size(), tri / 1000, await ms.call()]
		for nd: MeshInstance3D in kinds[kn]: nd.visible = true
	for nd: Array in kinds.values(): for z: MeshInstance3D in nd: z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o += "-map shadows %.1f prims %dk " % [await ms.call(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	b.cam.compositor = null
	o += "-post %.1f  " % await ms.call()
	b.map.visible = false
	o += "-map %.1f" % await ms.call()
	print("INFO cost %s %s" % [map, o])
	await shot("cost_" + map)
func t_costa() -> void: await _cost("jungle")
func t_costb() -> void: await _cost("coast")
func t_speeds() -> void: await _speed([0, 1, 2])
func t_speedu() -> void: await _speed([3, 4])
func t_speedw() -> void: await _speed([2, 1])
func t_strip() -> void:  # which effect draws the light strip at the edge of the screen
	var b := await fight("frost", "supremacy", 2, {"watch": true})
	b.pilot.free = true
	b.hud.hide_ = true
	b.cam.look_at_from_position(Vector3(8, 2.4 + b.map.gy(8, 40), 40), Vector3(0, 4, 0))
	for k: String in ["touch", "mist"]:
		var w := Look.v(k) if k != "none" else 0
		if k != "none": G.cfg[k] = 0
		Look.apply(get_viewport(), b.map.env, b.map.sun)
		if k == "none": Look.post.on.shaft = 0.0
		await wait(0.8)
		await shot("strip_" + k)
		if k != "none": G.cfg[k] = w
func t_block() -> void:  # what stops a bought walker, many quick starts one after the other
	var b := await fight("frost", "supremacy", 2)
	var m := b.me
	var bad := 0
	for i in 24:
		b.pilot.auto = {}
		m.bp = 9999
		if m.veh: m.veh.leave(m, true)
		if not m.dead: m.hurt(99999, null, Vector3.UP, false, "")
		await wait(0.3)
		m.wait_t = 0
		b.rules.deploy(m, "colossus", 0)
		if m.veh == null: continue
		var v := m.veh
		var p := v.global_position
		b.pilot.auto = {"mv": Vector2(0, 1), "yaw": v.yaw}
		await wait(1.6)
		if v.global_position.distance_to(p) < 1.5:
			bad += 1
			var o := ""
			for c in v.get_slide_collision_count():
				var w := v.get_slide_collision(c).get_collider() as Node3D
				o += "%s %s normal %s; " % [w.get_class(), str(w.get("kind")), str(v.get_slide_collision(c).get_normal().snappedf(0.1))]
			print("INFO stuck start %d moved %.1f touches %s in it %s dead %s" % [i, v.global_position.distance_to(p), o, m.veh == v, m.dead])
	print("INFO stuck %d of 24" % bad)
func t_boom() -> void:  # an explosion from near by, at three moments
	var b := await fight("desert", "supremacy", 2, {"watch": true})
	b.pilot.free = true
	b.hud.hide_ = true
	var p := Vector3(0, b.map.gy(0, 30), 30)
	b.cam.look_at_from_position(p + Vector3(3, 3, 17), p + Vector3(0, 3, 0))
	await wait(1.5)
	b.fx.boom(p + Vector3.UP * 0.6, 6.0)
	for i in 3:
		await wait(0.12 + i * 0.35)
		await shot("boom_%d" % i)
func t_speedc() -> void: await _speed([2], "city")
func t_speedk() -> void: await _speed([2], "coast")
