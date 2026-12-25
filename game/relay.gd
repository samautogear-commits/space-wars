class_name Relay
# The line to the meeting point: lobbies are listed there, and what the players send goes through it. Nobody sees another one's internet address.
const PLACE := "https://raw.githubusercontent.com/samautogear-commits/space-wars/server/address.json"
static var test_url := ""
static var known := ""
static var known_t := -1e9
var ws := WebSocketPeer.new()
var news: Array = []   # control words
var mail: Array = []   # [from, bytes]
var host := false
static func address(n: Node) -> String:  # where the meeting point is today, "" = closed
	if test_url != "": return test_url
	if G.testing(): return ""
	if Time.get_ticks_msec() - known_t < 45000.0: return known
	var h := HTTPRequest.new()
	h.timeout = 12.0
	h.body_size_limit = 4096
	n.add_child(h)
	var u := ""
	if h.request(PLACE) == OK:
		var r: Array = await h.request_completed
		if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: print("INFO address answer ", r[0], " ", r[1])
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			var d: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
			if d is Dictionary and RegEx.create_from_string("^wss://[a-z0-9-]+\\.trycloudflare\\.com$").search(str(d.get("url", ""))): u = d.url
	if is_instance_valid(h): h.queue_free()
	known = u
	known_t = Time.get_ticks_msec() - (0.0 if u != "" else 40000.0)  # after a miss ask again soon
	return u
func open(url: String) -> bool:
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	ws.max_queued_packets = 4096
	return ws.connect_to_url(url) == OK
func alive() -> bool: return ws.get_ready_state() == WebSocketPeer.STATE_OPEN
func dead() -> bool: return ws.get_ready_state() == WebSocketPeer.STATE_CLOSED
func tell(d: Dictionary) -> void: if alive(): ws.send_text(JSON.stringify(d))
func put(to: int, safe: bool, d: PackedByteArray) -> void:
	if not alive() or not safe and ws.get_current_outbound_buffered_amount() > 65536: return
	var o := PackedByteArray()
	o.resize(5)
	o.encode_u32(0, to)
	o.encode_u8(4, 1 if safe else 0)
	o.append_array(d)
	ws.send(o)
func poll() -> void:
	ws.poll()
	while ws.get_available_packet_count() > 0:
		var p := ws.get_packet()
		if ws.was_string_packet():
			var d: Variant = JSON.parse_string(p.get_string_from_utf8())
			if d is Dictionary: news.append(d)
		elif p.size() > 5: mail.append([p.decode_u32(0), p.slice(5)])
static var leaving: Array = []  # [line, until when]: a goodbye needs a moment to get through
func close() -> void:
	tell({"t": "bye"})
	ws.close()
	leaving.append([ws, Time.get_ticks_msec() + 3000])
static func tidy() -> void:
	for i in range(leaving.size() - 1, -1, -1):
		var w: WebSocketPeer = leaving[i][0]
		w.poll()
		if w.get_ready_state() == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() > leaving[i][1]: leaving.remove_at(i)
static func lobbies(n: Node) -> Variant:  # Array of open lobbies, or null when the meeting point is closed
	var u := await address(n)
	if u == "": return null
	var r := Relay.new()
	if not r.open(u): return null
	var asked := false
	for i in 120:
		if not is_instance_valid(n) or not n.is_inside_tree(): break
		await n.get_tree().create_timer(0.05).timeout
		r.poll()
		if r.dead(): break
		if r.alive() and not asked:
			asked = true
			r.tell({"t": "list"})
		for d: Dictionary in r.news:
			if d.get("t", "") == "list" and d.get("l") is Array:
				r.close()
				return d.l
	r.close()
	return null
