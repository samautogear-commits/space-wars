class_name Post extends CompositorEffect
# The last touch on every picture: sharpness, soft dark corners, shadows where things touch, light shafts, heat, water before the eyes, blur while turning.
var on := {"lens": 0.0, "halo": 0.0, "sharp": 0.45, "vig": 0.32, "touch": 1.0, "blur": 0.0, "shaft": 0.42}
var under := 0.0
var hurt := 0.0
var sun_v := Vector4.ZERO  # world direction, strength
var sun_c := Color.WHITE
var grade := Vector4(0.10, 0.7, 0.6, 1.0)
var lo := Vector3(0.90, 0.99, 1.14)
var hi := Vector3(1.06, 1.0, 0.92)
var was := 0.0
var spots: Array = []  # [world place, radius, strength, dies at, born at]; strength below 0: a shock wave
func ring(p: Vector3, r: float, t: float) -> void:  # a shock wave that bends the light
	var now := Time.get_ticks_msec() * 0.001
	spots = spots.filter(func(s: Array) -> bool: return s[3] > now)
	if spots.size() < 8: spots.append([p, r, -0.8, now + t, now])
var rd: RenderingDevice
var sh: RID
var pipe: RID
var sh0: RID
var pipe0: RID
var ubo: RID
var smp: RID
var smn: RID
var last := Transform3D()
var lastp := Projection()
var ok := false
func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_make)
func _make() -> void:
	rd = RenderingServer.get_rendering_device()
	if rd == null: return
	var f := load("res://shaders/post.glsl") as RDShaderFile
	sh = rd.shader_create_from_spirv(f.get_spirv())
	pipe = rd.compute_pipeline_create(sh)
	sh0 = rd.shader_create_from_spirv((load("res://shaders/copy.glsl") as RDShaderFile).get_spirv())
	pipe0 = rd.compute_pipeline_create(sh0)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	smp = rd.sampler_create(s)
	smn = rd.sampler_create(RDSamplerState.new())
	ubo = rd.uniform_buffer_create(640)
	ok = pipe.is_valid()
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r: RID in [sh, sh0, ubo, smp, smn]:
			if r.is_valid(): rd.free_rid(r)
static func _m(a: PackedFloat32Array, p: Projection) -> void:
	for c in 4:
		var v: Vector4 = p[c]
		a.append_array([v.x, v.y, v.z, v.w])
func _u(t: int, b: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = t as RenderingDevice.UniformType
	u.binding = b
	for i: RID in ids: u.add_id(i)
	return u
func _render_callback(_t: int, data: RenderData) -> void:
	if not ok: return
	var bf := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if bf == null: return
	var sz := bf.get_internal_size()
	if sz.x < 8 or sz.y < 8: return
	var sd := data.get_render_scene_data()
	var cam := sd.get_cam_transform()
	var pr := Projection(Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 0.5, 0), Vector4(0, 0, 0.5, 1)) * Projection(Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, -1, 0), Vector4(0, 0, 0, 1)) * sd.get_cam_projection()  # y down, near 1, far 0, as the depth is stored
	var now := Time.get_ticks_msec() * 0.001
	var a := PackedFloat32Array()
	_m(a, pr.inverse())
	_m(a, pr)
	_m(a, lastp * Projection(last.affine_inverse() * cam))
	var jump := last.origin.distance_to(cam.origin) > 6.0
	var sp := clampf(0.0167 / maxf(now - was, 0.001), 0.1, 1.5)  # the same blur at every speed of the machine
	was = now
	last = cam
	lastp = pr
	var sv := cam.basis.inverse() * Vector3(sun_v.x, sun_v.y, sun_v.z)
	a.append_array([sz.x, sz.y, 0, fmod(now, 1000.0), on.sharp, on.vig, on.touch, 0.0 if jump else on.blur * sp, on.shaft * sun_v.w, under, hurt, 0, sv.x, sv.y, sv.z, sun_v.w, sun_c.r, sun_c.g, sun_c.b, 1, grade.x, grade.y, grade.z, grade.w])
	var h1 := PackedFloat32Array()
	var h2 := PackedFloat32Array()
	for s: Array in spots:
		if h1.size() >= 32: break
		var v: Vector3 = cam.affine_inverse() * (s[0] as Vector3)
		if v.z > -0.4: continue
		var k: Vector4 = pr * Vector4(v.x, v.y, v.z, 1)
		var life := clampf((s[3] - now) / maxf(s[3] - s[4], 0.01), 0, 1)
		var ring: bool = s[2] < 0
		var r: float = s[1] * ((1.0 - life * life) if ring else 1.0)
		h1.append_array([k.x / k.w * 0.5 + 0.5, k.y / k.w * 0.5 + 0.5, r / -v.z * absf(pr[1].y) * 0.5, s[2] * (life if ring else minf(life * 4.0, 1.0))])
		h2.append_array([-v.z - (r if ring else 0.0), 0, 0, 0])
	h1.resize(32)
	h2.resize(32)
	a.append_array(h1)
	a.append_array(h2)
	a.append_array([on.lens, on.halo, on.lens, 0, lo.x, lo.y, lo.z, 0, hi.x, hi.y, hi.z, 0])
	var by := a.to_byte_array()
	rd.buffer_update(ubo, 0, by.size(), by)
	if not bf.has_texture(&"wars", &"copy"):
		bf.create_texture(&"wars", &"copy", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, RenderingDevice.TEXTURE_SAMPLES_1, sz, 1, 1, true, false)
	var img := bf.get_color_layer(0)
	var cp := bf.get_texture_slice(&"wars", &"copy", 0, 0, 1, 1)
	var set_ := UniformSetCacheRD.get_cache(sh, 0, [_u(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [img]), _u(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 1, [smp, cp]), _u(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 2, [smn, bf.get_depth_layer(0)]), _u(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 3, [ubo])])
	var set0 := UniformSetCacheRD.get_cache(sh0, 0, [_u(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [img]), _u(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [cp])])
	var l := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l, pipe0)
	rd.compute_list_bind_uniform_set(l, set0, 0)
	rd.compute_list_dispatch(l, ceili(sz.x / 8.0), ceili(sz.y / 8.0), 1)
	rd.compute_list_add_barrier(l)
	rd.compute_list_bind_compute_pipeline(l, pipe)
	rd.compute_list_bind_uniform_set(l, set_, 0)
	rd.compute_list_dispatch(l, ceili(sz.x / 8.0), ceili(sz.y / 8.0), 1)
	rd.compute_list_end()
