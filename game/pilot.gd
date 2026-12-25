class_name Pilot extends Node
# The person at the screen: keys, mouse and pad go in, the picture comes out.
var first := false
var yaw := 0.0
var pitch := 0.0
var mouse := Vector2.ZERO
var zoom := 1.0
var dist := 2.6
var arms: Rig
var arms_for: Soldier
var arms_rig: Rig
var dead_t := 9.0
var killer: Soldier
var last := Vector3.ZERO
var block := false        # a menu is open: no moving
var auto := {}            # tests press buttons here
var free := false         # tests move the camera themselves
var over := 0.0
var sway := Vector3.ZERO
var side_ := 1.0
var hold_t := 0.0
func _ready() -> void:
	first = not G.cfg.third
	process_mode = Node.PROCESS_MODE_ALWAYS
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and G.held: mouse += (e as InputEventMouseMotion).relative
func died(k: Soldier) -> void:
	killer = k
	dead_t = 0.0
	last = G.b.me.global_position if G.b.me else Vector3.ZERO
func muzzle() -> Vector3:
	if arms and is_instance_valid(arms): return arms.gun2.global_transform * (arms.gun2.get_meta("muzzle", Vector3(0, 0, -0.3)) as Vector3) if G.b.me.left and arms.gun2 else arms.muzzle()
	return G.b.cam.global_position + G.b.cam.global_basis * Vector3(0.15, -0.12, -0.6)
func keys() -> int:
	var b := 0
	for a: Array in [["fire", 1], ["aim", 2], ["jump", 4], ["sprint", 8], ["crouch", 16], ["roll", 32], ["melee", 64], ["ab1", 128], ["ab2", 256], ["ab3", 512], ["ult", 1024], ["use", 2048], ["cool", 4096], ["emote", 8192]]:
		if Input.is_action_pressed(a[0]) and not G.testing(): b |= a[1]
	return b
func tick(dt: float) -> void:
	var b := G.b
	var s := b.me
	var cam := b.cam
	if free or s == null: return
	if s.dead:
		dead_t += dt
		_drop_arms()
		_watch(dt)
		mouse = Vector2.ZERO
		return
	if hold_t != s.deaths + 1000.0 * s.get_instance_id():  # just appeared
		hold_t = s.deaths + 1000.0 * s.get_instance_id()
		yaw = s.yaw
		pitch = s.pitch
		zoom = 1.0
	if s.veh and s.veh.k == "fly" and absf(wrapf(s.yaw - yaw, -PI, PI)) > 0.001 and Vector2(global(s.veh).x, global(s.veh).z).length() > (900 if b.map.flying else 400): yaw = s.yaw
	var v := Vector2.ZERO
	var btn := 0
	if not block and b.over_t <= 0:
		if G.testing():
			v = auto.get("mv", Vector2.ZERO)
			btn = auto.get("btn", 0)
			yaw = auto.get("yaw", yaw)
			pitch = auto.get("pitch", pitch)
		else:
			v = Input.get_vector("left", "right", "back", "fwd", 0.18)
			btn = keys()
		var lk := mouse * 0.0021 * float(G.cfg.sens)
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)) if not G.testing() else Vector2.ZERO
		if j.length() > 0.14:
			var k := 1.0
			if G.cfg.aim_help and Powers.target(s, 60.0, 0.9985): k = 0.5  # slower over an enemy
			lk += j * j.length() * dt * 3.4 * float(G.cfg.pad_sens) * k
		if G.cfg.invert: lk.y = -lk.y
		var zk := 1.0 / zoom
		yaw -= lk.x * zk
		pitch = clampf(pitch - lk.y * zk, -1.45, 1.45)
		if Input.is_action_just_pressed("squad") and not G.testing() and not block: b.command()
		if Input.is_action_just_pressed("view") and not G.testing():
			first = not first
			G.cfg.third = not first
	mouse = Vector2.ZERO
	s.yaw = yaw
	s.pitch = pitch
	s.mv = v
	s.btn = btn
	if b.net and not b.net.host: b.net.input(s)
	_view(dt, s, cam)
	# what lies under the crosshair
	var f := -cam.global_basis.z
	var from := cam.global_position + f * (0.0 if first and not s.veh else cam.global_position.distance_to(s.eye()) * 0.9 if s.veh == null else s.veh.rad * 1.3)
	var mask := 1 | (4 | 32 | 128 if s.side == 0 else 2 | 16 | 64)
	var h := b.ray(from, from + f * (420.0 if not b.map.flying else 900.0), mask)
	s.look_p = h.position if not h.is_empty() else from + f * 420.0
	b.hud.aim_at(h)
	last = s.global_position
