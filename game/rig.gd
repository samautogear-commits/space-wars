class_name Rig extends Node3D
# A fighter that moves: bones, legs that follow the ground speed, arms that really hold the weapon, falling bodies, capes.
const PAR := [-1, 0, 1, 2, 2, 4, 5, 2, 7, 8, 0, 10, 11, 0, 13, 14, 3]
const RST: Array[Vector3] = [Vector3(0, 0.95, 0), Vector3(0, 1.06, 0), Vector3(0, 1.26, 0), Vector3(0, 1.53, 0), Vector3(-0.176, 1.44, 0), Vector3(-0.204, 1.17, 0), Vector3(-0.2215, 0.92, 0), Vector3(0.176, 1.44, 0), Vector3(0.204, 1.17, 0), Vector3(0.2215, 0.92, 0), Vector3(-0.088, 0.93, 0), Vector3(-0.1, 0.5, 0), Vector3(-0.106, 0.08, 0), Vector3(0.088, 0.93, 0), Vector3(0.1, 0.5, 0), Vector3(0.106, 0.08, 0), Vector3(0, 1.625, 0.0)]
const NM := ["hips", "spine", "chest", "head", "lua", "lfa", "lh", "rua", "rfa", "rh", "lt", "ls", "lf", "rt", "rs", "rf", "jaw"]
var sk := Skeleton3D.new()
var mi := MeshInstance3D.new()
var gun: Node3D      # the weapon, moved by hand; the arms follow
var gun2: Node3D
var hold := "rifle"  # rifle, pistol, dual, blade, staff, twinblade, heavy, orb
var fp := false
var S := 1.0
# what the fighter is doing
var vel := Vector3.ZERO  # in its own directions
var pitch := 0.0
var aim := 0.0
var crouch := 0.0
var air := false
var sprint := 0.0
var roll := -1.0
var roll_dir := Vector3.FORWARD
var block := 0.0
var jet := false
var stun := false
var seat := false
var dead := false
var kick := 0.0
var flinch := Vector2.ZERO
var act := ""
var act_t := 0.0
var act_len := 0.4
var talk := 0.0
var t := randf() * 10.0
var phase := randf() * 6.0
var hipy := 0.0
var bob := 0.0
var land := 0.0
var q: Array[Quaternion] = []
var tg: Array[Vector3] = []
var gx := Transform3D()   # the weapon in the space of the body
var gx2 := Transform3D()
var gset := false
var doll: Doll
var cape: Cape
static var skin: Skin
func build(l: Dictionary) -> void:
	add_child(sk)
	fp = l.get("fp", false)
	for i in NM.size():
		sk.add_bone(NM[i])
		sk.set_bone_parent(i, PAR[i])
		var o: Vector3 = RST[i] - (RST[PAR[i]] if PAR[i] >= 0 else Vector3.ZERO)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, o))
		sk.set_bone_pose_position(i, o)
		q.append(Quaternion.IDENTITY)
		tg.append(Vector3.ZERO)
	mi.mesh = Suit.mesh(l)
	mi.material_override = G.mat("surf")
	if skin == null: skin = sk.create_skin_from_rest_transforms()
	sk.add_child(mi)
	mi.skin = skin
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3, 3))
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var h: String = l.get("hero", "")
	S = {"brakk": 1.12, "rhule": 1.07, "halcyon": 1.10, "vexis": 1.06, "nyx": 1.03, "juno": 0.95, "sela": 0.97, "wren": 0.95}.get(h, 1.05 if l.get("cls", "") == "heavy" else 1.0)
	if fp: S = 1.0
	sk.scale = Vector3.ONE * S
	if not fp and (h in ["sela", "orin", "vexis", "nyx", "ilya", "rhule", "ophra"] or h == "" and l.get("cls", "") == "officer"):
		var c := Suit.colours(l)
		cape = Cape.new()
		cape.half = h == ""
		cape.setup(self, c[1] if h in ["sela", "vexis", "rhule", "ophra", ""] else c[0] * 1.2, 0.95 if h != "" else 0.6)
