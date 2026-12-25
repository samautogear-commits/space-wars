class_name Beep
# Small sounds of the menus.
static var p: AudioStreamPlayer
static func go(k: String) -> void:
	if G.main == null: return
	if p == null or not is_instance_valid(p):
		p = AudioStreamPlayer.new()
		p.bus = "Sfx"
		p.max_polyphony = 5
		p.volume_db = -9
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		G.main.add_child(p)
	p.stream = Snd.get_(k)
	if p.stream: p.play()
