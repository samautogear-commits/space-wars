class_name Ui
# Letters, colours and small drawings that the menu and the battle share.
const ICE := Color(0.62, 0.90, 1.0)
const GOLD := Color(1.0, 0.80, 0.36)
const INK := Color(0.018, 0.035, 0.055)
static var F: Font
static var FB: Font
static func fonts() -> void:
	if F: return
	var a := SystemFont.new()
	a.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	a.font_weight = 400
	a.multichannel_signed_distance_field = false
	var b := SystemFont.new()
	b.font_names = PackedStringArray(["Bahnschrift", "Segoe UI Semibold", "Arial"])
	b.font_weight = 700
	F = a
	FB = b
static func text(c: CanvasItem, p: Vector2, t: String, s: int, col := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, bold := false, w := -1.0) -> void:
	var f := FB if bold else F
	var x := p.x
	if w < 0 and al != HORIZONTAL_ALIGNMENT_LEFT:
		var ln := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		x -= ln * (0.5 if al == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	c.draw_string(f, Vector2(x, p.y) + Vector2(1, 1.5), t, HORIZONTAL_ALIGNMENT_LEFT if w < 0 else al, w, s, Color(0, 0, 0, 0.65 * col.a))
	c.draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT if w < 0 else al, w, s, col)
static func cut(r: Rect2, k := 10.0) -> PackedVector2Array:  # a box with two corners taken off
	var a := r.position
	var z := r.end
	return PackedVector2Array([Vector2(a.x + k, a.y), Vector2(z.x, a.y), Vector2(z.x, z.y - k), Vector2(z.x - k, z.y), Vector2(a.x, z.y), Vector2(a.x, a.y + k)])
static func panel(c: CanvasItem, r: Rect2, col := Color(0.02, 0.045, 0.07, 0.72), line := Color(0.62, 0.9, 1.0, 0.25), k := 10.0) -> void:
	if r.size.x < 30 or r.size.y < 12: return
	var p := cut(r, k)
	c.draw_colored_polygon(p, col)
	p.append(p[0])
	c.draw_polyline(p, line, 1.2, true)
static func bar(c: CanvasItem, r: Rect2, v: float, col: Color, back := Color(0, 0, 0, 0.5)) -> void:
	if not is_finite(v): v = 0.0
	c.draw_rect(r, back)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), col)
