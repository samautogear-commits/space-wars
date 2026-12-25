class_name Geo
# Low-poly mesh builder. Every vertex carries a texture layer (uv2.x) and a glow amount (uv2.y, negative = only at night).
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var lo := PackedInt32Array()  # the same shapes for far away, where boxes keep their plain edges
var edge := 0.0  # the largest rounding used
var bones := PackedInt32Array()
var wts := PackedFloat32Array()
var layer := 16
var tint := Color.WHITE
var glow := 0.0
var ts := 2.0
var bone := 0
var skinned := false
var xf := Transform3D.IDENTITY
var solid := true
var faces := PackedVector3Array()
var src := {}  # the sculpture a person is cut from
var rest := Transform3D.IDENTITY  # from here to the standing body, for a limb that is drawn on its own
var zones := []  # [first corner, which piece of clothing]: 1 top, 2 trousers, 3 shoes, 4 gloves, 5 the body itself, 6 skirt, 8 hair, hats and trinkets
func worn(z: int) -> void: zones.append([v.size(), z])
func set_mat(l: int, t := Color.WHITE, g := 0.0, tile := 2.0) -> Geo:
	layer = l
	tint = Color(t.r, t.g, t.b)  # a colour times a number also fades: only a trodden edge may do that
	glow = g
	ts = tile
	return self
func _vert(p: Vector3, nn: Vector3, u: Vector2, b0 := -1, b1 := -1, w := 0.0) -> void:
	v.append(xf * p)
	n.append((xf.basis * nn).normalized())
	c.append(tint)
	uv.append(u)
	uv2.append(Vector2(layer, glow))
	if skinned:
		if b0 < 0:
			b0 = bone
		if b1 < 0:
			b1 = b0
		bones.append_array([b0, b1, 0, 0])
		wts.append_array([1.0 - w, w, 0.0, 0.0])
func _tri(a: int, b: int, d: int) -> void:
	ix.append(a)
	ix.append(b)
	ix.append(d)
	if not skinned:
		lo.append(a)
		lo.append(b)
		lo.append(d)
	if solid and not skinned:
		faces.append(v[a])
		faces.append(v[b])
		faces.append(v[d])
# o = bottom-left seen from outside, ux = right, uy = up
func quad(o: Vector3, ux: Vector3, uy: Vector3, whole := false) -> void:
	var nn := ux.cross(uy).normalized()
	var i := v.size()
	var a := ux.length() / ts
	var b := uy.length() / ts
	if whole:
		a = 1.0
		b = 1.0
	_vert(o, nn, Vector2(0, b))
	_vert(o + uy, nn, Vector2.ZERO)
	_vert(o + uy + ux, nn, Vector2(a, 0))
	_vert(o + ux, nn, Vector2(a, b))
	_tri(i, i + 1, i + 2)
	_tri(i, i + 2, i + 3)
func tri(a: Vector3, b: Vector3, d: Vector3) -> void:
	var nn := (d - a).cross(b - a).normalized()
	var i := v.size()
	var r := (d - a).normalized()
	var u := nn.cross(r)
	for p: Vector3 in [a, b, d]:
		_vert(p, nn, Vector2((p - a).dot(r), -(p - a).dot(u)) / ts)
	_tri(i, i + 1, i + 2)
