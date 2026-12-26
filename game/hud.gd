class_name Hud extends CanvasLayer
# The picture over the picture: health, heat, powers, map, orders, who fell, and the table of scores.
var c := Control.new()
var mc := Control.new()
var wall: ImageTexture
var wall_of: Map
var white := 0.0
var red := 0.0
var hits: Array = []     # [direction, when]
var mk := 0.0
var mk_kill := false
var mk_head := false
var gains: Array = []    # [text, points, when]
var gsum := 0
var feeds: Array = []
var newsl: Array = []
var troph: Array = []
var order_ := ""
var order_t := 0.0
var cap := ["", "", 0.0]
var foe: Node3D
var foe_t := 0.0
var black := 0.0
var black_to := 0.0
var end_t := 0.0
var t := 0.0
var table := false
var hide_ := false
var deploy: Deploy
var seen := {}
func _ready() -> void:
	Ui.fonts()
	process_mode = Node.PROCESS_MODE_ALWAYS
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_paint)
	mc.clip_contents = true
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	c.add_child(mc)
	mc.draw.connect(_walls)
func _walls() -> void:  # the map of the walls: one picture, turned
	var b := G.b
	if b == null or b.me == null or not b.ready_ or b.map.flying: return
	if wall_of != b.map:
		wall_of = b.map
		var im := Image.create(Map.NC, Map.NC, false, Image.FORMAT_RGBA8)
		for i in Map.NC * Map.NC: if b.map.walk[i] != 1: im.set_pixel(i % Map.NC, i / Map.NC, Color(0.6, 0.85, 1, 0.16))
		wall = ImageTexture.create_from_image(im)
	var k := 100.0 / 62.0
	var p := b.me.global_position
	mc.draw_set_transform(Vector2(100, 100), b.pilot.yaw, Vector2.ONE * k)
	mc.draw_texture_rect(wall, Rect2(-Map.R - p.x, -Map.R - p.z, Map.R * 2, Map.R * 2), false)
func pain(d: Vector3, x: float) -> void:
	red = minf(1.0, red + x / 90.0)
	if d.length() > 0.1: hits.append([-d, t])
	if hits.size() > 6: hits.pop_front()
func mark(head: bool, kill: bool) -> void:
	mk = 0.25 if not kill else 0.5
	mk_kill = kill
	mk_head = head
	G.b.snd.ui("tick" if not kill else "tick2", -10 if not kill else -5)
func gain(w: String, n: int) -> void:
	gsum = gsum + n if gains.size() and t - gains[-1][2] < 3.0 else n
	gains.append([w, n, t])
	if gains.size() > 5: gains.pop_front()
func feed(from: Soldier, s: Soldier, kind: String, head: bool) -> void:
	var nm := func(m: Soldier) -> String: return Data.HEROES[m.hero].n if m and m.hero != "" else m.name_ if m else ""
	feeds.append([nm.call(from) if from != s else "", from.side if from else 0, nm.call(s), s.side, kind, head, t, from == G.b.me or s == G.b.me])
	if feeds.size() > 6: feeds.pop_front()
func news(x: String, side: int) -> void:
	newsl.append([x, side, t])
	if newsl.size() > 2: newsl.pop_front()
func trophy(a: String, z: String) -> void:
	troph.append([a, z, -1.0])
	G.b.snd.ui("level", -4)
func order(x: String) -> void:
	order_ = x
	order_t = t
func caption(who: String, x: String, s: float) -> void: cap = [who, x, t + s]
func fade(on: bool) -> void: black_to = 1.0 if on else 0.0
func finished() -> void: end_t = t
func aim_at(h: Dictionary) -> void:
	if h.is_empty(): return
	var o: Object = h.collider
	if o.has_meta("man") or o.has_meta("veh"):
		foe = o
		foe_t = t
