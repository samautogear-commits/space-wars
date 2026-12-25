class_name Main extends Node
# From the menu into the battle and back.
var menu: Menu
var b: Battle
var cl: CanvasLayer
var load_: Loading
var pause: Control
var ended := 0.0
var cine: Cine
var last := {}
func _ready() -> void:
	G.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--qa="): G.qa = a.substr(5)
	G.load_all()
	Ui.fonts()
	Look.window()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	cl = CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	get_tree().auto_accept_quit = false
	G.load_art()
	if G.testing():
		add_child(Qa.new())
		return
	to_menu()
func _notification(w: int) -> void: if w == NOTIFICATION_WM_CLOSE_REQUEST: leave()
func leave() -> void:
	G.save_all()
	get_tree().quit()
func to_menu(said := "") -> void:
	get_tree().paused = false
	_drop()
	menu = Menu.new()
	add_child(menu)
	if said != "":
		menu.open_(menu.multi, menu.home)
		hint(said)
func hint(t: String) -> void: if menu and is_instance_valid(menu) and menu.hint and is_instance_valid(menu.hint): menu.hint.text = t
func _drop() -> void:
	if pause: pause.queue_free()
	pause = null
	if cine: cine.queue_free()
	cine = null
	if menu: menu.queue_free()
	menu = null
	if b:
		if b.net: b.net.close()
		b.queue_free()
	b = null
	ended = 0.0
func mission(i: int) -> void:
	var m: Dictionary = Data.CAMP[i]
	var c := {"map": m.map, "mode": m.mode, "side": 0, "size": {"showdown": 4, "hold": 10, "tdm": 10, "stars": 10}.get(m.mode, 16), "mission": i, "free": m.who, "fast": 1.6}
	if m.has("def"): c["att"] = 1 if m.def == 1 else 0
	battle(c)
func battle(c: Dictionary, net: Net = null) -> void:
	last = c
	_drop()
	load_ = Loading.new()
	load_.setup(c)
	cl.add_child(load_)
	await get_tree().process_frame
	await get_tree().process_frame
	b = Battle.new()
	add_child(b)
	b.hud = Hud.new()
	b.add_child(b.hud)
	b.hud.c.visible = false
	b.hud.deploy = Deploy.new()
	b.hud.deploy.visible = false
	b.hud.add_child(b.hud.deploy)
	if net:
		b.net = net
		b.add_child(net)
		net.b = b
		b.my_peer = net.peer.get_unique_id()
	var w := b
	await b.start(c)
	if b != w: return
	if load_:
		load_.queue_free()
		load_ = null
	var i := int(c.get("mission", -1))
	if i >= 0 and not G.testing():
		await film(Data.CAMP[i].pre, "pre_%d" % i)
		if b != w: return
	b.hud.c.visible = true
	b.pilot.dead_t = 9.0
func film(l: Array, key: String) -> void:
	cine = Cine.new()
	add_child(cine)
	await cine.play(b, l, key)
	if cine: cine.queue_free()
	cine = null
func host(c: Dictionary) -> void:
	var n := Net.new()
	if n.open_host(c) != OK:
		n.free()
		hint("The port %d is in use." % Net.PORT)
		return
	battle(c, n)
func join(ip: String) -> void:
	hint("Calling %s ..." % ip)
	var n := Net.new()
	add_child(n)
	var c: Dictionary = await n.open_join(ip)
	if c.is_empty():
		n.queue_free()
		hint("No answer from %s." % ip)
		return
	remove_child(n)
	battle(c, n)
func _process(dt: float) -> void:
	if b == null or not b.ready_ or load_ or cine: return
	if b.over_t > 0:
		ended += dt
		b.hud.deploy.visible = false
		if ended > 5.0 and pause == null: _after()
		return
	if b.me and b.me.dead and b.pilot.dead_t > 3.2 and not b.hud.deploy.visible and pause == null and not b.rules.busy and (b.net == null or b.net.asked <= 0): b.hud.deploy.open_()
	elif b.me and not b.me.dead and b.hud.deploy.visible: b.hud.deploy.close()
	b.pilot.block = pause != null
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and b and b.ready_ and load_ == null and cine == null and b.over_t <= 0:
		if pause: resume()
		else: stop()
func resume() -> void:
	if pause: pause.queue_free()
	pause = null
	get_tree().paused = false
	G.hold_mouse(b != null and b.me != null and not b.me.dead)
func _box(title: String) -> VBoxContainer:
	pause = Control.new()
	pause.theme = Ui.theme()
	pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(pause)
	var s := ColorRect.new()
	s.color = Color(0, 0.01, 0.025, 0.6)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause.add_child(s)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Ui.lab(title, 32, Ui.ICE, true))
	G.hold_mouse(false)
	return v
func stop() -> void:
	var v := _box("Pause" if b.net == null else "Menu")
	if b.net == null: get_tree().paused = true
	var f := Ui.btn("Back to the battle", resume, 22, 360)
	v.add_child(f)
	v.add_child(Ui.btn("Settings and keys", func() -> void:
		pause.queue_free()
		var w := _box("Settings")
		w.add_child(Options.new())
		w.add_child(Ui.btn("Done", func() -> void:
			pause.queue_free()
			stop(), 20)), 22))
	if b.net == null: v.add_child(Ui.btn("Start again", func() -> void:
		get_tree().paused = false
		battle(_again()), 22))
	v.add_child(Ui.btn("Leave the battle", func() -> void: to_menu(), 22))
	if not G.testing(): f.grab_focus()
func _after() -> void:
	var i := int(last.get("mission", -1))
	if i >= 0 and b.won == b.my_side and not b.cfg.has("told"):
		b.cfg["told"] = true
		b.hud.c.visible = false
		var w := b
		await film(Data.CAMP[i].post, "post_%d" % i)
		if b != w: return
		b.hud.c.visible = true
	var v := _box("")
	(pause.get_child(0) as ColorRect).color = Color(0, 0, 0, 0)
	(pause.get_child(1) as CenterContainer).set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	(pause.get_child(1) as CenterContainer).offset_top = -112
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.get_child(0).queue_free()
	v.add_child(h)
	var m := b.me
	if m: h.add_child(Ui.lab("Defeated %d   Fallen %d   Points %d   Posts %d     " % [m.kills, m.deaths, m.score, m.post_n], 19, Ui.GOLD, true))
	if b.net == null:
		if i >= 0 and b.won == b.my_side and i + 1 < Data.CAMP.size(): h.add_child(Ui.btn("Next mission", func() -> void: mission(i + 1), 22))
		h.add_child(Ui.btn("Again", func() -> void: battle(_again()), 22))
	h.add_child(Ui.btn("Main menu", func() -> void: to_menu(), 22))
func _again() -> Dictionary:  # the same battle, without what it remembered
	var c := last.duplicate()
	for k: String in ["seen", "told"]: c.erase(k)
	return c
