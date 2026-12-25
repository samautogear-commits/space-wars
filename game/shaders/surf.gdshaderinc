uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform vec4 cover = vec4(1.0, 1.0, 1.0, 0.0); // snow, dust or ash that lies on top of things: colour, how much
uniform float wet = 0.0;
instance uniform vec4 fxs = vec4(0.0, 0.0, 0.0, 0.0); // x flash of a hit, y cloak, z burnt, w light round the edge
instance uniform vec4 rimc : source_color = vec4(0.5, 0.8, 1.0, 1.0);
const float METAL[38] = float[](0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,.9,0.,0.,.8,.25,.65,.12,.55,.7,0.,.3,.1,0.,.95,0.,.35,.35,.3);
varying flat int lay; varying float gl; varying vec3 wp; varying vec3 wn;
void vertex() { lay = int(UV2.x + 0.5); gl = UV2.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec4 a = texture(tex, vec3(UV, float(lay))); vec4 n = texture(nrm, vec3(UV, float(lay)));
#ifdef CUT
	if (a.a < 0.4) discard;
#endif
	vec3 N = normalize(NORMAL); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	vec3 p2 = cross(dp2, N), p1 = cross(N, dp1); vec3 T = p2 * du1.x + p1 * du2.x, B = p2 * du1.y + p1 * du2.y; float im = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-14));
	vec2 q = (n.xy * 2.0 - 1.0); vec3 M = vec3(q, sqrt(max(1.0 - dot(q, q), 0.05)));
	NORMAL = normalize(T * im * M.x + B * im * M.y + N * M.z);
	if (lay == 19) { a.rgb = mix(a.rgb, vec3(0.93), 0.75); NORMAL = normalize(mix(NORMAL, N, 0.7)); }
	vec3 c = a.rgb * COLOR.rgb; float me = METAL[lay]; float ro = clamp(n.b, 0.06, 1.0);
	float up = clamp(wn.y, 0.0, 1.0); float nz = texture(noi, wp.xz * 0.11).g;
	float sn = cover.a * smoothstep(0.45, 0.8, up + (nz - 0.5) * 0.7); c = mix(c, cover.rgb * (0.85 + nz * 0.2), sn); ro = mix(ro, 0.85, sn); me *= 1.0 - sn;
	float w = wet * (1.0 - sn) * (0.4 + 0.6 * smoothstep(0.35, 0.65, nz)); c *= 1.0 - w * 0.35 * (1.0 - me); ro = mix(ro, 0.12, w * 0.75);
	c = mix(c, vec3(0.02, 0.018, 0.016), fxs.z * (0.55 + 0.45 * nz));
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; SPECULAR = 0.5;
	vec3 e = a.rgb * n.a * 2.4 * (1.0 - fxs.z) + COLOR.rgb * max(gl, 0.0);
	float fr = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
	e += rimc.rgb * fr * fxs.w + vec3(1.0, 0.75, 0.5) * fxs.x * (0.15 + fr);
#ifdef SKINNY
	SSS_STRENGTH = 0.35;
#endif
#ifdef CUT
	BACKLIGHT = c * 0.55; ROUGHNESS = 0.75;
#endif
	if (fxs.y > 0.0) { float s = texture(noi, SCREEN_UV * 3.0 + TIME * 0.05).r; if (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5) < fxs.y * 0.93) discard; e += rimc.rgb * fr * 1.5 * fxs.y * s; }
	EMISSION = e;
}
