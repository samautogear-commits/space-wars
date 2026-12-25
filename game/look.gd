class_name Look
# How rich the picture is: five sets, and a switch for every costly part.
const SETS := ["Low", "Medium", "High", "Ultra", "Cinematic"]
const KEYS := {
	"tex": ["Size of the surfaces (after a restart)", ["512 dots", "1024 dots"], [0, 1, 1, 1, 1]], "pom": ["Real depth in walls and floors", ["Off", "On", "Finest"], [0, 0, 1, 2, 2]], "earth": ["Raised ground (next battle)", ["Off", "On", "Finest"], [0, 1, 1, 2, 2]],
	"wear": ["Dirt, wear and streaks", ["Off", "On"], [0, 1, 1, 1, 1]], "cloud": ["Clouds (next battle)", ["Flat", "With real depth"], [0, 1, 1, 1, 1]], "probe": ["Mirrors of the near world (next battle)", ["Off", "On"], [0, 0, 1, 1, 1]],
	"eye": ["Eye gets used to light", ["Off", "On"], [0, 1, 1, 1, 1]], "lens": ["Lens of a camera", ["Off", "On"], [0, 0, 1, 1, 1]],
	"aa": ["Smooth edges", ["Off", "Simple", "Good", "Best", "Over time"], [1, 1, 1, 1, 4]], "shad": ["Shadows", ["Simple", "Medium", "Fine", "Very fine", "Softer with distance"], [0, 1, 2, 3, 4]],
	"ao": ["Shade in corners", ["Off", "On", "With bounced light"], [0, 1, 1, 2, 2]], "mist": ["Fog and light in the air", ["Off", "On", "Finest"], [0, 0, 1, 1, 2]],
	"mirror": ["Reflections", ["Simple", "On the screen", "Water mirror too"], [0, 0, 1, 2, 2]], "plants": ["Plants and small things", ["Few", "Medium", "Many"], [0, 1, 2, 2, 2]],
	"parts": ["Sparks and smoke", ["Few", "Medium", "Many"], [0, 1, 2, 2, 2]], "glow": ["Glow", ["Off", "On"], [1, 1, 1, 1, 1]], "gi": ["Traced light that bounces", ["Off", "On", "Finest"], [0, 0, 0, 0, 2]],
	"dof": ["Blur out of focus", ["Off", "On"], [0, 0, 0, 1, 1]], "blur": ["Blur while turning", ["Off", "On"], [0, 0, 1, 1, 1]], "touch": ["Shadows where things touch", ["Off", "On"], [0, 1, 1, 1, 1]], "dyn": ["Keep it fast by itself", ["Off", "On"], [1, 1, 1, 1, 0]]}
