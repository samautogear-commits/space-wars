class_name Menu extends Node
# The first thing one sees: a flagship over a planet, and every way into the war.
var ui := Control.new()
var shade := ColorRect.new()
var world := Node3D.new()
var page: Control
var cam := Camera3D.new()
var ships: Array = []
var fx: Fx
var t := 0.0
var mus: AudioStreamPlayer
var pick := {"mode": "supremacy", "map": "frost", "side": 0, "size": 20}
var who := "assault"
var doll: Doll3
var info: VBoxContainer
var stack: Array = []
var hint: Label
var bolts: Array = []
func _ready() -> void:
	Ui.fonts()
	Snd.buses()
	G.hold_mouse(false)
	_scene()
	var cl := CanvasLayer.new()
	add_child(cl)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.theme = Ui.theme()
	cl.add_child(ui)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	mus = AudioStreamPlayer.new()
	mus.bus = "Music"
	mus.stream = Snd.get_("mus_menu")
	add_child(mus)
	if mus.stream: mus.play()
	home()
func _scene() -> void:
	add_child(world)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	var sk := ShaderMaterial.new()
	sk.shader = load("res://shaders/sky.gdshader")
	sk.set_shader_parameter("noi", G.noi)
	for q: Array in [["top", Color(0.004, 0.005, 0.012)], ["hor", Color.BLACK], ["cloud", -1.0], ["stars", 1.0], ["neb", Color(0.05, 0.07, 0.16)], ["neb2", Color(0.02, 0.10, 0.13)], ["planet", Vector4(0.55, -0.22, -0.85, 0.52)], ["pcol", Color(0.12, 0.30, 0.45)], ["pcol2", Color(0.32, 0.30, 0.24)], ["ring", 1.0], ["sunc", Color(1, 0.9, 0.75)], ["war", 1.2]]: sk.set_shader_parameter(q[0], q[1])
	var s := Sky.new()
	s.sky_material = sk
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	s.radiance_size = Sky.RADIANCE_SIZE_128
	e.environment.sky = s
	e.environment.background_mode = Environment.BG_SKY
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.3, 0.4, 0.6)
	e.environment.ambient_light_energy = 0.4
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.glow_enabled = true
	e.environment.glow_intensity = 0.6
	world.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-24, 118, 0)
	l.light_energy = 2.8
	l.light_color = Color(1, 0.93, 0.82)
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 500
	world.add_child(l)
	fx = Fx.new()
	world.add_child(fx)
	for k in 2:
		var g := Geo.new()
		g.solid = false
		Vehicle.capital_shape(g, 190.0, k, Color(0.95, 0.96, 0.98) if k == 0 else Color(0.42, 0.42, 0.47), Vehicle.pal(k)[2])
		var m := Kit.inst(g.mesh(), G.mat("surf"))
		m.position = Vector3(40, -4, -120) if k == 0 else Vector3(230, 40, -420)
		m.rotation.y = 0.9 if k == 0 else 2.4
		world.add_child(m)
		ships.append([m, k, 0.0])
	for i in 7:
		var v := Vehicle.new()
		v.kind = "fighter" if i % 2 == 0 else "interceptor"
		v.side = i % 2
		v.d = Data.VEH[v.kind]
		v.k = "fly"
		v.body = Node3D.new()
		v.add_child(v.body)
		v._shape()
		world.add_child(v)
		ships.append([v, i % 2, i * 1.37])
	G.mat("surf").set_shader_parameter("cover", Color(0, 0, 0, 0))
	G.mat("surf").set_shader_parameter("wet", 0.0)
	world.add_child(cam)
	cam.far = 3000
	cam.fov = 50
	cam.current = true
	Look.apply(get_viewport(), e.environment, l)
