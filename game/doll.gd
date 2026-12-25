class_name Doll3 extends SubViewportContainer
# A fighter or a machine on a turning plate. Drag to turn it.
var vp := SubViewport.new()
var cam := Camera3D.new()
var plate := Node3D.new()
var rig: Rig
var veh: Vehicle
var stand: Node3D
var turn := 0.35
var spin := 0.0
var idle := 0.0
var key := ""
var t := 0.0
var close := 0.0
func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.66, 0.74)
	e.environment.ambient_light_energy = 0.38
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.tonemap_exposure = 1.05
	e.environment.adjustment_enabled = true
	e.environment.adjustment_saturation = 1.3
	e.environment.ssao_enabled = true
	vp.add_child(e)
	for a: Array in [[Vector3(-34, 32, 0), Color(1, 0.93, 0.84), 1.15, true], [Vector3(-14, 165, 0), Color(0.45, 0.72, 1), 1.5, false], [Vector3(-8, -65, 0), Color(0.75, 0.82, 1), 0.45, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = a[0]
		l.light_color = a[1]
		l.light_energy = a[2]
		l.shadow_enabled = a[3]
		vp.add_child(l)
	vp.add_child(plate)
	var g := Geo.new()
	g.solid = false
	g.set_mat(G.DHULL, Color(1.3, 1.3, 1.4), 0, 1.5)
	g.cyl(Vector3(0, -0.16, 0), 0.95, 0.85, 0.16, 40)
	g.set_mat(G.WHITE, Color(0.35, 0.8, 1), 2.5, 1)
	g.cyl(Vector3(0, -0.09, 0), 0.93, 0.92, 0.02, 40, false)
	stand = Kit.inst(g.mesh(), G.mat("surf"))
	plate.add_child(stand)
	vp.add_child(cam)
	cam.current = true
	cam.fov = 28
func show_(what: String, side: int, gun := "", skin := "") -> void:
	var k := str([what, side, gun, skin])
	if k == key: return
	key = k
	if rig: rig.queue_free()
	if veh: veh.queue_free()
	rig = null
	veh = null
	if Data.VEH.has(what):
		veh = Vehicle.new()
		veh.kind = what
		veh.side = side
		veh.d = Data.VEH[what]
		veh.k = veh.d.k
		veh.body = Node3D.new()
		veh.add_child(veh.body)
		veh._shape()
		plate.add_child(veh)
		stand.visible = false
		if veh.legs.size(): _legs()
	else:
		rig = Rig.new()
		stand.visible = true
		plate.add_child(rig)
		var h := what if Data.HEROES.has(what) else ""
		rig.build({"side": side, "cls": what if h == "" else "", "hero": h, "skin": skin})
		var w: String = Data.HEROES[h].wp if h != "" else gun if gun != "" else "lancer"
		var o := Kit.outfit(w, side, h)
		rig.arm(o[0], o[1])
	spin = 1.5
func _legs() -> void: pass
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn += (e as InputEventMouseMotion).relative.x * 0.011
		idle = 0.0
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP: close = minf(1, close + 0.15)
		elif (e as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN: close = maxf(0, close - 0.15)
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt
	idle += dt
	if not G.testing(): turn += Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * dt * 3.0 if absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.2 else 0.0
	if idle > 2.5: turn += dt * 0.25
	spin = maxf(0, spin - dt * 2.0)
	plate.rotation.y = PI + turn + spin * spin
	if rig:
		if rig.act == "" and fmod(t, 7.0) < dt and rig.hold in ["blade", "staff", "twinblade"]: rig.play(["cut0", "cut1", "cut2"].pick_random(), 0.7)
		rig.tick(dt)
		cam.look_at_from_position(Vector3(0, 1.25 + close * 0.25, 5.0 - close * 3.2), Vector3(0, 0.93 + close * 0.6, 0))
	elif veh:
		veh.visible = true
		var r: float = Vehicle.RAD[veh.kind]
		var y: float = Vehicle.EYE[veh.kind].y * 0.45 if veh.k in ["walk2", "walk4", "hover"] else 0.0
		for L: Array in veh.legs: _leg(L)
		cam.look_at_from_position(Vector3(0, y + r * 1.1, r * (5.4 - close * 2.0)), Vector3(0, y, 0))
func _leg(L: Array) -> void:
	var T := veh.global_transform
	var hip: Vector3 = T * (L[0] as Vector3)
	var ft: Vector3 = T * Vector3(L[0].x * 1.12, 0.3, L[0].z)
	var a: float = L[7]
	var b: float = L[8]
	var v := ft - hip
	var ln := clampf(v.length(), 0.1, (a + b) * 0.998)
	v = v.normalized()
	var x := (a * a - b * b + ln * ln) / (2.0 * ln)
	var pole := T.basis * Vector3(0, 0, 1.0 if veh.k == "walk2" or L[0].z > 0 else -1.0)
	pole = (pole - v * pole.dot(v)).normalized()
	var kn := hip + v * x + pole * sqrt(maxf(0.0, a * a - x * x))
	(L[1] as Node3D).global_transform = Transform3D(Basis.looking_at(kn - hip, T.basis.x.cross(kn - hip)), hip)
	(L[2] as Node3D).global_transform = Transform3D(Basis.looking_at(ft - kn, T.basis.x.cross(ft - kn)), kn)
	(L[3] as Node3D).global_transform = Transform3D(T.basis, ft - Vector3.UP * 0.3)
