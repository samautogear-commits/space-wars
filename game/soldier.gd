class_name Soldier extends CharacterBody3D
# One fighter: soldier or champion, moved by the player, by the computer or by somebody on the net. All of them follow the same rules.
enum {FIRE = 1, AIM = 2, JUMP = 4, SPRINT = 8, CROUCH = 16, ROLL = 32, MELEE = 64, AB1 = 128, AB2 = 256, AB3 = 512, ULT = 1024, USE = 2048, COOL = 4096, EMOTE = 8192}
const BLADES := ["blade", "staff", "twinblade"]
var id := 0
var side := 0
var cls := "assault"
var hero := ""
var name_ := "Soldier"
var human := false     # moved by hand, here or far away
var peer := 0          # who on the net
var brain: Brain
var squad := 0
var rig: Rig
var veh: Vehicle
# the wishes of whoever moves it
var mv := Vector2.ZERO # x to the right, y forward
var yaw := 0.0
var pitch := 0.0
var btn := 0
var was := 0
var look_p := Vector3.INF  # the place under the crosshair
# condition
var hp := 100.0
var hpmax := 100.0
var extra := 0.0
var sp := 5.0
var S := 1.0
var dead := true
var dead_t := 0.0
var wait_t := 0.0
var st := {}           # states that last for some time
var hurt_t := 99.0
var stam := 1.0
var fuel := 1.0
var by: Soldier
var by_t := 0.0
var helpers := {}
# weapon
var gun := "lancer"
var mods: Array = []
var cards: Array = []
var heat := 0.0
var hot := 0.0
var fire_t := 0.0
var spin := 0.0
var bloom := 0.0
var burst := 0
var left := false
# powers
var ab: Array = ["", "", ""]
var cd := [0.0, 0.0, 0.0]
var cdm := [1.0, 1.0, 1.0]
var ult := 0.0
var combo := 0
var swing := ""
var swing_t := 0.0
var swing_hit := false
var block_t := 0.0
var roll_t := 0.0
var roll_d := Vector3.ZERO
var roll_cd := 0.0
var emote := -1.0
# tally
var bp := 0
var score := 0
var kills := 0
var deaths := 0
var assists := 0
var streak := 0
var post_n := 0
var floor_ := true
var step_t := 0.0
var lod := 0
var acc := 0.0
var skip := 0
var col: CollisionShape3D
var puppet := false
var gear := {}          # what somebody on the net has chosen
var skin_ := ""
var np := Vector3.ZERO # where the net says this fighter is
var nv := Vector3.ZERO
var flash := 0.0
var in_sight := 0.0    # seconds it stays marked for the enemy
var nb: Array[Soldier] = []
var held := 0.0
var fall_v := 0.0
func _init() -> void:
	col = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = 1.82
	col.shape = c
	col.position.y = 0.91
	add_child(col)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.45
	set_meta("man", self)
