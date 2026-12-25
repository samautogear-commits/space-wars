shader_type spatial;
render_mode cull_back;
// the ground: four surfaces that meet by their height; close to the eye it is truly raised and sunk; water throws its light on what lies under it
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray hgt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform sampler2D land : filter_nearest, repeat_disable; uniform sampler2D paint : filter_linear, repeat_disable; // height and mix of the four, one dot for 2 m
uniform vec4 ls = vec4(4.0, 3.0, 10.0, 2.0); uniform vec4 lift = vec4(0.05);
uniform vec3 t0 = vec3(1.0); uniform vec3 t1 = vec3(1.0); uniform vec3 t2 = vec3(1.0); uniform vec3 t3 = vec3(1.0);
uniform float water = -999.0; uniform float wet = 0.0; uniform float spark = 0.0; uniform float melt = 0.0; uniform float rain = 0.0;
uniform bool fine = false; // the raised piece that goes with the eye
global uniform vec4 g_cloud; global uniform vec4 g_patch; global uniform float g_fine;
varying vec3 wp; varying vec4 mixc;
float ht(ivec2 i) { return texelFetch(land, clamp(i, ivec2(0), ivec2(160)), 0).r; }
void jump(vec2 p, out vec2 a, out vec2 b, out float f) { float k = textureLod(noi, p * 0.017, 0.0).g * 9.0; float i = floor(k); f = fract(k); a = sin(vec2(3.0, 7.0) * i) * 3.0; b = sin(vec2(3.0, 7.0) * (i + 1.0)) * 3.0; } // never the same tile twice beside itself
float hv(float l, vec2 u, vec2 a, vec2 b, float f) { float x = textureLod(hgt, vec3(u + a, l), 2.0).r, y = textureLod(hgt, vec3(u + b, l), 2.0).r; return mix(x, y, smoothstep(0.2, 0.8, f)); }
void vertex() {
	if (fine) { vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 g = clamp((p.xz + 160.0) * 0.5, vec2(0.0), vec2(159.999)); ivec2 i = ivec2(g); vec2 f = fract(g); float a = ht(i), b = ht(i + ivec2(1, 0)), c = ht(i + ivec2(0, 1)), d = ht(i + ivec2(1, 1));
		p.y = f.x + f.y <= 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
		vec2 e = vec2(1.0, 0.0); vec3 n00 = vec3(ht(i - ivec2(1, 0)) - b, 4.0, ht(i - ivec2(0, 1)) - c), n10 = vec3(a - ht(i + ivec2(2, 0)), 4.0, ht(i + ivec2(1, -1)) - d), n01 = vec3(ht(i + ivec2(-1, 1)) - d, 4.0, a - ht(i + ivec2(0, 2))), n11 = vec3(c - ht(i + ivec2(2, 1)), 4.0, b - ht(i + ivec2(1, 2)));
		NORMAL = normalize(f.x + f.y <= 1.0 ? normalize(n00) * (1.0 - f.x - f.y) + normalize(n10) * f.x + normalize(n01) * f.y : normalize(n11) * (f.x + f.y - 1.0) + normalize(n01) * (1.0 - f.x) + normalize(n10) * (1.0 - f.y));
		mixc = textureLod(paint, (g + 0.5) / 161.0, 0.0); vec2 a2, b2; float ff; jump(p.xz, a2, b2, ff); vec2 u = p.xz * 0.22; vec4 w = mixc; vec4 hh = vec4(0.5);
		if (w.x > 0.02) hh.x = hv(ls.x, u, a2, b2, ff); if (w.y > 0.02) hh.y = hv(ls.y, u, a2, b2, ff); if (w.z > 0.02) hh.z = hv(ls.z, u, a2, b2, ff); if (w.w > 0.02) hh.w = hv(ls.w, u, a2, b2, ff);
		float dd = dot(w, (hh - 0.68) * lift) / max(dot(w, vec4(1.0)), 0.01); p.y += dd * smoothstep(g_patch.z * 0.94, g_patch.z * 0.6, max(abs(p.x - g_patch.x), abs(p.z - g_patch.y)));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; wp = p; }
	else { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; mixc = COLOR; } }