const RES := [Vector2i(0, 0), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
static var post: Post
static var cam: CameraAttributesPractical
static var k := 1.0
static var slow := 0.0
static var avg := 0.016
static func preset(n: int) -> void:
	G.cfg.quality = n
	for x: String in KEYS: G.cfg[x] = KEYS[x][2][n]
static func v(x: String) -> int: return int(G.cfg.get(x, KEYS[x][2][clampi(int(G.cfg.quality), 0, 4)]))
static func window() -> void:
	if G.testing(): return
	var c := G.cfg
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if c.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = [0, 30, 60, 90, 120, 144, 240][clampi(c.fps, 0, 6)]
	var w := [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if DisplayServer.window_get_mode() != w[c.full]: DisplayServer.window_set_mode(w[c.full])
	if c.full == 0:
		var s: Vector2i = RES[clampi(c.res, 0, 5)]
		var scr := DisplayServer.screen_get_usable_rect()
		if s.x == 0: s = Vector2i(scr.size.x * 4 / 5, scr.size.x * 9 / 20)
		s = s.min(scr.size - Vector2i(20, 60))
		DisplayServer.window_set_size(s)
		DisplayServer.window_set_position(scr.position + (scr.size - s) / 2 + Vector2i(0, 14))
static func apply(vp: Viewport, e: Environment, sun: DirectionalLight3D) -> void:
	var aa := v("aa")
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_DISABLED][aa] as Viewport.MSAA
	vp.screen_space_aa = (Viewport.SCREEN_SPACE_AA_SMAA if aa in [1, 2, 3] else Viewport.SCREEN_SPACE_AA_DISABLED) as Viewport.ScreenSpaceAA
	var up: int = G.cfg.upscale  # 0 plain, 1 FSR 1, 2 FSR 2
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2][up] as Viewport.Scaling3DMode
	vp.use_taa = aa == 4 and up != 2
	if up == 2: vp.msaa_3d = Viewport.MSAA_DISABLED
	var sh := v("shad")
	if sun:
		sun.directional_shadow_max_distance = [60.0, 100.0, 150.0, 220.0, 220.0][sh]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if sh < 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_blend_splits = sh >= 3
		sun.light_angular_distance = 0.6 if sh >= 4 else 0.0  # shadows that get softer the farther they fall
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 6144, 6144][sh], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][sh] as RenderingServer.ShadowQuality)
	var ao := v("ao")
	e.ssao_enabled = ao >= 1
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.ssil_enabled = ao >= 2
	e.ssr_enabled = v("mirror") >= 2 or v("mirror") == 1 and e.get_meta("shiny", true)  # dry sand and snow mirror nothing
	e.ssr_max_steps = 24 if v("mirror") < 2 else 40
	if RenderingServer.has_method("environment_set_ssr_half_size"): RenderingServer.call("environment_set_ssr_half_size", v("mirror") < 2)
	e.sdfgi_enabled = v("gi") >= 1
	e.sdfgi_use_occlusion = true
	e.sdfgi_cascades = 5
	e.sdfgi_min_cell_size = 0.35
	e.glow_enabled = v("glow") > 0
	var m := v("mist")
	e.volumetric_fog_enabled = m >= 1 and e.get_meta("vol", 0.0) > 0.0
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 64, 96][m], [48, 64, 96][m])
	if cam == null: cam = CameraAttributesPractical.new()
	cam.dof_blur_far_enabled = v("dof") > 0
	cam.dof_blur_far_distance = 90
	cam.dof_blur_far_transition = 120
	cam.dof_blur_near_enabled = false
	cam.dof_blur_amount = 0.05
	if post == null: post = Post.new()
	RenderingServer.gi_set_use_half_resolution(v("gi") < 2)
	cam.auto_exposure_enabled = v("eye") > 0 and not e.get_meta("black", false)  # a black sky must not blind the eye to white ships
	cam.auto_exposure_scale = 0.24
	cam.auto_exposure_speed = 0.9
	cam.auto_exposure_min_sensitivity = 74.0
	cam.auto_exposure_max_sensitivity = 128.0
	G.glob("g_pom", [0.0, 12.0, 26.0][v("pom")])
	G.glob("g_fine", float(v("wear")))
	post.on.lens = 0.22 * v("lens")
	post.on.halo = 0.6 * v("lens")
	post.on.blur = 0.3 * v("blur")
	post.on.touch = 1.0 * v("touch")
	k = 1.0
	rescale(vp)
static func rescale(vp: Viewport) -> void:
	vp.scaling_3d_scale = clampf(G.cfg.scale * k * (0.67 if G.cfg.upscale == 2 and G.cfg.scale > 0.99 else 1.0), 0.4, 1.0)
static func tick(vp: Viewport, dt: float) -> void:  # fewer dots while the machine cannot keep up
	avg = lerpf(avg, dt, 0.03)
	if v("dyn") == 0: return
	slow += dt
	if slow < 0.7: return
	slow = 0.0
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var was := k
	if gpu > 15.0: k = maxf(0.55, k - 0.06)
	elif gpu < 11.0: k = minf(1.0, k + 0.03)
	if was != k: rescale(vp)
