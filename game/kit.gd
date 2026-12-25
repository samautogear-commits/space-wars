class_name Kit
# Weapons in the hand. The grip is at the origin, forward is -z.
static var cache := {}
static func inst(m: Mesh, mt: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mt
	return i
static func gun(kind: String, side: int, glow := Color.WHITE, far := false) -> Node3D:
	var k := str([kind, side, glow])
	if not cache.has(k): cache[k] = _gun(kind, side, glow)
	var d: Array = cache[k]
	var n := inst(d[0], G.mat("surf"))
	n.set_meta("fore", d[1])
	n.set_meta("muzzle", d[2])
	n.set_meta("sight", d[3])
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if far: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d.size() > 4:
		for e: Array in d[4]:
			var b := inst(e[0], G.mat("glow"))
			b.position = e[1]
			b.rotation = e[2]
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.name = "blade%d" % n.get_child_count()
			n.add_child(b)
	return n
static func tube_z(g: Geo, p: Vector3, z0: float, z1: float, r: float, sides := 12, r2 := -1.0) -> void:
	sides = maxi(sides, 16) if g.tiny else sides
	g.tube([[p + Vector3(0, 0, z0), r, r], [p + Vector3(0, 0, z1), r if r2 < 0 else r2, r if r2 < 0 else r2]], sides)
static func beam(len: float, r: float, c: Color) -> ArrayMesh:  # a bar of light along -z
	var g := Geo.new()
	g.set_mat(G.WHITE, c)
	g.tube([[Vector3(0, 0, 0), r * 0.6, r * 0.6], [Vector3(0, 0, -0.03), r, r], [Vector3(0, 0, -len * 0.92), r, r], [Vector3(0, 0, -len), r * 0.1, r * 0.1]], 8)
	return g.mesh()
static func _gun(kind: String, side: int, gl: Color) -> Array:
	var g := Geo.new()
	g.solid = false
	g.tiny = true
	var bx := func(p: Vector3, s: Vector3, rx := 0.0) -> void: g.box(p, s, Basis(Vector3.RIGHT, rx), true)
	var body := func() -> void: g.set_mat(G.CARBON, Color(1.5, 1.5, 1.6), 0, 0.25)
	var shell := func() -> void: g.set_mat(G.ARMOR, Color(0.75, 0.76, 0.76) if side == 0 else Color(0.20, 0.20, 0.22), 0, 0.4)
	var metal := func() -> void: g.set_mat(G.BRUSH, Color(0.42, 0.43, 0.46), 0, 0.3)
	var lamp := func(e := 2.0) -> void: g.set_mat(G.WHITE, gl, e)
	body.call()
	if kind in ["blade", "staff", "twinblade"]:
		metal.call()
		var hl: float = {"blade": 0.26, "staff": 1.05, "twinblade": 0.42}[kind]
		var off: float = {"blade": 0.17, "staff": 0.62, "twinblade": 0.21}[kind]
		tube_z(g, Vector3.ZERO, off, off - hl, 0.016)
		body.call()
		for i in (4 if kind != "staff" else 9): tube_z(g, Vector3.ZERO, off - 0.05 - i * 0.05 * (1.0 if kind != "staff" else 2.0), off - 0.075 - i * 0.05 * (1.0 if kind != "staff" else 2.0), 0.0195)
		g.set_mat(G.BRUSH, Color(0.95, 0.75, 0.35) if side == 0 else Color(0.35, 0.33, 0.38), 0, 0.2)
		tube_z(g, Vector3.ZERO, off - hl + 0.04, off - hl - 0.02, 0.024, 12, 0.019)
		if kind != "blade": tube_z(g, Vector3.ZERO, off + 0.02, off - 0.04, 0.019, 12, 0.024)
		lamp.call(2.5)
		bx.call(Vector3(0, 0.018, off - hl + 0.07), Vector3(0.008, 0.008, 0.02))
		var L := []
		if kind == "blade": L = [[beam(1.02, 0.019, gl), Vector3(0, 0, off - hl - 0.02), Vector3.ZERO]]
		elif kind == "staff": L = [[beam(0.42, 0.024, gl), Vector3(0, 0, off - hl - 0.02), Vector3.ZERO], [beam(0.22, 0.020, gl), Vector3(0, 0, off + 0.02), Vector3(0, PI, 0)]]
		else: L = [[beam(0.92, 0.019, gl), Vector3(0, 0, off - hl - 0.02), Vector3.ZERO], [beam(0.92, 0.019, gl), Vector3(0, 0, off + 0.02), Vector3(0, PI, 0)]]
		return [g.mesh(), Vector3(0, 0, 0.12), Vector3(0, 0, -1.1), Vector3.ZERO, L]
	if kind == "orb":
		lamp.call(3.0)
		g.ball(Vector3(0, 0.05, -0.08), Vector3.ONE * 0.035, 12, 8)
		return [g.mesh(), Vector3.ZERO, Vector3(0, 0.05, -0.15), Vector3.ZERO]
	# the grip of every gun
	bx.call(Vector3(0, -0.035, 0.010), Vector3(0.034, 0.115, 0.048), 0.28)
	var fore := Vector3(0, -0.012, -0.30)
	var mz := Vector3(0, 0.045, -0.62)
	var sight := Vector3(0, 0.125, 0)
	match kind:
		"rifle":
			shell.call()
			bx.call(Vector3(0, 0.045, -0.10), Vector3(0.056, 0.082, 0.32))
			bx.call(Vector3(0, 0.030, 0.185), Vector3(0.044, 0.090, 0.17), 0.10)
			bx.call(Vector3(0, 0.045, -0.36), Vector3(0.050, 0.062, 0.20))
			body.call()
			bx.call(Vector3(0, -0.010, 0.275), Vector3(0.048, 0.145, 0.022))
			bx.call(Vector3(0, -0.045, -0.13), Vector3(0.036, 0.095, 0.070), -0.18)
			bx.call(Vector3(0, 0.005, -0.33), Vector3(0.056, 0.030, 0.17))
			bx.call(Vector3(0, 0.092, -0.12), Vector3(0.026, 0.014, 0.34))
			metal.call()
			tube_z(g, Vector3(0, 0.050, 0), -0.44, -0.62, 0.015)
			tube_z(g, Vector3(0, 0.050, 0), -0.56, -0.64, 0.023)
			body.call()
			bx.call(Vector3(0, 0.125, -0.06), Vector3(0.034, 0.045, 0.085))
			lamp.call(1.4)
			bx.call(Vector3(0, 0.128, -0.018), Vector3(0.022, 0.026, 0.004))
			for s: float in [-1.0, 1.0]: bx.call(Vector3(s * 0.029, 0.055, -0.13), Vector3(0.003, 0.010, 0.15))
			mz.z = -0.66
			sight = Vector3(0, 0.155, 0)
		"smg":
			shell.call()
			bx.call(Vector3(0, 0.045, -0.08), Vector3(0.058, 0.085, 0.26))
			bx.call(Vector3(0, 0.050, -0.26), Vector3(0.044, 0.056, 0.12))
			body.call()
			bx.call(Vector3(0, 0.020, 0.13), Vector3(0.026, 0.050, 0.14))
			bx.call(Vector3(0, -0.005, 0.21), Vector3(0.040, 0.110, 0.020))
			bx.call(Vector3(0, -0.055, -0.10), Vector3(0.030, 0.130, 0.045), -0.10)
			bx.call(Vector3(0, 0.0, -0.23), Vector3(0.030, 0.060, 0.030))
			metal.call()
			tube_z(g, Vector3(0, 0.052, 0), -0.30, -0.42, 0.020)
			lamp.call(1.8)
			for i in 3: bx.call(Vector3(0, 0.092, -0.04 - i * 0.05), Vector3(0.030, 0.006, 0.022))
			fore = Vector3(0, -0.02, -0.24)
			mz = Vector3(0, 0.052, -0.44)
		"lmg":
			shell.call()
			bx.call(Vector3(0, 0.050, -0.12), Vector3(0.090, 0.120, 0.40))
			bx.call(Vector3(0, 0.030, 0.20), Vector3(0.060, 0.110, 0.20), 0.05)
			body.call()
			tube_z(g, Vector3(0, -0.055, 0), -0.08, -0.22, 0.062, 16)
			bx.call(Vector3(0, 0.125, -0.10), Vector3(0.030, 0.030, 0.30))
			bx.call(Vector3(0, -0.010, 0.31), Vector3(0.060, 0.150, 0.025))
			g.set_mat(G.GRATE, Color(1.2, 1.2, 1.2), 0, 0.3)
			tube_z(g, Vector3(0, 0.055, 0), -0.32, -0.62, 0.036, 14)
			metal.call()
			tube_z(g, Vector3(0, 0.055, 0), -0.60, -0.80, 0.019)
			tube_z(g, Vector3(0, 0.055, 0), -0.76, -0.84, 0.030)
			lamp.call(1.8)
			for s: float in [-1.0, 1.0]: bx.call(Vector3(s * 0.046, 0.060, -0.10), Vector3(0.004, 0.018, 0.20))
			fore = Vector3(0, -0.005, -0.40)
			mz = Vector3(0, 0.055, -0.86)
		"rotary":
			shell.call()
			bx.call(Vector3(0, 0.040, -0.06), Vector3(0.130, 0.150, 0.34))
			bx.call(Vector3(0, 0.140, -0.02), Vector3(0.036, 0.040, 0.22))
			body.call()
			tube_z(g, Vector3(0.105, 0.0, 0), 0.06, -0.14, 0.075, 16)
			tube_z(g, Vector3(0, 0.040, 0), -0.22, -0.32, 0.076, 16)
			tube_z(g, Vector3(0, 0.040, 0), -0.52, -0.56, 0.074, 16)
			metal.call()
			for i in 6:
				var a := TAU * i / 6
				tube_z(g, Vector3(cos(a) * 0.045, 0.040 + sin(a) * 0.045, 0), -0.30, -0.80, 0.014, 8)
			lamp.call(2.0)
			tube_z(g, Vector3(0, 0.040, 0), -0.325, -0.345, 0.050, 16)
			fore = Vector3(0, 0.155, -0.10)
			fore = Vector3(-0.07, 0.03, -0.26)
			mz = Vector3(0, 0.040, -0.84)
		"sniper":
			shell.call()
			bx.call(Vector3(0, 0.045, -0.12), Vector3(0.050, 0.075, 0.42))
			bx.call(Vector3(0, 0.030, 0.23), Vector3(0.042, 0.085, 0.24), 0.08)
			bx.call(Vector3(0, 0.072, 0.20), Vector3(0.034, 0.030, 0.13))
			body.call()
			bx.call(Vector3(0, -0.005, 0.355), Vector3(0.046, 0.135, 0.022))
			bx.call(Vector3(0, 0.0, -0.36), Vector3(0.046, 0.030, 0.22))
			bx.call(Vector3(0, -0.040, -0.16), Vector3(0.034, 0.080, 0.080))
			metal.call()
			tube_z(g, Vector3(0, 0.050, 0), -0.32, -1.02, 0.014)
			tube_z(g, Vector3(0, 0.050, 0), -0.96, -1.08, 0.024)
			for s: float in [-1.0, 1.0]: bx.call(Vector3(s * 0.020, 0.050, -0.60), Vector3(0.006, 0.030, 0.40))
			body.call()
			tube_z(g, Vector3(0, 0.130, 0), 0.05, -0.22, 0.022, 14)
			tube_z(g, Vector3(0, 0.130, 0), -0.20, -0.27, 0.031, 14)
			tube_z(g, Vector3(0, 0.130, 0), 0.09, 0.03, 0.027, 14)
			bx.call(Vector3(0, 0.100, -0.08), Vector3(0.020, 0.030, 0.10))
			lamp.call(1.6)
			tube_z(g, Vector3(0, 0.130, 0), -0.271, -0.273, 0.026, 14)
			for i in 4: bx.call(Vector3(0, 0.068, -0.42 - i * 0.10), Vector3(0.012, 0.008, 0.045))
			fore = Vector3(0, -0.010, -0.38)
			mz = Vector3(0, 0.050, -1.10)
			sight = Vector3(0, 0.13, 0.1)
		"pistol":
			shell.call()
			bx.call(Vector3(0, 0.045, -0.06), Vector3(0.038, 0.056, 0.22))
			body.call()
			bx.call(Vector3(0, 0.010, -0.09), Vector3(0.030, 0.026, 0.12))
			bx.call(Vector3(0, 0.078, -0.05), Vector3(0.016, 0.012, 0.18))
			metal.call()
			tube_z(g, Vector3(0, 0.048, 0), -0.16, -0.25, 0.013)
			tube_z(g, Vector3(0, 0.048, 0), -0.22, -0.26, 0.018)
			lamp.call(1.8)
			for s: float in [-1.0, 1.0]: bx.call(Vector3(s * 0.0195, 0.052, -0.06), Vector3(0.002, 0.010, 0.10))
			mz = Vector3(0, 0.048, -0.27)
	# the small things that make it a tool: guard, trigger, rail, screws, slits, muzzle, cable
	var q: Array = {"rifle": [0.028, 0.004, -0.25, 0.103, -0.27, 0.05, 0.050, 0.0235, -0.61], "smg": [0.029, 0.01, -0.18, 0.096, -0.16, 0.03, 0.052, 0.0205, -0.40], "lmg": [0.045, 0.0, -0.30, 0.145, -0.24, 0.04, 0.055, 0.0305, -0.80], "rotary": [0.065, -0.02, -0.21, 0.165, -0.11, 0.08, 0.040, 0.0, 0.0], "sniper": [0.025, 0.012, -0.31, 0.086, -0.32, 0.06, 0.050, 0.0245, -1.03], "pistol": [0.019, 0.028, -0.15, 0.088, -0.13, 0.03, 0.048, 0.0185, -0.24]}[kind]
	metal.call()
	bx.call(Vector3(0, -0.018, -0.032), Vector3(0.007, 0.028, 0.008), -0.25)
	body.call()
	bx.call(Vector3(0, -0.044, -0.045), Vector3(0.010, 0.005, 0.060))
	bx.call(Vector3(0, -0.022, -0.075), Vector3(0.010, 0.046, 0.005), 0.2)
	for i in 5: bx.call(Vector3(0, -0.010 - i * 0.017, 0.030 + i * 0.0045), Vector3(0.037, 0.006, 0.012), 0.28)
	var z: float = q[4]
	while z < q[5]:  # teeth of the rail
		bx.call(Vector3(0, q[3], z), Vector3(0.022, 0.0075, 0.0085))
		z += 0.0165
	for s: float in [-1.0, 1.0]:
		metal.call()
		for y: float in [q[1] + 0.012, q[6] + 0.024]:
			for x: float in [0.035, q[2] * 0.45, q[2] + 0.02]: g.tube([[Vector3(s * (q[0] - 0.002), y, x), 0.0050, 0.0050], [Vector3(s * (q[0] + 0.0018), y, x), 0.0040, 0.0040]], 6)
		body.call()
		for i in 4: bx.call(Vector3(s * q[0], q[6] - 0.020, q[2] + 0.055 + i * 0.013), Vector3(0.0035, 0.018, 0.0075), -0.35)
		shell.call()
		bx.call(Vector3(s * q[0], q[6] - 0.004, q[2] * 0.30), Vector3(0.006, 0.030, 0.075))
	if q[7] > 0.0:
		body.call()
		for i in 3: tube_z(g, Vector3(0, q[6], 0), q[8] - i * 0.013, q[8] - 0.0065 - i * 0.013, q[7] + 0.0016)
		g.set_mat(G.CARBON, Color(0.05, 0.05, 0.05), 0, 0.2)
		tube_z(g, Vector3(0, q[6], 0), mz.z + 0.030, mz.z + 0.0185, q[7] * 0.62)
	if kind in ["rifle", "lmg", "sniper"]:
		g.set_mat(G.CARBON, Color(0.7, 0.7, 0.72), 0, 0.1)
		g.tube([[Vector3(0.026, 0.0, -0.04), 0.004, 0.004], [Vector3(0.036, -0.012, -0.12), 0.004, 0.004], [Vector3(0.030, 0.0, -0.22), 0.004, 0.004], [Vector3(0.022, 0.03, -0.27), 0.004, 0.004]], 8)
	return [g.mesh(), fore, mz, sight]
# which weapons a fighter holds, and how
static func outfit(weapon: String, side: int, hero := "") -> Array:
	var gl: Color = Data.HEROES[hero].col if hero != "" else G.BOLT[side]
	if weapon in ["blade", "staff", "twinblade", "orb"]:
		return [weapon, [gun(weapon, side, gl)] if weapon != "orb" else [gun("orb", side, gl), gun("orb", side, gl)]]
	var d: Dictionary = Data.GUNS[weapon]
	var m: String = d.m
	if d.get("dual", false): return ["dual", [gun(m, side, gl), gun(m, side, gl)]]
	return [{"rifle": "rifle", "smg": "rifle", "sniper": "rifle", "lmg": "rifle", "rotary": "heavy", "pistol": "pistol"}[m], [gun(m, side, gl)]]