func blade() -> bool: return gun in BLADES
func g() -> Dictionary: return Data.GUNS.get(gun, {})
func has(k: String) -> bool: return st.has(k)
func card(k: String) -> bool: return k in cards
func eye() -> Vector3: return global_position + Vector3(0, (1.62 - (0.42 if btn & CROUCH and not dead else 0.0)) * S, 0)
func mid() -> Vector3: return global_position + Vector3(0, 1.1 * S, 0)
func fwd() -> Vector3: return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3.FORWARD
func blocking() -> bool: return blade() and btn & AIM != 0 and stam > 0.03 and swing == "" and not has("stun") and not has("stasis")
func hidden_() -> bool: return has("cloak")
func spawn(what: String, p: Vector3, face: float) -> void:  # what: a class or a hero
	if rig:
		rig.queue_free()
		rig = null
	if veh: veh.leave(self)
	hero = what if Data.HEROES.has(what) else ""
	var tag := ""
	if hero == "":
		cls = what
		var c: Dictionary = Data.CLASSES[cls]
		var ld: Dictionary = gear if not gear.is_empty() else G.prog.load.get(cls, {}) if human and peer == G.b.my_peer else {}
		hpmax = c.hp
		sp = c.sp
		ab = c.ab.duplicate()
		gun = ld.get("gun", _any_gun(cls))
		mods = ld.get("mods", [])
		cards = ld.get("cards", [])
		tag = ld.get("skin", "")
	else:
		var h: Dictionary = Data.HEROES[hero]
		hpmax = h.hp
		sp = h.sp
		ab = h.ab.duplicate()
		gun = h.wp
		mods = []
		cards = gear.get("cards", []) if not gear.is_empty() else G.prog.load.get(hero, {}).get("cards", []) if human and peer == G.b.my_peer else []
	if card("vital"): hpmax *= 1.15
	if card("swift"): sp *= 1.08
	hp = hpmax
	extra = 0.0
	st = {"invul": 1.6}
	heat = 0.0
	hot = 0.0
	stam = 1.0
	fuel = 1.0
	cd = [0.0, 0.0, 0.0]
	ult = 0.0 if hero == "" else 0.25
	swing = ""
	roll_t = 0.0
	dead = false
	dead_t = 0.0
	streak = 0
	helpers.clear()
	by = null
	emote = -1.0
	velocity = Vector3.ZERO
	global_position = p
	np = p
	yaw = face
	pitch = 0.0
	btn = 0
	was = 0
	rig = Rig.new()
	add_child(rig)
	var l := {"side": side, "cls": cls, "hero": hero}
	skin_ = "" if hero != "" else str(gear.get("skin", "")) if not gear.is_empty() else str(G.prog.skin.get(cls, "")) if human and peer == G.b.my_peer else ""
	if skin_ != "": l["skin"] = skin_
	rig.build(l)
	var o := Kit.outfit(gun, side, hero)
	rig.arm(o[0], o[1])
	S = rig.S
	rig.rotation.y = yaw
	collision_layer = 2 if side == 0 else 4
	collision_mask = 1 | 8
	col.disabled = false
	visible = true
	if brain: brain.fresh()
	if G.b.net and G.b.net.host: G.b.net.saw("s", G.b.net._birth(self))
func _any_gun(c: String) -> String:
	if human: return {"assault": "lancer", "heavy": "anvil", "officer": "argent", "specialist": "longwatch"}[c]
	var a := []
	for k: String in Data.GUNS: if Data.GUNS[k].get("cls", "") == c: a.append(k)
	return a[0] if randf() < 0.5 else a.pick_random()
# ---------------------------------------------------------------- every frame
func tick(dt: float) -> void:
	for k: String in st.keys():
		st[k] -= dt
		if st[k] <= 0: st.erase(k)
	hurt_t += dt
	by_t += dt
	in_sight = maxf(0.0, in_sight - dt)
	if dead:
		dead_t += dt
		if rig and dead_t < 7.0:
			rig.tick(dt)
			if dead_t > 6.0: visible = false
		return
	if puppet:
		_puppet(dt)
		return
	if veh:
		global_position = veh.seat()
		rig.visible = veh.kind == "speeder"
		if rig.visible:
			rig.seat = true
			rig.global_transform = Transform3D(veh.global_basis.orthonormalized(), veh.seat())
			rig.vel = Vector3.ZERO
			_anim(dt)
		if btn & USE and not was & USE and veh and not (G.b.net and not G.b.net.host): veh.leave(self)
		was = btn
		return
	for i in 3: cd[i] = maxf(0.0, cd[i] - dt * (1.25 if card("ready") else 1.0))
	if hero != "": ult = minf(1.0, ult + dt / 95.0)
	var frozen := has("stun") or has("stasis")
	if has("burn"):
		hurt(9.0 * dt, by, Vector3.ZERO, false, "fire")
		if dead: return
		if randf() < dt * 14: G.b.fx.put("fire", mid() + Fx.rv(0.3), Vector3.UP, 0.4, Color(1, 0.5, 0.15))
	if hurt_t > (4.5 if card("mend") else 6.5) and hp < hpmax * (1.0 if hero == "" else 0.6): hp = minf(hpmax, hp + dt * (32.0 if hero == "" else 22.0))
	if extra > 0: extra = maxf(0, extra - dt * 3.0)
	var new := btn & ~was
	_move(dt, frozen, new)
	if dead: return
	stam = minf(1.0, stam + dt * (0.10 if btn & AIM or swing != "" else 0.32))
	block_t = block_t + dt if blocking() else 0.0
	if not frozen:
		if new & EMOTE and floor_ and mv.length() < 0.1: emote = 2.4
		if new & AB1: power(0)
		if new & AB2: power(1)
		if new & AB3: power(2)
		if new & ULT and hero != "" and ult >= 1.0:
			ult = 0.0
			Powers.use(self, Data.HEROES[hero].ult)
			G.b.shout(self)
		if blade(): _strike(dt, new)
		else: _shoot(dt, new)
		if new & MELEE and swing == "" and not blade(): _swing("bash", 0.55)
	if swing != "" and not blade(): _strike(dt, 0)
	if new & USE and not (G.b.net and not G.b.net.host): G.b.use(self)
	was = btn
	_anim(dt)
