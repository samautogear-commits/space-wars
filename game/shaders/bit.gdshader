shader_type particles;
// sparks, fire, smoke: each keeps the size, speed and colour it was thrown with
uniform vec3 grav = vec3(0.0); uniform float damp = 0.0; uniform vec3 sz = vec3(1.0); uniform float streak = 0.0; uniform float tumble = 0.0; uniform float fade = 1.0;
float h(uint n) { n = (n ^ 61u) ^ (n >> 16u); n *= 9u; n = n ^ (n >> 4u); n *= 0x27d4eb2du; n = n ^ (n >> 15u); return float(n) / 4294967295.0; }
void start() {
	float r = h(NUMBER + RANDOM_SEED), r2 = h(NUMBER * 7u + RANDOM_SEED + 3u);
	USERDATA1 = vec4(length(TRANSFORM[0].xyz), 1.0 - r * 0.45, r2, 0.0); USERDATA2 = COLOR;
	CUSTOM = vec4(streak > 0.5 ? 0.0 : r * 6.283, 0.0, 0.0, 0.0);
	if (tumble > 0.5) { vec3 a = normalize(vec3(r - 0.5, r2 - 0.4, h(NUMBER * 13u) - 0.5)); USERDATA3 = vec4(a, 4.0 + r * 14.0); }
}
void process() {
	USERDATA1.w += DELTA; float t = USERDATA1.w / (LIFETIME * USERDATA1.y);
	if (t >= 1.0) { ACTIVE = false; }
	VELOCITY += grav * DELTA; VELOCITY *= exp(-damp * DELTA);
	float k = t < 0.5 ? mix(sz.x, sz.y, t * 2.0) : mix(sz.y, sz.z, t * 2.0 - 1.0); float s = max(USERDATA1.x * k, 0.0005);
	if (streak > 0.5) { vec3 v = VELOCITY; float l = length(v); vec3 y = l > 0.01 ? v / l : vec3(0.0, 1.0, 0.0); vec3 x = normalize(cross(y, abs(y.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))); TRANSFORM[0].xyz = x * s; TRANSFORM[1].xyz = y * s * (1.0 + min(l * 0.45, 7.0)); TRANSFORM[2].xyz = cross(x, y) * s; }
	else if (tumble > 0.5) { float a = USERDATA1.w * USERDATA3.w; vec3 n = USERDATA3.xyz; float c = cos(a), q = sin(a), o = 1.0 - c;
		TRANSFORM[0].xyz = vec3(c + n.x * n.x * o, n.y * n.x * o + n.z * q, n.z * n.x * o - n.y * q) * s; TRANSFORM[1].xyz = vec3(n.x * n.y * o - n.z * q, c + n.y * n.y * o, n.z * n.y * o + n.x * q) * s; TRANSFORM[2].xyz = vec3(n.x * n.z * o + n.y * q, n.y * n.z * o - n.x * q, c + n.z * n.z * o) * s; }
	else { TRANSFORM[0].xyz = vec3(s, 0.0, 0.0); TRANSFORM[1].xyz = vec3(0.0, s, 0.0); TRANSFORM[2].xyz = vec3(0.0, 0.0, s); CUSTOM.x += (USERDATA1.z - 0.5) * DELTA; }
	CUSTOM.y = t; CUSTOM.z = USERDATA1.z; COLOR = USERDATA2; COLOR.a *= mix(1.0, 1.0 - t * t, fade);
}
