class_name Suit
# Builds every fighter: a sculpted body in a dark under-suit, with curved armour plates, a helmet or a face, and gear.  Front is -z.
static var D := {}
static var cache := {}
static func data() -> Dictionary:
	if not D.is_empty(): return D
	D = FileAccess.open("res://baked/body.dat", FileAccess.READ).get_var()
	for bk: String in ["body0", "body1"]:
		var b: Dictionary = D[bk]
		for r: String in b.parts:
			var o: Dictionary = b.parts[r]
			var nn := PackedVector3Array()
			var bn := PackedInt32Array()
			var ww := PackedFloat32Array()
			for i: int in o.v:
				nn.append(b.N[i])
				bn.append_array([b.W[i][0], b.W[i][1], 0, 0])
				ww.append_array([1.0 - b.W[i][2], b.W[i][2], 0.0, 0.0])
			o.n = nn
			o.b = bn
			o.w = ww
	return D
static func shape(s: Dictionary, am: Dictionary) -> PackedVector3Array:
	var P: PackedVector3Array = s.P.duplicate()
	for nm: String in am:
		var a: float = am[nm]
		if absf(a) < 0.004 or not s.morph.has(nm): continue
		var ix: PackedInt32Array = s.morph[nm][0]
		var dv: PackedVector3Array = s.morph[nm][1]
		for j in ix.size(): P[ix[j]] += dv[j] * a
	return P
static func fill(g: Geo, n: int) -> void:
	var c := PackedColorArray()
	c.resize(n)
	c.fill(g.tint)
	g.c.append_array(c)
	var u := PackedVector2Array()
	u.resize(n)
	u.fill(Vector2(g.layer, g.glow))
	g.uv2.append_array(u)
static func part(g: Geo, s: Dictionary, P: PackedVector3Array, r: String, off: float) -> void:
	var o: Dictionary = s.parts[r]
	var N: PackedVector3Array = o.n
	var ixs: PackedInt32Array = o.v
	var n := ixs.size()
	var base := g.v.size()
	for i in n:
		g.v.append(P[ixs[i]] + N[i] * off)
		g.uv.append(o.u[i] / g.ts)
	g.n.append_array(N)
	g.bones.append_array(o.b)
	g.wts.append_array(o.w)
	fill(g, n)
	for t: int in o.t: g.ix.append(base + t)
# a curved plate that lies round a limb or a chest. angles in degrees, 0 = front, + = to the right
static var stepped := true
static var skinp := PackedVector3Array()  # the body the plates must not sink into
static func plate(g: Geo, c: Vector3, y0: float, y1: float, r0: Vector2, r1: Vector2, a0: float, a1: float, th: float, b0: int, b1 := -1, n := 7, m := 3, swell := 0.0) -> void:
	var near: Array[Vector3] = []  # angle, height, distance of the skin around here
	if not b0 in [3, 12, 15]:
		for p: Vector3 in skinp:
			if absf(c.x) < 0.05 and absf(p.x) > 0.158: continue
			if p.y < y0 - 0.025 or p.y > y1 + 0.025: continue
			if absf(p.x - c.x) > r0.x * 1.45 + 0.02 or (absf(c.x) > 0.05 and p.x * c.x < 0): continue
			var l := Vector2(p.x - c.x, p.z - c.z).length()
			if l < maxf(r0.x, r1.x) * 1.7: near.append(Vector3(atan2(p.x - c.x, -(p.z - c.z)), p.y, l))
	var U := [0.0, 0.05]
	for i in range(1, n): U.append(lerpf(0.05, 0.95, float(i) / n))
	U.append_array([0.95, 1.0])
	var V := [0.0, 0.07]
	for i in range(1, m): V.append(lerpf(0.07, 0.93, float(i) / m))
	V.append_array([0.93, 1.0])
	var base := g.v.size()
	for j: int in V.size():
		for i: int in U.size():
			var a := deg_to_rad(lerpf(a0, a1, U[i]))
			var rim := i == 0 or i == U.size() - 1 or j == 0 or j == V.size() - 1
			var r := r0.lerp(r1, V[j]) + Vector2.ONE * ((-0.004 if rim else th) + swell * sin(PI * V[j]) * sin(PI * U[i]))
			var py := lerpf(y0, y1, V[j])
			if not near.is_empty():
				var need := 0.0
				for z: Vector3 in near:
					if absf(z.y - py) < 0.024 and absf(wrapf(z.x - a, -PI, PI)) < 0.30: need = maxf(need, z.z)
				var have := Vector2(sin(a) * r.x, cos(a) * r.y).length()
				need += 0.001 if rim else th * 0.75 + 0.004
				if have < need: r *= need / have
			var p := c + Vector3(sin(a) * r.x, py, -cos(a) * r.y)
			var nn := Vector3(sin(a) * r.y, (r0.x - r1.x) * 0.4, -cos(a) * r.x).normalized()
			if rim: nn = (nn + Vector3(cos(a), 0, sin(a)) * (-0.9 if i == 0 else 0.9 if i == U.size() - 1 else 0.0) + Vector3.UP * (-0.9 if j == 0 else 0.9 if j == V.size() - 1 else 0.0)).normalized()
			var w := 0.0 if b1 < 0 else 1.0 - float(V[j])
			g._vert(p, nn, Vector2(a * r.x, -p.y) / g.ts, b0, b1, w)
	var k := U.size()
	for j in V.size() - 1:
		for i in k - 1:
			var q := base + j * k + i
			for x: int in [q + 1, q + 1 + k, q + k, q + 1, q + k, q]: g.ix.append(x)
	if stepped and g.layer == G.ARMOR and y1 - y0 > 0.09 and a1 - a0 > 60:  # a second, smaller plate on top of the first
		stepped = false
		var t := g.tint
		g.set_mat(G.ARMOR, t * 0.90, 0, g.ts)
		var u := 0.16 if b1 < 0 else 0.1
		plate(g, c, lerpf(y0, y1, u), lerpf(y0, y1, 1.0 - u * 1.3), r0.lerp(r1, u), r0.lerp(r1, 1.0 - u * 1.3), lerpf(a0, a1, 0.2), lerpf(a0, a1, 0.8), th + 0.0055, b0, b1, n, m, swell)
		g.set_mat(G.ARMOR, t, 0, g.ts)
		stepped = true
