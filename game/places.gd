class_name Places extends Map
# The building blocks, and the ten places made from them.
func A(g: Geo, l: int, c := Color.WHITE, t := 3.0, e := 0.0) -> void: g.set_mat(l, c, e, t)
func B(g: Geo, x: float, y: float, z: float, sx: float, sy: float, sz: float, yaw := 0.0, tilt := 0.0) -> void:
	g.box(Vector3(x, y, z), Vector3(sx, sy, sz), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), y - sy * 0.5 > 0.3)
	if tilt == 0.0 and sy >= 2.4 and maxf(sx, sz) >= 2.4 and not flying: _trim(g, Vector3(x, y, z), Vector3(sx, sy, sz), Basis(Vector3.UP, yaw))
func _trim(g: Geo, c: Vector3, s: Vector3, b: Basis) -> void:  # what makes a plain block a building: foot, ledges, ribs, plates, pipes.  Only to look at
	var l := g.layer
	if minf(s.x, s.z) >= 1.0 and s.y >= 3.0 and g.solid: occ.append([g.xf * Transform3D(b, c), s - Vector3(0.3, 0.2, 0.3)])
	if not l in [G.HULL, G.DHULL, G.CONC, G.STONE, G.GLYPH, G.CITY]: return
	var tint := g.tint
	var ts := g.ts
	var was := g.solid
	var gl := g.glow
	g.solid = false
	var bx := func(p: Vector3, z: Vector3) -> void: g.box(c + b * p, z, b, true)
	var h := s * 0.5
	var dark := Color(tint.r * 0.62, tint.g * 0.62, tint.b * 0.64)
	if l == G.CITY:  # ledges and fins on the towers, machines on the roof
		g.set_mat(G.DHULL, Color(0.55, 0.58, 0.64), 0, 6)
		var st := ts * 0.5
		for i in int(s.y / st): bx.call(Vector3(0, -h.y + i * st + 0.2, 0), Vector3(s.x + 0.7, 0.55, s.z + 0.7))
		if was:
			for a: float in [-1.0, 1.0]:
				for i in int(s.x / 6.5) + 1: bx.call(Vector3(-h.x + i * s.x / float(int(s.x / 6.5)), 0, a * h.z), Vector3(0.45, s.y, 0.7))
				for i in int(s.z / 6.5) + 1: bx.call(Vector3(a * h.x, 0, -h.z + i * s.z / float(int(s.z / 6.5))), Vector3(0.7, s.y, 0.45))
		for i in 4: bx.call(Vector3(vr.randf_range(-0.3, 0.3) * s.x, h.y + 1.2, vr.randf_range(-0.3, 0.3) * s.z), Vector3(vr.randf_range(2, 6), vr.randf_range(1.5, 5), vr.randf_range(2, 5)))
	elif l in [G.STONE, G.GLYPH]:  # great corner stones, a foot, a ledge
		g.set_mat(G.STONE, tint * 0.92, 0, ts)
		bx.call(Vector3(0, -h.y + 0.75, 0), Vector3(s.x + 0.30, 0.42, s.z + 0.30))
		bx.call(Vector3(0, h.y - 0.22, 0), Vector3(s.x + 0.34, 0.34, s.z + 0.34))
		if minf(s.x, s.z) > 0.9:
			var n := int(s.y / 0.75)
			for a: float in [-1.0, 1.0]:
				for e: float in [-1.0, 1.0]:
					for i in n:
						var w := 0.95 if i % 2 else 0.6
						bx.call(Vector3(a * (h.x - w * 0.5 + 0.09), -h.y + (i + 0.5) * s.y / n, e * (h.z - (1.55 - w) * 0.5 + 0.09)), Vector3(w, s.y / n * 0.90, 1.55 - w))
	else:
		g.set_mat(l, dark, 0, ts)
		bx.call(Vector3(0, -h.y + 0.72, 0), Vector3(s.x + 0.22, 0.34, s.z + 0.22))
		bx.call(Vector3(0, h.y - 0.13, 0), Vector3(s.x + 0.20, 0.20, s.z + 0.20))
		if s.y > 4.5: bx.call(Vector3(0, h.y - 1.0, 0), Vector3(s.x + 0.12, 0.10, s.z + 0.12))
		for side in 2:  # the long faces
			var w := s.x if side == 0 else s.z
			var d := h.z if side == 0 else h.x
			if w < 2.4: continue
			var n := maxi(1, int(w / 2.7))
			for a: float in [-1.0, 1.0]:
				var put := func(u: float, y: float, z: Vector3, out: float) -> void: bx.call(Vector3(u, y, a * (d + out)) if side == 0 else Vector3(a * (d + out), y, u), z if side == 0 else Vector3(z.z, z.y, z.x))
				g.set_mat(l, dark, 0, ts)
				for i in n + 1: put.call(-w * 0.5 + 0.14 + i * (w - 0.28) / n, 0.0, Vector3(0.20, s.y - 0.1, 0.18), 0.02)
				for i in n:
					var u := -w * 0.5 + (i + 0.5) * w / n
					var k := vr.randf()
					var pw := w / n * vr.randf_range(0.45, 0.72)
					if k < 0.34:  # a plate that was put on later
						g.set_mat(l, tint * vr.randf_range(0.85, 1.12), 0, ts * 0.7)
						put.call(u, vr.randf_range(-0.12, 0.15) * s.y, Vector3(pw, s.y * vr.randf_range(0.25, 0.5), 0.10), 0.02)
					elif k < 0.52:  # an opening for air
						g.set_mat(G.CARBON, Color(0.7, 0.7, 0.72), 0, 1)
						var y := vr.randf_range(0.0, 0.2) * s.y
						put.call(u, y, Vector3(pw, 0.78, 0.06), 0.01)
						g.set_mat(G.BRUSH, Color(0.38, 0.39, 0.41), 0, 1)
						for j in 5: put.call(u, y - 0.29 + j * 0.145, Vector3(pw - 0.08, 0.05, 0.12), 0.03)
					elif k < 0.66 and l != G.CONC:  # machinery behind a missing plate
						g.set_mat(G.BITS, Color(0.85, 0.85, 0.88), 0, 2)
						put.call(u, 0.0, Vector3(pw, s.y * 0.4, 0.08), 0.02)
					elif k < 0.80:  # pipes
						g.set_mat(G.BRUSH, Color(0.36, 0.34, 0.33), 0, 1)
						for j in 2: put.call(u + j * 0.22, 0.0, Vector3(0.11, s.y - 0.5, 0.12), 0.09)
						g.set_mat(G.DHULL, Color(0.8, 0.8, 0.8), 0, 1)
						for j in 3: put.call(u + 0.11, (j - 1) * s.y * 0.3, Vector3(0.46, 0.09, 0.2), 0.08)
					elif k < 0.88 and l != G.CONC:  # a small lamp
						g.set_mat(G.DHULL, Color(0.6, 0.6, 0.62), 0, 1)
						put.call(u, s.y * 0.28, Vector3(0.34, 0.16, 0.16), 0.05)
						g.set_mat(G.WHITE, Color(1.0, 0.82, 0.55), 2.2, 1)
						put.call(u, s.y * 0.28 - 0.09, Vector3(0.26, 0.03, 0.12), 0.06)
	g.solid = was
	g.layer = l
	g.tint = tint
	g.ts = ts
	g.glow = gl
func lamp(p: Vector3, c: Color, e := 2.0, r := 12.0) -> void:
	lamps += 1
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60 if not inside else 45
	l.distance_fade_length = 20
	l.shadow_enabled = lamps % 6 == 0 and Look.v("shad") >= 2
	add_child(l)
func prop(k: String, p: Vector3, yaw := 0.0, sz := Vector3.ONE) -> Prop:
	var g := Geo.new()
	g.solid = false
	var hp := 60.0
	match k:
		"crate":
			A(g, G.HULL if rng.randf() < 0.5 else G.DHULL, Color(0.75, 0.78, 0.72) if rng.randf() < 0.6 else Color(0.8, 0.55, 0.3), 2.4)
			g.box(Vector3(0, sz.y * 0.5, 0), sz * Vector3(0.94, 0.94, 0.94))
			A(g, G.BRUSH, Color(0.45, 0.46, 0.48), 1)
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]: g.box(Vector3(a * sz.x * 0.46, sz.y * 0.5, b * sz.z * 0.46), Vector3(0.1 * sz.x, sz.y, 0.1 * sz.z))
			hp = 90.0 * sz.x
		"barrel":
			sz = Vector3(0.8, 1.15, 0.8)
			A(g, G.ARMOR, Color(0.75, 0.16, 0.08), 1.2)
			g.cyl(Vector3.ZERO, 0.38, 0.38, 1.1, 14)
			A(g, G.HAZ, Color.WHITE, 1.2)
			g.cyl(Vector3(0, 0.42, 0), 0.39, 0.39, 0.25, 14, false)
			A(g, G.BRUSH, Color(0.4, 0.4, 0.4), 1)
			for y: float in [0.0, 0.36, 0.72, 1.06]: g.cyl(Vector3(0, y, 0), 0.41, 0.41, 0.06, 14)
			hp = 35.0
		"glass":
			A(g, G.WHITE, Color(0.25, 0.42, 0.50), 2)
			g.box(Vector3(0, sz.y * 0.5, 0), sz, Basis.IDENTITY, true)
			hp = 30.0
		"gen", "core":
			sz = Vector3(3.4, 5.2, 3.4)
			A(g, G.DHULL, Color(1.4, 1.4, 1.5), 3)
			g.cyl(Vector3.ZERO, 1.9, 1.7, 0.7, 16)
			g.cyl(Vector3(0, 4.3, 0), 1.6, 1.9, 0.9, 16)
			A(g, G.WHITE, Color(0.3, 0.8, 1.0) if k == "gen" else Color(1.0, 0.4, 0.1), 1, 2.4)
			g.cyl(Vector3(0, 0.7, 0), 0.75, 0.75, 3.6, 14)
			A(g, G.BITS, Color.WHITE, 2)
			for i in 4:
				var a := TAU * (i + 0.5) / 4
				g.box(Vector3(cos(a) * 1.45, 2.5, sin(a) * 1.45), Vector3(0.5, 3.7, 0.5), Basis(Vector3.UP, -a))
			A(g, G.HAZ, Color.WHITE, 2)
			g.cyl(Vector3(0, 0.7, 0), 1.75, 1.72, 0.25, 16, false)
			hp = 2600.0
			lamp(p + Vector3(0, 2.6, 0), Color(0.3, 0.8, 1.0) if k == "gen" else Color(1, 0.45, 0.1), 3.0, 12)
	var o := Prop.new()
	o.setup(k, g.mesh(), sz, hp)
	o.position = p
	o.rotation.y = yaw
	add_child(o)
	props.append(o)
	return o