func arm(kind: String, guns: Array) -> void:
	hold = kind
	for x: Node3D in [gun, gun2]:
		if x: x.queue_free()
	gun = guns[0]
	sk.add_child(gun)
	gun2 = guns[1] if guns.size() > 1 else null
	if gun2: sk.add_child(gun2)
	gset = false
func play(a: String, ln: float) -> void:
	act = a
	act_t = 0.0
	act_len = maxf(ln, 0.05)
func wake() -> void:
	dead = false
	doll = null
	act = ""
	gset = false
	if gun: gun.visible = true
	if gun2: gun2.visible = true
	sk.position = Vector3.ZERO
	for i in NM.size(): sk.set_bone_pose_position(i, RST[i] - (RST[PAR[i]] if PAR[i] >= 0 else Vector3.ZERO))
static func eul(v: Vector3) -> Quaternion: return Quaternion.from_euler(v * (PI / 180.0))
# where the weapon is: [place, turn in degrees] in the space of the chest, before looking up or down
func _pose() -> Array:
	match hold:
		"rifle", "heavy":
			var a := Vector3(0.115, 1.275, -0.235)
			var r := Vector3(-4, 6, 0)
			if hold == "heavy":
				a = Vector3(0.17, 1.10, -0.20)
				r = Vector3(2, 3, 0)
			a = a.lerp(Vector3(0.062, 1.475, -0.255) if hold == "rifle" else Vector3(0.115, 1.29, -0.24), aim)
			r = r.lerp(Vector3.ZERO, aim)
			a = a.lerp(Vector3(0.05, 1.18, -0.27), sprint)
			r = r.lerp(Vector3(24, 58, 0), sprint)
			return [a, r]
		"pistol":
			var a := Vector3(0.09, 1.30, -0.36).lerp(Vector3(0.035, 1.505, -0.47), aim)
			return [a.lerp(Vector3(0.20, 1.12, -0.20), sprint), Vector3(0, 4, 0).lerp(Vector3(-45, 20, 0), sprint)]
		"dual": return [Vector3(0.16, 1.32, -0.42).lerp(Vector3(0.13, 1.46, -0.48), aim).lerp(Vector3(0.24, 1.10, -0.16), sprint), Vector3(0, 2, 0).lerp(Vector3(-50, 0, 0), sprint)]
		"orb": return [Vector3(0.22, 1.18, -0.30).lerp(Vector3(0.10, 1.38, -0.42), maxf(aim, block)), Vector3.ZERO]
	var c := sin(t * 1.6) * 0.012
	var a := Vector3(0.20, 1.10 + c, -0.30)  # blades: ready, tip up and forward
	var r := Vector3(48, 16, 0)
	if hold == "staff" or hold == "twinblade":
		a = Vector3(0.16, 1.14 + c, -0.30)
		r = Vector3(62, 60, 0)
	a = a.lerp(Vector3(0.30, 1.00, 0.02), sprint)
	r = r.lerp(Vector3(-160, 20, 0), sprint)
	a = a.lerp(Vector3(0.05, 1.32, -0.40), block)
	r = r.lerp(Vector3(48 + sin(t * 9) * 5, 78, 0), block)
	return [a, r]
