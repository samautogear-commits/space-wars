class_name Gadget extends StaticBody3D
# What a fighter leaves standing: sentry guns, mines, shields and domes.
var kind := "turret"
var side := 0
var who: Soldier
var life := 20.0
var hp := 200.0
var t := 0.0
var fire := 0.0
var head: Node3D
var foe: Soldier
var m: MeshInstance3D
static var cache := {}
func setup(k: String, p: Vector3, yaw: float, w: Soldier, l: float) -> void:
	kind = k
	who = w
	side = w.side
	life = l
	set_meta("gad", self)
	global_position = p
	rotation.y = yaw
	collision_mask = 0
	collision_layer = 64 if side == 0 else 128
	var c: Color = w.bolt_col() if w.hero != "" else G.TEAM[0] if side == G.b.my_side else G.TEAM[1]
	match k:
		"turret":
			hp = 220
			collision_layer = 16 if side == 0 else 32
			if not cache.has(k):
				var g := Geo.new()
				g.solid = false
				g.set_mat(G.DHULL, Color(1.4, 1.4, 1.5), 0, 1)
				for i in 3: g.tube([[Vector3(0, 0.55, 0), 0.05, 0.05], [Vector3(cos(i * TAU / 3) * 0.45, 0, sin(i * TAU / 3) * 0.45), 0.035, 0.035]], 8)
				g.cyl(Vector3(0, 0.5, 0), 0.11, 0.09, 0.18, 12)
				var h := Geo.new()
				h.solid = false
				h.set_mat(G.HULL, Color(0.85, 0.87, 0.9), 0, 1)
				h.box(Vector3(0, 0.05, 0.02), Vector3(0.26, 0.24, 0.42), Basis.IDENTITY, true)
				h.set_mat(G.BRUSH, Color(0.4, 0.4, 0.44), 0, 1)
				for x: float in [-0.07, 0.07]: Kit.tube_z(h, Vector3(x, 0.05, 0), -0.1, -0.55, 0.025, 8)
				h.set_mat(G.WHITE, Color(1, 0.8, 0.3), 3, 1)
				h.box(Vector3(0, 0.14, -0.20), Vector3(0.12, 0.04, 0.02))
				cache[k] = [g.mesh(), h.mesh()]
			add_child(Kit.inst(cache[k][0], G.mat("surf")))
			head = Node3D.new()
			head.position.y = 0.78
			add_child(head)
			head.add_child(Kit.inst(cache[k][1], G.mat("surf")))
			_box(Vector3(0.6, 1.1, 0.6), Vector3(0, 0.55, 0))
		"mine":
			hp = 20
			if not cache.has(k):
				var g := Geo.new()
				g.solid = false
				g.set_mat(G.DHULL, Color(1.2, 1.2, 1.3), 0, 0.5)
				g.cyl(Vector3.ZERO, 0.20, 0.13, 0.09, 14)
				g.set_mat(G.WHITE, Color(0.4, 0.8, 1), 4, 1)
				g.cyl(Vector3(0, 0.085, 0), 0.06, 0.05, 0.03, 10)
				cache[k] = g.mesh()
			add_child(Kit.inst(cache[k], G.mat("surf")))
			_box(Vector3(0.4, 0.15, 0.4), Vector3(0, 0.07, 0))
		"shield", "wall":
			var s := Vector3(2.0, 2.1, 0.08) if k == "shield" else Vector3(6.5, 3.2, 0.1)
			hp = 700 if k == "shield" else 1300
			var bm := BoxMesh.new()
			bm.size = s
			_field(bm, Vector3(0, s.y * 0.5, 0), c)
			_box(s, Vector3(0, s.y * 0.5, 0))
		"dome":
			hp = 1700
			var sm := SphereMesh.new()
			sm.radius = 5.0
			sm.height = 10.0
			_field(sm, Vector3(0, 0.3, 0), c)
			var cs := CollisionShape3D.new()
			var sp := ConcavePolygonShape3D.new()
			sp.set_faces(sm.get_faces())
			cs.shape = sp
			cs.position.y = 0.3
			add_child(cs)
	if k in ["shield", "wall", "dome"]: G.b.snd.at("field", p, 0)
func _field(ms: Mesh, p: Vector3, c: Color) -> void:
	m = Kit.inst(ms, G.mat("field"))
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("col", c)
	add_child(m)
func _box(s: Vector3, p: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	cs.shape = b
	cs.position = p
	add_child(cs)
func hurt(d: float, _by: Soldier) -> void:
	if G.b.net and G.b.net.guest(): return
	hp -= d
	fire = 1.0 if m else fire
func tick(dt: float) -> bool:  # true: it is over
	t += dt
	life -= dt
	if life <= 0 or hp <= 0:
		if hp <= 0 or kind == "turret":
			G.b.fx.boom(global_position + Vector3.UP * 0.5, 1.6)
			G.b.snd.at("crash", global_position, -4)
		queue_free()
		return true
	if m:
		fire = maxf(0.0, fire - dt * 4)
		m.set_instance_shader_parameter("hit", fire)
		if kind == "shield" and not who.dead and life > 8.0:  # it goes with whoever carries it, at first
			global_position = global_position.lerp(who.global_position + Basis(Vector3.UP, who.yaw) * Vector3(0, 0, -1.3), 1.0 - exp(-dt * 14))
			rotation.y = lerp_angle(rotation.y, who.yaw, 1.0 - exp(-dt * 14))
	elif kind == "mine" and t > 1.0:
		for s in G.b.men:
			if s.dead or s.side == side or s.veh or s.global_position.distance_to(global_position) > 2.6: continue
			G.b.fx.boom(global_position + Vector3.UP * 0.3, 3.0, Color(0.5, 0.8, 1))
			G.b.blast(global_position + Vector3.UP * 0.4, 5.0, 140.0, who, 0.5)
			G.b.snd.at("boom1", global_position, 0)
			queue_free()
			return true
	elif kind == "turret":
		if Engine.get_process_frames() % 12 == get_instance_id() % 12 or foe and foe.dead:
			foe = null
			var bd := 34.0
			for s in G.b.men:
				if s.dead or s.side == side or s.veh or s.hidden_(): continue
				var d := s.global_position.distance_to(global_position)
				if d < bd and G.b.clear(head.global_position + Vector3.UP * 0.2, s.mid()):
					bd = d
					foe = s
		fire -= dt
		if foe:
			var at := foe.mid()
			var want := head.global_transform.looking_at(at, Vector3.UP).basis if at.distance_to(head.global_position) > 0.5 else head.global_basis
			head.global_basis = Basis(head.global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), 1.0 - exp(-dt * 8)))
			if fire <= 0 and (-head.global_basis.z).dot((at - head.global_position).normalized()) > 0.97:
				fire = 0.2
				var p := head.global_transform * Vector3(randf_range(-0.07, 0.07), 0.05, -0.6)
				var dir := ((at - p).normalized() + Fx.rv(0.02)).normalized()
				if G.b.net == null or G.b.net.host: G.b.bolt(p, dir * 200, who, 11, 8, G.BOLT[side])
				G.b.fx.flash(p, dir, G.BOLT[side], 0.8)
				G.b.snd.at("shot1", p, -8, 1.3)
	return false
