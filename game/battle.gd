class_name Battle extends Node3D
# One battle: the place, everybody in it, everything that flies, and who is winning.
class Bolt:
	var p: Vector3
	var v: Vector3
	var side := 0
	var who: Soldier
	var d0 := 20.0
	var d1 := 10.0
	var c := Color.WHITE
	var splash := 0.0
	var z := 1.0
	var home: Node3D
	var smoke := false
	var heavy := false
	var life := 2.2
	var way := 0.0
	var heard := false
	var gun := ""
class Bomb:
	var n: Node3D
	var p: Vector3
	var v: Vector3
	var who: Soldier
	var side := 0
	var kind := "frag"
	var life := 2.2
	var k := 1.0
	var seen := {}
var cfg := {}
var map: Places
var fx: Fx
var snd: Snd
var hud: Hud
var pilot: Pilot
var rules: Rules
var net: Net
var cam: Camera3D
var env := WorldEnvironment.new()
var me: Soldier
var my_peer := 1
var my_side := 0
var men: Array[Soldier] = []
var vehs: Array[Vehicle] = []
var bolts: Array[Bolt] = []
var bombs: Array[Bomb] = []
var gads: Array[Gadget] = []
var jobs: Array = []       # [when, how long, what, memory]
var danger: Array[Vector3] = []
var fields := {}
var places := {}
var spots := {}
var mm := MultiMesh.new()
var arcs: Array = []       # [mesh, dies at]
var frame := 0
var now := 0.0
var over_t := 0.0
var won := -1
var ready_ := false
var done := 0.0            # how much is loaded
var stage_txt := ""
var pads: Array = []       # [vehicle, kind, place, turn, side, seconds until the next one]
var ids := 0
var loud := 0.0            # how hot the fight is near the listener
var stats := {}
var quiet := false
var order := 0            # 0 free, 1 take the place under the crosshair, 2 stay with me
var order_k := ""
var order_t := 0.0
var order_job := -1
var order_out: Array = []
static var prof := {}
static func P(k: String, t0: int) -> void: prof[k] = prof.get(k, 0) + Time.get_ticks_usec() - t0
func _ready() -> void:
	G.b = self
	fx = Fx.new()
	add_child(fx)
	fx.rich = [0.4, 0.75, 1.0][Look.v("parts")]
	snd = Snd.new()
	add_child(snd)
	add_child(env)
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = 1600
	add_child(cam)
	cam.current = true
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var c := CylinderMesh.new()
	c.top_radius = 0.035
	c.bottom_radius = 0.035
	c.height = 1.0
	c.radial_segments = 7
	c.rings = 1
	mm.mesh = c
	mm.instance_count = 700
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = G.mat("glow")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
# cfg: map, mode, side, size, mission (or -1), hero for a mission
func start(c: Dictionary) -> void:
	cfg = c
	my_side = c.get("side", 0)
	rules = Rules.new()
	rules.b = self
	rules.mode = c.mode
	await load_map(c.map)
	pilot = Pilot.new()
	add_child(pilot)
	rules.begin()
	done = 1.0
	ready_ = true
	if net and not net.host: net.arrived()