const SW := {  # strikes: [part of the time, place, turn]
	"cut0": [[0.0, Vector3(0.34, 1.62, -0.05), Vector3(120, -30, 0)], [0.32, Vector3(0.36, 1.66, 0.0), Vector3(130, -40, 0)], [0.55, Vector3(0.05, 1.28, -0.56), Vector3(5, 20, 0)], [0.72, Vector3(-0.30, 1.02, -0.36), Vector3(-35, 95, 0)], [1.0, Vector3(-0.28, 1.05, -0.30), Vector3(-20, 105, 0)]],
	"cut1": [[0.0, Vector3(-0.32, 1.18, -0.28), Vector3(5, 115, 0)], [0.28, Vector3(-0.34, 1.24, -0.18), Vector3(10, 135, 0)], [0.55, Vector3(0.05, 1.28, -0.58), Vector3(0, 0, 0)], [0.75, Vector3(0.42, 1.30, -0.28), Vector3(5, -95, 0)], [1.0, Vector3(0.38, 1.25, -0.22), Vector3(20, -90, 0)]],
	"cut2": [[0.0, Vector3(0.12, 1.72, -0.10), Vector3(140, 0, 0)], [0.35, Vector3(0.10, 1.80, 0.0), Vector3(165, 0, 0)], [0.60, Vector3(0.05, 1.20, -0.58), Vector3(-15, 0, 0)], [0.8, Vector3(0.05, 0.92, -0.45), Vector3(-45, 0, 0)], [1.0, Vector3(0.10, 0.98, -0.40), Vector3(-20, 0, 0)]],
	"stab": [[0.0, Vector3(0.25, 1.22, 0.02), Vector3(0, 5, 0)], [0.30, Vector3(0.27, 1.24, 0.10), Vector3(0, 5, 0)], [0.50, Vector3(0.06, 1.32, -0.62), Vector3(2, 0, 0)], [0.8, Vector3(0.08, 1.30, -0.58), Vector3(2, 0, 0)], [1.0, Vector3(0.18, 1.15, -0.32), Vector3(30, 10, 0)]],
	"throw": [[0.0, Vector3(0.34, 1.62, 0.05), Vector3(110, 0, 0)], [0.4, Vector3(0.36, 1.68, 0.12), Vector3(130, 0, 0)], [0.65, Vector3(0.10, 1.40, -0.58), Vector3(0, 0, 0)], [1.0, Vector3(0.10, 1.30, -0.50), Vector3(0, 0, 0)]],
	"bash": [[0.0, Vector3(0.15, 1.30, -0.10), Vector3(20, 40, 0)], [0.25, Vector3(0.18, 1.32, -0.02), Vector3(20, 60, 0)], [0.50, Vector3(0.0, 1.36, -0.55), Vector3(10, 80, 0)], [1.0, Vector3(0.115, 1.275, -0.235), Vector3(-4, 6, 0)]]}
