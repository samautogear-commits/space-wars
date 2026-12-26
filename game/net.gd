class_name Net extends Node
# Playing together. The host's computer decides everything; the others send what they press and get back what happened.
const PORT := 47810
const VER := 2
const MAXP := 15
const KINDS := ["tank", "strider", "colossus", "speeder", "carrier", "fighter", "interceptor", "bomber", "capital"]
const FLAGS := ["stun", "stasis", "burn", "cloak", "invul", "aura", "rally", "mark"]
const Q := 24.0
var host := true
var b: Battle
var peer: ENetMultiplayerPeer
var cfg := {}
var replay := false        # what happens now was decided by the host
var people := {}           # host: peer -> {name, side, man}
var asked := 0.0
var gone := false
var welcome := {}
var refused := ""
var call_: PacketPeerUDP
var t_men := 0.0
var t_state := 0.0
var t_own := 0.0
var t_in := 0.0
var taps := 0
var bolts := PackedFloat32Array()
var my_id := 0
var evs: Array = []
var by_id := {}
var relay: Relay           # the line over the meeting point, for people from outside
var far := {}              # host: guests that came over it
var listed := false        # the meeting point shows this lobby
var dial_t := 0.0
var info_t := 0.0
var told := ""
var why := "Connecting ..."
var code := "%08x" % randi()
var barred := {}
var beat_t := 0.0
func open_host(c: Dictionary) -> Error:
	host = true
	cfg = c
	if Lobby.far_only: return OK
	peer = ENetMultiplayerPeer.new()
	var e := peer.create_server(PORT, MAXP, 3)
	if e != OK:  # another game holds the port: then only over the meeting point
		peer = null
		return OK
	peer.peer_disconnected.connect(_left)
	call_ = PacketPeerUDP.new()
	if call_.bind(Lobby.FIND) != OK: call_ = null
	return OK
func me_id() -> int: return 1 if host else 99
func card() -> Dictionary: return {"name": G.cfg.name, "mode": cfg.mode, "map": b.map.id if b and b.map else cfg.map, "people": people.size() + 1, "max": MAXP + 1, "ver": VER, "code": code}
func _dial() -> void:  # the host puts its lobby on the list
	dial_t = 20.0
	var u := await Relay.address(self)
	if not is_inside_tree() or relay != null: return
	if u == "":
		why = "The internet list is closed at the moment."
		return
	relay = Relay.new()
	relay.host = true
	if not relay.open(u): relay = null
func _beat(dt: float) -> void:  # a sign of life, so that the meeting point knows who is gone
	beat_t -= dt
	if beat_t > 0 or relay == null: return
	beat_t = 5.0
	relay.tell({"t": "beat"})
func _far_host(dt: float) -> void:
	if relay == null:
		dial_t -= dt
		if dial_t <= 0: _dial()
		return
	relay.poll()
	info_t -= dt
	if relay.alive() and info_t <= 0:
		info_t = 2.0
		var c := card()
		if told == "": relay.tell({"t": "open", "info": c})
		elif told != str(c): relay.tell({"t": "info", "info": c})
		told = str(c)
	while relay and relay.news.size() > 0:
		var d: Dictionary = relay.news.pop_front()
		match str(d.get("t", "")):
			"open": listed = true
			"no": relay.close()
			"left":
				far.erase(int(d.get("id", 0)))
				_left(int(d.get("id", 0)))
	while relay.mail.size() > 0:
		var m: Array = relay.mail.pop_front()
		far[m[0]] = true
		_open_parcel(m[0], m[1])
	if relay.dead():
		relay = null
		listed = false
		told = ""
		dial_t = 8.0
		why = "No line to the internet list. Trying again ..."
		for w: int in far.keys(): _left(w)
		far.clear()
func _far_guest() -> void:
	relay.poll()
	while relay.mail.size() > 0: _open_parcel(1, relay.mail.pop_front()[1])
	if relay.dead(): gone = true