static func hand(g: Geo, s: float, off: float) -> void:
	var h: Dictionary = D.hand
	var P: PackedVector3Array = h.P
	var N: PackedVector3Array = h.N
	var base := g.v.size()
	var fa := 5 if s < 0 else 8
	for i in P.size():
		var p := P[i] + N[i] * off
		g.v.append(Vector3(p.x * s, p.y, p.z))
		g.n.append(Vector3(N[i].x * s, N[i].y, N[i].z))
		var w := smoothstep(0.955, 0.905, P[i].y) * 0.4 + 0.6 * smoothstep(0.93, 0.89, P[i].y)
		g.bones.append_array([fa, fa + 1, 0, 0])
		g.wts.append_array([1.0 - w, w, 0.0, 0.0])
		g.uv.append(Vector2(P[i].z, -P[i].y) / g.ts)
	fill(g, P.size())
	var t: PackedInt32Array = h.T
	for i in range(0, t.size(), 3):
		for x: int in [0, 1 if s > 0 else 2, 2 if s > 0 else 1]: g.ix.append(base + t[i + x])
static func ring(g: Geo, a: Array, sides := 14, cap := true) -> void: g.tube(a, sides, cap)
# everything one fighter wears
static func colours(l: Dictionary) -> Array:
	var h: String = l.get("hero", "")
	if h != "":
		return {"sela": [Color(0.92, 0.88, 0.80), Color(0.72, 0.50, 0.20), Color(0.16, 0.15, 0.17)], "orin": [Color(0.22, 0.38, 0.36), Color(0.75, 0.68, 0.50), Color(0.13, 0.16, 0.17)], "juno": [Color(0.55, 0.16, 0.20), Color(0.85, 0.80, 0.72), Color(0.15, 0.13, 0.16)], "brakk": [Color(0.85, 0.48, 0.14), Color(0.35, 0.36, 0.38), Color(0.12, 0.12, 0.13)], "wren": [Color(0.20, 0.45, 0.75), Color(0.95, 0.93, 0.90), Color(0.13, 0.14, 0.18)], "ilya": [Color(0.33, 0.38, 0.28), Color(0.55, 0.50, 0.38), Color(0.13, 0.14, 0.12)], "vexis": [Color(0.11, 0.09, 0.14), Color(0.42, 0.18, 0.60), Color(0.05, 0.05, 0.06)], "nyx": [Color(0.16, 0.08, 0.07), Color(0.95, 0.50, 0.15), Color(0.07, 0.05, 0.05)], "dross": [Color(0.38, 0.28, 0.17), Color(0.75, 0.30, 0.10), Color(0.12, 0.10, 0.09)], "halcyon": [Color(0.88, 0.90, 0.92), Color(0.20, 0.22, 0.25), Color(0.10, 0.10, 0.11)], "ophra": [Color(0.22, 0.23, 0.30), Color(0.85, 0.72, 0.28), Color(0.10, 0.10, 0.13)], "rhule": [Color(0.24, 0.24, 0.26), Color(0.62, 0.10, 0.09), Color(0.09, 0.09, 0.10)]}[h]
	var c: Array = [Color(0.60, 0.60, 0.58), Color(0.10, 0.46, 0.60), Color(0.20, 0.23, 0.27)] if l.side == 0 else [Color(0.155, 0.16, 0.175), Color(0.60, 0.07, 0.05), Color(0.08, 0.08, 0.09)]
	if l.cls == "officer": c[0] = Color(0.64, 0.68, 0.70) if l.side == 0 else Color(0.25, 0.24, 0.26)
	if l.cls == "specialist": c[0] = Color(0.60, 0.63, 0.60) if l.side == 0 else Color(0.19, 0.17, 0.16)
	var sn := 0
	for i in Data.SKINS.size(): if str(Data.SKINS[i][0]) == str(l.get("skin", "")): sn = i
	var sk: Array = Data.SKINS[sn]
	if sn > 0:
		c[0] = sk[2]
		c[1] = sk[3]
	return c
static func mesh(l: Dictionary) -> ArrayMesh:
	var k := str([l.get("side", 0), l.get("cls", ""), l.get("hero", ""), str(l.get("skin", "")), l.get("fp", false)])
	if cache.has(k): return cache[k]
	var m := build(l)
	cache[k] = m
	return m