func tick(dt: float) -> void:
	t += dt
	act_t += dt
	if act != "" and act_t >= act_len: act = ""
	kick = maxf(0.0, kick - dt * 9.0)
	land = maxf(0.0, land - dt * 4.0)
	flinch = flinch.lerp(Vector2.ZERO, 1.0 - exp(-dt * 9.0))
	if dead:
		if doll: doll.tick(dt)
		if cape: cape.tick(dt)
		return
	tg.fill(Vector3.ZERO)
	var sp := Vector2(vel.x, vel.z).length()
	var w := clampf(sp / 1.5, 0, 1)
	var run := clampf((sp - 2.8) / 3.2, 0, 1)
	var back := vel.z > 0.4 and vel.z > absf(vel.x) * 0.6
	var want := 0.0
	if sp > 0.4: want = clampf(atan2(-vel.x, -vel.z) if not back else atan2(vel.x, vel.z), -1.25, 1.25)
	elif not gset: want = 0.0
	hipy = lerp_angle(hipy, want, 1.0 - exp(-dt * 9.0))
	phase += dt * (3.0 + sp * 1.42) / S * (1.0 if sp > 0.25 else 0.0) * (-1.0 if back else 1.0)
	var s := sin(phase)
	var c := cos(phase)
	var br := sin(t * 1.7)
	var by := 0.0
	var hp := Vector3(-4.0 * run - 10.0 * sprint, rad_to_deg(hipy), 0)
	if air:
		tg[10] = Vector3(38, 0, -4)
		tg[11] = Vector3(-62, 0, 0)
		tg[13] = Vector3(-6, 0, 4)
		tg[14] = Vector3(-38, 0, 0)
		if jet:
			tg[10] = Vector3(8 + sin(t * 3) * 4, 0, -5)
			tg[11] = Vector3(-34, 0, 0)
			tg[13] = Vector3(-12 - sin(t * 3) * 4, 0, 5)
			hp.x = -clampf(-vel.z * 1.8, -25, 35)
	else:
		var st := lerpf(24, 44, run) * w
		var kn := lerpf(36, 86, run) * w
		tg[10] = Vector3(s * st + run * 9, 0, -3 - 3 * (1 - w))
		tg[13] = Vector3(-s * st + run * 9, 0, 3 + 3 * (1 - w))
		tg[11] = Vector3(-maxf(0, c) * kn - 5, 0, 0)
		tg[14] = Vector3(-maxf(0, -c) * kn - 5, 0, 0)
		tg[12] = Vector3(-s * 13 * w + maxf(0, c) * 14 * run, 0, 0)
		tg[15] = Vector3(s * 13 * w + maxf(0, -c) * 14 * run, 0, 0)
		by = -absf(s) * 0.034 * w * (1 + run) + 0.018 * w - land * 0.18
		if w < 0.2:  # standing: one foot forward, like somebody ready to shoot
			var k := 1.0 - w * 5.0
			hp.y += -22.0 * k
			tg[10] += Vector3(9, 0, 0) * k
			tg[13] += Vector3(-9, 0, 0) * k
			tg[11] += Vector3(-12, 0, 0) * k
			tg[14] += Vector3(-8, 0, 0) * k
			by -= 0.02 * k
	if crouch > 0.01 and not air:
		by -= 0.36 * crouch
		tg[10] += Vector3(66, 0, -4) * crouch
		tg[11] += Vector3(-92, 0, 0) * crouch
		tg[12] += Vector3(26, 0, 0) * crouch
		tg[13] += Vector3(18, 0, 6) * crouch
		tg[14] += Vector3(-92, 0, 0) * crouch
		tg[15] += Vector3(-8, 0, 0) * crouch
	if seat:
		by = -0.42
		hp = Vector3.ZERO
		for i: int in [10, 13]: tg[i] = Vector3(84, 0, -6.0 if i == 10 else 6.0)
		for i: int in [11, 14]: tg[i] = Vector3(-78, 0, 0)
	var pd := rad_to_deg(pitch)
	var tw := 0.0
	var lean := 0.0
	var A: Array = _pose()
	var gp: Vector3 = A[0]
	var gr: Vector3 = A[1]
	var stiff := 0.55
	var fr := 1.0
	if act != "":
		var u := act_t / act_len
		if SW.has(act):
			var kf: Array = SW[act]
			for i in range(1, kf.size()):
				if u <= kf[i][0]:
					var f := smoothstep(kf[i - 1][0], kf[i][0], u)
					gp = (kf[i - 1][1] as Vector3).lerp(kf[i][1], f)
					gr = (kf[i - 1][2] as Vector3).lerp(kf[i][2], f)
					break
			tw = clampf(gp.x * 95.0, -38, 42) * -1.0 + (12.0 if act == "bash" else 0.0)
			lean = -14.0 * sin(PI * clampf(u, 0, 1))
			fr = 3.0
	hp.y *= 1.0 if not seat else 0.0
	tg[0] = hp
	tg[1] = Vector3(-3 - 4 * run - 7 * sprint - 16 * crouch + br * 0.5 + pd * 0.22 + lean * 0.5 - flinch.y * 10 - land * 14, -hp.y * 0.5 + s * 4 * w + tw * 0.5, flinch.x * 12)
	tg[2] = Vector3(br * 1.0 + pd * 0.28 + lean * 0.5, -hp.y * 0.5 - s * 6 * w + tw * 0.5, 0)
	tg[3] = Vector3(4 * run + 12 * sprint + 12 * crouch + pd * 0.42 - lean, s * 2 * w - tw * 0.8, -3 * aim)
	tg[16] = Vector3(-7.0 * absf(sin(t * 13.0)) * talk, 0, 0)
	if stun: tg[3] += Vector3(-25, sin(t * 5) * 12, 0)
	if hold in ["rifle", "heavy", "pistol"] and act == "":
		tg[2].y += 14.0 * (1.0 - sprint) * (0.0 if hold == "pistol" else -1.0)
		tg[3].y -= 14.0 * (1.0 - sprint) * (0.0 if hold == "pistol" else -1.0)
	var a := 1.0 - exp(-dt * (16.0 if act == "" else 28.0))
	for i in q.size():
		if i >= 4 and i <= 9: continue
		q[i] = q[i].slerp(eul(tg[i]), a)
		sk.set_bone_pose_rotation(i, q[i])
	bob = lerpf(bob, by, a)
	if roll >= 0.0:  # over the shoulder
		var u := clampf(roll, 0, 1)
		var ax := Vector3(-roll_dir.z, 0, roll_dir.x) * -1.0
		var rq := Quaternion(ax.normalized(), -TAU * smoothstep(0, 1, u)) if ax.length() > 0.1 else Quaternion.IDENTITY
		var tuck := sin(PI * u)
		for i: int in [10, 13]: sk.set_bone_pose_rotation(i, eul(Vector3(105 * tuck, 0, 0)))
		for i: int in [11, 14]: sk.set_bone_pose_rotation(i, eul(Vector3(-125 * tuck, 0, 0)))
		sk.transform = Transform3D(Basis(rq) * S, Vector3(0, 0.55 * tuck, 0) - Basis(rq) * Vector3(0, 0.75 * tuck, 0) * S + Vector3(0, 0.15 * tuck, 0))
	else: sk.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * S), Vector3.ZERO)
	sk.set_bone_pose_position(0, RST[0] + Vector3(0, bob, 0))
	# the chest, by hand, so the arms can be worked out without asking the engine
	var T0 := Transform3D(Basis(q[0]), RST[0] + Vector3(0, bob, 0))
	var T1 := T0 * Transform3D(Basis(q[1]), RST[1] - RST[0])
	var T2 := T1 * Transform3D(Basis(q[2]), RST[2] - RST[1])
	var sway := Vector3(sin(phase) * 0.012 * w, absf(cos(phase)) * 0.014 * w + br * 0.003, 0) * (1.0 - aim * 0.6)
	var piv := T2 * Vector3(0.10, 0.17, 0)  # everything turns about the right shoulder
	var pr := Vector3(0.10, 1.43, 0)
	var rot := Basis(Vector3.RIGHT, pitch * (1.0 - sprint) * (1.0 if not SW.has(act) else 0.7))
	var gb := Basis.from_euler(gr * (PI / 180.0))
	var goal := Transform3D(rot * gb * Basis(Vector3.RIGHT, kick * 0.09), piv + rot * (gp - pr + sway) + rot * Vector3(0, 0, kick * 0.055))
	var gq := 1.0 - exp(-dt * 22.0 * fr) if gset else 1.0
	gx = Transform3D(Basis(gx.basis.get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), gq)), gx.origin.lerp(goal.origin, gq))
	if gun: gun.transform = gx
	if gun2 or hold == "orb":
		var g2 := Transform3D(rot * gb * Basis(Vector3.RIGHT, kick * 0.05), piv + rot * (Vector3(-gp.x, gp.y, gp.z + 0.03) - pr + sway))
		gx2 = Transform3D(Basis(gx2.basis.get_rotation_quaternion().slerp(g2.basis.get_rotation_quaternion(), gq)), gx2.origin.lerp(g2.origin, gq))
		if gun2: gun2.transform = gx2
	gset = true
	var inv := T2.affine_inverse()
	# right hand: palm to the left, thumb up
	var RH := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)) * Basis(Vector3.RIGHT, -0.28)
	if hold in ["blade", "staff", "twinblade"]: RH = Basis(Vector3.RIGHT, 0.0) * Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	_limb(7, inv, gx * Transform3D(RH, Vector3.ZERO), 1.0)
	var lg := gx
	var LH := Basis(Vector3(0, 1, 0), Vector3(-0.5, 0, 0.85), Vector3(0.85, 0, 0.5))
	var free := false
	if gun2 or hold == "orb":
		lg = gx2
		LH = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)) * Basis(Vector3.RIGHT, -0.28)
	elif hold in ["blade"] and block < 0.3 and act != "cut2": free = true
	elif hold in ["blade", "staff", "twinblade"]:
		lg = gx.translated_local(Vector3(0, 0, 0.13 if hold == "blade" else 0.34 if hold == "staff" else 0.16))
		LH = Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	elif hold == "pistol":
		lg = gx.translated_local(Vector3(-0.012, -0.035, 0.0))
		LH = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)) * Basis(Vector3.RIGHT, -0.1) * Basis(Vector3.UP, -0.5)
		if sprint > 0.5: free = true
	elif gun: lg = gx.translated_local(gun.get_meta("fore", Vector3(0, -0.02, -0.28)))
	if act in ["push", "pull", "cast"]:
		var u := act_t / act_len
		var f := smoothstep(0.0, 0.35, u) * smoothstep(1.0, 0.7, u)
		if act == "pull": f = smoothstep(0, 0.25, u) * smoothstep(0.75, 0.4, u)
		lg = Transform3D(rot, piv + rot * (Vector3(-0.10, 1.40, -0.18 - 0.42 * f) - pr))
		LH = Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0))
		free = false
	if free:
		tg[4] = Vector3(-s * lerpf(14, 44, run) * w + 8, 0, -16)
		tg[5] = Vector3(30 + run * 55, 0, 0)
		for i: int in [4, 5, 6]:
			q[i] = q[i].slerp(eul(tg[i] if i < 6 else Vector3.ZERO), a)
			sk.set_bone_pose_rotation(i, q[i])
	else: _limb(4, inv, lg * Transform3D(LH, Vector3.ZERO), -1.0)
	if cape: cape.tick(dt)