func _move(dt: float, frozen: bool, new: int) -> void:
	var w := mv.limit_length(1.0)
	if frozen: w = Vector2.ZERO
	if w.length() > 0.1 or new & (FIRE | AIM | JUMP): emote = -1.0
	emote -= dt
	var sprint := btn & SPRINT and w.y > 0.3 and not btn & (AIM | FIRE | CROUCH) and swing == "" and not frozen
	var k := 1.0
	if sprint: k = 1.55
	elif btn & CROUCH: k = 0.5
	elif btn & AIM: k = 0.62 if not blade() else 0.5
	if has("overdrive") and hero == "": k *= 0.75
	if has("slow"): k *= 0.55
	if swing != "" and blade(): k *= 0.85
	var dir := Basis(Vector3.UP, yaw) * Vector3(w.x, 0, -w.y)
	var want := dir * sp * k * (1.0 if w.y > -0.2 else 0.85)
	roll_cd -= dt
	if new & ROLL and roll_cd <= 0 and stam > 0.25 and not frozen and floor_:
		roll_t = 0.62
		roll_cd = 0.95
		stam -= 0.28
		roll_d = dir.normalized() if dir.length() > 0.1 else Basis(Vector3.UP, yaw) * Vector3.FORWARD
		G.b.snd.at("roll", global_position, -8)
	if roll_t > 0:
		roll_t -= dt
		want = roll_d * sp * 1.75
	if has("dash"): want = roll_d * 24.0
	var h := Vector3(velocity.x, 0, velocity.z)
	h = h.lerp(want, 1.0 - exp(-dt * (11.0 if floor_ else 2.2 if not has("dash") else 20.0)))
	velocity.x = h.x
	velocity.z = h.z
	var jets: bool = hero != "" and Data.HEROES[hero].get("jet", false)
	if new & JUMP and floor_ and not frozen and roll_t <= 0:
		velocity.y = 6.8 if hero == "" else 8.4
		floor_ = false
		G.b.snd.at("jump", global_position, -12)
	elif jets and btn & JUMP and fuel > 0.02 and not floor_ and not frozen and velocity.y < 7.0:
		velocity.y += 34.0 * dt
		fuel -= dt * 0.42
		if lod < 3:
			for s: float in [-0.12, 0.12]: G.b.fx.put("fire", global_position + Basis(Vector3.UP, yaw) * Vector3(s, 1.15 * S, 0.25), Vector3(0, -5, 0) + Fx.rv(0.5), 0.35, Color(0.4, 0.7, 1.0) if side == 0 else Color(1, 0.5, 0.2))
	if floor_: fuel = minf(1.0, fuel + dt * 0.45)
	if has("lift"): velocity.y = lerpf(velocity.y, 2.2, dt * 6)
	elif not floor_: velocity.y = maxf(velocity.y - 19.0 * dt, -45.0)
	var before := velocity.y
	var air := not floor_
	if human or has("dash") or has("thrown"): _slide(dt)
	else: _step(dt)
	if floor_ and air and before < -4.0:
		rig.land = clampf(-before / 14.0, 0, 1)
		G.b.snd.at("land", global_position, -10)
		if before < -17.0 and not jets and hero == "": hurt((-before - 16.0) * 13.0, null, Vector3.DOWN, false, "fall")
	if global_position.y < -22.0 or G.b.map.id == "lava" and global_position.y < -0.35: hurt(9999.0, by if by_t < 8 else null, Vector3.DOWN, false, "fall")
	var v2 := Vector2(velocity.x, velocity.z).length()
	step_t += v2 * dt
	if floor_ and step_t > 2.0 and lod < 2:
		step_t = 0.0
		G.b.snd.at(G.b.step_sound(), global_position, -17.0 if not btn & CROUCH else -26.0)