static func build(l: Dictionary) -> ArrayMesh:
	data()
	var g := Geo.new()
	g.skinned = true
	g.tiny = true
	g.solid = false
	var hero: String = l.get("hero", "")
	var cls: String = l.get("cls", "assault")
	var fp: bool = l.get("fp", false)
	var side: int = l.get("side", 0)
	var c := colours(l)
	var A: Color = c[0]
	var B: Color = c[1]
	var U: Color = c[2]
	var gl: Color = Data.HEROES[hero].col if hero != "" else G.TEAM[0].lerp(Color(0.4, 1, 1), 0.4) if side == 0 else Color(1, 0.14, 0.06)
	var fem: bool = hero in ["sela", "juno", "wren", "nyx", "ophra"]
	var big: bool = cls == "heavy" and hero == "" or hero in ["brakk", "rhule", "halcyon"]
	var light: bool = hero in ["sela", "orin", "juno", "nyx", "ilya", "vexis"]
	var am := {"muscle": 0.4, "chest": 0.05}
	if fem: am = {"arms": -0.10, "chest": -0.08, "waist": -0.14, "hips": 0.05, "bust": 0.55, "neck": -0.13, "width": -0.10}
	if big: am = {"thick": 0.10, "arms": 0.10, "legs": 0.08, "chest": 0.12, "muscle": 0.8, "width": 0.15}
	am.width = 0.0  # the arms must hang where the bones are
	var S: Dictionary = D.body1 if fp or hero != "" else D.body0
	var P := shape(S, am)
	skinp = PackedVector3Array()
	for i in P.size(): skinp.append(P[i] + (S.N[i] as Vector3) * 0.007)
	var k := 1.08 if big else 0.93 if fem else 1.0
	var under := G.HEX if hero == "" or not light else G.CLOTH
	var robot: bool = hero == "halcyon"
	if robot: under = G.BITS
	g.set_mat(under, U * 1.6, 0, 0.16 if under == G.HEX else 0.5)
	for r: String in ["uarm", "farm", "delt"]: part(g, S, P, r, 0.004)
	if not fp:
		for r: String in ["torso", "neck", "hips", "thigh", "shin", "ankle"]: part(g, S, P, r, 0.004 if not (light and r in ["torso", "hips"]) else 0.007)
	var arm := func(col: Color, tile := 0.7) -> void: g.set_mat(G.ARMOR, col, 0, tile)
	# arms, on both sides
	for s: float in [-1.0, 1.0]:
		var ua := 4 if s < 0 else 7
		var f := -90.0 * -s  # the outside of the arm
		var ax := Vector3(s * 0.186, 0, 0)
		var fx := Vector3(s * 0.212, 0, 0)
		arm.call(A)
		if not light or hero == "vexis":
			plate(g, ax + Vector3(s * 0.004, 0, 0.002), 1.345, 1.475, Vector2(0.070, 0.074) * k, Vector2(0.040, 0.046) * k, f - 105, f + 105, 0.010, ua, -1, 8, 3, 0.014)
			arm.call(B)
			plate(g, ax + Vector3(s * 0.004, 0, 0.002), 1.330, 1.352, Vector2(0.074, 0.078) * k, Vector2(0.073, 0.077) * k, f - 100, f + 100, 0.010, ua, -1, 8, 1)
			arm.call(A)
			plate(g, Vector3(s * 0.194, 0, 0), 1.215, 1.318, Vector2(0.046, 0.050) * k, Vector2(0.053, 0.056) * k, f - 80, f + 80, 0.008, ua)
		elif hero != "nyx" and s > 0:
			plate(g, ax, 1.36, 1.475, Vector2(0.062, 0.066) * k, Vector2(0.036, 0.042) * k, f - 95, f + 95, 0.010, ua, -1, 8, 3, 0.01)
		g.set_mat(G.CARBON, U * 2.0, 0, 0.2)
		g.bone = ua + 1
		g.ball(Vector3(s * 0.206, 1.17, 0.012), Vector3(0.043, 0.046, 0.046) * k, 10, 6)
		arm.call(A)
		plate(g, fx, 0.965, 1.125, Vector2(0.034, 0.037) * k, Vector2(0.046, 0.050) * k, f - 140, f + 140, 0.010, ua + 1, -1, 10, 3, 0.004)
		arm.call(B)
		plate(g, fx, 0.985, 1.005, Vector2(0.036, 0.039) * k, Vector2(0.038, 0.041) * k, f - 142, f + 142, 0.0135, ua + 1, -1, 10, 1)
		if s < 0:  # a small screen on the left arm
			g.set_mat(G.CARBON, Color(0.6, 0.6, 0.65), 0, 0.2)
			g.box(Vector3(-0.262 * lerpf(1.0, k, 0.4), 1.06, 0), Vector3(0.012, 0.07, 0.045), Basis.IDENTITY, true)
			g.set_mat(G.WHITE, gl, 1.3)
			g.box(Vector3(-0.2685 * lerpf(1.0, k, 0.4), 1.065, 0), Vector3(0.004, 0.045, 0.030), Basis.IDENTITY, true)
		g.set_mat(G.CARBON, Color(1.1, 1.1, 1.15), 0, 0.1)
		hand(g, s, 0.0035)
		arm.call(A)
		g.bone = ua + 2
		plate(g, Vector3(s * 0.224, 0, -0.004), 0.845, 0.90, Vector2(0.018, 0.034), Vector2(0.022, 0.032), f - 60, f + 60, 0.007, ua + 2, -1, 5, 2)
		if big:
			arm.call(B)
			g.box(Vector3(s * 0.262, 1.05, 0.004), Vector3(0.022, 0.13, 0.05), Basis.IDENTITY, true)
	if fp:
		var fm := g.mesh()
		return fm
	# chest and back
	var K := Vector2(k, k)
	var cz := Vector3(0, 0, 0.006)
	var cx := 0.152 if not fem else 0.146
	if not light or hero == "vexis":
		arm.call(A)
		plate(g, cz, 1.255, 1.455, Vector2(cx + 0.004, 0.116 if not fem else 0.124) * K, Vector2(0.112, 0.086) * K, -78, -2, 0.016, 2, -1, 8, 4, 0.012)
		plate(g, cz, 1.255, 1.455, Vector2(cx + 0.004, 0.116 if not fem else 0.124) * K, Vector2(0.112, 0.086) * K, 2, 78, 0.016, 2, -1, 8, 4, 0.012)
		plate(g, cz, 1.24, 1.47, Vector2(cx, 0.112) * K, Vector2(0.115, 0.085) * K, 100, 260, 0.014, 2, -1, 10, 4, 0.01)
		arm.call(B)
		plate(g, cz, 1.225, 1.262, Vector2(cx - 0.002, 0.113) * K, Vector2(cx + 0.002, 0.115) * K, -74, 74, 0.020, 2, -1, 10, 1)
		arm.call(A * 0.92)
		for i in 3: plate(g, cz, 1.165 - i * 0.052, 1.212 - i * 0.052, Vector2(0.134 + (1 if i == 2 else 0) * 0.008, 0.099) * K, Vector2(0.138, 0.102) * K, -52, 52, 0.011, 1, 0 if i == 2 else -1, 8, 1)
		for s: float in [-1.0, 1.0]: plate(g, cz, 1.07, 1.21, Vector2(0.140, 0.103) * K, Vector2(0.144, 0.106) * K, s * 92 - 26, s * 92 + 26, 0.008, 1)
	else:
		arm.call(B)
		plate(g, cz, 1.285, 1.435, Vector2(cx, 0.116 if not fem else 0.126) * K, Vector2(0.118, 0.090) * K, -66, 66, 0.022, 2, -1, 18, 7, 0.006)
	# collar
	g.set_mat(under, U * 2.0, 0, 0.16)
	ring(g, [[Vector3(0, 1.468, 0.013), 0.100 * k, 0.088 * k, 2], [Vector3(0, 1.500, 0.011), 0.078 * k, 0.076 * k, 2], [Vector3(0, 1.530, 0.010), 0.068 * k, 0.068 * k, 2]], 16, false)
	# belt
	g.set_mat(G.CARBON, Color(0.9, 0.9, 0.95) if not light else Color(0.6, 0.45, 0.32), 0, 0.2)
	ring(g, [[Vector3(0, 0.985, 0.004), 0.166 * k, 0.122 * k, 0], [Vector3(0, 1.032, 0.004), 0.160 * k, 0.118 * k, 0, 1, 0.3]], 20, false)
	arm.call(B)
	g.bone = 0
	g.box(Vector3(0, 1.009, -0.122 * k), Vector3(0.07, 0.05, 0.022), Basis.IDENTITY, true)
	for a: float in [-62, -36, 36, 62, 118, 150, 210, 242]:
		var r := deg_to_rad(a)
		g.set_mat(G.CARBON, Color(1.3, 1.3, 1.3) if a < 100 else A * 0.9, 0, 0.2)
		g.box(Vector3(sin(r) * 0.176 * k, 0.985, 0.004 - cos(r) * 0.132 * k), Vector3(0.05, 0.075, 0.034), Basis(Vector3.UP, -r), true)
	# legs
	for s: float in [-1.0, 1.0]:
		var th := 10 if s < 0 else 13
		var tx := Vector3(s * 0.092, 0, 0.0)
		var sx := Vector3(s * 0.1025, 0, 0.004)
		var o := s * 40.0
		arm.call(A)
		if not light or hero == "vexis":
			plate(g, tx, 0.615, 0.875, Vector2(0.067, 0.071) * k, Vector2(0.086, 0.094) * k, o - 78, o + 78, 0.010, th, -1, 9, 3, 0.006)
			arm.call(B)
			plate(g, tx, 0.70, 0.725, Vector2(0.075, 0.079) * k, Vector2(0.077, 0.081) * k, o - 79, o + 79, 0.013, th, -1, 9, 1)
		g.set_mat(G.CARBON, U * 2.2, 0, 0.2)
		g.bone = th + 1
		g.ball(Vector3(s * 0.1, 0.508, -0.018), Vector3(0.050, 0.062, 0.050) * k, 10, 6)
		arm.call(A)
		plate(g, Vector3(s * 0.1, 0, -0.014), 0.468, 0.552, Vector2(0.040, 0.044) * k, Vector2(0.040, 0.044) * k, -80, 80, 0.012, th + 1, -1, 7, 3, 0.012)
		plate(g, sx, 0.135, 0.445, Vector2(0.042, 0.050) * k, Vector2(0.056, 0.062) * k, -115, 115, 0.011, th + 1, -1, 10, 3, 0.006)
		plate(g, sx, 0.20, 0.43, Vector2(0.046, 0.056) * k, Vector2(0.055, 0.066) * k, 128, 232, 0.009, th + 1, -1, 6, 3, 0.006)
		arm.call(B)
		plate(g, sx, 0.395, 0.42, Vector2(0.055, 0.061) * k, Vector2(0.056, 0.062) * k, -116, 116, 0.0145, th + 1, -1, 10, 1)
	g.set_mat(G.CARBON, Color(1.2, 1.2, 1.25), 0, 0.2)
	part(g, S, P, "foot", 0.010)
	part(g, S, P, "ankle", 0.011)
	for s: float in [-1.0, 1.0]:
		g.bone = 12 if s < 0 else 15
		arm.call(A)
		g.xf = Transform3D(Basis(Vector3.UP, -s * 0.06), Vector3(s * 0.109, 0, 0))
		plate(g, Vector3(0, 0, -0.085), 0.028, 0.088, Vector2(0.050, 0.088), Vector2(0.040, 0.050), -100, 100, 0.008, g.bone, -1, 9, 2)
		g.set_mat(G.CARBON, Color(0.8, 0.8, 0.8), 0, 0.15)
		g.box(Vector3(0, 0.012, -0.045), Vector3(0.094, 0.026, 0.255), Basis.IDENTITY, true)
		g.xf = Transform3D.IDENTITY
	if hero == "" or not light: _gear(g, A, B, gl, k)
	_pack(g, l, A, B, gl, k, big)
	_top(g, l, A, B, U, gl, k, S)
	var out := g.mesh()
	return out