func _process(dt: float) -> void:
	dt = dt / maxf(Engine.time_scale, 0.05)
	t += dt
	white = maxf(0.0, white - dt * 0.55)
	red = maxf(0.0, red - dt * 0.9)
	mk = maxf(0.0, mk - dt)
	black = move_toward(black, black_to, dt * 0.9)
	table = Input.is_action_pressed("score") and not G.testing() or G.b and G.b.pilot and G.b.pilot.auto.get("table", false)
	c.queue_redraw()
	mc.visible = G.b and G.b.me and not G.b.me.dead and end_t == 0 and not hide_
	if mc.visible:
		mc.position = Vector2(26, c.size.y - 226)
		mc.size = Vector2(200, 200)
		mc.queue_redraw()
	if Look.post and G.b and G.b.me:
		var m := G.b.me
		Look.post.hurt = clampf((0.45 - m.hp / m.hpmax) * 1.6, 0, 0.8) if not m.dead else 0.0
func scr(p: Vector3) -> Vector2:
	var cam := G.b.cam
	if cam.is_position_behind(p): return Vector2(-9999, -9999)
	return cam.unproject_position(p)
func edge(p: Vector3, m := 60.0) -> Vector2:  # on the picture, or at its rim
	var cam := G.b.cam
	var S := c.size
	var q := cam.unproject_position(p)
	if cam.is_position_behind(p):
		q = S - q
		q.y = S.y - m
	return Vector2(clampf(q.x, m, S.x - m), clampf(q.y, m + 40, S.y - m - 90))
func mate(s: int) -> bool: return s == G.b.my_side
func tc(s: int) -> Color: return G.TEAM[0] if mate(s) else G.TEAM[1]
func _paint() -> void:
	var u0 := Time.get_ticks_usec()
	_paint2()
	Battle.P("hud", u0)
func _paint2() -> void:
	var b := G.b
	if b == null or not b.ready_ and black < 0.01 or hide_: return
	var S := c.size
	if b.ready_ and b.rules:
		var m := b.me
		_marks(S, m)
		_top(S)
		if m and not m.dead and end_t == 0:
			_cross(S, m)
			_self(S, m)
			_map(Rect2(26, S.y - 226, 200, 200), m)
			_pain(S, m)
		_feeds(S)
		_gains(S)
		if table or end_t > 0 and t - end_t > 4.5: _table(S)
		if end_t > 0: _end(S)
	_news(S)
	_caption(S)
	_trophies(S)
	if white > 0: c.draw_rect(Rect2(Vector2.ZERO, S), Color(1, 1, 1, white))
	if black > 0.001: c.draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, black))
