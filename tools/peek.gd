extends SceneTree
func _init() -> void:
	var D: Dictionary = FileAccess.open("res://baked/body.dat", FileAccess.READ).get_var()
	for k: String in D:
		var b: Variant = D[k]
		if b is Dictionary:
			print("== ", k, " keys ", b.keys())
			if b.has("P"):
				var lo := Vector3.ONE * 99
				var hi := -lo
				for p: Vector3 in b.P:
					lo = lo.min(p)
					hi = hi.max(p)
				print("  P ", b.P.size(), " ", lo, " ", hi)
			if b.has("W"): print("  W ", b.W.size(), " ", b.W[0])
			if b.has("morph"): print("  morph ", b.morph.keys())
			if b.has("parts"):
				for r: String in b.parts:
					var o: Dictionary = b.parts[r]
					var lo := Vector3.ONE * 99
					var hi := -lo
					for i: int in o.v:
						lo = lo.min(b.P[i])
						hi = hi.max(b.P[i])
					print("  part ", r, " ", o.keys(), " v", o.v.size(), " t", o.t.size() / 3, " ", lo, " ", hi)
		else: print("== ", k, " ", typeof(b))
	quit()
