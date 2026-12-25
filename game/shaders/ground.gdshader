shader_type spatial;
// the ground: four surfaces, mixed by the colours of the corners; water throws its light on what lies under it
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform vec4 ls = vec4(4.0, 3.0, 10.0, 2.0);
uniform vec3 t0 = vec3(1.0); uniform vec3 t1 = vec3(1.0); uniform vec3 t2 = vec3(1.0); uniform vec3 t3 = vec3(1.0);
uniform float water = -999.0; uniform float wet = 0.0; uniform float spark = 0.0; uniform float melt = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void look(float l, vec3 t, out vec4 c, out vec4 n, float fade) {
	vec2 u = wp.xz * 0.22; vec3 a = texture(tex, vec3(u, l)).rgb, b = texture(tex, vec3(u.yx * 0.231 + 0.37, l)).rgb;
	n = texture(nrm, vec3(u, l)); float h = n.b; c = vec4(mix(a, b, 0.25 + fade * 0.5) * t, 1.0 - h); if (l == 7.0) c.a = dot(a, vec3(0.3)); }
void fragment() {
	float d = length(VERTEX); float fade = smoothstep(20.0, 110.0, d); vec4 c0, c1, c2, c3, n0, n1, n2, n3;
	look(ls.x, t0, c0, n0, fade); look(ls.y, t1, c1, n1, fade); look(ls.z, t2, c2, n2, fade); look(ls.w, t3, c3, n3, fade);
	float nz = texture(noi, wp.xz * 0.035).g; vec4 w = COLOR; w = max(w + (vec4(c0.a, c1.a, c2.a, c3.a) - 0.3) * 0.45 * step(vec4(0.01), w) + (nz - 0.5) * 0.35 * step(vec4(0.01), w), 0.0); w = pow(w, vec4(2.5)); w /= max(w.x + w.y + w.z + w.w, 1e-4);
	vec3 c = c0.rgb * w.x + c1.rgb * w.y + c2.rgb * w.z + c3.rgb * w.w; vec4 n = n0 * w.x + n1 * w.y + n2 * w.z + n3 * w.w;
	c *= 0.80 + 0.4 * texture(noi, wp.xz * 0.006).g; float ro = n.b;
	vec2 q = (n.xy * 2.0 - 1.0) * (1.0 - fade * 0.7); vec3 N = normalize(NORMAL); vec3 X = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz); X = normalize(X - N * dot(X, N)); vec3 Z = cross(X, N);
	float pud = wet * smoothstep(0.52, 0.66, texture(noi, wp.xz * 0.05 + 0.3).g) * smoothstep(0.9, 0.98, (INV_VIEW_MATRIX * vec4(N, 0.0)).y);
	q *= 1.0 - pud; NORMAL = normalize(X * q.x + Z * q.y + N * sqrt(max(1.0 - dot(q, q), 0.1)));
	c *= 1.0 - wet * 0.30 - pud * 0.25; ro = mix(ro * (1.0 - wet * 0.35), 0.04, pud);
	vec3 e = vec3(0.0); float lava = (ls.x == 7.0 ? w.x : 0.0) + (ls.y == 7.0 ? w.y : 0.0) + (ls.z == 7.0 ? w.z : 0.0) + (ls.w == 7.0 ? w.w : 0.0);
	if (lava > 0.0) { float hot = max(c.r - 0.35, 0.0); e = c * hot * lava * 5.0 * (0.8 + 0.2 * sin(TIME * 0.7 + wp.x * 0.1)); }
	if (spark > 0.0) { float s = texture(noi, wp.xz * 7.3).a * texture(noi, wp.xz * 5.1 + VIEW.xy * 0.6).a; e += vec3(0.9, 0.95, 1.0) * smoothstep(0.62, 0.8, s) * spark * (1.0 - fade); }
	if (wp.y < water) { float k = clamp((water - wp.y) * 0.8, 0.0, 1.0); vec2 u = wp.xz * 0.12; float ca = min(texture(noi, u + TIME * 0.02).r, texture(noi, u * 1.3 - TIME * 0.017).r); ca = pow(smoothstep(0.35, 0.95, ca), 2.0); c *= mix(vec3(1.0), vec3(0.45, 0.8, 0.85), k); e += vec3(0.5, 0.9, 0.9) * ca * 0.55 * k * exp(-(water - wp.y) * 0.25); ro = 0.5; }
	ALBEDO = c; ROUGHNESS = clamp(ro, 0.04, 1.0); SPECULAR = 0.4; EMISSION = e;
}