func _open_parcel(who: int, raw: PackedByteArray) -> void:
	if raw.size() > 60000: return
	var x: Variant = bytes_to_var(raw)
	if not (x is Array and x.size() == 2 and x[0] is String): return
	if host: _from_guest(who, x[0], x[1])
	elif who == 1: _from_host(x[0], x[1])
func kick(who: int) -> void:
	if not people.has(who): return
	barred[people[who].name] = true
	if far.has(who): relay.tell({"t": "kick", "id": who})
	elif peer: peer.disconnect_peer(who)
	_left(who)
func shut() -> void:  # the lobby closes, the battle goes on alone
	for w: int in people.keys(): _left(w)
	close()
func open_far(id: int) -> Dictionary:  # join over the meeting point
	host = false
	var u := await Relay.address(self)
	if u == "" : return {}
	relay = Relay.new()
	if not relay.open(u): return {}
	var step := 0
	for i in 500:
		await get_tree().create_timer(0.03).timeout
		if relay == null: return {}
		if step == 0 and relay.alive():
			step = 1
			relay.tell({"t": "join", "id": id})
		while relay.news.size() > 0:
			var d: Dictionary = relay.news.pop_front()
			if d.get("t", "") == "in":
				step = 2
				send("hello", [VER, G.cfg.name], 1, true)
			elif d.get("t", "") == "no": refused = "This lobby is full or closed"
		if not welcome.is_empty(): return welcome
		if refused != "" or gone: break
	close()
	return {}
func open_join(ip: String) -> Dictionary:
	host = false
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT, 3) != OK: return {}
	peer.peer_disconnected.connect(func(_i: int) -> void: gone = true)
	var hello := false
	for i in 400:
		await get_tree().process_frame
		if not hello and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			hello = true
			send("hello", [VER, G.cfg.name], 1, true)
		if not welcome.is_empty(): return welcome
		if refused != "" or gone or i % 10 == 9 and peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED: break
		await get_tree().create_timer(0.02).timeout
	peer.close()
	return {}
func close() -> void:
	if peer: peer.close()
	if call_: call_.close()
	if relay: relay.close()
	relay = null
	listed = false
	peer = null
	call_ = null
func _exit_tree() -> void: if b != null and G.b != b: close()
# ---------------------------------------------------------------- parcels
func send(k: String, d: Variant, to := 0, safe := false) -> void:
	if host and people.is_empty() and to == 0: return
	var raw := var_to_bytes([k, d])
	if relay and (not host or (to == 0 and not far.is_empty()) or far.has(to)): relay.put(to, safe, raw)
	if far.has(to) or peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	if host and to == 0 and people.size() == far.size(): return
	peer.set_target_peer(to)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if safe else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	peer.transfer_channel = 1 if safe else 2
	peer.put_packet(raw)
func _process(dt: float) -> void:
	asked -= dt
	if host and b: _far_host(dt)
	elif relay: _far_guest()
	_beat(dt)
	if peer: peer.poll()
	while peer and peer.get_available_packet_count() > 0:
		var who := peer.get_packet_peer()
		_open_parcel(who, peer.get_packet())
	if call_:
		while call_.get_available_packet_count() > 0:
			if call_.get_packet().get_string_from_utf8() != "GALACTICOVERRUN?": continue
			call_.set_dest_address(call_.get_packet_ip(), call_.get_packet_port())
			call_.put_packet(var_to_bytes(card().merged({"port": PORT})))
	if gone and not host and b and G.main.b == b:
		gone = false
		G.main.to_menu.call_deferred("The lobby has been closed, or the line broke.")
