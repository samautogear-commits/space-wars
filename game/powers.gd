class_name Powers
# What the abilities do. The same for the player, the computer and people on the net.
static func foes(s: Soldier, p: Vector3, r: float) -> Array[Soldier]:
	var a: Array[Soldier] = []
	for m: Soldier in G.b.men: if not m.dead and m.side != s.side and m.veh == null and m.global_position.distance_squared_to(p) < r * r: a.append(m)
	return a
static func pals(s: Soldier, r: float) -> Array[Soldier]:
	var a: Array[Soldier] = []
	for m: Soldier in G.b.men: if not m.dead and m.side == s.side and m.global_position.distance_squared_to(s.global_position) < r * r: a.append(m)
	return a
static func ahead(s: Soldier, r: float, c := 0.55) -> Array[Soldier]:
	var f := Basis(Vector3.UP, s.yaw) * Vector3.FORWARD
	return foes(s, s.global_position, r).filter(func(m: Soldier) -> bool: return f.dot((m.global_position - s.global_position).normalized()) > c and G.b.clear(s.eye(), m.mid()))
static func target(s: Soldier, r: float, c := 0.9) -> Soldier:  # who is nearest to the crosshair
	var best: Soldier = null
	var bs := c
	var f := s.fwd()
	for m: Soldier in foes(s, s.global_position, r):
		var k := f.dot((m.mid() - s.eye()).normalized())
		if k > bs and G.b.clear(s.eye(), m.mid()):
			bs = k
			best = m
	return best