func _limb(i: int, inv: Transform3D, h: Transform3D, side: float) -> void:  # bend shoulder and elbow until the palm is where it has to be
	var H := inv * h
	var sh := RST[i] - RST[2]
	var u0 := RST[i + 1] - RST[i]
	var f0 := RST[i + 2] - RST[i + 1]
	var palm := Vector3(-0.0135 * side, -0.093, 0)
	var g := H.origin - H.basis * palm
	var l1 := u0.length()
	var l2 := f0.length()
	var v := g - sh
	var d := clampf(v.length(), 0.10, (l1 + l2) * 0.998)
	v = v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var pole := Vector3(side * 0.75, -1.0, 0.35)
	pole = (pole - v * pole.dot(v)).normalized()
	var e := v * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x))
	var qa := Quaternion(u0.normalized(), e.normalized())
	var qf := Quaternion(f0.normalized(), (v * d - e).normalized())
	var qh := H.basis.get_rotation_quaternion()
	# turn the forearm with the hand, half of the way
	var ax := (v * d - e).normalized()
	var rel := qf.inverse() * qh
	var tw := 2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(f0.normalized()), rel.w)
	qf = Quaternion(ax, wrapf(tw, -PI, PI) * 0.55) * qf
	q[i] = qa
	q[i + 1] = qa.inverse() * qf
	q[i + 2] = qf.inverse() * qh
	for k in 3: sk.set_bone_pose_rotation(i + k, q[i + k].normalized())