const KIND := {"frag": 0, "impact": 0, "bombs": 0, "trap": 0, "flash": 7, "scatter": 5, "dart": 3, "scan": 3, "mark": 3, "bulwark": 1, "wall": 1, "dome": 1, "u_fort": 1, "aura": 4, "rally": 4, "overdrive": 6, "focus": 3, "turret": 5, "push": 8, "pull": 8, "stasis": 8, "u_quake": 8, "dash": 2, "hurl": 2, "whirl": 2, "u_blades": 2, "slam": 7, "charge": 6, "fan": 5, "u_barrage": 5, "rockets": 9, "strike": 9, "u_strike": 9, "flame": 10, "orbs": 10, "arc": 11, "drain": 11, "beam": 11, "u_nova": 7, "cloak": 12, "heal": 4, "jet": 6}
static func icon(c: CanvasItem, p: Vector2, r: float, a: String, col: Color) -> void:
	var L := func(pts: Array, w := 2.4) -> void:
		var q := PackedVector2Array()
		for x: Vector2 in pts: q.append(p + x * r)
		c.draw_polyline(q, col, w * r / 16.0, true)
	var w := 2.4 * r / 16.0
	match KIND.get(a, 7):
		0:
			c.draw_arc(p + Vector2(0, 0.15) * r, r * 0.55, 0, TAU, 24, col, w, true)
			L.call([Vector2(-0.2, -0.42), Vector2(-0.2, -0.7), Vector2(0.35, -0.7), Vector2(0.55, -0.4)])
			c.draw_circle(p + Vector2(0, 0.15) * r, r * 0.16, col)
		1: L.call([Vector2(0, -0.8), Vector2(0.65, -0.5), Vector2(0.55, 0.3), Vector2(0, 0.85), Vector2(-0.55, 0.3), Vector2(-0.65, -0.5), Vector2(0, -0.8)])
		2:
			L.call([Vector2(-0.6, 0.7), Vector2(0.7, -0.75)], 4.0)
			L.call([Vector2(-0.65, 0.25), Vector2(-0.2, 0.7)])
			c.draw_arc(p, r * 0.8, -2.6, -1.1, 14, Color(col, 0.6), w, true)
		3:
			c.draw_arc(p, r * 0.55, 0, TAU, 24, col, w, true)
			for i in 4: L.call([Vector2.from_angle(i * PI / 2) * 0.4, Vector2.from_angle(i * PI / 2) * 0.9])
		4:
			L.call([Vector2(0, -0.7), Vector2(0, 0.7)], 5.0)
			L.call([Vector2(-0.7, 0), Vector2(0.7, 0)], 5.0)
		5:
			for y: float in [-0.4, 0.0, 0.4]: L.call([Vector2(-0.7, y), Vector2(0.4 + absf(y) * -0.4, y)], 3.0)
			L.call([Vector2(0.3, -0.7), Vector2(0.85, 0), Vector2(0.3, 0.7)])
		6: for x: float in [0.45, -0.1, -0.65]: L.call([Vector2(-0.6, x + 0.25), Vector2(0, x - 0.2), Vector2(0.6, x + 0.25)], 3.0)
		7: for i in 8: L.call([Vector2.from_angle(i * PI / 4) * 0.28, Vector2.from_angle(i * PI / 4) * (0.85 if i % 2 == 0 else 0.6)], 3.0)
		8:
			for i in 3: c.draw_arc(p + Vector2(-0.6, 0) * r, r * (0.45 + i * 0.38), -0.8, 0.8, 14, Color(col, 1.0 - i * 0.22), w * 1.2, true)
			c.draw_circle(p + Vector2(-0.6, 0) * r, r * 0.16, col)
		9:
			for x: float in [-0.45, 0.0, 0.45]:
				L.call([Vector2(x, 0.7), Vector2(x, -0.45)], 3.0)
				L.call([Vector2(x - 0.17, -0.3), Vector2(x, -0.75), Vector2(x + 0.17, -0.3)])
		10: L.call([Vector2(0, 0.8), Vector2(-0.5, 0.35), Vector2(-0.4, -0.15), Vector2(-0.1, 0.05), Vector2(0.05, -0.8), Vector2(0.5, -0.05), Vector2(0.45, 0.45), Vector2(0, 0.8)])
		11: L.call([Vector2(0.25, -0.85), Vector2(-0.35, 0.1), Vector2(0.15, 0.1), Vector2(-0.2, 0.85)], 3.4)
		12:
			c.draw_arc(p, r * 0.6, 0, TAU, 20, Color(col, 0.45), w, true)
			L.call([Vector2(-0.8, 0.6), Vector2(0.8, -0.6)])