func _slide(dt: float) -> void:  # people: the full truth of the physics
	var hz := velocity
	var p0 := global_position
	move_and_slide()  # inside _process this uses the time of the frame
	floor_ = is_on_floor()
	if is_on_wall() and floor_ and Vector2(hz.x, hz.z).length() > 1.0:  # small steps are climbed
		var d := Vector3(hz.x, 0, hz.z).normalized() * 0.35
		var up := Transform3D(global_basis, global_position + Vector3(0, 0.55, 0))
		if not test_move(global_transform, Vector3(0, 0.55, 0)) and not test_move(up, d):
			global_position = up.origin + d * 0.5
			velocity.x = hz.x
			velocity.z = hz.z
			move_and_collide(Vector3(0, -0.55, 0))
			floor_ = true
	var h := G.b.ray(p0 + Vector3.UP * 0.9, global_position + Vector3.UP * 0.02, 1)  # nobody is pressed through the ground
	if not h.is_empty() and (h.normal as Vector3).y > 0.6 and h.position.y > global_position.y + 0.12:
		global_position.y = h.position.y + 0.03
		velocity.y = maxf(0.0, velocity.y)
		floor_ = true
	var b := G.b.map
	if not b.inside:
		var m := 150.0
		global_position.x = clampf(global_position.x, -m, m)
		global_position.z = clampf(global_position.z, -m, m)
func _step(dt: float) -> void:  # the computer: over the net of steps, much cheaper
	var m := G.b.map
	var p := global_position
	var n := p + Vector3(velocity.x, 0, velocity.z) * dt
	var c0 := m.cell(p)
	if m.cell(n) != c0 and m.walk[c0] == 1:
		if not _may(m, c0, n):
			if _may(m, c0, Vector3(n.x, 0, p.z)):
				n.z = p.z
				velocity.z *= 0.5
			elif _may(m, c0, Vector3(p.x, 0, n.z)):
				n.x = p.x
				velocity.x *= 0.5
			else:
				n.x = p.x
				n.z = p.z
	n.y = p.y + velocity.y * dt * (0.0 if floor_ else 1.0)
	skip += 1
	if lod < 2 or skip % 3 == 0 or not floor_:
		var q := PhysicsRayQueryParameters3D.create(Vector3(n.x, p.y + 1.25, n.z), Vector3(n.x, minf(n.y, p.y) - 0.6, n.z), 1)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): floor_ = false
		elif velocity.y <= 0.1 or floor_:
			if floor_: n.y = lerpf(p.y, h.position.y, 1.0 - exp(-dt * 18.0 * (1.0 if lod < 2 else 3.0)))
			elif n.y <= h.position.y + 0.05:
				n.y = h.position.y
				floor_ = true
				velocity.y = 0.0
	global_position = n
func _may(m: Map, c0: int, n: Vector3) -> bool:
	var c := m.cell(n)
	return m.walk[c] == 1 and m.hgt[c] - m.hgt[c0] < 1.6
# ---------------------------------------------------------------- weapons
func _shoot(dt: float, new: int) -> void:
	var d := g()
	if d.is_empty():
		_orb(dt)
		return
	fire_t -= dt
	bloom = maxf(0.0, bloom - dt * 3.0)
	if hot > 0:
		hot -= dt
		heat = clampf(hot / 2.0, 0, 1)
		if new & COOL and human:  # press again in the right moment and it is cold at once
			var u := 1.0 - hot / 2.0
			if u > 0.45 and u < 0.62:
				hot = 0.0
				heat = 0.0
				st["focus2"] = 3.0
				G.b.snd.at("cool", global_position, -4)
			else: hot += 0.5
		if hot <= 0: heat = 0.0
		return
	if btn & FIRE == 0 or fire_t < -0.25: heat = maxf(0.0, heat - dt * 0.36)
	if new & COOL and heat > 0.15:
		hot = 2.0 * maxf(heat, 0.4)
		G.b.snd.at("vent", global_position, -8)
		return
	var pull := btn & FIRE != 0 and roll_t <= 0 and swing == "" and not btn & SPRINT
	if btn & FIRE and roll_t <= 0 and swing == "": pull = true
	spin = move_toward(spin, 1.0 if pull or (btn & AIM and d.has("spin")) else 0.0, dt / float(d.get("spin", 0.01)))
	if d.has("burst"):
		if new & FIRE and burst == 0 and fire_t < -0.12: burst = 3
		pull = burst > 0
	if not pull or fire_t > 0 or spin < 0.95: return
	if fire_t < -0.05: fire_t = 0.0
	var fast := 1.35 if has("overdrive") else 1.0
	fire_t += 1.0 / (d.rate * fast)
	burst = maxi(0, burst - 1)
	var h: float = d.heat * (0.8 if "sleeve" in mods else 1.0) * (0.85 if card("cold") else 1.0)
	if not (has("overdrive") or has("focus") or has("focus2")): heat += h
	shot(d)
	if heat >= 1.0:
		hot = 2.0
		heat = 1.0
		G.b.snd.at("vent", global_position, -4)
