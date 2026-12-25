class_name Vehicle extends CharacterBody3D
# Everything one can sit in: hover tanks, walkers on two and four legs, speeders, carriers, fighters, bombers, and the ships of the line.
const RAD := {"tank": 4.0, "strider": 3.2, "colossus": 7.5, "speeder": 1.8, "carrier": 5.0, "fighter": 4.5, "interceptor": 3.6, "bomber": 7.0, "capital": 95.0}
const CAM := {"tank": [11.0, 4.2], "strider": [12.0, 7.5], "colossus": [24.0, 15.0], "speeder": [5.5, 2.0], "carrier": [13.0, 5.0], "fighter": [15.0, 3.2], "interceptor": [13.0, 2.8], "bomber": [20.0, 4.5], "capital": [190.0, 55.0]}
const EYE := {"tank": Vector3(0, 2.7, -0.4), "strider": Vector3(0, 5.6, -2.05), "colossus": Vector3(0, 12.6, -7.6), "speeder": Vector3(0, 1.75, 0.1), "carrier": Vector3(0, 3.1, -4.0), "fighter": Vector3(0, 0.95, -1.3), "interceptor": Vector3(0, 0.75, -0.9), "bomber": Vector3(0, 1.1, -4.3), "capital": Vector3(0, 26, 38)}
const ARM := {"tank": 0.22, "strider": 0.4, "colossus": 0.08, "speeder": 1.0, "carrier": 0.35, "fighter": 0.9, "interceptor": 1.0, "bomber": 0.7, "capital": 0.10}
static var cache := {}
var id := 0
var kind := "tank"
var side := 0
var k := "hover"
var d: Dictionary
var hp := 1000.0
var hpmax := 1000.0
var rad := 4.0
var man: Soldier
var dead := false
var dead_t := 0.0
var yaw := 0.0
var tilt := Vector2.ZERO
var bank := 0.0
var speed := 0.0
var fire_t := 0.0
var rock_t := 0.0
var boost := 1.0
var barrel := 0
var body: Node3D
var turret: Node3D
var guns_: Node3D
var legs: Array = []   # [hip, thigh, shin, foot, phase, place of the foot, side]
var gait := 0.0
var lift := 1.0
var t := randf() * 9.0
var hurt_t := 99.0
var by: Soldier
var home := Vector3.ZERO
var idle := 0.0
var spin := -1.0
var puppet := false
var np := Vector3.ZERO
var nq := Quaternion.IDENTITY
var fxs := Vector4.ZERO
var parts: Array[Prop] = []
var tur: Array = []
var eng: AudioStreamPlayer3D
func setup(what: String, s: int, p: Vector3, y: float) -> void:
	kind = what
	side = s
	d = Data.VEH[what]
	k = d.k
	hp = d.hp
	hpmax = hp
	rad = RAD[what]
	yaw = y
	home = p
	collision_layer = 16 if s == 0 else 32
	collision_mask = 1 | 16 | 32 if k != "ship" else 0
	set_meta("veh", self)
	position = p
	rotation.y = y
	body = Node3D.new()
	add_child(body)
	_shape()
	np = p
	nq = quaternion
func _part(tag: String, f: Callable, to: Node3D) -> MeshInstance3D:
	var key := "%s%s%d" % [kind, tag, side]
	if not cache.has(key):
		var g := Geo.new()
		g.solid = false
		g.tiny = true
		g.rich = 0.55 if kind != "capital" else 0.0
		f.call(g)
		cache[key] = g.mesh()
	var m := Kit.inst(cache[key], G.mat("surf"))
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	to.add_child(m)
	return m