static var th: Theme
static func box(c: Color, line := Color(0, 0, 0, 0), w := 0, pad := 12, skew := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = line
	s.set_border_width_all(w)
	s.content_margin_left = pad + 4
	s.content_margin_right = pad + 4
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.skew = Vector2(skew, 0)
	s.set_corner_radius_all(3)
	s.anti_aliasing = true
	return s
static func theme() -> Theme:
	if th: return th
	fonts()
	th = Theme.new()
	th.default_font = F
	th.default_font_size = 18
	for k: String in ["Button", "OptionButton", "CheckButton", "MenuButton"]:
		th.set_stylebox("normal", k, box(Color(0.03, 0.07, 0.11, 0.72), Color(0.6, 0.9, 1, 0.16), 1))
		th.set_stylebox("hover", k, box(Color(0.10, 0.26, 0.36, 0.88), Color(0.6, 0.9, 1, 0.75), 1))
		th.set_stylebox("pressed", k, box(Color(0.16, 0.42, 0.55, 0.95), Color(0.7, 0.95, 1, 0.95), 1))
		th.set_stylebox("hover_pressed", k, box(Color(0.18, 0.46, 0.60, 0.95), Color(0.8, 1, 1, 1), 1))
		th.set_stylebox("disabled", k, box(Color(0.03, 0.05, 0.07, 0.5), Color(1, 1, 1, 0.05), 1))
		var f := box(Color(0, 0, 0, 0), GOLD, 2)
		th.set_stylebox("focus", k, f)
		th.set_color("font_color", k, Color(0.88, 0.95, 1))
		th.set_color("font_hover_color", k, Color.WHITE)
		th.set_color("font_pressed_color", k, Color.WHITE)
		th.set_color("font_focus_color", k, Color.WHITE)
		th.set_color("font_disabled_color", k, Color(1, 1, 1, 0.32))
		th.set_font("font", k, FB)
	th.set_stylebox("panel", "PanelContainer", box(Color(0.015, 0.04, 0.065, 0.80), Color(0.6, 0.9, 1, 0.20), 1, 18))
	th.set_stylebox("panel", "PopupMenu", box(Color(0.02, 0.05, 0.08, 0.97), Color(0.6, 0.9, 1, 0.3), 1, 8))
	th.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 2))
	th.set_stylebox("grabber_area", "HSlider", box(Color(0.4, 0.8, 1, 0.8), Color(0, 0, 0, 0), 0, 2))
	th.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, Color(0, 0, 0, 0), 0, 2))
	th.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.5), Color(0.6, 0.9, 1, 0.3), 1))
	th.set_stylebox("background", "ProgressBar", box(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 0))
	th.set_stylebox("fill", "ProgressBar", box(Color(0.45, 0.85, 1), Color(0, 0, 0, 0), 0, 0))
	return th
static func lab(t: String, s := 18, c := Color.WHITE, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 1)
	if bold: l.add_theme_font_override("font", FB)
	return l
static func btn(t: String, f: Callable, s := 20, w := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", s)
	if w > 0: b.custom_minimum_size.x = w
	b.pressed.connect(func() -> void:
		Beep.go("click")
		f.call())
	b.mouse_entered.connect(func() -> void: if not b.disabled: Beep.go("hover"))
	return b
static var signs := {}
static func sign_(k: String) -> Texture2D:  # small drawn signs for the buttons
	if signs.has(k): return signs[k]
	var d: String = {"play": "<path d='M9 6l17 10L9 26z' fill='#9fe6ff'/>",
		"people": "<g fill='#9fe6ff'><circle cx='11' cy='10' r='5'/><path d='M2 26c0-6 4-9 9-9s9 3 9 9z'/><circle cx='23' cy='12' r='4'/><path d='M22 26h8c0-6-3-8-7-8l-2 .4c1.500 2 1 4.600 1 7.600z'/></g>",
		"gear": "<g stroke='#9fe6ff' fill='none' stroke-width='4'><circle cx='16' cy='16' r='7'/><path d='M16 2v6M16 24v6M2 16h6M24 16h6M6 6l4 4M22 22l4 4M26 6l-4 4M10 22l-4 4'/></g>",
		"again": "<path d='M25 10a11 11 0 1 0 2 8' stroke='#9fe6ff' fill='none' stroke-width='3.500'/><path d='M28 4v9h-9z' fill='#9fe6ff'/>",
		"door": "<path d='M16 5H6v22h10M12 16h15M21 10l6 6-6 6' stroke='#9fe6ff' fill='none' stroke-width='3'/>",
		"down": "<path d='M16 4v15M9 13l7 7 7-7M5 27h22' stroke='#9fe6ff' fill='none' stroke-width='3.500'/>"}[k]
	var im := Image.new()
	if im.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'>%s</svg>" % d, 0.85) != OK: return null
	signs[k] = ImageTexture.create_from_image(im)
	return signs[k]
static func wipe(n: Node) -> void: for c in n.get_children(): c.queue_free()