func shot(d: Dictionary) -> void:
	left = not left if d.get("dual", false) else false
	var aimed := btn & AIM != 0
	var sprd: float = lerpf(d.hip, d.aim, 1.0 if aimed else 0.0) * (0.65 if "brace" in mods else 1.0) * (1.0 + bloom * 0.5) * (0.7 if btn & CROUCH else 1.0) + (1.2 if not floor_ else 0.0) + (4.0 if has("scatter") else 0.0)
	bloom = minf(1.0, bloom + 0.16)
	var m := muzzle()
	var dir := fwd()
	if look_p != Vector3.INF and look_p.distance_to(m) > 1.2: dir = (look_p - m).normalized()
	var mul := 1.25 if has("focus") or has("focus2") else 1.0
	for i in int(d.get("pel", 1)) + (4 if has("scatter") else 0):
		var e := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * deg_to_rad(sprd) * 0.45
		G.b.bolt(m, (dir + e).normalized() * d.v, self, d.d0 * mul, (d.d0 if "cell" in mods else d.d1) * mul, bolt_col(), 0.0, 1.35 if d.m in ["sniper", "rotary"] else 1.0)
	rig.kick = minf(1.6, rig.kick + (1.0 if d.rate < 5 else 0.5))
	if lod < 3: G.b.fx.flash(m, dir, bolt_col(), 1.0 if lod < 2 else 0.7)
	G.b.snd.at(d.snd, m, -3.0 if not human else -7.0, randf_range(0.95, 1.05) * (0.92 if side == 1 else 1.0))
	in_sight = maxf(in_sight, 1.5)
	if hidden_(): st.erase("cloak")
func bolt_col() -> Color: return G.BOLT[side] if hero == "" else Data.HEROES[hero].col
func muzzle() -> Vector3:
	if lod > 1 and not human: return global_position + Vector3(0, 1.38 * S - (0.4 if btn & CROUCH else 0.0), 0) + fwd() * 0.7
	if G.b.pilot and G.b.me == self and G.b.pilot.first: return G.b.pilot.muzzle()
	if left and rig.gun2: return rig.gun2.global_transform * (rig.gun2.get_meta("muzzle", Vector3(0, 0, -0.3)) as Vector3)
	return rig.muzzle()
func _orb(dt: float) -> void:  # those who bend energy throw it from their hands
	fire_t -= dt
	if btn & FIRE and fire_t <= 0 and stam > 0.08:
		fire_t = 0.24
		stam -= 0.055
		left = not left
		var m := muzzle()
		var dir := fwd()
		if look_p != Vector3.INF and look_p.distance_to(m) > 1.2: dir = (look_p - m).normalized()
		G.b.bolt(m, dir * 95.0, self, 38.0, 30.0, bolt_col(), 1.4, 2.0)
		rig.kick = 1.0
		G.b.fx.flash(m, dir, bolt_col(), 1.3)
		G.b.snd.at("orb", m, -4, randf_range(0.9, 1.1))
func _strike(dt: float, new: int) -> void:
	if swing != "":
		swing_t += dt
		if not swing_hit and swing_t > rig.act_len * 0.42:
			swing_hit = true
			_cut()
		if swing_t > rig.act_len * (0.78 if blade() else 1.0):
			swing = ""
			if blade() and btn & FIRE and stam > 0.08: _swing("cut%d" % combo, 0.50)
		return
	if new & FIRE and stam > 0.06 or btn & FIRE and stam > 0.3: _swing("cut%d" % combo, 0.50)
	elif new & MELEE and stam > 0.2: _swing("stab", 0.6)
