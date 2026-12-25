shader_type sky;
// sky of every world: air, sun, clouds that drift, stars, a planet with a ring, clouds between the stars, flashes of a far battle
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.1, 0.2, 0.45); uniform vec3 hor : source_color = vec3(0.6, 0.7, 0.8); uniform vec3 low : source_color = vec3(0.2, 0.2, 0.25);
uniform vec3 sunc : source_color = vec3(1.0, 0.9, 0.7); uniform float cloud = 0.4; uniform vec3 cloudc : source_color = vec3(1.0); uniform float stars = 0.0; uniform vec3 neb : source_color = vec3(0.2, 0.1, 0.4); uniform vec3 neb2 : source_color = vec3(0.0, 0.3, 0.4);
uniform vec4 planet = vec4(0.4, 0.35, -0.8, 0.0); uniform vec3 pcol : source_color = vec3(0.6, 0.5, 0.4); uniform vec3 pcol2 : source_color = vec3(0.3, 0.4, 0.5); uniform float ring = 0.0; uniform float war = 0.5;
float h13(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float tri(vec3 d, float s) { vec3 w = pow(abs(d), vec3(4.0)); w /= w.x + w.y + w.z; return texture(noi, d.yz * s).g * w.x + texture(noi, d.xz * s).g * w.y + texture(noi, d.xy * s).g * w.z; }
void sky() {
	vec3 d = EYEDIR; float y = d.y; vec3 sd = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.3, 0.5, 0.4);
	float sp = step(0.5, stars) * step(cloud, -0.5); // deep space
	vec3 c = mix(hor, top, pow(clamp(y, 0.0, 1.0), 0.5)); c = mix(c, low, smoothstep(0.0, -0.25, y) * (1.0 - sp));
	float sdt = max(dot(d, sd), 0.0); if (sp > 0.5) c = top;
	if (stars > 0.0) { float k = stars * mix(smoothstep(0.0, 0.3, y), 1.0, sp);
		vec3 q = d * 160.0; vec3 id = floor(q); float r = h13(id); vec3 f = fract(q) - 0.5; float s = step(0.985, r) * smoothstep(0.42, 0.0, length(f)) * (0.4 + 3.0 * fract(r * 991.0)); c += mix(vec3(1.0, 0.8, 0.6), vec3(0.7, 0.85, 1.0), fract(r * 77.0)) * s * k;
		float n = tri(d + 0.2, 0.35), n2 = tri(d.zxy, 0.8); float cl = smoothstep(0.48, 0.85, n * 0.7 + n2 * 0.4); c += (neb * cl + neb2 * smoothstep(0.5, 0.9, n2) * 0.5) * k * 0.9; c += neb * pow(n * n2, 2.0) * k; }
	if (planet.w > 0.0) { vec3 pd = normalize(planet.xyz); float co = dot(d, pd); float cr = cos(planet.w); vec3 ux = normalize(cross(pd, vec3(0.2, 1.0, 0.1))), uy = cross(ux, pd); vec2 q = vec2(dot(d, ux), dot(d, uy)) / sin(planet.w); float r2 = dot(q, q);
		float air = mix(0.55, 0.0, sp) * smoothstep(0.5, 0.0, y);
		if (co > 0.0 && r2 < 1.0) { float z = sqrt(1.0 - r2); vec3 n = normalize(ux * q.x + uy * q.y - pd * z); float lit = clamp(dot(n, sd) * 1.3 + 0.12, 0.0, 1.0); vec2 u = vec2(atan(q.x, z) * 0.35 + 0.3 + TIME * 0.0004, q.y * 0.5); float b = texture(noi, vec2(u.x, u.y * 2.2)).g, b2 = texture(noi, u * vec2(1.0, 6.0)).g; vec3 pc = mix(pcol, pcol2, smoothstep(0.35, 0.65, b * 0.6 + b2 * 0.4)); pc = mix(pc, vec3(0.95), smoothstep(0.42, 0.78, texture(noi, u * 1.3 + 0.4).g * 0.42 + texture(noi, u * vec2(3.1, 4.3) + b * 0.05).g * 0.33 + texture(noi, u * vec2(8.0, 11.0)).g * 0.25) * 0.55); vec3 pl = pc * lit * 1.2 + mix(pcol2, vec3(0.5, 0.7, 1.0), 0.5) * pow(1.0 - z, 3.0) * (lit + 0.1); c = mix(pl, c, air); if (sp < 0.5) c += hor * 0.15; }
		else if (co > 0.0) c += mix(pcol2, vec3(0.4, 0.6, 1.0), 0.5) * exp(-(sqrt(r2) - 1.0) * 14.0) * 0.35;
		if (ring > 0.0 && co > 0.0) { vec2 e = vec2(q.x * 0.94 + q.y * 0.34, (q.y * 0.94 - q.x * 0.34) * 4.2); float rr = length(e); bool front = e.y < 0.0; if (rr > 1.35 && rr < 2.3 && (front || r2 > 1.0)) { float b = texture(noi, vec2(rr * 0.9, 0.3)).g; c = mix(c, mix(pcol, vec3(0.9, 0.85, 0.75), 0.5) * (0.5 + b), smoothstep(1.35, 1.45, rr) * smoothstep(2.3, 2.1, rr) * (0.25 + 0.6 * b) * ring * (1.0 - air)); } } }
	c += sunc * (pow(sdt, 1800.0) * 26.0 + pow(sdt, 90.0) * 0.45 + pow(sdt, 9.0) * 0.16 * (1.0 - sp));
	if (cloud > 0.0 && y > 0.01) { vec2 u = d.xz / (y + 0.12) * 0.11; float n = texture(noi, u + TIME * 0.0011).g * 0.6 + texture(noi, u * 2.7 - TIME * 0.0016).g * 0.28 + texture(noi, u * 7.1 + TIME * 0.002).a * 0.12; float k = smoothstep(0.72 - cloud * 0.45, 0.92 - cloud * 0.35, n); float th = smoothstep(0.5, 1.0, n); vec3 cc = cloudc * mix(0.95, 0.55, th * cloud) + sunc * pow(sdt, 5.0) * 0.5 * (1.0 - th); c = mix(c, cc * mix(vec3(1.0), hor, 0.35), k * smoothstep(0.01, 0.16, y) * 0.92); }
	if (war > 0.0) { for (int i = 0; i < 3; i++) { float t = TIME * (0.7 + float(i) * 0.31) + float(i) * 7.3; float id = floor(t); float a = h13(vec3(id, float(i), 3.0)) * 6.283; vec3 p = normalize(vec3(cos(a), mix(0.10 + 0.35 * h13(vec3(id, 5.0, float(i))), h13(vec3(id, 9.0, 1.0)) - 0.4, sp), sin(a))); float k = pow(max(dot(d, p), 0.0), 5000.0); float f = fract(t); c += mix(vec3(1.0, 0.6, 0.3), vec3(0.4, 0.8, 1.0), step(0.6, h13(vec3(id, 1.0, 2.0)))) * k * exp(-f * 5.0) * 6.0 * war; } }
	COLOR = c;
}