func _cross(S: Vector2, m: Soldier) -> void:
	var p := S * 0.5
	var col := Color(1, 1, 1, 0.9)
	if foe and is_instance_valid(foe) and t - foe_t < 0.08: col = Color(1, 0.35, 0.25)
	var aim := m.btn & Soldier.AIM != 0
	if m.veh:
		c.draw_arc(p, 22, 0, TAU, 40, Color(col, 0.6), 1.5, true)
		c.draw_circle(p, 2, col)
		for i in 4: c.draw_line(p + Vector2.from_angle(i * PI / 2) * 22, p + Vector2.from_angle(i * PI / 2) * 30, col, 1.6, true)
		if m.veh.k == "fly":  # where the nose points, and where to aim
			var n := scr(m.veh.global_position - m.veh.global_basis.z * 200)
			c.draw_arc(n, 6, 0, TAU, 16, Color(0.6, 1, 0.8, 0.8), 1.5, true)
			for v in G.b.vehs:
				if v.dead or v.side == m.side or v.man == null or v.k != "fly": continue
				var d := v.global_position.distance_to(m.veh.global_position)
				if d > 420: continue
				var q := scr(v.global_position + v.velocity * d / 520.0)
				if q.distance_to(p) < 260: c.draw_arc(q, 9, 0, TAU, 18, G.TEAM[1], 2, true)
	elif m.blade(): c.draw_circle(p, 2.5, col)
	elif G.b.pilot.zoom > 2.3 and m.g().get("m", "") == "sniper":  # through the scope
		var r := S.y * 0.46
		var w := S.x * 0.5 - r
		c.draw_rect(Rect2(0, 0, w, S.y), Color.BLACK)
		c.draw_rect(Rect2(S.x - w, 0, w, S.y), Color.BLACK)
		c.draw_arc(p, r + 60, 0, TAU, 90, Color.BLACK, 122, true)
		c.draw_arc(p, r, 0, TAU, 90, Color(0.3, 0.6, 0.7, 0.5), 2, true)
		c.draw_line(p - Vector2(r, 0), p - Vector2(12, 0), Color(0, 0, 0, 0.8), 1.5)
		c.draw_line(p + Vector2(r, 0), p + Vector2(12, 0), Color(0, 0, 0, 0.8), 1.5)
		c.draw_line(p + Vector2(0, r), p + Vector2(0, 12), Color(0, 0, 0, 0.8), 1.5)
		c.draw_circle(p, 1.8, Color(1, 0.2, 0.1))
	else:
		var g := 5.0 + (3.0 if aim else 12.0) + m.bloom * 12 + (6.0 if not m.floor_ else 0.0)
		if aim: g *= 0.6
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2)
			c.draw_line(p + d * g, p + d * (g + 8), Color(0, 0, 0, 0.5), 3.4, true)
			c.draw_line(p + d * g, p + d * (g + 8), col, 1.8, true)
		c.draw_circle(p, 1.4, col)
	if m.heat > 0.02 and m.veh == null:  # how hot the weapon is, round the crosshair
		var r := 34.0
		c.draw_arc(p, r, PI * 0.25, PI * 0.75, 20, Color(0, 0, 0, 0.45), 5, true)
		var hc := Color(0.6, 0.9, 1).lerp(Color(1, 0.3, 0.15), m.heat)
		c.draw_arc(p, r, PI * 0.75 - PI * 0.5 * m.heat, PI * 0.75, 20, hc, 4, true)
		if m.hot > 0: c.draw_arc(p, r, PI * 0.75 - PI * 0.5 * 0.55, PI * 0.75 - PI * 0.5 * 0.38, 8, Ui.GOLD, 6, true)
	if mk > 0:
		var k := Color(1, 0.25, 0.15) if mk_kill else Ui.GOLD if mk_head else Color.WHITE
		k.a = minf(1.0, mk * 5)
		var o := 9.0 + mk * 14
		for i in 4:
			var d := Vector2.from_angle(PI / 4 + i * PI / 2)
			c.draw_line(p + d * o, p + d * (o + (13 if mk_kill else 8)), k, 2.6, true)