func load_map(which: String) -> void:
	if order_job >= 0:
		WorkerThreadPool.wait_for_task_completion(order_job)
		order_job = -1
	order = 0
	done = 0.05
	if map:
		map.queue_free()
		for v in vehs: v.queue_free()
		vehs.clear()
		pads.clear()
		clear_air()
		await get_tree().process_frame
	map = Places.new()
	add_child(map)
	stage_txt = "Building the world"
	await get_tree().process_frame
	map.build(which)
	env.environment = map.env
	done = 0.45
	Look.apply(get_viewport(), map.env, map.sun)
	cam.attributes = Look.cam
	map.env.background_energy_multiplier = 1.0
	if Look.post:
		if cam.compositor == null:
			cam.compositor = Compositor.new()
			cam.compositor.compositor_effects = [Look.post]
		Look.post.sun_c = map.sun.light_color
		var sd := map.sun.global_basis.z
		Look.post.sun_v = Vector4(sd.x, sd.y, sd.z, 1.0 if map.sun.visible else 0.0)
	fields.clear()
	places.clear()
	spots.clear()
	if not map.flying:
		await get_tree().physics_frame
		await get_tree().physics_frame
		stage_txt = "Drawing the battle plan"
		await get_tree().process_frame
		map.net()
		done = 0.65
		for i in map.posts.size(): places["p%d" % i] = map.posts[i]
		for i in 2: places["b%d" % i] = map.bases[i]
		for i in map.gens.size(): places["g%d" % i] = map.gens[i]
		places["core"] = map.core
		var tasks := []
		var out := {}
		for k: String in places:
			var c0 := map.nearest(map.cell(places[k]))
			out[k] = null
			tasks.append(WorkerThreadPool.add_task(func() -> void: out[k] = map.flow_from([c0])))
			var near: Array[Vector3] = []
			for q in map.covers: if Vector2(q.x - places[k].x, q.z - places[k].z).length() < 15: near.append(q)
			spots[k] = near
		for t: int in tasks:
			while not WorkerThreadPool.is_task_completed(t): await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(t)
			done += 0.3 / tasks.size()
		for k: String in out: fields[k] = out[k]
	for s in 2:
		for q: Array in map.vpads[s]: pads.append([null, q[0], q[1], q[2], s, 0.0])
	snd.place(map)
func clear_air() -> void:
	bolts.clear()
	for x in bombs: x.n.queue_free()
	bombs.clear()
	for g in gads: g.queue_free()
	gads.clear()
	jobs.clear()
	for a: Array in arcs: a[0].queue_free()
	arcs.clear()
func add_man(side: int, human := false, peer := 0) -> Soldier:
	var s := Soldier.new()
	ids += 1
	s.id = ids
	s.side = side
	s.human = human
	s.peer = peer
	s.visible = false
	s.squad = men.filter(func(m: Soldier) -> bool: return m.side == side).size() / 4
	s.name_ = Names.pick(side, ids)
	add_child(s)
	s.collision_layer = 0
	if not human: s.brain = Brain.new(s)
	men.append(s)
	return s
func add_veh(kind: String, side: int, p: Vector3, yaw: float) -> Vehicle:
	var v := Vehicle.new()
	ids += 1
	v.id = ids
	v.setup(kind, side, p, yaw)
	add_child(v)
	vehs.append(v)
	return v
# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	now += dt
	frame += 1
	fx.tick(dt)
	Look.tick(get_viewport(), dt)
	if not ready_: return
	map.tick(dt, cam)
	_lod()
	danger.clear()
	for x in bombs: if x.kind in ["frag", "impact", "bomb"]: danger.append(x.p)
	var live := net == null or net.host
	for s in men:
		if s.brain and live and s.lod == 3 and (frame + s.id) % 2:
			s.held += dt
			continue
		var h := dt + s.held
		s.held = 0.0
		var u0 := Time.get_ticks_usec()
		if not s.dead and s.brain and live and over_t <= 0:
			s.brain.tick(h)
			P("brain", u0)
		elif over_t > 0 and s.brain:
			s.btn = 0
			s.mv = Vector2.ZERO
		u0 = Time.get_ticks_usec()
		s.tick(h)
		P("soldier", u0)
	var u1 := Time.get_ticks_usec()
	for v in vehs: v.tick(dt)
	P("veh", u1)
	u1 = Time.get_ticks_usec()
	_bolts(dt)
	P("bolts", u1)
	u1 = Time.get_ticks_usec()
	_bombs(dt)
	for i in range(gads.size() - 1, -1, -1): if gads[i].tick(dt): gads.remove_at(i)
	for i in range(jobs.size() - 1, -1, -1):
		var j: Array = jobs[i]
		j[0] -= dt
		if j[0] > 0: continue
		(j[2] as Callable).call(dt, j[3])
		j[1] -= dt
		if j[1] <= 0 and i < jobs.size() and jobs[i] == j: jobs.remove_at(i)
	for i in range(arcs.size() - 1, -1, -1):
		if arcs[i][1] < now:
			arcs[i][0].queue_free()
			arcs.remove_at(i)
	P("things", u1)
	u1 = Time.get_ticks_usec()
	if live: rules.tick(dt)
	_order(dt)
	P("rules", u1)
	u1 = Time.get_ticks_usec()
	if over_t > 0: over_t += dt
	for q: Vector3 in map.get_meta("smoke", []): if randf() < dt * 7: fx.put("smoke", q + Fx.rv(0.8), Vector3(0.6, 2.2, 0), 2.2, Color(0.13, 0.12, 0.12, 0.6))
	loud = maxf(0.0, loud - dt * 0.12)
	if net: net.tick(dt)
	pilot.tick(dt)
	snd.tick(dt)
	P("pilot", u1)