func crates(x: float, z: float, y := INF) -> void:  # a small heap to hide behind
	var p := on(x, z) if y == INF else Vector3(x, y, z)
	var yaw := rr(0, 3)
	var b := Basis(Vector3.UP, yaw)
	prop("crate", p, yaw, Vector3(1.7, 1.5, 1.7))
	if rng.randf() < 0.7: prop("crate", p + b * Vector3(1.9, 0, 0.2), yaw + 0.1, Vector3(1.4, 1.1, 1.4))
	if rng.randf() < 0.5: prop("barrel", p + b * Vector3(-1.7, 0, 0.5))
	if rng.randf() < 0.4: prop("crate", p + Vector3(0, 1.5, 0), yaw + 0.5, Vector3(1.0, 0.9, 1.0))
func door(p: Vector3, yaw: float, w := 4.0, h := 3.4, l := G.DHULL) -> void:
	for s: float in [-1.0, 1.0]:
		var n := AnimatableBody3D.new()
		n.sync_to_physics = false
		var g := Geo.new()
		A(g, l, Color(1.3, 1.3, 1.35), 3)
		g.box(Vector3(0, h * 0.5, 0), Vector3(w * 0.5, h, 0.3))
		A(g, G.HAZ, Color.WHITE, 1.5)
		g.box(Vector3(-s * w * 0.21, h * 0.5, 0), Vector3(0.25, h, 0.33))
		n.add_child(Kit.inst(g.mesh(), G.mat("surf")))
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(w * 0.5, h, 0.3)
		cs.shape = bx
		cs.position.y = h * 0.5
		n.add_child(cs)
		n.collision_layer = 8
		n.rotation.y = yaw
		var o := p + Basis(Vector3.UP, yaw) * Vector3(s * w * 0.25, 0, 0)
		n.position = o
		add_child(n)
		doors.append([n, o, Basis(Vector3.UP, yaw) * Vector3(s * w * 0.48, 0, 0), 0.0])
func barrier(x: float, z: float, yaw: float, w := 5.0, l := G.CONC, c := Color.WHITE) -> void:
	var g := at(on(x, z, -0.15), yaw)
	A(g, l, c, 3)
	B(g, 0, 0.65, 0, w, 1.4, 0.8)
	B(g, 0, 0.25, 0, w + 0.3, 0.6, 1.4)
	A(g, G.HAZ, Color.WHITE, 2)
	B(g, 0, 1.2, -0.41, w * 0.8, 0.18, 0.06)
func bunker(x: float, z: float, yaw: float, l := G.CONC, c := Color.WHITE, gl := Color(1.0, 0.75, 0.4)) -> void:  # a low house with slits, a door on each side and a roof one can stand on
	pad(x, z, 10, raw(x, z))
	var p := Vector3(x, raw(x, z), z)
	var g := at(p, yaw)
	A(g, l, c, 4)
	for s: float in [-1.0, 1.0]:
		B(g, s * 5.75, 1.7, 0, 0.7, 4.0, 11)
		B(g, s * 3.9, 1.7, 5.2, 3.4, 4.0, 0.7)
		B(g, s * 3.9, 0.4, -5.2, 3.4, 1.4, 0.7)
		B(g, s * 3.9, 3.0, -5.2, 3.4, 1.4, 0.7)
		B(g, s * 2.4, 1.7, -5.2, 0.6, 4.0, 0.8)
	B(g, 0, 3.6, 0, 13, 0.5, 12)
	A(g, G.DECK, Color(0.8, 0.8, 0.8), 3)
	B(g, 0, -0.1, 0, 11, 0.3, 10)
	A(g, l, c * 0.9, 4)
	for s: float in [-1.0, 1.0]: B(g, s * 6.1, 4.3, 0, 0.6, 1.0, 12)
	B(g, 0, 4.3, -5.8, 12, 1.0, 0.5)
	for i in 9: B(g, 7.4, 0.2 + i * 0.42, 5.0 - i * 1.0, 2.0, 0.42, 1.1)  # steps to the roof
	A(g, G.WHITE, gl, 1, 2.0)
	B(g, 0, 3.28, 0, 0.3, 0.08, 5)
	A(g, G.BITS, Color.WHITE, 2)
	B(g, -4.6, 1.0, 3.6, 1.6, 2.0, 1.4)
	lamp(p + Vector3(0, 2.8, 0), gl, 2.0, 10)
	guns.append([p + Basis(Vector3.UP, yaw) * Vector3(0, 3.85, -3.4), yaw])
func tower(x: float, z: float, h: float, l := G.DHULL, c := Color.WHITE, gl := Color(0.4, 0.8, 1.0)) -> void:
	var p := on(x, z, -0.5)
	var g := at(p, rr(-0.2, 0.2))
	A(g, l, c, 5)
	g.cyl(Vector3.ZERO, 2.6, 1.8, h * 0.35, 8)
	g.cyl(Vector3(0, h * 0.35, 0), 1.4, 1.1, h * 0.45, 8)
	g.cyl(Vector3(0, h * 0.78, 0), 1.6, 3.2, h * 0.08, 8)
	g.cyl(Vector3(0, h * 0.86, 0), 3.2, 2.4, h * 0.10, 8)
	A(g, G.WHITE, gl, 1, 2.5)
	g.cyl(Vector3(0, h * 0.855, 0), 3.24, 3.24, h * 0.012, 8, false)
	A(g, G.STEEL, Color(0.5, 0.5, 0.5), 2)
	g.cyl(Vector3(0.8, h * 0.95, 0), 0.10, 0.03, h * 0.35, 5)
	B(g, 0, h * 0.55, 1.8, 0.6, h * 0.4, 0.6)
	A(g, G.WHITE, Color(1, 0.15, 0.1), 1, 4)
	g.ball(Vector3(0.8, h * 1.30, 0), Vector3.ONE * 0.16, 6, 4)
func house(x: float, z: float, yaw: float, w: float, d: float, h: float, l: int, c: Color, open := true, dome := false, gl := Color(1.0, 0.7, 0.35)) -> void:  # a room to walk through, stairs to the roof
	pad(x, z, maxf(w, d) * 0.72, raw(x, z))
	var p := Vector3(x, raw(x, z), z)
	var g := at(p, yaw)
	A(g, l, c, 4)
	var t := 0.5
	if not open: B(g, 0, h * 0.5 - 0.5, 0, w, h + 1, d)
	else:
		for s: float in [-1.0, 1.0]:
			B(g, s * (w * 0.25 + 0.75), h * 0.5 - 0.5, d * 0.5, w * 0.5 - 1.5, h + 1, t)
			B(g, s * (w * 0.25 + 0.75), h * 0.5 - 0.5, -d * 0.5, w * 0.5 - 1.5, h + 1, t)
			B(g, s * w * 0.5, h * 0.5 - 0.5, d * 0.30, t, h + 1, d * 0.4)
			B(g, s * w * 0.5, h * 0.5 - 0.5, -d * 0.30, t, h + 1, d * 0.4)
			B(g, s * w * 0.5, 0.3, 0, t, 1.6, d * 0.22)
			B(g, s * w * 0.5, h - 0.7, 0, t, 1.4, d * 0.22)
			B(g, 0, h - 0.6, s * d * 0.5, 3.2, 1.2, t)
		B(g, 0, h + 0.15, 0, w + 0.6, 0.4, d + 0.6)
		A(g, G.CLOTH, Color(0.6, 0.25, 0.2), 1.5)
		B(g, 0, 0.05, 0, 2.4, 0.12, d * 0.8)
		A(g, G.WHITE, gl, 1, 2.2)
		B(g, 0, h - 0.12, 0, 0.5, 0.1, 0.5)
		lamp(p + Vector3(0, h - 0.7, 0), gl, 1.8, 9)
	A(g, l, c * 0.92, 4)
	for s: float in [-1.0, 1.0]:
		B(g, s * w * 0.5, h + 0.75, 0, 0.4, 0.9, d + 0.4)
		B(g, 0, h + 0.75, s * d * 0.5, w + 0.4, 0.9, 0.4)
	if dome: g.ball(Vector3(0, h + 0.2, 0), Vector3(w * 0.34, w * 0.30, w * 0.34), 18, 10)
	A(g, G.BITS, Color(0.9, 0.85, 0.8), 2)
	B(g, w * 0.5 + 0.35, h * 0.6, d * 0.32, 0.5, 1.2, 1.0)
	A(g, G.CARBON, Color(1.2, 1.2, 1.2), 2)
	g.tube([[Vector3(-w * 0.52, 0, d * 0.4), 0.10, 0.10], [Vector3(-w * 0.52, h + 1.6, d * 0.4), 0.10, 0.10]], 7)
func column(p: Vector3, r: float, h: float, l: int, c: Color, broken := 0.0) -> void:
	var g := at(p, rr(0, 3))
	A(g, l, c, 3)
	B(g, 0, 0.3, 0, r * 2.8, 1.0, r * 2.8)
	g.cyl(Vector3(0, 0.6, 0), r, r * 0.86, h * (1.0 - broken), 14)
	if broken < 0.05: B(g, 0, h + 0.7, 0, r * 2.7, 0.9, r * 2.7)
	elif broken > 0.3: g.tube([[Vector3(r * 2, 0.6, r), r * 0.86, r * 0.86], [Vector3(r * 2 + h * broken, 0.7, r * 2.5), r * 0.80, r * 0.80]], 14)
func rock(x: float, z: float, s: float, l := G.ROCK, c := Color.WHITE) -> void:
	var g := at(on(x, z, -s * 0.25), rr(0, 6))
	A(g, l, c, 4)
	g.stone(Vector3(0, s * 0.35, 0), Vector3(s, s * rr(0.6, 1.0), s * rr(0.7, 1.0)), rng.randi() % 999, 0.17, 10, 7)