func global(n: Node3D) -> Vector3: return n.global_position
func _view(dt: float, s: Soldier, cam: Camera3D) -> void:
	var want := 1.0
	var aimed := s.btn & Soldier.AIM != 0 and not s.blade() and s.roll_t <= 0
	if Look.cam and Look.v("dof") > 0:  # what is close goes soft while aiming
		Look.cam.dof_blur_near_enabled = aimed
		Look.cam.dof_blur_near_distance = 1.3
		Look.cam.dof_blur_near_transition = 0.8
	if s.veh: want = float(s.veh.d.zoom) if s.btn & Soldier.AIM else 1.0
	elif aimed: want = float(s.g().get("zoom", 1.3)) * (1.35 if "scope" in s.mods else 1.0)
	zoom = lerpf(zoom, want, 1.0 - exp(-dt * 14.0))
	cam.fov = clampf(float(G.cfg.fov) / zoom + (6.0 if s.btn & Soldier.SPRINT and s.velocity.length() > s.sp else 0.0), 6, 110)
	var sh := G.b.fx.shake * float(G.cfg.shake)
	var t := G.b.now
	var jit := Vector3(sin(t * 47) + sin(t * 31.3), sin(t * 41.7) + sin(t * 29), sin(t * 37)) * 0.011 * sh
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	if s.veh:
		_drop_arms()
		var c: Array = Vehicle.CAM[s.veh.kind]
		var v := s.veh
		if first and v.kind != "speeder" and v.k != "ship":
			var cb := v.body.global_basis if v.k == "fly" else B
			cam.global_transform = Transform3D(cb.orthonormalized() * Basis.from_euler(jit), v.eye() + (cb * Vector3(0, 0.12, 0.2) if v.k == "fly" else B * Vector3(0, 0.6, -0.8)))
			return
		var up := Vector3.UP * float(c[1])
		var piv := v.global_position + up
		var back := B.z * float(c[0]) / (1.0 + (zoom - 1.0) * 0.5)
		if v.k == "fly": piv = v.global_position + B.y * float(c[1])
		var h := G.b.ray(piv, piv + back, 1)
		var p: Vector3 = piv + back if h.is_empty() else (h.position as Vector3) + (h.normal as Vector3) * 0.4
		sway = sway.lerp(v.velocity * -0.012, 1.0 - exp(-dt * 3))
		cam.global_transform = Transform3D(B * Basis.from_euler(jit), p + sway)
		return
	if first:
		_first(dt, s, cam, B, jit, aimed)
		return
	_drop_arms()
	var melee := s.blade()
	var piv := s.global_position + Vector3(0, (1.52 if not s.btn & Soldier.CROUCH else 1.12) * s.S, 0)
	sway = sway.lerp(Vector3(0, piv.y, 0), 1.0 - exp(-dt * 16.0)) if absf(sway.y - piv.y) < 2.0 else Vector3(0, piv.y, 0)
	piv.y = sway.y
	dist = lerpf(dist, (3.5 if melee else 2.35) * (1.0 if not aimed else 0.55) + (0.5 if s.btn & Soldier.SPRINT and not aimed else 0.0) + (1.0 if s.has("whirl") else 0.0), 1.0 - exp(-dt * 9.0))
	var off := B.x * (0.30 if melee else 0.58 if not aimed else 0.47) + Vector3.UP * (0.22 if melee else 0.06)
	var h0 := G.b.ray(piv, piv + off * 1.25, 1 | 8)
	if not h0.is_empty(): off *= clampf(piv.distance_to(h0.position) / off.length() - 0.3, 0.0, 1.0)
	var a := piv + off
	var z := a + B.z * dist
	var h := G.b.ray(a, z + B.z * 0.25, 1 | 8)
	if not h.is_empty(): z = a + B.z * maxf(0.25, a.distance_to(h.position) - 0.25)
	cam.global_transform = Transform3D(B * Basis.from_euler(jit), z)
	s.rig.sk.visible = z.distance_to(piv) > 0.62