func muzzle() -> Vector3:
	return gun.global_transform * (gun.get_meta("muzzle", Vector3(0, 0.03, -0.6)) as Vector3) if gun and gun.is_inside_tree() else global_position + Vector3.UP * 1.4
func die(push: Vector3, floor_y: float, real: bool) -> void:
	if dead: return
	dead = true
	doll = Doll.new()
	doll.start(self, push, floor_y, real)
# ---------------------------------------------------------------- a body that falls by itself: points on strings
class Doll:
	const BP := [0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]  # the bone each point sits on
	const ST := [[0, 1], [1, 2], [1, 3], [1, 6], [3, 6], [3, 4], [4, 5], [6, 7], [7, 8], [0, 9], [0, 12], [9, 12], [9, 10], [10, 11], [12, 13], [13, 14], [3, 9], [6, 12], [3, 12], [6, 9], [2, 3], [2, 6], [0, 3], [0, 6], [2, 0]]
	const LIM := [[3, 5, 0.25], [6, 8, 0.25], [9, 11, 0.45], [12, 14, 0.45], [10, 13, 0.14], [5, 0, 0.2], [8, 0, 0.2]]
	var r: Rig
	var p: Array[Vector3] = []
	var o: Array[Vector3] = []
	var ln := PackedFloat32Array()
	var fl := 0.0
	var age := 0.0
	var real := true
	func start(rig: Rig, push: Vector3, floor_y: float, re: bool) -> void:
		r = rig
		fl = floor_y
		real = re
		for b: int in BP: p.append(r.sk.global_transform * r.sk.get_bone_global_pose(b).origin)
		for i in p.size(): o.append(p[i] - (push * (0.6 + 0.6 * float(i in [1, 2, 3, 6])) + Vector3(randf_range(-0.7, 0.7), randf_range(0, 0.8), randf_range(-0.7, 0.7))) * 0.0166)
		for s: Array in ST: ln.append(((Rig.RST[BP[s[0]]] as Vector3) - (Rig.RST[BP[s[1]]] as Vector3)).length() * r.S)
	func _drop(n: Node3D, dt: float) -> void:
		if n == null: return
		var y := fl + 0.06
		if n.global_position.y > y: n.global_position.y = maxf(y, n.global_position.y - (1.0 + age * 9.0) * dt)
		n.global_basis = Basis(n.global_basis.get_rotation_quaternion().slerp(Quaternion.from_euler(Vector3(0, n.global_rotation.y, PI * 0.5)), 1.0 - exp(-dt * 5.0))) * r.S
	func tick(dt: float) -> void:
		age += dt
		_drop(r.gun, dt)
		_drop(r.gun2, dt)
		if age > (3.5 if real else 2.2): return
		var h := minf(dt, 0.033)
		for i in p.size():
			var v := (p[i] - o[i]) * 0.988
			o[i] = p[i]
			p[i] += v + Vector3(0, -11.5 * h * h, 0)
		for it in (5 if real else 2):
			for k in ST.size():
				var a: int = ST[k][0]
				var b: int = ST[k][1]
				var d := p[b] - p[a]
				var l := maxf(d.length(), 0.001)
				var f := d * ((l - ln[k]) / l * 0.5)
				p[a] += f
				p[b] -= f
			for m: Array in LIM:
				var d: Vector3 = p[m[1]] - p[m[0]]
				var l := maxf(d.length(), 0.001)
				if l < m[2]:
					var f: Vector3 = d * ((l - float(m[2])) / l * 0.5)
					p[m[0]] += f
					p[m[1]] -= f
			for i in p.size():
				var y := fl + (0.09 if i in [2, 1, 0] else 0.05)
				if p[i].y < y:
					p[i].y = y
					o[i].x = lerpf(o[i].x, p[i].x, 0.35)
					o[i].z = lerpf(o[i].z, p[i].z, 0.35)
		_show()
	func _show() -> void:
		var inv := r.sk.global_transform.affine_inverse()
		var P: Array[Vector3] = []
		for x: Vector3 in p: P.append(inv * x)
		var g: Array[Quaternion] = []
		g.resize(17)
		var up := (P[1] - P[0]).normalized()
		var rt := (P[12] - P[9])
		rt = (rt - up * rt.dot(up)).normalized()
		g[0] = Basis(rt, up, rt.cross(up)).orthonormalized().get_rotation_quaternion()
		var r2 := (P[6] - P[3])
		r2 = (r2 - up * r2.dot(up)).normalized()
		g[2] = Basis(r2, up, r2.cross(up)).orthonormalized().get_rotation_quaternion()
		g[1] = g[0].slerp(g[2], 0.5)
		var hd := (P[2] - P[1]).normalized()
		g[3] = Quaternion((g[2] * Vector3.UP).normalized(), hd) * g[2]
		g[16] = g[3]
		for a: Array in [[4, 3, 4], [5, 4, 5], [7, 6, 7], [8, 7, 8], [10, 9, 10], [11, 10, 11], [13, 12, 13], [14, 13, 14]]:
			var b: int = a[0]
			var par: Quaternion = g[Rig.PAR[b]]
			var rd := (Rig.RST[b + 1] - Rig.RST[b]).normalized()
			g[b] = Quaternion((par * rd).normalized(), (P[a[2]] - P[a[1]]).normalized()) * par
		for b: int in [6, 9, 12, 15]: g[b] = g[b - 1]
		r.sk.set_bone_pose_position(0, P[0])
		for b in 17: r.sk.set_bone_pose_rotation(b, (g[b] if b == 0 else g[Rig.PAR[b]].inverse() * g[b]).normalized())
