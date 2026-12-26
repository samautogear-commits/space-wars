class_name Server extends Node
# The meeting point, started with:  GalacticOverrun.exe --headless -- --server
# Keeps the list of open lobbies and hands parcels between a host and its guests. It never looks into them and listens only on this computer.
static var PORT := 47630 if OS.get_environment("SW_PORT") == "" else int(OS.get_environment("SW_PORT"))
const MAX_CLIENTS := 160
const MAX_ROOMS := 60
var tcp := TCPServer.new()
var cl := {}      # number -> {ws, room, host, born, bytes, tick, ok}
var rooms := {}   # number of the host -> {info, guests}
var next := 100
var leaving: Array = []  # [line, until when]
func _ready() -> void:
	var e := tcp.listen(PORT, "127.0.0.1")
	print("SERVER ", "open" if e == OK else "port in use")
	Engine.max_fps = 120
	if e != OK: get_tree().quit(1)
func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	while tcp.is_connection_available():
		var s := tcp.take_connection()
		if cl.size() >= MAX_CLIENTS:
			s.disconnect_from_host()
			continue
		s.set_no_delay(true)
		var w := WebSocketPeer.new()
		w.inbound_buffer_size = 1 << 18
		w.outbound_buffer_size = 1 << 20
		w.max_queued_packets = 2048
		if w.accept_stream(s) != OK: continue
		next += 1
		cl[next] = {"ws": w, "room": 0, "host": false, "born": now, "bytes": 0, "tick": now}
	for i in range(leaving.size() - 1, -1, -1):
		leaving[i][0].poll()
		if leaving[i][0].get_ready_state() == WebSocketPeer.STATE_CLOSED or now > leaving[i][1]: leaving.remove_at(i)
	for id: int in cl.keys():
		if not cl.has(id): continue
		var c: Dictionary = cl[id]
		var w: WebSocketPeer = c.ws
		w.poll()
		var st := w.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED or c.room == 0 and now - c.born > 20000 or c.get("beat", now) < now - 45000:
			_gone(id)
			continue
		if now - c.tick > 1000:
			c.tick = now
			c.bytes = 0
		while w.get_available_packet_count() > 0:
			var p := w.get_packet()
			c.bytes += p.size()
			if c.bytes > (1500000 if c.host else 80000) or p.size() > 70000:  # nobody may flood the others
				_gone(id)
				break
			if w.was_string_packet(): _word(id, c, p)
			else: _parcel(id, c, p)
			if not cl.has(id): break
func _tell(id: int, d: Dictionary) -> void: if cl.has(id): cl[id].ws.send_text(JSON.stringify(d))
static func clean(d: Variant) -> Dictionary:  # only what a list needs, short and plain
	if not d is Dictionary: return {}
	var o := {}
	for k: String in ["name", "mode", "map", "code"]: o[k] = str(d.get(k, "")).strip_edges().strip_escapes().left(24)
	for k: String in ["people", "max", "ver"]:
		var x: Variant = d.get(k, 0)
		o[k] = clampi(int(x), 0, 99999) if x is float or x is int else 0
	return o
func _word(id: int, c: Dictionary, p: PackedByteArray) -> void:
	if p.size() > 2000: return
	var d: Variant = JSON.parse_string(p.get_string_from_utf8())
	if not d is Dictionary: return
	match str(d.get("t", "")):
		"list":
			var l := []
			for r: int in rooms:
				var i: Dictionary = rooms[r].info.duplicate()
				i["id"] = r
				l.append(i)
			_tell(id, {"t": "list", "l": l})
		"open":
			if c.room != 0 or rooms.size() >= MAX_ROOMS: return _tell(id, {"t": "no"})
			c.room = id
			c.host = true
			rooms[id] = {"info": clean(d.get("info")), "guests": []}
			_tell(id, {"t": "open"})
		"beat": c["beat"] = Time.get_ticks_msec()
		"bye": _gone(id)
		"info": if c.host: rooms[id].info = clean(d.get("info"))
		"join":
			var x: Variant = d.get("id", 0)
			var r := int(x) if x is float else 0
			if c.room != 0 or not rooms.has(r) or rooms[r].guests.size() >= 15: return _tell(id, {"t": "no"})
			c.room = r
			rooms[r].guests.append(id)
			_tell(id, {"t": "in"})
		"kick":
			var x: Variant = d.get("id", 0)
			if c.host and x is float and int(x) in rooms[id].guests: _gone(int(x))
func _parcel(id: int, c: Dictionary, p: PackedByteArray) -> void:
	if c.room == 0 or p.size() < 6: return
	var to := p.decode_u32(0)
	var safe := p.decode_u8(4) == 1
	p.encode_u32(0, id if not c.host else 1)
	for g: int in ([c.room] if not c.host else rooms[id].guests.duplicate() if to == 0 else [to] if to in rooms[id].guests else []):
		if not cl.has(g): continue
		var w: WebSocketPeer = cl[g].ws
		var full := w.get_current_outbound_buffered_amount()
		if not safe and full > 100000: continue  # old places are worth nothing, better none than late
		if full > 900000: _gone(g)
		else: w.send(p)
func _gone(id: int) -> void:
	if not cl.has(id): return
	var c: Dictionary = cl[id]
	cl.erase(id)
	c.ws.close()
	leaving.append([c.ws, Time.get_ticks_msec() + 3000])
	if c.host:
		var l: Array = rooms[id].guests
		rooms.erase(id)
		for g: int in l: _gone(g)
	elif rooms.has(c.room):
		rooms[c.room].guests.erase(id)
		_tell(c.room, {"t": "left", "id": id})