func _lod() -> void:
	var cp := cam.global_position
	var z := 75.0 / maxf(cam.fov, 10.0)
	for s in men:
		var d := s.global_position.distance_to(cp) / z
		var seen := cam.is_position_in_frustum(s.global_position + Vector3.UP) or d < 7
		s.lod = 0 if s == me else (0 if d < 20 else 1 if d < 45 else 2 if d < 95 else 3) if seen else 3 if d > 14 else 1
		if (frame + s.id) % 7 == 0:
			s.nb.clear()
			if s.dead: continue
			for o in men: if o != s and not o.dead and o.global_position.distance_squared_to(s.global_position) < 4.0: s.nb.append(o)
func near_pals(s: Soldier) -> Array[Soldier]: return s.nb
func near_any(p: Vector3, r: float) -> bool:
	for s in men: if not s.dead and s.global_position.distance_squared_to(p) < r * r: return true
	return false
func near_cam(p: Vector3, r: float) -> bool: return cam.global_position.distance_squared_to(p) < r * r
func ray(a: Vector3, z: Vector3, mask: int, areas := false) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, z, mask)
	q.collide_with_areas = areas
	return get_world_3d().direct_space_state.intersect_ray(q)
func clear(a: Vector3, z: Vector3) -> bool: return ray(a, z, 1 | 8).is_empty()
func ground(p: Vector3) -> float:
	var h := ray(Vector3(p.x, p.y + 1.5, p.z), Vector3(p.x, p.y - 60.0, p.z), 1)
	return h.position.y if not h.is_empty() else (map.gy(p.x, p.z) if not map.inside else -100.0)
func later(wait: float, long: float, f: Callable) -> void: jobs.append([wait, long, f, {}])
func step_sound() -> String: return {"frost": "step_snow", "desert": "step_sand", "coast": "step_sand", "jungle": "step_mud", "temple": "step_mud"}.get(map.id, "step_hard")
# ---------------------------------------------------------------- bolts
func bolt(p: Vector3, v: Vector3, who: Soldier, d0: float, d1: float, c: Color, splash := 0.0, z := 1.0) -> Bolt:
	var x := Bolt.new()
	x.p = p
	x.v = v
	x.who = who
	x.side = who.side if who else 0
	x.d0 = d0
	x.d1 = d1
	x.c = c
	x.splash = splash
	x.z = z
	if who and not who.veh: x.gun = who.gun
	x.life = 2.2 if v.length() > 60 else 4.5
	bolts.append(x)
	if near_cam(p, 40): loud = minf(1.0, loud + 0.02)
	if net and net.host: net.saw_bolt(x)
	return x