static func _gear(g: Geo, A: Color, B: Color, gl: Color, k: float) -> void:  # vents, lamps, hoses, straps, a holster, grenades
	g.bone = 2
	var on := func(a: float, y: float, r: Vector2, s: Vector3) -> void:
		var q := deg_to_rad(a)
		g.box(Vector3(sin(q) * r.x * k, y, 0.006 - cos(q) * r.y * k), s, Basis(Vector3.UP, -q), true)
	g.set_mat(G.CARBON, Color(0.5, 0.5, 0.55), 0, 0.1)
	for i in 4: on.call(34, 1.305 + i * 0.013, Vector2(0.172, 0.140), Vector3(0.040, 0.0085, 0.010))
	on.call(-34, 1.335, Vector2(0.172, 0.140), Vector3(0.046, 0.034, 0.012))
	g.set_mat(G.WHITE, gl, 1.6)
	for i in 3: on.call(-40 + i * 6, 1.335, Vector2(0.178, 0.1465), Vector3(0.0085, 0.018, 0.0085))
	g.set_mat(G.CARBON, Color(0.75, 0.75, 0.8), 0, 0.1)
	for s: float in [-1.0, 1.0]:
		ring(g, [[Vector3(s * 0.075, 1.40, 0.15 * k), 0.009, 0.009, 2], [Vector3(s * 0.115, 1.475, 0.115 * k), 0.009, 0.009, 2], [Vector3(s * 0.105, 1.505, 0.045 * k), 0.009, 0.009, 2], [Vector3(s * 0.080, 1.49, -0.03 * k), 0.008, 0.008, 2]], 8)
		g.bone = 1
		g.set_mat(G.ARMOR, B, 0, 0.4)
		on.call(s * 92, 1.14, Vector2(0.158, 0.118), Vector3(0.05, 0.035, 0.012))
		g.bone = 2
		g.set_mat(G.CARBON, Color(0.75, 0.75, 0.8), 0, 0.1)
	g.bone = 13  # the right thigh: holster and a strap
	var o := Vector3(0.092, 0, 0)
	g.set_mat(G.CARBON, Color(1.1, 1.1, 1.1), 0, 0.15)
	for y: float in [0.66, 0.80]: ring(g, [[o + Vector3(0, y - 0.011, 0), 0.098 * k, 0.102 * k, 13], [o + Vector3(0, y + 0.011, 0), 0.100 * k, 0.104 * k, 13]], 16, false)
	g.box(o + Vector3(0.113 * k, 0.73, 0.012), Vector3(0.036, 0.17, 0.075), Basis.IDENTITY, true)
	g.set_mat(G.ARMOR, A * 0.55, 0, 0.3)
	g.box(o + Vector3(0.118 * k, 0.825, 0.022), Vector3(0.026, 0.055, 0.045), Basis(Vector3.RIGHT, 0.35), true)
	g.bone = 0  # grenades on the belt behind
	for s: float in [-1.0, 1.0]:
		g.set_mat(G.BRUSH, Color(0.30, 0.31, 0.32), 0, 0.2)
		ring(g, [[Vector3(s * 0.045, 0.955, 0.150 * k), 0.018, 0.018, 0], [Vector3(s * 0.045, 1.035, 0.150 * k), 0.018, 0.018, 0]], 10)
		g.set_mat(G.WHITE, gl, 1.0)
		ring(g, [[Vector3(s * 0.045, 0.99, 0.150 * k), 0.0190, 0.0190, 0], [Vector3(s * 0.045, 0.996, 0.150 * k), 0.0190, 0.0190, 0]], 10)
