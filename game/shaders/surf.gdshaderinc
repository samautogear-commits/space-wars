// every solid thing: painted colour, relief with real depth, wear, dirt, rain, dust, rooms behind windows
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : filter_linear_mipmap_anisotropic, repeat_enable;   // slope x y, roughness, own light
uniform sampler2DArray hgt : filter_linear_mipmap_anisotropic, repeat_enable;   // height, shade in the deep, what stands out
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform vec4 cover = vec4(1.0, 1.0, 1.0, 0.0); // snow, dust or ash that lies on top of things: colour, how much
uniform vec4 grow = vec4(0.1, 0.1, 0.1, 0.0);  // moss, soot or sand in the corners: colour, how much
uniform float wet = 0.0;
global uniform float g_pom; global uniform float g_fine; global uniform vec4 g_cloud; global uniform vec4 g_me; global uniform vec4 g_blast;
instance uniform vec4 fxs = vec4(0.0, 0.0, 0.0, 0.0); // x flash of a hit, y cloak, z burnt, w light round the edge
instance uniform vec4 rimc : source_color = vec4(0.5, 0.8, 1.0, 1.0);
const float METAL[38] = float[](0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,.95,0.,0.,.85,.12,.65,.05,.55,.8,0.,.3,.05,0.,.97,0.,.18,.25,.3);
// how deep the relief goes, in metres
const float DEEP[38] = float[](.05,.05,.04,.10,.03,.04,.05,.06,.05,.07,.03,.10,0.,0.,0.,0.,.07,.06,0.,0.,0.,0.,0.,0.,.035,.13,0.,.025,.05,.025,0.,0.,.012,0.,.07,.04,.10,0.);
// painted metal: where it stands out the paint is gone
const float PAINT[38] = float[](0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,1.,.3,.7,.6,.2,0.,0.,1.,0.,0.,0.,1.,.8,0.);
varying flat int lay; varying float gl; varying vec3 wp; varying vec3 wn; varying flat float still; varying flat float own;
float h12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() {
	lay = int(UV2.x + 0.5); gl = UV2.y; vec3 o = MODEL_MATRIX[3].xyz; still = dot(o, o) < 1e-6 ? 1.0 : 0.0; own = h12(o.xz + 3.0);
#ifdef CUT
	vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; bool low = lay == 13 || lay == 14; float k = low ? clamp((w0.y - o.y) * 1.1, 0.0, 1.4) : 0.35 + length(w0 - o) * 0.10; k *= low ? k : 1.0;
	float gust = textureLod(noi, o.xz * 0.011 - TIME * vec2(0.035, 0.012), 0.0).g; float ph = TIME * (1.7 + own) + own * 6.3; vec2 sway = vec2(0.8, 0.35) * (gust - 0.32) * (low ? 0.55 : 0.8) + vec2(sin(ph), cos(ph * 0.83)) * (0.03 + 0.07 * gust) + sin(TIME * 6.0 + w0.xz * 3.0) * 0.018 * gust;
	vec2 away = w0.xz - g_me.xz; float near = low ? g_me.w * smoothstep(1.1, 0.15, length(away)) * step(abs(o.y - g_me.y), 1.6) : 0.0; sway += normalize(away + 0.001) * near * 0.75;
	vec2 bl = w0.xz - g_blast.xz; sway += normalize(bl + 0.001) * g_blast.w * exp(-length(bl) * 0.12) * 0.8;
	w0.xz += sway * k; w0.y -= dot(sway, sway) * k * 0.35; VERTEX = (inverse(MODEL_MATRIX) * vec4(w0, 1.0)).xyz;
#endif
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
// a room behind the glass: walls, floor, lamp, things that stand about.  p on the glass 0..1, d into the house
vec3 room(vec2 p, vec3 d, vec2 id, vec3 lamp) {
	vec3 o = vec3(p, 0.0); vec3 inv = 1.0 / (abs(d) + 1e-4) ; vec3 t = (vec3(d.x > 0.0 ? 1.0 - o.x : o.x, d.y > 0.0 ? 1.0 - o.y : o.y, 1.0)) * inv; float m = min(t.x, min(t.y, t.z)); vec3 q = o + d * m;
	float r = h12(id + 7.0), r2 = h12(id + 19.0); vec3 wall = mix(vec3(0.55, 0.50, 0.44), vec3(0.42, 0.50, 0.58), r2); vec3 c;
	if (m == t.y) c = d.y < 0.0 ? mix(vec3(0.75), vec3(3.2), smoothstep(0.30, 0.22, abs(q.z - 0.5)) * smoothstep(0.42, 0.38, abs(q.x - 0.5))) : vec3(0.26, 0.21, 0.17) * (0.7 + 0.5 * step(0.5, fract(q.z * 4.0)));
	else { c = wall * (m == t.x ? 0.72 : 0.92); if (m == t.z) { float sh = step(0.52 + 0.2 * r, q.y) * step(abs(q.x - 0.2 - 0.6 * r2), 0.17); c = mix(c, vec3(0.10, 0.09, 0.09), sh); c = mix(c, vec3(0.3, 0.55, 0.9) * 1.6, step(abs(q.x - 0.75 + 0.5 * r), 0.09) * step(abs(q.y - 0.42), 0.07) * step(0.4, r2)); } }
	float body = step(0.80, r) * smoothstep(0.075, 0.06, length((p + d.xy * 0.3 * inv.z - vec2(0.5, 0.42)) * vec2(1.0, 0.62))) + step(0.80, r) * smoothstep(0.12, 0.10, abs(p.x + d.x * 0.3 * inv.z - 0.5)) * step(0.50, p.y + d.y * 0.3 * inv.z); c = mix(c, vec3(0.03), clamp(body, 0.0, 1.0));
	return c * lamp * (1.0 - 0.45 * q.z) * (0.75 + 0.35 * (1.0 - q.y)); }
float drops(vec2 p, float t, out vec2 g) { vec2 id = floor(p); vec2 f = fract(p) - 0.5; float r = h12(id); float a = fract(t + r * 7.0); vec2 o = (vec2(h12(id + 3.1), h12(id + 8.7)) - 0.5) * 0.5; vec2 v = f - o; float l = length(v); float w = sin((l - a * 0.42) * 42.0) * smoothstep(0.07, 0.0, abs(l - a * 0.42)) * (1.0 - a); g = v / max(l, 0.001) * w; return w; }
void fragment() {
	float D = length(VERTEX); vec3 N = normalize(NORMAL); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	vec3 p2 = cross(dp2, N), p1 = cross(N, dp1); vec3 T = p2 * du1.x + p1 * du2.x, B = p2 * du1.y + p1 * du2.y; float im = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-14)); T *= im; B *= im;
	float ts = sqrt(max(length(cross(dp1, dp2)), 1e-12) / max(abs(du1.x * du2.y - du1.y * du2.x), 1e-12)); // metres for one picture
	vec2 u = UV; float L = float(lay); vec3 vt = vec3(dot(VIEW, T), dot(VIEW, B), max(dot(VIEW, N), 0.08));
