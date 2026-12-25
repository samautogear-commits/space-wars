shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture;
uniform sampler2D mir : filter_linear, repeat_disable; uniform float mirk = 0.0;
uniform vec3 deep : source_color = vec3(0.01, 0.10, 0.14); uniform vec3 shallow : source_color = vec3(0.08, 0.45, 0.45); uniform float glow = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.y += (sin(wp.x * 0.23 + TIME * 1.1) + sin(wp.z * 0.31 - TIME * 0.9)) * 0.09; }
void fragment() {
	vec2 u = wp.xz; vec2 g = (texture(noi, u * 0.05 + TIME * 0.012).ga + texture(noi, u.yx * 0.11 - TIME * 0.02).ga + texture(noi, u * 0.31 + TIME * 0.04).ga * 0.6 - 1.3) * 0.55;
	vec3 n = normalize(vec3(g.x, 1.0, g.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0); float dd = max(VERTEX.z - v.z / v.w, 0.0); vec2 s = SCREEN_UV + g * 0.04 * clamp(dd, 0.0, 1.0);
	vec3 b = texture(scr, s).rgb; float k = 1.0 - exp(-dd * 0.22); float fr = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float foam = smoothstep(0.9, 0.0, dd + (texture(noi, u * 0.2 + TIME * 0.03).g - 0.5) * 1.4) * smoothstep(0.35, 0.7, texture(noi, u * 0.7).b);
	vec3 c = mix(b * mix(vec3(1.0), shallow * 2.0, clamp(dd * 0.3, 0.0, 1.0)), mix(shallow, deep, k), k);
	ALBEDO = vec3(foam * 0.8); EMISSION = c * (1.0 - fr) * (1.0 - foam) * 0.75 + deep * glow;
	if (mirk > 0.0) EMISSION += texture(mir, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) * vec2(-1.0, 1.0) + vec2(1.0, 0.0) + g * 0.05).rgb * fr * mirk;
	ROUGHNESS = 0.05 + foam * 0.7; SPECULAR = 0.5; METALLIC = 0.0;
}