func _swing(a: String, ln: float) -> void:
	if G.b.net and G.b.net.host: G.b.net.saw("x", [id, a, ln])
	swing = a
	swing_t = 0.0
	swing_hit = false
	rig.play(a, ln)
	combo = (combo + 1) % 3
	if blade():
		stam -= 0.075
		G.b.snd.at("swing", mid(), -5, randf_range(0.9, 1.15))
		if floor_: velocity += Basis(Vector3.UP, yaw) * Vector3.FORWARD * 4.0
	else: G.b.snd.at("swish", mid(), -10)
func _cut() -> void:
	var reach := 3.0 if blade() else 2.1
	var dmg := {"cut0": 115.0, "cut1": 115.0, "cut2": 145.0, "stab": 170.0, "bash": 70.0}[swing] as float
	var f := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var any := false
	for m: Soldier in G.b.men:
		if m.dead or m.side == side or m.veh: continue
		var d := m.global_position - global_position
		if absf(d.y) > 2.2: continue
		d.y = 0
		if d.length() > reach + 0.3 or d.length() > 0.9 and f.dot(d.normalized()) < (0.35 if blade() else 0.6): continue
		any = true
		if m.blocking() and m.facing(global_position):
			var p := m.mid() + (global_position - m.global_position).normalized() * 0.6 + Vector3.UP * 0.2
			for i in 16: G.b.fx.put("spark", p, Fx.rv(5), 0.07, Color(1, 0.9, 0.7))
			G.b.fx.light(p, Color(1, 0.9, 0.7), 5, 9, 0.2)
			G.b.snd.at("clash", p, 0, randf_range(0.9, 1.1))
			if m.block_t < 0.28:  # parried in the last moment
				st["stun"] = 0.9
				m.stam = minf(1.0, m.stam + 0.25)
				G.b.note(m, "Parry", 25)
				return
			m.stam -= 0.22 if blade() else 0.08
			m.velocity -= (global_position - m.global_position).normalized() * 3.0
			if m.stam <= 0: m.st["stun"] = 0.8
			continue
		m.hurt(dmg, self, f, false, "blade" if blade() else "fist")
		m.velocity += f * 3.0
		if blade():
			for i in 9: G.b.fx.put("spark", m.mid(), Fx.rv(4), 0.06, bolt_col())
			G.b.fx.light(m.mid(), bolt_col(), 3, 6, 0.15)
	for v: Vehicle in G.b.vehs:
		if not v.dead and v.side != side and v.global_position.distance_to(mid() + f * 1.5) < v.rad * 0.8 + 1.0:
			v.hurt(dmg * 0.9, self)
			any = true
	for p: Prop in G.b.map.props:
		if not p.gone and p.global_position.distance_to(global_position + f * 1.4) < maxf(p.size.x, 1.2): p.hurt(dmg if p.side != side else 0.0, self)
	if any: G.b.snd.at("cut" if blade() else "thud", mid(), -2, randf_range(0.9, 1.1))
func facing(p: Vector3) -> bool:
	var d := p - global_position
	d.y = 0
	return (Basis(Vector3.UP, yaw) * Vector3.FORWARD).dot(d.normalized()) > 0.25
func power(i: int) -> void:
	if cd[i] > 0 or ab[i] == "" or not Data.ABS.has(ab[i]): return
	if not Powers.use(self, ab[i]): return
	cd[i] = Data.ABS[ab[i]][1]
	cdm[i] = cd[i]
	if hero != "" and randf() < 0.3: G.b.shout(self)
# ---------------------------------------------------------------- pain
func hurt(d: float, from: Soldier, dir: Vector3, head := false, kind := "bolt") -> bool:
	if dead or puppet or G.b.over_t > 0 and kind != "fall" or G.b.net and not G.b.net.host: return false
	if has("invul") and kind != "fall": return false
	if veh and kind != "fall": return false
	if roll_t > 0.12 and kind in ["bolt", "blade"]: d *= 0.35
	if has("aura"): d *= 0.5
	if has("mark"): d *= 1.9
	if card("blast") and kind == "blast": d *= 0.65
	if from and from.brain and human: d *= [0.45, 0.72, 1.0, 1.35][clampi(G.cfg.diff, 0, 3)]
	if from and from != self:
		by = from
		by_t = 0.0
		helpers[from] = helpers.get(from, 0.0) + d
		if from.hero != "": from.ult = minf(1.0, from.ult + d / 2600.0)
		if hero != "": ult = minf(1.0, ult + d / 4200.0)
	if hidden_() and d > 5: st.erase("cloak")
	if extra > 0:
		var x := minf(extra, d)
		extra -= x
		d -= x
	hp -= d
	hurt_t = 0.0
	if d > 2.0:
		flash = 1.0
		rig.flinch += Vector2(dir.dot(Basis(Vector3.UP, yaw) * Vector3.RIGHT), dir.dot(Basis(Vector3.UP, yaw) * Vector3.FORWARD)).limit_length(1) * clampf(d / 45.0, 0.2, 1.0)
		if brain: brain.hit_by(from)
		if G.b.me == self and G.b.hud: G.b.hud.pain(dir, d)
	if hp <= 0:
		die(from if from else by if by_t < 8.0 else null, dir, head, kind)
		return true
	return false