static func _pack(g: Geo, l: Dictionary, A: Color, B: Color, gl: Color, k: float, big: bool) -> void:  # what is carried on the back
	g.bone = 2
	var h: String = l.get("hero", "")
	if h in ["sela", "orin", "vexis", "nyx", "juno"]: return
	if h in ["wren", "dross"]:
		for s: float in [-1.0, 1.0]:
			g.set_mat(G.ARMOR, A, 0, 0.5)
			ring(g, [[Vector3(s * 0.085, 1.02, 0.20), 0.030, 0.030, 2], [Vector3(s * 0.085, 1.08, 0.20), 0.055, 0.055, 2], [Vector3(s * 0.08, 1.38, 0.19), 0.058, 0.058, 2], [Vector3(s * 0.08, 1.48, 0.18), 0.024, 0.024, 2]], 12)
			g.set_mat(G.BRUSH, Color(0.5, 0.5, 0.52), 0, 0.3)
			ring(g, [[Vector3(s * 0.085, 0.95, 0.205), 0.050, 0.050, 2], [Vector3(s * 0.085, 1.03, 0.20), 0.030, 0.030, 2]], 12, false)
			g.set_mat(G.WHITE, gl, 2.5)
			g.ball(Vector3(s * 0.085, 0.985, 0.203), Vector3(0.028, 0.012, 0.028), 8, 4)
			g.set_mat(G.ARMOR, B, 0, 0.5)
			g.box(Vector3(s * 0.19, 1.30, 0.20), Vector3(0.18, 0.09, 0.012), Basis(Vector3.BACK, s * 0.45), true)
		g.set_mat(G.BITS, Color(0.8, 0.8, 0.8), 0, 0.4)
		g.box(Vector3(0, 1.28, 0.16), Vector3(0.14, 0.26, 0.09), Basis.IDENTITY, true)
		return
	g.set_mat(G.ARMOR, A * 0.95, 0, 0.6)
	var w := 0.25 if big else 0.21
	g.box(Vector3(0, 1.315, 0.165 * k), Vector3(w, 0.235, 0.085), Basis.IDENTITY, true)
	g.set_mat(G.BITS, Color(0.9, 0.9, 0.95), 0, 0.5)
	g.box(Vector3(0, 1.30, 0.212 * k), Vector3(w * 0.62, 0.17, 0.02), Basis.IDENTITY, true)
	g.set_mat(G.CARBON, Color(1, 1, 1), 0, 0.2)
	ring(g, [[Vector3(-w * 0.45, 1.215, 0.18 * k), 0.032, 0.032, 2], [Vector3(w * 0.45, 1.215, 0.18 * k), 0.032, 0.032, 2]], 10)
	g.set_mat(G.WHITE, gl, 1.6)
	for s: float in [-1.0, 1.0]: g.box(Vector3(s * w * 0.40, 1.36, 0.209 * k), Vector3(0.010, 0.09, 0.006), Basis.IDENTITY, true)
	if l.get("cls", "") == "specialist" or h == "ilya":
		g.set_mat(G.STEEL, Color(0.4, 0.4, 0.42), 0, 0.3)
		ring(g, [[Vector3(-0.09, 1.40, 0.18), 0.005, 0.005, 2], [Vector3(-0.10, 1.85, 0.21), 0.002, 0.002, 2]], 5)
	if l.get("cls", "") == "officer":
		g.set_mat(G.ARMOR, B, 0, 0.4)
		plate(g, Vector3(0, 0, 0.006), 1.40, 1.475, Vector2(0.135, 0.105) * k, Vector2(0.118, 0.092) * k, -85, -20, 0.030, 2)
	if big:
		for s: float in [-1.0, 1.0]:
			g.set_mat(G.ARMOR, B, 0, 0.5)
			ring(g, [[Vector3(s * 0.085, 1.21, 0.235), 0.045, 0.045, 2], [Vector3(s * 0.085, 1.42, 0.235), 0.045, 0.045, 2], [Vector3(s * 0.085, 1.45, 0.235), 0.025, 0.025, 2]], 12)
static func lathe(g: Geo, a: Array, bone: int, sides := 20) -> void:  # [y, half width, front, back]
	var base := g.v.size()
	for j: int in a.size():
		var r: Array = a[j]
		for i in sides + 1:
			var t := TAU * i / sides
			var dz: float = r[2] if cos(t) > 0 else r[3]
			var p := Vector3(-sin(t) * r[1], r[0], -cos(t) * dz)
			var q: Array = a[mini(j + 1, a.size() - 1)]
			var o: Array = a[maxi(j - 1, 0)]
			var sl: float = -(q[1] - o[1]) / maxf(q[0] - o[0], 0.002)
			g._vert(p, Vector3(-sin(t) * maxf(dz, 0.002), sl * 0.08, -cos(t) * maxf(r[1], 0.002)).normalized(), Vector2(float(i) / sides * 0.5, -r[0]) / g.ts, bone)
	for j in a.size() - 1:
		for i in sides:
			var q := base + j * (sides + 1) + i
			var u := q + sides + 1
			for x: int in [q, u, u + 1, q, u + 1, q + 1]: g.ix.append(x)