# ---------------------------------------------------------------- the host listens
func _num(v: Variant) -> bool: return (v is float or v is int) and is_finite(float(v))
func _from_guest(who: int, k: String, d: Variant) -> void:
	if not d is Array: return
	match k:
		"hello":
			if d.size() < 2 or not d[0] is int or d[0] != VER or people.size() >= MAXP or people.has(who):
				send("no", ["Another version, or the battle is full"], who, true)
				return
			var nm := str(d[1]).strip_edges().strip_escapes().left(16)
			var n := [1 if cfg.get("side", 0) == 0 else 0, 1 if cfg.get("side", 0) == 1 else 0]
			for p: int in people: n[people[p].side] += 1
			var s := 0 if n[0] <= n[1] or cfg.mode == "coop" else 1
			var most := int(cfg.get("size", Data.MODES[cfg.mode].size))  # nobody comes who would find no place
			if n[s] >= most and cfg.mode != "coop": s = 1 - s
			if n[s] >= most or barred.has(nm):
				send("no", ["The battle is full"], who, true)
				return
			people[who] = {"name": nm, "side": s, "man": null}
			var c := cfg.duplicate()
			for k2: String in ["mission", "free", "fast", "seen", "told"]: c.erase(k2)
			c["side"] = s
			c["watch"] = true
			c["guest"] = true
			if b and b.rules and b.map: c["map"] = b.map.id
			send("hi", [c], who, true)
		"ready":
			if people.has(who) and b and b.ready_: _seat(who)
		"in":
			if not people.has(who) or people[who].man == null or d.size() != 10: return
			for v: Variant in d: if not _num(v): return
			var m: Soldier = people[who].man
			m.mv = Vector2(d[0], d[1]).limit_length(1)
			m.yaw = d[2]
			m.pitch = clampf(d[3], -1.5, 1.5)
			m.btn = int(d[4]) & 16383
			m.look_p = Vector3(d[5], d[6], d[7])
			# the walk is told by the guest as long as it is possible
			if not m.dead and m.veh == null and m.roll_t <= 0:
				var p := Vector3(d[8], m.global_position.y, d[9])
				var o := p.distance_to(m.global_position)
				if o < 2.5 and o > 0.02 and not b.map.flying: m.move_and_collide((p - m.global_position) * 0.35)
		"go":
			if not people.has(who) or people[who].man == null or d.size() != 4 or not d[0] is String or not d[1] is int or not d[2] is int or not d[3] is Dictionary: return
			var m: Soldier = people[who].man
			if not (Data.CLASSES.has(d[0]) or Data.HEROES.has(d[0]) or Data.VEH.has(d[0])): return
			m.gear = _clean(d[3], d[0] if Data.CLASSES.has(d[0]) else m.cls)
			var e := b.rules.deploy(m, d[0], d[1], man(d[2]))
			if e != "": send("deny", [e], who, true)
func _clean(g: Dictionary, c: String) -> Dictionary:  # only things that exist
	var o := {}
	if g.get("gun") is String and Data.GUNS.get(g.gun, {}).get("cls", "") == c: o["gun"] = g.gun
	for q: Array in [["mods", Data.MODS, 2], ["cards", Data.CARDS, 3]]:
		var l := []
		if g.get(q[0]) is Array: for x: Variant in g[q[0]]: if x is String and q[1].has(x) and not x in l and l.size() < q[2]: l.append(x)
		o[q[0]] = l
	if g.get("skin") is String: o["skin"] = str(g.skin).left(20)
	return o
func _seat(who: int) -> void:
	var q: Dictionary = people[who]
	if q.man == null or not is_instance_valid(q.man) or not q.man in b.men:
		for m in b.men:
			if m.side == q.side and not m.human and (q.man == null or m.dead and not q.man.dead): q.man = m
		if q.man == null: return
		var s: Soldier = q.man
		if not s.dead:
			if s.veh: s.veh.leave(s, true)
			s.st.erase("invul")
			s.die(null, Vector3.ZERO, false, "fall")
		s.human = true
		s.peer = who
		s.brain = null
		s.name_ = q.name
		s.bp = 0
		s.score = 0
		s.kills = 0
		s.deaths = 0
		s.wait_t = 1.0
		if b.hud: b.hud.news("%s has joined" % q.name, q.side)
	send("you", [q.man.id, b.men.map(func(m: Soldier) -> int: return m.id), b.vehs.filter(func(v: Vehicle) -> bool: return v.k == "ship").map(func(v: Vehicle) -> int: return v.id)], who, true)
	# all that is alive or broken already
	for m in b.men: if not m.dead: send("e", ["s", _birth(m)], who, true)
	var pr := []
	for i in b.map.props.size(): if b.map.props[i].gone: pr.append(i)
	send("e", ["broken", pr], who, true)
	for g in b.gads: if is_instance_valid(g.who): send("e", ["g", [g.kind, g.global_position, g.rotation.y, g.who.id, g.life]], who, true)
	t_state = 0.0