#ifndef CUT
#ifndef SKINNY
	float dm = min(DEEP[lay], ts * 0.03); float pf = (1.0 - smoothstep(14.0, 24.0, D)) * step(0.7, ts) * step(0.5, g_pom);
	if (pf > 0.0 && dm > 0.0) { // walk along the line of sight until it meets the relief
		float n = floor(mix(g_pom, g_pom * 0.4, max(smoothstep(4.0, 22.0, D), vt.z * 0.7))) + 2.0; vec2 st = -vt.xy / vt.z * dm * pf / ts / n; st *= min(1.0, 0.14 / max(length(st * n), 1e-5)); float ds = 1.0 / n; float dep = 0.0; float a = 1.0 - textureGrad(hgt, vec3(u, L), du1, du2).r, b = a;
		for (float i = 0.0; i < n; i++) { if (dep >= a) break; b = a; u += st; dep += ds; a = 1.0 - textureGrad(hgt, vec3(u, L), du1, du2).r; }
		float x = a - dep, y = b - dep + ds; float k = clamp(x / min(x - y, -1e-4), 0.0, 1.0); u -= st * k; }
#endif
#endif
	vec4 a = textureGrad(tex, vec3(u, L), du1, du2); vec4 n = textureGrad(nrm, vec3(u, L), du1, du2); vec3 h = textureGrad(hgt, vec3(u, L), du1, du2).rgb;
#ifdef CUT
	if (a.a < 0.4) discard;