func _self(S: Vector2, m: Soldier) -> void:
	var w := 380.0
	var x := S.x - w - 28
	var y := S.y - 118
	Ui.panel(c, Rect2(x, y, w, 92))
	var v := m.veh
	var hp := m.hp if v == null else v.hp
	var mx := m.hpmax if v == null else v.hpmax
	var nm: String = v.d.n if v else Data.HEROES[m.hero].n if m.hero != "" else Data.CLASSES[m.cls].n
	Ui.text(c, Vector2(x + 18, y + 26), nm.to_upper(), 17, Ui.ICE, 0, true)
	Ui.text(c, Vector2(x + w - 16, y + 26), "%d" % ceili(hp), 22, Color.WHITE if hp > mx * 0.35 else Color(1, 0.35, 0.25), HORIZONTAL_ALIGNMENT_RIGHT, true)
	var seg := 10
	for i in seg:
		var r := Rect2(x + 18 + i * (w - 36) / seg, y + 36, (w - 36) / seg - 3, 11)
		Ui.bar(c, r, hp / mx * seg - i, Color(0.55, 0.92, 1.0) if hp > mx * 0.35 else Color(1, 0.35, 0.25))
	if m.extra > 0 and v == null: Ui.bar(c, Rect2(x + 18, y + 31, (w - 39) * m.extra / m.hpmax, 3), 1, Ui.GOLD)
	var st := m.stam if m.blade() or m.gun == "orb" else m.stam
	if v: st = v.boost
	Ui.bar(c, Rect2(x + 18, y + 52, w - 39, 4), st, Color(0.7, 0.75, 0.8, 0.9))
	if m.hero != "" and Data.HEROES[m.hero].get("jet", false): Ui.bar(c, Rect2(x + 18, y + 59, w - 39, 3), m.fuel, Color(1, 0.6, 0.25))
	var gn: String = Data.GUNS[m.gun].n if Data.GUNS.has(m.gun) else {"blade": "Sun blade", "staff": "Storm staff", "twinblade": "Crescent blade", "orb": "Star fire"}.get(m.gun, "")
	Ui.text(c, Vector2(x + 18, y + 80), gn if v == null else ("Fire · Rockets · Repair"), 14, Color(1, 1, 1, 0.7))
	Ui.text(c, Vector2(x + w - 16, y + 80), "%d VP" % m.bp, 15, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var L: Array = m.ab.duplicate() if v == null else ["rockets" if v.kind != "bomber" else "bombs", "heal", ""]
	for i in 3:
		if L[i] == "": continue
		var p := Vector2(x + 46 + i * 74, y - 40)
		_power(p, 27, L[i], m.cd[i], m.cdm[i], G.key_name(["ab1", "ab2", "ab3"][i]), m.bolt_col() if m.hero != "" else Ui.ICE)
	if m.hero != "" and v == null:
		var p := Vector2(x + w - 52, y - 46)
		var full := m.ult >= 1.0
		c.draw_circle(p, 35, Color(0.02, 0.045, 0.07, 0.75))
		c.draw_arc(p, 35, -PI / 2, -PI / 2 + TAU * m.ult, 48, Ui.GOLD if full else Color(m.bolt_col(), 0.9), 4, true)
		Ui.icon(c, p, 19, Data.HEROES[m.hero].ult, Color(1, 0.9, 0.6, 0.75 + 0.25 * sin(t * 6)) if full else Color(1, 1, 1, 0.45))
		Ui.text(c, p + Vector2(0, 54), G.key_name("ult") if full else "%d%%" % int(m.ult * 100), 12, Ui.GOLD if full else Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	var near: Vehicle = null
	if v == null: for q in G.b.vehs: if not q.dead and q.man == null and q.side == m.side and q.k != "ship" and q.global_position.distance_to(m.global_position) < q.rad + 2.2: near = q
	if near: Ui.text(c, Vector2(S.x * 0.5, S.y * 0.68), "%s   Enter the %s" % [G.key_name("use"), str(near.d.n).to_lower()], 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
func _power(p: Vector2, r: float, a: String, cd: float, cm: float, key: String, col: Color) -> void:
	var on := cd <= 0
	c.draw_circle(p, r, Color(0.02, 0.045, 0.07, 0.75))
	c.draw_arc(p, r, 0, TAU, 40, Color(1, 1, 1, 0.15), 3, true)
	c.draw_arc(p, r, -PI / 2, -PI / 2 + TAU * (1.0 - cd / maxf(cm, 0.1)), 40, col if on else Color(col, 0.5), 3, true)
	Ui.icon(c, p, r * 0.58, a, Color(col.lerp(Color.WHITE, 0.4), 1.0 if on else 0.35))
	if not on: Ui.text(c, p + Vector2(0, 7), "%d" % ceili(cd), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	Ui.text(c, p + Vector2(0, r + 17), key, 12, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
func _map(r: Rect2, m: Soldier) -> void:
	var b := G.b
	Ui.panel(c, r.grow(6), Color(0.02, 0.05, 0.075, 0.70))
	var ctr := r.get_center()
	var k := r.size.x * 0.5 / (62.0 if not b.map.flying else 520.0)
	var yw := b.pilot.yaw
	var to := func(w: Vector3) -> Vector2:
		var d := w - m.global_position
		return ctr + Vector2(d.x, d.z).rotated(yw) * k
	var R := r.size.x * 0.5 - 6
	var inb := func(q: Vector2) -> bool: return absf(q.x - ctr.x) < R and absf(q.y - ctr.y) < R
	c.draw_arc(ctr, R * 0.5, 0, TAU, 40, Color(1, 1, 1, 0.07), 1, true)
	c.draw_line(ctr - Vector2(R, 0), ctr + Vector2(R, 0), Color(1, 1, 1, 0.05), 1)
	c.draw_line(ctr - Vector2(0, R), ctr + Vector2(0, R), Color(1, 1, 1, 0.05), 1)

	for o: Dictionary in _objs():
		var q: Vector2 = to.call(o.p)
		q = Vector2(clampf(q.x, ctr.x - R, ctr.x + R), clampf(q.y, ctr.y - R, ctr.y + R))
		c.draw_circle(q, 9, Color(o.c, 0.9))
		Ui.text(c, q + Vector2(0, 5), o.t, 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	for v in b.vehs:
		if v.dead or not mate(v.side) and v.man == null: continue
		var q: Vector2 = to.call(v.global_position)
		if inb.call(q): c.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color(tc(v.side), 0.9 if v.man else 0.45), v.man != null)
	for s in b.men:
		if s.dead or s == m or s.veh: continue
		if not mate(s.side) and s.in_sight <= 0: continue
		var q: Vector2 = to.call(s.global_position)
		if inb.call(q): c.draw_circle(q, 3.2 if s.hero == "" else 5, Color(0.5, 1, 0.6) if mate(s.side) and s.squad == m.squad else tc(s.side))
	c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -8), ctr + Vector2(5, 6), ctr + Vector2(0, 3), ctr + Vector2(-5, 6)]), Color.WHITE)
func _objs() -> Array:  # what matters now: place, colour, letter, progress
	var b := G.b
	var r := b.rules
	var l := []
	var gens := func() -> void: for q in b.map.props: if q.kind == "gen" and not q.gone and q.is_inside_tree(): l.append({"p": q.global_position + Vector3.UP * 3, "c": tc(q.side), "t": "✖" if not mate(q.side) else "◆", "v": q.hp / 2600.0, "s": q.side})
	var post := func(o: Dictionary) -> void: l.append({"p": o.p + Vector3.UP * 3.5, "c": tc(o.own) if o.own >= 0 else Color(0.8, 0.82, 0.85), "t": o.name, "v": o.v, "s": o.own, "by": o.get("by", -1)})
	match r.mode:
		"supremacy":
			if r.ship and r.stage == 0: gens.call()
			else: for o: Dictionary in r.posts: post.call(o)
		"assault":
			if r.stage == 1: gens.call()
			else: post.call(r.posts[2 if r.stage == 0 else 0])
		"hold", "coop": post.call(r.posts[r.zone])
		"stars": for s in 2: if r.flags[s] and not r.flags[s].dead: l.append({"p": r.flags[s].global_position + Vector3.UP * 40, "c": tc(s), "t": "★", "v": r.flags[s].hp / r.flags[s].hpmax, "s": s})
	return l
func _marks(S: Vector2, m: Soldier) -> void:
	var b := G.b
	if end_t > 0: return
	for o: Dictionary in _objs():
		var q := edge(o.p)
		var d := b.cam.global_position.distance_to(o.p)
		c.draw_circle(q, 17, Color(0.02, 0.04, 0.06, 0.6))
		c.draw_arc(q, 17, -PI / 2, -PI / 2 + TAU * clampf(o.v, 0, 1), 30, o.c if o.s >= 0 or o.get("by", -1) < 0 else tc(o.by), 3.5, true)
		Ui.text(c, q + Vector2(0, 7), o.t, 19, Color(o.c).lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_CENTER, true)
		Ui.text(c, q + Vector2(0, 34), "%d m" % int(d), 12, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	for s in b.men:
		if s.dead or s == m: continue
		var d := s.global_position.distance_to(b.cam.global_position)
		if s.veh and s.veh.k != "bike": continue
		var fr := mate(s.side)
		if fr and d > 42 or not fr and s.in_sight <= 0 and not (foe == s and t - foe_t < 1.0): continue
		var q := scr(s.global_position + Vector3.UP * 2.12 * s.S)
		if q.x < -99 or q.x > S.x + 99 or absf(q.y) > S.y + 99: continue
		if fr:
			var cl := Color(0.55, 1, 0.65, 0.85) if m and s.squad == m.squad else Color(tc(s.side), 0.6)
			c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-5, -8), q + Vector2(5, -8)]), cl)
			if d < 14 or s.hero != "" or s.human: Ui.text(c, q + Vector2(0, -13), Data.HEROES[s.hero].n if s.hero != "" else s.name_, 12, cl, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			if s.hidden_(): continue
			if foe == s and t - foe_t < 1.2 or s.by == m and s.by_t < 3 or s.hero != "":
				var w := 46.0 if s.hero == "" else 80.0
				Ui.bar(c, Rect2(q.x - w / 2, q.y - 8, w, 4), s.hp / s.hpmax, G.TEAM[1])
				if s.hero != "": Ui.text(c, q + Vector2(0, -14), Data.HEROES[s.hero].n, 13, Color(1, 0.55, 0.45), HORIZONTAL_ALIGNMENT_CENTER, true)
			elif s.in_sight > 1.6 or s.has("mark"): c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-5, -8), q + Vector2(5, -8)]), Color(G.TEAM[1], 0.9))
	for v in b.vehs:
		if v.dead or v.man == null or m and v == m.veh or v.k == "ship": continue
		var d := v.global_position.distance_to(b.cam.global_position)
		if d > (130 if v.k != "fly" else 700): continue
		var q := scr(v.global_position + Vector3.UP * (Vehicle.EYE[v.kind].y + 1.6))
		if q.x < -99 or q.x > S.x + 99 or absf(q.y) > S.y + 99: continue
		c.draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Color(tc(v.side), 0.85), false, 1.6)
		if not mate(v.side) and (d < 90 or foe == v and t - foe_t < 1.5): Ui.bar(c, Rect2(q.x - 34, q.y - 14, 68, 4), v.hp / v.hpmax, G.TEAM[1])
	for p in b.danger:
		if m and not m.dead and p.distance_to(m.global_position) < 9: Ui.text(c, edge(p, 200), "◉ GRENADE", 16, Color(1, 0.5, 0.2, 0.6 + 0.4 * sin(t * 20)), HORIZONTAL_ALIGNMENT_CENTER, true)
