class_name Rules extends RefCounted
# What the battle is about: seven modes, who may appear where, and who wins.
var b: Battle
var mode := "tdm"
var size := 20
var posts: Array = []      # {p, own, v, n: [men of 0, of 1], name}
var score := [0.0, 0.0]
var goal_ := 100.0
var lives := [-1, -1]      # -1: no end
var att := 1               # who attacks
var stage := 0
var zone := -1
var zone_t := 0.0
var time := 0.0
var wave := 0
var wave_n := 0
var wave_t := 0.0
var ship := false          # the second act of the conquest, inside the ship
var ground_map := ""
var flags: Array[Vehicle] = [null, null]
var txt := ["", ""]        # what each side has to do
var spawn_t := 0.0
var said := {}
var hero_max := 2
var busy := false
const LET := ["A", "B", "C", "D", "E"]
func begin() -> void:
	size = int(b.cfg.get("size", Data.MODES[mode].size))
	ground_map = b.map.id
	att = int(b.cfg.get("att", 1))
	_posts()
	match mode:
		"supremacy": goal_ = 100.0
		"assault":
			lives[att] = size * 5
			hero_max = 1
			for p in b.map.props: if p.kind == "gen": p.side = 1 - att
		"tdm": goal_ = clampf(size * 6.0, 30, 100)
		"showdown": goal_ = 10.0
		"hold":
			goal_ = 100.0
			zone = 2
			zone_t = 80.0
		"coop":
			lives[0] = 14
			zone = 2
		"stars":
			for s in 2:
				var v := b.add_veh("capital", s, Vector3(0 if s == 0 else 40, 0, 780.0 if s == 0 else -780.0), 0.0 if s == 0 else PI)
				flags[s] = v
				for q: Vector3 in [Vector3(-13, 13, 20), Vector3(13, 13, 20)]:
					var p := b.map.prop("gen", Vector3.ZERO)
					p.get_parent().remove_child(p)
					v.add_child(p)
					p.position = q
					p.scale = Vector3.ONE * 1.8
					p.side = s
					v.parts.append(p)
	for s in 2:
		var n := size if mode != "coop" else (size if s == 0 else 0)
		if mode == "coop" and s == 1: n = 20
		for i in n:
			var hum: bool = s == b.my_side and i == 0 and not b.cfg.get("watch", false)
			var m := b.add_man(s, hum, b.my_peer if hum else 0)
			if hum:
				b.me = m
				m.name_ = G.cfg.name
			m.wait_t = randf_range(0.2, 2.5) if s == 0 or mode != "coop" else 9999.0
	if b.net and b.net.host: b.net.seat_all()
	if mode == "coop": _wave()
	_tell()
func _posts() -> void:
	posts.clear()
	var start := [0, 0, -1, 1, 1] if mode == "supremacy" else [-1, -1, -1, -1, -1]
	for i in b.map.posts.size(): posts.append({"p": b.map.posts[i], "own": start[i], "v": 1.0 if start[i] >= 0 else 0.0, "n": [0, 0], "name": LET[i]})
func home(side: int) -> int: # which end of the place belongs to this side
	if mode == "assault" or ship: return 1 if side == att else 0
	return side
func wait_for(s: Soldier) -> float:
	if mode == "coop" and s.side == 1: return 9999.0
	return (4.0 if mode != "showdown" else 6.0) + (randf() * 4.0 if s.brain else 0.0)
func _tell() -> void:
	match mode:
		"supremacy":
			if ship:
				txt[att] = ["Destroy the two generators", "Hold the reactor deck"][stage]
				txt[1 - att] = ["Protect the two generators", "Keep them off the reactor deck"][stage]
			else: txt = ["Take and hold the strong points", "Take and hold the strong points"]
		"assault":
			txt[att] = ["Take the outer post", "Destroy the two generators", "Take the main base"][stage]
			txt[1 - att] = ["Hold the outer post", "Protect the two generators", "Hold the main base"][stage]
		"tdm": txt = ["Defeat enemy soldiers", "Defeat enemy soldiers"]
		"showdown": txt = ["Defeat the rivals", "Defeat the champions"]
		"hold": txt = ["Take zone %s and keep it" % LET[zone], "Take zone %s and keep it" % LET[zone]]
		"coop": txt = ["Hold the zone. Wave %d of 8" % wave, ""]
		"stars": txt = ["Break the shield, then the enemy flagship", "Break the shield, then the enemy flagship"]
	if b.hud: b.hud.order(txt[b.my_side])
