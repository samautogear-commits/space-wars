class_name Abil extends Control
# One ability on a card: a small drawing, its name, what it does.
var k := ""
var on := true
func _init(a: String) -> void:
	k = a
	custom_minimum_size = Vector2(330, 48)
func _draw() -> void:
	var d: Array = Data.ABS[k]
	Ui.panel(self, Rect2(0, 0, size.x, 46), Color(0.05, 0.11, 0.16, 0.7), Color(Ui.GOLD if k.begins_with("u_") else Ui.ICE, 0.25), 8)
	Ui.icon(self, Vector2(26, 23), 14, k, Ui.GOLD if k.begins_with("u_") else Ui.ICE)
	Ui.text(self, Vector2(52, 20), d[0] + ("" if d[1] == 0 else "   %d s" % d[1]) + ("   Ultimate" if k.begins_with("u_") else ""), 16, Color.WHITE, 0, true)
	Ui.text(self, Vector2(52, 38), d[2], 13, Color(1, 1, 1, 0.7))
