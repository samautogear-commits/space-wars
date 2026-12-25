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
	var p := cut(r, k)
	c.draw_colored_polygon(p, col)
	p.append(p[0])
	c.draw_polyline(p, line, 1.2, true)
static func bar(c: CanvasItem, r: Rect2, v: float, col: Color, back := Color(0, 0, 0, 0.5)) -> void:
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
