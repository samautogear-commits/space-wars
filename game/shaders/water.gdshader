shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// water: rolling waves, bent light, colour that is lost with depth, foam on the shore, the world mirrored, rings of rain and of feet
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture;
uniform sampler2D mir : filter_linear, repeat_disable; uniform float mirk = 0.0; uniform float swell = 0.12; uniform float rain = 0.0;
uniform vec3 deep : source_color = vec3(0.01, 0.10, 0.14); uniform vec3 shallow : source_color = vec3(0.08, 0.45, 0.45); uniform vec3 thick = vec3(0.42, 0.10, 0.07); uniform float glow = 0.0; uniform vec3 sunc : source_color = vec3(1.0, 0.95, 0.85); uniform vec3 sund = vec3(0.4, 0.6, 0.3);
global uniform vec4 g_me; global uniform vec4 g_cloud;
varying vec3 wp; varying float crest;
const vec4 W[5] = vec4[](vec4(0.90, 0.43, 0.21, 1.00), vec4(-0.35, 0.94, 0.37, 0.62), vec4(0.62, -0.78, 0.66, 0.38), vec4(-0.96, -0.27, 1.15, 0.22), vec4(0.17, 0.98, 1.9, 0.13));
void vertex() { vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 o = vec3(0.0); vec3 n = vec3(0.0, 1.0, 0.0); float fa = exp(-length(p.xz - CAMERA_POSITION_WORLD.xz) * 0.008); crest = 0.0;
	for (int i = 0; i < 5; i++) { float k = W[i].z, a = W[i].w * swell; float ph = dot(W[i].xy, p.xz) * k + TIME * sqrt(9.8 * k) * 0.55; float s = sin(ph), c = cos(ph); o += vec3(W[i].x * a * 0.8 * c, a * s, W[i].y * a * 0.8 * c) * fa; n -= vec3(W[i].x * k * a * c, k * a * s * 0.8, W[i].y * k * a * c) * fa; crest += s * W[i].w; }
	p += o; wp = p; NORMAL = normalize(n); VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; }
float h12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 drops(vec2 p, float t) { vec2 id = floor(p); vec2 f = fract(p) - 0.5; float r = h12(id); float a = fract(t + r * 7.0); vec2 v = f - (vec2(h12(id + 3.1), h12(id + 8.7)) - 0.5) * 0.5; float l = length(v); return v / max(l, 0.001) * sin((l - a * 0.42) * 42.0) * smoothstep(0.07, 0.0, abs(l - a * 0.42)) * (1.0 - a); }
void fragment() {
	float D = length(VERTEX); vec2 u = wp.xz; float near = exp(-D * 0.018); vec2 g = (texture(noi, u * 0.041 + TIME * 0.011).ga - 0.5) * 0.30 + (texture(noi, u.yx * 0.097 - TIME * 0.019).ga - 0.5) * 0.34 + (texture(noi, u * 0.29 + TIME * vec2(0.036, 0.021)).ga - 0.5) * 0.30 * near + (texture(noi, u * 0.83 - TIME * 0.05).ga - 0.5) * 0.20 * near * near;
	if (rain > 0.0 && D < 30.0) g += (drops(u * 2.3, TIME * 1.3) + drops(u * 3.9 + 4.0, TIME * 1.6)) * 0.35 * (1.0 - D / 30.0);
	vec2 mv = u - g_me.xz; float ml = length(mv); if (ml < 5.0 && abs(wp.y - g_me.y) < 2.2) g += mv / max(ml, 0.01) * sin(ml * 9.0 - TIME * 11.0) * exp(-ml * 0.9) * 0.45;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); if (wn.y < 0.0) wn = -wn; vec3 n = normalize(wn + vec3(g.x, 0.0, g.y) * mix(0.45, 0.9, near)); vec3 nv = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); NORMAL = nv;
	vec4 v0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0); float d0 = max(VERTEX.z - v0.z / v0.w, 0.0);
	vec2 s = SCREEN_UV + g * 0.085 * clamp(d0 * 0.6, 0.0, 1.0) / (1.0 + D * 0.05); vec4 v1 = INV_PROJECTION_MATRIX * vec4(s * 2.0 - 1.0, texture(dep, s).r, 1.0); float dd = VERTEX.z - v1.z / v1.w; if (dd < 0.0) { s = SCREEN_UV; dd = d0; } // nothing from before the water may be bent into it
	vec3 under = vec3(textureLod(scr, s + g * 0.004, min(dd * 0.35, 2.5)).r, textureLod(scr, s, min(dd * 0.35, 2.5)).g, textureLod(scr, s - g * 0.004, min(dd * 0.35, 2.5)).b);
	vec3 T = exp(-dd * thick); float cs = g_cloud.w > 0.0 ? 1.0 - 0.4 * smoothstep(0.48, 0.70, textureLod(noi, wp.xz * 0.0021 + g_cloud.yz, 0.0).g) * g_cloud.x : 1.0;
	float k = 1.0 - exp(-dd * 0.20); vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float thru = pow(clamp(dot(V, -normalize(sund + n * 0.6)), 0.0, 1.0), 3.0) * clamp(crest * 0.5 + 0.5, 0.0, 1.0); // light that comes through a crest
	vec3 body = mix(shallow, deep, k) * (0.62 + 0.38 * cs) + shallow * sunc * thru * 0.8; vec3 c = under * T + body * (1.0 - T) * 0.85;
	float ndv = clamp(dot(nv, VIEW), 0.0, 1.0); float fr = 0.02 + 0.98 * pow(1.0 - ndv, 5.0); fr *= 1.0 - 0.35 * smoothstep(60.0, 500.0, D);
	float fn = texture(noi, u * 0.33 + g * 0.2 + TIME * 0.012).b * 0.55 + texture(noi, u * 0.9 - TIME * 0.02).b * 0.45; float lap = 0.55 + 0.45 * sin(TIME * 0.8 + texture(noi, u * 0.02).g * 14.0); float foam = smoothstep(1.35 * lap, 0.0, d0) * smoothstep(0.34, 0.62, fn) + smoothstep(0.10, 0.0, d0) * 0.5 + smoothstep(1.15, 1.75, crest) * smoothstep(0.45, 0.7, fn) * swell * 3.5; foam = clamp(foam, 0.0, 1.0) * smoothstep(0.02, 0.12, swell + 0.05);
	ALBEDO = vec3(foam * 0.85); EMISSION = c * (1.0 - fr) * (1.0 - foam) + deep * glow;
	if (mirk > 0.0) { vec3 m = texture(mir, vec2(SCREEN_UV.x, SCREEN_UV.y) + g * 0.07).rgb; m = min(m, vec3(1.8)); EMISSION += m * fr * mirk * (1.0 - foam); SPECULAR = 0.35; } else SPECULAR = 0.5;
	ROUGHNESS = mix(0.09, 0.24, smoothstep(20.0, 400.0, D)) + foam * 0.7; METALLIC = 0.0;
}