#endif
	vec2 q = n.xy * 2.0 - 1.0; float ro = clamp(n.b, 0.05, 1.0); vec3 c = a.rgb * COLOR.rgb; float me = METAL[lay]; float ao = h.g; float sp = 0.5;
	if (lay == 19) { c = mix(a.rgb, vec3(0.93), 0.72) * COLOR.rgb; q *= 0.35; }
	// where on the thing we are: the world for what stands still, the skin of the thing for what moves
	vec2 nu = still > 0.5 ? (abs(wn.y) > 0.7 ? wp.xz : vec2(wp.x + wp.z, wp.y)) : UV * min(ts, 4.0) + own * 17.0; float up = clamp(wn.y, 0.0, 1.0);
	vec4 n1 = texture(noi, nu * 0.11), n2 = texture(noi, nu * 0.023 + 0.4); vec4 n3 = texture(noi, nu * 0.9);
#ifndef CUT
	float big = step(0.9, ts);
	if (g_fine > 0.5 && gl <= 0.0 && lay != 19) { // large soft stains, streaks down the walls, bare metal on edges, dirt in the deep
		c *= mix(1.0, 0.74 + 0.52 * n2.g, big * 0.85); float wall = big * (1.0 - smoothstep(0.3, 0.6, abs(wn.y)));
		float run = smoothstep(0.52, 0.85, texture(noi, vec2(nu.x * 0.31, nu.y * 0.018)).g) * smoothstep(0.35, 0.7, n1.g); c *= 1.0 - run * wall * 0.38; ro = mix(ro, 0.8, run * wall * 0.35);
		float wear = PAINT[lay] * smoothstep(0.54, 0.74, h.b + (n1.g - 0.5) * 0.30 + (n3.g - 0.5) * 0.16 - 0.05); c = mix(c, vec3(0.50, 0.50, 0.49) * (0.7 + 0.5 * n3.g), wear * 0.75); me = mix(me, 0.95, wear * 0.8); ro = mix(ro, 0.34, wear * 0.7);
		float pit = smoothstep(0.50, 0.30, h.b) * (0.4 + 0.6 * n1.g); c *= 1.0 - pit * 0.42; ro = mix(ro, 0.92, pit * 0.6); me *= 1.0 - pit * 0.5;
		float gr = grow.a * smoothstep(0.50, 0.78, n1.g * 0.55 + n2.g * 0.35 + up * 0.22 + (0.5 - h.b) * 0.7) * big; c = mix(c, grow.rgb * (0.6 + 0.8 * n3.g), gr * 0.85); ro = mix(ro, 0.95, gr); me *= 1.0 - gr;
		if (D < 9.0 && lay > 22) { float f = 1.0 - smoothstep(4.0, 9.0, D); vec4 fi = texture(noi, u * max(ts, 0.3) * 5.0); ro = clamp(ro + (fi.g - 0.5) * 0.20 * f, 0.05, 1.0); q += (fi.ga - 0.5) * 0.07 * f; } }
