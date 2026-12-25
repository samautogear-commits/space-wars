class_name Brain extends RefCounted
# How a computer fighter thinks: where to go, whom to shoot, when to hide, what power to use.  It only presses the same buttons as a person.
var s: Soldier
var foe: Soldier
var fveh: Vehicle
var think := randf() * 0.4
var goal := ""        # which net of steps it follows
var goal_t := 0.0
var spot := Vector3.INF
var spot_t := 0.0
var see := false
var see_t := 0.0      # how long it has seen the enemy
var lost_t := 0.0
var last := Vector3.ZERO
var strafe := 1.0
var strafe_t := 0.0
var fire_on := 0.0
var fire_off := 0.0
var skill := 0.6
var err := Vector2.ZERO
var scared := 0.0
var pwr_t := 3.0
var stuck := 0.0
var lp := Vector3.ZERO
var block_t := 0.0
var orbit := randf() * TAU
var evade := 0.0
var tgt: Node3D
var gen: Prop
func _init(who: Soldier) -> void:
	s = who
	skill = randf_range(0.35, 0.85)
func fresh() -> void:
	foe = null
	fveh = null
	goal = ""
	spot = Vector3.INF
	see = false
	see_t = 0.0
	stuck = 0.0
	tgt = null
func hit_by(from: Soldier) -> void:
	scared = minf(scared + 0.35, 1.5)
	evade = 1.6
	if from and not from.dead and from.side != s.side and (foe == null or not see): foe = from
	if s.blade(): block_t = randf_range(0.4, 1.1)
