#[compute]
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D img;
layout(set = 0, binding = 1) uniform sampler2D src;
layout(set = 0, binding = 2) uniform sampler2D dep;
layout(set = 0, binding = 3, std140) uniform P {
	mat4 ip;       // clip to view
	mat4 pr;       // view to clip
	mat4 back;     // view now to clip of the last picture
	vec4 size;     // width, height, pass, time
	vec4 a;        // sharpen, vignette, contact shadow, motion blur
	vec4 b;        // light shafts, under water, hurt, warmth
	vec4 sun;      // direction to the sun in view space, strength
	vec4 sunc;     // colour of the shafts
	vec4 grade;    // contrast of the shadows, tint of the shadows, tint of the lights, saturation
	vec4 hot[8];   // heat and shock waves: x y on the picture, radius, strength (negative: a ring)
	vec4 hotd[8];  // distance from the eye
	vec4 lens;     // colour edges, halo, grain, speed blur
	vec4 lo;       // colour that the shadows lean to
	vec4 hi;       // colour that the lights lean to
};
vec3 pos(vec2 u, float z){ vec4 v = ip * vec4(u * 2.0 - 1.0, z, 1.0); return v.xyz / v.w; }
float ign(vec2 p){ return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
float wave(vec2 p){ return sin(p.x + sin(p.y * 1.3)) * sin(p.y - sin(p.x * 0.7)); }
void main(){
	ivec2 q = ivec2(gl_GlobalInvocationID.xy); if(q.x >= int(size.x) || q.y >= int(size.y)) return;
	vec2 px = 1.0 / size.xy; vec2 u = (vec2(q) + 0.5) * px; float T = size.w;
	float z = textureLod(dep, u, 0.0).r; vec3 vp = z > 0.0 ? pos(u, z) : vec3(0.0, 0.0, -9000.0); float asp = size.x / size.y;
	vec2 o = vec2(0.0); float hotw = 0.0;
	if(b.y > 0.0){ o += vec2(sin(u.y * 19.0 + T * 1.7) + sin(u.y * 43.0 - T * 2.3) * 0.4, cos(u.x * 23.0 + T * 1.4)) * 0.0026 * b.y; }
	for(int i = 0; i < 8; i++){ if(hot[i].w == 0.0) continue; vec2 d = (u - hot[i].xy) * vec2(asp, 1.0); float r = length(d) / max(hot[i].z, 0.001); if(r > 1.0 || -vp.z < hotd[i].x - 0.6) continue;
		if(hot[i].w > 0.0){ float f = (1.0 - r * r); vec2 w = vec2(d.x, d.y) / hot[i].z; o += vec2(wave(vec2(w.x * 6.0, w.y * 5.0 + T * 7.0) + hotd[i].x), wave(vec2(w.y * 7.0 + T * 9.0, w.x * 5.0))) * f * f * 0.0075 * hot[i].w; }
		else { float f = smoothstep(1.0, 0.82, r) * smoothstep(0.55, 0.85, r); o -= normalize(d + 1e-5) * f * 0.030 * -hot[i].w / vec2(asp, 1.0); } }
	vec2 s = clamp(u + o, px, 1.0 - px); vec3 c = textureLod(src, s, 0.0).rgb;
	if(lens.x > 0.0){ vec2 k = (u - 0.5); k *= dot(k, k) * lens.x * 0.016; c.r = textureLod(src, clamp(s + k, px, 1.0 - px), 0.0).r; c.b = textureLod(src, clamp(s - k, px, 1.0 - px), 0.0).b; }
	if(a.w > 0.0 && z > 0.0){ vec4 h = back * vec4(vp, 1.0); vec2 v = (u - (h.xy / h.w * 0.5 + 0.5)) * a.w; v *= smoothstep(3.0, 9.0, -vp.z); float l = length(v); if(l > 0.009) v *= 0.009 / l; if(l > 0.0008){ float j = ign(vec2(q)) - 0.5; vec3 m = c; for(int i = 1; i < 8; i++) m += textureLod(src, clamp(s - v * ((float(i) + j) / 7.0 - 0.5), px, 1.0 - px), 0.0).rgb; c = m / 8.0; } }
	if(a.x > 0.0){ vec3 n = textureLod(src, s + vec2(0, -px.y), 0.0).rgb, e = textureLod(src, s + vec2(px.x, 0), 0.0).rgb, w = textureLod(src, s - vec2(px.x, 0), 0.0).rgb, k = textureLod(src, s + vec2(0, px.y), 0.0).rgb; vec3 lo = min(c, min(min(n, e), min(w, k))), hi = max(c, max(max(n, e), max(w, k))); vec3 amt = sqrt(clamp(min(lo, 1.0 - min(hi, 1.0)) / max(hi, 1e-4), 0.0, 1.0)) * a.x; c = clamp((c - (n + e + w + k) * amt * 0.25) / max(1.0 - amt, 0.2), lo * 0.7, hi * 1.3 + 1e-4); }
	if(a.z > 0.0 && z > 0.0 && -vp.z < 34.0 && sun.w > 0.02){ // where a foot, a leaf or a stone nearly touches the ground
		float ln = 0.10 + 0.016 * -vp.z; float j = ign(vec2(q)); float hit = 0.0; vec3 st = sun.xyz * ln / 8.0; vec3 p = vp + st * (0.9 + j * 0.65) + normalize(-vp) * 0.004 * -vp.z;
		for(int i = 0; i < 8; i++){ vec4 h = pr * vec4(p, 1.0); vec2 k = h.xy / h.w * 0.5 + 0.5; if(any(lessThan(k, vec2(0.0))) || any(greaterThan(k, vec2(1.0)))) break; float zz = textureLod(dep, k, 0.0).r; if(zz > 0.0){ float g = pos(k, zz).z - p.z; if(g > 0.010 + 0.0025 * -vp.z && g < 0.10 + 0.010 * -vp.z){ hit = 1.0 - float(i) / 10.0; break; } } p += st; }
		c *= 1.0 - hit * 0.50 * a.z * sun.w * smoothstep(0.0, 0.09, min(min(u.x, 1.0 - u.x), min(u.y, 1.0 - u.y))) * smoothstep(34.0, 20.0, -vp.z); }
	if(b.x > 0.0 && sun.z < -0.05){ // shafts of light past branches, towers and clouds
		vec4 h = pr * vec4(sun.xyz * 1000.0, 1.0); vec2 sp = h.xy / h.w * 0.5 + 0.5; vec2 d = (sp - u); float l = length(d * vec2(asp, 1.0)); if(l < 1.5){ d *= min(1.0, 0.75 / max(l, 0.001)); float j = ign(vec2(q)); float g = 0.0; for(int i = 0; i < 18; i++){ vec2 k = u + d * (float(i) + j) / 18.0; if(any(lessThan(k, vec2(0.0))) || any(greaterThan(k, vec2(1.0)))) break; float zz = textureLod(dep, k, 0.0).r; vec3 cc = zz <= 0.0 ? textureLod(src, k, 0.0).rgb : vec3(0.0); g += clamp(dot(cc, vec3(0.33)) - 0.45, 0.0, 1.2) * pow(1.0 - float(i) / 18.0, 2.0); } g /= 14.0; c += sunc.rgb * g * b.x * exp(-l * 2.6) * smoothstep(-0.05, -0.4, sun.z); } }
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722)); // deep shadows lean to the cold, lights to the warm; never to black
	float dk = exp(-lum * 9.0); c = mix(c, c * lo.rgb, dk * grade.y); c = mix(c, c * hi.rgb, smoothstep(0.20, 1.1, lum) * grade.z);
	if(lens.y > 0.0){ vec3 g = vec3(0.0); float w = 0.0; for(int i = -5; i <= 5; i++){ if(i == 0) continue; float x = float(i); float k = exp(-x * x * 0.07); vec3 m = textureLod(src, clamp(s + vec2(x * 9.0 * px.x * size.y / 1080.0, 0.0), px, 1.0 - px), 0.0).rgb; g += clamp(m - 2.2, 0.0, 4.0) * k; w += k; } c += min(g / w, vec3(6.0)) * vec3(0.55, 0.75, 1.0) * 0.16 * lens.y; } c = mix(vec3(lum), c, grade.w); c += c * dk * grade.x;
	vec2 vg = (u - 0.5) * vec2(mix(1.0, asp, 0.5), 1.0); float vv = dot(vg, vg); c *= 1.0 - a.y * smoothstep(0.10, 0.62, vv); if(b.z > 0.0) c = mix(c, vec3(lum * 0.9 + 0.05, lum * 0.12, lum * 0.10), b.z * smoothstep(0.08, 0.55, vv));
	c += (ign(vec2(q) + fract(T) * 61.0) - 0.5) * 0.0022 * (0.4 + lum) * (1.0 + lens.z * 5.0);
	imageStore(img, q, vec4(clamp(c, vec3(0.0), vec3(9.0)), 1.0));
}