func _bolts(dt: float) -> void:
	var n := 0
	var cp := cam.global_position
	var sp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	for i in range(bolts.size() - 1, -1, -1):
		var b := bolts[i]
		b.life -= dt
		if b.life <= 0:
			bolts[i] = bolts[-1]
			bolts.pop_back()
			continue
		if b.home and is_instance_valid(b.home) and not b.home.get("dead"):
			var at := b.home.global_position + Vector3.UP * (1.0 if b.home is Soldier else 0.0)
			var s := minf(b.v.length() + 45.0 * dt, 190.0 if b.home is Vehicle else 55.0)
			b.v = b.v.slerp((at - b.p).normalized() * s, 1.0 - exp(-dt * 4.0)) if b.v.length() > 0.1 else b.v
		var to := b.p + b.v * dt
		q.from = b.p
		q.to = to
		q.collision_mask = 1 | 8 | (4 | 32 | 128 if b.side == 0 else 2 | 16 | 64)
		var h := sp.intersect_ray(q)
		if not h.is_empty():
			if _hit(b, h): 
				bolts[i] = bolts[-1]
				bolts.pop_back()
				continue
			to = b.p
		if b.smoke and near_cam(b.p, 160):
			fx.put("smoke", b.p, Fx.rv(0.3), 0.5 * b.z * 0.4, Color(0.5, 0.48, 0.46, 0.4))
			fx.put("fire", b.p, Vector3.ZERO, 0.2 * b.z * 0.5, b.c)
		if not b.heard and me and b.side != me.side and b.p.distance_squared_to(cp) < 14.0:
			b.heard = true
			snd.at("whizz", b.p, -6, randf_range(0.9, 1.2))
		b.way += (to - b.p).length()
		b.p = to
		if n < 700:
			var ln := clampf(b.v.length() * 0.011, 0.35, 3.2) * maxf(1.0, b.z * 0.6)
			var d := b.v.normalized()
			var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
			var w := b.z * (1.0 + clampf(b.p.distance_to(cp) * 0.012, 0, 3))
			mm.set_instance_transform(n, Transform3D(Basis(x * w, d * ln, x.cross(d) * w), b.p - d * ln * 0.5))
			mm.set_instance_color(n, Color(b.c.r, b.c.g, b.c.b, 1.0))
			n += 1
	mm.visible_instance_count = n
func _hit(b: Bolt, h: Dictionary) -> bool:  # true: the bolt is gone
	var o: Object = h.collider
	var p: Vector3 = h.position
	var nn: Vector3 = h.normal
	var dir := b.v.normalized()
	var d := lerpf(b.d0, b.d1, smoothstep(12.0, 55.0, b.way))
	if o.has_meta("man"):
		var m: Soldier = o.get_meta("man")
		if m.blocking() and b.splash < 3.0 and m.facing(m.global_position - dir * 5.0):
			m.stam -= 0.035 + d * 0.0011
			var back := (b.who.mid() - p).normalized() if b.who and not b.who.dead else -dir
			b.v = (back + Fx.rv(0.05 if m.human else 0.13)).normalized() * b.v.length()
			b.side = m.side
			b.who = m
			b.c = m.bolt_col()
			b.p = p + back * 0.5
			b.life = 1.5
			for i in 5: fx.put("spark", p, Fx.rv(4), 0.05, Color(1, 0.9, 0.7))
			fx.light(p, b.c, 2.5, 6, 0.1)
			snd.at("deflect", p, -2, randf_range(0.9, 1.2))
			if m == me:
				G.prog.deflect += 1
				if G.prog.deflect >= 25: Prog.earn("deflect")
			return false
		if b.splash > 0:
			_burst(b, p, nn)
			return true
		var head := p.y > m.global_position.y + (1.47 - (0.40 if m.btn & Soldier.CROUCH else 0.0)) * m.S
		if head: d *= 1.6 if b.gun not in ["longwatch", "needle", "hrifle"] else 2.2
		if m.hero != "" and head: d *= 0.75
		m.hurt(d, b.who, dir, head)
		if m.lod < 3: fx.hit(p, -dir, b.c, true)
		if b.who and b.who == me and hud: hud.mark(head, m.dead)
		if m.lod < 2: snd.at("thud", p, -10, randf_range(0.9, 1.1))
		return true
	if o.has_meta("veh"):
		var v: Vehicle = o.get_meta("veh")
		v.fxs.x = 0.6
		if b.splash > 0: _burst(b, p, nn, v)
		else: fx.hit(p, nn, b.c, true)
		v.hurt(d, b.who, b.heavy)
		if b.who and b.who == me and hud: hud.mark(false, v.dead)
		return true
	if o.has_meta("prop"): (o.get_meta("prop") as Prop).hurt(d if (o.get_meta("prop") as Prop).side != b.side else 0.0, b.who)
	if o.has_meta("gad"): (o.get_meta("gad") as Gadget).hurt(d, b.who)
	if b.splash > 0: _burst(b, p, nn)
	elif near_cam(p, 90):
		fx.hit(p, nn, b.c, o.has_meta("gad"))
		if randf() < 0.5: snd.at("ping", p, -14, randf_range(0.8, 1.3))
	return true
