class_name Fx extends Node3D
# Everything that burns, flies apart, glows or smokes.  A few big particle systems that take single sparks, and a small troop of lights.
var sys := {}
var lights: Array[OmniLight3D] = []
var lt := []   # [dies at, born at, strength]
var li := 0
var decals: Array[Decal] = []
var di := 0
var burn: Texture2D
var shake := 0.0
var rich := 1.0
func _ready() -> void:
	var soft := _dot(0.0)
	var puff := _puff()
	_sys("spark", 2200, _quad(soft, true, 6.0), 0.75, Vector3(0, -9, 0), [1.0, 0.8, 0.0], true, 0.4)
	_sys("fire", 900, _quad(puff, true, 2.6), 0.7, Vector3(0, 2.0, 0), [0.35, 1.0, 1.25], false, 2.5)
	_sys("smoke", 900, _quad(puff, false, 1.0), 3.2, Vector3(0, 0.7, 0), [0.35, 0.85, 1.3], false, 1.2)
	_sys("glow", 700, _quad(soft, true, 1.5), 0.35, Vector3.ZERO, [1.0, 0.8, 0.0], false, 0.0)
	var g := Geo.new()
	g.set_mat(G.DHULL, Color(0.7, 0.7, 0.7), 0, 1)
	g.box(Vector3.ZERO, Vector3(0.16, 0.05, 0.11), Basis(Vector3(0.6, 0.3, 0.2).normalized(), 0.6), true)
	var bits := g.mesh()
	bits.surface_set_material(0, G.mat("surf"))
	_sys("bits", 500, bits, 2.4, Vector3(0, -14, 0), [1.0, 1.0, 0.6], false, 0.1, true)
	for i in 14:
		var l := OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		l.omni_attenuation = 1.4
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70
		l.distance_fade_length = 20
		add_child(l)
		lights.append(l)
		lt.append([0.0, 0.0, 0.0])
	burn = _dot(0.35)
	for i in 48:
		var d := Decal.new()
		d.texture_albedo = burn
		d.modulate = Color(0.02, 0.018, 0.015, 0.9)
		d.visible = false
		d.distance_fade_enabled = true
		d.distance_fade_begin = 60
		d.distance_fade_length = 15
		add_child(d)
		decals.append(d)
static func _dot(rough: float) -> Texture2D:
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var v := Vector2(x - 31.5, y - 31.5) / 31.5
			var r := v.length() + (sin(v.angle() * 7.0) * 0.12 + sin(v.angle() * 13.0 + 1.0) * 0.08) * rough * 2.0
			im.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - r, 0, 1), 1.6)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
