class_name Map extends Node3D
# Builds one of the ten places: ground, buildings, plants, water, weather, light, and the net of steps the soldiers walk on.
const R := 160.0       # half of the width
const N := 161         # corners of the ground, 2 m apart
const NC := 160        # cells of the walking net, 2 m wide
var id := "frost"
var rng := RandomNumberGenerator.new()
var no := FastNoiseLite.new()
var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var H := PackedFloat32Array()
var cells := {}        # Geo by place
var pads: Array = []   # flat places [x, z, radius, height]
var posts: Array[Vector3] = []
var bases: Array[Vector3] = [Vector3(0, 0, 135), Vector3(0, 0, -135)]
var gens: Array[Vector3] = []   # things to blow up in the second stage of an assault
var core := Vector3.ZERO
var vpads: Array = [[], []]     # [kind, place, turn] for each side
var guns: Array = []            # places for fixed guns
var props: Array = []           # what can be broken
var lifts: Array = []           # jump pads [place, push]
var doors: Array = []
var roof := 400.0      # above this height nothing is looked at
var water := -999.0
var amp := 5.0
var ring := 1.0        # mountains round the edge
var flying := false
var inside := false
var gmat: ShaderMaterial
var leaf := {}         # [mesh, material] -> transforms
var walk := PackedByteArray()
var hgt := PackedFloat32Array()
var covers: Array[Vector3] = []
var weather: GPUParticles3D
var bolt_t := 5.0
var body: StaticBody3D
var dust := Color(0.4, 0.38, 0.35)
var mirror: SubViewport
var mcam: Camera3D
var sea: MeshInstance3D
var tpaint := Callable()
var lamps := 0
func geo(p: Vector3) -> Geo:
	var k := Vector2i(floori(p.x / 80.0), floori(p.z / 80.0))
	if not cells.has(k):
		cells[k] = Geo.new()
	return cells[k]
func at(p: Vector3, yaw := 0.0) -> Geo:
	var g := geo(p)
	g.xf = Transform3D(Basis(Vector3.UP, yaw), p)
	return g
func rr(a: float, b: float) -> float: return rng.randf_range(a, b)
func raw(x: float, z: float) -> float:  # the lie of the land
	var h := no.get_noise_2d(x, z) * amp + no.get_noise_2d(x * 3.1 + 90, z * 3.1) * amp * 0.22
	var e := maxf(absf(x), absf(z))
	if ring != 0.0:
		var m := smoothstep(136, 200, e + no.get_noise_2d(x * 2, z * 2 + 500) * 22)
		h += m * (34.0 + no.get_noise_2d(x * 1.7 + 300, z * 1.7) * 34.0) * ring
	for q: Array in pads:
		var d := Vector2(x - q[0], z - q[1]).length()
		if d < q[2] * 1.8: h = lerpf(q[3], h, smoothstep(q[2], q[2] * 1.8, d))
	return h