func tick(dt: float) -> void:
	if b.over_t > 0 or busy: return
	time += dt
	_count(dt)
	match mode:
		"supremacy": _ship(dt) if ship else _posts_tick(dt)
		"assault": _assault(dt)
		"tdm", "showdown": for s in 2: if score[s] >= goal_: b.finish(s)
		"hold": _hold(dt)
		"coop": _coop(dt)
		"stars": for s in 2: if flags[s] and flags[s].dead: b.finish(1 - s)
	_talk()
	spawn_t -= dt
	if spawn_t <= 0:
		spawn_t = 0.12
		_spawn(0.12)
	for q: Array in b.pads:
		if q[0] == null:
			q[5] -= dt
			if q[5] <= 0 and mode in ["supremacy", "assault", "coop"] and not ship and not (q[1] in ["fighter", "interceptor", "bomber"]):
				if mode == "assault" and q[4] == 1 - att and q[1] in ["colossus"]: q[1] = "strider"
				var p: Vector3 = q[2]
				p = Vector3(p.x, b.map.gy(p.x, p.z) if not b.map.inside else 0.0, p.z)
				if mode != "coop" or q[4] == 0: q[0] = b.add_veh(q[1], q[4], p + Vector3.UP * 0.1, q[3])
				else: q[5] = 999.0
func _count(dt: float) -> void:  # who stands where
	for i in posts.size():
		var o: Dictionary = posts[i]
		o.n = [0, 0]
		for m in b.men: if not m.dead and (m.veh == null or m.veh.k not in ["fly", "ship"]) and Vector2(m.global_position.x - o.p.x, m.global_position.z - o.p.z).length() < 9.5 and absf(m.global_position.y - o.p.y) < 7: o.n[m.side] += 1
		if mode == "supremacy" and not ship: _take(o, dt, 1.0)
func _take(o: Dictionary, dt: float, k: float) -> void:  # a post changes hands
	var d := int(o.n[0]) - int(o.n[1])
	if d == 0 or o.n[0] > 0 and o.n[1] > 0 and absi(d) < 2: return
	var s := 0 if d > 0 else 1
	var sp := dt * 0.085 * k * minf(3.0, 1.0 + absi(d) * 0.35)
	if o.own == s: o.v = minf(1.0, o.v + sp)
	elif o.own >= 0:
		o.v -= sp
		if o.v <= 0:
			o.own = -1
			o.v = 0.0
	else:
		if o.get("by", -1) != s:
			o.v -= sp
			if o.v <= 0:
				o["by"] = s
				o.v = 0.0
		else: o.v += sp
		if o.v >= 1.0:
			o.v = 1.0
			o.own = s
			for m in b.men:
				if not m.dead and m.side == s and m.global_position.distance_to(o.p) < 12:
					b.pay(m, 200, "Post %s taken" % o.name)
					m.post_n += 1
					if m == b.me:
						G.prog.posts += 1
						if G.prog.posts >= 10: Prog.earn("post10")
			b.fx.ring(o.p + Vector3.UP * 0.3, 9, G.TEAM[0] if s == b.my_side else G.TEAM[1])
			b.snd.at("horn", o.p, 2, 1.0 if s == b.my_side else 0.75)
			if b.hud: b.hud.news("%s took post %s" % [Data.SHORT[s], o.name], s)
func _posts_tick(dt: float) -> void:
	var c := [0, 0]
	for o: Dictionary in posts: if o.own >= 0: c[o.own] += 1
	if c[0] != c[1]:
		var s := 0 if c[0] > c[1] else 1
		score[s] = minf(100.0, score[s] + dt * 0.24 * (c[s] - c[1 - s]) * float(b.cfg.get("fast", 1.0)))
		if score[s] >= 100.0: _board(s)
func _board(s: int) -> void:
	busy = true
	att = s
	stage = 0
	if b.hud: b.hud.news("%s boards the enemy flagship" % Data.SIDES[s], s)
	b.snd.say("board_%d" % (0 if s == b.my_side else 1), null, "Commander", "Transports are away! Get aboard their flagship!" if s == b.my_side else "They are boarding our flagship! Everyone to the reactor!")
	await _move("cruiser")
	ship = true
	lives = [-1, -1]
	lives[att] = size * 3
	for p in b.map.props: if p.kind == "gen": p.side = 1 - att
	_tell()
	busy = false