func _process(dt: float) -> void:
	t += dt
	fx.tick(dt)
	_update_text()
	cam.look_at_from_position(Vector3(-30 + sin(t * 0.05) * 14, 14 + sin(t * 0.07) * 5, 40), Vector3(20, 0, -90))
	(ships[0][0] as Node3D).position.x = 40 + sin(t * 0.03) * 8
	for i in range(2, ships.size()):
		var a: float = t * 0.32 + ships[i][2]
		var n: Node3D = ships[i][0]
		var f := func(u: float) -> Vector3: return Vector3(cos(u) * 95 + 30 + sin(u * 2.3 + i) * 20, 12 + sin(u * 1.7 + i) * 24, -120 + sin(u) * 85)
		var p: Vector3 = f.call(a)
		var q: Vector3 = f.call(a + 0.03)
		n.global_transform = Transform3D(Basis.looking_at(q - p, Vector3.UP) * Basis(Vector3.BACK, sin(a * 2.0) * 0.7), p)
		fx.put("glow", p - (q - p).normalized() * 4.0, Vector3.ZERO, 1.2, Vehicle.pal(ships[i][1])[2])
		if randf() < dt * 1.4: bolts.append([p, (q - p).normalized() * 230.0, G.BOLT[ships[i][1]], 1.2])
	for i in range(bolts.size() - 1, -1, -1):
		var b: Array = bolts[i]
		b[0] += b[1] * dt
		b[3] -= dt
		fx.put("spark", b[0], b[1] * 0.4, 0.5, b[2])
		if b[3] < 0:
			if randf() < 0.18: fx.boom(b[0], randf_range(3, 9))
			bolts.remove_at(i)
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and stack.size() > 0 or e is InputEventJoypadButton and e.is_action_pressed("crouch") and stack.size() > 0:
		get_viewport().set_input_as_handled()
		back()
func back() -> void:
	Beep.go("click")
	var f: Callable = stack.pop_back()
	f.call()
	stack.erase(f)
func sheet(title: String, under := "") -> VBoxContainer:  # a clean page
	if page: page.queue_free()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k: String in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 64)
	for k: String in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, 44)
	ui.add_child(m)
	shade.color = Color(0, 0.012, 0.03, 0.66)
	page = m
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	if stack.size() > 0: h.add_child(Ui.btn("‹  Back", back, 18))
	h.add_child(Ui.lab(title, 38, Color.WHITE, true))
	if under != "":
		var u := Ui.lab(under, 18, Color(0.7, 0.85, 1))
		u.size_flags_vertical = Control.SIZE_SHRINK_END
		h.add_child(u)
	m.modulate.a = 0
	m.create_tween().tween_property(m, "modulate:a", 1.0, 0.25)
	return v
func open_(f: Callable, from: Callable) -> void:
	stack.append(from)
	f.call()
func home() -> void:
	stack.clear()
	shade.color = Color(0, 0.012, 0.03, 0.12)
	if page: page.queue_free()
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(all)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 84)
	m.add_theme_constant_override("margin_top", 70)
	m.add_theme_constant_override("margin_bottom", 40)
	m.add_theme_constant_override("margin_right", 60)
	all.add_child(m)
	_update_bar(all)
	page = all
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.add_child(v)
	var tt := Ui.lab("GALACTIC OVERRUN", 92, Color(0.93, 0.98, 1), true)
	tt.add_theme_constant_override("shadow_offset_y", 4)
	tt.add_theme_color_override("font_shadow_color", Color(0.1, 0.5, 0.8, 0.7))
	v.add_child(tt)
	v.add_child(Ui.lab("The galaxy has been overrun. Take it back.", 24, Ui.GOLD))
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	v.add_child(gap)
	var first: Button
	for q: Array in [["Quick battle", play], ["Campaign", camp], ["Stand together", coop], ["Multiplayer", multi], ["Fighters and gear", gear], ["Your progress", deeds], ["Settings", opts], ["Leave the game", func() -> void: G.main.leave()]]:
		var f: Callable = q[1]
		var b := Ui.btn(q[0], func() -> void: open_(f, home) if q[0] != "Leave the game" else f.call(), 25, 400)
		if q[0] == "Multiplayer": b.icon = Ui.sign_("people")
		v.add_child(b)
		if first == null: first = b
	var lv := G.level(G.prog.xp)
	v.add_child(Ui.lab("%s   Level %d   %d of %d points" % [G.cfg.name, lv, G.prog.xp, G.level_at(lv + 1)], 16, Color(0.75, 0.88, 1)))
	if not G.testing(): first.grab_focus()