func _burst(b: Bolt, p: Vector3, nn: Vector3, but: Vehicle = null) -> void:
	var r := b.splash
	fx.boom(p + nn * 0.2, r * 0.75, b.c.lerp(Color(1, 0.6, 0.3), 0.5))
	blast(p + nn * 0.2, r, b.d0, b.who, 0.6, but, b.side)
	snd.at("boom1" if r < 4 else "boom2", p, -3 if r < 3 else 1, randf_range(0.9, 1.15) * (1.3 if r < 3 else 1.0))
func blast(p: Vector3, r: float, d: float, who: Node, fall := 0.7, but: Vehicle = null, side := -1) -> void:
	var w := who as Soldier
	if side < 0: side = w.side if w else -1
	for m in men:
		if m.dead or m.veh or m.side == side and m != w: continue
		var q := m.mid()
		var ds := q.distance_to(p)
		if ds > r + 0.4: continue
		if not clear(p + Vector3.UP * 0.25, q) and not clear(p + Vector3.UP * 0.25, m.eye()): continue
		var k := 1.0 - fall * clampf(ds / r, 0, 1)
		var out := (q - p).normalized()
		if m.hero == "" and d > 60 and not m.has("invul"):
			m.velocity += out * 7.0 * k + Vector3.UP * 3.0 * k
			m.floor_ = false
		m.hurt(d * k * (0.5 if m == w else 1.0), w, out, false, "blast")
		if w == me and w != m and hud: hud.mark(false, m.dead)
	for v in vehs.duplicate():
		if v.dead or v.side == side or v == but: continue
		var ds: float = maxf(0.0, v.global_position.distance_to(p) - v.rad * 0.7)
		if ds < r: v.hurt(d * 2.2 * (1.0 - fall * ds / r), w, true)
	for q in map.props:
		if q.gone or q.side == side and side >= 0: continue
		var ds := maxf(0.0, (q.global_position + Vector3.UP).distance_to(p) - q.size.x * 0.5)
		if ds < r: q.hurt(d * 1.5 * (1.0 - fall * ds / r), who)
	for g in gads.duplicate(): if g.side != side and g.global_position.distance_to(p) < r + 1.0: g.hurt(d, w)
	loud = minf(1.0, loud + 0.15) if near_cam(p, 50) else loud
# ---------------------------------------------------------------- things thrown
static var bmesh := {}
func throw_(kind: String, p: Vector3, v: Vector3, who: Soldier, fuse := -1.0) -> void:
	if net and net.guest(): return
	var x := Bomb.new()
	x.kind = kind
	x.p = p
	x.v = v
	x.who = who
	x.side = who.side
	x.life = fuse if fuse > 0 else {"frag": 1.7, "impact": 6.0, "flash": 1.3, "dart": 6.0, "hurl": 1.5, "bomb": 9.0}[kind] as float
	if kind == "hurl":
		x.n = Kit.gun(who.gun, who.side, who.bolt_col())
		if who.rig.gun: who.rig.gun.visible = false
	else:
		if not bmesh.has(kind):
			var g := Geo.new()
			g.solid = false
			g.set_mat(G.DHULL, Color(1.4, 1.4, 1.5), 0, 0.4)
			var s := 0.075 if kind != "bomb" else 0.4
			g.ball(Vector3.ZERO, Vector3(s, s * 1.2, s), 12, 7)
			g.set_mat(G.WHITE, {"frag": Color(1, 0.5, 0.15), "impact": Color(1, 0.25, 0.1), "flash": Color(0.9, 0.95, 1), "dart": Color(0.3, 1, 0.6), "bomb": Color(1, 0.4, 0.1)}[kind], 4, 1)
			g.tube([[Vector3(0, -s * 0.15, 0), s * 1.04, s * 1.04], [Vector3(0, s * 0.15, 0), s * 1.04, s * 1.04]], 12, false)
			bmesh[kind] = g.mesh()
		x.n = Kit.inst(bmesh[kind], G.mat("surf"))
	add_child(x.n)
	x.n.global_position = p
	bombs.append(x)
	if net and net.host: net.saw("t", [kind, p, v, who.id, x.life])