func _move(to: String) -> void:  # everybody goes to another place
	if b.hud: b.hud.fade(true)
	if b.net and b.net.host: b.net.saw("m", [to])
	await b.get_tree().create_timer(1.6).timeout
	for m in b.men:
		if m.veh: m.veh.leave(m, true)
		m.dead = true
		m.collision_layer = 0
		m.visible = false
		m.dead_t = 9.0
		m.wait_t = randf_range(0.2, 2.0)
	b.ready_ = false
	await b.load_map(to)
	b.ready_ = true
	_posts()
	b.pilot.died(null)
	if b.hud: b.hud.fade(false)
func _gens() -> int: return b.map.props.filter(func(p: Prop) -> bool: return p.kind == "gen" and not p.gone).size()
func _ship(dt: float) -> void:
	if stage == 0 and _gens() == 0:
		stage = 1
		lives[att] += size
		posts = [{"p": b.map.core, "own": 1 - att, "v": 1.0, "n": [0, 0], "name": "R"}]
		_tell()
		b.snd.say("core", null, "Commander", "Both generators are down! Now the reactor!")
	if stage == 1:
		_take(posts[0], dt, 0.55)
		if posts[0].own == att:
			b.finish(att)
			return
	if lives[att] <= 0 and not _any(att):  # thrown back: the battle on the ground goes on
		busy = true
		if b.hud: b.hud.news("The attack on the flagship failed", 1 - att)
		await _move(ground_map)
		ship = false
		score = [0.0, 0.0]
		score[1 - att] = 25.0
		lives = [-1, -1]
		_tell()
		busy = false
func _any(s: int) -> bool: return b.men.any(func(m: Soldier) -> bool: return m.side == s and not m.dead)
func _assault(dt: float) -> void:
	match stage:
		0:
			if posts[2].own < 0 and posts[2].v <= 0:
				posts[2].own = 1 - att
				posts[2].v = 1.0
			_take(posts[2], dt, 0.8)
			if posts[2].own == att: _next("The outer post has fallen")
		1: if _gens() == 0: _next("Both generators are down")
		2:
			if posts[0].own < 0 and posts[0].get("by", -1) != att:
				posts[0].own = 1 - att
				posts[0].v = 1.0
			_take(posts[0], dt, 0.6)
			if posts[0].own == att: b.finish(att)
	if lives[att] <= 0 and not _any(att): b.finish(1 - att)
func _next(t: String) -> void:
	stage += 1
	lives[att] += size * 2
	if b.hud: b.hud.news(t, att)
	b.snd.at("horn", b.cam.global_position, 4)
	_tell()
	if stage == 2: posts[0].own = 1 - att
func _hold(dt: float) -> void:
	zone_t -= dt
	var o: Dictionary = posts[zone]
	if o.n[0] != o.n[1]:
		var s := 0 if o.n[0] > o.n[1] else 1
		o.own = s
		o.v = 1.0
		score[s] += dt * 0.8 * float(b.cfg.get("fast", 1.0))
	else: o.own = -1
	for s in 2: if score[s] >= goal_: b.finish(s)
	if zone_t <= 0:
		o.own = -1
		o.v = 0.0
		zone = [2, 1, 3, 0, 4][([2, 1, 3, 0, 4].find(zone) + 1) % 5]
		zone_t = 80.0
		if b.hud: b.hud.news("The zone moves to %s" % LET[zone], b.my_side)
		_tell()
func _wave() -> void:
	wave += 1
	wave_n = 6 + wave * 3
	wave_t = 7.0
	var l := b.men.filter(func(m: Soldier) -> bool: return m.side == 1)
	for i in mini(wave_n, l.size()): l[i].wait_t = 7.0 + i * 0.5
	wave_n = maxi(0, wave_n - l.size())
	_tell()
	if wave > 1:
		lives[0] += 4
		if b.hud: b.hud.news("Wave %d" % wave, 1)
	b.snd.at("horn", b.cam.global_position, 3, 0.7)
