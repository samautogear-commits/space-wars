class_name G
# What every part of the game shares: settings, progress, keys, the mouse, the surfaces.
static var main: Main
static var b: Battle
static var held := false
static var qa := ""
static var cfg := {"quality": 2, "fov": 75.0, "sens": 1.0, "pad_sens": 1.0, "invert": false, "full": 0, "res": 0, "fps": 0, "vsync": true, "upscale": 0, "scale": 1.0, "master": 0.8, "music": 0.55, "sfx": 0.9, "voice": 1.0, "third": true, "subs": true, "speak": true, "shake": 1.0, "bright": 1.0, "diff": 1, "keys": {}, "name": "Commander", "aim_help": true}
static var prog := {"xp": 0, "cls": {}, "hero": {}, "veh": 0, "kills": 0, "wins": 0, "played": 0, "heads": 0, "hkills": 0, "vkills": 0, "posts": 0, "deflect": 0, "ach": [], "load": {}, "skin": {}, "emote": 0, "camp": 0, "coop": 0, "best": 0}
enum {GRASS, FOREST, DIRT, ROCK, SNOW, SAND, ASH, LAVA, MUD, CRACK, ICE, DROCK, LEAF, FERN, TUFT, FIR, BARK, STONE, CLOTH, SKIN, STEEL, HAIR, WHITE, MAIL, HULL, BITS, ARMOR, DECK, GRATE, CONC, CITY, HAZ, HEX, BRUSH, GLYPH, DHULL, SHIP, CARBON}
const TEAM := [Color(0.20, 0.72, 1.0), Color(1.0, 0.20, 0.13)]  # friend and foe on the screen
const BOLT := [Color(0.25, 0.75, 1.0), Color(1.0, 0.22, 0.10)]
# action: [name, key, mouse button, pad button, pad axis (+/-)]
const ACTS := {
	"fwd": ["Forward", KEY_W, 0, -1, -2], "back": ["Back", KEY_S, 0, -1, 2], "left": ["Left", KEY_A, 0, -1, -1], "right": ["Right", KEY_D, 0, -1, 1],
	"jump": ["Jump / fly up", KEY_SPACE, 0, JOY_BUTTON_A, 0], "sprint": ["Sprint / boost", KEY_SHIFT, 0, JOY_BUTTON_LEFT_STICK, 0], "crouch": ["Crouch / fly down", KEY_CTRL, 0, JOY_BUTTON_B, 0], "roll": ["Roll / dodge", KEY_ALT, 0, JOY_BUTTON_DPAD_DOWN, 0],
	"fire": ["Fire / strike", 0, MOUSE_BUTTON_LEFT, -1, 6], "aim": ["Aim / block", 0, MOUSE_BUTTON_RIGHT, -1, 5], "cool": ["Cool the weapon", KEY_R, 0, JOY_BUTTON_X, 0], "melee": ["Punch", KEY_F, 0, JOY_BUTTON_RIGHT_STICK, 0],
	"ab1": ["Ability 1", KEY_Q, 0, JOY_BUTTON_LEFT_SHOULDER, 0], "ab2": ["Ability 2", KEY_E, 0, JOY_BUTTON_Y, 0], "ab3": ["Ability 3", KEY_G, 0, JOY_BUTTON_RIGHT_SHOULDER, 0], "ult": ["Ultimate", KEY_X, MOUSE_BUTTON_MIDDLE, JOY_BUTTON_DPAD_UP, 0],
	"use": ["Use / enter vehicle", KEY_C, 0, JOY_BUTTON_DPAD_LEFT, 0], "view": ["First or third person", KEY_V, 0, JOY_BUTTON_DPAD_RIGHT, 0], "score": ["Scoreboard", KEY_TAB, 0, JOY_BUTTON_BACK, 0], "emote": ["Emote", KEY_B, 0, -1, 0], "squad": ["Squad order", KEY_T, 0, -1, 0], "pause": ["Menu", KEY_ESCAPE, 0, JOY_BUTTON_START, 0]}
static var tex: Texture2DArray
static var nrm: Texture2DArray
static var noi: Texture2D
static var hgt: Texture2DArray
static var n3: Texture3D
static func glob(k: String, v: Variant) -> void: RenderingServer.global_shader_parameter_set(k, v)
static var mats := {}
static func testing() -> bool: return qa != ""
static func hold_mouse(on: bool) -> void:  # the only place that may catch the mouse.  A test never does: it would drag the mouse of whoever sits here
	held = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and not testing() else Input.MOUSE_MODE_VISIBLE
