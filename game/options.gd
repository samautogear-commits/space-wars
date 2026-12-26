class_name Options extends VBoxContainer
# All settings, for the main menu and for the pause.
var tab := 0
var body: VBoxContainer
var heads: Array[Button] = []
var listen := ""
var lb: Button
signal changed
func _ready() -> void:
	theme = Ui.theme()
	add_theme_constant_override("separation", 10)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	add_child(h)
	for i in 5:
		var b := Ui.btn(["Picture", "Details", "Game", "Sound", "Keys"][i], func() -> void: go(i), 18, 118)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.toggle_mode = true
		heads.append(b)
		h.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(660, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 7)
	sc.add_child(body)
	go(0)
func row(t: String, c: Control) -> void:
	var h := HBoxContainer.new()
	var l := Ui.lab(t, 18, Color(0.85, 0.93, 1))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	c.custom_minimum_size = Vector2(300, 36)
	h.add_child(c)
	body.add_child(h)
func pick(t: String, l: Array, v: int, f: Callable) -> void:
	var o := OptionButton.new()
	for x: Variant in l: o.add_item(str(x))
	o.selected = clampi(v, 0, l.size() - 1)
	o.item_selected.connect(func(i: int) -> void:
		Beep.go("click")
		f.call(i)
		_save())
	row(t, o)
func tick_(t: String, k: String) -> void:
	var c := CheckButton.new()
	c.button_pressed = bool(G.cfg[k])
	c.toggled.connect(func(on: bool) -> void:
		G.cfg[k] = on
		Beep.go("click")
		_save())
	row(t, c)
func slide(t: String, k: String, a: float, z: float, st: float, show_ := "%.2f") -> void:
	var h := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = a
	s.max_value = z
	s.step = st
	s.value = float(G.cfg[k])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Ui.lab(show_ % s.value, 16, Ui.GOLD)
	l.custom_minimum_size.x = 56
	s.value_changed.connect(func(v: float) -> void:
		G.cfg[k] = v
		l.text = show_ % v
		_save())
	h.add_child(s)
	h.add_child(l)
	row(t, h)
func _save() -> void:
	G.save_all()
	Snd.volumes()
	changed.emit()
	if G.b and G.b.map: G.b.map.env.tonemap_exposure = 1.12 * G.cfg.bright
func _look() -> void:
	Look.window()
	if G.b and G.b.map: Look.apply(G.b.get_viewport(), G.b.map.env, G.b.map.sun)
func go(i: int) -> void:
	tab = i
	listen = ""
	for k in 5: heads[k].set_pressed_no_signal(k == i)
	Ui.wipe(body)
	var c := G.cfg
	match i:
		0:
			pick("Quality", Look.SETS, c.quality, func(v: int) -> void:
				Look.preset(v)
				_look())
			pick("Window", ["Window", "Full screen", "Full screen, exclusive"], c.full, func(v: int) -> void:
				c.full = v
				_look())
			pick("Window size", ["Automatic", "1280 x 720", "1600 x 900", "1920 x 1080", "2560 x 1440", "3840 x 2160"], c.res, func(v: int) -> void:
				c.res = v
				_look())
			pick("Frames per second", ["No limit", "30", "60", "90", "120", "144", "240"], c.fps, func(v: int) -> void:
				c.fps = v
				_look())
			tick_("Wait for the screen (V-Sync)", "vsync")
			pick("Upscaling", ["Plain", "AMD FSR 1", "AMD FSR 2.2"], c.upscale, func(v: int) -> void:
				c.upscale = v
				_look())
			slide("Render size", "scale", 0.5, 1.0, 0.05)
			slide("Brightness", "bright", 0.6, 1.6, 0.05)
			slide("Field of view", "fov", 60, 110, 1, "%d")
		1:
			for k: String in Look.KEYS: pick(Look.KEYS[k][0], Look.KEYS[k][1], Look.v(k), func(v: int) -> void:
				c[k] = v
				_look())
			body.add_child(Ui.lab("Some details change fully in the next battle.", 14, Color(1, 1, 1, 0.55)))
		2:
			pick("Difficulty", ["Recruit", "Soldier", "Old hand", "Legend"], c.diff, func(v: int) -> void: c.diff = v)
			pick("View", ["First person", "Third person"], int(c.third), func(v: int) -> void: c.third = v == 1)
			slide("Mouse speed", "sens", 0.2, 3.0, 0.05)
			slide("Pad speed", "pad_sens", 0.2, 3.0, 0.05)
			tick_("Turn up and down round", "invert")
			tick_("Pad helps with aiming", "aim_help")
			slide("Camera shake", "shake", 0.0, 1.5, 0.1)
			tick_("Words on the screen when somebody speaks", "subs")
			tick_("Voices", "speak")
			var e := LineEdit.new()
			e.text = c.name
			e.max_length = 16
			e.text_changed.connect(func(x: String) -> void:
				c.name = x if x.strip_edges() != "" else "Commander"
				_save())
			row("Your name", e)
		3:
			for a: Array in [["All", "master"], ["Music", "music"], ["Weapons and world", "sfx"], ["Voices", "voice"]]: slide(a[0], a[1], 0, 1, 0.05)
		4:
			body.add_child(Ui.lab("Press a button, then the new key. A pad works by itself: Xbox and PlayStation.", 14, Color(1, 1, 1, 0.6)))
			for a: String in G.ACTS:
				var b := Button.new()
				b.text = G.key_name(a)
				b.pressed.connect(func() -> void:
					if lb and is_instance_valid(lb) and listen != "": lb.text = G.key_name(listen)
					listen = a
					lb = b
					b.text = "Press a key ...")
				row(G.ACTS[a][0], b)
			row("", Ui.btn("Back to the first keys", func() -> void:
				c.keys = {}
				G.bind_keys()
				_save()
				go(4)))
func _input(e: InputEvent) -> void:
	if listen == "" or not is_visible_in_tree(): return
	var k := 0
	if e is InputEventKey and (e as InputEventKey).pressed: k = (e as InputEventKey).physical_keycode
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed: k = -(e as InputEventMouseButton).button_index
	if k == 0: return
	get_viewport().set_input_as_handled()
	for a: String in G.ACTS:  # nobody else keeps this key
		var cur: int = G.cfg.keys.get(a, G.ACTS[a][1] if G.ACTS[a][1] else -G.ACTS[a][2])
		if cur == k and a != listen: G.cfg.keys[a] = G.cfg.keys.get(listen, G.ACTS[listen][1] if G.ACTS[listen][1] else -G.ACTS[listen][2])
	G.cfg.keys[listen] = k
	listen = ""
	G.bind_keys()
	_save()
	go.call_deferred(4)