func _choice(v: Container, l: Array, cur: Variant, f: Callable, w := 0.0, s := 18) -> void:  # [value, text]
	for q: Array in l:
		var b := Ui.btn(q[1], func() -> void: f.call(q[0]), s, w)
		b.toggle_mode = true
		b.set_pressed_no_signal(q[0] == cur)
		v.add_child(b)
func play() -> void:
	var v := sheet("Quick battle", "You and an army of computer fighters. No internet needed.")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 340
	h.add_child(a)
	a.add_child(Ui.lab("Battle", 20, Ui.GOLD, true))
	_choice(a, Data.MODES.keys().filter(func(k: String) -> bool: return k != "coop").map(func(k: String) -> Array: return [k, Data.MODES[k].n]), pick.mode, func(k: String) -> void:
		pick.mode = k
		pick.size = Data.MODES[k].size
		if not pick.map in Data.MODES[k].maps: pick.map = Data.MODES[k].maps[0]
		play())
	var b := VBoxContainer.new()
	b.custom_minimum_size.x = 340
	h.add_child(b)
	b.add_child(Ui.lab("Place", 20, Ui.GOLD, true))
	_choice(b, Data.MODES[pick.mode].maps.map(func(k: String) -> Array: return [k, Data.MAPS[k].n]), pick.map, func(k: String) -> void:
		pick.map = k
		play())
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pc)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 12)
	pc.add_child(c)
	c.add_child(Ui.lab(Data.MAPS[pick.map].n, 32, Color.WHITE, true))
	c.add_child(Ui.lab(Data.MAPS[pick.map].t, 18, Color(0.75, 0.88, 1)))
	var x := Ui.lab(Data.MODES[pick.mode].txt, 18, Color(1, 1, 1, 0.85))
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(x)
	c.add_child(Ui.lab("Your side", 16, Ui.GOLD, true))
	var s := HBoxContainer.new()
	c.add_child(s)
	_choice(s, [[0, Data.SIDES[0]], [1, Data.SIDES[1]]], pick.side, func(k: int) -> void:
		pick.side = k
		play())
	if pick.mode != "showdown":
		c.add_child(Ui.lab("Size of the battle", 16, Ui.GOLD, true))
		s = HBoxContainer.new()
		c.add_child(s)
		_choice(s, [[8, "8 v 8"], [12, "12 v 12"], [16, "16 v 16"], [20, "20 v 20"], [32, "32 v 32"]], pick.size, func(k: int) -> void:
			pick.size = k
			play())
	c.add_child(Ui.lab("Difficulty", 16, Ui.GOLD, true))
	s = HBoxContainer.new()
	c.add_child(s)
	_choice(s, [[0, "Recruit"], [1, "Soldier"], [2, "Old hand"], [3, "Legend"]], G.cfg.diff, func(k: int) -> void:
		G.cfg.diff = k
		G.save_all()
		play())
	var go := Ui.btn("START THE BATTLE", func() -> void: G.main.battle(pick.duplicate()), 28)
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(go)
	if not G.testing(): go.grab_focus()
func camp() -> void:
	var v := sheet("Campaign", "The Midnight Sun")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	for i in Data.CAMP.size():
		var m: Dictionary = Data.CAMP[i]
		var on: bool = i <= G.prog.camp
		var w: String = Data.HEROES[m.who].n if Data.HEROES.has(m.who) else Data.CLASSES[m.who].n if Data.CLASSES.has(m.who) else Data.VEH[m.who].n
		var b := Ui.btn("%d.  %s%s\n%s, as %s" % [i + 1, m.n, "   ✔" if i < G.prog.camp else "", Data.MAPS[m.map].n, w] if on else "%d.  Not open yet\nFinish the mission before" % (i + 1), func() -> void: G.main.mission(i), 21, 700)
		b.custom_minimum_size.y = 92
		b.disabled = not on
		g.add_child(b)