func _box(s: Vector3, p: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	c.shape = b
	c.position = p
	add_child(c)
static func pal(s: int) -> Array: return [Color(0.86, 0.87, 0.84), Color(0.16, 0.52, 0.58), Color(0.35, 0.8, 1.0)] if s == 0 else [Color(0.30, 0.30, 0.34), Color(0.55, 0.08, 0.07), Color(1.0, 0.35, 0.12)]
func _shape() -> void:
	var c := pal(side)
	var A: Color = c[0]
	var B: Color = c[1]
	var gl: Color = c[2]
	var sk := G.HULL if side == 0 else G.DHULL
	var bx := func(g: Geo, x: float, y: float, z: float, sx: float, sy: float, sz: float, r := Vector3.ZERO) -> void: g.box(Vector3(x, y, z), Vector3(sx, sy, sz), Basis.from_euler(r), true)
	var both := func(g: Geo, x: float, y: float, z: float, sx: float, sy: float, sz: float, r := Vector3.ZERO) -> void:
		for s: float in [-1.0, 1.0]: g.box(Vector3(s * x, y, z), Vector3(sx, sy, sz), Basis.from_euler(Vector3(r.x, r.y * s, r.z * s)), true)
	var hull := func(g: Geo, col: Color, tile := 3.0) -> void: g.set_mat(sk, col * (1.0 if side == 0 else 2.6), 0, tile)
	var dark := func(g: Geo) -> void: g.set_mat(G.CARBON, Color(1.0, 1.0, 1.05), 0, 2)
	var metal := func(g: Geo) -> void: g.set_mat(G.BRUSH, Color(0.42, 0.43, 0.46), 0, 2)
	var lit := func(g: Geo, e := 2.5) -> void: g.set_mat(G.WHITE, gl, e, 1)
	match kind:
		"tank":
			_box(Vector3(4.0, 1.7, 6.6), Vector3(0, 1.35, 0))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A)
				g.tube([[Vector3(0, 1.15, -3.9), 0.7, 0.18], [Vector3(0, 1.25, -2.9), 1.55, 0.55], [Vector3(0, 1.35, 0), 1.75, 0.70], [Vector3(0, 1.4, 2.8), 1.6, 0.66], [Vector3(0, 1.4, 3.3), 1.3, 0.45]], 14)
				both.call(g, 1.9, 1.05, 0.0, 0.95, 0.85, 6.4, Vector3(0, 0, -0.20))
				hull.call(g, B)
				both.call(g, 1.95, 1.42, -1.0, 0.80, 0.18, 3.0, Vector3(0, 0, -0.20))
				bx.call(g, 0, 1.78, -2.3, 0.7, 0.14, 1.6, Vector3(-0.16, 0, 0))
				dark.call(g)
				both.call(g, 1.9, 0.62, 0, 0.7, 0.3, 5.9)
				both.call(g, 0.75, 1.6, 3.1, 0.7, 0.6, 0.9)
				g.set_mat(G.BITS, Color.WHITE, 0, 2)
				bx.call(g, 0, 1.55, 3.05, 0.8, 0.5, 0.7)
				both.call(g, 2.42, 1.0, 1.6, 0.12, 0.45, 1.8)
				lit.call(g, 2.8)
				both.call(g, 1.9, 0.46, 0, 0.42, 0.05, 5.3)
				both.call(g, 0.75, 1.6, 3.57, 0.5, 0.35, 0.05)
				both.call(g, 0.95, 1.28, -3.35, 0.32, 0.10, 0.08), body)
			turret = Node3D.new()
			turret.position = Vector3(0, 1.95, 0.35)
			body.add_child(turret)
			_part("t", func(g: Geo) -> void:
				hull.call(g, A)
				g.tube([[Vector3(0, 0.38, -1.4), 0.6, 0.22], [Vector3(0, 0.42, -0.7), 1.15, 0.42], [Vector3(0, 0.45, 0.7), 1.15, 0.45], [Vector3(0, 0.42, 1.5), 0.8, 0.30]], 12)
				hull.call(g, B)
				bx.call(g, 0, 0.90, 0.35, 0.9, 0.12, 0.9)
				metal.call(g)
				g.tube([[Vector3(0.6, 0.85, 0.9), 0.025, 0.025], [Vector3(0.6, 2.3, 1.1), 0.01, 0.01]], 5)
				lit.call(g)
				bx.call(g, 0, 0.60, -1.18, 0.5, 0.10, 0.10), turret)
			guns_ = Node3D.new()
			guns_.position = Vector3(0, 0.42, -0.9)
			turret.add_child(guns_)
			_part("g", func(g: Geo) -> void:
				for x: float in [-0.34, 0.34]:
					metal.call(g)
					Kit.tube_z(g, Vector3(x, 0, 0), 0.2, -3.2, 0.12, 12)
					hull.call(g, A)
					Kit.tube_z(g, Vector3(x, 0, 0), 0.1, -1.2, 0.20, 12)
					dark.call(g)
					Kit.tube_z(g, Vector3(x, 0, 0), -2.8, -3.35, 0.17, 12)
				lit.call(g, 1.5)
				for x: float in [-0.34, 0.34]: Kit.tube_z(g, Vector3(x, 0, 0), -1.3, -1.4, 0.15, 12), guns_)
			guns_.set_meta("m", [Vector3(-0.34, 0, -3.4), Vector3(0.34, 0, -3.4)])
		"carrier":
			_box(Vector3(4.2, 3.0, 9.4), Vector3(0, 2.0, 0))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A, 4.0)
				g.tube([[Vector3(0, 1.8, -5.6), 0.8, 0.35], [Vector3(0, 2.0, -4.2), 1.7, 1.05], [Vector3(0, 2.2, -1.5), 2.0, 1.35], [Vector3(0, 2.2, 4.4), 2.0, 1.35], [Vector3(0, 2.1, 5.0), 1.6, 1.0]], 10)
				both.call(g, 2.1, 1.2, 0.2, 0.7, 0.9, 8.4)
				hull.call(g, B, 3.0)
				both.call(g, 2.0, 2.4, 0.8, 0.18, 0.8, 5.0)
				bx.call(g, 0, 3.55, 1.0, 1.4, 0.15, 5.0)
				dark.call(g)
				bx.call(g, 0, 2.5, -4.35, 2.0, 0.6, 1.0, Vector3(0.5, 0, 0))
				both.call(g, 2.1, 0.7, 0, 0.6, 0.3, 8.0)
				g.set_mat(G.BITS, Color.WHITE, 0, 2)
				bx.call(g, 0, 2.0, 5.0, 2.4, 1.6, 0.3)
				lit.call(g)
				both.call(g, 2.1, 0.52, 0, 0.35, 0.05, 7.4)
				both.call(g, 1.0, 1.9, -4.95, 0.4, 0.12, 0.1), body)
			turret = Node3D.new()
			turret.position = Vector3(0, 3.7, -1.6)
			body.add_child(turret)
			_part("t", func(g: Geo) -> void:
				hull.call(g, A)
				g.ball(Vector3.ZERO, Vector3(0.8, 0.5, 0.8), 14, 7), turret)
			guns_ = Node3D.new()
			guns_.position = Vector3(0, 0.25, -0.3)
			turret.add_child(guns_)
			_part("g", func(g: Geo) -> void:
				metal.call(g)
				for x: float in [-0.25, 0.25]: Kit.tube_z(g, Vector3(x, 0, 0), 0.2, -1.6, 0.07, 10), guns_)
			guns_.set_meta("m", [Vector3(-0.25, 0, -1.7), Vector3(0.25, 0, -1.7)])
		"speeder":
			_box(Vector3(1.0, 0.8, 3.4), Vector3(0, 0.75, 0))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A, 1.5)
				g.tube([[Vector3(0, 0.75, -2.3), 0.10, 0.06], [Vector3(0, 0.80, -1.5), 0.22, 0.18], [Vector3(0, 0.85, -0.5), 0.27, 0.24], [Vector3(0, 0.80, 0.5), 0.22, 0.16], [Vector3(0, 0.85, 1.3), 0.30, 0.26], [Vector3(0, 0.85, 1.8), 0.24, 0.20]], 12)
				hull.call(g, B, 1.5)
				both.call(g, 0.42, 0.62, -1.35, 0.10, 0.34, 1.3, Vector3(0, 0.12, 0.35))
				bx.call(g, 0, 1.12, 1.35, 0.10, 0.36, 0.8, Vector3(-0.5, 0, 0))
				dark.call(g)
				bx.call(g, 0, 1.0, 0.42, 0.34, 0.10, 0.85)
				both.call(g, 0.30, 0.62, 0.9, 0.16, 0.20, 1.0)
				metal.call(g)
				both.call(g, 0.26, 1.10, -0.42, 0.36, 0.04, 0.04)
				for x: float in [-0.16, 0.16]: Kit.tube_z(g, Vector3(x, 0.60, 0), -0.9, -2.2, 0.03, 8)
				lit.call(g)
				bx.call(g, 0, 0.85, 1.83, 0.3, 0.22, 0.04)
				bx.call(g, 0, 0.86, -2.05, 0.10, 0.06, 0.2)
				both.call(g, 0.30, 0.50, 0.9, 0.10, 0.03, 0.8), body)
			guns_ = Node3D.new()
			guns_.position = Vector3(0, 0.6, 0)
			body.add_child(guns_)
			guns_.set_meta("m", [Vector3(-0.16, 0, -2.3), Vector3(0.16, 0, -2.3)])
		"strider":
			lift = 0.0
			_box(Vector3(2.8, 2.6, 3.4), Vector3(0, 5.2, 0))
			_box(Vector3(1.6, 3.6, 1.6), Vector3(0, 1.9, 0))
			turret = Node3D.new()
			turret.position = Vector3(0, 4.4, 0)
			body.add_child(turret)
			_part("t", func(g: Geo) -> void:
				hull.call(g, A)
				g.tube([[Vector3(0, 0.75, -2.3), 0.55, 0.42], [Vector3(0, 0.85, -1.5), 1.05, 0.80], [Vector3(0, 0.95, 0), 1.25, 0.95], [Vector3(0, 0.95, 1.2), 1.1, 0.85], [Vector3(0, 0.9, 1.7), 0.7, 0.55]], 12)
				hull.call(g, B)
				bx.call(g, 0, 1.92, 0.1, 1.1, 0.16, 1.8)
				both.call(g, 1.32, 0.95, 0.1, 0.18, 0.9, 1.5)
				dark.call(g)
				bx.call(g, 0, 1.15, -2.02, 0.95, 0.30, 0.25, Vector3(0.35, 0, 0))
				g.cyl(Vector3(0, -0.35, 0), 0.6, 0.75, 0.6, 12)
				g.set_mat(G.BITS, Color.WHITE, 0, 1.5)
				bx.call(g, 0, 0.95, 1.65, 1.0, 0.9, 0.3)
				metal.call(g)
				both.call(g, 1.55, 0.7, 0.2, 0.3, 0.3, 0.5)
				lit.call(g)
				bx.call(g, 0, 1.18, -2.16, 0.7, 0.08, 0.06, Vector3(0.35, 0, 0)), turret)
			guns_ = Node3D.new()
			guns_.position = Vector3(0, 0.6, -0.3)
			turret.add_child(guns_)
			_part("g", func(g: Geo) -> void:
				for x: float in [-1.65, 1.65]:
					hull.call(g, A)
					Kit.tube_z(g, Vector3(x, 0, 0), 0.8, -0.8, 0.26, 12)
					metal.call(g)
					Kit.tube_z(g, Vector3(x - 0.08, 0, 0), -0.6, -2.2, 0.06, 8)
					Kit.tube_z(g, Vector3(x + 0.08, 0, 0), -0.6, -2.2, 0.06, 8), guns_)
			guns_.set_meta("m", [Vector3(-1.65, 0, -2.3), Vector3(1.65, 0, -2.3)])
			for s: float in [-1.0, 1.0]: _leg(Vector3(s * 0.75, 4.2, 0), 2.3, 2.5, 0.34, 0.0 if s < 0 else 0.5, s, A, B)
		"colossus":
			lift = 0.0
			_box(Vector3(6.0, 5.0, 13.0), Vector3(0, 12.0, 1.0))
			_box(Vector3(3.4, 3.2, 5.0), Vector3(0, 11.6, -8.2))
			for z: float in [-3.6, 5.4]: for s: float in [-1.0, 1.0]: _box(Vector3(1.6, 7.3, 1.6), Vector3(s * 3.0, 5.45, z))  # it steps over what is lower than a man
			_part("b", func(g: Geo) -> void:
				hull.call(g, A, 5.0)
				g.tube([[Vector3(0, 11.6, -5.2), 1.5, 1.3], [Vector3(0, 12.0, -4.2), 2.7, 2.2], [Vector3(0, 12.4, 0), 3.0, 2.6], [Vector3(0, 12.3, 5.5), 2.8, 2.4], [Vector3(0, 12.0, 7.6), 1.8, 1.6]], 10)
				hull.call(g, B, 4.0)
				both.call(g, 2.95, 12.8, 1.0, 0.3, 1.6, 8.5)
				bx.call(g, 0, 15.0, 0.8, 2.6, 0.3, 7.0)
				g.set_mat(G.BITS, Color.WHITE, 0, 3)
				bx.call(g, 0, 9.9, 1.0, 3.0, 0.8, 9.0)
				both.call(g, 3.0, 11.4, 1.0, 0.3, 1.0, 7.0)
				dark.call(g)
				both.call(g, 2.6, 10.6, -3.6, 1.4, 1.8, 1.8)
				both.call(g, 2.6, 10.6, 5.4, 1.4, 1.8, 1.8)
				Kit.tube_z(g, Vector3(0, 11.7, 0), -4.6, -6.6, 0.9, 12)
				lit.call(g)
				for i in 5: both.call(g, 3.12, 12.8, -2.0 + i * 1.6, 0.05, 0.3, 0.7), body)
			turret = Node3D.new()
			turret.position = Vector3(0, 11.6, -6.6)
			body.add_child(turret)
			_part("t", func(g: Geo) -> void:
				hull.call(g, A, 3.0)
				g.tube([[Vector3(0, -0.1, -3.4), 0.9, 0.6], [Vector3(0, 0.1, -2.6), 1.4, 1.1], [Vector3(0, 0.2, 0), 1.6, 1.35], [Vector3(0, 0, 0.7), 0.9, 0.8]], 10)
				hull.call(g, B, 3.0)
				bx.call(g, 0, 1.45, -1.2, 1.5, 0.2, 2.4)
				dark.call(g)
				bx.call(g, 0, 0.45, -3.0, 1.7, 0.45, 0.4, Vector3(0.3, 0, 0))
				lit.call(g, 3.0)
				bx.call(g, 0, 0.46, -3.20, 1.3, 0.12, 0.08, Vector3(0.3, 0, 0)), turret)
			guns_ = Node3D.new()
			guns_.position = Vector3(0, -0.6, -1.8)
			turret.add_child(guns_)
			_part("g", func(g: Geo) -> void:
				for x: float in [-1.5, 1.5]:
					hull.call(g, A)
					Kit.tube_z(g, Vector3(x, 0, 0), 0.8, -1.2, 0.42, 12)
					metal.call(g)
					Kit.tube_z(g, Vector3(x, 0, 0), -1.0, -3.8, 0.17, 12), guns_)
			guns_.set_meta("m", [Vector3(-1.5, 0, -4.0), Vector3(1.5, 0, -4.0)])
			for q: Array in [[-1.0, -3.6, 0.0], [1.0, -3.6, 0.5], [-1.0, 5.4, 0.75], [1.0, 5.4, 0.25]]: _leg(Vector3(q[0] * 2.9, 10.6, q[1]), 5.4, 5.6, 0.62, q[2], q[0], A, B)
		"fighter":
			_box(Vector3(3.0, 1.6, 8.5), Vector3.ZERO)
			_box(Vector3(9.0, 0.6, 3.0), Vector3(0, 0, 1.0))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A)
				g.tube([[Vector3(0, -0.05, -5.8), 0.10, 0.08], [Vector3(0, 0.0, -4.4), 0.45, 0.32], [Vector3(0, 0.1, -2.0), 0.80, 0.62], [Vector3(0, 0.15, 0.6), 0.95, 0.72], [Vector3(0, 0.1, 3.0), 0.75, 0.55], [Vector3(0, 0.1, 3.7), 0.5, 0.4]], 14)
				both.call(g, 2.3, 0.0, 1.0, 3.2, 0.16, 2.3, Vector3(0, 0.42, 0.10))  # wings swept forward
				hull.call(g, B)
				both.call(g, 3.75, 0.16, 0.25, 0.85, 0.20, 2.5, Vector3(0, 0.42, 0.10))
				both.call(g, 0.95, 0.95, 2.7, 0.12, 1.1, 1.5, Vector3(-0.35, 0, -0.35))
				bx.call(g, 0, 0.50, -3.0, 0.34, 0.12, 1.6, Vector3(-0.12, 0, 0))
				dark.call(g)
				g.tube([[Vector3(0, 0.42, -2.6), 0.10, 0.06], [Vector3(0, 0.62, -1.7), 0.44, 0.34], [Vector3(0, 0.68, -0.8), 0.48, 0.38], [Vector3(0, 0.55, 0.4), 0.25, 0.15]], 12)
				metal.call(g)
				for x: float in [-1.35, 1.35]:
					Kit.tube_z(g, Vector3(x, 0.05, 0), 3.6, -0.6, 0.48, 14)
				for x: float in [-4.0, 4.0]: Kit.tube_z(g, Vector3(x, 0.32 , 0), 0.6, -3.0, 0.09, 10)
				g.set_mat(G.BITS, Color.WHITE, 0, 1.5)
				both.call(g, 0.75, 0.55, 1.4, 0.5, 0.3, 1.6)
				lit.call(g, 4.0)
				for x: float in [-1.35, 1.35]: Kit.tube_z(g, Vector3(x, 0.05, 0), 3.65, 3.58, 0.36, 14)
				both.call(g, 4.1, 0.34, 0.9, 0.12, 0.08, 0.5), body)
			guns_ = Node3D.new()
			body.add_child(guns_)
			guns_.set_meta("m", [Vector3(-4, 0.3, -3.2), Vector3(4, 0.3, -3.2)])
		"interceptor":
			_box(Vector3(2.2, 1.4, 7.0), Vector3.ZERO)
			_box(Vector3(6.4, 0.6, 2.0), Vector3(0, 0, 1.6))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A)
				g.tube([[Vector3(0, 0, -4.9), 0.06, 0.05], [Vector3(0, 0, -3.0), 0.42, 0.26], [Vector3(0, 0.05, -0.6), 0.78, 0.50], [Vector3(0, 0.05, 1.8), 0.85, 0.55], [Vector3(0, 0.05, 2.8), 0.55, 0.40]], 6)
				for r: float in [0.55, -0.55]: both.call(g, 1.9, r * 1.15, 1.7, 2.7, 0.10, 1.5, Vector3(0, -0.55, r))
				hull.call(g, B)
				for r: float in [0.55, -0.55]: both.call(g, 2.95, r * 1.95, 2.35, 0.5, 0.14, 2.6, Vector3(0, -0.12, r))
				dark.call(g)
				g.tube([[Vector3(0, 0.30, -2.2), 0.06, 0.05], [Vector3(0, 0.45, -1.3), 0.34, 0.26], [Vector3(0, 0.50, -0.4), 0.36, 0.28], [Vector3(0, 0.42, 0.7), 0.15, 0.1]], 10)
				metal.call(g)
				for x: float in [-0.65, 0.65]: Kit.tube_z(g, Vector3(x, -0.25, 0), -0.8, -3.4, 0.07, 8)
				lit.call(g, 4.0)
				Kit.tube_z(g, Vector3(0, 0.05, 0), 2.9, 2.82, 0.42, 12)
				for r: float in [1.05, -1.05]: both.call(g, 2.95, r, 3.65, 0.12, 0.10, 0.06), body)
			guns_ = Node3D.new()
			body.add_child(guns_)
			guns_.set_meta("m", [Vector3(-0.65, -0.25, -3.6), Vector3(0.65, -0.25, -3.6)])
		"bomber":
			_box(Vector3(5.0, 2.2, 10.0), Vector3.ZERO)
			_box(Vector3(15.0, 0.9, 4.0), Vector3(0, 0, 1.5))
			_part("b", func(g: Geo) -> void:
				hull.call(g, A, 4.0)
				g.tube([[Vector3(0, 0, -6.6), 0.5, 0.35], [Vector3(0, 0.1, -5.0), 1.1, 0.85], [Vector3(0, 0.1, 0), 1.7, 1.15], [Vector3(0, 0.1, 4.2), 1.3, 0.85]], 12)
				both.call(g, 4.4, 0, 1.2, 6.4, 0.42, 3.6, Vector3(0, -0.30, 0.05))
				hull.call(g, B, 3.0)
				both.call(g, 7.4, 0.35, 2.3, 0.5, 1.7, 3.4)
				bx.call(g, 0, 1.25, 1.0, 0.9, 0.2, 5.0)
				dark.call(g)
				bx.call(g, 0, 0.62, -5.0, 1.3, 0.55, 1.4, Vector3(0.35, 0, 0))
				bx.call(g, 0, -1.05, 0.5, 1.6, 0.3, 5.0)
				metal.call(g)
				for x: float in [-3.0, 3.0]: Kit.tube_z(g, Vector3(x, 0.1, 0), 3.9, -1.4, 0.78, 14)
				for x: float in [-0.7, 0.7]: Kit.tube_z(g, Vector3(x, -0.4, 0), -5.0, -7.2, 0.10, 8)
				g.set_mat(G.BITS, Color.WHITE, 0, 2)
				both.call(g, 1.8, 0.5, 2.6, 0.8, 0.5, 2.0)
				lit.call(g, 4.0)
				for x: float in [-3.0, 3.0]: Kit.tube_z(g, Vector3(x, 0.1, 0), 3.96, 3.88, 0.62, 14)
				both.call(g, 7.7, 0.4, 1.0, 0.05, 0.4, 1.4), body)
			guns_ = Node3D.new()
			body.add_child(guns_)
			guns_.set_meta("m", [Vector3(-0.7, -0.4, -7.4), Vector3(0.7, -0.4, -7.4)])
		"capital":
			for q: Array in [[Vector3(38, 18, 120), Vector3(0, 0, 20)], [Vector3(20, 12, 70), Vector3(0, 0, -70)], [Vector3(16, 26, 26), Vector3(0, 20, 40)]]: _box(q[0], q[1])
			_part("b", func(g: Geo) -> void: capital_shape(g, 190.0, side, A if side == 0 else Color(0.42, 0.42, 0.47), gl), body)
			guns_ = Node3D.new()
			body.add_child(guns_)
			guns_.set_meta("m", [Vector3(-9, 11, -40), Vector3(9, 11, -40), Vector3(-15, 10, 10), Vector3(15, 10, 10)])
			for q: Vector3 in [Vector3(-9, 9, -40), Vector3(9, 9, -40), Vector3(-17, 9, 0), Vector3(17, 9, 0), Vector3(-17, 9, 45), Vector3(17, 9, 45), Vector3(0, -11, -30), Vector3(0, -11, 40)]:
				var n := Node3D.new()
				n.position = q
				body.add_child(n)
				_part("tur", func(g: Geo) -> void:
					hull.call(g, A, 3.0)
					g.ball(Vector3.ZERO, Vector3(2.4, 1.8, 2.6), 12, 7)
					metal.call(g)
					for x: float in [-0.7, 0.7]: Kit.tube_z(g, Vector3(x, 0.4, 0), -1.5, -7.0, 0.28, 10), n)
				tur.append([n, randf() * 2.0])