static func aim(s: Soldier, from: Vector3) -> Vector3: return (s.look_p - from).normalized() if s.look_p != Vector3.INF and s.look_p.distance_to(from) > 1.5 else s.fwd()
static func use(s: Soldier, a: String) -> bool:
	var b := G.b
	var fx := b.fx
	var c := s.bolt_col()
	var f := Basis(Vector3.UP, s.yaw) * Vector3.FORWARD
	var hand := s.eye() + f * 0.5
	match a:
		"frag", "impact", "flash", "dart":
			s.rig.play("throw", 0.5)
			b.throw_(a, hand, aim(s, hand) * (24.0 if a != "dart" else 60.0) + Vector3.UP * (3.0 if a != "dart" else 0.0), s)
			b.snd.at("swish", hand, -6)
		"trap":
			b.gadget("mine", s.global_position + f * 1.2, s.yaw, s, 60.0)
			b.snd.at("place", hand, -4)
		"turret":
			b.gadget("turret", s.global_position + f * 1.6, s.yaw, s, 28.0)
			b.snd.at("place", hand, -2)
		"bulwark": b.gadget("shield", s.global_position + f * 1.3, s.yaw, s, 11.0)
		"wall": b.gadget("wall", s.global_position + f * 2.4, s.yaw, s, 14.0)
		"dome": b.gadget("dome", s.global_position, s.yaw, s, 10.0)
		"scatter": s.st["scatter"] = 6.0
		"overdrive":
			s.st["overdrive"] = 8.0
			s.heat = 0.0
			s.hot = 0.0
		"focus":
			s.st["focus"] = 7.0
			s.heat = 0.0
			s.hot = 0.0
		"rally":
			for m in pals(s, 18.0):
				m.extra = maxf(m.extra, 75.0)
				m.st["rally"] = 12.0
				if m != s: b.pay(s, 10, "")
			fx.ring(s.global_position, 12.0, Color(1, 0.85, 0.4))
			b.snd.at("horn", s.mid(), 0)
		"scan":
			for m in foes(s, s.global_position, 48.0): m.in_sight = 7.0
			fx.ring(s.global_position, 26.0, c)
			b.snd.at("scan", s.mid(), 0)
		"push":
			s.rig.play("push", 0.7)
			for m in ahead(s, 13.0):
				if m.blocking() and m.facing(s.global_position):
					m.stam -= 0.3
					continue
				m.st["thrown"] = 0.7
				m.st["stun"] = 1.1
				m.floor_ = false
				m.velocity = f * 15.0 + Vector3.UP * 6.0
				m.hurt(70.0, s, f, false, "mind")
			for i in 24: fx.put("glow", hand, (f + Fx.rv(0.45)) * randf_range(12, 26), 0.3, c)
			if Look.post: Look.post.ring(hand + f * 3.0, 6.0, 0.4)
			b.snd.at("push", hand, 2)
		"pull":
			s.rig.play("pull", 0.7)
			for m in ahead(s, 17.0):
				if m.blocking() and m.facing(s.global_position): continue
				var d := s.global_position - m.global_position
				m.st["thrown"] = 0.5
				m.st["stun"] = 1.4
				m.floor_ = false
				m.velocity = d.normalized() * minf(d.length() * 2.0, 22.0) + Vector3.UP * 4.0
				m.hurt(35.0, s, -f, false, "mind")
			b.snd.at("push", hand, 0, 0.7)
		"stasis":
			var t := ahead(s, 20.0, 0.75)
			if t.is_empty(): return false
			s.rig.play("cast", 1.0)
			for m in t:
				m.st["stasis"] = 3.0
				m.hurt(25.0, s, Vector3.ZERO, false, "mind")
				for i in 12: fx.put("glow", m.mid() + Fx.rv(0.7), Vector3.UP * 0.5, 0.35, c)
			b.snd.at("push", hand, 0, 1.4)
		"dash", "charge":
			s.roll_d = f
			s.st["dash"] = 0.42 if a == "dash" else 0.65
			s.st["invul"] = 0.45
			if a == "dash": s.rig.play("cut1", 0.5)
			b.later(0.0, 0.42 if a == "dash" else 0.65, func(_dt: float, d: Dictionary) -> void:
				if s.dead: return
				fx.put("glow", s.mid() + Fx.rv(0.4), Vector3.ZERO, 0.6, c)
				for m in foes(s, s.global_position, 2.6 if a == "dash" else 2.9):
					if d.has(m): continue
					d[m] = true
					m.hurt(150.0 if a == "dash" else 130.0, s, f, false, "blade")
					if a == "charge":
						m.st["thrown"] = 0.6
						m.st["stun"] = 1.3
						m.floor_ = false
						m.velocity = f * 11.0 + Vector3.UP * 6.0)
			b.snd.at("dash", s.mid(), 0)
		"hurl":
			s.rig.play("throw", 0.5)
			b.throw_("hurl", hand, aim(s, hand) * 26.0, s)
			b.snd.at("swing", hand, 0, 0.7)
		"slam":
			s.velocity = f * 6.0 + Vector3.UP * 9.5
			s.floor_ = false
			s.st["thrown"] = 0.9
			s.st["invul"] = 0.9
			s.rig.play("cut2" if s.blade() else "throw", 0.9)
			b.later(0.75, 0.0, func(_d: float, _s: Dictionary) -> void:
				if s.dead: return
				fx.boom(s.global_position + Vector3.UP * 0.2, 3.0, c)
				fx.ring(s.global_position, 8.0, c)
				b.snd.at("boom1", s.global_position, 0, 0.8)
				for m in foes(s, s.global_position, 8.0):
					m.st["thrown"] = 0.6
					m.st["stun"] = 1.0
					m.floor_ = false
					m.velocity = (m.global_position - s.global_position).normalized() * 7.0 + Vector3.UP * 7.0
					m.hurt(130.0, s, Vector3.UP, false, "blast"))
		"whirl":
			s.st["aura"] = 1.6
			b.later(0.0, 1.5, func(dt: float, d: Dictionary) -> void:
				if s.dead: return
				if s.rig.act == "": s.rig.play(["cut0", "cut1"].pick_random(), 0.28)
				s.rig.rotate_y(dt * 22.0)
				d["t"] = d.get("t", 0.0) - dt
				if d["t"] <= 0.0:
					d["t"] = 0.28
					b.snd.at("swing", s.mid(), -2, 1.2)
					for m in foes(s, s.global_position, 3.6): m.hurt(65.0, s, (m.global_position - s.global_position).normalized(), false, "blade"))
		"fan", "u_barrage":
			var n := 6 if a == "fan" else 26
			s.st["focus"] = 1.0 if a == "fan" else 4.0
			if a != "fan": s.st["aura"] = 4.0
			b.later(0.0, 0.5 if a == "fan" else 3.6, func(dt: float, d: Dictionary) -> void:
				if s.dead: return
				d["t"] = d.get("t", 0.0) - dt
				if d["t"] > 0.0: return
				d["t"] = (0.5 if a == "fan" else 3.6) / n
				var l := ahead(s, 55.0, 0.35)
				s.left = not s.left
				var m0 := s.muzzle()
				var dir := s.fwd()
				if not l.is_empty(): dir = (l.pick_random().mid() + Fx.rv(0.2) - m0).normalized()
				b.bolt(m0, dir * 230.0, s, 75.0 if a == "fan" else 62.0, 50.0, c, 0.0 if a == "fan" else 2.2, 1.6)
				s.rig.kick = 1.0
				fx.flash(m0, dir, c, 1.4)
				b.snd.at("shot4", m0, 0, randf_range(0.9, 1.1)))
		"rockets":
			var l := ahead(s, 70.0, 0.5)
			for i in 4:
				var v := aim(s, hand) * 38.0 + Fx.rv(5.0) + Vector3.UP * 3.0
				var r := b.bolt(hand + Fx.rv(0.2), v, s, 85.0, 85.0, Color(1, 0.6, 0.25), 3.6, 2.0)
				if not l.is_empty(): r.home = l[i % l.size()]
				r.smoke = true
			b.snd.at("rocket", hand, 0)
		"bombs":
			for i in 7: b.later(i * 0.11, 0.0, func(_d: float, _s: Dictionary) -> void: if not s.dead: b.throw_("impact", s.global_position + Vector3.UP * 0.8, Basis(Vector3.UP, s.yaw) * Vector3(randf_range(-2, 2), 1.5, -7.0 - i * 3.0), s, 0.7))
		"flame":
			b.later(0.0, 1.8, func(dt: float, d: Dictionary) -> void:
				if s.dead: return
				var dir := aim(s, s.muzzle())
				for i in 3: fx.put("fire", s.muzzle() + dir * 0.4, dir * randf_range(12, 18) + Fx.rv(1.6), randf_range(0.6, 1.1), Color(1, 0.55, 0.15))
				fx.light(s.muzzle() + dir * 3.0, Color(1, 0.5, 0.15), 3, 11, 0.1)
				d["t"] = d.get("t", 0.0) - dt
				if d["t"] > 0.0: return
				d["t"] = 0.15
				for m in ahead(s, 11.0, 0.8):
					m.hurt(17.0, s, dir * 0.2, false, "fire")
					m.st["burn"] = 3.0)
			b.snd.at("flame", hand, 0)
		"arc":
			var m := target(s, 32.0, 0.8)
			if m == null: return false
			s.rig.play("push", 0.6)
			var from := s.muzzle()
			var seen := {}
			for i in 5:
				if m == null: break
				seen[m] = true
				b.arc(from, m.mid(), c)
				from = m.mid()
				m.hurt(95.0 - i * 12.0, s, f, false, "mind")
				m.st["slow"] = 2.0
				var nx: Soldier = null
				for q in foes(s, from, 10.0): if not seen.has(q): nx = q
				m = nx
			b.snd.at("zap", hand, 2)
		"orbs":
			var l := ahead(s, 60.0, 0.3)
			s.rig.play("cast", 0.8)
			for i in 3:
				var r := b.bolt(hand + Vector3.UP * 0.4, aim(s, hand) * 20.0 + Fx.rv(6), s, 105.0, 105.0, Color(1, 0.4, 0.1), 3.2, 4.0)
				if not l.is_empty(): r.home = l[i % l.size()]
				r.smoke = true
			b.snd.at("orb", hand, 2, 0.6)
		"drain":
			var l := foes(s, s.global_position, 11.0)
			if l.is_empty(): return false
			s.rig.play("pull", 1.0)
			for m in l:
				if not b.clear(s.eye(), m.mid()): continue
				b.arc(m.mid(), s.mid(), c)
				m.hurt(75.0, s, Vector3.ZERO, false, "mind")
				s.hp = minf(s.hpmax, s.hp + 55.0)
			b.snd.at("zap", hand, 0, 0.6)
		"cloak":
			s.st["cloak"] = 9.0
			b.snd.at("scan", hand, -4, 0.6)
		"mark":
			var m := target(s, 120.0, 0.95)
			if m == null: return false
			m.st["mark"] = 9.0
			m.in_sight = 9.0
			b.snd.at("scan", hand, -2, 1.5)
		"heal":
			s.hp = minf(s.hpmax, s.hp + s.hpmax * 0.45)
			for i in 14: fx.put("glow", s.mid() + Fx.rv(0.6), Vector3.UP * 1.5, 0.25, Color(0.4, 1, 0.5))
			b.snd.at("heal", hand, 0)
		"beam":
			b.later(0.0, 1.2, func(dt: float, _d: Dictionary) -> void:
				if s.dead: return
				var e := s.muzzle() + s.fwd() * 45.0
				b.arc(s.muzzle(), e, c, 0.05)
				for m in ahead(s, 45.0, 0.985): m.hurt(210.0 * dt, s, f, false, "bolt"))
		"jet":
			s.velocity = f * 17.0 + Vector3.UP * 9.0
			s.floor_ = false
			s.st["thrown"] = 0.5
			s.fuel = 1.0
			for i in 16: fx.put("fire", s.mid(), Vector3.DOWN * 5.0 + Fx.rv(2), 0.6, Color(0.5, 0.75, 1.0))
			b.snd.at("rocket", hand, -2, 1.3)
		"strike", "u_strike":
			var p := s.look_p if s.look_p != Vector3.INF else s.global_position + f * 25.0
			if p.distance_to(s.global_position) > 90.0: p = s.global_position + f * 60.0
			var big := a == "u_strike"
			for i in (7 if not big else 24):
				b.later(0.9 + i * (0.22 if not big else 0.13), 0.0, func(_d: float, _s: Dictionary) -> void:
					var q := p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (6.0 if not big else 17.0)
					q.y = b.ground(q)
					b.sky_beam(q, G.BOLT[s.side])
					fx.boom(q, 5.0)
					b.blast(q, 5.5, 130.0, s, 0.7)
					b.snd.at("boom2", q, 0, randf_range(0.9, 1.1)))
			fx.ring(p, 6.0, c)
			b.snd.at("horn", hand, 0, 0.8)
		"aura":
			for m in pals(s, 20.0): m.st["aura"] = 8.0
			fx.ring(s.global_position, 14.0, c)
			b.snd.at("horn", hand, 0)
		"u_blades":
			s.st["invul"] = 2.4
			b.later(0.0, 2.2, func(dt: float, d: Dictionary) -> void:
				if s.dead: return
				d["t"] = d.get("t", 0.0) - dt
				if d["t"] > 0.0: return
				d["t"] = 0.2
				var l := foes(s, s.global_position, 14.0).filter(func(m: Soldier) -> bool: return b.clear(s.eye(), m.mid()))
				if l.is_empty(): return
				var m: Soldier = l.pick_random()
				var away := (s.global_position - m.global_position)
				away.y = 0
				var p := m.global_position + away.normalized() * 1.5
				b.arc(s.mid(), p + Vector3.UP * 1.1, c)
				if b.clear(s.mid(), p + Vector3.UP): s.global_position = p + Vector3.UP * 0.05
				s.yaw = atan2(-(m.global_position - p).x, -(m.global_position - p).z)
				s.rig.play(["cut0", "cut1", "cut2"].pick_random(), 0.2)
				m.hurt(190.0, s, -away.normalized(), false, "blade")
				b.snd.at("cut", m.mid(), 0, randf_range(0.9, 1.2)))
		"u_quake":
			s.rig.play("cast", 2.0)
			s.st["aura"] = 2.4
			var l := foes(s, s.global_position, 24.0)
			for m in l:
				m.st["lift"] = 1.7
				m.st["thrown"] = 2.3
				m.st["stun"] = 2.6
				m.floor_ = false
			fx.ring(s.global_position, 22.0, c)
			b.snd.at("push", hand, 4, 0.5)
			b.later(1.75, 0.0, func(_d: float, _s: Dictionary) -> void:
				for m in l:
					if m.dead: continue
					m.velocity.y = -20.0
					m.hurt(290.0, s, Vector3.DOWN, false, "mind")
					fx.boom(m.global_position, 1.6, c)
				b.snd.at("boom2", s.global_position, 2))
		"u_nova":
			s.st["invul"] = 1.6
			s.rig.play("cast", 1.4)
			for i in 40: fx.put("glow", s.mid() + Fx.rv(4), Vector3.ZERO, 0.5, c)
			b.snd.at("push", hand, 2, 0.5)
			b.later(1.1, 0.0, func(_d: float, _s: Dictionary) -> void:
				if s.dead: return
				fx.boom(s.mid(), 13.0, Color(1, 0.6, 0.25))
				fx.ring(s.global_position, 18.0, c)
				b.blast(s.mid(), 19.0, 420.0, s, 0.5)
				b.snd.at("boom2", s.mid(), 6, 0.8))
		"u_fort":
			s.st["invul"] = 8.0
			s.hp = minf(s.hpmax, s.hp + s.hpmax * 0.3)
			for m in pals(s, 14.0): m.st["aura"] = 8.0
			fx.ring(s.global_position, 10.0, c)
			b.snd.at("horn", hand, 2, 0.7)
		_: return false
	return true
