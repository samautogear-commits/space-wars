class_name Main extends Node
func _ready() -> void:
	G.main = self
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--qa="): G.qa = a.substr(5)
	G.load_all()
	G.load_art()
	if G.testing():
		var q := Qa.new()
		add_child(q)