func _left(who: int) -> void:
	if not people.has(who): return
	var m: Soldier = people[who].man
	people.erase(who)
	if m == null or not is_instance_valid(m): return
	if b.hud: b.hud.news("%s has left" % m.name_, m.side)
	m.human = false
	m.peer = 0
	m.gear = {}
	m.brain = Brain.new(m)
	if not m.dead: m.brain.fresh()
	m.name_ = Names.pick(m.side, m.id)
func seat_all() -> void: pass  # guests call for a place themselves as soon as they have loaded
func gain(s: Soldier, w: String, n: int) -> void: if host and people.has(s.peer): send("pay", [w, n], s.peer, true)
func _birth(m: Soldier) -> Array: return [m.id, m.hero if m.hero != "" else m.cls, m.global_position, m.yaw, m.gun, m.mods, m.cards, m.skin_, m.name_]
func saw(k: String, d: Array) -> void: if host: send("e", [k, d], 0, true)
func saw_bolt(x: Battle.Bolt) -> void:
	if people.is_empty() or bolts.size() > 1400: return
	bolts.append_array([x.p.x, x.p.y, x.p.z, x.v.x, x.v.y, x.v.z, x.who.id if x.who else 0, x.c.to_rgba32() >> 8, x.splash, x.z, 1.0 if x.smoke else 0.0])
# ---------------------------------------------------------------- the host tells
func tick(dt: float) -> void:
	if not host: return
	if people.is_empty():
		bolts.clear()
		return
	t_men -= dt
	t_state -= dt
	t_own -= dt
	if t_men <= 0:
		t_men = 0.05
		send("m", _men())
		send("v", _vehs())
		if bolts.size() > 0: send("b", bolts)
		bolts.clear()
	if t_own <= 0:
		t_own = 0.2
		for who: int in people:
			var m: Soldier = people[who].man
			if m and is_instance_valid(m): send("own", [m.cd, m.cdm, m.ult, m.bp, m.wait_t, m.hp, m.extra, m.score, m.hpmax], who)
	if t_state <= 0:
		t_state = 0.5
		var r := b.rules
		var sc := []
		for m in b.men: sc.append([m.id, m.name_, m.kills, m.deaths, m.assists, m.score])
		send("st", [r.score, r.lives, r.stage, r.zone, r.zone_t, r.time, r.wave, r.ship, r.att, r.txt, r.goal_, r.posts, sc, b.map.id, b.vehs.filter(func(v: Vehicle) -> bool: return v.k == "ship").map(func(v: Vehicle) -> Array: return [v.id, v.parts.map(func(p: Prop) -> float: return p.hp)])], 0, true)