# a ship of the line, about 'l' metres long, with its bow at -z
static func capital_shape(g: Geo, l: float, side: int, A: Color, gl: Color) -> void:
	var u := l / 190.0
	var M := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z) * u
	var bx := func(x: float, y: float, z: float, sx: float, sy: float, sz: float, r := Vector3.ZERO) -> void: g.box(M.call(x, y, z), Vector3(sx, sy, sz) * u, Basis.from_euler(r), true)
	A = Color(A.r * 0.66, A.g * 0.67, A.b * 0.70) if side == 0 else A
	g.rich = 5.0 * u
	g.set_mat(G.SHIP, A, 0, 24 * u)
	if side == 0:  # long and round, like a whale, with two side hulls
		g.tube([[M.call(0, 0, -108), 1.5 * u, 1.2 * u], [M.call(0, 0, -96), 7 * u, 4.5 * u], [M.call(0, 0, -60), 12 * u, 7.5 * u], [M.call(0, 1, 0), 17 * u, 10 * u], [M.call(0, 1, 50), 16 * u, 10 * u], [M.call(0, 0, 78), 11 * u, 8 * u]], 18)
		for s: float in [-1.0, 1.0]:
			g.tube([[M.call(s * 27, -2, -40), 1 * u, 1 * u], [M.call(s * 27, -2, -25), 5 * u, 4 * u], [M.call(s * 27, -2, 40), 6.5 * u, 5 * u], [M.call(s * 26, -2, 82), 5 * u, 4.5 * u]], 12)
			bx.call(s * 20, -1, 25, 12, 3, 40)
		g.tube([[M.call(0, 9, 14), 4 * u, 2 * u], [M.call(0, 17, 34), 6 * u, 5 * u], [M.call(0, 22, 46), 7 * u, 5 * u], [M.call(0, 20, 58), 4 * u, 4 * u]], 12)
	else:  # a hammer: heavy, square, with a split bow
		bx.call(0, 0, 20, 34, 16, 116)
		bx.call(0, 0, -55, 24, 13, 60)
		for s: float in [-1.0, 1.0]:
			bx.call(s * 11, 0, -92, 8, 10, 40, Vector3(0, s * 0.10, 0))
			bx.call(s * 22, -3, 44, 14, 12, 66)
			bx.call(s * 20, 5, -5, 6, 5, 60, Vector3(0, 0, -s * 0.4))
		bx.call(0, 15, 42, 18, 16, 26)
		bx.call(0, 27, 44, 26, 7, 14)
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	if side == 0:  # belts, keels and decks all along the round hull
		var ring := [[-96.0, 7.0, 4.5, 0.0], [-60.0, 12.0, 7.5, 0.0], [0.0, 17.0, 10.0, 1.0], [50.0, 16.0, 10.0, 1.0], [76.0, 11.4, 8.2, 0.2]]
		var at := func(z: float) -> Array:
			for i in 4: if z <= ring[i + 1][0]:
				var f: float = (z - ring[i][0]) / (ring[i + 1][0] - ring[i][0])
				return [lerpf(ring[i][1], ring[i + 1][1], f), lerpf(ring[i][2], ring[i + 1][2], f), lerpf(ring[i][3], ring[i + 1][3], f)]
			return [11.4, 8.2, 0.2]
		for i in 190:
			var z := luck.randf_range(-88, 72)
			var a := luck.randf_range(0, TAU)
			var q: Array = at.call(z)
			var k := luck.randf()
			g.set_mat(G.SHIP if k < 0.6 else G.DHULL if k < 0.85 else G.BITS, A * luck.randf_range(0.72, 1.05) if k < 0.6 else Color(0.8, 0.8, 0.85), 0, 9 * u)
			bx.call(cos(a) * q[0], q[2] + sin(a) * q[1], z, luck.randf_range(0.5, 1.3), luck.randf_range(1.2, 4.0), luck.randf_range(4, 15), Vector3(0, 0, atan2(sin(a) * q[0], cos(a) * q[1])))
		g.set_mat(G.DHULL, Color(0.9, 0.92, 0.98), 0, 8 * u)
		for i in 9:  # ribs right round
			var z := -78.0 + i * 18.0
			var q: Array = at.call(z)
			g.tube([[M.call(0, q[2], z - 0.6), (q[0] + 0.15) * u, (q[1] + 0.15) * u], [M.call(0, q[2], z - 0.4), (q[0] + 0.5) * u, (q[1] + 0.5) * u], [M.call(0, q[2], z + 0.4), (q[0] + 0.5) * u, (q[1] + 0.5) * u], [M.call(0, q[2], z + 0.6), (q[0] + 0.15) * u, (q[1] + 0.15) * u]], 32)
	g.set_mat(G.DHULL, Color(0.7, 0.72, 0.76), 0, 6 * u)  # masts and dishes
	for i in 7: bx.call(luck.randf_range(-4, 4), (27.0 if side == 0 else 33.0) + i % 3, 42 + i * 1.7, 0.25, luck.randf_range(4, 11), 0.25)
	g.set_mat(G.WHITE, Color(1.0, 0.86, 0.62), 1.8, 1)  # rows of lit windows
	for s: float in [-1.0, 1.0]:
		for i in 46:
			if luck.randf() < 0.7: bx.call(s * (17.35 if side == 1 else 16.9), 6.2 if side == 1 else 0.2, -34 + i * 2.1, 0.3, 0.35, 0.9)
	g.set_mat(G.BITS, Color(0.8, 0.8, 0.82), 0, 12 * u)
	bx.call(0, -8.5 if side == 1 else -8.0, 15, 12, 5, 80)
	for s: float in [-1.0, 1.0]:
		bx.call(s * 17.2, 1, 5, 1.6, 6, 50)
		bx.call(s * 8, 9.2, 10, 5, 2.5, 60)
	g.set_mat(G.DHULL, Color(1.3, 1.3, 1.4), 0, 8 * u)
	bx.call(0, 10, -10, 6, 3, 50)
	for i in 5: bx.call(0, 11.4, -50 + i * 12, 10, 1.4, 4)
	bx.call(0, -2, 83, 26, 12, 8)
	g.set_mat(G.CITY, Color.WHITE, 0, 30 * u)
	for s: float in [-1.0, 1.0]: bx.call(s * (16.8 if side == 1 else 16.2), 4, 30, 1.6, 3, 60)
	g.set_mat(G.WHITE, gl, 4.0, 1)
	for x: float in [-9, 0, 9]: Kit.tube_z(g, M.call(x, -2, 0), 88 * u, 86.6 * u, 3.6 * u, 16)
	for s: float in [-1.0, 1.0]: Kit.tube_z(g, M.call(s * (26 if side == 0 else 22), -2.5, 0), 84 * u, 82 * u, 4.0 * u, 16)
	g.set_mat(G.WHITE, Color(1, 0.9, 0.7), 2.0, 1)
	bx.call(0, 24 if side == 0 else 27.6, 35.5 if side == 0 else 36.6, 9, 1.2, 0.8)
	g.rich = 0.0