func die(from: Soldier, dir: Vector3, head: bool, kind: String) -> void:
	if dead: return
	dead = true
	dead_t = 0.0
	hp = 0.0
	deaths += 1
	col.set_deferred("disabled", true)
	collision_layer = 0
	st.clear()
	set_look()
	if rig and rig.visible:
		rig.position = Vector3.ZERO
		var fl := global_position.y
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position - Vector3.UP * 12, 1)
		var h := get_world_3d().direct_space_state.intersect_ray(q) if is_inside_tree() else {}
		if not h.is_empty(): fl = h.position.y
		rig.die(velocity * 0.6 + dir.limit_length(1.0) * (8.0 if kind == "blast" else 4.5) + Vector3(0, 4.0 if kind == "blast" else 0.8, 0), fl, lod < 2)
	G.b.fallen(self, from, head, kind)
# ---------------------------------------------------------------- how it looks
func set_look() -> void:
	if rig == null: return
	var v := Vector4(flash, 0.0 if not hidden_() else 0.92 if G.b.me == null or G.b.me.side != side else 0.6, 0.0, 0.3 if has("invul") else 0.8 if has("aura") else 0.5 if has("rally") else 0.0)
	if rig.has_meta("fx") and rig.get_meta("fx") == v: return
	rig.set_meta("fx", v)
	for n: MeshInstance3D in [rig.mi, rig.gun as MeshInstance3D, rig.gun2 as MeshInstance3D]: if n: n.set_instance_shader_parameter("fxs", v)
func _anim(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 7.0)
	set_look()
	acc += dt
	skip += 1
	if lod == 1 and skip % 2 or lod == 2 and skip % 4 or lod == 3 and skip % 9: return
	var d := acc
	acc = 0.0
	var r := rig
	if not veh:
		r.seat = false
		r.rotation.y = lerp_angle(r.rotation.y, yaw, 1.0 - exp(-d * 18.0))
		r.vel = Basis(Vector3.UP, -yaw) * Vector3(velocity.x, 0, velocity.z)
		r.pitch = lerpf(r.pitch, pitch, 1.0 - exp(-d * 20.0))
	r.aim = move_toward(r.aim, 1.0 if btn & (AIM | FIRE) and not blade() else 0.0, d * 7.0)
	r.crouch = move_toward(r.crouch, 1.0 if btn & CROUCH and floor_ else 0.0, d * 6.0)
	r.sprint = move_toward(r.sprint, 1.0 if btn & SPRINT and mv.y > 0.3 and not btn & (AIM | FIRE) and floor_ else 0.0, d * 6.0)
	r.block = move_toward(r.block, 1.0 if blocking() else 0.0, d * 9.0)
	r.air = not floor_
	r.jet = hero != "" and Data.HEROES[hero].get("jet", false)
	r.stun = has("stun") or has("stasis")
	r.roll = 1.0 - roll_t / 0.62 if roll_t > 0 else -1.0
	r.roll_dir = Basis(Vector3.UP, -yaw) * roll_d
	if emote > 0 and r.act == "": r.play(["cast", "throw", "push", "pull", "cut1"][G.prog.emote % 5], 1.2)
	var u0 := Time.get_ticks_usec()
	r.tick(d)
	Battle.P("rig", u0)
func _puppet(dt: float) -> void:
	np += nv * dt
	global_position = global_position.lerp(np, 1.0 - exp(-dt * 14.0)) if global_position.distance_to(np) < 8 else np
	velocity = nv
	if veh: rig.visible = false
	else:
		rig.visible = true
		_anim(dt)