func _coop(dt: float) -> void:
	wave_t -= dt
	var l := b.men.filter(func(m: Soldier) -> bool: return m.side == 1)
	if wave_n > 0:
		for m: Soldier in l:
			if m.dead and m.dead_t > 3 and m.wait_t > 900 and wave_n > 0:
				wave_n -= 1
				m.wait_t = 1.0
	if wave_t < 0 and wave_n == 0 and not l.any(func(m: Soldier) -> bool: return not m.dead or m.wait_t < 900):
		if wave >= 8:
			Prog.earn("coop")
			b.finish(0)
		else: _wave()
	if lives[0] <= 0 and not _any(0): b.finish(1)
func fallen(s: Soldier, from: Soldier) -> void:
	if mode in ["tdm", "showdown"]: score[1 - s.side] += 1.0
	if lives[s.side] > 0: lives[s.side] -= 1
	if mode == "stars" and from and from.side != s.side: score[from.side] += 1.0
func wrecked(_v: Vehicle, _by: Soldier) -> void: pass
func prop_gone(p: Prop) -> void:
	if p.kind == "gen" and mode in ["assault", "supremacy", "stars"] and b.hud: b.hud.news("A shield generator is down" if mode == "stars" else "A generator is down", 1 - p.side)
	if mode == "stars": b.snd.say("shield_%d" % (0 if p.side != b.my_side else 1), null, "Commander", "Their shield is failing! Hit the flagship!" if p.side != b.my_side else "Our shield is failing! Protect the flagship!")
func _talk() -> void:
	var i := int(b.cfg.get("mission", -1))
	if i < 0: return
	var l: Array = Data.CAMP[i].mid
	for k in l.size():
		if time > 35.0 + k * 75.0 and not said.has(k):
			said[k] = true
			b.snd.say("mid_%d_%d" % [i, k], null, "Commander", l[k])
# ---------------------------------------------------------------- who goes where
func goal(s: Soldier) -> String:
	var p := s.global_position
	match mode:
		"supremacy":
			if ship: return _ship_goal(s)
			var best := 2
			var bs := INF
			for i in posts.size():
				var o: Dictionary = posts[i]
				var k: float = p.distance_to(o.p) + fmod(s.squad * 37.0 + i * 53.0, 60.0)
				if o.own == s.side: k += 90.0 if o.n[1 - s.side] == 0 else 15.0
				k += o.n[s.side] * 6.0
				if k < bs:
					bs = k
					best = i
			return "p%d" % best
		"assault":
			if stage == 0: return "p2"
			if stage == 1: return _gen(s)
			return "p0" if s.side == att or randf() < 0.8 else "p2"
		"hold", "coop": return "p%d" % zone if randf() < 0.85 or mode == "coop" else "p%d" % (randi() % 5)
		"stars": return ""
	# hunt: the place next to where the enemies are
	var foe: Soldier = null
	var bd := INF
	for m in b.men:
		if m.dead or m.side == s.side: continue
		var d := m.global_position.distance_to(p) + randf() * 40.0
		if d < bd:
			bd = d
			foe = m
	var at := foe.global_position if foe else Vector3.ZERO
	var bg := "p2"
	bd = INF
	for k: String in b.places:
		var d: float = b.places[k].distance_to(at)
		if d < bd and (b.fields[k] as PackedFloat32Array)[b.map.cell(p)] < 90000:
			bd = d
			bg = k
	return bg
func _gen(s: Soldier) -> String:
	var l := []
	for i in b.map.gens.size():
		for q in b.map.props: if q.kind == "gen" and not q.gone and Vector2(q.global_position.x - b.map.gens[i].x, q.global_position.z - b.map.gens[i].z).length() < 3: l.append("g%d" % i)
	return l[s.squad % l.size()] if l.size() else "core"
func _ship_goal(s: Soldier) -> String: return _gen(s) if stage == 0 else "core"
func shoot_gen(s: Soldier) -> Prop:  # attackers with nobody in sight fire at the machines
	if s.side != att and mode != "stars" or not (mode == "assault" and stage == 1 or ship and stage == 0): return null
	for q in b.map.props: if q.kind == "gen" and not q.gone and q.global_position.distance_to(s.global_position) < 26: return q
	return null