void look(float l, vec3 t, vec2 u, vec2 dx, vec2 dy, vec2 a, vec2 b, float f, float far, out vec3 c, out vec4 n, out vec3 h) {
	float k = smoothstep(0.36, 0.64, f); bool two = k > 0.0 && k < 1.0 && g_fine > 0.5; if (k >= 1.0 || k > 0.5 && !two) a = b; // two pictures only in the narrow seam between two jumps
	c = textureGrad(tex, vec3(u + a, l), dx, dy).rgb; n = textureGrad(nrm, vec3(u + a, l), dx, dy); h = vec3(0.5, 1.0, 0.5); if (far < 0.5 && g_fine > 0.5) h = textureGrad(hgt, vec3(u + a, l), dx, dy).rgb;
	if (two) { vec3 cb = textureGrad(tex, vec3(u + b, l), dx, dy).rgb; k = smoothstep(0.0, 1.0, clamp(k - 0.3 * dot(c - cb, vec3(0.4)), 0.0, 1.0)); c = mix(c, cb, k); if (far < 0.5) { n = mix(n, textureGrad(nrm, vec3(u + b, l), dx, dy), k); h = mix(h, textureGrad(hgt, vec3(u + b, l), dx, dy).rgb, k); } }
	if (far > 0.15 && g_fine > 0.5) { vec2 v = u.yx * 0.171 + 0.37; c = mix(c, textureGrad(tex, vec3(v, l), dx.yx * 0.171, dy.yx * 0.171).rgb, (far - 0.15) * 0.65); }
	c *= t; if (l == 7.0) h.r = dot(c, vec3(0.3)); }