func coop() -> void:
	var v := sheet("Stand together", "Eight waves. Alone with three computer friends, or with people over the net.")
	_choice(v, Data.MODES.coop.maps.map(func(k: String) -> Array: return [k, "%s   %s" % [Data.MAPS[k].n, Data.MAPS[k].t]]), "", func(k: String) -> void: G.main.battle({"mode": "coop", "map": k, "side": 0, "size": 4}), 560, 22)
func multi() -> void:
	var v := sheet("Multiplayer", "Join somebody, or let others join you.")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	v.add_child(h)
	var b := VBoxContainer.new()
	b.custom_minimum_size.x = 700
	b.add_theme_constant_override("separation", 9)
	h.add_child(b)
	b.add_child(Ui.lab("Open lobbies", 24, Ui.GOLD, true))
	var st := Ui.lab("Looking ...", 17, Color(0.8, 0.9, 1))
	b.add_child(st)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 400
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b.add_child(sc)
	var ql := VBoxContainer.new()
	ql.name = "Lobbies"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(ql)
	hint = Ui.lab("", 19, Color(1, 0.7, 0.5))
	b.add_child(hint)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 420
	a.add_theme_constant_override("separation", 9)
	h.add_child(a)
	a.add_child(Ui.lab("Open your own", 24, Ui.GOLD, true))
	var om := OptionButton.new()
	for k: String in Data.MODES: om.add_item(Data.MODES[k].n)
	om.selected = Data.MODES.keys().find(pick.mode)
	a.add_child(om)
	var op := OptionButton.new()
	a.add_child(op)
	var fill := func() -> void:
		op.clear()
		for k: String in Data.MODES[Data.MODES.keys()[om.selected]].maps: op.add_item(Data.MAPS[k].n)
	fill.call()
	om.item_selected.connect(func(_i: int) -> void: fill.call())
	var go := Ui.btn("Start with an open lobby", func() -> void:
		var k: String = Data.MODES.keys()[om.selected]
		G.main.host({"mode": k, "map": Data.MODES[k].maps[op.selected], "side": 0, "size": mini(16, Data.MODES[k].size)}), 22)
	go.icon = Ui.sign_("people")
	a.add_child(go)
	var x := Ui.lab("In any battle: press Escape and turn the lobby on.", 17, Color(0.8, 0.9, 1))
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.add_child(x)
	a.add_child(Ui.lab("Or type an address", 16, Color(1, 1, 1, 0.6)))
	var e := LineEdit.new()
	e.placeholder_text = "192.168.1.20"
	a.add_child(e)
	a.add_child(Ui.btn("Join this address", func() -> void: if e.text.strip_edges() != "": G.main.join(e.text.strip_edges()), 17))
	_look(ql, st)
func _look(ql: VBoxContainer, st: Label) -> void:  # the list renews itself as long as the page is open
	var was := "?"
	while is_instance_valid(ql) and ql.is_inside_tree():
		var near: Array = await Lobby.find(self)
		if not is_instance_valid(self) or not is_inside_tree(): return
		var wide: Variant = await Relay.lobbies(self)
		if not is_instance_valid(ql) or not ql.is_inside_tree(): return
		var l := Lobby.join_lists(near, wide if wide is Array else [])
		st.text = ("No open lobby at the moment. This list renews itself." if l.is_empty() else "%d open. Click one to join." % l.size()) + ("" if wide is Array else "\nThe internet list is closed. Only your home network is shown.")
		if str(l) != was:
			was = str(l)
			Ui.wipe(ql)
			for q: Dictionary in l:
				var old: bool = q.ver != Net.VER
				var full: bool = q.people >= q.max
				var o := Ui.btn("%s's lobby    %d of %d people%s\n%s, %s" % [q.name, q.people, q.max, "   FULL" if full else "   other version, press Update" if old else "", Data.MODES[q.mode].n, Data.MAPS[q.map].n], func() -> void: G.main.join(q.ip, q.id, q.name + "'s lobby"), 20)
				o.icon = Ui.sign_("people")
				o.disabled = old or full
				ql.add_child(o)
		await get_tree().create_timer(3.0).timeout