func tick(dt: float) -> void:
	think -= dt
	scared = maxf(0.0, scared - dt * 0.25)
	block_t -= dt
	evade -= dt
	pwr_t -= dt
	goal_t -= dt
	spot_t -= dt
	if s.veh:
		_drive(dt)
		return
	if think <= 0:
		think = randf_range(0.28, 0.45) * (1.0 if s.lod < 3 else 1.6)
		_look()
		if goal_t <= 0:
			goal = G.b.goal(s)
			goal_t = randf_range(5, 10)
	var p := s.global_position
	var b := 0
	var dir := Vector3.ZERO
	var m := G.b.map
	var far := true
	if goal != "" and G.b.fields.has(goal):
		var f: PackedFloat32Array = G.b.fields[goal]
		far = f[m.cell(p)] > 5.0
		if far: dir = m.down(f, p)
		elif spot == Vector3.INF or spot_t <= 0 or p.distance_to(spot) < 1.2 and randf() < dt * 0.4:
			spot = G.b.cover(p, last if see_t > 0 else G.b.enemy_side(s.side), G.b.place(goal), 11.0)
			spot_t = randf_range(4, 9)
		if not far and spot != Vector3.INF and p.distance_to(spot) > 1.0: dir = _to(p, spot)
	var face := s.yaw
	var pit := 0.0
	var fighting := foe != null and not foe.dead or fveh != null and not fveh.dead
	if fighting:
		var at := _aim_at()
		var d := at - s.eye()
		var ds := d.length()
		var k: float = maxf(0.06, 1.0 - see_t * (0.7 + skill)) * (2.6 - skill * 2.0) * [1.6, 1.15, 0.8, 0.5][clampi(G.cfg.diff, 0, 3)]
		err = err.lerp(Vector2(randfn(0, 1), randfn(0, 1)) * k * 0.055, 1.0 - exp(-dt * 3.0))
		face = atan2(-d.x, -d.z) + err.x
		pit = atan2(d.y, Vector2(d.x, d.z).length()) + err.y * 0.6
		if s.blade():
			if see or ds < 22: # straight at them
				if ds > 2.3: dir = _to(p, at)
				else: dir = Vector3.ZERO
				if ds > 7 and s.stam > 0.4: b |= Soldier.SPRINT
				if block_t > 0 and ds > 3.2 or block_t > 0 and foe and foe.swing != "" and not foe.swing_hit: b |= Soldier.AIM
				elif ds < 3.4 and s.stam > 0.12: b |= Soldier.FIRE
				if foe and foe.blade() and foe.swing != "" and not foe.swing_hit and randf() < dt * 9.0 * skill: block_t = 0.35
		elif see:
			strafe_t -= dt
			if strafe_t <= 0:
				strafe_t = randf_range(0.6, 2.0)
				strafe = [-1.0, 1.0, 0.0].pick_random()
				if scared > 0.6 and randf() < 0.3: b |= Soldier.ROLL
			var best := 24.0 if s.cls != "specialist" or s.hero != "" else 48.0
			if s.gun == "breaker" or s.gun == "tempest": best = 12.0
			var fl := Vector3(d.x, 0, d.z).normalized()
			var side := fl.cross(Vector3.UP) * strafe
			var push := 0.55 if ds > best else -0.4 if ds < best * 0.35 else 0.0
			if s.hp < s.hpmax * 0.35 and scared > 0.4: push = -0.8
			dir = dir * (0.75 if far else 0.4) + side * 0.6 + fl * push
			if not s.g().is_empty() and s.g().d0 * s.g().rate > 0 and ds < 85:
				b |= Soldier.AIM
				fire_on -= dt
				if fire_on < -fire_off:
					fire_on = randf_range(0.35, 1.1)
					fire_off = randf_range(0.25, 0.9) * (1.35 - skill)
				if fire_on > 0 and see_t > 0.25 and absf(wrapf(face - s.yaw, -PI, PI)) < 0.12: b |= Soldier.FIRE
				if s.heat > 0.85: fire_on = minf(fire_on, 0.0)
			elif s.gun == "orb" and ds < 60: b |= Soldier.FIRE
			if strafe == 0.0 and ds > 20 and s.hero == "": b |= Soldier.CROUCH
		if pwr_t <= 0: b |= _powers(ds)
	elif gen and not gen.gone and not s.blade():
		var d := gen.global_position + Vector3.UP * 2.2 - s.eye()
		face = atan2(-d.x, -d.z)
		pit = atan2(d.y, Vector2(d.x, d.z).length())
		if G.b.clear(s.eye(), s.eye() + d.normalized() * maxf(0.5, d.length() - 3.0)):
			dir = Vector3.ZERO
			fire_on -= dt
			if fire_on < -0.7: fire_on = 1.2
			if fire_on > 0: b |= Soldier.FIRE | Soldier.AIM
	else:
		if dir.length() > 0.1:
			face = atan2(-dir.x, -dir.z)
			if far and s.lod < 4: b |= Soldier.SPRINT
		elif spot != Vector3.INF: face += sin(s.dead_t + goal_t * 0.6) * dt * 0.8
		see_t = 0.0
	# do not stand in each other
	if s.lod < 3 or think > 0.3:
		for o: Soldier in G.b.near_pals(s): 
			var q := p - o.global_position
			q.y = 0
			var l := q.length()
			if l < 1.5 and l > 0.01: dir += q / l * (1.5 - l) * 0.9
	# grenades are to be run away from
	for x: Vector3 in G.b.danger: if x.distance_to(p) < 5.5: dir = (p - x).normalized() * 1.5
	if s.hero != "" and Data.HEROES[s.hero].get("jet", false) and fighting and s.fuel > 0.3 + 0.3 * sin(s.dead_t + orbit): b |= Soldier.JUMP if not s.floor_ or randf() < dt else 0
	stuck = stuck + dt if dir.length() > 0.3 and p.distance_to(lp) < dt * 0.6 and s.roll_t <= 0 else maxf(0.0, stuck - dt * 2)
	lp = p
	if stuck > 1.2:
		spot = Vector3.INF
		stuck = 0.0
		if m.walk[m.cell(p)] != 1: s.global_position = m.mid(m.nearest(m.cell(p)))
		else: goal_t = 0.0
	s.yaw = lerp_angle(s.yaw, face, 1.0 - exp(-dt * (7.0 + 6.0 * skill)))
	s.pitch = lerpf(s.pitch, clampf(pit, -1.2, 1.2), 1.0 - exp(-dt * 10.0))
	var l := Basis(Vector3.UP, -s.yaw) * dir.limit_length(1.0)
	s.mv = Vector2(l.x, -l.z)
	s.btn = b
	s.look_p = Vector3.INF
func _to(p: Vector3, q: Vector3) -> Vector3:
	var v := q - p
	v.y = 0
	v = v.normalized()
	var m := G.b.map
	if m.open_(p + v * 2.2): return v
	for a: float in [0.7, -0.7, 1.4, -1.4]:
		var w := v.rotated(Vector3.UP, a)
		if m.open_(p + w * 2.2): return w
	return v
func _aim_at() -> Vector3:
	if fveh and not fveh.dead and (foe == null or foe.veh): return fveh.global_position + Vector3.UP * fveh.EYE[fveh.kind].y * 0.7 + fveh.velocity * (fveh.global_position.distance_to(s.global_position) / 210.0)
	var a := foe.mid() + Vector3.UP * (0.45 if skill > 0.7 and s.cls == "specialist" else 0.1)
	if see: last = a
	else: a = last
	var g := s.g()
	return a + foe.velocity * (a.distance_to(s.global_position) / float(g.get("v", 95.0))) * skill if see else a