func _bombs(dt: float) -> void:
	for i in range(bombs.size() - 1, -1, -1):
		var x := bombs[i]
		x.life -= dt
		if x.kind == "hurl":
			if x.life < 0.75: x.v = x.v.lerp((x.who.mid() - x.p).normalized() * 30.0, 1.0 - exp(-dt * 9.0))
			x.n.rotate_y(dt * 26.0)
			for m in men:
				if m.dead or m.side == x.side or m.veh or m.mid().distance_to(x.p) > 1.7: continue
				var key := [m, x.life < 0.75]
				if x.seen.has(key): continue
				x.seen[key] = true
				m.hurt(115.0, x.who, x.v.normalized(), false, "blade")
				snd.at("cut", x.p, 0)
			if x.life < 0.75 and x.p.distance_to(x.who.mid()) < 1.6 or x.life < -1.0 or x.who.dead:
				if x.who.rig and x.who.rig.gun: x.who.rig.gun.visible = true
				x.n.queue_free()
				bombs.remove_at(i)
				continue
		elif x.kind != "dart": x.v.y -= 15.0 * dt
		var to := x.p + x.v * dt
		var h := ray(x.p, to, 1 | 8 | (4 | 32 | 128 if x.side == 0 else 2 | 16 | 64) if x.kind != "hurl" else 1)
		var bang := x.life <= 0
		if not h.is_empty():
			if x.kind in ["impact", "bomb"]: bang = true
			elif x.kind == "dart":
				for m in men: if m.side != x.side and m.global_position.distance_to(h.position) < 26: m.in_sight = maxf(m.in_sight, 8.0)
				fx.ring(h.position, 8, Color(0.3, 1, 0.6))
				snd.at("scan", h.position, 0, 1.3)
				x.n.queue_free()
				bombs.remove_at(i)
				continue
			elif x.kind == "hurl": x.life = minf(x.life, 0.74)
			else:
				x.v = x.v.bounce(h.normal) * 0.42
				to = h.position + h.normal * 0.06
				if x.v.length() > 1.5: snd.at("clink", x.p, -10, randf_range(0.9, 1.2))
		x.p = to
		x.n.global_position = to
		if x.kind != "hurl": x.n.rotate_x(dt * 9)
		if randf() < dt * 30: fx.put("glow", x.p, Vector3.ZERO, 0.15, Color(1, 0.5, 0.2))
		if bang and x.kind != "hurl":
			match x.kind:
				"flash":
					fx.put("glow", x.p, Vector3.ZERO, 9.0, Color.WHITE)
					fx.light(x.p, Color.WHITE, 14, 24, 0.4)
					snd.at("flash", x.p, 2)
					for m in men:
						if m.dead or m.side == x.side or m.global_position.distance_to(x.p) > 11.0 or not clear(x.p + Vector3.UP * 0.3, m.eye()): continue
						m.st["stun"] = 1.4 if m.hero == "" else 0.6
						m.hurt(20, x.who, Vector3.ZERO, false, "blast")
						if m == me and hud: hud.white = 1.0
				"dart": pass
				_:
					var r := 6.5 if x.kind == "frag" else 5.0 if x.kind == "impact" else 9.0
					fx.boom(x.p + Vector3.UP * 0.2, r * 0.8)
					blast(x.p + Vector3.UP * 0.2, r, {"frag": 165.0, "impact": 150.0, "bomb": 420.0}[x.kind], x.who, 0.75)
					snd.at("boom1" if x.kind != "bomb" else "boom2", x.p, 2, randf_range(0.9, 1.1))
			x.n.queue_free()
			bombs.remove_at(i)
func gadget(kind: String, p: Vector3, yaw: float, who: Soldier, life: float) -> void:
	if net and net.guest(): return
	var g := Gadget.new()
	add_child(g)
	p.y = ground(p + Vector3.UP * 0.5)
	g.setup(kind, p, yaw, who, life)
	gads.append(g)
	if net and net.host: net.saw("g", [kind, p, yaw, who.id, life])
