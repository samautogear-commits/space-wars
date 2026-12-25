extends SceneTree
# joins the natural surfaces (from Drakvarn) and the new sci-fi ones (tools/tex.ps1) into game/baked/surf.bin and surfn.bin.   Godot --headless --path game -s ../tools/texpack.gd
const S := 512
const OLD := [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 15, 27, 62, 46, 56, 54, 55, 32, 36, 30, 37, 51, 38]
const NEW := 14
func _init() -> void:
	var here := ProjectSettings.globalize_path("res://../")
	for f: String in ["tex", "nrm"]:
		var a := FileAccess.get_file_as_bytes(here + "../ashen-realms-next/shots/paint/" + f + ".mip")
		var b := FileAccess.get_file_as_bytes(here + "shots/paint/" + f + ".mip")
		var n := a.size() / 65
		var got: Array = []
		got.resize(OLD.size() + NEW)
		var one := func(l: int) -> void:
			var src := a.slice(OLD[l] * n, OLD[l] * n + n) if l < OLD.size() else b.slice((l - OLD.size()) * n, (l - OLD.size()) * n + n)
			if f == "nrm" and l < OLD.size():  # the last channel says how much a dot shines by itself; nature does not
				for i in range(3, src.size(), 4): src[i] = 0
			var im := Image.create_from_data(S, S, true, Image.FORMAT_RGBA8, src)
			im.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
			got[l] = im
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, got.size(), maxi(OS.get_processor_count() - 2, 1)))
		var out := PackedByteArray()
		for im: Image in got: out.append_array(im.get_data())
		var w := FileAccess.open("res://baked/" + ("surf.bin" if f == "tex" else "surfn.bin"), FileAccess.WRITE)
		w.store_32(out.size())
		w.store_buffer(out.compress(FileAccess.COMPRESSION_ZSTD))
		print(f, " layers ", got.size(), " format ", got[0].get_format(), " bytes ", out.size(), " packed ", w.get_position())
	quit()