func gy(x: float, z: float) -> float:
	if H.is_empty(): return raw(x, z)
	var u := clampf((x + R) * 0.5, 0, N - 1.001)
	var v := clampf((z + R) * 0.5, 0, N - 1.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var k := j * N + i
	if fu + fv <= 1.0: return H[k] + (H[k + 1] - H[k]) * fu + (H[k + N] - H[k]) * fv
	return H[k + N + 1] + (H[k + N] - H[k + N + 1]) * (1.0 - fu) + (H[k + 1] - H[k + N + 1]) * (1.0 - fv)
func on(x: float, z: float, dy := 0.0) -> Vector3: return Vector3(x, gy(x, z) + dy, z)
func pad(x: float, z: float, r: float, y := 0.0) -> void: pads.append([x, z, r, y])
# ---------------------------------------------------------------- the beginning
func build(which: String) -> void:
	id = which
	rng.seed = hash(id)
	no.seed = hash(id) % 1000
	no.frequency = 0.012
	no.fractal_octaves = 4
	env = Environment.new()
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.6
	add_child(sun)
	body = StaticBody3D.new()
	add_child(body)
	posts = [Vector3(0, 0, 88), Vector3(-62, 0, 38), Vector3(0, 0, 0), Vector3(62, 0, -38), Vector3(0, 0, -88)]
	call("m_" + id)
	for i in posts.size(): if not flying: posts[i].y = _floor(posts[i])
	_finish()
func _floor(p: Vector3) -> float: return p.y if inside else gy(p.x, p.z)
func land(l: Vector4, t: Array) -> void:  # after the flat places are known: the ground itself
	for p: Vector3 in posts + bases: if not pads.any(func(q: Array) -> bool: return Vector2(q[0] - p.x, q[1] - p.z).length() < 3): pad(p.x, p.z, 15, raw(p.x, p.z) * 0.5)
	H.resize(N * N)
	for j in N:
		for i in N: H[j * N + i] = raw(i * 2.0 - R, j * 2.0 - R)
	gmat = G.mat("ground", true)
	gmat.set_shader_parameter("ls", l)
	for i in 4: gmat.set_shader_parameter("t%d" % i, t[i])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for j in N:
		for i in N:
			var x := i * 2.0 - R
			var z := j * 2.0 - R
			var y := H[j * N + i]
			var nn := Vector3(H[j * N + maxi(i - 1, 0)] - H[j * N + mini(i + 1, N - 1)], 4.0, H[maxi(j - 1, 0) * N + i] - H[mini(j + 1, N - 1) * N + i]).normalized()
			v.append(Vector3(x, y, z))
			n.append(nn)
			c.append(_paint(x, y, z, nn))
			if i < N - 1 and j < N - 1:
				var k := j * N + i
				ix.append_array([k, k + 1, k + N, k + 1, k + N + 1, k + N])
	_mesh(v, n, c, ix, gmat)
	var hs := HeightMapShape3D.new()
	hs.map_width = N
	hs.map_depth = N
	hs.map_data = H
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3(2, 1, 2)
	body.add_child(cs)
	# far away, in larger steps, so the world does not end
	v = PackedVector3Array()
	n = PackedVector3Array()
	c = PackedColorArray()
	ix = PackedInt32Array()
	var M := 73
	for j in M:
		for i in M:
			var x := (i - 36) * 26.0
			var z := (j - 36) * 26.0
			var e := maxf(absf(x), absf(z))
			var y := raw(x, z) if e > 150 else -30.0
			if ring > 0: y += smoothstep(220, 700, e) * (no.get_noise_2d(x * 0.4, z * 0.4) * 160.0 + 20.0) * ring
			if e > 150 and e < 165: y -= 4.0
			v.append(Vector3(x, y, z))
	for j in M:
		for i in M:
			var k := j * M + i
			var nn := Vector3(v[j * M + maxi(i - 1, 0)].y - v[j * M + mini(i + 1, M - 1)].y, 52.0, v[maxi(j - 1, 0) * M + i].y - v[mini(j + 1, M - 1) * M + i].y).normalized()
			n.append(nn)
			c.append(_paint(v[k].x, v[k].y, v[k].z, nn))
			if i < M - 1 and j < M - 1: ix.append_array([k, k + 1, k + M, k + 1, k + M + 1, k + M])
	_mesh(v, n, c, ix, gmat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, ix: PackedInt32Array, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if not c.is_empty(): a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := Kit.inst(am, m)
	add_child(mi)
	return mi
func _paint(x: float, y: float, z: float, nn: Vector3) -> Color:  # how much of each of the four surfaces
	if tpaint.is_valid(): return tpaint.call(x, y, z, nn)
	var st := smoothstep(0.90, 0.72, nn.y)
	var p := smoothstep(0.1, 0.35, no.get_noise_2d(x * 1.6 + 700, z * 1.6))
	var w := 0.0
	for q: Array in pads: w = maxf(w, smoothstep(q[2] * 1.15, q[2] * 0.6, Vector2(x - q[0], z - q[1]).length()))
	return Color((1 - st) * (1 - p) * (1 - w), st, (1 - st) * p * (1 - w), (1 - st) * w)
func light(rot: Vector3, c: Color, e: float, amb: Color, ae: float) -> void:
	sun.rotation_degrees = rot
	sun.light_color = c
	sun.light_energy = e
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb
	env.ambient_light_energy = ae
func heaven(d: Dictionary) -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("noi", G.noi)
	for k: String in d: sky.set_shader_parameter(k, d[k])
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = s
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
func fog(c: Color, d: float, vol := 0.0, h := -999.0) -> void:
	env.fog_enabled = d > 0.0
	env.fog_light_color = c
	env.fog_density = d
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.25
	if h > -900:
		env.fog_height = h
		env.fog_height_density = 0.10
	env.set_meta("vol", vol)
	env.volumetric_fog_density = vol
	env.volumetric_fog_albedo = c.lerp(Color.WHITE, 0.4)
	env.volumetric_fog_length = 110
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_ambient_inject = 0.5
func sea_at(y: float, deep: Color, shallow: Color) -> void:
	water = y
	gmat.set_shader_parameter("water", y)
	var p := PlaneMesh.new()
	p.size = Vector2(1900, 1900)
	p.subdivide_width = 60
	p.subdivide_depth = 60
	var m := G.mat("water", true)
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("shallow", shallow)
	sea = Kit.inst(p, m)
	sea.position.y = y
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	if Look.v("mirror") >= 2:  # the world once more, upside down, for the water
		mirror = SubViewport.new()
		mirror.size = Vector2i(960, 540)
		mirror.positional_shadow_atlas_size = 0
		mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(mirror)
		mcam = Camera3D.new()
		mcam.cull_mask = 1
		mirror.add_child(mcam)
		m.set_shader_parameter("mir", mirror.get_texture())
		m.set_shader_parameter("mirk", 0.8)
		sea.layers = 2
func _finish() -> void:
	for k: Vector2i in cells:
		var g: Geo = cells[k]
		if g.v.is_empty(): continue
		var mi := Kit.inst(g.mesh(), G.mat("surf"))
		add_child(mi)
		if not g.faces.is_empty():
			var s := ConcavePolygonShape3D.new()
			s.set_faces(g.faces)
			s.backface_collision = true
			var cs := CollisionShape3D.new()
			cs.shape = s
			body.add_child(cs)
	cells.clear()
	var many: float = [0.4, 0.7, 1.0][Look.v("plants")]
	for k: String in leaf:
		var d: Dictionary = leaf[k]
		for q: Vector2i in d.at:
			var a: Array = d.at[q]
			var n := int(a.size() * (many if d.small else 1.0))
			if n == 0: continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = d.mesh
			mm.instance_count = n
			for i in n: mm.set_instance_transform(i, a[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = d.mat
			if d.small:
				mi.visibility_range_end = 75.0 * many
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	leaf.clear()
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.12 * G.cfg.bright
	env.glow_intensity = 0.55
	env.glow_strength = 0.95
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.10
	var mt := G.mat("surf")
	for n: String in ["surf", "leaf", "cloth"]:
		G.mat(n).set_shader_parameter("cover", Color(0.86, 0.90, 0.96, 0.9) if id == "frost" else Color(0.72, 0.55, 0.36, 0.45) if id == "desert" else Color(0.10, 0.09, 0.09, 0.6) if id == "lava" else Color(0, 0, 0, 0))
		G.mat(n).set_shader_parameter("wet", 1.0 if Data.MAPS[id].w == "rain" else 0.0)
	mt.set_shader_parameter("noi", G.noi)
	_weather(Data.MAPS[id].w)
func soldiers_cover(on_: bool) -> void: pass
func scatter(k: String, mesh: Mesh, mat: Material, t: Transform3D, small := true) -> void:
	if not leaf.has(k): leaf[k] = {"mesh": mesh, "mat": mat, "small": small, "at": {}}
	var q := Vector2i(floori(t.origin.x / 40.0), floori(t.origin.z / 40.0))
	if not leaf[k].at.has(q): leaf[k].at[q] = []
	leaf[k].at[q].append(t)
func _weather(w: String) -> void:
	if w in ["none", "clear"]: return
	var p := GPUParticles3D.new()
	var many: float = [0.35, 0.7, 1.0][Look.v("parts")]
	p.amount = int({"snow": 5200, "rain": 5000, "ash": 1800, "dust": 1500, "fog": 700}[w] * many)
	p.lifetime = {"snow": 6.0, "rain": 0.9, "ash": 8.0, "dust": 4.0, "fog": 9.0}[w]
	p.preprocess = p.lifetime
	p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(38, 12, 38)
	m.gravity = Vector3.ZERO
	m.direction = {"snow": Vector3(0.5, -1, 0.1), "rain": Vector3(0.12, -1, 0.05), "ash": Vector3(0.3, -0.5, 0.2), "dust": Vector3(1, 0.05, 0.3), "fog": Vector3(0.2, 0.1, 0.1)}[w]
	m.spread = {"snow": 14.0, "rain": 2.0, "ash": 40.0, "dust": 14.0, "fog": 90.0}[w]
	m.initial_velocity_min = {"snow": 3.0, "rain": 24.0, "ash": 0.6, "dust": 7.0, "fog": 0.2}[w]
	m.initial_velocity_max = m.initial_velocity_min * 1.5
	m.turbulence_enabled = w in ["snow", "ash", "fog"]
	m.turbulence_noise_strength = 1.2
	m.turbulence_noise_scale = 5.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = {"snow": Vector2(0.05, 0.05), "rain": Vector2(0.012, 0.75), "ash": Vector2(0.05, 0.05), "dust": Vector2(0.03, 0.03), "fog": Vector2(0.035, 0.035)}[w]
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = {"snow": Color(1, 1, 1, 0.8), "rain": Color(0.7, 0.8, 0.95, 0.22), "ash": Color(1.0, 0.45, 0.15, 0.9), "dust": Color(0.9, 0.75, 0.55, 0.45), "fog": Color(0.7, 1.0, 0.6, 0.9)}[w]
	if w in ["ash", "fog"]:
		s.emission_enabled = true
		s.emission = s.albedo_color
		s.emission_energy_multiplier = 2.0
	s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if w == "rain" else BaseMaterial3D.BILLBOARD_ENABLED
	s.albedo_texture = Fx._dot(0.0)
	q.material = s
	p.draw_pass_1 = q
	weather = p
	add_child(p)
func tick(dt: float, cam: Camera3D) -> void:
	if weather and cam: weather.global_position = cam.global_position + Vector3(0, 9, 0)
	if mirror and cam:
		var s := get_viewport().get_visible_rect().size
		mcam.fov = cam.fov
		mirror.size = Vector2i(960, int(960.0 * s.y / maxf(s.x, 1)))
		var t := cam.global_transform
		var f := t.basis.z
		var u := t.basis.y
		mcam.global_transform = Transform3D(Basis.looking_at(-Vector3(f.x, -f.y, f.z), Vector3(-u.x, u.y, -u.z)), Vector3(t.origin.x, 2.0 * water - t.origin.y, t.origin.z))
	if Data.MAPS[id].w == "rain" and id == "jungle" or id == "lava":
		bolt_t -= dt
		if bolt_t < 0.0: bolt_t = randf_range(6, 18)
	for d: Array in doors:  # doors open for everybody
		var n: Node3D = d[0]
		var near := false
		if G.b: near = G.b.near_any(d[1], 4.5)
		d[3] = move_toward(d[3], 1.0 if near else 0.0, dt * 2.6)
		n.position = d[1] + d[2] * d[3]
	for p: Prop in props: if p.spin != 0.0 and not p.gone: p.rotate_y(dt * p.spin)
# ---------------------------------------------------------------- the net the soldiers walk on
func net() -> void:
	walk.resize(NC * NC)
	hgt.resize(NC * NC)
	var sp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.1, 1.0)
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = box
	sq.collision_mask = 1
	for j in NC:
		for i in NC:
			var x := i * 2.0 - R + 1.0
			var z := j * 2.0 - R + 1.0
			var k := j * NC + i
			q.from = Vector3(x, minf(roof, 60.0), z)
			q.to = Vector3(x, -30, z)
			var h := sp.intersect_ray(q)
			if h.is_empty(): continue
			var y: float = h.position.y
			hgt[k] = y
			if h.normal.y < 0.68 or y < water - 1.0: continue
			if maxf(absf(x), absf(z)) > 147: continue
			sq.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + 1.25, z))
			walk[k] = 0 if sp.intersect_shape(sq, 1).size() > 0 else 1
	# only what can be reached from the middle posts is worth walking to
	var from := cell(posts[2])
	from = nearest(from)
	var seen := flow_from([from])
	for k in walk.size():
		if walk[k] == 1 and seen[k] > 90000.0: walk[k] = 2
	covers.clear()
	for j in range(2, NC - 2):
		for i in range(2, NC - 2):
			var k := j * NC + i
			if walk[k] != 1: continue
			for d: int in [1, -1, NC, -NC]:
				if walk[k + d] != 1 and absf(hgt[k + d] - hgt[k]) > 0.8 or walk[k + d] == 0 and absf(hgt[k + d] - hgt[k]) < 0.6:
					covers.append(Vector3(i * 2.0 - R + 1.0, hgt[k], j * 2.0 - R + 1.0))
					break
func cell(p: Vector3) -> int: return clampi(int((p.z + R) * 0.5), 0, NC - 1) * NC + clampi(int((p.x + R) * 0.5), 0, NC - 1)
func mid(k: int) -> Vector3: return Vector3((k % NC) * 2.0 - R + 1.0, hgt[k], (k / NC) * 2.0 - R + 1.0)
func nearest(k: int) -> int:
	if walk[k] == 1: return k
	for r in range(1, 14):
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				var x := k % NC + i
				var z := k / NC + j
				if x >= 0 and z >= 0 and x < NC and z < NC and walk[z * NC + x] == 1: return z * NC + x
	return k
func flow_from(src: Array) -> PackedFloat32Array:  # steps from everywhere to these cells. safe to run beside the game
	var d := PackedFloat32Array()
	d.resize(NC * NC)
	d.fill(99999.0)
	var a := PackedInt32Array()
	for k: int in src:
		d[k] = 0.0
		a.append(k)
	var i := 0
	while i < a.size():
		var k := a[i]
		i += 1
		var x := k % NC
		if x < 1 or x > NC - 2 or k < NC or k >= NC * (NC - 1): continue
		var y := hgt[k]
		var c := d[k]
		for s in 8:
			var o: int = [1, -1, NC, -NC, NC + 1, NC - 1, -NC + 1, -NC - 1][s]
			var q := k + o
			if walk[q] != 1 or absf(hgt[q] - y) > (1.15 if s < 4 else 1.5): continue
			var e := c + (1.0 if s < 4 else 1.42)
			if s >= 4 and (walk[k + [1, -1, 1, -1][s - 4]] != 1 or walk[k + [NC, NC, -NC, -NC][s - 4]] != 1): continue
			if e < d[q] - 0.01:
				d[q] = e
				a.append(q)
	return d
func down(d: PackedFloat32Array, p: Vector3) -> Vector3:  # which way from here
	var k := cell(p)
	var best := d[k]
	var bk := -1
	var x := k % NC
	if x < 1 or x > NC - 2 or k < NC or k >= NC * (NC - 1): return -Vector3(p.x, 0, p.z).normalized()
	for s in 8:
		var o: int = [1, -1, NC, -NC, NC + 1, NC - 1, -NC + 1, -NC - 1][s]
		var q := k + o
		if walk[q] != 1 or (walk[k] == 1 and absf(hgt[q] - hgt[k]) > 1.5): continue
		if s >= 4 and (walk[k + [1, -1, 1, -1][s - 4]] != 1 or walk[k + [NC, NC, -NC, -NC][s - 4]] != 1): continue
		if d[q] < best:
			best = d[q]
			bk = q
	if bk < 0:
		if walk[k] != 1:
			var n := mid(nearest(k)) - p
			return Vector3(n.x, 0, n.z).normalized()
		return Vector3.ZERO
	var m := mid(bk) - p
	return Vector3(m.x, 0, m.z).normalized()
func open_(p: Vector3) -> bool: return walk[cell(p)] == 1