func _first(dt: float, s: Soldier, cam: Camera3D, B: Basis, jit: Vector3, aimed: bool) -> void:
	if arms == null or arms_rig != s.rig:
		_drop_arms()
		arms = Rig.new()
		cam.add_child(arms)
		arms.build({"side": s.side, "cls": s.cls, "hero": s.hero, "fp": true, "skin": G.prog.skin.get(s.cls, "")})
		var o := Kit.outfit(s.gun, s.side, s.hero)
		arms.arm(o[0], o[1])
		arms_for = s
		arms_rig = s.rig
		for m: Node in arms.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.rig.sk.visible = false
	if s.rig.cape: s.rig.cape.m.visible = false
	var sp := Vector2(s.velocity.x, s.velocity.z).length()
	var bob := Vector3(sin(arms.phase) * 0.012, absf(cos(arms.phase)) * 0.018, 0) * clampf(sp / 5.0, 0, 1) * (0.2 if aimed else 1.0) if s.floor_ else Vector3.ZERO
	var roll := 0.0
	if s.roll_t > 0: roll = -TAU * smoothstep(0, 1, 1.0 - s.roll_t / 0.62) * 0.0 - sin((1.0 - s.roll_t / 0.62) * PI) * 0.35
	cam.global_transform = Transform3D(B * Basis.from_euler(jit + Vector3(roll, 0, 0)), s.eye() + B * bob + Vector3(0, -sin(clampf(s.roll_t / 0.62, 0, 1) * PI) * 0.7, 0))
	arms.position = Vector3(0.0, -1.67, -0.09) if aimed else Vector3(0.03, -1.65, -0.02)
	arms.vel = Basis(Vector3.UP, -yaw) * s.velocity * Vector3(1, 0, 1)
	arms.aim = s.rig.aim if not aimed else move_toward(arms.aim, 1.0, dt * 8)
	arms.sprint = s.rig.sprint
	arms.block = s.rig.block
	arms.air = not s.floor_
	arms.kick = s.rig.kick
	arms.act = s.rig.act
	arms.act_t = s.rig.act_t
	arms.act_len = s.rig.act_len
	arms.crouch = 0.0
	arms.tick(dt)
	arms.visible = zoom < 2.2 and s.emote <= 0
func _drop_arms() -> void:
	if arms:
		arms.queue_free()
		arms = null
	var s := G.b.me
	if s and s.rig: s.rig.sk.visible = true
func _watch(dt: float) -> void:  # after a fall, and over the map while choosing
	var b := G.b
	var cam := b.cam
	cam.fov = lerpf(cam.fov, 60, dt * 4)
	if dead_t < 3.2:
		var at := last + Vector3.UP * 0.8
		var to := Vector3(sin(yaw), 0, cos(yaw))
		if killer and is_instance_valid(killer) and not killer.dead:
			var d := last - killer.global_position
			d.y = 0
			if d.length() > 1: to = d.normalized()
		var p := at + to * (2.6 + dead_t * 0.5) + Vector3.UP * (1.0 + dead_t * 0.4)
		var h := b.ray(at, p, 1)
		if not h.is_empty(): p = (h.position as Vector3) + (at - p).normalized() * 0.3
		cam.global_position = cam.global_position.lerp(p, 1.0 - exp(-dt * 6)) if cam.global_position.distance_to(p) < 30 else p
		if cam.global_position.distance_to(at) > 0.1: cam.look_at(at + (Vector3.ZERO if killer == null or not is_instance_valid(killer) else (killer.global_position + Vector3.UP - at).limit_length(3)))
		return
	over += dt * 0.05
	if b.map.flying:
		cam.global_position = Vector3(sin(over) * 330, 90, 760 * (1 if b.my_side == 0 else -1) + cos(over) * 200)
		cam.look_at(Vector3(0, 0, 780 * (1 if b.my_side == 0 else -1)))
		return
	var o := b.map.bases[b.rules.home(b.my_side)]
	if b.map.id == "cruiser":
		var q := b.map.posts[2] + Vector3(sin(over) * 5, 4.2, cos(over) * 6)
		cam.global_position = q
		cam.look_at(b.map.posts[2] + Vector3(0, 1, 0) + Vector3(sin(over * 1.7), 0, cos(over * 1.7)) * 9)
		return
	var ctr := o * 0.45
	cam.global_position = ctr + Vector3(sin(over) * 62, 46, cos(over) * 62)
	cam.look_at(o * 0.2 + Vector3(0, 2, 0))