func pipe(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var g := geo(a)
	g.xf = Transform3D.IDENTITY
	A(g, G.BRUSH, c, 2)
	g.tube([[a, r, r], [b, r, r]], 12)
	A(g, G.DHULL, Color(1.2, 1.2, 1.2), 2)
	for t: float in [0.02, 0.35, 0.65, 0.98]: g.tube([[a.lerp(b, t) - (b - a).normalized() * 0.25, r * 1.25, r * 1.25], [a.lerp(b, t) + (b - a).normalized() * 0.25, r * 1.25, r * 1.25]], 12)
func wreck(x: float, z: float, yaw: float, c: Color) -> void:  # a fighter that came down here
	var g := at(on(x, z, 0.3), yaw)
	g.xf = g.xf * Transform3D(Basis(Vector3.RIGHT, -0.18) * Basis(Vector3.BACK, 0.22), Vector3.ZERO)
	A(g, G.HULL, c * 0.6, 4)
	g.tube([[Vector3(0, 0.6, -7), 0.2, 0.2], [Vector3(0, 0.9, -4), 1.0, 0.8], [Vector3(0, 1.0, 1), 1.5, 1.2], [Vector3(0, 1.0, 5), 1.2, 1.0]], 12)
	A(g, G.BITS, Color(0.6, 0.6, 0.6), 3)
	g.cyl(Vector3(0, 1, 5), 0.9, 0.9, 0.1, 10)
	B(g, 4.0, 0.7, 2.5, 6.0, 0.35, 3.0, 0.3)
	B(g, -3.0, 0.7, 2.5, 3.5, 0.35, 3.0, -0.3)
	set_meta("smoke", get_meta("smoke", []) + [on(x, z, 2.0)])
func post_floor(l := G.DECK, c := Color.WHITE) -> void:
	for p: Vector3 in posts:
		var g := at(on(p.x, p.z, -0.28))
		A(g, l, c, 4)
		g.cyl(Vector3.ZERO, 6.6, 6.2, 0.42, 24)
func tree(kind: String, x: float, z: float, s: float) -> void:
	var p := on(x, z, -0.3)
	var g := at(p, rr(0, 6))
	match kind:
		"giant":  # jungle: roots, a trunk that turns, a wide roof of leaves with lights below
			A(g, G.BARK, Color(0.85, 0.9, 0.85), 3)
			var top := Vector3(rr(-2, 2), 17 * s, rr(-2, 2))
			g.tube([[Vector3.ZERO, 1.9 * s, 1.7 * s], [Vector3(0, 2 * s, 0), 1.1 * s, 1.1 * s], [Vector3(top.x * 0.5, 9 * s, top.z * 0.3), 0.85 * s, 0.85 * s], [top, 0.5 * s, 0.5 * s]], 11, false)
			g.solid = false
			for i in 6:
				var a := TAU * i / 6 + rr(-0.3, 0.3)
				g.tube([[Vector3(cos(a) * 0.9, 1.6 * s, sin(a) * 0.9), 0.38 * s, 0.38 * s], [Vector3(cos(a) * 2.6 * s, 0.35, sin(a) * 2.6 * s), 0.28 * s, 0.28 * s], [Vector3(cos(a) * 4.4 * s, -0.4, sin(a) * 4.4 * s), 0.06, 0.06]], 7)
				var e := top + Vector3(cos(a) * 6 * s, rr(0, 3), sin(a) * 6 * s)
				g.tube([[top - Vector3(0, 2, 0), 0.35 * s, 0.35 * s], [e, 0.10, 0.10]], 6)
				for k in 4:
					var q := e + Vector3(vr.randf_range(-3.4, 3.4), vr.randf_range(-1.2, 1.9), vr.randf_range(-3.4, 3.4)) * s
					_leaves(p + g.xf.basis * q, vr.randf_range(2.6, 4.4) * s, G.LEAF, Color(0.50, 0.80, 0.55), vr)
				for k in 7: _leaves(p + g.xf.basis * (e + Vector3(rr(-3, 3), rr(-1, 1.6), rr(-3, 3)) * s), rr(4.0, 6.0) * s, G.LEAF, Color(0.55, 0.85, 0.65) if i % 2 else Color(0.45, 0.75, 0.75))
			g.solid = true
		"palm":
			A(g, G.BARK, Color(1.3, 1.15, 0.95), 2)
			var b := Vector3(rr(-2, 2), 8 * s, rr(-2, 2))
			g.tube([[Vector3.ZERO, 0.35, 0.35], [Vector3(b.x * 0.25, 3 * s, b.z * 0.25), 0.22, 0.22], [b, 0.16, 0.16]], 8, false)
			for i in 9: _card("palm", _frond(), p + g.xf.basis * b, TAU * i / 9 + rr(-0.2, 0.2), rr(-0.15, 0.35), 3.6 * s, false)
		"fir":
			A(g, G.BARK, Color(0.7, 0.65, 0.6), 2)
			g.cyl(Vector3.ZERO, 0.32 * s, 0.05, 9 * s, 7, false)
			for i in 26:
				var y := 1.4 * s + i * 0.29 * s
				_card("fir", _bough(), p + Vector3(0, y, 0), i * 2.4, -0.30, (3.1 - i * 0.107) * s, false)
		"dead":
			A(g, G.BARK, Color(0.35, 0.32, 0.32), 2)
			g.tube([[Vector3.ZERO, 0.4 * s, 0.4 * s], [Vector3(0.3, 3 * s, 0), 0.22 * s, 0.22 * s], [Vector3(-0.2, 6 * s, 0.4), 0.03, 0.03]], 7, false)
			for i in 5: g.tube([[Vector3(0.2, (2 + i * 0.7) * s, 0), 0.10 * s, 0.10 * s], [Vector3(cos(i * 2.3) * 2 * s, (3.4 + i * 0.7) * s, sin(i * 2.3) * 2 * s), 0.02, 0.02]], 5, false)
static var cards := {}
static func _one(l: int, c: Color, w: float, h: float, at_: Vector3, bend: float) -> Mesh:
	var g := Geo.new()
	g.solid = false
	g.set_mat(l, c)
	var n := 3
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var p0 := at_ + Vector3(-w * 0.5, a * h * cos(bend * a), -a * h * sin(bend * a))
		var p1 := at_ + Vector3(-w * 0.5, b * h * cos(bend * b), -b * h * sin(bend * b))
		var nn := (p1 - p0).cross(Vector3(1, 0, 0)).normalized() * -1.0
		var q := g.v.size()
		for z: Array in [[p0, Vector2(0, 1 - a)], [p1, Vector2(0, 1 - b)], [p1 + Vector3(w, 0, 0), Vector2(1, 1 - b)], [p0 + Vector3(w, 0, 0), Vector2(1, 1 - a)]]: g._vert(z[0], (nn + Vector3.UP).normalized(), z[1])
		g._tri(q, q + 1, q + 2)
		g._tri(q, q + 2, q + 3)
	return g.mesh()
static func _frond() -> Mesh:
	if not cards.has("palm"): cards.palm = _one(G.FIR, Color(1.6, 1.7, 0.9), 0.8, 1.0, Vector3.ZERO, 1.9)
	return cards.palm
static func _bough() -> Mesh:
	if not cards.has("fir"): cards.fir = _one(G.FIR, Color(0.9, 1.0, 1.0), 0.9, 1.0, Vector3.ZERO, 1.8)
	return cards.fir
func _card(k: String, m: Mesh, p: Vector3, yaw: float, pitch: float, s: float, small := true) -> void:
	scatter(k, m, G.mat("leaf"), Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).scaled(Vector3.ONE * s), p), small)
func _leaves(p: Vector3, s: float, l: int, c: Color, luck: RandomNumberGenerator = rng) -> void:
	var k := "leaves%s" % c
	if not cards.has(k): cards[k] = _one(l, c, 1.0, 1.0, Vector3(0, -0.5, 0), 0.6)
	scatter(k, cards[k], G.mat("leaf"), Transform3D((Basis(Vector3.UP, luck.randf_range(0, 6)) * Basis(Vector3.RIGHT, luck.randf_range(-1.4, -0.2))).scaled(Vector3.ONE * s), p), false)
func tufts(n: int, l: int, c: Color, s0: float, s1: float, glowy := 0.0) -> void:
	var g := Geo.new()
	g.solid = false
	g.set_mat(l, c, glowy)
	for i in 3: g.card(Vector3.ZERO, 1.0, 0.8, i * PI / 3)
	for i in g.n.size(): g.n[i] = Vector3.UP
	var m := g.mesh()
	for i in int(n * [1.0, 1.8, 2.6][Look.v("plants")]):  # the first ones as ever, then more that only the eye knows
		var x := rr(-150, 150) if i < n else vr.randf_range(-150, 150)
		var z := rr(-150, 150) if i < n else vr.randf_range(-150, 150)
		if no.get_noise_2d(x * 2 + 40, z * 2) < -0.12 or pads.any(func(q: Array) -> bool: return Vector2(q[0] - x, q[1] - z).length() < q[2] * 0.8): continue
		var p := on(x, z, -0.05)
		if p.y < water + 0.2 or raw(x + 1.5, z) - p.y > 1.6: continue
		scatter("tuft%d%s" % [l, c], m, G.mat("leaf"), Transform3D(Basis(Vector3.UP, rr(0, 6) if i < n else vr.randf_range(0, 6)).scaled(Vector3.ONE * (rr(s0, s1) if i < n else vr.randf_range(s0 * 0.7, s1 * 0.8))), p))
func clear_of(x: float, z: float, d: float) -> bool:
	for q: Array in pads: if Vector2(q[0] - x, q[1] - z).length() < q[2] + d: return false
	return true
func strew(n: int, f: Callable, d := 3.0, lim := 142.0) -> void:
	for i in n:
		for k in 8:
			var x := rr(-lim, lim)
			var z := rr(-lim, lim)
			if clear_of(x, z, d) and (absf(x) > 7 or absf(z) > 140):
				f.call(x, z)
				break
func bases_std(l: int, c: Color, kinds: Array) -> void:
	for s in 2:
		var z := bases[s].z
		var f := 1.0 if s == 0 else -1.0
		pad(0, z, 26, raw(0, z) * 0.4)
		vpads[s] = [[kinds[0], Vector3(-22, 0, z - f * 6), 0.0 if s == 0 else PI], [kinds[1], Vector3(22, 0, z - f * 6), 0.0 if s == 0 else PI], ["speeder", Vector3(-11, 0, z - f * 12), 0.0 if s == 0 else PI], ["speeder", Vector3(11, 0, z - f * 12), 0.0 if s == 0 else PI], ["fighter", Vector3(-30, 60, z + f * 40), 0.0 if s == 0 else PI], ["interceptor", Vector3(30, 60, z + f * 40), 0.0 if s == 0 else PI]]
		set_meta("base%d" % s, [l, c])
