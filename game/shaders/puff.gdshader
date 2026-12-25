shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never, ambient_light_disabled, unshaded;
// smoke and fire: a ball of curling noise on a card.  Smoke is lit from the side of the sun, fire cools from white over orange to soot
uniform sampler2D noi : filter_linear_mipmap, repeat_enable; uniform sampler2D dep : hint_depth_texture, filter_nearest;
uniform float hot = 0.0; global uniform vec4 g_sun; global uniform vec4 g_sund; global uniform vec4 g_amb;
varying float age; varying float rnd; varying flat vec3 sv; varying vec4 col;
void vertex() {
	age = INSTANCE_CUSTOM.y; rnd = INSTANCE_CUSTOM.z; col = COLOR; mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]); float a = INSTANCE_CUSTOM.x; m = m * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0)) * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m; vec3 s = (VIEW_MATRIX * vec4(g_sund.xyz, 0.0)).xyz; sv = vec3(cos(a) * s.x - sin(a) * s.y, sin(a) * s.x + cos(a) * s.y, s.z); }
float body(vec2 p) { vec2 o = vec2(rnd * 7.3, rnd * 3.1); vec2 w = (texture(noi, p * 0.22 + o + age * 0.05).ga - 0.5) * 0.35; float n = texture(noi, p * 0.27 + o + w - vec2(0.0, age * 0.14)).g * 0.62 + texture(noi, p * 0.75 - o + w * 1.6 + age * 0.10).b * 0.38; return clamp((1.0 - length(p)) * 1.75 - (1.0 - n) * 1.15 * (0.75 + age * 0.55), 0.0, 1.0); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float b = body(p); if (b < 0.003) discard;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0); float soft = smoothstep(0.0, 1.0, (VERTEX.z - v.z / v.w) * 1.2) * smoothstep(0.25, 1.4, -VERTEX.z); // no hard cut where it meets a wall or the eye
	vec2 e = vec2(0.09, 0.0); vec3 n = normalize(vec3(body(p - e.xy) - body(p + e.xy), -(body(p - e.yx) - body(p + e.yx)), 0.35)); float l = clamp(dot(n, sv) * 0.55 + 0.45, 0.0, 1.0); float back = pow(clamp(-sv.z, 0.0, 1.0), 4.0) * (1.0 - b);
	if (hot > 0.5) { float t = clamp(b * 1.5 * (1.0 - age * 0.85), 0.0, 1.0); vec3 f = mix(vec3(0.02, 0.012, 0.01), vec3(0.85, 0.07, 0.01), smoothstep(0.03, 0.30, t)); f = mix(f, vec3(1.0, 0.38, 0.05), smoothstep(0.25, 0.55, t)); f = mix(f, vec3(1.0, 0.86, 0.5), smoothstep(0.55, 0.95, t)); f = mix(f, f.r * col.rgb * 1.4, 0.45); ALBEDO = f * mix(0.6, 5.5, t * t); ALPHA = clamp(b * 2.6, 0.0, 1.0) * col.a * soft * smoothstep(1.0, 0.7, age); }
	else { vec3 am = mix(g_amb.rgb, vec3(dot(g_amb.rgb, vec3(0.33))), 0.75); vec3 c = col.rgb * (am * 0.9 + g_sun.rgb * (l * 0.55 + back * 0.6)); c += vec3(1.0, 0.35, 0.08) * smoothstep(0.35, 0.0, age) * smoothstep(0.45, 0.9, b) * 0.7 * step(0.6, col.a); ALBEDO = c; ALPHA = clamp(b * 1.5, 0.0, 1.0) * col.a * soft; }
}