static func _puff() -> Texture2D:
	var n := FastNoiseLite.new()
	n.frequency = 0.035
	n.fractal_octaves = 4
	var im := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var v := Vector2(x - 63.5, y - 63.5) / 63.5
			var k := n.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - v.length()) * 1.7 - (1.0 - k) * 0.95, 0, 1)
			var s := 0.55 + k * 0.45 - v.y * 0.18
			im.set_pixel(x, y, Color(s, s, s, smoothstep(0.0, 0.6, a)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
func _quad(t: Texture2D, add: bool, e: float) -> Mesh:
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = t
	m.albedo_color = Color(e, e, e, 1) if add else Color.WHITE
	m.disable_receive_shadows = true
	m.proximity_fade_enabled = not add
	m.proximity_fade_distance = 0.6
	q.material = m
	return q
func _sys(n: String, amount: int, mesh: Mesh, life: float, grav: Vector3, size: Array, streak: bool, damp: float, tumble := false) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.draw_pass_1 = mesh
	p.custom_aabb = AABB(Vector3(-4000, -4000, -4000), Vector3(8000, 8000, 8000))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.fixed_fps = 60
	p.interpolate = false
	var m := ParticleProcessMaterial.new()
	m.gravity = grav
	m.lifetime_randomness = 0.45
	m.damping_min = damp
	m.damping_max = damp * 2.0
	var c := Curve.new()
	c.max_value = 2.0
	for i in 3: c.add_point(Vector2(i * 0.5, size[i]))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.45, Color(0.9, 0.9, 0.9, 0.75))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	if n != "bits": m.color_ramp = gt
	if not streak and not tumble:
		m.angle_min = -180
		m.angle_max = 180
		m.angular_velocity_min = -25
		m.angular_velocity_max = 25
	if tumble:
		m.particle_flag_rotate_y = true
		m.angular_velocity_min = -500
		m.angular_velocity_max = 500
	p.process_material = m
	add_child(p)
	sys[n] = p
const FL := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_ROTATION_SCALE
func put(n: String, p: Vector3, v: Vector3, s: float, c: Color) -> void:
	(sys[n] as GPUParticles3D).emit_particle(Transform3D(Basis.from_scale(Vector3.ONE * s), p), v, c, Color(0, 0, 0, 0), FL)
static func rv(a := 1.0) -> Vector3: return Vector3(randf_range(-a, a), randf_range(-a, a), randf_range(-a, a))
func light(p: Vector3, c: Color, e: float, r: float, t: float) -> void:
	li = (li + 1) % lights.size()
	var now := Time.get_ticks_msec() * 0.001
	for i in lights.size():  # do not put out a big light for a small one
		if lt[li][0] > now and lt[li][2] > e * 1.5: li = (li + 1) % lights.size()
	var l := lights[li]
	l.global_position = p
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.visible = true
	lt[li] = [now + t, now, e]
func tick(dt: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	shake = maxf(0.0, shake - dt * 1.8)
	for i in lights.size():
		if not lights[i].visible: continue
		var k: float = (lt[i][0] - now) / maxf(lt[i][0] - lt[i][1], 0.001)
		if k <= 0: lights[i].visible = false
		else: lights[i].light_energy = lt[i][2] * k * k
func flash(p: Vector3, d: Vector3, c: Color, big := 1.0) -> void:  # the mouth of a gun
	put("glow", p + d * 0.08, d, 0.22 * big, Color(c, 0.8))
	put("glow", p + d * 0.05, d, 0.09 * big, Color(1, 1, 1, 0.8))
	for i in 2: put("spark", p, d * randf_range(4, 9) + rv(1.5), 0.05 * big, c.lerp(Color.WHITE, 0.3))
	light(p + d * 0.3, c, 2.2 * big, 5.5 * big, 0.09)
func hit(p: Vector3, n: Vector3, c: Color, flesh := false) -> void:
	put("glow", p + n * 0.05, Vector3.ZERO, 0.28, Color(c, 0.8))
	for i in int(7 * rich): put("spark", p + n * 0.03, n * randf_range(1, 5) + rv(2.6), randf_range(0.03, 0.07), c.lerp(Color(1, 0.8, 0.5), randf()))
	put("smoke", p + n * 0.1, n * 0.6 + rv(0.2), 0.5, Color(0.25, 0.24, 0.23, 0.35))
	light(p + n * 0.3, c, 1.5, 4.0, 0.12)
	if not flesh: scorch(p, n, 0.35)
func scorch(p: Vector3, n: Vector3, s: float) -> void:
	di = (di + 1) % decals.size()
	var d := decals[di]
	d.size = Vector3(s, 0.6, s)
	d.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n) if n.dot(Vector3.UP) > -0.99 else Quaternion(Vector3.RIGHT, PI)) * Basis(Vector3.UP, randf() * TAU), p)
	d.visible = true
func boom(p: Vector3, r: float, c := Color(1.0, 0.55, 0.2), dust := Color(0.30, 0.28, 0.26)) -> void:
	var k := clampf(r / 5.0, 0.35, 5.0)
	put("glow", p, Vector3.ZERO, r * 1.7, c.lerp(Color.WHITE, 0.4))
	for i in int(14 * rich): put("fire", p + rv(r * 0.18), (rv(1.0) + Vector3(0, 0.5, 0)) * r * 0.95, r * randf_range(0.32, 0.62), c.lerp(Color(1, 0.85, 0.5), randf() * 0.6))
	for i in int(13 * rich): put("smoke", p + rv(r * 0.3), (rv(1.0) + Vector3(0, 0.7, 0)) * r * 0.55, r * randf_range(0.45, 0.85), dust * randf_range(0.35, 1.0) + Color(0, 0, 0, 0.7))
	for i in int(42 * rich): put("spark", p, (rv(1.0).normalized() + Vector3(0, 0.45, 0)) * randf_range(4, 17) * sqrt(k), randf_range(0.05, 0.13) * sqrt(k), Color(1, randf_range(0.45, 0.85), 0.25))
	for i in int(12 * rich): put("bits", p, (rv(1.0) + Vector3(0, 1.1, 0)) * randf_range(3, 9) * sqrt(k), randf_range(0.4, 1.6) * sqrt(k), Color.WHITE)
	light(p + Vector3.UP * r * 0.25, c, 9.0, r * 5.0, 0.55)
	scorch(p, Vector3.UP, r * 0.9)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var d := cam.global_position.distance_to(p)
		shake = minf(1.6, shake + clampf(1.3 - d / (r * 9.0), 0, 1) * clampf(k, 0.4, 1.4))
	if Look.post: Look.post.ring(p, r * 2.2, 0.45)
func ring(p: Vector3, r: float, c: Color) -> void:  # a wave over the ground
	for i in 40:
		var a := TAU * i / 40.0
		var d := Vector3(cos(a), 0.05, sin(a))
		put("glow", p + d * 0.5, d * r * 2.6, 0.5, c)
		if i % 2 == 0: put("smoke", p + d, d * r * 1.3 + Vector3.UP * 0.5, 1.0, Color(0.4, 0.38, 0.35, 0.4))
	light(p + Vector3.UP, c, 6, r * 2.5, 0.4)
	if Look.post: Look.post.ring(p, r * 2.0, 0.5)