func bases_build() -> void:
	for s in 2:
		var d: Array = get_meta("base%d" % s, [G.DHULL, Color.WHITE])
		var f := 1.0 if s == 0 else -1.0
		var p := on(0, bases[s].z + f * 9)
		var g := at(p, 0.0 if s == 0 else PI)
		var gl: Color = G.TEAM[0] if s == 0 else G.TEAM[1]
		A(g, d[0], d[1], 6)
		B(g, 0, 4, 6, 34, 10, 5)
		B(g, -14, 3, 1, 5, 8, 9)
		B(g, 14, 3, 1, 5, 8, 9)
		B(g, 0, 9.4, 2, 30, 1.0, 9)
		A(g, G.HAZ, Color.WHITE, 3)
		B(g, 0, 8.7, -2.5, 30, 0.5, 0.3)
		A(g, G.WHITE, gl, 1, 2.5)
		for x: float in [-9, 0, 9]: B(g, x, 8.8, 1, 4, 0.12, 0.5)
		B(g, 0, 5.6, 3.4, 8, 0.4, 0.1)
		A(g, G.BITS, Color.WHITE, 4)
		B(g, 0, 3, 3.6, 18, 6, 0.6)
		for x: float in [-6, 6]: lamp(p + g.xf.basis * Vector3(x, 7, 0), gl.lerp(Color.WHITE, 0.5), 2.5, 14)
# ---------------------------------------------------------------- the ten places
func m_frost() -> void:
	amp = 7.0
	for p: Vector3 in posts: pad(p.x, p.z, 17, raw(p.x, p.z) * 0.6)
	bases_std(G.HULL, Color(0.8, 0.85, 0.9), ["colossus", "tank"])
	vpads[0][0][0] = "strider"
	gens = [Vector3(-34, 0, 14), Vector3(34, 0, 14)]
	for q: Vector3 in gens: pad(q.x, q.z, 9, raw(q.x, q.z))
	core = Vector3(0, 0, 88)
	bunker(-26, 60, 0.1, G.HULL, Color(0.75, 0.80, 0.85))
	bunker(26, 60, -0.1, G.HULL, Color(0.75, 0.80, 0.85))
	bunker(-26, -58, PI, G.DHULL, Color(1.3, 1.3, 1.4), Color(1, 0.4, 0.3))
	bunker(28, -60, PI, G.DHULL, Color(1.3, 1.3, 1.4), Color(1, 0.4, 0.3))
	house(-62, 58, 0.3, 11, 9, 4, G.HULL, Color(0.7, 0.75, 0.8))
	house(64, -60, 0.2, 11, 9, 4, G.DHULL, Color(1.2, 1.2, 1.3), true, false, Color(1, 0.5, 0.4))
	land(Vector4(G.SNOW, G.ROCK, G.ICE, G.SNOW), [Vector3.ONE * 0.92, Vector3(0.75, 0.80, 0.90), Vector3(0.8, 0.95, 1.05), Vector3(0.84, 0.86, 0.90)])
	gset("spark", 1.0)
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	post_floor(G.DECK, Color(0.9, 0.95, 1.0))
	for i in 7:  # trenches of plates across the field
		barrier(-54 + i * 18, 27 + sin(i * 2.0) * 4, rr(-0.2, 0.2), 8, G.HULL, Color(0.8, 0.84, 0.88))
		barrier(-54 + i * 18, -26 + cos(i * 2.0) * 4, rr(-0.2, 0.2), 8, G.DHULL, Color(1.3, 1.3, 1.4))
	wreck(-18, -8, 0.7, Color(0.8, 0.85, 0.9))
	wreck(38, 2, 2.4, Color(0.5, 0.5, 0.55))
	tower(-44, 84, 26, G.HULL, Color(0.7, 0.75, 0.8))
	tower(46, -86, 24, G.DHULL, Color(1.2, 1.2, 1.3), Color(1, 0.3, 0.2))
	strew(34, func(x: float, z: float) -> void: rock(x, z, rr(1.2, 4.5), G.ROCK, Color(0.75, 0.8, 0.9)))
	strew(22, func(x: float, z: float) -> void: rock(x, z, rr(1.2, 3.0), G.ICE, Color(0.7, 0.9, 1.1)))
	strew(26, func(x: float, z: float) -> void: tree("fir", x, z, rr(0.8, 1.4)))
	strew(16, func(x: float, z: float) -> void: crates(x, z))
	dust = Color(0.8, 0.85, 0.92)
	light(Vector3(-24, 128, 0), Color(1.0, 0.86, 0.70), 1.9, Color(0.50, 0.64, 0.90), 0.75)
	heaven({"top": Color(0.13, 0.27, 0.50), "hor": Color(0.50, 0.60, 0.74), "low": Color(0.7, 0.75, 0.82), "sunc": Color(1, 0.8, 0.55), "cloud": 0.55, "planet": Vector4(-0.6, 0.35, -0.7, 0.22), "pcol": Color(0.5, 0.6, 0.75), "pcol2": Color(0.8, 0.75, 0.7), "ring": 1.0, "war": 1.0})
	fog(Color(0.52, 0.62, 0.76), 0.0019, 0.0030)
func m_jungle() -> void:
	amp = 6.0
	for p: Vector3 in posts: pad(p.x, p.z, 16, raw(p.x, p.z) * 0.5 + 0.6)
	bases_std(G.DHULL, Color(0.9, 1.0, 0.9), ["strider", "strider"])
	gens = [Vector3(-36, 0, 10), Vector3(36, 0, -4)]
	for q: Vector3 in gens: pad(q.x, q.z, 9, maxf(raw(q.x, q.z), 0.6))
	core = Vector3(0, 0, 88)
	house(-28, 44, 0.4, 12, 10, 4.2, G.STONE, Color(0.75, 0.85, 0.75), true, false, Color(0.4, 1, 0.8))
	house(30, -48, 0.7, 12, 10, 4.2, G.STONE, Color(0.75, 0.85, 0.75), true, false, Color(0.4, 1, 0.8))
	bunker(44, 52, -0.2, G.DHULL, Color(0.9, 1.05, 0.9), Color(0.5, 1, 0.8))
	bunker(-46, -50, PI, G.DHULL, Color(0.9, 1.05, 0.9), Color(0.5, 1, 0.8))
	land(Vector4(G.FOREST, G.ROCK, G.GRASS, G.MUD), [Vector3(0.75, 0.9, 0.75), Vector3(0.6, 0.75, 0.6), Vector3(0.55, 0.85, 0.75), Vector3(0.9, 0.95, 0.85)])
	gset("wet", 0.8)
	sea_at(-2.2, Color(0.02, 0.07, 0.06), Color(0.10, 0.28, 0.20))
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	post_floor(G.STONE, Color(0.8, 0.9, 0.8))
	for i in 10:
		var a := TAU * i / 10
		column(on(cos(a) * 12, sin(a) * 12, -0.2), 0.7, rr(5, 7), G.STONE, Color(0.75, 0.85, 0.72), 0.0 if i % 3 else rr(0.4, 0.7))
	strew(95, func(x: float, z: float) -> void: tree("giant", x, z, rr(0.6, 1.35)), 1.0)
	strew(40, func(x: float, z: float) -> void: rock(x, z, rr(0.8, 3.2), G.ROCK, Color(0.6, 0.75, 0.6)))
	strew(12, func(x: float, z: float) -> void: crates(x, z))
	for i in 34:  # mushrooms that shine
		var x := rr(-130, 130)
		var z := rr(-130, 130)
		if not clear_of(x, z, 1): continue
		var g := at(on(x, z, -0.1))
		var c := Color(0.2, 1.0, 0.8) if i % 2 else Color(0.8, 0.4, 1.0)
		for k in 4:
			var o := Vector3(rr(-1.2, 1.2), 0, rr(-1.2, 1.2))
			var h := rr(0.5, 2.2)
			A(g, G.WHITE, Color(0.5, 0.55, 0.5), 1)
			g.solid = false
			g.cyl(o, 0.10 * h, 0.06 * h, h, 6, false)
			A(g, G.WHITE, c, 1, 1.3)
			g.tube([[o + Vector3(0, h * 0.85, 0), 0.02, 0.02], [o + Vector3(0, h * 0.86, 0), 0.42 * h, 0.42 * h], [o + Vector3(0, h * 1.0, 0), 0.30 * h, 0.30 * h], [o + Vector3(0, h * 1.08, 0), 0.01, 0.01]], 10, false)
			g.solid = true
		if i % 3 == 0: lamp(on(x, z, 1.8), c, 1.6, 9)
	tufts(5200, G.FERN, Color(0.7, 0.95, 0.8), 0.9, 2.2)
	tufts(4200, G.TUFT, Color(0.22, 0.42, 0.22), 0.6, 1.3)
	dust = Color(0.25, 0.28, 0.2)
	light(Vector3(-47, 40, 0), Color(1.0, 0.97, 0.80), 2.6, Color(0.40, 0.55, 0.50), 0.70)
	heaven({"top": Color(0.10, 0.22, 0.26), "hor": Color(0.36, 0.50, 0.48), "low": Color(0.1, 0.15, 0.12), "sunc": Color(0.8, 1, 0.8), "cloud": 0.9, "cloudc": Color(0.55, 0.65, 0.65), "war": 0.6})
	fog(Color(0.27, 0.38, 0.35), 0.0040, 0.0060)