func _look() -> void:
	var p := s.eye()
	var b := G.b
	var best: Soldier = null
	var bv: Vehicle = null
	var bs := INF
	var list := []
	for m: Soldier in b.men:
		if m.dead or m.side == s.side or m.veh: continue
		var d := m.global_position.distance_to(p)
		if d > (75.0 if s.cls != "specialist" else 110.0): continue
		if m.hidden_() and d > 5: continue
		var k := d * (0.6 if m == foe else 1.0) * (0.75 if m.by == s and m.by_t < 5 else 1.0)
		var f := s.fwd().dot((m.global_position - p).normalized())
		if f < 0.1 and d > 9 and m != foe: k *= 2.2
		list.append([k, m])
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(3, list.size()):
		if b.clear(p, list[i][1].mid() + Vector3.UP * 0.35):
			best = list[i][1]
			bs = list[i][0]
			break
	if not s.blade():
		for v: Vehicle in b.vehs:
			if v.dead or v.side == s.side or v.man == null or v.k == "ship": continue
			var d := v.global_position.distance_to(p)
			if d < bs * (0.7 if s.cls != "heavy" else 1.4) and d < 100 and b.clear(p, v.global_position + Vector3.UP * v.EYE[v.kind].y * 0.7):
				bv = v
				bs = d
	if bv:
		fveh = bv
		foe = bv.man
		see = true
	elif best:
		if best != foe: see_t = 0.0
		foe = best
		fveh = null
		see = true
	else: see = false
	gen = G.b.rules.shoot_gen(s) if not see else null
	if see:
		see_t += 0.36
		lost_t = 0.0
	else:
		lost_t += 0.36
		if lost_t > 4.0:
			foe = null
			fveh = null
func _powers(ds: float) -> int:
	pwr_t = randf_range(1.2, 3.5)
	var hot_ := Powers.foes(s, s.global_position, 12.0).size()
	if s.hero != "" and s.ult >= 1.0 and (hot_ >= 2 or ds < 14) and see: return Soldier.ULT
	for i in 3:
		if s.cd[i] > 0: continue
		var ok := false
		match s.ab[i]:
			"frag", "impact", "flash": ok = see and ds > 7 and ds < 30 and (randf() < 0.35 or fveh != null)
			"dart", "scan": ok = randf() < 0.2
			"scatter", "flame": ok = see and ds < 12
			"bulwark", "wall", "dome": ok = scared > 0.6 and ds < 40
			"overdrive", "focus": ok = see and ds < 50
			"rally", "aura": ok = Powers.pals(s, 14.0).size() >= 3
			"turret", "trap": ok = randf() < 0.3
			"push", "slam", "whirl": ok = see and ds < 8
			"pull", "stasis", "drain": ok = see and ds < 11
			"dash", "charge": ok = see and ds > 4 and ds < 12
			"hurl", "fan", "arc", "orbs", "rockets", "beam", "mark": ok = see and ds < 40
			"strike": ok = see and ds > 14 and ds < 80
			"heal": ok = s.hp < s.hpmax * 0.5
			"cloak": ok = scared > 0.5
			"jet", "bombs": ok = randf() < 0.25
		if ok: return [Soldier.AB1, Soldier.AB2, Soldier.AB3][i]
	return 0
# ---------------------------------------------------------------- at the wheel
func _drive(dt: float) -> void:
	var v := s.veh
	if v.k == "fly":
		_pilot(dt, v)
		return
	if think <= 0:
		think = randf_range(0.4, 0.7)
		if goal_t <= 0:
			goal = G.b.goal(s)
			goal_t = randf_range(8, 16)
		_look_far(v, 130.0)
	var p := v.global_position
	var b := 0
	var dir := Vector3.ZERO
	if G.b.fields.has(goal):
		var f: PackedFloat32Array = G.b.fields[goal]
		if f[G.b.map.cell(p)] > (11.0 if v.k != "walk4" else 26.0): dir = G.b.map.down(f, p)
	stuck = stuck + dt if dir.length() > 0.3 and v.speed < 0.6 else maxf(0.0, stuck - dt)
	if stuck > 1.5: dir = Vector3(sin(orbit + goal_t), 0, cos(orbit + goal_t))
	if stuck > 4.0: stuck = 0.0
	var yw := s.yaw
	var pt := 0.0
	if tgt and is_instance_valid(tgt) and see:
		var gp: Vector3 = v.guns_.global_position
		var at: Vector3 = tgt.global_position + Vector3.UP * (0.8 if tgt is Soldier else 2.0) + Fx.rv(0.9 - skill * 0.6)
		s.look_p = at
		var d := at - gp
		yw = atan2(-d.x, -d.z)
		pt = atan2(d.y, Vector2(d.x, d.z).length())
		fire_on -= dt
		if fire_on < -1.0: fire_on = randf_range(1.0, 2.2)
		if fire_on > 0: b |= Soldier.FIRE
		if pwr_t <= 0:
			pwr_t = randf_range(6, 14)
			b |= Soldier.AB1
	else:
		s.look_p = Vector3.INF
		if dir.length() > 0.1: yw = atan2(-dir.x, -dir.z)
	if v.hp < v.hpmax * 0.4 and s.cd[1] <= 0: b |= Soldier.AB2
	s.yaw = rotate_toward(s.yaw, yw, dt * 1.6)
	s.pitch = lerpf(s.pitch, pt, dt * 4.0)
	var l := Basis(Vector3.UP, -v.yaw) * dir
	s.mv = Vector2(l.x, -l.z).limit_length(1.0)
	if dir.length() > 0.1 and not see: v.yaw = rotate_toward(v.yaw, atan2(-dir.x, -dir.z), dt * 0.5)
	s.btn = b