func _men() -> PackedByteArray:
	var o := PackedByteArray()
	var n := 0
	var l := b.men.filter(func(m: Soldier) -> bool: return not m.dead)
	o.resize(l.size() * 24)
	for m: Soldier in l:
		var p := m.global_position
		var f := 0
		for i in 8: if m.has(FLAGS[i]): f |= 1 << i
		o.encode_u16(n, m.id)
		for i in 3:
			o.encode_s16(n + 2 + i * 2, clampi(int(p[i] * Q), -32000, 32000))
			o.encode_s8(n + 8 + i, clampi(int(m.velocity[i] * 6.0), -127, 127))
		o.encode_s16(n + 11, int(wrapf(m.yaw, -PI, PI) * 10000))
		o.encode_s8(n + 13, int(clampf(m.pitch, -1.5, 1.5) * 80))
		o.encode_u16(n + 14, m.btn)
		o.encode_u16(n + 16, clampi(int(m.hp), 0, 65000))
		o.encode_s8(n + 18, int(m.mv.x * 100))
		o.encode_s8(n + 19, int(m.mv.y * 100))
		o.encode_u8(n + 20, f)
		o.encode_u8(n + 21, int(clampf(m.roll_t / 0.62, 0, 1) * 200))
		o.encode_u8(n + 22, (1 if m.floor_ else 0) | (2 if m.in_sight > 0 else 0))
		o.encode_u8(n + 23, int(clampf(m.stam, 0, 1) * 200))
		n += 24
	return o
func _vehs() -> PackedByteArray:
	var o := PackedByteArray()
	var n := 0
	var l := b.vehs.filter(func(v: Vehicle) -> bool: return not v.dead)
	o.resize(l.size() * 26)
	for v: Vehicle in l:
		var p := v.global_position
		var q := v.global_basis.get_rotation_quaternion()
		o.encode_u16(n, v.id)
		o.encode_u8(n + 2, KINDS.find(v.kind))
		o.encode_u8(n + 3, v.side)
		for i in 3: o.encode_s16(n + 4 + i * 2, clampi(int(p[i] * Q), -32000, 32000))
		var qq := [q.x, q.y, q.z, q.w]
		for i in 4: o.encode_s16(n + 10 + i * 2, int(float(qq[i]) * 32000))
		o.encode_u16(n + 18, clampi(int(v.hp), 0, 65000))
		o.encode_u16(n + 20, v.man.id if v.man else 0)
		o.encode_s16(n + 22, clampi(int(v.speed * 50), -32000, 32000))
		o.encode_u16(n + 24, 0)
		n += 26
	return o
# ---------------------------------------------------------------- the guest
func man(id: int) -> Soldier:
	if id <= 0 or b == null: return null
	if by_id.has(id) and is_instance_valid(by_id[id]): return by_id[id]
	for m in b.men:
		if m.id == id:
			by_id[id] = m
			return m
	return null
func veh(id: int) -> Vehicle:
	for v in b.vehs: if v.id == id: return v
	return null
func arrived() -> void:  # the guest has built its world
	for m in b.men:
		m.puppet = true
		m.brain = null
	send("ready", [], 1, true)
func ask(what: String, at: int, mate: Soldier) -> String:
	var c := what if Data.CLASSES.has(what) else b.me.cls
	var g: Dictionary = G.prog.load.get(what if not Data.VEH.has(what) else c, {}).duplicate()
	g["skin"] = G.prog.skin.get(c, "")
	send("go", [what, at, mate.id if mate else 0, g], 1, true)
	asked = 1.5
	return ""
func input(s: Soldier) -> void:
	taps |= s.btn
	t_in -= get_process_delta_time()
	if t_in > 0: return
	t_in = 0.033
	var l := s.look_p if s.look_p.is_finite() else s.eye() + s.fwd() * 100.0
	send("in", [s.mv.x, s.mv.y, s.yaw, s.pitch, taps, l.x, l.y, l.z, s.global_position.x, s.global_position.z], 1)
	taps = 0