func m_desert() -> void:
	amp = 4.0
	no.frequency = 0.008
	for p: Vector3 in posts: pad(p.x, p.z, 16, 0.4)
	pad(0, 0, 46, 0.4)
	bases_std(G.HULL, Color(0.95, 0.82, 0.65), ["tank", "carrier"])
	gens = [Vector3(-32, 0, 22), Vector3(32, 0, -8)]
	core = Vector3(0, 0, 88)
	var c := Color(1.05, 0.90, 0.70)
	for q: Array in [[-24, 14, 0.1, 11, 9, 4.4, true], [-26, -14, 0.0, 12, 10, 4.0, false], [25, 16, -0.1, 10, 12, 4.2, false], [27, -22, 0.1, 12, 9, 4.6, true], [-10, 32, 0.0, 9, 9, 4.0, false], [12, -34, 0.2, 10, 9, 4.0, true], [-46, -6, 0.1, 9, 11, 5.0, false], [48, 4, 0.0, 9, 11, 5.0, true], [-40, 62, 0.5, 11, 9, 4.2, true], [40, 60, -0.4, 11, 9, 4.2, false], [-42, -64, 0.4, 11, 9, 4.2, false], [42, -66, -0.5, 11, 9, 4.2, true]]: house(q[0], q[1], q[2], q[3], q[4], q[5], G.CONC, c * rr(0.9, 1.05), true, q[6])
	land(Vector4(G.SAND, G.CRACK, G.SAND, G.CRACK), [Vector3.ONE, Vector3(1.5, 1.25, 0.95), Vector3(0.92, 0.85, 0.75), Vector3(1.6, 1.35, 1.05)])
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	post_floor(G.STONE, Color(1.25, 1.1, 0.9))
	for i in 18:  # market stalls with cloth roofs
		var a := TAU * i / 18
		var r := 13.5 if i % 2 else 19.0
		var p := on(cos(a) * r, sin(a) * r)
		if i % 4 == 0: continue
		var g := at(p, -a + PI * 0.5)
		A(g, G.BARK, Color(1.5, 1.2, 0.9), 2)
		for s: float in [-1.0, 1.0]:
			B(g, s * 1.5, 1.2, -0.9, 0.12, 2.6, 0.12)
			B(g, s * 1.5, 1.1, 0.9, 0.12, 2.3, 0.12)
		B(g, 0, 0.45, -0.6, 2.8, 1.0, 0.7)
		A(g, G.CLOTH, [Color(0.8, 0.25, 0.2), Color(0.2, 0.5, 0.6), Color(0.85, 0.6, 0.2), Color(0.4, 0.3, 0.6)][i % 4], 1.5)
		B(g, 0, 2.45, 0, 3.4, 0.06, 2.4, 0, 0.12)
		for k in 5:
			A(g, G.ARMOR, Color(rr(0.3, 1), rr(0.3, 0.8), rr(0.2, 0.7)), 1)
			g.ball(Vector3(-1.1 + k * 0.55, 1.08, -0.6), Vector3.ONE * rr(0.12, 0.2), 8, 5)
	for q: Array in [[-70, 0], [72, 6], [-66, 96], [70, -98]]:  # tall moisture towers
		tower(q[0], q[1], 18, G.HULL, Color(1, 0.88, 0.7), Color(1, 0.8, 0.4))
	strew(26, func(x: float, z: float) -> void: rock(x, z, rr(1.5, 5.5), G.CRACK, Color(1.7, 1.35, 1.0)))
	strew(24, func(x: float, z: float) -> void: crates(x, z), 1.0)
	strew(14, func(x: float, z: float) -> void: barrier(x, z, rr(0, 3), 5, G.CONC, c))
	wreck(-84, -44, 1.2, Color(0.9, 0.8, 0.65))
	tufts(900, G.TUFT, Color(0.75, 0.62, 0.36), 0.5, 1.0)
	dust = Color(0.72, 0.58, 0.42)
	light(Vector3(-36, 235, 0), Color(1.0, 0.88, 0.68), 3.0, Color(0.62, 0.66, 0.78), 0.62)
	heaven({"top": Color(0.11, 0.27, 0.55), "hor": Color(0.74, 0.64, 0.52), "low": Color(0.62, 0.48, 0.34), "sunc": Color(1, 0.9, 0.7), "cloud": 0.30, "planet": Vector4(0.7, 0.42, 0.4, 0.16), "pcol": Color(0.75, 0.5, 0.35), "pcol2": Color(0.55, 0.35, 0.3), "war": 0.7})
	fog(Color(0.70, 0.58, 0.45), 0.0013, 0.0020)
func m_lava() -> void:
	amp = 5.0
	for p: Vector3 in posts: pad(p.x, p.z, 18, 3.0)
	bases_std(G.DHULL, Color(1.1, 1.0, 1.0), ["tank", "strider"])
	for s in 2: pad(0, bases[s].z, 28, 3.0)
	pad(0, 0, 30, 3.0)
	for q: Array in [[-31, 63], [-31, 19], [31, -19], [31, -63], [0, 44], [0, -44], [-62, 0], [62, 0], [-50, -50], [50, 50], [-30, -80], [30, 80], [-90, 20], [90, -20], [0, 112], [0, -112], [-26, -26], [26, 26], [-75, -85], [75, 85], [-85, 70], [85, -70]]: pad(q[0], q[1], 15, 3.0)
	gens = [Vector3(-26, 0, -12), Vector3(26, 0, 12)]
	core = Vector3(0, 0, 88)
	bunker(-52, -50, 0.6, G.DHULL, Color(1.2, 1.1, 1.1), Color(1, 0.5, 0.2))
	bunker(52, 50, 2.6, G.DHULL, Color(1.2, 1.1, 1.1), Color(1, 0.5, 0.2))
	tpaint = func(_x: float, y: float, _z: float, nn: Vector3) -> Color:
		var hot := smoothstep(0.4, -0.6, y)
		var st := smoothstep(0.92, 0.75, nn.y) * (1 - hot)
		return Color((1 - st) * (1 - hot) * 0.7, st, hot, (1 - st) * (1 - hot) * 0.3)
	land(Vector4(G.ASH, G.DROCK, G.LAVA, G.DROCK), [Vector3(1.0, 1.0, 1.06), Vector3(0.95, 0.97, 1.05), Vector3(1.1, 0.9, 0.8), Vector3(1.0, 1.0, 1.08)])
	water = -0.6
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 1
	post_floor(G.DECK, Color(0.9, 0.85, 0.85))
	for q: Array in [[-20, -24, 14], [20, 24, 14], [-74, 34, 20], [74, -34, 20], [-20, 74, 12], [22, -74, 12]]:  # furnaces
		var p := on(q[0], q[1], -0.5)
		var g := at(p, rr(0, 1))
		A(g, G.DHULL, Color(1.1, 1.0, 1.0), 5)
		g.cyl(Vector3.ZERO, 5.2, 4.2, q[2] * 0.6, 14)
		g.cyl(Vector3(0, q[2] * 0.6, 0), 3.0, 2.4, q[2] * 0.6, 14)
		A(g, G.BITS, Color(1, 0.95, 0.9), 4)
		g.cyl(Vector3(0, q[2] * 0.3, 0), 5.0, 4.9, q[2] * 0.14, 14, false)
		A(g, G.WHITE, Color(1.0, 0.38, 0.08), 1, 3.0)
		g.cyl(Vector3(0, q[2] * 0.62, 0), 3.2, 3.1, 0.5, 14, false)
		B(g, 0, 1.6, -4.9, 2.4, 1.6, 0.4)
		lamp(p + g.xf.basis * Vector3(0, 2.2, -7), Color(1, 0.4, 0.1), 4, 15)
	pipe(on(-20, -24, 7), on(-74, 34, 9), 0.9, Color(0.6, 0.45, 0.4))
	pipe(on(20, 24, 7), on(74, -34, 9), 0.9, Color(0.6, 0.45, 0.4))
	pipe(on(-20, 74, 6), on(-74, 34, 8), 0.7, Color(0.5, 0.45, 0.45))
	strew(22, func(x: float, z: float) -> void: crates(x, z) if gy(x, z) > 1.0 else rock(x, z, 1.5, G.DROCK), -4.0)
	strew(18, func(x: float, z: float) -> void: barrier(x, z, rr(0, 3), 6, G.DHULL, Color(1.3, 1.2, 1.2)) if gy(x, z) > 2.0 else rock(x, z, 2.0, G.DROCK), -5.0)
	strew(40, func(x: float, z: float) -> void: rock(x, z, rr(1.2, 5), G.DROCK), 2.0)
	strew(12, func(x: float, z: float) -> void: tree("dead", x, z, rr(0.8, 1.4)), 2.0)
	for i in 14: lamp(Vector3(rr(-130, 130), 1.5, rr(-130, 130)), Color(1.0, 0.35, 0.08), 3, 22)
	dust = Color(0.18, 0.15, 0.14)
	light(Vector3(-30, 60, 0), Color(1.0, 0.80, 0.62), 2.3, Color(0.42, 0.42, 0.50), 0.95)
	heaven({"top": Color(0.075, 0.075, 0.10), "hor": Color(0.42, 0.24, 0.16), "low": Color(0.22, 0.08, 0.04), "sunc": Color(1, 0.5, 0.25), "cloud": 0.8, "cloudc": Color(0.27, 0.25, 0.27), "war": 1.2})
	fog(Color(0.20, 0.155, 0.145), 0.0026, 0.0035)
