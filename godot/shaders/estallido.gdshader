// v355: estallido del golpe: estrella de picos disparejos que crece de golpe, se quema desde el centro y se deshace en pedazos
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float k = 0.0;            // 0 nace, 1 ya no hay
uniform float semilla = 0.0;
uniform float picos = 9.0;
uniform float calor = 1.0;        // 1 fuerte (blanco y naranja), menos = más tibio
uniform vec2 hacia = vec2(0.0);   // lado (en pantalla) hacia donde salió el golpe: ahí los picos son más largos
uniform float adelanto = 2.0;
void vertex() {
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; vec3 v = c + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	vec4 p = PROJECTION_MATRIX * vec4(v, 1.0); vec4 q = PROJECTION_MATRIX * vec4(v * (1.0 - adelanto / length(v)), 1.0); p.z = q.z / q.w * p.w; POSITION = p;
}
float az(float n) { return fract(sin(n * 12.9898 + semilla * 3.71) * 43758.5453); }
float az2(vec2 n) { return fract(sin(dot(n, vec2(12.9898, 78.233)) + semilla) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az2(i), az2(i + vec2(1, 0)), f.x), mix(az2(i + vec2(0, 1)), az2(i + vec2(1, 1)), f.x), f.y); }
float pico(float a, float n, float s, float fino) { float x = a * n + s; float i = mod(floor(x), n); float f = abs(fract(x) - 0.5 - (az(i + s) - 0.5) * 0.35) * 2.0; return mix(0.42, 1.0, az(i * 1.7 + s + 5.0)) * pow(clamp(1.0 - f, 0.0, 1.0), fino); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float r = length(p); vec2 u = p / max(r, 1e-4);
	float n1 = ruido(p * 4.0 + semilla - u * k * 1.6); float n2 = ruido(p * 10.0 - semilla - u * k * 3.0); float n3 = ruido(p * 23.0 + semilla * 2.0 - u * k * 5.0);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5 + (n2 - 0.5) * 0.030 + (n3 - 0.5) * 0.012;      // lenguas torcidas, no picos de regla
	float e = max(pico(a, picos, semilla, 1.7), pico(a, picos + 5.0, semilla + 7.3, 1.3) * 0.72);
	e = (0.20 + 0.78 * e) * (0.76 + 0.24 * dot(u, hacia)) * (0.84 + 0.32 * n2); float g = 1.0 - pow(1.0 - min(k * 3.8 + 0.34, 1.0), 3.0); e *= g;
	float q = r / max(e, 0.01); float dentro = smoothstep(1.0, 0.80, q + (n3 - 0.5) * 0.25); q = clamp(q, 0.0, 1.0);
	float v = q * 0.40 + n1 * 0.30 + n2 * 0.20 + n3 * 0.10; float corte = (k - 0.12) * 1.02;        // se quema desde el centro, en girones
	float vive = smoothstep(corte - 0.01, corte + 0.07, v); float A = dentro * vive; float orilla = 1.0 - smoothstep(0.0, 0.16, v - corte);
	float h = 1.18 - k * 0.62 - q * 0.44 + (n2 - 0.5) * 0.42 - orilla * 0.30 * step(0.12, k); h *= mix(0.88, 1.0, calor);
	vec3 c = mix(vec3(0.80, 0.16, 0.02), vec3(1.0, 0.45, 0.05), smoothstep(0.0, 0.26, h)); c = mix(c, vec3(1.0, 0.82, 0.25), smoothstep(0.26, 0.58, h)); c = mix(c, vec3(1.0, 0.99, 0.90), smoothstep(0.56, 0.86, h));
	float halo = pow(clamp(1.0 - r / max(0.62 * g, 0.01), 0.0, 1.0), 2.0) * pow(1.0 - k, 1.5) * 0.55;   // resplandor pegado al fuego
	ALBEDO = pow(c, vec3(2.2)) * A * 1.25 + vec3(1.0, 0.42, 0.10) * halo * (1.0 - A); ALPHA = A * (0.75 + 0.25 * smoothstep(0.1, 0.4, h));
}