static func _top(g: Geo, l: Dictionary, A: Color, B: Color, U: Color, gl: Color, k: float, S: Dictionary) -> void:
	var h: String = l.get("hero", "")
	var cls: String = l.get("cls", "assault")
	g.bone = 3
	if h == "halcyon":
		g.set_mat(G.ARMOR, A, 0, 0.4)
		lathe(g, [[1.545, 0.045, 0.060, 0.05], [1.57, 0.066, 0.090, 0.072], [1.66, 0.080, 0.104, 0.10], [1.73, 0.076, 0.092, 0.10], [1.775, 0.050, 0.055, 0.07], [1.79, 0.002, 0.002, 0.002]], 3)
		g.set_mat(G.CARBON, Color.WHITE, 0, 0.2)
		plate(g, Vector3.ZERO, 1.60, 1.70, Vector2(0.078, 0.101), Vector2(0.079, 0.100), -62, 62, 0.006, 3, -1, 10, 3)
		g.set_mat(G.WHITE, gl, 3.0)
		g.ball(Vector3(0, 1.655, -0.108), Vector3(0.017, 0.017, 0.008), 12, 6)
		for s: float in [-1.0, 1.0]: g.ball(Vector3(s * 0.040, 1.655, -0.099), Vector3(0.007, 0.007, 0.006), 8, 4)
		return
	var masked: bool = h in ["", "wren", "dross", "vexis"]
	if masked:
		if h == "vexis":
			g.set_mat(G.ARMOR, A * 1.3, 0, 0.4)
			lathe(g, [[1.535, 0.050, 0.070, 0.05], [1.56, 0.068, 0.100, 0.070], [1.64, 0.082, 0.112, 0.105], [1.72, 0.086, 0.104, 0.115], [1.775, 0.062, 0.070, 0.088], [1.80, 0.002, 0.002, 0.002]], 3)
			g.set_mat(G.BRUSH, B, 0, 0.3)
			for s: float in [-1.0, 1.0]:
				plate(g, Vector3.ZERO, 1.555, 1.79, Vector2(0.070, 0.102), Vector2(0.020, 0.050), s * 16 - 5, s * 16 + 5, 0.008, 3, -1, 3, 5, 0.022)
				g.tube([[Vector3(s * 0.070, 1.72, 0.0), 0.016, 0.016, 3], [Vector3(s * 0.115, 1.80, 0.05), 0.010, 0.010, 3], [Vector3(s * 0.120, 1.90, 0.12), 0.001, 0.001, 3]], 7)
			g.set_mat(G.WHITE, gl, 3.0)
			for s: float in [-1.0, 1.0]: g.box(Vector3(s * 0.036, 1.665, -0.106), Vector3(0.040, 0.007, 0.012), Basis(Vector3.UP, -s * 0.35) * Basis(Vector3.BACK, s * 0.25), true)
			return
		var side: int = l.get("side", 0)
		if side == 0:  # Accord: round and open, one wide band to look through
			g.set_mat(G.ARMOR, A, 0, 0.5)
			lathe(g, [[1.540, 0.060, 0.074, 0.062], [1.560, 0.080, 0.104, 0.085], [1.600, 0.089, 0.116, 0.104], [1.660, 0.095, 0.115, 0.120], [1.720, 0.093, 0.108, 0.122], [1.765, 0.078, 0.086, 0.104], [1.795, 0.046, 0.050, 0.066], [1.806, 0.002, 0.002, 0.002]], 3)
			g.set_mat(G.CARBON, Color(0.5, 0.5, 0.55), 0, 0.15)
			plate(g, Vector3.ZERO, 1.625, 1.708, Vector2(0.094, 0.116), Vector2(0.094, 0.110), -88, 88, 0.007, 3, -1, 14, 3, 0.004)
			g.set_mat(G.WHITE, gl, 1.25)
			plate(g, Vector3.ZERO, 1.640, 1.692, Vector2(0.0955, 0.118), Vector2(0.0955, 0.1135), -76, 76, 0.009, 3, -1, 14, 2, 0.004)
			g.set_mat(G.ARMOR, B, 0, 0.4)
			plate(g, Vector3.ZERO, 1.712, 1.728, Vector2(0.094, 0.110), Vector2(0.092, 0.106), -92, 92, 0.016, 3, -1, 14, 1)
			g.box(Vector3(0, 1.79, 0.012), Vector3(0.030, 0.030, 0.17), Basis(Vector3.RIGHT, -0.10), true)
			for s: float in [-1.0, 1.0]:
				g.tube([[Vector3(s * 0.085, 1.655, 0.015), 0.032, 0.032, 3], [Vector3(s * 0.108, 1.655, 0.015), 0.027, 0.027, 3]], 12)
				g.set_mat(G.BITS, Color(0.8, 0.8, 0.85), 0, 0.3)
				g.box(Vector3(s * 0.040, 1.578, -0.108), Vector3(0.034, 0.026, 0.020), Basis(Vector3.UP, -s * 0.35), true)
				g.set_mat(G.ARMOR, B, 0, 0.4)
		else:  # Mandate: a wedge with a ridge, two hard slits and a heavy jaw
			g.set_mat(G.ARMOR, A * 1.15, 0, 0.5)
			lathe(g, [[1.535, 0.058, 0.090, 0.060], [1.555, 0.078, 0.118, 0.080], [1.600, 0.088, 0.124, 0.104], [1.655, 0.092, 0.112, 0.120], [1.725, 0.094, 0.112, 0.128], [1.780, 0.066, 0.078, 0.110], [1.808, 0.030, 0.036, 0.070], [1.816, 0.002, 0.002, 0.002]], 3, 14)
			g.set_mat(G.CARBON, Color(0.4, 0.4, 0.42), 0, 0.15)
			plate(g, Vector3.ZERO, 1.618, 1.700, Vector2(0.090, 0.120), Vector2(0.093, 0.110), -72, 72, 0.006, 3, -1, 10, 3)
			g.set_mat(G.WHITE, gl, 2.2)
			for s: float in [-1.0, 1.0]: plate(g, Vector3.ZERO, 1.652, 1.676, Vector2(0.091, 0.114), Vector2(0.092, 0.112), s * 34 - 24, s * 34 + 24, 0.010, 3, -1, 6, 1)
			g.set_mat(G.ARMOR, B, 0, 0.4)
			g.box(Vector3(0, 1.79, 0.005), Vector3(0.018, 0.050, 0.20), Basis(Vector3.RIGHT, -0.14), true)
			g.set_mat(G.BITS, Color(0.6, 0.6, 0.62), 0, 0.3)
			g.box(Vector3(0, 1.578, -0.120), Vector3(0.050, 0.044, 0.022), Basis.IDENTITY, true)
			for s: float in [-1.0, 1.0]:
				g.set_mat(G.ARMOR, A * 1.4, 0, 0.4)
				plate(g, Vector3.ZERO, 1.545, 1.635, Vector2(0.076, 0.112), Vector2(0.092, 0.120), s * 60 - 34, s * 60 + 34, 0.012, 3, -1, 6, 2)
		if cls == "specialist" and h == "" or h in ["wren", "dross"]:
			g.set_mat(G.CARBON, Color.WHITE, 0, 0.2)
			g.tube([[Vector3(0.062, 1.735, -0.02), 0.020, 0.020, 3], [Vector3(0.062, 1.735, -0.125), 0.023, 0.023, 3]], 12)
			g.set_mat(G.WHITE, gl, 2.0)
			g.ball(Vector3(0.062, 1.735, -0.126), Vector3(0.017, 0.017, 0.006), 10, 4)
		if cls == "officer" and h == "":
			g.set_mat(G.ARMOR, B, 0, 0.4)
			for i in 4: g.box(Vector3(0, 1.815 - i * 0.012, -0.02 + i * 0.045), Vector3(0.012, 0.055, 0.035), Basis(Vector3.RIGHT, -0.35), true)
		return
	_face(g, h, A, B, U, gl)
static func _hl(p: Vector3) -> float:  # how far inside the hairline
	var x := absf(p.x)
	var ln := 1.0
	if p.z < -0.05: ln = lerpf(1.722, 1.733, smoothstep(0.05, 0.01, x))
	elif p.z < -0.028: ln = lerpf(1.722, 1.695, (p.z + 0.05) / 0.022)
	elif p.z < -0.006: ln = lerpf(1.695, 1.655, smoothstep(-0.028, -0.018, p.z))
	elif p.z < 0.026: ln = lerpf(1.655, 1.688, smoothstep(-0.006, 0.0, p.z))
	else: ln = lerpf(1.688, 1.588, smoothstep(0.026, 0.05, p.z))
	return p.y - ln
