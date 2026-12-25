class_name Lobby
# Finding open battles in the same network: a call goes out, hosts answer.
const FIND := 47811
static func find(n: Node) -> Array:
	var u := PacketPeerUDP.new()
	u.set_broadcast_enabled(true)
	if u.bind(0) != OK: return []
	for ip: String in ["255.255.255.255", "127.0.0.1"]:
		u.set_dest_address(ip, FIND)
		u.put_packet("SPACEWARS?".to_utf8_buffer())
	var out := []
	for i in 25:
		await n.get_tree().create_timer(0.06).timeout
		while u.get_available_packet_count() > 0:
			var d: Variant = bytes_to_var(u.get_packet())
			if d is Dictionary and d.has("mode") and Data.MODES.has(d.mode) and Data.MAPS.has(d.get("map", "")):
				var ip := u.get_packet_ip()
				if not out.any(func(q: Dictionary) -> bool: return q.port == d.get("port", 0) and q.name == d.get("name", "")): out.append({"ip": ip, "name": str(d.get("name", "?")).left(16), "mode": d.mode, "map": d.map, "people": int(d.get("people", 1)), "port": d.get("port", 0)})
	u.close()
	return out