static func load_all() -> void:
	for a: Array in [["user://settings.save", cfg], ["user://progress.save", prog]]:
		if FileAccess.file_exists(a[0]):
			var d: Variant = FileAccess.open(a[0], FileAccess.READ).get_var()
			if d is Dictionary: (a[1] as Dictionary).merge(d, true)
	if int(cfg.get("look_v", 0)) < 110:  # the new picture: start from the chosen quality, old single switches no longer fit
		for k: String in Look.KEYS: cfg.erase(k)
		cfg.look_v = 110
	bind_keys()
static func save_all() -> void:
	for a: Array in [["user://settings.save", cfg], ["user://progress.save", prog]]:
		var f := FileAccess.open(a[0] + ".new", FileAccess.WRITE)
		if f == null: continue
		f.store_var(a[1])
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(a[0] + ".new"), ProjectSettings.globalize_path(a[0]))
static func bind_keys() -> void:
	for a: String in ACTS:
		var d: Array = ACTS[a]
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.25)
		var k: int = cfg.keys.get(a, d[1] if d[1] else -d[2])  # a key, or minus a mouse button
		if k > 0:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(a, e)
		else:
			var e := InputEventMouseButton.new()
			e.button_index = -k as MouseButton
			InputMap.action_add_event(a, e)
		if d[3] >= 0:
			var e := InputEventJoypadButton.new()
			e.button_index = d[3]
			InputMap.action_add_event(a, e)
		if d[4] != 0:
			var e := InputEventJoypadMotion.new()
			e.axis = (absi(d[4]) - 1) as JoyAxis
			e.axis_value = signf(d[4])
			InputMap.action_add_event(a, e)
static func key_name(a: String) -> String:
	var k: int = cfg.keys.get(a, ACTS[a][1] if ACTS[a][1] else -ACTS[a][2])
	if k > 0: return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k as Key)) if DisplayServer.get_name() != "headless" else OS.get_keycode_string(k as Key)
	return ["", "Left mouse", "Right mouse", "Middle mouse", "Wheel up", "Wheel down", "", "", "Mouse 4", "Mouse 5"][clampi(-k, 0, 9)]
static func level(xp: int) -> int: return int(floor(sqrt(xp / 400.0))) + 1
static func level_at(l: int) -> int: return (l - 1) * (l - 1) * 400
static func arr(f: String) -> Texture2DArray:
	var h := FileAccess.open("res://baked/" + f, FileAccess.READ)
	var n := h.get_32()
	var d := h.get_buffer(h.get_length() - 4).decompress(n, FileAccess.COMPRESSION_ZSTD)
	var one := n / 38
	var ims: Array[Image] = []
	var small := Look.v("tex") == 0  # the largest size stays on the disk
	for i in 38: ims.append(Image.create_from_data(512 if small else 1024, 512 if small else 1024, true, Image.FORMAT_BPTC_RGBA, d.slice(i * one + (1048576 if small else 0), i * one + one)))
	var t := Texture2DArray.new()
	t.create_from_images(ims)
	return t
static func load_art() -> void:
	if DisplayServer.get_name() != "headless":
		tex = arr("surf.bin")
		nrm = arr("surfn.bin")
		hgt = arr("surfh.bin")
		var f := FastNoiseLite.new()  # the inside of the clouds: soft swells and round heads
		f.noise_type = FastNoiseLite.TYPE_PERLIN
		f.frequency = 0.05
		f.fractal_octaves = 4
		var soft := f.get_seamless_image_3d(64, 64, 64, false)
		f.noise_type = FastNoiseLite.TYPE_CELLULAR
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		f.frequency = 0.07
		f.fractal_octaves = 3
		var heads := f.get_seamless_image_3d(64, 64, 64, true)
		var both: Array[Image] = []
		for i in 64:
			(soft[i] as Image).convert(Image.FORMAT_L8)
			(heads[i] as Image).convert(Image.FORMAT_L8)
			var a := (soft[i] as Image).get_data()
			var c := (heads[i] as Image).get_data()
			var o := PackedByteArray()
			o.resize(8192)
			for j in 4096:
				o[j * 2] = a[j]
				o[j * 2 + 1] = c[j]
			both.append(Image.create_from_data(64, 64, false, Image.FORMAT_RG8, o))
		var t3 := ImageTexture3D.new()
		t3.create(Image.FORMAT_RG8, 64, 64, 64, false, both)
		n3 = t3
	var im := Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://baked/noise.dat"))
	im.generate_mipmaps()
	noi = ImageTexture.create_from_image(im)
static func mat(n: String, own := false) -> ShaderMaterial:
	if mats.has(n) and not own: return mats[n]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("nrm", nrm)
	m.set_shader_parameter("hgt", hgt)
	m.set_shader_parameter("noi", noi)
	if not own: mats[n] = m
	return m