func _leg(hip: Vector3, a: float, b: float, r: float, ph: float, s: float, A: Color, B: Color) -> void:
	var L := [hip]
	var n := 0
	for ln: float in [a, b]:
		n += 1
		L.append(_part("leg%d" % n, func(g: Geo) -> void:
			g.set_mat(G.HULL if side == 0 else G.DHULL, A * (1.0 if side == 0 else 2.6), 0, 3)
			g.tube([[Vector3(0, 0, -0.1 * ln), r * 0.9, r * 0.9], [Vector3(0, 0, -0.3 * ln), r * 1.15, r * 1.05], [Vector3(0, 0, -0.9 * ln), r * 0.62, r * 0.62]], 10)
			g.set_mat(G.BRUSH, Color(0.4, 0.41, 0.44), 0, 2)
			g.tube([[Vector3.ZERO, r * 0.5, r * 0.5], [Vector3(0, 0, -ln), r * 0.42, r * 0.42]], 10)
			g.tube([[Vector3(-r * 1.2, 0, 0), r * 0.8, r * 0.8], [Vector3(r * 1.2, 0, 0), r * 0.8, r * 0.8]], 12)
			g.tube([[Vector3(0, r * 0.9, -0.15 * ln), r * 0.2, r * 0.2], [Vector3(0, r * 0.7, -0.8 * ln), r * 0.2, r * 0.2]], 8), self))
	L.append(_part("foot", func(g: Geo) -> void:
		g.set_mat(G.HULL if side == 0 else G.DHULL, B * (1.0 if side == 0 else 2.6), 0, 3)
		g.cyl(Vector3(0, 0.0, 0), r * 2.2, r * 1.4, r * 1.1, 10)
		g.set_mat(G.CARBON, Color.WHITE, 0, 2)
		for i in 3: g.box(Vector3(sin(i * TAU / 3) * r * 2.0, r * 0.3, -cos(i * TAU / 3) * r * 2.0), Vector3(r * 0.9, r * 0.6, r * 1.6), Basis(Vector3.UP, -i * TAU / 3), true), self))
	L.append_array([ph, Vector3.INF, s, a, b, Vector3.ZERO, false])
	for i in [1, 2, 3]: (L[i] as Node3D).top_level = true
	legs.append(L)
