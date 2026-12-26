class_name Deploy extends Control
# Between two lives: who to be, where to begin.
var pick := "assault"
var at := 0
var mate: Soldier
var doll: Doll3
var list: GridContainer
var info: VBoxContainer
var where: VBoxContainer
var go_: Button
var msg: Label
var tab := 0
var tabs: Array[Button] = []
var sig := ""
var cards: Array = []
func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.015, 0.03, 0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k: String in ["left", "right", "bottom"]: m.add_theme_constant_override("margin_" + k, 36)
	m.add_theme_constant_override("margin_top", 104)
	add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	m.add_child(h)
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 520
	l.add_theme_constant_override("separation", 10)
	h.add_child(l)
	l.add_child(Ui.lab("CHOOSE YOUR FIGHTER", 28, Ui.ICE, true))
	var th := HBoxContainer.new()
	l.add_child(th)
	for i in 3:
		var b := Ui.btn(["Soldiers", "Champions", "Vehicles"][i], func() -> void:
			tab = i
			fill(), 18, 168)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tabs.append(b)
		th.add_child(b)
	list = GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 8)
	list.add_theme_constant_override("v_separation", 8)
	l.add_child(list)
	doll = Doll3.new()
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(doll)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = 390
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pc)
	var r := VBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	pc.add_child(r)
	info = VBoxContainer.new()
	r.add_child(info)
	r.add_child(Ui.lab("WHERE TO BEGIN", 16, Ui.GOLD, true))
	where = VBoxContainer.new()
	r.add_child(where)
	msg = Ui.lab("", 16, Color(1, 0.6, 0.4))
	r.add_child(msg)
	go_ = Ui.btn("DEPLOY", deploy, 28)
	go_.alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(go_)
func open_() -> void:
	visible = true
	mate = null
	at = 0
	var md := G.b.rules.mode
	tab = 1 if md == "showdown" else 2 if md == "stars" else 0
	if md == "showdown": pick = G.b.rules.free_hero(G.b.my_side)
	elif md == "stars": pick = "fighter" if not Data.VEH.has(pick) else pick
	elif G.b.cfg.has("free") and not G.b.cfg.has("seen"):
		G.b.cfg["seen"] = true
		pick = G.b.cfg.free
	elif G.b.rules.cost(G.b.me, pick) != 0: pick = G.b.cfg.get("free", G.b.me.cls)
	if Data.HEROES.has(pick): tab = 1
	fill()
	G.hold_mouse(false)
	if not G.testing(): go_.grab_focus()
func close() -> void:
	visible = false
	G.hold_mouse(true)
func fill() -> void:
	Ui.wipe(list)
	cards.clear()
	for i in 3: tabs[i].set_pressed_no_signal(i == tab)
	var l: Array = Data.CLASSES.keys() if tab == 0 else Data.HEROES.keys().filter(func(k: String) -> bool: return Data.HEROES[k].side == G.b.my_side) if tab == 1 else Data.VEH.keys()
	for k: String in l:
		var c := G.b.rules.cost(G.b.me, k)
		var d: Dictionary = Data.CLASSES.get(k, Data.HEROES.get(k, Data.VEH.get(k, {})))
		var b := Ui.btn("%s\n%s" % [d.n, "Not in this battle" if c < 0 else "Free" if c == 0 else "%d valour points" % c], func() -> void:
			pick = k
			show_(), 17, 254)
		b.custom_minimum_size.y = 62
		b.toggle_mode = true
		cards.append([b, k])
		list.add_child(b)
	show_()
func show_() -> void:
	var s := G.b.my_side
	for c: Array in cards: (c[0] as Button).set_pressed_no_signal(c[1] == pick)
	doll.show_(pick, s, G.prog.load.get(pick, {}).get("gun", {"assault": "lancer", "heavy": "anvil", "officer": "argent", "specialist": "longwatch"}.get(pick, "")), G.prog.skin.get(pick, ""))
	Ui.wipe(info)
	if Data.CLASSES.has(pick):
		var d: Dictionary = Data.CLASSES[pick]
		info.add_child(Ui.lab(d.n, 26, Color.WHITE, true))
		_txt(d.txt)
		_abs(d.ab)
	elif Data.HEROES.has(pick):
		var d: Dictionary = Data.HEROES[pick]
		info.add_child(Ui.lab(d.n, 26, d.col.lerp(Color.WHITE, 0.4), true))
		_txt("%s. %s." % [d.t, d.about])
		_abs(d.ab + [d.ult])
	else:
		var d: Dictionary = Data.VEH[pick]
		info.add_child(Ui.lab(d.n, 26, Color.WHITE, true))
		_txt("Health %d, speed %d, damage %d" % [d.hp, d.sp, d.dmg])
func _txt(t: String) -> void:
	var l := Ui.lab(t, 16, Color(0.8, 0.9, 1))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 340
	info.add_child(l)
func _abs(a: Array) -> void:
	for k: String in a: info.add_child(Abil.new(k))
func _process(_dt: float) -> void:
	if not visible or G.b == null or G.b.me == null: return
	var b := G.b
	var l := b.rules.places_for(b.my_side)
	var pals := b.men.filter(func(m: Soldier) -> bool: return m.side == b.my_side and m.squad == b.me.squad and m != b.me and not m.dead and m.veh == null)
	var s := str([l.map(func(q: Array) -> String: return q[0]), pals.map(func(m: Soldier) -> int: return m.id), at, mate.id if mate else 0, b.rules.mode])
	if s != sig:
		sig = s
		Ui.wipe(where)
		if b.rules.mode != "stars":
			for i in l.size():
				var x := Ui.btn(l[i][0], func() -> void:
					at = i
					mate = null
					sig = "", 16)
				x.toggle_mode = true
				x.set_pressed_no_signal(i == at and mate == null)
				where.add_child(x)
			for m: Soldier in pals:
				var x := Ui.btn("With %s of your squad" % m.name_, func() -> void:
					mate = m
					sig = "", 16)
				x.toggle_mode = true
				x.set_pressed_no_signal(mate == m)
				where.add_child(x)
	var c := b.rules.cost(b.me, pick)
	go_.disabled = b.me.wait_t > 0 or c < 0 or b.me.bp < c
	go_.text = "DEPLOY" if b.me.wait_t <= 0 else "READY IN %d" % ceili(b.me.wait_t)
	msg.text = "You have %d valour points" % b.me.bp if c <= b.me.bp else "%d more valour points needed" % (c - b.me.bp)
func deploy() -> void:
	var b := G.b
	var e := b.rules.deploy(b.me, pick, at, mate) if b.net == null or b.net.host else b.net.ask(pick, at, mate)
	if e != "":
		msg.text = e
		Beep.go("deny")
		return
	if Data.HEROES.has(pick): Prog.earn("hero")
	close()