func box(ctr: Vector3, s: Vector3, b := Basis.IDENTITY, bottom := false) -> void:  # every edge a little worn and round
	var e := minf(minf(s.x, s.y), s.z)
	if e < 0.1 or skinned or bottom and e < 0.2:
		_box(ctr, s, b, bottom)
		return
	e = minf(e * 0.24, 0.1)
	edge = maxf(edge, e)
	var was := solid
	var kept := ix.size()  # to walk against and to see from afar, the plain shape is enough
	_box(ctr, s, b, bottom)
	ix.resize(kept)
	solid = false
	var h := s * 0.5
	var y0 := -h.y + (e if bottom else 0.0)
	var y1 := h.y - e
	var hx := h.x - e
	var hz := h.z - e

	# the four sides; each corner post runs from one side's direction to the next one's, so light bends round it
	var U: Array = [[Vector3(0, 0, 1), Vector3(1, 0, 0), hx, h.z], [Vector3(1, 0, 0), Vector3(0, 0, -1), hz, h.x], [Vector3(0, 0, -1), Vector3(-1, 0, 0), hx, h.z], [Vector3(-1, 0, 0), Vector3(0, 0, 1), hz, h.x]]
	var base := v.size()
	for k in 4:
		var f: Vector3 = U[k][0]
		var r: Vector3 = U[k][1]
		var w: float = U[k][2]
		var o: float = U[k][3]
		var nn := b * f
		var pl := f * o - r * w
		var pr := f * o + r * w
		var u1 := w * 2 / ts
		_vert(ctr + b * (pl + Vector3(0, y0, 0)), nn, Vector2(0, (y1 - y0) / ts))
		_vert(ctr + b * (pl + Vector3(0, y1, 0)), nn, Vector2.ZERO)
		_vert(ctr + b * (pr + Vector3(0, y1, 0)), nn, Vector2(u1, 0))
		_vert(ctr + b * (pr + Vector3(0, y0, 0)), nn, Vector2(u1, (y1 - y0) / ts))
		var i := base + k * 4
		ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var tp := v.size()
	for q: Vector2 in [Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz)]: _vert(ctr + b * Vector3(q.x, h.y, q.y), b.y, Vector2(q.x + hx, q.y + hz) / ts)
	ix.append_array([tp, tp + 1, tp + 2, tp, tp + 2, tp + 3])
	var ct := [tp + 3, tp + 2, tp + 1, tp]  # the corner of the top at the right end of side k
	var lf := [tp, tp + 3, tp + 2, tp + 1]
	for k in 4:
		var i := base + k * 4
		var j := base + ((k + 1) % 4) * 4
		ix.append_array([i + 3, i + 2, j + 1, i + 3, j + 1, j])  # upright edge
		ix.append_array([i + 1, lf[k], ct[k], i + 1, ct[k], i + 2])  # upper edge
		ix.append_array([i + 2, ct[k], j + 1])  # corner
	if bottom:
		var bt := v.size()
		for q: Vector2 in [Vector2(-hx, -hz), Vector2(-hx, hz), Vector2(hx, hz), Vector2(hx, -hz)]: _vert(ctr + b * Vector3(q.x, -h.y, q.y), -b.y, Vector2(q.x + hx, q.y + hz) / ts)
		ix.append_array([bt, bt + 1, bt + 2, bt, bt + 2, bt + 3])
		var bl := [bt + 1, bt + 2, bt + 3, bt]
		for k in 4:
			var i := base + k * 4
			var j := base + ((k + 1) % 4) * 4
			ix.append_array([i, i + 3, bl[(k + 1) % 4], i, bl[(k + 1) % 4], bl[k]])
			ix.append_array([i + 3, j, bl[(k + 1) % 4]])
	solid = was
func _box(ctr: Vector3, s: Vector3, b := Basis.IDENTITY, bottom := false) -> void:
	var x := b.x * s.x
	var y := b.y * s.y
	var z := b.z * s.z
	var o := ctr - (x + y + z) * 0.5
	quad(o + z, x, y)
	quad(o + x, -x, y)
	quad(o + x + z, -z, y)
	quad(o, z, y)
	quad(o + y + z, x, -z)
	if bottom:
		quad(o, x, z)
# rings: [center, radius_x, radius_z, bone0, bone1, weight1]
func tube(rings: Array, sides := 6, cap := true, twist := 0.0) -> void:
	var base := v.size()
	var ringp := PackedVector3Array()
	var vv := 0.0
	var big := 0.05  # the widest ring says how often the picture goes round: a ball starts with a point
	for r: Array in rings: big = maxf(big, r[1])
	for k in rings.size():
		var r: Array = rings[k]
		var p: Vector3 = r[0]
		var dir: Vector3 = (rings[mini(k + 1, rings.size() - 1)][0] - rings[maxi(k - 1, 0)][0]).normalized()
		if dir.length() < 0.5:
			dir = Vector3.UP
		var side := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.8 else Vector3.UP).normalized()
		var fw := side.cross(dir)
		if k > 0:
			vv += Vector2(p.distance_to(rings[k - 1][0]), r[1] - rings[k - 1][1]).length() / ts
		var circ: float = maxf(1.0, roundf(TAU * big / ts)) if k == 0 else 1.0
		if k == 0:
			set_meta(&"circ", circ)
		circ = get_meta(&"circ")
		for i in sides + 1:
			var a := TAU * (i + twist) / sides
			var q = side * cos(a) * r[1] + fw * sin(a) * r[2]
			var nn = side * cos(a) * r[2] + fw * sin(a) * r[1]
			ringp.append(p + q)
			_vert(p + q, nn if nn.length() > 0.0001 else dir, Vector2(float(i) / sides * circ, -vv), r[3] if r.size() > 3 else -1, r[4] if r.size() > 4 else -1, r[5] if r.size() > 5 else 0.0)
	for k in rings.size() - 1:
		for i in sides:
			var a := base + k * (sides + 1) + i
			var b := a + sides + 1
			_tri(a, a + 1, b)
			_tri(a + 1, b + 1, b)
	if cap:
		for e in 2:
			var k: int = 0 if e == 0 else rings.size() - 1
			var r: Array = rings[k]
			if r[1] < 0.02:
				continue
			var ci := v.size()
			var o := ci + 1
			var dn: Vector3 = (rings[0][0] - rings[1][0]).normalized() if e == 0 else (rings[-1][0] - rings[-2][0]).normalized()
			_vert(r[0], dn, Vector2.ZERO, r[3] if r.size() > 3 else -1, r[4] if r.size() > 4 else -1, r[5] if r.size() > 5 else 0.0)
			var sd := dn.cross(Vector3.FORWARD if absf(dn.z) < 0.8 else Vector3.UP).normalized()
			var fd := sd.cross(dn)
			for i in sides + 1:
				var src: Vector3 = ringp[(k * (sides + 1)) + i]
				var off: Vector3 = src - r[0]
				_vert(src, dn, Vector2(off.dot(sd), off.dot(fd)) / ts, r[3] if r.size() > 3 else -1, r[4] if r.size() > 4 else -1, r[5] if r.size() > 5 else 0.0)
			for i in sides:
				if e == 0:
					_tri(ci, o + i + 1, o + i)
				else:
					_tri(ci, o + i, o + i + 1)