func _from_host(k: String, d: Variant) -> void:
	match k:
		"hi":
			if d is Array and d.size() > 0 and d[0] is Dictionary and Data.MODES.has(d[0].get("mode", "")) and Data.MAPS.has(d[0].get("map", "")): welcome = d[0]
			return
		"no":
			refused = d[0]
			return
	if b == null or not b.ready_: return
	replay = true
	match k:
		"you":
			_same_numbers(d)
			var m := man(d[0])
			if m:
				my_id = d[0]
				b.me = m
				m.human = true
				m.peer = b.my_peer
				m.puppet = false
				m.name_ = G.cfg.name
				b.pilot.dead_t = 9.0
		"m": _get_men(d)
		"v": _get_vehs(d)
		"b":
			for i in range(0, d.size() - 10, 11):
				var w := man(int(d[i + 6]))
				if w and w == b.me and w.veh == null: continue
				var x := b.bolt(Vector3(d[i], d[i + 1], d[i + 2]), Vector3(d[i + 3], d[i + 4], d[i + 5]), w, 0, 0, Color.hex(int(d[i + 7]) << 8 | 255), d[i + 8], d[i + 9])
				x.smoke = d[i + 10] > 0
				if w and w.rig: w.rig.kick = 1.0
				if b.near_cam(x.p, 90): b.snd.at("shot0" if w == null or w.veh == null and w.g().get("snd", "") == "" else "cannon" if w.veh and d[i + 8] > 0 else str(w.g().get("snd", "shot1")), x.p, -4, randf_range(0.92, 1.08))
		"own":
			var m := b.me
			if m:
				m.cd = d[0]
				m.cdm = d[1]
				m.ult = d[2]
				m.bp = d[3]
				m.wait_t = d[4]
				if d[5] < m.hp and not m.dead:
					m.hurt_t = 0.0
					m.flash = 1.0
				m.hp = d[5]
				m.extra = d[6]
				m.hpmax = d[8]
		"st": _state(d)
		"pay":
			if b.me:
				b.hud.gain(d[0], d[1])
				Prog.xp(b.me, d[1])
		"deny":
			asked = 0.0
			b.hud.deploy.msg.text = d[0]
		"e": _event(d[0], d[1])
	replay = false
func _get_men(d: PackedByteArray) -> void:
	for n in range(0, d.size() - 23, 24):
		var m := man(d.decode_u16(n))
		if m == null or m.dead: continue
		var p := Vector3(d.decode_s16(n + 2), d.decode_s16(n + 4), d.decode_s16(n + 6)) / Q
		var f := d.decode_u8(n + 20)
		for i in 8: if f & (1 << i): m.st[FLAGS[i]] = maxf(m.st.get(FLAGS[i], 0.0), 0.15)
		if d.decode_u8(n + 22) & 2: m.in_sight = 0.3
		if m == b.me:
			if m.veh == null and m.global_position.distance_to(p) > 3.0:
				m.global_position = p
				m.np = p
			continue
		m.np = p
		m.nv = Vector3(d.decode_s8(n + 8), d.decode_s8(n + 9), d.decode_s8(n + 10)) / 6.0
		m.yaw = d.decode_s16(n + 11) / 10000.0
		m.pitch = d.decode_s8(n + 13) / 80.0
		m.was = m.btn
		m.btn = d.decode_u16(n + 14)
		var h := float(d.decode_u16(n + 16))
		if h < m.hp - 1: m.flash = 1.0
		m.hp = h
		m.mv = Vector2(d.decode_s8(n + 18), d.decode_s8(n + 19)) / 100.0
		m.roll_t = d.decode_u8(n + 21) / 200.0 * 0.62
		m.floor_ = d.decode_u8(n + 22) & 1 != 0
		m.stam = d.decode_u8(n + 23) / 200.0