func arc(a: Vector3, z: Vector3, c: Color, long := 0.16) -> void:  # lightning
	if arcs.size() > 40: return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(3, int(a.distance_to(z) / 1.2))
	var pr := a
	var cd := (cam.global_position - a).normalized()
	var w := (z - a).cross(cd).normalized() * 0.05
	for i in range(1, n + 1):
		var q := a.lerp(z, float(i) / n) + (Fx.rv(0.28) if i < n and long > 0.1 else Vector3.ZERO)
		for t: Array in [[pr - w, 0.0], [pr + w, 1.0], [q + w, 1.0], [pr - w, 0.0], [q + w, 1.0], [q - w, 0.0]]:
			im.surface_set_color(Color(c.r, c.g, c.b, 1))
			im.surface_set_normal(cd)
			im.surface_set_uv(Vector2(t[1], 0))
			im.surface_add_vertex(t[0])
		pr = q
	im.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = im
	m.material_override = G.mat("glow")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	arcs.append([m, now + long])
	fx.light(a.lerp(z, 0.5), c, 3, 9, long)
	if net and net.host and long > 0.1: net.saw("a", [a, z, c])
func sky_beam(p: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.7
	cy.bottom_radius = 0.7
	cy.height = 160
	m.mesh = cy
	m.material_override = G.mat("glow")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = p + Vector3.UP * 80
	arcs.append([m, now + 0.16])
	fx.light(p + Vector3.UP * 3, c, 8, 30, 0.3)
# ---------------------------------------------------------------- people
func shout(s: Soldier) -> void:
	if s.hero == "" or not near_cam(s.global_position, 55): return
	var l: Array = Data.HEROES[s.hero].lines
	var i := randi() % l.size()
	snd.say("%s_%d" % [s.hero, i], s, Data.HEROES[s.hero].n, l[i])
func use(s: Soldier) -> void:
	for v in vehs:
		if not v.dead and v.man == null and v.side == s.side and v.global_position.distance_to(s.global_position) < v.rad + 2.2 and v.k != "ship":
			v.enter(s)
			return
func got_in(s: Soldier, v: Vehicle) -> void:
	if s != me: return
	if v.k == "fly": Prog.earn("pilot")
	elif v.k == "ship": Prog.earn("ship")
	elif v.kind != "speeder": Prog.earn("tank")
func pay(s: Soldier, n: int, why: String) -> void:
	if s == null or net and not net.host: return
	s.score += n
	s.bp += int(n * (1.25 if s.card("earn") else 1.0))
	if s == me:
		if hud and why != "": hud.gain(why, n)
		Prog.xp(s, n)
	elif s.human and net: net.gain(s, why, n)
func note(s: Soldier, why: String, n: int) -> void: pay(s, n, why)
func fallen(s: Soldier, from: Soldier, head: bool, kind: String) -> void:
	s.wait_t = rules.wait_for(s)
	for h: Soldier in s.helpers:
		if is_instance_valid(h) and h != from and h != s and h.side != s.side and s.helpers[h] > 25:
			h.assists += 1
			pay(h, 50, "Assist")
	if from and from != s and from.side != s.side:
		from.kills += 1
		from.streak += 1
		pay(from, 300 if s.hero != "" else 100, "%s defeated" % s.name_ if s.hero == "" else "%s defeated" % Data.HEROES[s.hero].n)
		if head: pay(from, 25, "Head shot")
		if from.streak in [5, 10, 15]: pay(from, 100, "%d in a row" % from.streak)
		if from.card("hunter"): from.hp = minf(from.hpmax, from.hp + 25)
		if from == me: Prog.killed(s, head)
		if from.hero != "" and randf() < 0.35: shout(from)
	if hud: hud.feed(from, s, kind, head)
	if s.lod < 3: snd.at("fall", s.global_position, -6, randf_range(0.85, 1.15))
	rules.fallen(s, from)
	if net and net.host: net.saw("k", [s.id, from.id if from else 0, kind, head, s.velocity])
	if s == me: pilot.died(from)
func wrecked(v: Vehicle, by: Soldier) -> void:
	if by and by.side != v.side:
		pay(by, 250 if v.k != "ship" else 1500, "%s destroyed" % v.d.n)
		if by == me:
			G.prog.vkills += 1
			if G.prog.vkills >= 10: Prog.earn("veh10")
	for q: Array in pads:
		if q[0] == v:
			q[0] = null
			q[5] = 40.0
	rules.wrecked(v, by)
	if v.k != "ship":
		later(14.0, 0.0, func(_d: float, _s: Dictionary) -> void:
			if is_instance_valid(v):
				vehs.erase(v)
				v.queue_free())
	if net and net.host: net.saw("w", [v.id])
func prop_gone(p: Prop, by: Node) -> void:
	if p.kind in ["gen", "core"]: pay(by as Soldier, 300, "Generator destroyed")
	rules.prop_gone(p)
	if net and net.host: net.saw("p", [map.props.find(p)])
func goal(s: Soldier) -> String:
	if order > 0 and me and s != me and s.side == me.side and s.squad == me.squad and fields.has(order_k): return order_k
	return rules.goal(s)
func command() -> void:  # the wish of the player for the own squad
	if map.flying or me == null or me.dead: return
	if net and not net.host:
		hud.news("Only the host can give orders", me.side)
		return
	order = (order + 1) % 3
	if order == 1:
		var bd := -1.0
		for k: String in places:
			if not k.begins_with("p"): continue
			var d := cam.global_basis.z.dot((cam.global_position - places[k]).normalized())
			if d > bd:
				bd = d
				order_k = k
		hud.news("Squad: take post %s" % Rules.LET[int(order_k.substr(1))], me.side)
	elif order == 2:
		order_k = "me"
		order_t = 0.0
		hud.news("Squad: stay with me", me.side)
	else: hud.news("Squad: fight as you like", me.side)
	for m in men: if m.brain: m.brain.goal_t = 0.0
func _order(dt: float) -> void:
	order_t -= dt
	if order_job >= 0:
		if not WorkerThreadPool.is_task_completed(order_job): return
		WorkerThreadPool.wait_for_task_completion(order_job)
		order_job = -1
		if order_out[0] != null: fields["me"] = order_out[0]
	if order != 2 or order_t > 0 or me == null or me.dead or map.flying: return
	order_t = 1.5
	places["me"] = me.global_position
	spots["me"] = [] as Array[Vector3]
	var c := map.nearest(map.cell(me.global_position))
	var mp := map
	var out := [null]
	order_out = out
	order_job = WorkerThreadPool.add_task(func() -> void: out[0] = mp.flow_from([c]))
func place(g: String) -> Vector3: return places.get(g, Vector3.ZERO)
func enemy_side(s: int) -> Vector3: return map.bases[rules.home(1 - s)]
func cover(p: Vector3, threat: Vector3, mid: Vector3, _r: float) -> Vector3:
	var l: Array[Vector3] = []
	for k: String in places: if places[k] == mid: l = spots[k]
	var best := Vector3.INF
	var bs := INF
	for i in 6:
		var q: Vector3 = l.pick_random() if l.size() > 0 and i < 4 else map.mid(map.nearest(map.cell(mid + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))))
		var k := q.distance_to(p) + randf() * 8.0
		if i < 4 and not clear(q + Vector3.UP * 0.9, threat + Vector3.UP): k -= 14.0
		for m in men: if m.side >= 0 and not m.dead and m.global_position.distance_squared_to(q) < 2.0: k += 20.0
		if k < bs:
			bs = k
			best = q
	return best
func finish(side: int) -> void:
	if over_t > 0: return
	won = side
	over_t = 0.01
	Engine.time_scale = 0.35 if not G.testing() else 1.0
	get_tree().create_timer(1.6, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	snd.music("win" if side == my_side else "lose")
	Prog.finished(self)
	if hud: hud.finished()
	if net and net.host: net.saw("o", [side])
func _exit_tree() -> void:
	if order_job >= 0: WorkerThreadPool.wait_for_task_completion(order_job)
	Engine.time_scale = 1.0
	if G.b == self: G.b = null
