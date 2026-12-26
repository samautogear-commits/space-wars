class_name Snd extends Node
# Everything one hears: sounds with a place, a quiet war far away, wind and rain, music that follows the fight, and voices.
const POOL := 40
static var files := {}
var three: Array[AudioStreamPlayer3D] = []
var ti := 0
var prio := []
var amb: AudioStreamPlayer
var far_t := 2.0
var mus: Array[AudioStreamPlayer] = []
var talk: Array = []        # [key, who, name, text] waiting
var voice: AudioStreamPlayer
var voice3: AudioStreamPlayer3D
var talk_t := 0.0
var speaker: Soldier
var mode := "calm"
var last := {}
var heat := 0.0
var clock := 0.0
static func get_(k: String) -> AudioStream:
	if files.has(k): return files[k]
	var s: AudioStream = null
	for e: String in ["ogg", "wav"]:
		var p := "res://sound/%s.%s" % [k, e]
		if ResourceLoader.exists(p):
			s = load(p)
			if s is AudioStreamWAV and (k.begins_with("loop_") or k.begins_with("amb_") or k in ["mus_calm", "mus_war", "mus_menu"]):
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_begin = 0
				s.loop_end = int(s.get_length() * s.mix_rate)
			break
	files[k] = s
	return s
static func buses() -> void:
	for n: String in ["Music", "Sfx", "Voice", "Room"]:
		if AudioServer.get_bus_index(n) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		if n == "Room": AudioServer.set_bus_send(AudioServer.bus_count - 1, "Sfx")
	var r := AudioServer.get_bus_index("Room")
	if AudioServer.get_bus_effect_count(r) == 0:
		var v := AudioEffectReverb.new()
		v.room_size = 0.5
		v.wet = 0.16
		v.damping = 0.6
		AudioServer.add_bus_effect(r, v)
	var m := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(m) == 0:
		var l := AudioEffectHardLimiter.new()
		l.ceiling_db = -0.8
		AudioServer.add_bus_effect(m, l)
	volumes()
static func volumes() -> void:
	for a: Array in [["Master", "master"], ["Music", "music"], ["Sfx", "sfx"], ["Voice", "voice"]]:
		var i := AudioServer.get_bus_index(a[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(G.cfg[a[1]]) if not G.testing() else 0.0)))
func _ready() -> void:
	buses()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Room"
		p.unit_size = 9.0
		p.max_distance = 260
		p.attenuation_filter_cutoff_hz = 9000
		p.attenuation_filter_db = -14
		add_child(p)
		three.append(p)
		prio.append(0.0)
	amb = AudioStreamPlayer.new()
	amb.bus = "Sfx"
	add_child(amb)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -60
		add_child(p)
		mus.append(p)
	voice = AudioStreamPlayer.new()
	voice.bus = "Voice"
	add_child(voice)
	voice3 = AudioStreamPlayer3D.new()
	voice3.bus = "Voice"
	voice3.unit_size = 16
	voice3.max_distance = 90
	add_child(voice3)
func at(k: String, p: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := get_(k)
	if s == null: return
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(p) if cam else 0.0
	if k in ["boom1", "boom2"]: db -= 8.0  # blasts must not cover everything else
	var big := k in ["boom1", "boom2", "cannon", "horn", "stomp"]
	if d > (240 if big else 95): return
	if clock - float(last.get(k, -1.0)) < 0.025 and d > 8: return  # not the same thing twenty times at once
	last[k] = clock
	var w := db + 20.0 - d * (0.12 if big else 0.4)
	for i in 12:
		ti = (ti + 1) % POOL
		if not three[ti].playing or prio[ti] < w - 4: break
	var q := three[ti]
	if q.playing and prio[ti] > w + 6: return
	prio[ti] = w
	q.stream = s
	q.global_position = p
	q.volume_db = db
	q.max_db = -6.0 if k in ["boom1", "boom2"] else 3.0
	q.unit_size = 24.0 if big else 9.0
	q.pitch_scale = maxf(0.1, pitch * lerpf(1.0, Engine.time_scale, 0.4))
	q.play()
func ui(k: String, db := -6.0) -> void:
	var p := voice.get_parent().get_node_or_null("Ui") as AudioStreamPlayer
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "Ui"
		p.bus = "Sfx"
		p.max_polyphony = 4
		add_child(p)
	p.stream = get_(k)
	p.volume_db = db
	if p.stream: p.play()
func loop(k: String, n: Node3D, r: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = get_("loop_" + k)
	p.bus = "Sfx"
	p.unit_size = 7
	p.max_distance = maxf(r * 3.0, 60)
	p.volume_db = -6
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
	n.add_child(p)
	if p.stream: p.play()
	return p
func place(m: Map) -> void:
	var s := get_("amb_" + {"frost": "wind", "jungle": "jungle", "desert": "wind", "lava": "lava", "city": "rain", "coast": "sea", "temple": "jungle", "cruiser": "ship", "yard": "ship", "space": "ship"}[m.id] as String)
	amb.stream = s
	amb.volume_db = -11
	if s: amb.play()
	music("calm")
func music(m: String) -> void:
	mode = m
	if m in ["win", "lose", "menu"]:
		mus[2].stream = get_("mus_" + m)
		mus[2].volume_db = 0
		if mus[2].stream: mus[2].play()
	else:
		for i in 2:
			mus[i].stream = get_(["mus_calm", "mus_war"][i])
			if mus[i].stream and not mus[i].playing: mus[i].play()
func say(k: String, who: Soldier, nm: String, text: String) -> void:
	if talk.size() > 2 or who and (talk_t > 0 or talk.size() > 0): return
	talk.append([k, who, nm, text])
func hush() -> void:
	talk.clear()
	voice.stop()
	voice3.stop()
	talk_t = 0
func tick(dt: float) -> void:
	clock += dt
	talk_t -= dt
	if speaker and is_instance_valid(speaker) and speaker.rig:
		speaker.rig.talk = 1.0 if talk_t > 0 else 0.0
		voice3.global_position = speaker.eye()
	if talk_t <= 0 and talk.size() > 0:
		var l: Array = talk.pop_front()
		var s := get_("v/" + l[0])
		talk_t = (s.get_length() if s else 1.0 + l[3].length() * 0.055) + 0.35
		speaker = l[1]
		if s and G.cfg.speak:
			if speaker:
				voice3.stream = s
				voice3.global_position = speaker.eye()
				voice3.play()
			else:
				voice.stream = s
				voice.play()
		if G.b and G.b.hud: G.b.hud.caption(l[2], l[3], talk_t)
	var b := G.b
	if b == null: return
	heat = lerpf(heat, clampf(b.loud * 1.6 + (0.3 if b.me and not b.me.dead and b.me.hurt_t < 4 else 0.0), 0, 1), 1.0 - exp(-dt * 0.5))
	var end := mode in ["win", "lose", "menu"]
	for i in 2:
		var t := -60.0 if end else linear_to_db(maxf(0.001, (1.0 - heat * 0.8) * 0.75 if i == 0 else heat))
		mus[i].volume_db = lerpf(mus[i].volume_db, t - (6.0 if talk_t > 0 else 0.0), 1.0 - exp(-dt * 1.5))
	far_t -= dt
	if far_t < 0 and b.map and not b.map.id in ["space"]:  # the war goes on behind the hills
		far_t = randf_range(1.0, 5.0)
		var c := b.cam.global_position
		var a := randf() * TAU
		at(["far1", "far2", "flyby"].pick_random(), c + Vector3(cos(a), 0.2, sin(a)) * 60.0, -8, randf_range(0.8, 1.15))