static func _face(g: Geo, h: String, A: Color, B: Color, _U: Color, gl: Color) -> void:
	var q: Dictionary = {"sela": {"skin": Color(0.62, 0.42, 0.31), "hair": Color(0.10, 0.07, 0.06), "len": 1.44, "vol": 0.016, "eye": Color(0.55, 0.40, 0.12), "am": {"lips": 0.35, "brow": -0.7, "jaww": -0.45, "cheekb": 0.4, "eyesz": 0.12}},
		"orin": {"skin": Color(0.36, 0.23, 0.16), "hair": Color(0.60, 0.60, 0.62), "len": 0.0, "vol": 0.010, "beard": 0.016, "eye": Color(0.2, 0.55, 0.45), "am": {"nosew": 0.4, "brow": 0.2, "lips": 0.5, "gaunt": 0.3}},
		"juno": {"skin": Color(0.86, 0.64, 0.52), "hair": Color(0.60, 0.16, 0.30), "len": 1.50, "vol": 0.020, "eye": Color(0.25, 0.6, 0.4), "am": {"lips": 0.45, "brow": -0.6, "smile": 0.9, "jaww": -0.35, "eyesz": 0.15}},
		"brakk": {"skin": Color(0.68, 0.46, 0.34), "hair": Color(0.32, 0.16, 0.08), "len": 0.0, "vol": 0.006, "beard": 0.024, "eye": Color(0.35, 0.3, 0.2), "am": {"jaww": 0.5, "nosew": 0.5, "brow": 0.4, "headw": 0.2}},
		"ilya": {"skin": Color(0.80, 0.62, 0.52), "hair": Color(0.72, 0.62, 0.42), "len": 0.0, "vol": 0.008, "beard": 0.003, "hood": true, "eye": Color(0.45, 0.6, 0.7), "am": {"gaunt": 0.6, "cheekb": 0.5, "bridge": 0.4}},
		"nyx": {"skin": Color(0.50, 0.44, 0.43), "hair": Color(0.92, 0.88, 0.84), "len": 1.18, "vol": 0.014, "eye": gl, "eg": 2.0, "crown": true, "am": {"cheekb": 0.8, "gaunt": 0.5, "brow": -0.5, "lips": 0.3, "jaww": -0.5, "chinl": 0.2}},
		"ophra": {"skin": Color(0.42, 0.28, 0.20), "hair": Color(0.18, 0.17, 0.18), "len": 0.0, "vol": 0.004, "crest": true, "eye": Color(0.6, 0.5, 0.2), "am": {"jaww": 0.1, "cheekb": 0.6, "brow": 0.1, "lips": 0.4}},
		"rhule": {"skin": Color(0.76, 0.58, 0.49), "hair": Color(0.55, 0.55, 0.56), "len": 0.0, "vol": 0.005, "beard": 0.004, "cap": true, "eye": Color(0.5, 0.6, 0.65), "am": {"jaww": 0.45, "brow": 0.7, "gaunt": 0.4, "nosel": 0.2, "chinf": 0.3}}}[h]
	var H: Dictionary = D.head1
	var P := shape(H, q.am)
	var B0: PackedVector3Array = H.P
	var N: PackedVector3Array = H.N
	var n := P.size()
	var base := g.v.size()
	var sc: Color = q.skin
	g.set_mat(G.SKIN, sc, 0, 0.6)
	g.v.append_array(P)
	g.n.append_array(N)
	fill(g, n)
	for i in n:
		g.uv.append(H.U[i] / 0.6)
		g.bones.append_array([3, 16, 0, 0])
		g.wts.append_array([1.0 - H.jaw[i], H.jaw[i], 0.0, 0.0])
		var p := B0[i]
		var c := sc
		var lp := exp(-pow(p.x / 0.0252, 4) - pow((p.y - 1.5950) / (0.0080 - absf(p.x) * 0.12), 4)) * smoothstep(-0.066, -0.075, p.z)
		var ck := exp(-pow((absf(p.x) - 0.046) / 0.017, 2) - pow((p.y - 1.632) / 0.017, 2))
		var so := exp(-pow((absf(p.x) - 0.0315) / 0.02, 2) - pow((p.y - 1.669) / 0.012, 2)) * smoothstep(-0.05, -0.07, p.z)
		c = c.lerp(Color(sc.r * 1.05, sc.g * 0.88, sc.b * 0.86), ck * 0.6).lerp(sc * 0.72, so * 0.45).lerp(Color(sc.r * 0.92, sc.g * 0.62, sc.b * 0.62), minf(1, lp * 1.1))
		if _hl(p) > 0.0: c = c.lerp(q.hair * 0.7, 0.8)
		if h == "nyx" and p.z < -0.03 and absf(absf(p.x) - 0.034 - sin(p.y * 160) * 0.003) < 0.003 and p.y < 1.655 and p.y > 1.58: c = Color(gl.r, gl.g * 0.8, gl.b)
		if h == "sela" and p.z < -0.05 and absf(p.y - 1.64 + (p.x - 0.02) * 0.8) < 0.0022 and p.x > 0.02: c = sc * 1.35
		g.c[base + i] = Color(c.r, c.g, c.b)
	for x: int in H.T: g.ix.append(base + x)
	# eyes
	for s: float in [-1.0, 1.0]:
		var ec := Vector3(s * 0.0315, 1.6645, -0.0640)
		g.bone = 3
		g.set_mat(G.WHITE, Color(0.80, 0.78, 0.75) if not q.has("eg") else Color(0.05, 0.03, 0.03))
		g.ball(ec, Vector3.ONE * 0.0133, 12, 8)
		for r: Array in [[0.0, 0.18, Color(0.01, 0.01, 0.01), 1.014], [0.18, 0.44, q.eye, 1.009], [0.44, 0.50, q.eye * 0.35, 1.004]]:
			g.set_mat(G.WHITE, r[2], q.get("eg", 0.0) if r[0] > 0 else 0.0)
			var b2 := g.v.size()
			for i in 13:
				var a := TAU * i / 12
				for t: float in [r[0], r[1]]:
					var d := Vector3(cos(a) * sin(t), sin(a) * sin(t), -cos(t))
					g._vert(ec + d * 0.0133 * r[3], d, Vector2(0.5, 0.5), 3)
			for i in 12:
				var x := b2 + i * 2
				for y: int in [x, x + 1, x + 2, x + 2, x + 1, x + 3]: g.ix.append(y)
		g.set_mat(G.HAIR, q.hair * 0.75, 0, 0.3)
		var br := []
		for j in 5: br.append([Vector3(s * (0.011 + j * 0.0095), [1.6805, 1.6852, 1.6875, 1.6860, 1.6808][j], [-0.0905, -0.0880, -0.0835, -0.0765, -0.0660][j]), [0.0026, 0.0040, 0.0036, 0.0028, 0.0010][j], 0.0028, 3])
		g.tube(br, 6)
		g.set_mat(G.WHITE, Color(0.05, 0.03, 0.03))
		var la := []
		for j in 6:
			var a := (j / 5.0 - 0.5) * 2.0
			var d := Vector3(a * 0.0142, 0.0050 * pow(maxf(0.0, 1.0 - a * a * 0.97), 0.62) + 0.0004, 0)
			d.z = -sqrt(maxf(0.0, 0.0155 * 0.0155 - d.x * d.x - d.y * d.y))
			la.append([ec + d, 0.0010, 0.0014, 3])
		g.tube(la, 4)
		# ears
		g.set_mat(G.SKIN, sc * Color(1, 0.93, 0.92), 0, 0.6)
		var E: Dictionary = D.ear
		var b3 := g.v.size()
		for i: int in E.P.size(): g._vert(Vector3(E.P[i].x * s, E.P[i].y, E.P[i].z), Vector3(E.N[i].x * s, E.N[i].y, E.N[i].z), Vector2(E.P[i].z, -E.P[i].y) / 0.6, 3)
		var t2: PackedInt32Array = E.T
		for i in range(0, t2.size(), 3):
			for x: int in [0, 1 if s > 0 else 2, 2 if s > 0 else 1]: g.ix.append(b3 + t2[i + x])
	# hair and beard: the head itself, a little larger
	for kind in 2:
		var th: float = q.vol if kind == 0 else q.get("beard", 0.0)
		if th <= 0.0: continue
		g.set_mat(G.HAIR, q.hair, 0, 0.25)
		var mp := PackedInt32Array()
		mp.resize(n)
		mp.fill(-1)
		var tr: PackedInt32Array = H.T
		var mask := PackedFloat32Array()
		for p: Vector3 in B0:
			if kind == 0: mask.append(_hl(p) + 0.004)
			else: mask.append((lerpf(1.652, 1.606, smoothstep(-0.02, -0.07, p.z)) - p.y) * (1.0 if p.z < 0.004 and p.y > 1.552 else -1.0) - (1.0 if absf(p.x) < 0.024 and absf(p.y - 1.5955) < 0.008 and p.z < -0.07 else 0.0))
		for i in range(0, tr.size(), 3):
			if mask[tr[i]] < 0 or mask[tr[i + 1]] < 0 or mask[tr[i + 2]] < 0: continue
			for x in 3:
				var v := tr[i + x]
				if mp[v] < 0:
					mp[v] = g.v.size()
					var o := th * smoothstep(0.0, 0.014, mask[v]) + 0.0008 + (sin(B0[v].x * 260 + B0[v].y * 90) * 0.0016 if kind == 0 else sin(B0[v].x * 400) * 0.001)
					var pp := P[v] + N[v] * o
					if kind == 1 and th > 0.01: pp += Vector3(0, -1.0, -0.3) * th * smoothstep(1.60, 1.56, B0[v].y)
					g._vert(pp, N[v], Vector2(atan2(B0[v].x, B0[v].z) * 0.09, -B0[v].y) / 0.12, 3)
				g.ix.append(mp[v])
	if q.len > 0.0:  # long hair falls behind the neck, in locks
		g.set_mat(G.HAIR, q.hair * 0.92, 0, 0.25)
		for i in 15:
			var a := deg_to_rad(lerpf(98, 262, i / 14.0))
			var sw := sin(i * 7.3) * 0.006
			var e: float = q.len + sin(i * 3.1) * 0.02
			var tk := 0.017
			g.tube([[Vector3(sin(a) * 0.066, 1.725, 0.012 - cos(a) * 0.088), 0.010, tk, 3], [Vector3(sin(a) * 0.080, 1.66, 0.014 - cos(a) * 0.098), tk, tk, 3], [Vector3(sin(a) * 0.082 + sw, 1.57, 0.022 - cos(a) * 0.090), tk, tk * 0.9, 3], [Vector3(sin(a) * 0.080 + sw, lerpf(1.57, e, 0.6), 0.040 - cos(a) * 0.078), tk * 0.8, tk * 0.7, 3, 2, 0.6], [Vector3(sin(a) * 0.070 - sw, e, 0.050 - cos(a) * 0.076), 0.002, 0.002, 2]], 7)
	g.bone = 3
	if q.has("hood"):
		g.set_mat(G.CLOTH, A * 1.1, 0, 0.4)
		plate(g, Vector3(0, 0, 0.004), 1.50, 1.745, Vector2(0.098, 0.105), Vector2(0.092, 0.108), 52, 308, 0.014, 3, 2, 16, 5, 0.006)
		plate(g, Vector3(0, 0, 0.004), 1.738, 1.812, Vector2(0.092, 0.108), Vector2(0.018, 0.022), -180, 180, 0.012, 3, -1, 18, 3, 0.018)
		g.set_mat(G.CLOTH, B, 0, 0.3)
		plate(g, Vector3(0, 0, 0.0), 1.535, 1.605, Vector2(0.074, 0.096), Vector2(0.070, 0.098), -100, 100, 0.008, 3, 2, 12, 2)
	if q.has("cap"):
		g.set_mat(G.CLOTH, A * 1.3, 0, 0.4)
		lathe(g, [[1.700, 0.082, 0.092, 0.110], [1.735, 0.084, 0.094, 0.112], [1.780, 0.098, 0.112, 0.120], [1.800, 0.080, 0.095, 0.10], [1.806, 0.002, 0.002, 0.002]], 3)
		g.set_mat(G.ARMOR, B, 0, 0.4)
		plate(g, Vector3.ZERO, 1.702, 1.728, Vector2(0.083, 0.093), Vector2(0.084, 0.094), -180, 180, 0.004, 3, -1, 20, 1)
		g.set_mat(G.CARBON, Color(0.6, 0.6, 0.6), 0, 0.2)
		plate(g, Vector3(0, 0, -0.012), 1.688, 1.704, Vector2(0.080, 0.128), Vector2(0.080, 0.100), -58, 58, 0.004, 3, -1, 10, 1)
		g.set_mat(G.BRUSH, Color(1.0, 0.8, 0.4), 0, 0.2)
		g.ball(Vector3(0, 1.758, -0.104), Vector3(0.014, 0.018, 0.007), 6, 4)
	if q.has("crown"):
		g.set_mat(G.WHITE, gl, 1.8)
		for i in 7:
			var a := deg_to_rad(lerpf(-66, 66, i / 6.0))
			g.tube([[Vector3(sin(a) * 0.080, 1.735, -cos(a) * 0.090), 0.004, 0.004, 3], [Vector3(sin(a) * 0.108, 1.83 + 0.035 * cos(a * 2.0), -cos(a) * 0.092), 0.0008, 0.0008, 3]], 5)
	if q.has("crest"):
		g.set_mat(G.BRUSH, B, 0, 0.3)
		plate(g, Vector3.ZERO, 1.690, 1.722, Vector2(0.079, 0.094), Vector2(0.079, 0.092), -180, 180, 0.008, 3, -1, 20, 1)
		g.box(Vector3(0, 1.715, -0.098), Vector3(0.030, 0.060, 0.010), Basis.IDENTITY, true)