func m_city() -> void:
	amp = 0.0
	ring = 0.0
	pad(0, 0, 400, 0.0)
	bases_std(G.DHULL, Color(1.2, 1.2, 1.3), ["tank", "carrier"])
	gens = [Vector3(-30, 0, 20), Vector3(30, 0, -6)]
	core = Vector3(0, 0, 88)
	tpaint = func(x: float, _y: float, z: float, _n: Vector3) -> Color:
		var st := 1.0 if (absf(x) < 9 or absf(absf(x) - 62) < 7 or absf(absf(z) - 38) < 7 or absf(absf(z) - 88) < 8 or absf(z) < 7) else 0.0
		return Color(st, 1 - st, 0, 0)
	land(Vector4(G.DROCK, G.DECK, G.DECK, G.CONC), [Vector3(0.75, 0.78, 0.85), Vector3(0.75, 0.8, 0.9), Vector3.ONE, Vector3.ONE])
	gset("wet", 1.0)
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	var lights: Array = [Color(0.2, 0.8, 1.0), Color(1.0, 0.25, 0.6), Color(1.0, 0.7, 0.2), Color(0.5, 0.4, 1.0)]
	for q: Array in [[-34, 62, 34, 28, 46], [34, 62, 34, 28, 60], [-34, -62, 34, 28, 64], [34, -62, 34, 28, 42], [-38, -19, 26, 18, 30], [38, 19, 26, 18, 34], [-105, 62, 60, 30, 80], [105, 62, 60, 30, 55], [-105, -62, 60, 30, 60], [105, -62, 60, 30, 85], [-105, 0, 58, 56, 95], [105, 0, 58, 56, 70], [-60, 125, 60, 48, 70], [60, 125, 60, 48, 90], [-60, -125, 60, 48, 88], [60, -125, 60, 48, 72]]:
		var p := Vector3(q[0], 0, q[1])
		var g := at(p)
		var w: float = q[2]
		var d: float = q[3]
		var h: float = q[4]
		A(g, G.DHULL, Color(0.9, 0.95, 1.05), 6)
		B(g, 0, 3, 0, w, 7, d)
		A(g, G.CITY, Color.WHITE, 26)
		B(g, 0, 6.5 + h * 0.3, 0, w * 0.94, h * 0.6, d * 0.94)
		B(g, 0, 6.5 + h * 0.8, 0, w * 0.7, h * 0.5, d * 0.7)
		A(g, G.DHULL, Color(0.8, 0.85, 0.95), 6)
		B(g, 0, 6.5 + h * 0.61, 0, w * 0.98, 1.5, d * 0.98)
		var c: Color = lights[rng.randi() % 4]
		A(g, G.WHITE, c, 1, 2.6)
		for s: float in [-1.0, 1.0]:
			B(g, 0, 6.2, s * (d * 0.5 + 0.05), w * 0.9, 0.35, 0.15)
			B(g, s * (w * 0.5 + 0.05), 6.2, 0, 0.15, 0.35, d * 0.9)
			B(g, s * w * 0.471, 6.5 + h * 0.3, d * 0.471, 0.4, h * 0.6, 0.4)
		A(g, G.WHITE, lights[(rng.randi()) % 4], 1, 1.3)  # signs
		B(g, w * 0.2, 11, -signf(q[1] if q[1] != 0 else 1.0) * (d * 0.5 + 0.3), 7, 4, 0.2)
		lamp(p + Vector3(-signf(q[0]) * (w * 0.5 + 2.5), 5, 0), c, 3.0, 16)
		lamp(p + Vector3(0, 5, -signf(q[1] if q[1] != 0 else 1.0) * (d * 0.5 + 2.5)), c, 3.0, 16)
	for i in 80:  # the city beyond
		var a := rr(0, TAU)
		var r := rr(190, 620)
		var g := geo(Vector3(cos(a) * r, 0, sin(a) * r))
		g.xf = Transform3D(Basis(Vector3.UP, rr(0, 1.5)), Vector3(cos(a) * r, 0, sin(a) * r))
		g.solid = false
		var h := rr(60, 260)
		A(g, G.CITY, Color.WHITE, 30)
		B(g, 0, h * 0.5 - 10, 0, rr(24, 50), h, rr(24, 50))
		A(g, G.WHITE, lights[i % 4], 1, 3)
		B(g, 0, h - 8, 0, 4, 10, 4)
		g.solid = true
	for i in 26:  # street furniture
		var z := -120.0 + i * 9.6
		var s := 1.0 if i % 2 else -1.0
		if absf(z) < 9 or absf(absf(z) - 88) < 9 or absf(absf(z) - 38) < 8: continue
		var g := at(Vector3(s * 8.4, 0, z))
		A(g, G.CARBON, Color(1.3, 1.3, 1.3), 1)
		g.cyl(Vector3.ZERO, 0.14, 0.09, 6, 7)
		B(g, -s * 0.9, 6, 0, 2.0, 0.14, 0.4)
		A(g, G.WHITE, Color(0.75, 0.9, 1), 1, 3)
		B(g, -s * 1.2, 5.9, 0, 1.2, 0.08, 0.3)
		if i % 3 == 0: lamp(Vector3(s * 7.2, 5.4, z), Color(0.75, 0.9, 1), 2.4, 14)
	for i in 13: barrier(rr(-6, 6), -100 + i * 17 + 4, rr(-0.4, 0.4), 5, G.HULL, Color(0.75, 0.8, 0.9))
	for i in 20: crates(rr(-7, 7) + [-62, 0, 62][i % 3], rr(-120, 120))
	for s: float in [-1.0, 1.0]:  # shop windows that break
		for i in 5: prop("glass", Vector3(s * 16.9, 0.4, 51 + i * 5.2) if i % 2 else Vector3(s * 16.9, 0.4, -51 - i * 5.2), PI * 0.5, Vector3(4.2, 3.0, 0.12))
		var g := at(Vector3(0, 0, s * 20))  # foot bridges over the street
		A(g, G.HULL, Color(0.8, 0.85, 0.95), 4)
		B(g, 0, 5.6, 0, 50, 0.5, 4)
		for z: float in [-1.0, 1.0]: B(g, 0, 6.3, z * 1.9, 50, 1.0, 0.15)
		for k in 14: B(g, s * (26.0 - k * 0.0), 0.2 + k * 0.42, s * 3.0 + s * (14 - k) * 0.8 - s * 1.0, 3.0, 0.42, 0.85)
	dust = Color(0.28, 0.3, 0.34)
	light(Vector3(-55, 30, 0), Color(0.74, 0.80, 1.0), 1.3, Color(0.47, 0.50, 0.60), 1.45)
	heaven({"top": Color(0.015, 0.02, 0.05), "hor": Color(0.16, 0.13, 0.26), "low": Color(0.05, 0.05, 0.1), "sunc": Color(0.5, 0.6, 1), "cloud": 0.5, "cloudc": Color(0.16, 0.14, 0.22), "stars": 0.8, "planet": Vector4(0.3, 0.6, -0.7, 0.14), "pcol": Color(0.8, 0.75, 0.7), "pcol2": Color(0.5, 0.5, 0.6), "war": 1.2})
	fog(Color(0.125, 0.125, 0.17), 0.0032, 0.009)
func m_coast() -> void:
	amp = 5.0
	ring = 0.0
	var isl := func(x: float, z: float) -> float: return smoothstep(230, 120, Vector2(x * 0.92, z).length())
	for p: Vector3 in posts: pad(p.x, p.z, 17, 2.6)
	bases_std(G.HULL, Color(0.92, 0.95, 0.95), ["tank", "carrier"])
	for s in 2: pad(0, bases[s].z, 28, 2.6)
	gens = [Vector3(-32, 0, 16), Vector3(34, 0, 10)]
	core = Vector3(0, 0, 88)
	bunker(-28, 58, 0.2, G.CONC, Color(1.1, 1.08, 1.0))
	bunker(30, -58, PI + 0.2, G.CONC, Color(1.1, 1.08, 1.0))
	house(-60, -20, 0.2, 13, 10, 4.4, G.HULL, Color(1, 1, 0.98))
	house(62, 22, 0.1, 13, 10, 4.4, G.HULL, Color(1, 1, 0.98))
	house(28, 40, -0.3, 11, 9, 4.2, G.HULL, Color(1, 1, 0.98))
	house(-28, -36, -0.3, 11, 9, 4.2, G.HULL, Color(1, 1, 0.98))
	for q: Array in [[-90, 40, 30], [95, -45, 28], [-60, 95, 20], [72, 95, 20], [-80, -80, 22], [84, -100, 20]]: pad(q[0], q[1], q[2], 1.8)
	pad(-110, -14, 26, -3.4)  # a lagoon
	pad(112, 18, 24, -3.4)
	tpaint = func(x: float, y: float, z: float, nn: Vector3) -> Color:
		var sand := smoothstep(2.0, 0.9, y)
		var st := smoothstep(0.92, 0.75, nn.y) * (1 - sand)
		var g := smoothstep(-0.15, 0.2, no.get_noise_2d(x * 1.5, z * 1.5))
		return Color(maxf(sand, (1 - st) * (1 - g)), st, (1 - st) * (1 - sand) * g, 0)
	no.offset = Vector3(0, 0, 0)
	land(Vector4(G.SAND, G.ROCK, G.GRASS, G.SAND), [Vector3(1.08, 1.05, 1.0), Vector3(0.95, 0.9, 0.85), Vector3(0.85, 1.0, 0.7), Vector3.ONE])
	sea_at(0.0, Color(0.0, 0.10, 0.17), Color(0.05, 0.50, 0.50))
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	post_floor(G.DECK, Color(1.1, 1.1, 1.1))
	for s: float in [-1.0, 1.0]:  # big coast guns
		var p := on(s * 78, s * -8)
		var g := at(p, PI * 0.5 * -s)
		A(g, G.CONC, Color(1.1, 1.08, 1.0), 4)
		g.cyl(Vector3(0, -1, 0), 6, 5.4, 3.0, 16)
		A(g, G.HULL, Color(0.85, 0.9, 0.9), 4)
		B(g, 0, 4, 0, 6, 4, 7)
		A(g, G.BRUSH, Color(0.5, 0.52, 0.55), 3)
		for x: float in [-1.4, 1.4]: g.tube([[Vector3(x, 4.4, -3), 0.55, 0.55], [Vector3(x, 8.5, -15), 0.38, 0.38]], 12)
	tower(-46, 84, 22, G.HULL, Color.WHITE)
	tower(46, -84, 22, G.HULL, Color.WHITE)
	strew(60, func(x: float, z: float) -> void: if gy(x, z) > 0.5: tree("palm", x, z, rr(0.8, 1.35)), 1.0)
	strew(26, func(x: float, z: float) -> void: rock(x, z, rr(1, 4), G.ROCK, Color(1, 0.95, 0.88)))
	strew(24, func(x: float, z: float) -> void: if gy(x, z) > 0.6: crates(x, z), 1.0)
	strew(20, func(x: float, z: float) -> void: if gy(x, z) > 0.6: barrier(x, z, rr(0, 3), 5, G.CONC, Color(1.1, 1.08, 1.0)))
	tufts(4200, G.TUFT, Color(0.45, 0.62, 0.25), 0.5, 1.1)
	tufts(1300, G.FERN, Color(1.0, 1.1, 0.8), 0.9, 1.8)
	dust = Color(0.75, 0.70, 0.6)
	light(Vector3(-40, 150, 0), Color(1.0, 0.93, 0.80), 3.0, Color(0.52, 0.68, 0.92), 0.62)
	heaven({"top": Color(0.08, 0.28, 0.62), "hor": Color(0.46, 0.66, 0.84), "low": Color(0.1, 0.35, 0.45), "sunc": Color(1, 0.95, 0.8), "cloud": 0.4, "planet": Vector4(-0.5, 0.4, -0.75, 0.18), "pcol": Color(0.7, 0.7, 0.75), "pcol2": Color(0.55, 0.6, 0.7), "war": 0.7})
	fog(Color(0.50, 0.68, 0.82), 0.0013, 0.0018)