#endif
	vec3 M = vec3(q, sqrt(max(1.0 - dot(q, q), 0.05))); vec3 NN = normalize(T * M.x + B * M.y + N * M.z);
	float upn = clamp((INV_VIEW_MATRIX * vec4(NN, 0.0)).y, 0.0, 1.0);
	float sn = cover.a * smoothstep(0.42, 0.74, up * 0.65 + upn * 0.35 + (n1.g - 0.5) * 0.7 + (0.5 - h.b) * 0.25); c = mix(c, cover.rgb * (0.82 + n3.g * 0.25), sn); ro = mix(ro, 0.86, sn); me *= 1.0 - sn; NN = normalize(mix(NN, N, sn * 0.6)); ao = mix(ao, 1.0, sn * 0.7);
	float w = wet * (1.0 - sn) * (0.45 + 0.55 * smoothstep(0.35, 0.65, n1.g)); // rain darkens what drinks it and lies as a film on the rest
	if (w > 0.0) { c *= 1.0 - w * 0.42 * (1.0 - me); ro = mix(ro, mix(0.16, 0.06, up), w * (0.70 + 0.2 * up)); ao = mix(ao, 1.0, w * 0.2);
		if (D < 22.0 && still > 0.5) { vec2 g = vec2(0.0), g2; if (up > 0.8) { drops(wp.xz * 3.1, TIME * 1.3, g); drops(wp.xz * 4.7 + 9.0, TIME * 1.6, g2); g += g2; NN = normalize(NN + (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz * 0.35 * (1.0 - D / 22.0)); }
			else { vec2 r = vec2(nu.x * 5.0, nu.y * 0.9 + TIME * (0.4 + 0.5 * h12(vec2(floor(nu.x * 5.0), 1.0)))); float s = texture(noi, r * vec2(0.09, 0.13)).b; NN = normalize(NN + T * (s - 0.5) * 0.25 * (1.0 - D / 22.0)); } } }
	c = mix(c, vec3(0.02, 0.018, 0.016), fxs.z * (0.55 + 0.45 * n1.g));
	if (g_cloud.w > 0.0) { float cs = smoothstep(0.48, 0.70, textureLod(noi, wp.xz * 0.0021 + g_cloud.yz, 0.0).g) * g_cloud.x; c *= 1.0 - cs * 0.42; sp *= 1.0 - cs * 0.5; }
	vec3 e = a.rgb * n.a * 2.4 * (1.0 - fxs.z); float ndv = clamp(dot(N, VIEW), 0.0, 1.0);
	if (gl > 0.0) { e += COLOR.rgb * gl * (still > 0.5 ? (0.55 + 0.55 * ndv) * (0.93 + 0.07 * n3.g) : 1.0); c *= 0.25; ro = 0.18; }
	if (lay == 30 && n.b < 0.14 && D < 260.0) { // windows
		vec2 g = u * vec2(16.0, 8.0), id = floor(g), f = fract(g); f = vec2((f.x - 0.07) / 0.86, clamp((f.y - 0.112) / 0.857, 0.0, 1.0)); vec3 d = vec3(-vt.x * 16.0 / ts, -vt.y * 8.0 / ts, vt.z / 3.6); float r = h12(id + 31.0); vec3 lit = a.rgb * n.a; vec3 ro2 = room(clamp(f, 0.0, 1.0), d, id, n.a > 0.02 ? lit : vec3(0.012, 0.016, 0.022));
		if (r > 0.72 && n.a > 0.02) ro2 = lit * 0.55 * (0.75 + 0.25 * sin(f.x * 70.0)) * smoothstep(-0.02, 0.02, f.y - 0.1); // a curtain
		e = mix(ro2 * 1.9, lit * 1.1, smoothstep(120.0, 260.0, D)) * (1.0 - fxs.z); c = vec3(0.02); ro = 0.05; me = 0.0; sp = 0.75; NN = N; }
	float bump = length(fwidth(NN)); ro = sqrt(clamp(ro * ro + min(bump * bump * 0.35, 0.16), 0.0, 1.0)); // no glitter from tiny bumps
	float fr = pow(1.0 - ndv, 3.0); e += rimc.rgb * fr * fxs.w + vec3(1.0, 0.75, 0.5) * fxs.x * (0.15 + fr);
#ifdef SKINNY
	SSS_STRENGTH = 0.55; SSS_TRANSMITTANCE_COLOR = vec4(0.85, 0.22, 0.12, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.03; SSS_TRANSMITTANCE_BOOST = 0.1; ro = clamp(ro * 0.85 - 0.04 + n3.b * 0.10, 0.28, 0.8); sp = 0.42; c = mix(c, c * vec3(1.10, 0.90, 0.86), smoothstep(0.55, 0.8, n1.b) * 0.4);
#endif
#ifdef CUT
	c *= 0.80 + 0.40 * own; if (lay == 13 || lay == 14) { ao = mix(0.35, 1.0, smoothstep(1.0, 0.45, UV.y)); c *= mix(0.55, 1.12, 1.0 - UV.y); NN = normalize(mix(NN, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.6)); }
	BACKLIGHT = c * vec3(0.75, 0.85, 0.45); ro = mix(0.62, 0.30, wet); sp = 0.35;
#endif
	if (fxs.y > 0.0) { float s = texture(noi, SCREEN_UV * 3.0 + TIME * 0.05).r; if (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5) < fxs.y * 0.93) discard; e += rimc.rgb * fr * 1.5 * fxs.y * s; }
	NORMAL = NN; ALBEDO = c; ROUGHNESS = ro; METALLIC = clamp(me, 0.0, 1.0); SPECULAR = sp; EMISSION = e; AO = ao; AO_LIGHT_AFFECT = 0.35;
}