float h12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 drops(vec2 p, float t) { vec2 id = floor(p); vec2 f = fract(p) - 0.5; float r = h12(id); float a = fract(t + r * 7.0); vec2 v = f - (vec2(h12(id + 3.1), h12(id + 8.7)) - 0.5) * 0.5; float l = length(v); return v / max(l, 0.001) * sin((l - a * 0.42) * 42.0) * smoothstep(0.07, 0.0, abs(l - a * 0.42)) * (1.0 - a); }
void fragment() {
	if (!fine && g_patch.w > 0.5 && !IN_SHADOW_PASS && max(abs(wp.x - g_patch.x), abs(wp.z - g_patch.y)) < g_patch.z) discard;
	float d = length(VERTEX); float far = smoothstep(14.0, 90.0, d); vec2 u = wp.xz * 0.22, dx = dFdx(u), dy = dFdy(u); vec2 a, b; float f; jump(wp.xz, a, b, f);
	vec4 w = mixc; float nz = texture(noi, wp.xz * 0.035).g, nf = texture(noi, wp.xz * 0.21).g; vec3 c0 = vec3(0.0), c1 = c0, c2 = c0, c3 = c0, h0 = c0, h1 = c0, h2 = c0, h3 = c0; vec4 n0 = vec4(0.5, 0.5, 1.0, 0.0), n1 = n0, n2 = n0, n3 = n0;
	if (w.x > 0.04) look(ls.x, t0, u, dx, dy, a, b, f, far, c0, n0, h0); if (w.y > 0.04) look(ls.y, t1, u, dx, dy, a, b, f, far, c1, n1, h1); if (w.z > 0.04) look(ls.z, t2, u, dx, dy, a, b, f, far, c2, n2, h2); if (w.w > 0.04) look(ls.w, t3, u, dx, dy, a, b, f, far, c3, n3, h3);
	vec4 s = step(vec4(0.04), w); vec4 v = (w * 1.6 + vec4(h0.r, h1.r, h2.r, h3.r) * 0.55 + (nz - 0.5) * vec4(0.35, -0.2, 0.25, -0.3) + (nf - 0.5) * 0.12) * s; float top = max(max(v.x, v.y), max(v.z, v.w)); w = max(v - top + 0.16, 0.0) * s; w /= max(dot(w, vec4(1.0)), 1e-4);
	vec3 c = c0 * w.x + c1 * w.y + c2 * w.z + c3 * w.w; vec4 n = n0 * w.x + n1 * w.y + n2 * w.z + n3 * w.w; vec3 h = h0 * w.x + h1 * w.y + h2 * w.z + h3 * w.w;
	float m1 = texture(noi, wp.xz * 0.006).g, m2 = texture(noi, wp.xz * 0.0013 + 0.2).g; c *= 0.72 + 0.34 * m1 + 0.26 * m2; c = mix(c, c * vec3(1.06, 1.0, 0.90), smoothstep(0.4, 0.7, nz)); float ro = n.b; float ao = h.g;
	vec2 q = (n.xy * 2.0 - 1.0) * (1.0 - far * 0.55); vec3 N = normalize(NORMAL); vec3 X = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz); X = normalize(X - N * dot(X, N)); vec3 Z = cross(X, N); float flt = smoothstep(0.9, 0.98, (INV_VIEW_MATRIX * vec4(N, 0.0)).y);
	float lvl = smoothstep(0.46, 0.68, texture(noi, wp.xz * 0.05 + 0.3).g + (nf - 0.5) * 0.10); float pud = wet * flt * smoothstep(0.0, 0.22, lvl * 0.95 - h.r * 0.55 - 0.08) * lvl; pud = clamp(pud * 1.6, 0.0, 1.0); // water stands in the low places first
	if (pud > 0.02 && rain > 0.0 && d < 24.0) q = mix(q, (drops(wp.xz * 2.7, TIME * 1.3) + drops(wp.xz * 4.1 + 5.0, TIME * 1.7)) * 0.22 * (1.0 - d / 24.0), pud); else q *= 1.0 - pud;
	vec3 NN = normalize(X * q.x + Z * q.y + N * sqrt(max(1.0 - dot(q, q), 0.1))); c *= 1.0 - wet * 0.38 - pud * 0.30; ro = mix(ro * (1.0 - wet * 0.42), 0.03, pud); ao = mix(ao, 1.0, pud);
	if (water > -900.0) { float da = smoothstep(water + 0.75 + nz * 0.35, water + 0.05, wp.y); c *= 1.0 - da * 0.45; ro = mix(ro, 0.22, da * 0.8); } // the wet edge of the beach
	vec3 e = vec3(0.0); float lava = (ls.x == 7.0 ? w.x : 0.0) + (ls.y == 7.0 ? w.y : 0.0) + (ls.z == 7.0 ? w.z : 0.0) + (ls.w == 7.0 ? w.w : 0.0);
	if (lava > 0.0) { vec2 fl = vec2(TIME * 0.010, TIME * 0.006); float cr = texture(noi, wp.xz * 0.045 + fl).a * 0.6 + texture(noi, wp.xz * 0.13 - fl * 1.7).a * 0.4; float cell = texture(noi, wp.xz * 0.028 + fl * 0.6).r; float hot = clamp(smoothstep(0.55, 0.95, cr) + smoothstep(0.45, 0.10, cell) * 0.8 + max(c.r - 0.35, 0.0) * 1.2, 0.0, 1.6); float pulse = 0.85 + 0.15 * sin(TIME * 0.7 + wp.x * 0.1 + nz * 9.0);
		e = mix(vec3(0.55, 0.02, 0.0), vec3(1.0, 0.36, 0.05), smoothstep(0.1, 0.7, hot)) * hot * lava * 1.7 * pulse; e += vec3(1.0, 0.75, 0.3) * pow(clamp(hot - 0.75, 0.0, 1.0), 2.0) * lava * 2.2; c = mix(c, vec3(0.035, 0.03, 0.03) * (0.5 + h.r), lava * 0.9); ro = mix(ro, 0.75, lava); }
	if (spark > 0.0) { float s1 = texture(noi, wp.xz * 7.3).a * texture(noi, wp.xz * 5.1 + VIEW.xy * 0.6).a; e += vec3(0.9, 0.95, 1.0) * smoothstep(0.60, 0.8, s1) * spark * (1.0 - smoothstep(8.0, 40.0, d)) * 0.8; }
	if (wp.y < water && lava <= 0.0) { float dp = water - wp.y; float k = clamp(dp * 0.8, 0.0, 1.0); vec2 z = wp.xz * 0.10; vec3 ca; for (int i = 0; i < 3; i++) { vec2 o = vec2(float(i) * 0.0035); float x = min(texture(noi, z + o + TIME * vec2(0.021, 0.013)).r, texture(noi, z * 1.37 + o - TIME * vec2(0.015, 0.019)).r); ca[i] = pow(smoothstep(0.30, 0.92, x), 2.2); } c *= mix(vec3(1.0), vec3(0.45, 0.8, 0.85), k); c += c * ca * 3.2 * k * exp(-dp * 0.28); e += vec3(0.4, 0.8, 0.8) * ca * 0.16 * k * exp(-dp * 0.25); ro = 0.5; }
	float sp = 0.42; if (g_cloud.w > 0.0) { float cs = smoothstep(0.48, 0.70, textureLod(noi, wp.xz * 0.0021 + g_cloud.yz, 0.0).g) * g_cloud.x; c *= 1.0 - cs * 0.42; sp *= 1.0 - cs * 0.5; }
	NORMAL = NN; ALBEDO = c; ROUGHNESS = clamp(ro, 0.03, 1.0); SPECULAR = sp; EMISSION = e; AO = ao; AO_LIGHT_AFFECT = 0.3;
}