func places_for(side: int) -> Array:  # [name, place, kind]
	var a := [["Base", b.map.bases[home(side)], "base"]]
	if mode == "supremacy" and not ship: for o: Dictionary in posts: if o.own == side and o.v > 0.7 and o.n[1 - side] == 0: a.append(["Post " + o.name, o.p, "post"])
	if mode == "assault" and stage > 0 and side == att: a.append(["Outer post", b.map.posts[2], "post"])
	if mode in ["hold", "tdm", "showdown", "coop"] and side >= 0: a.append(["Front", b.map.posts[(0 if side == 0 else 4)], "post"])
	for v in b.vehs: if v.kind == "carrier" and v.side == side and not v.dead and v.man: a.append(["Transport", v.global_position, "car"])
	return a
func drop(side: int, at: Vector3, r := 9.0) -> Vector3:
	for i in 20:
		var q := at + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var c := b.map.cell(q)
		if b.map.walk[c] == 1 and not b.near_any(b.map.mid(c), 1.2): return b.map.mid(c) + Vector3.UP * 0.1
	return b.map.mid(b.map.nearest(b.map.cell(at))) + Vector3.UP * 0.1
func heroes(side: int) -> int: return b.men.filter(func(m: Soldier) -> bool: return m.side == side and not m.dead and m.hero != "").size()
func free_hero(side: int) -> String:
	var l := []
	for k: String in Data.HEROES: if Data.HEROES[k].side == side and not b.men.any(func(m: Soldier) -> bool: return m.hero == k and not m.dead): l.append(k)
	return l.pick_random() if l.size() else ""
func _spawn(dt: float) -> void:
	for m in b.men:
		if not m.dead: continue
		m.wait_t -= dt
		if m.wait_t > 0 or m.human: continue
		if lives[m.side] == 0:
			m.wait_t = 3.0
			continue
		if mode == "coop" and m.side == 1 and m.wait_t < -900: continue
		_ai(m)
		return  # one at a time keeps every frame short
func _ai(m: Soldier) -> void:
	var face := 0.0 if home(m.side) == 0 else PI
	if mode == "stars":
		fly(m, ["fighter", "interceptor", "bomber", "fighter"].pick_random())
		return
	var what := ["assault", "assault", "heavy", "officer", "specialist"].pick_random() as String
	if mode == "showdown": what = free_hero(m.side)
	elif mode == "coop":
		if m.side == 1 and wave in [4, 8] and heroes(1) < (1 if wave == 4 else 2) and randf() < 0.4: what = free_hero(1)
	elif m.bp >= 1800 and heroes(m.side) < hero_max and mode != "tdm" and randf() < 0.5:
		var h := free_hero(m.side)
		if h != "":
			what = h
			m.bp = 0
	if what == "": what = "assault"
	var l := places_for(m.side)
	var at: Array = l[0]
	if l.size() > 1 and randf() < 0.75:
		var g := b.place(goal(m)) if mode in ["supremacy", "assault"] else b.map.bases[1 - home(m.side)]
		var bd := INF
		for q: Array in l:
			var d: float = q[1].distance_to(g) + randf() * 40
			if d < bd:
				bd = d
				at = q
	m.spawn(what, drop(m.side, at[1]), face)
	if mode in ["supremacy", "assault"] and not ship and Data.CLASSES.has(what):
		var fl := b.vehs.filter(func(v: Vehicle) -> bool: return v.side == m.side and v.k == "fly" and not v.dead).size()
		if b.map.vpads[m.side].any(func(q: Array) -> bool: return q[1].y > 20) and fl < (1 if size < 16 else 2) and randf() < 0.12:
			fly(m, ["fighter", "interceptor"].pick_random(), false)
			return
		for v in b.vehs:
			if v.dead or v.man or v.side != m.side or v.kind == "speeder" or v.k == "fly" or v.idle < 6.0 or randf() < 0.6: continue
			v.enter(m)
			return
func fly(m: Soldier, kind: String, fresh := true) -> Vehicle:  # into the cockpit at once
	var l: Array = b.map.vpads[m.side].filter(func(q: Array) -> bool: return q[0] in ["fighter", "interceptor", "bomber"])
	if l.is_empty(): return null
	var q: Array = l.pick_random()
	var p: Vector3 = q[1] + Fx.rv(8.0)
	if not b.map.inside: p.y += b.map.gy(p.x, p.z)
	if fresh: m.spawn(m.cls if m.hero == "" else "assault", p, q[2])
	var v := b.add_veh(kind, m.side, p, q[2])
	v.speed = 45.0
	v.enter(m)
	return v