func cyl(p: Vector3, r0: float, r1: float, h: float, sides := 8, cap := true) -> void:
	tube([[p, r0, r0], [p + Vector3.UP * h, r1, r1]], sides, cap)
func ball(p: Vector3, r: Vector3, sides := 8, rows := 5) -> void:
	var a: Array = []
	for i in rows + 1:
		var t := PI * i / rows
		a.append([p + Vector3(0, -cos(t) * r.y, 0), maxf(sin(t) * r.x, 0.001), maxf(sin(t) * r.z, 0.001)])
	tube(a, sides, false)
func blob(p: Vector3, r: Vector3, seed_: int, rough := 0.25, sides := 7, rows := 4) -> void:
	var s := v.size()
	var i0 := ix.size()
	var f0 := faces.size()
	ball(p, r, sides, rows)

	for i in range(s, v.size()):
		var q := v[i]
		var h := absf(sin(snappedf(q.x, 0.01) * 12.9 + snappedf(q.y, 0.01) * 78.2 + snappedf(q.z, 0.01) * 37.7 + seed_) * 43758.5)
		v[i] = xf * p + (q - xf * p) * (1.0 - rough + rough * 2.0 * (h - floorf(h)))
	if solid and not skinned:
		for i in range(i0, ix.size()): faces[f0 + i - i0] = v[ix[i]]
func card(p: Vector3, w: float, h: float, yaw: float, pitch := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	quad(p - b.x * w * 0.5, b.x * w, b.y * h, true)
func gable(p: Vector3, w: float, d: float, h: float, over: float, wall_l: int, wall_t: Color) -> void:  # ridge runs along z; p = centre of wall top
	var rl := layer
	var rt := tint
	var sl := h / (w * 0.5)
	var hw := w * 0.5 + over
	var y0 := -over * sl
	var hd := d * 0.5 + over
	quad(p + Vector3(hw, y0, hd), Vector3(0, 0, -2 * hd), Vector3(-hw, h - y0, 0))
	quad(p + Vector3(-hw, y0, -hd), Vector3(0, 0, 2 * hd), Vector3(hw, h - y0, 0))
	set_mat(17, Color(0.6, 0.5, 0.45))
	quad(p + Vector3(hw, y0 - 0.18, -hd), Vector3(0, 0, 2 * hd), Vector3(-hw, h - y0, 0))
	quad(p + Vector3(-hw, y0 - 0.18, hd), Vector3(0, 0, -2 * hd), Vector3(hw, h - y0, 0))
	for s: float in [-1.0, 1.0]:
		var e := Vector3(0, -0.18, 0)
		quad(p + Vector3(hw * s, y0, hd * s) + e, Vector3(-hw * s, h - y0, 0), -e)
		quad(p + Vector3(0, h, hd * s) + e, Vector3(-hw * s, y0 - h, 0), -e)
	set_mat(wall_l, wall_t)
	var a := w * 0.5
	var b := d * 0.5
	tri(p + Vector3(-a, 0, b), p + Vector3(0, h, b), p + Vector3(a, 0, b))
	tri(p + Vector3(a, 0, -b), p + Vector3(0, h, -b), p + Vector3(-a, 0, -b))
	set_mat(rl, rt)
func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	if skinned:
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = wts
	if not zones.is_empty():  # where each corner lies on the standing body, so that seams, laces and soles can be drawn there
		var q := PackedFloat32Array()
		q.resize(v.size() * 4)
		var k := 0
		var z := 0.0
		for i in v.size():
			while k < zones.size() and zones[k][0] <= i:
				z = 10.0 + zones[k][1]
				k += 1
			var r := rest * v[i]
			q[i * 4] = r.x
			q[i * 4 + 1] = r.y
			q[i * 4 + 2] = r.z
			q[i * 4 + 3] = z
		a[Mesh.ARRAY_CUSTOM0] = q
	return a
func lods() -> Dictionary: return {edge * 1.6: lo} if edge > 0 and not skinned and lo.size() < ix.size() * 0.9 else {}
func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays(), [], lods(), (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if not zones.is_empty() else 0)
	return m