func m_temple() -> void:
	amp = 5.0
	for p: Vector3 in posts: pad(p.x, p.z, 17, 1.0)
	pad(0, 0, 34, 1.0)
	bases_std(G.DHULL, Color(1, 1.05, 1), ["strider", "speeder"])
	gens = [Vector3(-34, 0, 26), Vector3(34, 0, -26)]
	for q: Vector3 in gens: pad(q.x, q.z, 9, 1.0)
	core = Vector3(0, 0, 88)
	house(-40, -8, 0.0, 14, 14, 5.5, G.GLYPH, Color(1, 1, 0.95), true, false, Color(0.3, 1, 0.8))
	house(40, 8, 0.0, 14, 14, 5.5, G.GLYPH, Color(1, 1, 0.95), true, false, Color(0.3, 1, 0.8))
	land(Vector4(G.MUD, G.ROCK, G.GRASS, G.STONE), [Vector3(1.3, 1.25, 1.1), Vector3(0.9, 0.9, 0.8), Vector3(0.8, 0.85, 0.6), Vector3(0.95, 0.95, 0.85)])
	bases_build()
	for q: Vector3 in gens: prop("gen", on(q.x, q.z)).side = 0
	post_floor(G.GLYPH)
	var gc := Color(0.25, 1.0, 0.75)
	var g := at(on(0, 0, -0.3))
	A(g, G.GLYPH, Color.WHITE, 6)
	for i in 5: B(g, 0, 0.35 + i * 0.0, 0, 0.1, 0.1, 0.1)
	for s: float in [-1.0, 1.0]:  # steps of a great pyramid on both sides of the middle
		for i in 9:
			var h := at(on(s * (74 + i * 0.0), s * 30.0, -0.5))
			A(h, G.GLYPH if i % 2 == 0 else G.STONE, Color.WHITE, 6)
			B(h, 0, 1.5 + i * 3.0, 0, 46 - i * 4.6, 3.0, 40 - i * 4.0)
		var t := at(on(s * 74, s * 30.0, 26.5))
		A(t, G.WHITE, gc, 1, 3)
		t.tube([[Vector3(0, 0, 0), 0.4, 0.4], [Vector3(0, 3, 0), 1.6, 1.6], [Vector3(0, 7, 0), 0.05, 0.05]], 6)
		lamp(on(s * 74, s * 30.0, 30), gc, 5, 30)
	for i in 16:
		var a := TAU * i / 16
		column(on(cos(a) * 27, sin(a) * 27, -0.3), 1.2, 9 + (i % 3), G.GLYPH, Color.WHITE, 0.0 if i % 4 else rr(0.35, 0.7))
		if i % 2 == 0: lamp(on(cos(a) * 24, sin(a) * 24, 3), gc, 2.0, 11)
	for s: float in [-1.0, 1.0]:  # avenue of columns
		for i in 7: for e: float in [-1.0, 1.0]: column(on(s * 9, e * (36 + i * 7.5), -0.3), 0.8, 6.5, G.STONE, Color(0.95, 0.95, 0.85), rr(0.3, 0.8) if rng.randf() < 0.4 else 0.0)
	for e: float in [-1.0, 1.0]:  # gates
		var h := at(on(0, e * 58, -0.4))
		A(h, G.GLYPH, Color.WHITE, 5)
		for s: float in [-1.0, 1.0]: B(h, s * 7.5, 5, 0, 5, 11, 5)
		B(h, 0, 11.4, 0, 22, 2.6, 5.4)
		A(h, G.WHITE, gc, 1, 2.6)
		B(h, 0, 11.4, 2.75, 3, 1.2, 0.1)
		B(h, 0, 11.4, -2.75, 3, 1.2, 0.1)
	for i in 9:  # heads of forgotten kings
		var x := rr(-120, 120)
		var z := rr(-120, 120)
		if not clear_of(x, z, 6): continue
		var h := at(on(x, z, -1), rr(0, 6))
		A(h, G.STONE, Color(0.9, 0.9, 0.8), 4)
		B(h, 0, 2.6, 0, 3.6, 5.6, 3.4)
		B(h, 0, 3.0, -1.9, 0.9, 2.0, 0.9)
		B(h, 0, 4.2, -1.8, 3.4, 0.6, 0.7)
		A(h, G.WHITE, gc, 1, 2.2)
		for s: float in [-1.0, 1.0]: B(h, s * 0.95, 3.6, -1.72, 0.8, 0.35, 0.1)
	strew(30, func(x: float, z: float) -> void: tree("giant", x, z, rr(0.7, 1.1)), 7.0)
	strew(34, func(x: float, z: float) -> void: rock(x, z, rr(0.8, 3), G.STONE, Color(0.9, 0.9, 0.8)))
	strew(12, func(x: float, z: float) -> void: crates(x, z))
	tufts(4500, G.TUFT, Color(0.40, 0.45, 0.20), 0.6, 1.3)
	tufts(2200, G.FERN, Color(0.9, 0.95, 0.7), 0.8, 1.8)
	dust = Color(0.4, 0.38, 0.3)
	light(Vector3(-16, 105, 0), Color(1.0, 0.72, 0.42), 3.0, Color(0.42, 0.48, 0.62), 0.70)
	heaven({"top": Color(0.15, 0.22, 0.40), "hor": Color(0.62, 0.48, 0.40), "low": Color(0.3, 0.25, 0.2), "sunc": Color(1, 0.80, 0.60), "cloud": 0.45, "cloudc": Color(0.95, 0.90, 0.92), "stars": 0.4, "planet": Vector4(0.6, 0.38, -0.7, 0.34), "pcol": Color(0.55, 0.45, 0.5), "pcol2": Color(0.8, 0.6, 0.45), "ring": 1.0, "war": 0.5})
	fog(Color(0.42, 0.37, 0.36), 0.0019, 0.0065)
const DECKS := [  # the inside of the Resolute, 8 m a letter: # wall, . corridor, o hall, | door
	"####################", "#######oooooo#######", "#######oooooo#######", "###ooo#oooooo#ooo###", "###ooo|..oo..|ooo###", "###ooo##.##.##ooo###", "####.###.##.###.####", "#ooo.....oo.....ooo#", "#ooo##.##oo##.##ooo#", "#oooo.|.oooo.|.oooo#",
	"#oooo.|.oooo.|.oooo#", "#ooo##.##oo##.##ooo#", "#ooo.....oo.....ooo#", "####.###.##.###.####", "###ooo##.##.##ooo###", "###ooo|..oo..|ooo###", "###ooo#oooooo#ooo###", "#######oooooo#######", "#######oooooo#######", "####################"]
func m_cruiser() -> void:
	inside = true
	roof = 6.6
	var C := 8.0
	bases = [Vector3(0, 0, 66), Vector3(0, 0, -66)]
	posts = [Vector3(0, 0, 40), Vector3(-60, 0, 16), Vector3(0, 0, 0), Vector3(60, 0, -16), Vector3(0, 0, -40)]
	gens = [Vector3(-60, 0, 0), Vector3(60, 0, 0)]
	core = Vector3(0, 0, 60)
	var ch := func(i: int, j: int) -> String: return "#" if i < 0 or j < 0 or i > 19 or j > 19 else DECKS[j][i]
	for j in 20:
		for i in 20:
			var c: String = ch.call(i, j)
			if c == "#": continue
			var p := Vector3((i - 9.5) * C, 0, (j - 9.5) * C)
			var g := at(p)
			var h := 6.8 if c == "o" else 4.6
			A(g, G.DECK, Color(0.95, 0.97, 1.0), 4)
			B(g, 0, -0.5, 0, C, 1.0, C)
			A(g, G.DHULL if c != "o" else G.HULL, Color(0.8, 0.85, 0.9), 4)
			B(g, 0, h + 0.25, 0, C, 0.5, C)
			A(g, G.WHITE, Color(0.85, 0.94, 1.0), 1, 2.2)
			if c == "o": for s: float in [-1.0, 1.0]: B(g, s * 2.4, h - 0.03, 0, 0.35, 0.08, 5.0)
			else: B(g, 0, h - 0.03, 0, 1.6 if i % 2 == 0 else 4.0, 0.08, 0.4)
			if (i + j) % 2 == 0: lamp(p + Vector3(0, h - 1.0, 0), Color(0.8, 0.92, 1.0) if (i * 7 + j) % 5 else Color(1, 0.45, 0.3), 2.2, 11)
			A(g, G.GRATE, Color.WHITE, 2)
			if c != "o": B(g, 0, 0.02, 0, 1.2, 0.06, C)
			for d: Array in [[1, 0, PI * 0.5], [-1, 0, -PI * 0.5], [0, 1, 0.0], [0, -1, PI]]:
				var o: String = ch.call(i + d[0], j + d[1])
				var w := at(p, d[2])
				if o == "#":
					A(w, G.HULL, Color(0.72, 0.78, 0.84), 4)
					B(w, 0, h * 0.5, C * 0.5 + 0.2, C + 0.8, h, 0.4)
					A(w, G.DHULL, Color(1.1, 1.1, 1.2), 3)
					B(w, 0, 0.35, C * 0.5 - 0.1, C, 0.7, 0.3)
					B(w, 0, h - 0.4, C * 0.5 - 0.15, C, 0.6, 0.5)
					for s: float in [-1.0, 1.0]: B(w, s * (C * 0.5 - 0.25), h * 0.5, C * 0.5 - 0.2, 0.5, h, 0.6)
					A(w, G.WHITE, Color(0.3, 0.75, 1.0), 1, 2.0)
					B(w, 0, 0.78, C * 0.5 - 0.02, C - 1.0, 0.06, 0.08)
					if (i * 3 + j * 5) % 4 == 0:
						A(w, G.BITS, Color.WHITE, 3)
						B(w, 0, h * 0.5, C * 0.5 - 0.05, 3.2, h * 0.5, 0.25)
					elif (i * 5 + j * 3) % 7 == 0 and c == "o":
						A(w, G.WHITE, Color(0.2, 0.7, 0.9), 1, 0.9)
						B(w, 0, 2.2, C * 0.5 - 0.1, 2.6, 1.2, 0.1)
				elif c == "o" and o != "o":
					A(w, G.HULL, Color(0.72, 0.78, 0.84), 4)
					B(w, 0, 5.9, C * 0.5, C + 0.4, 2.2, 0.4)
				elif c != "o" and o == "o" or c == "|" or o == "|":
					A(w, G.DHULL, Color(1.0, 1.05, 1.15), 3)
					for s: float in [-1.0, 1.0]: B(w, s * 3.25, 2.3, C * 0.5 - 0.2, 1.7, 4.6, 0.6)
					B(w, 0, 4.1, C * 0.5 - 0.2, C, 1.2, 0.6)
			if c == "|": door(p, PI * 0.5, 4.8, 3.5)
	for q: Array in [[-4, 58], [4, 58], [-12, 62], [12, 62], [-20, 40], [20, 40], [-5, 5], [5, -5], [-9, 4], [9, -4], [-62, 8], [62, -8], [-64, -14], [64, 14], [-44, 30], [44, -30], [-4, -58], [4, -58], [-42, 42], [42, 42], [-42, -42], [42, -42], [-12, -56], [12, -56], [-58, 22], [58, 22], [-58, -22], [58, -22]]: crates(q[0], q[1], 0.0)
	for q: Array in [[0, 0], [-60, 0], [60, 0]]:  # reactors in the halls
		var g := at(Vector3(q[0], 0, q[1] + (6.5 if q[0] == 0 else 9)))
		A(g, G.DHULL, Color(1.2, 1.2, 1.3), 3)
		g.cyl(Vector3.ZERO, 1.3, 1.1, 0.9, 14)
		g.cyl(Vector3(0, 5.6, 0), 1.0, 1.4, 1.2, 14)
		A(g, G.WHITE, Color(0.25, 0.8, 1.0), 1, 2.6)
		g.cyl(Vector3(0, 0.9, 0), 0.6, 0.6, 4.7, 12)
	for s in 2: vpads[s] = []
	for q: Vector3 in gens: prop("gen", q).side = 0
	light(Vector3(-60, 0, 0), Color.WHITE, 0.0, Color(0.42, 0.50, 0.62), 0.62)
	sun.visible = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	fog(Color(0.20, 0.26, 0.34), 0.008, 0.012)
	dust = Color(0.3, 0.32, 0.35)