# the wish of a player. gives back what was wrong, or nothing
func deploy(m: Soldier, what: String, at: int, mate: Soldier = null) -> String:
	if not m.dead or b.over_t > 0: return "Wait"
	if m.wait_t > 0: return "Ready in %d" % ceili(m.wait_t)
	if lives[m.side] == 0: return "No fresh soldiers left"
	var c := cost(m, what)
	if c < 0: return "Not in this mode"
	if m.bp < c: return "Not enough valour points"
	if Data.HEROES.has(what):
		if Data.HEROES[what].side != m.side: return "Fights for the other side"
		if b.men.any(func(o: Soldier) -> bool: return o.hero == what and not o.dead): return "Already in the battle"
	var face := 0.0 if home(m.side) == 0 else PI
	if Data.VEH.has(what) and Data.VEH[what].k in ["fly", "ship"]:
		if what == "capital":
			var f := flags[m.side]
			if f == null or f.man: return "Somebody else is in command"
			m.spawn("officer", f.global_position + Vector3.UP * 40, face)
			f.enter(m)
		elif fly(m, what) == null: return "No start for spacecraft here"
		m.bp -= c
		return ""
	var l := places_for(m.side)
	var p: Vector3 = l[clampi(at, 0, l.size() - 1)][1]
	var spot := drop(m.side, p)
	if mate and not mate.dead and mate.veh == null and mate.side == m.side: spot = drop(m.side, mate.global_position, 4.0)
	m.bp -= c
	m.spawn(what if not Data.VEH.has(what) else m.cls, spot, face)
	if Data.VEH.has(what):
		var v := b.add_veh(what, m.side, drop_big(what, m.side, b.map.bases[home(m.side)] if what in ["colossus", "tank", "strider"] else p, face), face)
		v.enter(m)
	return ""
func cost(_m: Soldier, what: String) -> int:
	if mode == "stars": return (0 if what in ["fighter", "interceptor", "bomber"] else 1500 if what == "capital" else -1)
	if mode == "showdown": return 0 if Data.HEROES.has(what) else -1
	if Data.CLASSES.has(what): return 0
	if b.cfg.get("free", "") == what: return 0
	if Data.HEROES.has(what): return -1 if mode == "tdm" else 3000
	if Data.VEH.has(what):
		if what == "capital" or ship or mode in ["tdm", "hold"]: return -1
		if Data.VEH[what].k == "fly" and not b.map.vpads[0].any(func(q: Array) -> bool: return q[1].y > 20): return -1
		if b.map.id in ["cruiser", "yard"] and Data.VEH[what].k != "fly": return -1
		return Data.VEH[what].cost
	return 0
const ROOM := {"colossus": Vector3(10, 13, 25), "tank": Vector3(5.6, 2.4, 9), "strider": Vector3(4.4, 6, 6), "carrier": Vector3(5.6, 3, 12), "speeder": Vector3(2, 1, 4.5)}
func fits(what: String, p: Vector3, face: float) -> bool:  # is there room for the whole machine, and a little in front of it
	if not ROOM.has(what): return true
	var box := BoxShape3D.new()
	box.size = ROOM[what]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis(Vector3.UP, face), p + Vector3.UP * (1.4 + box.size.y * 0.5) + Basis(Vector3.UP, face) * Vector3(0, 0, -box.size.z * 0.1))
	q.collision_mask = 1 | 16 | 32
	return b.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func drop_big(what: String, side: int, at: Vector3, face: float) -> Vector3:
	var on := Basis(Vector3.UP, face) * Vector3.FORWARD
	var spare := Vector3.INF
	for i in 90:  # further and further out, more to the front than to the back
		var r := 8.0 + i * 0.4
		var q := at + Vector3(randf_range(-r, r), 0, randf_range(-r, r)) + on * r * 0.6
		var c := b.map.cell(q)
		if b.map.walk[c] != 1: continue
		var p := b.map.mid(c) + Vector3.UP * 0.1
		if not b.near_any(p, 1.2) and fits(what, p, face):
			if range(1, 4).all(func(k: int) -> bool: return fits(what, Vector3(p.x, maxf(p.y, b.map.gy(p.x + on.x * k * 3.0, p.z + on.z * k * 3.0)), p.z) + on * k * 3.0, face)): return p  # and free for the first steps
			if spare == Vector3.INF: spare = p
	return spare if spare != Vector3.INF else drop(side, at, 14.0)