# ---------------------------------------------------------------- in and out
func seat() -> Vector3: return global_transform * Vector3(0, 0.95 if kind == "speeder" else EYE[kind].y - 1.0, 0.45 if kind == "speeder" else EYE[kind].z)
func eye() -> Vector3:
	if turret and kind in ["strider", "colossus", "tank"]: return turret.global_transform * (EYE[kind] - turret.position)
	return body.global_transform * EYE[kind]
func enter(s: Soldier) -> bool:
	if dead or man or s.dead or s.side != side: return false
	man = s
	s.veh = self
	s.yaw = yaw
	s.pitch = 0.0
	s.velocity = Vector3.ZERO
	s.col.set_deferred("disabled", true)
	s.collision_layer = 0
	idle = 0.0
	if k == "fly": speed = maxf(speed, float(d.sp) * 0.6)
	G.b.snd.at("engine", global_position, -4)
	G.b.got_in(s, self)
	return true
func leave(s: Soldier, force := false) -> void:
	if man != s: return
	if k in ["fly", "ship"] and not force and not dead and not s.dead: return
	man = null
	s.veh = null
	s.velocity = Vector3.ZERO
	var p := global_position + global_basis.x * (rad * 0.7 + 1.0)
	p.y = G.b.ground(p + Vector3.UP * 3) + 0.1
	s.global_position = p
	s.np = p
	s.pitch = 0
	if s.rig:
		s.rig.position = Vector3.ZERO
		s.rig.rotation = Vector3(0, s.yaw, 0)
		s.rig.visible = true
		s.rig.seat = false
	if not s.dead:
		s.col.set_deferred("disabled", false)
		s.collision_layer = 2 if s.side == 0 else 4