func hulk(p: Vector3, yaw: float, l: float, side: int, solid_ := true) -> void:  # the hull of a very large ship
	var g := geo(p)
	g.xf = Transform3D(Basis(Vector3.UP, yaw), p)
	g.solid = solid_
	var c := Color(0.95, 0.96, 0.98) if side == 0 else Color(0.42, 0.42, 0.47)
	var gl := Color(0.35, 0.75, 1.0) if side == 0 else Color(1.0, 0.35, 0.15)
	Vehicle.capital_shape(g, l, side, c, gl)
	g.solid = true
func m_yard() -> void:
	inside = true
	roof = 60.0
	posts = [Vector3(0, 0, 84), Vector3(-62, 0, 38), Vector3(0, 0, 0), Vector3(62, 0, -38), Vector3(0, 0, -84)]
	bases = [Vector3(0, 0, 122), Vector3(0, 0, -122)]
	gens = [Vector3(-30, 0, 20), Vector3(30, 0, -20)]
	core = Vector3(0, 0, 84)
	var deck := func(x: float, z: float, w: float, d: float) -> void:
		var g := at(Vector3(x, 0, z))
		A(g, G.DECK, Color(0.9, 0.93, 1.0), 4)
		B(g, 0, -0.6, 0, w, 1.2, d)
		A(g, G.BITS, Color.WHITE, 5)
		B(g, 0, -2.2, 0, w * 0.92, 2.0, d * 0.92)
		A(g, G.HAZ, Color.WHITE, 3)
		for s: float in [-1.0, 1.0]:
			B(g, s * (w * 0.5 - 0.3), 0.03, 0, 0.6, 0.08, d)
			B(g, 0, 0.03, s * (d * 0.5 - 0.3), w, 0.08, 0.6)
	for q: Array in [[0, 122, 80, 44], [0, -122, 80, 44], [0, 84, 60, 34], [0, -84, 60, 34], [0, 0, 64, 60], [-62, 38, 44, 44], [62, -38, 44, 44], [62, 44, 34, 34], [-62, -44, 34, 34], [0, 48, 18, 44], [0, -48, 18, 44], [-32, 64, 26, 16], [32, -64, 26, 16], [-36, 14, 16, 14], [36, -14, 16, 14], [42, 22, 30, 14], [-42, -22, 30, 14], [40, 70, 34, 14], [-40, -70, 34, 14], [62, 4, 16, 48], [-62, -4, 16, 48]]: deck.call(q[0], q[1], q[2], q[3])
	for q: Array in [[-26, 96, 14, 5, 8], [26, 96, 14, 5, 8], [-26, -96, 14, 5, 8], [26, -96, 14, 5, 8], [-18, 20, 10, 6, 6], [18, -20, 10, 6, 6], [20, 18, 8, 4, 8], [-20, -18, 8, 4, 8], [-74, 46, 10, 5, 12], [74, -46, 10, 5, 12], [66, 50, 10, 4, 8], [-66, -50, 10, 4, 8], [-52, 28, 5, 3, 5], [52, -28, 5, 3, 5]]:
		var g := at(Vector3(q[0], 0, q[1]))
		A(g, G.HULL if rng.randf() < 0.5 else G.DHULL, Color(0.85, 0.88, 0.95) if rng.randf() < 0.5 else Color(1.2, 0.9, 0.6), 4)
		B(g, 0, q[3] * 0.5, 0, q[2], q[3], q[4])
		A(g, G.WHITE, Color(1, 0.75, 0.3), 1, 2.5)
		B(g, 0, q[3] - 0.5, -q[4] * 0.5 - 0.03, q[2] * 0.7, 0.2, 0.1)
		lamp(Vector3(q[0], q[3] + 1.5, q[1] - q[4] * 0.6), Color(1, 0.8, 0.5), 2.5, 14)
	for s: float in [-1.0, 1.0]:  # arms that hold the ships that are being built
		for i in 4:
			var g := at(Vector3(s * 96, 0, -90 + i * 60))
			A(g, G.DHULL, Color(1.2, 1.1, 0.9), 5)
			B(g, 0, 16, 0, 5, 60, 6)
			B(g, s * -4, 44, 0, 34, 4, 5)
			A(g, G.WHITE, Color(1, 0.6, 0.2), 1, 3)
			B(g, s * -20, 41.8, 0, 1, 0.4, 3)
	hulk(Vector3(-150, 18, 10), 0.0, 230, 0, false)
	hulk(Vector3(160, 26, -20), PI, 260, 1, false)
	for i in 22: crates(rr(-26, 26), rr(-24, 24), 0.0)
	for i in 8: crates(rr(-34, 34), [84.0, -84.0][i % 2] + rr(-12, 12), 0.0)
	for i in 6: crates([-62.0, 62.0][i % 2] + rr(-14, 14), [38.0, -38.0][i % 2] + rr(-14, 14), 0.0)
	for q: Vector3 in gens: prop("gen", q).side = 0
	for s in 2:
		var f := 1.0 if s == 0 else -1.0
		vpads[s] = [["tank", Vector3(-24, 0, 116 * f), 0.0 if s == 0 else PI], ["speeder", Vector3(20, 0, 114 * f), 0.0 if s == 0 else PI], ["fighter", Vector3(-30, 50, 200 * f), 0.0 if s == 0 else PI], ["interceptor", Vector3(30, 50, 200 * f), 0.0 if s == 0 else PI], ["bomber", Vector3(0, 60, 210 * f), 0.0 if s == 0 else PI]]
	light(Vector3(-34, 60, 0), Color(1.0, 0.95, 0.88), 2.4, Color(0.34, 0.42, 0.60), 0.55)
	heaven({"top": Color(0.004, 0.005, 0.012), "hor": Color(0, 0, 0), "cloud": -1.0, "stars": 1.0, "neb": Color(0.10, 0.12, 0.30), "neb2": Color(0.05, 0.22, 0.28), "planet": Vector4(0.2, -0.45, -0.7, 0.85), "pcol": Color(0.10, 0.20, 0.32), "pcol2": Color(0.26, 0.28, 0.20), "sunc": Color(1, 0.95, 0.85), "war": 1.2})
	fog(Color.BLACK, 0.0)
	dust = Color(0.35, 0.36, 0.4)
func m_space() -> void:
	flying = true
	inside = true
	bases = [Vector3(0, 0, 900), Vector3(0, 0, -900)]
	posts = [Vector3(0, 0, 300), Vector3(-300, 40, 100), Vector3(0, 0, 0), Vector3(300, -40, -100), Vector3(0, 0, -300)]
	for i in 130:  # the pieces of the moon
		var a := rr(0, TAU)
		var r := pow(rng.randf(), 0.6) * 900.0
		var p := Vector3(cos(a) * r, rr(-190, 190) * (1.0 - r / 1400.0), sin(a) * r * 0.75)
		var s := rr(4, 20) if i > 14 else rr(35, 90)
		if absf(p.x) < 60 and s > 30: p.x += 160
		if absf(p.z) > 560 and absf(p.x) < 200: continue
		var g := geo(p)
		g.xf = Transform3D(Basis(Vector3(rr(-1, 1), 1, rr(-1, 1)).normalized(), rr(0, 6)), p)
		A(g, G.ROCK if i % 3 else G.DROCK, Color(0.85, 0.82, 0.8), 12)
		g.stone(Vector3.ZERO, Vector3(s, s * rr(0.6, 0.9), s * rr(0.7, 1.0)), rng.randi() % 999, 0.16, 14, 10)
	for i in 6:  # broken ships
		var p := Vector3(rr(-500, 500), rr(-120, 120), rr(-350, 350))
		var g := geo(p)
		g.xf = Transform3D(Basis(Vector3(1, 1, 0).normalized(), rr(0, 6)), p)
		A(g, G.SHIP, Color(0.6, 0.6, 0.62), 14)
		g.box(Vector3.ZERO, Vector3(16, 12, 44))
		A(g, G.BITS, Color.WHITE, 8)
		g.box(Vector3(0, 0, 24), Vector3(12, 9, 8))
	for s in 2:
		var f := 1.0 if s == 0 else -1.0
		vpads[s] = []
		for i in 9: vpads[s].append([["fighter", "interceptor", "bomber"][i % 3], Vector3((i - 4) * 34, 20 + (i % 3) * 14, 640 * f), 0.0 if s == 0 else PI])
	light(Vector3(-22, 58, 0), Color(1.0, 0.94, 0.86), 2.6, Color(0.30, 0.34, 0.50), 0.55)
	heaven({"top": Color(0.004, 0.004, 0.010), "hor": Color(0, 0, 0), "cloud": -1.0, "stars": 1.0, "neb": Color(0.15, 0.045, 0.11), "neb2": Color(0.02, 0.09, 0.14), "planet": Vector4(0.55, -0.12, -0.75, 0.42), "pcol": Color(0.62, 0.42, 0.28), "pcol2": Color(0.35, 0.20, 0.22), "ring": 1.0, "sunc": Color(1, 0.93, 0.8), "war": 1.5})
	fog(Color.BLACK, 0.0)