func _get_vehs(d: PackedByteArray) -> void:
	var seen := {}
	for n in range(0, d.size() - 25, 26):
		var id := d.decode_u16(n)
		seen[id] = true
		var p := Vector3(d.decode_s16(n + 4), d.decode_s16(n + 6), d.decode_s16(n + 8)) / Q
		var q := Quaternion(d.decode_s16(n + 10), d.decode_s16(n + 12), d.decode_s16(n + 14), d.decode_s16(n + 16)).normalized()
		var v := veh(id)
		if v == null:
			v = b.add_veh(KINDS[mini(d.decode_u8(n + 2), 8)], d.decode_u8(n + 3), p, q.get_euler().y)
			v.id = id
			v.quaternion = q
		v.puppet = true
		if v.dead: continue
		v.np = p
		v.nq = q
		v.hp = d.decode_u16(n + 18)
		v.speed = d.decode_s16(n + 22) / 50.0
		var m := man(d.decode_u16(n + 20))
		if v.man and v.man != m: v.leave(v.man, true)
		if m and v.man == null and not m.dead:
			if m.veh: m.veh.leave(m, true)
			v.enter(m)
	for i in range(b.vehs.size() - 1, -1, -1):
		var v := b.vehs[i]
		if not seen.has(v.id) and not v.dead:
			if v.man: v.leave(v.man, true)
			b.vehs.remove_at(i)
			v.queue_free()
func _state(d: Array) -> void:
	var r := b.rules
	if d[13] != b.map.id: return
	for i in 12:
		var k: String = ["score", "lives", "stage", "zone", "zone_t", "time", "wave", "ship", "att", "txt", "goal_", "posts"][i]
		r.set(k, d[i])
	for q: Array in d[12]:
		var m := man(q[0])
		if m == null: continue
		if m != b.me: m.name_ = q[1]
		m.kills = q[2]
		m.deaths = q[3]
		m.assists = q[4]
		m.score = q[5]
	for q: Array in d[14]:
		var v := veh(q[0])
		if v: for i in mini(v.parts.size(), q[1].size()): v.parts[i].hp = q[1][i]
func _event(k: String, d: Array) -> void:
	match k:
		"s":
			var m := man(d[0])
			if m == null: return
			if m.veh: m.veh.leave(m, true)
			m.gear = {"gun": d[4], "mods": d[5], "cards": d[6], "skin": d[7]}
			m.spawn(d[1], d[2], d[3])
			if m == b.me: asked = 0.0
			else: m.name_ = d[8]
		"k":
			var m := man(d[0])
			if m and not m.dead:
				m.velocity = d[4]
				m.die(man(d[1]), d[4] * 0.1, d[3], d[2])
		"t":
			var w := man(d[3])
			if w and w.rig: b.throw_(d[0], d[1], d[2], w, d[4])
		"g":
			var w := man(d[3])
			if w: b.gadget(d[0], d[1], d[2], w, d[4])
		"a": b.arc(d[0], d[1], d[2])
		"x":
			var m := man(d[0])
			if m and m != b.me and m.rig: m.rig.play(d[1], d[2])
		"w":
			var v := veh(d[0])
			if v and not v.dead: v.wreck()
		"p": if d[0] >= 0 and d[0] < b.map.props.size() and not b.map.props[d[0]].gone: b.map.props[d[0]].burst(null)
		"broken":
			for i: int in d: if i < b.map.props.size() and not b.map.props[i].gone: b.map.props[i].burst(null)
		"m": _go(d[0])
		"o": b.finish(d[0])
func _same_numbers(d: Array) -> void:  # who joins late has counted differently: take the numbers of the host
	if d.size() < 3: return
	by_id.clear()
	for i in mini(b.men.size(), d[1].size()): b.men[i].id = d[1][i]
	var n := 0
	for i in range(b.vehs.size()):
		var v := b.vehs[i]
		if v.k == "ship" and n < d[2].size():
			v.id = d[2][n]
			n += 1
		else: v.id = -1 - i  # not one of the host's, goes with the next news
func _go(to: String) -> void:
	if not Data.MAPS.has(to): return
	b.hud.fade(true)
	b.ready_ = false
	for m in b.men:
		if m.veh: m.veh.leave(m, true)
		m.dead = true
		m.collision_layer = 0
		m.visible = false
		m.dead_t = 9.0
	await b.load_map(to)
	if b == null or not is_inside_tree(): return
	b.ready_ = true
	b.rules._posts()
	b.pilot.died(null)
	b.hud.fade(false)
	send("ready", [], 1, true)
func guest() -> bool: return not host and not replay