# ---------------------------------------------------------------- every frame
func tick(dt: float) -> void:
	t += dt
	hurt_t += dt
	if dead:
		dead_t += dt
		if k in ["fly"] and dead_t < 0.05: pass
		return
	var b := 0
	var m := Vector2.ZERO
	var ay := yaw
	var ap := 0.0
	if man:
		b = man.btn
		m = man.mv.limit_length(1)
		ay = man.yaw
		ap = man.pitch
		idle = 0.0
	else: idle += dt
	if puppet:
		global_position = global_position.lerp(np, 1.0 - exp(-dt * 12.0)) if global_position.distance_to(np) < 30 else np
		quaternion = quaternion.slerp(nq, 1.0 - exp(-dt * 12.0))
		yaw = rotation.y
	else:
		match k:
			"hover", "bike": _hover(dt, m, ay, b)
			"walk2", "walk4": _walk(dt, m, ay, b)
			"fly": _fly(dt, m, ay, ap, b)
			"ship": _ship(dt, m, ay, b)
	if turret:
		var want := wrapf(ay - yaw, -PI, PI)
		if kind == "colossus": want = clampf(want, -0.9, 0.9)
		if kind == "strider": want = clampf(want, -1.5, 1.5)
		turret.rotation.y = lerp_angle(turret.rotation.y, want, 1.0 - exp(-dt * 7.0))
		if guns_: guns_.rotation.x = lerpf(guns_.rotation.x, clampf(ap - tilt.x, -0.5, 0.6), 1.0 - exp(-dt * 9.0))
	for L: Array in legs: _step(L, dt)
	fire_t -= dt
	rock_t = maxf(0, rock_t - dt)
	if man and not puppet and not G.b.over_t > 0:
		if b & Soldier.FIRE and fire_t <= 0: _fire()
		if b & Soldier.AB1 and not man.was & Soldier.AB1 and rock_t <= 0: _special()
		if b & Soldier.AB2 and not man.was & Soldier.AB2 and man.cd[1] <= 0:
			man.cd[1] = 25.0
			man.cdm[1] = 25.0
			hp = minf(hpmax, hp + hpmax * 0.3)
			G.b.snd.at("heal", global_position, 0)
		for i in 3: man.cd[i] = maxf(0.0, man.cd[i] - dt)
		man.cd[0] = rock_t
		man.cdm[0] = 9.0
	if hp < hpmax * 0.4 and randf() < dt * 12: G.b.fx.put("smoke", global_position + Fx.rv(rad * 0.3) + Vector3.UP * lift, Vector3.UP * 2, rad * 0.35, Color(0.12, 0.11, 0.1, 0.7))
	if hp < hpmax * 0.2 and randf() < dt * 14: G.b.fx.put("fire", global_position + Fx.rv(rad * 0.3) + Vector3.UP * lift, Vector3.UP * 2, rad * 0.2, Color(1, 0.55, 0.2))
	if k == "ship": _guns(dt)
	fxs.x = maxf(0.0, fxs.x - dt * 6.0)
	_noise(b)
func _noise(b: int) -> void:
	if eng == null and man and k != "ship":
		eng = G.b.snd.loop("hum" if k in ["hover", "bike"] else "jet" if k == "fly" else "walk", self, rad * 7.0)
	if eng:
		eng.stream_paused = man == null
		eng.pitch_scale = clampf(0.7 + speed / float(d.sp) * 0.6 + (0.25 if b & Soldier.SPRINT else 0.0), 0.5, 1.8)
func _hover(dt: float, m: Vector2, ay: float, b: int) -> void:
	var sp: float = d.sp
	boost = minf(1.0, boost + dt * 0.12)
	if b & Soldier.SPRINT and boost > 0.05 and m.y > 0:
		sp *= 1.55
		boost -= dt * 0.35
	if k == "bike":
		yaw = lerp_angle(yaw, ay, 1.0 - exp(-dt * 4.5)) if man else yaw
		m.x *= 0.35
	elif man: yaw = rotate_toward(yaw, ay, dt * 1.1 * (1.0 if absf(m.y) + absf(m.x) > 0.1 else 0.0))
	var want := Basis(Vector3.UP, yaw) * Vector3(m.x * 0.6, 0, -m.y) * sp
	var h := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-dt * (1.7 if k == "hover" else 2.4)))
	var p := global_position
	var f := Basis(Vector3.UP, yaw)
	var fr := G.b.ground(p + f * Vector3(0, 2.5, -rad * 0.7))
	var bk := G.b.ground(p + f * Vector3(0, 2.5, rad * 0.7))
	var l := G.b.ground(p + f * Vector3(-rad * 0.4, 2.5, 0))
	var r := G.b.ground(p + f * Vector3(rad * 0.4, 2.5, 0))
	var y := maxf((fr + bk + l + r) * 0.25, G.b.map.water) + 0.35 + sin(t * 1.7) * 0.07
	velocity = Vector3(h.x, clampf((y - p.y) * 7.0, -14, 14), h.z)
	speed = h.length()
	move_and_slide()
	if is_on_wall() and speed > 12 and k == "bike": hurt(dt * 160, null)
	var la := f.inverse() * h
	tilt = tilt.lerp(Vector2(clampf(atan2(fr - bk, rad * 1.4), -0.5, 0.5) , clampf(atan2(r - l, rad * 0.8), -0.4, 0.4)), 1.0 - exp(-dt * 5))
	bank = lerpf(bank, clampf(wrapf(ay - yaw, -PI, PI) * 1.2, -0.6, 0.6) if k == "bike" else -la.x * 0.012, 1.0 - exp(-dt * 6))
	global_basis = f * Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y + bank)
	if speed > 3 and randf() < dt * speed: G.b.fx.put("smoke", p + f * Vector3(randf_range(-1, 1) * rad * 0.4, 0.1, rad * 0.6), Vector3(0, 1, 0) + Fx.rv(0.6), rad * 0.3, G.b.map.dust * Color(1, 1, 1, 0.4))
	_limits()
	if k == "bike" and speed > 14 and man:
		for e: Soldier in G.b.men:
			if not e.dead and e.side != side and e.veh == null and e.global_position.distance_to(p) < 2.0: e.hurt(200, man, h.normalized(), false, "ram")
func _limits() -> void:
	if G.b.map.inside:
		if global_position.y < -25: hurt(99999, null)
		return
	global_position.x = clampf(global_position.x, -146, 146)
	global_position.z = clampf(global_position.z, -146, 146)
