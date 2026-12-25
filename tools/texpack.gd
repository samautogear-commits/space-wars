extends SceneTree
# joins the painted surfaces (tools/tex.ps1) into game/baked/surf.bin, surfn.bin, surfh.bin.   Godot --headless --path game -s ../tools/texpack.gd
const S := 1024
const ORDER := ["n0", "n1", "n2", "n3", "n4", "n5", "n6", "n7", "n8", "n11", "n12", "n15", "n27", "n62", "n46", "n56", "n54", "n55", "n32", "n36", "n30", "n37", "n51", "n38", "s0", "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11", "s12", "s13"]
func _init() -> void:
	var dir := ProjectSettings.globalize_path("res://../shots/paint/")
	for f: Array in [["tex", "surf.bin"], ["nrm", "surfn.bin"], ["hgt", "surfh.bin"]]:
		var got: Array = []
		got.resize(ORDER.size())
		var one := func(l: int) -> void:
			var im := Image.create_from_data(S, S, true, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(dir + ORDER[l] + "." + f[0]))
			im.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
			got[l] = im
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, got.size(), 5))
		var out := PackedByteArray()
		for im: Image in got: out.append_array(im.get_data())
		var w := FileAccess.open("res://baked/" + f[1], FileAccess.WRITE)
		w.store_32(out.size())
		w.store_buffer(out.compress(FileAccess.COMPRESSION_ZSTD))
		print(f[0], " layers ", got.size(), " format ", got[0].get_format(), " bytes ", out.size(), " packed ", w.get_position(), " at ", Time.get_ticks_msec() / 1000, " s")
	var n := FileAccess.get_file_as_bytes(dir + "noise.png")
	FileAccess.open("res://baked/noise.dat", FileAccess.WRITE).store_buffer(n)
	quit()
