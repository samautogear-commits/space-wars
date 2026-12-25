class_name Prop extends StaticBody3D
# A thing that can be shot to pieces: crates, barrels, walls of glass, generators.
var hp := 60.0
var kind := "crate"
var size := Vector3.ONE
var gone := false
var spin := 0.0
var side := -1       # whose thing it is, for generators and the like
var mi: MeshInstance3D
var name_ := ""
func setup(k: String, m: Mesh, s: Vector3, h: float, mat: Material = null) -> void:
	kind = k
	size = s
	hp = h
	collision_layer = 1
	mi = Kit.inst(m, mat if mat else G.mat("surf"))
	add_child(mi)
	var b := BoxShape3D.new()
	b.size = s
	var c := CollisionShape3D.new()
	c.shape = b
	c.position.y = s.y * 0.5
	add_child(c)
	set_meta("prop", self)
func hurt(d: float, by: Node) -> void:
	if G.b and G.b.net and G.b.net.guest(): return
	if gone: return
	hp -= d
	if hp <= 0: burst(by)
func burst(by: Node) -> void:
	if gone: return
	gone = true
	hp = 0
	var p := global_position + Vector3.UP * size.y * 0.5
	if mi: mi.visible = false
	for c in get_children(): if c is CollisionShape3D: c.set_deferred("disabled", true)
	var fx := G.b.fx
	match kind:
		"barrel":
			fx.boom(p, 4.5)
			G.b.blast(p, 6.0, 120.0, by, 0.9)
			G.b.snd.at("boom1", p, 0.0)
		"glass":
			for i in 26: fx.put("glow", p + Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.5, 0.5) * size.y, randf_range(-0.5, 0.5) * size.z), Fx.rv(2.5), 0.12, Color(0.6, 0.9, 1.0))
			G.b.snd.at("glass", p, -4.0)
		"gen", "core":
			fx.boom(p, 9.0, Color(0.5, 0.8, 1.0))
			fx.boom(p + Vector3.UP * 2, 7.0)
			G.b.blast(p, 10.0, 160.0, by, 1.0)
			G.b.snd.at("boom2", p, 4.0)
		_:
			for i in int(14 * fx.rich): fx.put("bits", p + Fx.rv(0.4), Fx.rv(3.5) + Vector3.UP * 3, randf_range(0.8, 2.2), Color.WHITE)
			for i in 5: fx.put("smoke", p + Fx.rv(0.4), Fx.rv(0.8), 1.3, Color(0.4, 0.38, 0.35, 0.5))
			G.b.snd.at("crash", p, -3.0)
	G.b.prop_gone(self, by)
