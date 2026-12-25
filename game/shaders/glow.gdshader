shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;
// beams, bolts, blades: a white heart and a coloured edge. COLOR: colour, strength in alpha
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0); float f = abs(dot(normalize(NORMAL), VIEW)); float k = pow(f, 1.5); ALBEDO = (COLOR.rgb * 2.2 + vec3(pow(k, 5.0) * 2.6)) * COLOR.a * (0.25 + k); }
