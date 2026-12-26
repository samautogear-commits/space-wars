class_name Updater extends Node
# The Update button: asks GitHub for the newest version, brings it, checks it, puts it in its own folder beside this one, closes the game and opens the new one.
const REPO := "samautogear-commits/space-wars"
const TAKE := ["GalacticOverrun.exe", "GalacticOverrun.pck", "GUIDE.txt", "CREDITS.txt"]
var say := ""          # what the menu shows
var part := -1.0       # 0 to 1 while something comes in, below 0 otherwise
var busy := false
var ready_exe := ""    # installed, waits for the end of the battle
var now_v := ""        # for tests: another version than the real one
var where := ""        # for tests: another folder
var launch := []       # for tests: what the new game is started with
var stall := 45000     # milliseconds without a single byte
var h: HTTPRequest
var size_ := 0
var t0 := 0
var th: Thread
var th_say := ""
func version() -> String: return now_v if now_v != "" else str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
static func newer(a: String, b: String) -> bool:  # is a newer than b
	var x := a.split(".")
	var y := b.split(".")
	for i in 3:
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
static func plain(v: String) -> bool:
	var r := RegEx.create_from_string("^\\d{1,4}\\.\\d{1,4}\\.\\d{1,4}$")
	return r.search(v) != null
func start() -> void:
	if busy: return
	busy = true
	await _run()
	busy = false
	part = -1.0
func _ask(url: String, file := "") -> Array:
	h = HTTPRequest.new()
	h.use_threads = false  # a thread that waits for a dead line would hold the whole game
	h.download_chunk_size = 1 << 20
	h.max_redirects = 8
	h.accept_gzip = false
	h.timeout = 0.0 if file != "" else 20.0
	if file != "": h.download_file = file
	add_child(h)
	var e := h.request(url, ["User-Agent: GalacticOverrun-Updater", "Accept: application/vnd.github+json" if file == "" else "Accept: application/octet-stream"])
	var r: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
	if e == OK:
		var got := []
		h.request_completed.connect(func(a: int, b: int, c: PackedStringArray, d: PackedByteArray) -> void: got.append([a, b, c, d]))
		var seen := -1
		var at := Time.get_ticks_msec()
		while got.is_empty():
			await get_tree().process_frame
			if h.get_downloaded_bytes() != seen:
				seen = h.get_downloaded_bytes()
				at = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - at > stall:  # nothing comes any more: do not wait for ever
				h.cancel_request()
				break
		if not got.is_empty(): r = got[0]
	h.queue_free()
	h = null
	return r
func _run() -> void:
	say = "Asking GitHub ..."
	var r := await _ask("https://api.github.com/repos/%s/releases/latest" % REPO)
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		say = "GitHub does not answer. Check the internet and try again." if r[1] != 403 else "GitHub asks for a break. Try again in an hour."
		return
	var d: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if not d is Dictionary: 
		say = "The answer of GitHub could not be read."
		return
	var v := str(d.get("tag_name", "")).trim_prefix("v")
	if not plain(v) or not newer(v, version()):
		say = "You have the newest version, %s." % version()
		return
	var a := {}
	for q: Variant in d.get("assets", []): if q is Dictionary and q.get("name", "") == "GalacticOverrun-%s.zip" % v: a = q
	var url := str(a.get("browser_download_url", ""))
	var sum := str(a.get("digest", ""))
	if not url.begins_with("https://github.com/%s/releases/download/" % REPO) or not sum.begins_with("sha256:"):
		say = "Version %s is not complete on GitHub yet. Try again later." % v
		return
	var to := where if where != "" else OS.get_executable_path().get_base_dir().get_base_dir()
	if not _can_write(to): to = OS.get_user_data_dir() + "/versions"
	DirAccess.make_dir_recursive_absolute(to)
	var home := to + "/GalacticOverrun-" + v
	if not FileAccess.file_exists(home + "/GalacticOverrun.exe") or not FileAccess.file_exists(home + "/GalacticOverrun.pck"):
		size_ = int(a.get("size", 0))
		var disk := DirAccess.open(to)
		if disk and disk.get_space_left() < size_ * 3:
			say = "Not enough room on the disk. %d MB are needed." % (size_ * 3 / 1000000)
			return
		var zip := OS.get_user_data_dir() + "/update.zip"
		t0 = Time.get_ticks_msec()
		part = 0.0
		say = "Bringing version %s ..." % v
		r = await _ask(url, zip)
		part = 1.0
		if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
			DirAccess.remove_absolute(zip)
			say = "The download broke off. Press Update to try again."
			return
		say = "Checking and installing version %s ..." % v
		th = Thread.new()
		th.start(_unpack.bind(zip, sum.trim_prefix("sha256:").to_lower(), home, v))
		while th.is_alive(): await get_tree().process_frame
		var bad: String = th.wait_to_finish()
		th = null
		DirAccess.remove_absolute(zip)
		if bad != "":
			say = bad
			return
	ready_exe = home + "/GalacticOverrun.exe"
	say = "Version %s is installed." % v
	if where == "" and OS.has_feature("template"): _icon(home, v)
	while G.main.b != null or G.main.load_ != null: await get_tree().process_frame  # never in the middle of a battle
	say = "Opening version %s ..." % v
	await get_tree().create_timer(1.0).timeout
	G.save_all()  # before the new game reads it
	if OS.create_process(ready_exe, launch) <= 0:
		say = "Version %s is installed but did not open. It is in %s" % [v, home]
		return
	if not G.testing(): get_tree().quit()