func _walk(dt: float, m: Vector2, ay: float, _b: int) -> void:
	if man: yaw = rotate_toward(yaw, ay, dt * (1.0 if k == "walk2" else 0.35) * clampf(m.length() * 2.0, 0.0, 1.0))
	var want := Basis(Vector3.UP, yaw) * Vector3(m.x * 0.4, 0, -m.y) * float(d.sp)
	var h := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-dt * 2.5))
	speed = h.length()
	var y := G.b.ground(global_position + Vector3(0, 3, 0))
	velocity = Vector3(h.x, clampf((y - global_position.y) * 4.0, -8, 8), h.z)
	move_and_slide()
	var was := gait
	gait += dt * speed / (3.6 if k == "walk2" else 7.0)
	global_basis = Basis(Vector3.UP, yaw)
	body.position.y = sin(gait * TAU * 2.0) * (0.12 if k == "walk2" else 0.25) * clampf(speed / float(d.sp), 0, 1)
	body.rotation.z = sin(gait * TAU) * 0.03 * clampf(speed / float(d.sp), 0, 1)
	_limits()
	if speed > 0.5 and floori(gait * 2) != floori(was * 2):
		G.b.snd.at("stomp", global_position, 2 if k == "walk4" else -4, 0.7 if k == "walk4" else 1.1)
		var cam := get_viewport().get_camera_3d()
		if cam: G.b.fx.shake = minf(1.0, G.b.fx.shake + clampf(1.0 - cam.global_position.distance_to(global_position) / (45.0 if k == "walk4" else 18.0), 0, 1) * 0.35)
		for e: Soldier in G.b.men:
			if not e.dead and e.side != side and e.veh == null and Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < rad * 0.45: e.hurt(400, man, Vector3.DOWN, false, "ram")
func _step(L: Array, dt: float) -> void:
	var hip: Vector3 = body.global_transform * (L[0] as Vector3)
	var a: float = L[7]
	var b: float = L[8]
	var f := Basis(Vector3.UP, yaw)
	var rest := global_position + f * Vector3(L[0].x * 1.12, 0, L[0].z)
	var ph := fposmod(gait + float(L[4]), 1.0)
	var go := clampf(speed / float(d.sp), 0, 1)
	var stride := (1.6 if k == "walk2" else 3.0) * go
	var dir := velocity.normalized() if speed > 0.2 else Vector3.ZERO
	var goal := rest
	var up := 0.0
	if ph < 0.65: goal += dir * stride * (0.5 - ph / 0.65)
	else:
		var u := (ph - 0.65) / 0.35
		goal += dir * stride * (u - 0.5)
		up = sin(u * PI) * (0.7 if k == "walk2" else 1.6) * go
	goal.y = G.b.ground(goal + Vector3.UP * 3.0) if G.b.near_cam(global_position, 90) else global_position.y
	if L[5] == Vector3.INF: L[5] = goal
	L[5] = (L[5] as Vector3).lerp(goal, 1.0 - exp(-dt * 14.0))
	var ft: Vector3 = L[5] + Vector3.UP * (up + float(b) * 0.07)
	var v := ft - hip
	var ln := clampf(v.length(), absf(a - b) + 0.05, (a + b) * 0.998)
	v = v.normalized()
	var x := (a * a - b * b + ln * ln) / (2.0 * ln)
	var pole := f * Vector3(0, 0, 1.0 if k == "walk2" else (-1.0 if L[0].z < 0 else 1.0))
	pole = (pole - v * pole.dot(v)).normalized()
	var kn := hip + v * x + pole * sqrt(maxf(0.0, a * a - x * x))
	var n1: Node3D = L[1]
	var n2: Node3D = L[2]
	n1.global_transform = Transform3D(Basis.looking_at(kn - hip, f.x.cross(kn - hip)), hip)
	n2.global_transform = Transform3D(Basis.looking_at(ft - kn, f.x.cross(ft - kn)), kn)
	(L[3] as Node3D).global_transform = Transform3D(f, L[5] + Vector3.UP * up)
func _fly(dt: float, m: Vector2, ay: float, ap: float, b: int) -> void:
	var top: float = d.sp
	var want := top * (0.62 + 0.38 * m.y) if man else top * 0.5
	boost = minf(1.0, boost + dt * 0.10)
	if b & Soldier.SPRINT and boost > 0.03:
		want = top * 1.6
		boost -= dt * 0.30
	speed = lerpf(speed, want, 1.0 - exp(-dt * 1.4))
	if man:
		var cur := Basis(global_basis.get_rotation_quaternion())
		var goal := Basis(Vector3.UP, ay) * Basis(Vector3.RIGHT, ap)
		var turn: float = {"fighter": 1.7, "interceptor": 2.2, "bomber": 0.95}[kind]
		var f0 := -cur.z
		var f1 := -goal.z
		var an := f0.angle_to(f1)
		if an > 0.0005:
			var fq := Quaternion(f0, f1) if an < PI - 0.01 else Quaternion(Vector3.UP, PI)
			f0 = Quaternion.IDENTITY.slerp(fq, clampf(turn * dt / an * clampf(an * 3.5, 0.15, 1.0), 0, 1)) * f0
		var side_ := (-cur.z).cross(f1).dot(Vector3.UP)
		bank = lerpf(bank, clampf(side_ * 2.6, -1.25, 1.25) - m.x * 0.4, 1.0 - exp(-dt * 3.5))
		if b & Soldier.ROLL and spin < 0: spin = 0.0
		var ro := 0.0
		if spin >= 0:
			spin += dt * 1.6
			ro = TAU * smoothstep(0, 1, spin)
			global_position += global_basis.x * dt * (24.0 if m.x >= 0 else -24.0) * sin(spin * PI)
			if spin >= 1: spin = -1.0
		var upv := Vector3.UP if absf(f0.y) < 0.99 else cur.y
		global_basis = Basis.looking_at(f0, upv) * Basis(Vector3.BACK, bank + ro)
	yaw = rotation.y
	velocity = -global_basis.z * speed
	var c := move_and_collide(velocity * dt)
	if c:
		var n := c.get_normal()
		hurt(speed * 4.0 + 60.0, null)
		G.b.fx.hit(c.get_position(), n, Color(1, 0.7, 0.4))
		global_position += n * 1.5
		if man:
			var nd := velocity.bounce(n).normalized().slerp(n, 0.4)
			man.yaw = atan2(-nd.x, -nd.z)
			man.pitch = asin(clampf(nd.y, -1, 1))
			global_basis = Basis.looking_at(nd, Vector3.UP if absf(nd.y) < 0.98 else Vector3.RIGHT)
		speed *= 0.6
	var lim := 950.0 if G.b.map.flying else 420.0
	var hp_ := Vector2(global_position.x, global_position.z)
	if hp_.length() > lim and man:  # turn round before the edge
		man.yaw = lerp_angle(man.yaw, atan2(global_position.x, global_position.z), dt * 2.5)
	if not G.b.map.flying:
		if global_position.y > 190 and man: man.pitch = minf(man.pitch, -0.1)
	elif absf(global_position.y) > 330 and man: man.pitch = -signf(global_position.y) * 0.25
	if G.b.near_cam(global_position, 220) and speed > top * 0.5:
		for x: float in ([-1.35, 1.35] if kind == "fighter" else [0.0] if kind == "interceptor" else [-3.0, 3.0]):
			G.b.fx.put("glow", global_transform * Vector3(x, 0.05, 4.2), velocity * 0.75, 0.9 + 0.7 * float(b & Soldier.SPRINT != 0), pal(side)[2])
