class_name Lobby
# Finding open battles in the same network: a call goes out, hosts answer.
const FIND := 47811
static var far_only := false  # for tests: as if the others lived in another house
static func find(n: Node) -> Array:
	if far_only: return []
	var u := PacketPeerUDP.new()
	u.set_broadcast_enabled(true)
	if u.bind(0) != OK: return []
	for ip: String in ["255.255.255.255", "127.0.0.1"]:
		u.set_dest_address(ip, FIND)
		u.put_packet("GALACTICOVERRUN?".to_utf8_buffer())
	var out := []
	for i in 25:
		await n.get_tree().create_timer(0.06).timeout
		while u.get_available_packet_count() > 0:
			var raw := u.get_packet()
			var d: Variant = bytes_to_var(raw) if raw.size() > 4 and raw.size() < 2000 else null
			var q := plain(d)
			if q.is_empty() or out.any(func(o: Dictionary) -> bool: return o.code == q.code): continue
			q.ip = u.get_packet_ip()
			q.id = 0
			out.append(q)
	u.close()
	return out
static func plain(d: Variant) -> Dictionary:  # what a stranger says about a lobby, only if it makes sense
	if not d is Dictionary or not Data.MODES.has(d.get("mode", "")) or not Data.MAPS.has(d.get("map", "")): return {}
	var o := {"ip": "", "id": 0, "name": str(d.get("name", "?")).strip_escapes().left(16), "mode": d.mode, "map": d.map, "code": str(d.get("code", ""))}
	for q: Array in [["people", 1], ["max", 16], ["ver", 1], ["id", 0]]:
		var x: Variant = d.get(q[0], q[1])
		o[q[0]] = int(x) if x is float or x is int else q[1]
	return o
static func join_lists(near: Array, wide: Array) -> Array:  # a lobby in the own house stands on both lists, the short way wins
	var out := near.duplicate(true)
	for w: Variant in wide:
		var q := plain(w)
		if q.is_empty(): continue
		var same := out.filter(func(o: Dictionary) -> bool: return o.code == q.code)
		if same.is_empty(): out.append(q)
		else: same[0].id = q.id
	return out