static func _can_write(p: String) -> bool:
	var t := p + "/.sw_try"
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null: return false
	f.close()
	DirAccess.remove_absolute(t)
	return true
static func _unpack(zip: String, sum: String, home: String, v: String) -> String:  # runs beside the game
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	var f := FileAccess.open(zip, FileAccess.READ)
	if f == null: return "The download could not be read."
	while f.get_position() < f.get_length(): c.update(f.get_buffer(4194304))
	f.close()
	if c.finish().hex_encode() != sum: return "The download was damaged. Press Update to try again."
	var z := ZIPReader.new()
	if z.open(zip) != OK: return "The download could not be opened."
	var tmp := home + ".new"
	DirAccess.make_dir_recursive_absolute(tmp)
	var n := 0
	for p in z.get_files():
		var q := p.replace("\\", "/")
		var nm := q.get_file()
		if q != "GalacticOverrun/" + nm or not (nm in TAKE or nm == "GalacticOverrun-%s.ico" % v): continue  # only these, only from the top
		var o := FileAccess.open(tmp + "/" + nm, FileAccess.WRITE)
		if o == null: return "The new version could not be written to the disk."
		var d := z.read_file(p)
		if d.is_empty() or not o.store_buffer(d): return "The new version could not be written to the disk."
		o.close()
		if nm in ["GalacticOverrun.exe", "GalacticOverrun.pck"]: n += 1
	z.close()
	if n < 2: return "The new version is not complete."
	if DirAccess.dir_exists_absolute(home): return "The folder %s is in the way." % home
	return "" if DirAccess.rename_absolute(tmp, home) == OK else "The new version could not be put in its place."
func _icon(home: String, v: String) -> void:  # desktop icons that open this version open the new one from now on
	OS.set_environment("SW_OLD", OS.get_executable_path().replace("/", "\\"))
	OS.set_environment("SW_NEW", ready_exe.replace("/", "\\"))
	OS.set_environment("SW_ICO", (home + "/GalacticOverrun-%s.ico" % v).replace("/", "\\") if FileAccess.file_exists(home + "/GalacticOverrun-%s.ico" % v) else ready_exe.replace("/", "\\"))
	OS.set_environment("SW_V", v)
	var s := "$k=[Environment]::GetFolderPath('Desktop'); $w=New-Object -ComObject WScript.Shell; $o=@(Get-ChildItem $k -Filter 'Galactic Overrun*.lnk' | Where-Object { $w.CreateShortcut($_.FullName).TargetPath -eq $env:SW_OLD }); if($o.Count){ $p=Join-Path $k ('Galactic Overrun '+$env:SW_V+'.lnk'); $l=$w.CreateShortcut($p); $l.TargetPath=$env:SW_NEW; $l.WorkingDirectory=Split-Path $env:SW_NEW; $l.IconLocation=$env:SW_ICO+',0'; $l.Description='Galactic Overrun '+$env:SW_V; $l.Save(); if(Test-Path $p){ $o | Where-Object { $_.FullName -ne $p } | ForEach-Object { Remove-Item $_.FullName } } }"
	OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", s])
func _process(_dt: float) -> void:
	if h and h.download_file != "" and size_ > 0:
		var n := h.get_downloaded_bytes()
		part = clampf(float(n) / size_, 0, 1)
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var left := int(t / maxf(part, 0.001) - t) if part > 0.01 else 0
		say = "Bringing the new version: %d %%   %d of %d MB%s" % [part * 100, n / 1000000, size_ / 1000000, "   about %d s left" % left if left > 0 else ""]