func _ship(dt: float, m: Vector2, ay: float, _b: int) -> void:
	if man:
		yaw = rotate_toward(yaw, ay, dt * 0.05)
		speed = lerpf(speed, float(d.sp) * m.y, dt * 0.3)
	else: speed = lerpf(speed, 0.0, dt * 0.2)
	global_position += Basis(Vector3.UP, yaw) * Vector3(0, 0, -speed) * dt
	if G.b.map.flying: global_position = global_position.limit_length(930)
	global_basis = Basis(Vector3.UP, yaw)
# ---------------------------------------------------------------- weapons
func aim_dir(p: Vector3) -> Vector3:
	if man and man.look_p != Vector3.INF and man.look_p.distance_to(p) > 6: return (man.look_p - p).normalized()
	return man.fwd() if k != "fly" else -global_basis.z
func _fire() -> void:
	if fire_t < -0.05: fire_t = 0
	fire_t += 1.0 / float(d.rate)
	var ms: Array = guns_.get_meta("m")
	barrel = (barrel + 1) % ms.size()
	var p: Vector3 = guns_.global_transform * (ms[barrel] as Vector3)
	var dir := aim_dir(p)
	if k == "fly" and (-global_basis.z).dot(dir) < 0.94: dir = -global_basis.z
	if turret and not kind == "colossus" and (-guns_.global_basis.z).dot(dir) < 0.9: dir = -guns_.global_basis.z
	var c := G.BOLT[side] as Color
	var v := {"tank": 150.0, "colossus": 170.0, "capital": 420.0, "fighter": 520.0, "interceptor": 560.0, "bomber": 450.0}.get(kind, 220.0) as float
	var z := {"tank": 3.4, "colossus": 3.6, "capital": 9.0, "speeder": 1.2, "carrier": 1.2}.get(kind, 2.0) as float
	var r := G.b.bolt(p, dir * v, man, d.dmg, d.dmg * 0.75, c, d.splash, z)
	r.heavy = true
	G.b.fx.flash(p, dir, c, z * 0.8)
	G.b.snd.at("cannon" if float(d.splash) > 3 else "shot4" if k != "fly" else "shot2", p, 3 if float(d.splash) > 3 else -3, randf_range(0.92, 1.08))
	if kind in ["tank"]: velocity -= dir * 3.0
func _special() -> void:
	rock_t = 9.0
	var p := body.global_transform * (Vector3(0, 2.4, 0) if k != "fly" else Vector3(0, -1.0, 0))
	if kind == "bomber":
		for i in 6: G.b.later(i * 0.14, 0.0, func(_d: float, _s: Dictionary) -> void:
			if dead or man == null: return
			if G.b.map.flying:
				var r := G.b.bolt(global_transform * Vector3((i % 3 - 1) * 1.2, -1.5, -3), -global_basis.z * 160.0, man, 420.0, 420.0, Color(1, 0.6, 0.2), 14.0, 7.0)
				r.heavy = true
				r.smoke = true
			else: G.b.throw_("bomb", global_transform * Vector3(0, -2, 0), velocity * 0.8 + Vector3.DOWN * 4, man))
		G.b.snd.at("rocket", p, 0, 0.7)
		return
	var l: Array = []
	for v: Vehicle in G.b.vehs: if not v.dead and v.side != side and v.man and aim_dir(p).dot((v.global_position - p).normalized()) > 0.9 and v.global_position.distance_to(p) < 420: l.append(v)
	if l.is_empty() and k != "fly": for s: Soldier in G.b.men: if not s.dead and s.side != side and s.veh == null and aim_dir(p).dot((s.global_position - p).normalized()) > 0.9 and s.global_position.distance_to(p) < 110: l.append(s)
	for i in (4 if k != "ship" else 14):
		var r := G.b.bolt(p + Fx.rv(0.6) * (1.0 if k != "ship" else 9.0), aim_dir(p) * (140.0 if k == "fly" else 45.0) + Fx.rv(6), man, 170.0, 170.0, Color(1, 0.65, 0.3), 5.0, 3.0)
		if not l.is_empty(): r.home = l[i % l.size()]
		r.smoke = true
		r.heavy = true
	G.b.snd.at("rocket", p, 2)
func _guns(dt: float) -> void:  # the towers of a great ship look after themselves
	if puppet: return
	for q: Array in tur:
		q[1] -= dt
		if q[1] > 0: continue
		q[1] = randf_range(0.5, 1.4)
		var n: Node3D = q[0]
		var best: Vehicle = null
		var bd := 300.0
		for v: Vehicle in G.b.vehs:
			if v.dead or v.side == side or v.man == null: continue
			var ds := v.global_position.distance_to(n.global_position)
			if v.k == "ship": ds *= 0.25
			if ds < bd:
				bd = ds
				best = v
		if best == null: continue
		var tt := best.global_position + best.velocity * bd / 330.0 + Fx.rv(best.rad * (1.6 if best.k != "ship" else 5.0))
		var dir := (tt - n.global_position).normalized()
		if absf(dir.y) < 0.98: n.look_at(n.global_position + dir)
		var r := G.b.bolt(n.global_position + dir * 7.5, dir * 330.0, null, 38.0, 38.0, G.BOLT[side], 0.0 if best.k != "ship" else 4.0, 4.0)
		r.side = side
		r.heavy = true
		G.b.snd.at("cannon", n.global_position, -4)
func hurt(x: float, from: Soldier, heavy := false) -> void:
	if dead or puppet: return
	if from and from.side == side: return
	if not heavy: x *= ARM[kind]
	if k == "ship" and shielded(): x *= 0.12
	if from and from.brain and man and man.human: x *= [0.4, 0.65, 0.9, 1.2][clampi(G.cfg.diff, 0, 3)]
	hp -= x
	hurt_t = 0.0
	if from: by = from
	if man and man.brain and from: man.brain.hit_by(from)
	if man and G.b.me == man and G.b.hud and x > 1: G.b.hud.pain(Vector3.ZERO, x * 0.1)
	if hp <= 0: wreck()
func shielded() -> bool: return parts.any(func(p: Prop) -> bool: return not p.gone)
func wreck() -> void:
	if dead: return
	dead = true
	hp = 0
	var s := man
	var fx := G.b.fx
	fx.boom(global_position + Vector3.UP * (EYE[kind].y * 0.6), clampf(rad * 1.5, 4, 40))
	if k == "ship":
		for i in 26: G.b.later(i * 0.16, 0.0, func(_d: float, _s: Dictionary) -> void:
			var p := global_transform * Vector3(randf_range(-16, 16), randf_range(-8, 20), randf_range(-95, 80))
			fx.boom(p, randf_range(10, 32))
			G.b.snd.at("boom2", p, 6, randf_range(0.6, 1.0)))
	G.b.snd.at("boom2", global_position, 5, 0.9)
	if k not in ["fly", "ship"]: G.b.blast(global_position + Vector3.UP, rad * 1.6, 160.0, by, 0.8)
	if s:
		leave(s, true)
		s.st.erase("invul")
		if s.rig: s.rig.visible = false
		s.die(by, Vector3.UP, false, "blast")
	G.b.wrecked(self, by)
	collision_layer = 0
	for c in get_children(): if c is CollisionShape3D: c.set_deferred("disabled", true)
	if eng: eng.queue_free()
	eng = null
	if k == "fly": visible = false
	else:
		for m: Node in find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).set_instance_shader_parameter("fxs", Vector4(0, 0, 1, 0))
		if k in ["walk2", "walk4"]:  # the legs give way
			var tw := create_tween()
			tw.tween_property(body, "position:y", -(3.0 if k == "walk2" else 8.0), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(body, "rotation:z", 0.35, 0.9)
			for L: Array in legs: for i in [1, 2, 3]: (L[i] as Node3D).visible = i == 3
