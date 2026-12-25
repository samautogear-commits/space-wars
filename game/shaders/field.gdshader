shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// energy shields and holograms
uniform sampler2D noi : filter_linear_mipmap, repeat_enable; uniform sampler2D dep : hint_depth_texture;
instance uniform vec4 col : source_color = vec4(0.3, 0.7, 1.0, 1.0); instance uniform float hit = 0.0; instance uniform float kind = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() { float f = 1.0 - abs(dot(normalize(NORMAL), VIEW)); vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(dep, SCREEN_UV).r, 1.0); float dd = VERTEX.z - v.z / v.w; float edge = smoothstep(0.5, 0.0, dd);
	vec2 h = UV * vec2(26.0, 15.0); vec2 r = vec2(1.0, 1.732); vec2 a = mod(h, r) - r * 0.5, b = mod(h - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; float hx = 0.5 - max(abs(g.x), dot(abs(g), normalize(r))); float line = smoothstep(0.07, 0.0, hx);
	float n = texture(noi, op.xy * 0.2 + TIME * 0.06).g; float k = kind > 0.5 ? (0.25 + 0.3 * step(0.5, fract(op.y * 14.0 - TIME * 1.5)) + f * 0.8) : pow(f, 2.0) * 0.8 + edge * 0.9 + line * (0.12 + 0.5 * n * n) + hit * (0.5 + line) + 0.04;
	ALBEDO = col.rgb * k * col.a * 1.5; }
