class_name Loading extends Control
# The flight to the battle.
var c := {}
var t := 0.0
var shown := 0.0
var tip := ""
const TIPS := ["Cool the weapon by hand and press again in the golden part: it is cold at once.", "A blade fighter sends bolts back while blocking.", "Block in the very last moment to parry.", "Valour points buy champions, tanks and star flyers.", "You can begin next to a friend of your squad.", "Roll away when a grenade lands near you.", "The weak side of a tank is its patience: use grenades.", "Hold the jump key to fly with a wing pack.", "Press %s for first person and third person.", "Three posts against two already win the war, slowly.", "Hailstones break a flagship fastest. First the two shield generators."]
func setup(x: Dictionary) -> void:
	c = x
	tip = TIPS.pick_random()
	if "%s" in tip: tip = tip % G.key_name("view")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(dt: float) -> void:
	t += dt
	var d := G.b.done if G.b else 0.0
	shown = move_toward(maxf(shown, 0.02), maxf(d, 0.02), dt * 1.6)
	queue_redraw()
func _draw() -> void:
	var S := size
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.004, 0.008, 0.018))
	var o := S * Vector2(0.62, 0.42)
	for i in 240:  # stars rush past
		var a := fmod(i * 2.39996, TAU)
		var z := fmod(i * 0.137 + t * (0.35 + 0.2 * fmod(i * 0.37, 1.0)), 1.0)
		var r := z * z * S.length() * 0.8
		var d := Vector2.from_angle(a)
		draw_line(o + d * r, o + d * r * (1.0 + 0.10 + z * 0.10), Color(0.6 + 0.3 * fmod(i * 0.7, 1.0), 0.85, 1, z * 0.75), 1.0 + z * 2.0, true)
	var m: Dictionary = Data.MAPS[c.map]
	Ui.text(self, Vector2(80, S.y - 230), Data.MODES[c.mode].n.to_upper(), 22, Ui.GOLD, 0, true)
	Ui.text(self, Vector2(78, S.y - 166), m.n, 66, Color.WHITE, 0, true)
	Ui.text(self, Vector2(80, S.y - 132), m.t if int(c.get("mission", -1)) < 0 else "%s. %s" % [Data.CAMP[c.mission].n, m.t], 20, Color(0.75, 0.88, 1))
	Ui.bar(self, Rect2(80, S.y - 104, S.x - 160, 6), shown, Color(0.45, 0.85, 1), Color(1, 1, 1, 0.1))
	Ui.text(self, Vector2(80, S.y - 70), "%d%%   %s" % [int(shown * 100), G.b.stage_txt if G.b else ""], 17, Color(1, 1, 1, 0.8))
	Ui.text(self, Vector2(80, S.y - 40), tip, 17, Color(0.7, 0.85, 1, 0.85))