func _look_far(v: Vehicle, r: float) -> void:
	tgt = null
	see = false
	var bs := r
	var e := v.eye()
	for o: Vehicle in G.b.vehs:
		if o.dead or o.side == v.side or o.man == null: continue
		var d := o.global_position.distance_to(e) * 0.6
		if d < bs and G.b.clear(e, o.global_position + Vector3.UP * o.EYE[o.kind].y * 0.7):
			bs = d
			tgt = o
	var n := 0
	for m: Soldier in G.b.men:
		if m.dead or m.side == v.side or m.veh or m.hidden_(): continue
		var d := m.global_position.distance_to(e)
		if d < bs and n < 6:
			n += 1
			if G.b.clear(e, m.mid()):
				bs = d
				tgt = m
	see = tgt != null
func _pilot(dt: float, v: Vehicle) -> void:
	var p := v.global_position
	if think <= 0:
		think = randf_range(0.8, 1.6)
		tgt = null
		var bs := 600.0
		for o: Vehicle in G.b.vehs:
			if o.dead or o.side == v.side or o.man == null and o.k != "ship": continue
			var d := o.global_position.distance_to(p)
			var f := (-v.global_basis.z).dot((o.global_position - p).normalized())
			var k := d * (1.6 - f)
			if o.k == "ship": k *= 0.35 if v.kind == "bomber" else 0.9
			elif o.k != "fly": k *= 0.9
			if k < bs:
				bs = k
				tgt = o
		if tgt == null and not G.b.map.flying:
			for m: Soldier in G.b.men: if not m.dead and m.side != v.side and m.veh == null and randf() < 0.1: tgt = m
	var b := 0
	var want := -v.global_basis.z
	if tgt and is_instance_valid(tgt):
		var at := tgt.global_position
		var tv := tgt as Vehicle
		if tv and tv.k == "ship":
			at = tv.global_transform * Vector3(sin(orbit) * 14, 12, cos(orbit * 2) * 60)
			for q: Prop in tv.parts: if not q.gone: at = q.global_position
		var d := at.distance_to(p)
		var vel: Vector3 = tgt.get("velocity")
		at += vel * d / 520.0
		want = (at - p).normalized()
		var close := 170.0 if tv and tv.k == "ship" else 45.0
		if d < close: orbit += dt * 2.0
		if d < close or evade > 0 and v.kind != "bomber": want = (want.cross(Vector3.UP) * (1.0 if sin(orbit * 7) > 0 else -1.0) + Vector3(0, 0.35 * sin(orbit * 3), 0) - want * 0.3).normalized()
		elif (-v.global_basis.z).dot(want) > 0.985 and d < 380:
			b |= Soldier.FIRE
			s.look_p = at + Fx.rv(d * 0.012 * (1.4 - skill))
			if pwr_t <= 0:
				pwr_t = randf_range(7, 13)
				b |= Soldier.AB1
		if evade > 1.2 and randf() < dt: b |= Soldier.ROLL
		if d > 350: b |= Soldier.SPRINT
	else:
		orbit += dt * 0.15
		want = (Vector3(sin(orbit) * 160, 65 if not G.b.map.flying else 0, cos(orbit) * 160) - p).normalized()
	if not G.b.map.flying:  # not into the ground
		var gy := G.b.map.gy(p.x + v.velocity.x, p.z + v.velocity.z)
		if p.y - gy < 26: want.y = maxf(want.y, 0.35)
		if p.y > 130: want.y = minf(want.y, -0.15)
	if think > 0.5 or evade > 0:  # look ahead
		var h := G.b.ray(p, p + v.velocity * 1.3, 1)
		if not h.is_empty(): want = (want + (h.normal as Vector3) * 2.0).normalized()
	if not b & Soldier.FIRE: s.look_p = Vector3.INF
	s.yaw = atan2(-want.x, -want.z)
	s.pitch = asin(clampf(want.y, -0.95, 0.95))
	s.mv = Vector2(0, 0.8)
	if v.hp < v.hpmax * 0.4 and s.cd[1] <= 0: b |= Soldier.AB2
	s.btn = b
