class_name Cine extends CanvasLayer
# Small films: the people of the story talk to each other in the place where the battle will be.
var c := Control.new()
var line := ["", ""]
var skip := false
var a := 0.0
signal next
func _ready() -> void:
	layer = 15
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	c.draw.connect(func() -> void:
		var S := c.size
		var h := S.y * 0.11
		c.draw_rect(Rect2(0, 0, S.x, h), Color.BLACK)
		c.draw_rect(Rect2(0, S.y - h, S.x, h), Color.BLACK)
		Ui.text(c, Vector2(S.x / 2, S.y - h + 34), line[0], 16, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
		Ui.text(c, Vector2(S.x / 2, S.y - h + 66), line[1], 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		Ui.text(c, Vector2(S.x - 30, h - 20), "Space: next    Esc: skip", 14, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT))
func _process(_dt: float) -> void: c.queue_redraw()
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		skip = true
		next.emit()
	elif e.is_action_pressed("jump") or e.is_action_pressed("ui_accept"): next.emit()
	else: return
	get_viewport().set_input_as_handled()
func play(b: Battle, l: Array, key: String) -> void:
	b.pilot.free = true
	b.quiet = true
	G.hold_mouse(false)
	var cast := {}
	var i := 0
	for q: Array in l:
		var k := ""
		for h: String in Data.HEROES: if Data.HEROES[h].n.begins_with(q[0]) or q[0] == "Rhule" and h == "rhule": k = h
		if k == "" and q[0] == "Commander": k = "officer"
		if k != "" and not cast.has(k): cast[k] = null
	var mid := Vector3(0, 0, 0) if b.map.flying else b.rules.drop(0, b.map.bases[0] * 0.8, 6.0)
	var st := Node3D.new()
	b.add_child(st)
	st.global_position = mid
	var n := cast.size()
	for k: String in cast:
		var r := Rig.new()
		st.add_child(r)
		var h := k if Data.HEROES.has(k) else ""
		r.build({"side": Data.HEROES[k].side if h != "" else 0, "cls": "officer" if h == "" else "", "hero": h})
		var o := Kit.outfit(Data.HEROES[k].wp if h != "" else "argent", 0, h)
		r.arm(o[0], o[1])
		r.sprint = 0.0
		var an := (i - (n - 1) * 0.5) * 1.5 + 0.2
		r.position = Vector3(sin(an) * 1.5, 0, cos(an) * 1.5)
		if not b.map.flying: r.global_position.y = b.ground(r.global_position + Vector3.UP * 2)
		r.rotation.y = an
		cast[k] = r
		i += 1
	i = 0
	for q: Array in l:
		if skip: break
		line = q
		var r: Rig = null
		for k: String in cast: if (Data.HEROES[k].n if Data.HEROES.has(k) else "Commander").begins_with(q[0]) or q[0] == "Rhule" and k == "rhule": r = cast[k]
		var s := Snd.get_("v/%s_%d" % [key, i])
		var ln := (s.get_length() if s else 1.4 + str(q[1]).length() * 0.06) + 0.7
		if s and G.cfg.speak:
			b.snd.voice.stream = s
			b.snd.voice.play()
		var done := [false]
		var f := func() -> void: done[0] = true
		next.connect(f, CONNECT_ONE_SHOT)
		var u := 0.0
		var sd := 1.0 if i % 2 == 0 else -1.0
		while u < ln and not done[0] and not skip and is_instance_valid(b):
			var dt := get_process_delta_time()
			u += dt
			for k: String in cast:
				var x: Rig = cast[k]
				x.talk = 1.0 if x == r and u < ln - 0.7 else 0.0
				x.tick(dt)
			b.cam.fov = 34 if r else 55
			if r:
				var hd := r.global_position + Vector3(0, 1.55 * r.S, 0)
				var fw := -r.global_basis.z
				b.cam.look_at_from_position(hd + (fw.rotated(Vector3.UP, sd * (0.5 + u * 0.02))) * (1.75 - u * 0.03) + Vector3.UP * 0.05, hd + r.global_basis.x * 0.12 * sd)
			else:
				var o := b.map.bases[0] * 0.5
				var p := o + Vector3(sin(0.6 + u * 0.05 + i) * 85, 30 + u, cos(0.6 + u * 0.05 + i) * 85) if not b.map.inside or b.map.id == "yard" else Vector3(2 + u * 0.3, 3.4, 14 - u * 0.5)
				if b.map.flying: p = Vector3(70 + u * 4, 40, 680 - u * 4)
				b.cam.look_at_from_position(p, Vector3(0, 4, 0) if not b.map.flying else Vector3(0, 0, 780))
			await get_tree().process_frame
		if next.is_connected(f): next.disconnect(f)
		b.snd.voice.stop()
		i += 1
	st.queue_free()
	b.pilot.free = false
	b.quiet = false