func _top(S: Vector2) -> void:
	var r := G.b.rules
	var x := S.x * 0.5
	var me_ := G.b.my_side
	if r.mode == "stars" or r.mode == "coop" or r.ship or r.mode == "assault":
		var a := ""
		match r.mode:
			"coop": a = "Wave %d of 8     Lives %d     Enemies %d" % [r.wave, r.lives[0], r.wave_n + G.b.men.filter(func(m: Soldier) -> bool: return m.side == 1 and (not m.dead or m.wait_t < 900)).size()]
			"stars": a = ""
			_: a = "%s: %d fresh soldiers" % ["Your side" if r.att == me_ else "Attackers", maxi(0, r.lives[r.att])]
		if a != "":
			Ui.panel(c, Rect2(x - 210, 14, 420, 38))
			Ui.text(c, Vector2(x, 40), a, 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		if r.mode == "stars":
			for i in 2:
				var s := me_ if i == 0 else 1 - me_
				var f := r.flags[s]
				if f == null: continue
				var q := Rect2(x - 330 if i == 0 else x + 20, 20, 310, 12)
				Ui.bar(c, q, f.hp / f.hpmax, tc(s))
				Ui.text(c, Vector2(q.position.x, 52), ("Your flagship" if i == 0 else "Enemy flagship") + ("   shield up" if f.shielded() else "   shield down"), 14, tc(s).lerp(Color.WHITE, 0.4))
	else:
		for i in 2:
			var s := me_ if i == 0 else 1 - me_
			var q := Rect2(x - 330 if i == 0 else x + 60, 22, 270, 12)
			c.draw_rect(q, Color(0, 0, 0, 0.5))
			var w := q.size.x * clampf(r.score[s] / r.goal_, 0, 1)
			c.draw_rect(Rect2(q.end.x - w if i == 0 else q.position.x, q.position.y, w, q.size.y), tc(s))
			var tx := "%d" % int(r.score[s]) + ("%" if r.mode == "supremacy" else "")
			Ui.text(c, Vector2(x - 34 if i == 0 else x + 34, 37), tx, 23, tc(s).lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_CENTER, true)
			Ui.text(c, Vector2(q.position.x if i == 0 else q.end.x, 54), Data.SIDES[s], 13, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
	var k := clampf(6.0 - (t - order_t), 0.55, 1.0)
	Ui.text(c, Vector2(x, 82), order_, 18, Color(Ui.GOLD, k), HORIZONTAL_ALIGNMENT_CENTER, true)
func _pain(S: Vector2, m: Soldier) -> void:
	var p := S * 0.5
	for h: Array in hits:
		var a: float = 1.0 - (t - h[1]) / 1.6
		if a <= 0: continue
		var d := Basis(Vector3.UP, -G.b.pilot.yaw) * (h[0] as Vector3)
		var an := atan2(d.z, d.x)
		c.draw_arc(p, 120, an - 0.28, an + 0.28, 16, Color(1, 0.2, 0.12, a * 0.85), 7, true)
	if red > 0.01:
		var w := S.y * 0.16
		var c0 := Color(1, 0.07, 0.04, red * 0.42)
		var c1 := Color(1, 0.07, 0.04, 0.0)
		var o := [Vector2.ZERO, Vector2(S.x, 0), S, Vector2(0, S.y)]
		var n := [Vector2(w, w), Vector2(S.x - w, w), S - Vector2(w, w), Vector2(w, S.y - w)]
		for i in 4: c.draw_polygon(PackedVector2Array([o[i], o[(i + 1) % 4], n[(i + 1) % 4], n[i]]), PackedColorArray([c0, c0, c1, c1]))
	if m.has("stun") or m.has("stasis"): Ui.text(c, p + Vector2(0, 90), "STUNNED", 20, Color(0.6, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER, true)
func _feeds(S: Vector2) -> void:
	var y := 40.0
	for f: Array in feeds:
		var a := clampf(7.0 - (t - f[6]), 0, 1)
		if a <= 0: continue
		var x := S.x - 30
		var wv := Ui.F.get_string_size(f[2], 0, -1, 15).x
		var wk := Ui.F.get_string_size(f[0], 0, -1, 15).x
		if f[7]: c.draw_rect(Rect2(x - wv - wk - 58, y - 17, wv + wk + 66, 23), Color(1, 1, 1, 0.12 * a))
		Ui.text(c, Vector2(x, y), f[2], 15, Color(tc(f[3]).lerp(Color.WHITE, 0.25), a), HORIZONTAL_ALIGNMENT_RIGHT)
		Ui.icon(c, Vector2(x - wv - 24, y - 6), 9, {"blade": "dash", "blast": "frag", "fire": "flame", "mind": "push", "fall": "slam", "ram": "charge", "fist": "slam"}.get(f[4], "scan" if f[5] else "fan"), Color(1, 1, 1, a))
		Ui.text(c, Vector2(x - wv - 48, y), f[0], 15, Color(tc(f[1]).lerp(Color.WHITE, 0.25), a), HORIZONTAL_ALIGNMENT_RIGHT)
		y += 26
func _gains(S: Vector2) -> void:
	var x := S.x * 0.5
	var y := S.y * 0.64
	var any := false
	for i in range(gains.size() - 1, -1, -1):
		var g: Array = gains[i]
		var a := clampf(3.2 - (t - g[2]), 0, 1)
		if a <= 0: continue
		any = true
		Ui.text(c, Vector2(x + 26, y + (gains.size() - 1 - i) * 22), g[0], 15, Color(1, 1, 1, a))
		Ui.text(c, Vector2(x + 14, y + (gains.size() - 1 - i) * 22), "+%d" % g[1], 15, Color(Ui.GOLD, a), HORIZONTAL_ALIGNMENT_RIGHT, true)
	if any and gsum > 100: Ui.text(c, Vector2(x + 14, y - 26), "+%d" % gsum, 28, Color(Ui.GOLD, clampf(3.2 - (t - gains[-1][2]), 0, 1)), HORIZONTAL_ALIGNMENT_RIGHT, true)
func _news(S: Vector2) -> void:
	var y := 122.0
	for n: Array in newsl:
		var a := clampf(4.5 - (t - n[2]), 0, 1) * clampf((t - n[2]) * 4, 0, 1)
		if a <= 0: continue
		var w := Ui.FB.get_string_size(n[0], 0, -1, 22).x + 60
		c.draw_rect(Rect2(S.x / 2 - w / 2, y - 24, w, 34), Color(0.02, 0.04, 0.06, 0.6 * a))
		c.draw_rect(Rect2(S.x / 2 - w / 2, y + 8, w, 2), Color(tc(n[1]), a))
		Ui.text(c, Vector2(S.x / 2, y), n[0], 22, Color(tc(n[1]).lerp(Color.WHITE, 0.4), a), HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 42
func _caption(S: Vector2) -> void:
	if t > cap[2] or not G.cfg.subs: return
	var w := Ui.F.get_string_size(cap[1], 0, -1, 21).x + 50
	c.draw_rect(Rect2(S.x / 2 - w / 2, S.y - 92, w, 58), Color(0, 0, 0, 0.5))
	Ui.text(c, Vector2(S.x / 2, S.y - 72), cap[0], 14, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	Ui.text(c, Vector2(S.x / 2, S.y - 46), cap[1], 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
func _trophies(S: Vector2) -> void:
	if troph.is_empty(): return
	var q: Array = troph[0]
	if q[2] < 0: q[2] = t
	var u: float = t - q[2]
	if u > 4.0:
		troph.pop_front()
		return
	var k := smoothstep(0, 0.3, u) * smoothstep(4.0, 3.6, u)
	var r := Rect2(28 - (1 - k) * 380, 34, 340, 66)
	Ui.panel(c, r, Color(0.03, 0.05, 0.07, 0.85), Color(Ui.GOLD, 0.7))
	Ui.icon(c, r.position + Vector2(36, 33), 18, "u_nova", Ui.GOLD)
	Ui.text(c, r.position + Vector2(70, 29), q[0], 18, Ui.GOLD, 0, true)
	Ui.text(c, r.position + Vector2(70, 51), q[1], 14, Color(1, 1, 1, 0.8))
func _table(S: Vector2) -> void:
	var b := G.b
	var w := minf(S.x - 100, 1180.0)
	var x0 := (S.x - w) / 2
	var y0 := 150.0
	c.draw_rect(Rect2(x0 - 16, y0 - 46, w + 32, S.y - y0 - 40), Color(0.01, 0.03, 0.05, 0.86))
	for i in 2:
		var s := b.my_side if i == 0 else 1 - b.my_side
		var x := x0 + i * (w / 2 + 10)
		var ww := w / 2 - 10
		Ui.text(c, Vector2(x, y0 - 16), Data.SIDES[s].to_upper(), 20, tc(s).lerp(Color.WHITE, 0.3), 0, true)
		for k in 4: Ui.text(c, Vector2(x + ww - 170 + k * 56, y0 - 16), ["K", "D", "A", "PTS"][k], 13, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
		var l := b.men.filter(func(m: Soldier) -> bool: return m.side == s)
		l.sort_custom(func(p: Soldier, q: Soldier) -> bool: return p.score > q.score)
		var n := mini(l.size(), int((S.y - y0 - 100) / 22.0))
		for k in n:
			var m: Soldier = l[k]
			var y := y0 + 12 + k * 22
			if m == b.me: c.draw_rect(Rect2(x - 6, y - 16, ww + 10, 21), Color(Ui.GOLD, 0.22))
			elif k % 2 == 0: c.draw_rect(Rect2(x - 6, y - 16, ww + 10, 21), Color(1, 1, 1, 0.03))
			var cl := Color(1, 1, 1, 0.95 if not m.dead else 0.45)
			Ui.text(c, Vector2(x, y), m.name_ + ("  ·  " + Data.HEROES[m.hero].n if m.hero != "" else ""), 15, Ui.GOLD if m == b.me else cl)
			for q in 4: Ui.text(c, Vector2(x + ww - 170 + q * 56, y), str([m.kills, m.deaths, m.assists, m.score][q]), 15, cl, HORIZONTAL_ALIGNMENT_RIGHT)
func _end(S: Vector2) -> void:
	var u := t - end_t
	var k := smoothstep(0.2, 1.2, u)
	var win := G.b.won == G.b.my_side
	var y := lerpf(S.y * 0.42, 74.0, smoothstep(3.6, 4.6, u))
	c.draw_rect(Rect2(0, y - 60, S.x, 84), Color(0, 0, 0, 0.5 * k))
	Ui.text(c, Vector2(S.x / 2, y), "VICTORY" if win else "DEFEAT", 62 if u < 4 else 46, Color(Ui.GOLD if win else G.TEAM[1], k), HORIZONTAL_ALIGNMENT_CENTER, true)