var up_b: Button
var up_l: Label
func _update_bar(m: Control) -> void:  # at the bottom of the first screen
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -40
	h.offset_bottom = -30
	h.add_theme_constant_override("separation", 16)
	m.add_child(h)
	up_l = Ui.lab("", 18, Color(0.8, 0.92, 1))
	h.add_child(up_l)
	up_b = Ui.btn("Update", func() -> void: if G.main and G.main.up: G.main.up.start(), 24)
	up_b.icon = Ui.sign_("down")
	h.add_child(up_b)
func _update_text() -> void:
	if up_b == null or not is_instance_valid(up_b) or G.main == null or G.main.up == null: return
	var u: Updater = G.main.up
	up_l.text = u.say if u.say != "" else "Version %s" % u.version()
	up_b.disabled = u.busy
	up_b.text = "Update  %d %%" % (u.part * 100) if u.part >= 0 else "Update"
func gear() -> void:
	var v := sheet("Fighters and gear")
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = 290
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(l)
	for q: Array in [["Soldiers", Data.CLASSES], ["Champions and rivals", Data.HEROES], ["Vehicles", Data.VEH]]:
		l.add_child(Ui.lab(q[0], 17, Ui.GOLD, true))
		for k: String in q[1]: l.add_child(Ui.btn(q[1][k].n, func() -> void:
			who = k
			_gear(), 17))
	doll = Doll3.new()
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(doll)
	var s2 := ScrollContainer.new()
	s2.custom_minimum_size.x = 500
	s2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(s2)
	info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 7)
	s2.add_child(info)
	_gear()