# ---------------------------------------------------------------- cloth that hangs from the shoulders
class Cape:
	const W := 7
	const H := 8
	var r: Rig
	var p := PackedVector3Array()
	var o := PackedVector3Array()
	var m := MeshInstance3D.new()
	var am := ArrayMesh.new()
	var ln := 0.9
	var half := false
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var col := PackedColorArray()
	var ix := PackedInt32Array()
	func setup(rig: Rig, c: Color, length: float) -> void:
		r = rig
		ln = length
		r.add_child(m)
		m.top_level = true
		m.mesh = am
		var mt := G.mat("cloth")
		m.material_override = mt
		m.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
		for j in H:
			for i in W:
				uv.append(Vector2(i * 0.3, j * 0.3))
				u2.append(Vector2(G.CLOTH, 0))
				col.append(c * (1.0 if i > 0 and i < W - 1 and j < H - 1 else 1.4))
		for j in H - 1:
			for i in W - 1:
				var a := j * W + i
				ix.append_array([a, a + W, a + 1, a + 1, a + W, a + W + 1])
	func pin(i: int) -> Vector3:
		var u := i / (W - 1.0) * 2.0 - 1.0
		if half: u = u * 0.5 - 0.5
		return Vector3(u * 0.155, 0.215 - absf(u) * 0.02, 0.105 + (1.0 - u * u) * 0.025)
	func tick(dt: float) -> void:
		var T := r.sk.global_transform * r.sk.get_bone_global_pose(2)
		if p.is_empty() or p[0].distance_to(T * pin(0)) > 3.0:
			p.resize(W * H)
			for j in H:
				for i in W: p[j * W + i] = T * (pin(i) + Vector3(0, -ln * j / (H - 1.0), 0.03 * j))
			o = p.duplicate()
		var cam := r.get_viewport().get_camera_3d() if r.is_inside_tree() else null
		var far := cam == null or cam.global_position.distance_squared_to(T.origin) > 1600.0
		m.visible = not far and r.visible and r.sk.visible
		if far: return
		var h := minf(dt, 0.033)
		var wind := Vector3(sin(r.t * 1.3), 0, cos(r.t * 0.9)) * 0.7
		for k in range(W, p.size()):
			var v := (p[k] - o[k]) * 0.965
			o[k] = p[k]
			p[k] += v + (Vector3(0, -9.0, 0) + wind * (1.0 + sin(r.t * 5.0 + k))) * h * h
		for i in W: p[i] = T * pin(i)
		var sy := ln * r.S / (H - 1.0)
		var bk := (r.sk.global_transform.basis * r.sk.get_bone_global_pose(0).basis * Vector3(0, 0, 1)).normalized()
		var bo := r.sk.global_transform * r.sk.get_bone_global_pose(0).origin
		for it in 3:
			for j in range(1, H):
				var sx := (0.052 if not half else 0.028) * (1.0 + j * 0.10) * r.S
				for i in W:
					var k := j * W + i
					var d := p[k] - p[k - W]
					var l := maxf(d.length(), 0.001)
					p[k] -= d * ((l - sy) / l) * (1.0 if j == 1 else 0.7)
					if i > 0:
						d = p[k] - p[k - 1]
						l = maxf(d.length(), 0.001)
						var f := d * ((l - sx) / l * 0.5)
						p[k] -= f
						p[k - 1] += f
					var off := (p[k] - bo).dot(bk) - 0.15 * r.S
					if off < 0: p[k] -= bk * off
		var n := PackedVector3Array()
		n.resize(p.size())
		var L := PackedVector3Array()
		L.resize(p.size())
		m.global_transform = Transform3D(Basis.IDENTITY, T.origin)
		for j in H:
			for i in W:
				var k := j * W + i
				L[k] = p[k] - T.origin
				n[k] = (p[j * W + mini(i + 1, W - 1)] - p[j * W + maxi(i - 1, 0)]).cross(p[maxi(j - 1, 0) * W + i] - p[mini(j + 1, H - 1) * W + i]).normalized()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = L
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = ix
		am.clear_surfaces()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
