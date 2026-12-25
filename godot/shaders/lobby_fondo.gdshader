shader_type canvas_item;
// Fondo del lobby de la web (p_lobby.js): cielo, rayos que giran, sol, haces de luz, torres, colinas, piso y podio.
vec3 h(int c) { return vec3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0; }
float ell(vec2 p, vec2 c, vec2 r) { return length((p - c) / r); }
float eld(vec2 p, vec2 c, vec2 r) { vec2 e = (p - c) / r; float l = length(e); return (l - 1.0) / max(length(e / r) / max(l, 1e-4), 1e-5); }
float sdb(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
vec3 over(vec3 c, vec3 f, float a) { return mix(c, f, clamp(a, 0.0, 1.0)); }
void haz(inout vec3 c, vec2 p, vec2 O, float a1, float a2) {
	float t = 0.5 - 0.5 * cos(PI * TIME / 7.0);
	float an = radians(mix(a1, a2, t));
	vec2 d = p - O; vec2 l = vec2(d.x * cos(an) + d.y * sin(an), -d.x * sin(an) + d.y * cos(an));
	float v = -l.y;
	if (v < 0.0 || v > 900.0) return;
	float hw = mix(15.6, 130.0, v / 900.0);
	float ins = clamp(hw - abs(l.x) + 0.5, 0.0, 1.0);
	c = over(c, vec3(1.0, 0.941, 0.706), 0.28 * (1.0 - v / 720.0) * ins);
}
void torre(inout vec3 c, vec2 p, float x) {
	c = over(c, h(0x2a0f38), clamp(0.5 - sdb(p - vec2(x + 8.0, 450.0), vec2(8.0, 120.0), 4.0), 0.0, 1.0));
	float dl = sdb(p - vec2(x - 34.0 + 42.0, 304.0 + 17.0), vec2(42.0, 17.0), 6.0);
	c = over(c, vec3(1.0, 0.902, 0.549), 0.55 * (1.0 - smoothstep(18.0 - 20.0, 18.0 + 20.0, dl)));
	vec3 lg = mix(h(0xfffbe0), h(0xffd65a), clamp((p.y - 304.0) / 34.0, 0.0, 1.0));
	c = over(c, lg, clamp(0.5 - dl, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * vec2(1600.0, 900.0);
	float g = (p.y + 60.0) / 1020.0;
	vec3 c = g < 0.28 ? mix(h(0x1a1050), h(0x4a1a7a), g / 0.28) : g < 0.55 ? mix(h(0x4a1a7a), h(0xb03a7a), (g - 0.28) / 0.27)
		: g < 0.78 ? mix(h(0xb03a7a), h(0xff7a45), (g - 0.55) / 0.23) : mix(h(0xff7a45), h(0xffb35a), (g - 0.78) / 0.22);
	c = over(c, vec3(1.0), 0.18 * (1.0 - smoothstep(0.0, 0.7, ell(p, vec2(800.0, 348.0), vec2(1204.0, 612.0)))));
	c = over(c, vec3(0.0, 0.0, 0.078), 0.55 * (1.0 - smoothstep(0.0, 0.6, ell(p, vec2(800.0, 1164.0), vec2(2064.0, 816.0)))));
	// rayos (repeating-conic 0-6° de cada 18°, girando 80 s, máscara radial)
	vec2 d = p - vec2(800.0, 640.0);
	float ang = mod(degrees(atan(d.x, -d.y)) - TIME * 4.5 + 720.0, 18.0);
	float ray = smoothstep(0.0, 0.4, ang) * (1.0 - smoothstep(5.6, 6.0, ang));
	c = over(c, vec3(1.0, 0.941, 0.784), 0.10 * ray * (1.0 - smoothstep(155.0, 933.0, length(d))));
	// sol
	float rs = length(p - vec2(800.0, 580.0));
	vec4 sc = rs < 119.0 ? vec4(mix(h(0xfff6c8), h(0xffd45a), rs / 119.0), 1.0) : vec4(mix(h(0xffd45a), vec3(1.0, 0.549, 0.235), clamp((rs - 119.0) / 158.0, 0.0, 1.0)), 1.0 - clamp((rs - 119.0) / 158.0, 0.0, 1.0));
	if (rs < 280.0) c = over(c, sc.rgb, sc.a * 0.75);
	haz(c, p, vec2(250.0, 340.0), 18.0, 34.0);
	haz(c, p, vec2(1360.0, 340.0), -34.0, -16.0);
	torre(c, p, 240.0); torre(c, p, 1350.0);
	// colinas lejanas
	if (p.y > 520.0 && p.y < 720.0) {
		vec3 lc = c;
		if (ell(p, vec2(800.0, 720.0), vec2(480.0, 110.0)) < 0.98) lc = h(0x4a1a55);
		if (ell(p, vec2(192.0, 720.0), vec2(288.0, 140.0)) < 0.98 || ell(p, vec2(1408.0, 720.0), vec2(352.0, 180.0)) < 0.98) lc = h(0x3a1446);
		c = mix(c, lc, 0.85);
	}
	// piso
	if (p.y > 580.0) {
		float t = (p.y - 580.0) / 360.0;
		vec4 pc = t < 0.18 ? vec4(h(0x3a1846), t / 0.18) : t < 0.6 ? vec4(mix(h(0x3a1846), h(0x1c0d2c), (t - 0.18) / 0.42), 1.0) : vec4(mix(h(0x1c0d2c), h(0x0e0618), (t - 0.6) / 0.4), 1.0);
		if (t < 0.18) pc.rgb = mix(vec3(0.235, 0.078, 0.275), h(0x3a1846), t / 0.18);
		c = over(c, pc.rgb, pc.a);
		c = over(c, vec3(1.0, 0.667, 0.353), 0.32 * (1.0 - clamp(ell(p, vec2(800.0, 760.0), vec2(500.0, 110.0)), 0.0, 1.0)));
	}
	// podio
	vec2 pc0 = vec2(800.0, 713.0); vec2 pr = vec2(230.0, 55.0);
	float gl = eld(p, pc0, pr);
	c = over(c, vec3(1.0, 0.588, 0.314), 0.45 * (1.0 - smoothstep(-10.0, 50.0, gl)));
	c = over(c, h(0x0a0d1c), clamp(0.5 - eld(p, pc0 + vec2(0.0, 10.0), pr), 0.0, 1.0));
	float pd = eld(p, pc0, pr);
	if (pd < 0.5) {
		float rr = length((p - vec2(800.0, 702.0)) / vec2(230.0, 55.0)) / 1.414;
		vec3 fc = mix(h(0x5a2a6a), h(0x2a1238), clamp(rr / 0.7, 0.0, 1.0));
		if (eld(p, pc0 + vec2(0.0, 8.0), pr) > 0.0 && p.y < 713.0) fc = mix(fc, vec3(1.0, 0.706, 0.471), 0.35);
		float ri = abs(eld(p, pc0, vec2(190.0, 41.0)) + 2.0);
		fc = mix(fc, vec3(1.0, 0.784, 0.471), 0.35 * clamp(2.5 - ri, 0.0, 1.0));
		fc = mix(fc, h(0x0a0d1c), clamp(pd + 3.5 + 0.5, 0.0, 1.0));
		c = over(c, fc, clamp(0.5 - pd, 0.0, 1.0));
	}
	// sombra del héroe
	c = over(c, vec3(0.0, 0.0, 0.078), 0.55 * (1.0 - clamp(ell(p, vec2(800.0, 707.0), vec2(170.0, 25.0)), 0.0, 1.0)));
	COLOR = vec4(c, 1.0);
}