func _say(t: String, s := 16, c := Color(0.82, 0.91, 1)) -> void:
	var l := Ui.lab(t, s, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(l)
func _gear() -> void:
	Ui.wipe(info)
	var ld: Dictionary = G.prog.load.get(who, {})
	var save := func() -> void:
		G.prog.load[who] = ld
		G.save_all()
		_gear()
	if Data.CLASSES.has(who):
		var d: Dictionary = Data.CLASSES[who]
		var lv := G.level(G.prog.cls.get(who, 0))
		var gn: String = ld.get("gun", {"assault": "lancer", "heavy": "anvil", "officer": "argent", "specialist": "longwatch"}[who])
		var sk: String = G.prog.skin.get(who, "")
		doll.show_(who, 0, gn, sk)
		_say("%s   Level %d" % [d.n, lv], 28, Color.WHITE)
		_say(d.txt)
		for a: String in d.ab: info.add_child(Abil.new(a))
		_say("Weapon", 18, Ui.GOLD)
		for k: String in Data.GUNS:
			var q: Dictionary = Data.GUNS[k]
			if q.get("cls", "") != who: continue
			_opt("%s   %s" % [q.n, q.txt], q.lv, lv, gn == k, func() -> void:
				ld["gun"] = k
				save.call())
		_say("Attachment (two at most)", 18, Ui.GOLD)
		var ms: Array = ld.get("mods", [])
		for k: String in Data.MODS: _opt("%s   %s" % [Data.MODS[k].n, Data.MODS[k].txt], Data.MODS[k].lv, lv, k in ms, func() -> void:
			if k in ms: ms.erase(k)
			else:
				ms.append(k)
				if ms.size() > 2: ms.pop_front()
			ld["mods"] = ms
			save.call())
		_cards(ld, lv, save)
		_say("Armour colour", 18, Ui.GOLD)
		for q: Array in Data.SKINS: _opt(q[0], q[1], G.level(G.prog.xp), sk == q[0] or sk == "" and q[1] == 1, func() -> void:
			G.prog.skin[who] = q[0]
			save.call())
		_say("Emote (key %s)" % G.key_name("emote"), 18, Ui.GOLD)
		for i in Data.EMOTES.size(): _opt(Data.EMOTES[i][0], Data.EMOTES[i][1], G.level(G.prog.xp), G.prog.emote == i, func() -> void:
			G.prog.emote = i
			save.call()
			if doll.rig: doll.rig.play(["cast", "throw", "push", "pull", "cut1"][i], 1.2))
	elif Data.HEROES.has(who):
		var d: Dictionary = Data.HEROES[who]
		var lv := G.level(G.prog.hero.get(who, 0))
		doll.show_(who, d.side)
		_say(d.n, 30, d.col.lerp(Color.WHITE, 0.35))
		_say("%s   %s   Level %d" % [d.t, Data.SIDES[d.side], lv], 17, Ui.GOLD)
		_say(d.story, 18, Color.WHITE)
		_say(d.mood + ". " + d.about + ".")
		_say("“%s”" % d.lines[0], 17, d.col.lerp(Color.WHITE, 0.5))
		info.add_child(Ui.btn("Hear the voice", func() -> void:
			Beep.go("v/%s_%d" % [who, randi() % 4])
			if doll.rig: doll.rig.play("cast" if not d.wp in Soldier.BLADES else "cut0", 0.9), 16))
		for a: String in d.ab + [d.ult]: info.add_child(Abil.new(a))
		_cards(ld, lv, save)
	else:
		var d: Dictionary = Data.VEH[who]
		doll.show_(who, 0)
		_say(d.n, 30, Color.WHITE)
		for q: Array in [["Health", d.hp / 6000.0], ["Speed", d.sp / 95.0], ["Damage", d.dmg / 200.0], ["Shots a second", d.rate / 13.0]]:
			_say(q[0])
			var p := ProgressBar.new()
			p.max_value = 1
			p.value = q[1]
			p.show_percentage = false
			p.custom_minimum_size.y = 10
			info.add_child(p)
		_say("Costs %d valour points" % d.cost, 17, Ui.GOLD)
func _cards(ld: Dictionary, lv: int, save: Callable) -> void:
	_say("Upgrade cards (three at most)", 18, Ui.GOLD)
	var cs: Array = ld.get("cards", [])
	for k: String in Data.CARDS: _opt("%s   %s" % [Data.CARDS[k].n, Data.CARDS[k].txt], Data.CARDS[k].lv, lv, k in cs, func() -> void:
		if k in cs: cs.erase(k)
		else:
			cs.append(k)
			if cs.size() > 3: cs.pop_front()
		ld["cards"] = cs
		save.call())
func _opt(x: String, need: int, lv: int, on: bool, f: Callable) -> void:
	var b := Ui.btn(x if lv >= need else "%s   opens at level %d" % [x.get_slice("   ", 0), need], f, 15)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.disabled = lv < need
	b.clip_text = true
	info.add_child(b)
func deeds() -> void:
	var lv := G.level(G.prog.xp)
	var v := sheet("Your progress", "Level %d" % lv)
	var p := ProgressBar.new()
	p.min_value = G.level_at(lv)
	p.max_value = G.level_at(lv + 1)
	p.value = G.prog.xp
	p.show_percentage = false
	p.custom_minimum_size = Vector2(600, 12)
	v.add_child(p)
	v.add_child(Ui.lab("Battles %d     Won %d     Enemies %d     Head shots %d     Champions %d     Vehicles %d     Posts %d     Bolts sent back %d     Best row %d" % [G.prog.played, G.prog.wins, G.prog.kills, G.prog.heads, G.prog.hkills, G.prog.vkills, G.prog.posts, G.prog.deflect, G.prog.best], 17, Color(0.85, 0.93, 1)))
	v.add_child(Ui.lab("Achievements   %d of %d" % [G.prog.ach.size(), Data.ACH.size()], 22, Ui.GOLD, true))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for k: String in Data.ACH:
		var on: bool = k in G.prog.ach
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(440, 66)
		pc.modulate.a = 1.0 if on else 0.5
		var x := VBoxContainer.new()
		x.add_theme_constant_override("separation", 0)
		pc.add_child(x)
		x.add_child(Ui.lab(("★  " if on else "") + Data.ACH[k][0], 18, Ui.GOLD if on else Color.WHITE, true))
		x.add_child(Ui.lab(Data.ACH[k][1], 14, Color(1, 1, 1, 0.75)))
		g.add_child(pc)
func opts() -> void:
	var v := sheet("Settings")
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(pc)
	pc.add_child(Options.new())
