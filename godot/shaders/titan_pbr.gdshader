// Material de los titanes con luz real (v307, calidad alta): el sol de la arena con sus sombras (también sobre el propio cuerpo),
// pliegues oscuros (oclusión por vértice), y cada parte con su material: piel con luz que se transparenta, tela mate con tejido y
// brillo de pelusa en las orillas, botas y plástico con brillo. Ambiente, faroles y contorno siguen saliendo de la luz de cada arena.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;

#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 hemi_sky : source_color = vec3(0.863, 0.863, 0.918);
uniform vec3 hemi_ground : source_color = vec3(0.549, 0.604, 0.29);
uniform float hemi_i = 0.399;
uniform vec3 sun_col : source_color = vec3(1.0, 0.824, 0.627);
uniform float sun_i = 0.703;
uniform vec3 sun_dir = vec3(0.77, 0.51, -0.38);   // hacia el sol (mundo)
uniform float shade = 0.64;
uniform float spec = 0.07;
uniform float rim = 0.2;
uniform vec3 rim_col = vec3(1.0, 0.93, 0.8);
uniform float sat = 1.05;
// uniforme de equipo (se aplica sobre la máscara azul/blanca de la textura)
uniform sampler2D kit_mask : filter_nearest;
uniform sampler2D kit_tex : source_color, filter_linear;
uniform vec4 kit_box = vec4(0.0);   // x0, x1, y0 (abajo del torso), y1 (arriba)
uniform float kit_ref = 0.35;
uniform float kit_knee = -1e9;
uniform vec3 kit_short : source_color = vec3(0.18, 0.48, 1.0);
uniform vec3 kit_sock : source_color = vec3(0.18, 0.48, 1.0);
uniform float kit_on = 0.0;
uniform vec3 boot_col : source_color = vec3(0.1);
uniform float boot_on = 0.0;
uniform vec3 flash = vec3(0.0);
uniform float model_h = 2.0;      // alto del modelo en sus unidades (para el tamaño del tejido)
uniform float ao_k = 1.0;
uniform float hielo = 0.0;   // v333: congelado (todo el cuerpo se vuelve de hielo)
varying float z_skin; varying float z_cloth; varying float z_gloss;
varying float vao;   // golpe/brillo del juego (emisivo)

uniform vec4 pl_pos[8]; uniform vec4 pl_col[8]; uniform int pl_n = 0;
vec3 pl_sum(vec3 p, vec3 n){ vec3 s = vec3(0.0); for (int i = 0; i < 8; i++){ if (i >= pl_n) break; vec3 d = pl_pos[i].xyz - p; float L = length(d); float f = pl_pos[i].w > 0.0 ? pow(clamp(1.0 - L / pl_pos[i].w, 0.0, 1.0), pl_col[i].w) : 1.0; s += pl_col[i].rgb * f * max(dot(n, d / max(L, 1e-4)), 0.0); } return s; }
varying vec3 plv;
varying vec3 vkp;
varying vec3 vkn;
varying float vliso;   // v361: 1 = normal, .5 = orilla del short (sin número), 0 = forro de la cintura
varying vec3 wn;

void vertex() {
	// posición de reposo (antes de la animación) guardada en CUSTOM0: el uniforme se proyecta sobre el reposo, como en la web
	vliso = COLOR.a; vkp = CUSTOM0.xyz; vkn = vec3(0.0, 0.0, CUSTOM0.w);
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vao = COLOR.r;
	plv = pl_sum((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(wn));
}

vec3 to_lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = max(mix(vec3(l), c, sat), vec3(0.0));
	float tela = 0.0; float bota = 0.0;
	if (kit_on > 0.5) {
		vec4 km = texture(kit_mask, UV);
		float inT = step(kit_box.z, vkp.y) * step(vkp.y, kit_box.w + 0.04);
		float inS = step(vkp.y, kit_knee) * step(kit_knee * 0.3, vkp.y);
		float m = max(km.r * step(vkp.y, kit_box.w + 0.06), km.g * max(inT, inS));
		if (m > 0.5) {
			float lum = pow(max(dot(c, vec3(0.299, 0.587, 0.114)), 0.0), 0.4545);
			float shd = km.r > 0.5 ? clamp(lum / kit_ref, 0.5, 1.3) : clamp(lum / 0.88, 0.5, 1.15);
			vec3 col;
			if (vkp.y < kit_box.z || (vliso < 0.75 && km.r > 0.5)) { col = vkp.y > kit_knee ? kit_short : kit_sock; }
			else {
				float u = clamp((vkp.x - kit_box.x) / (kit_box.y - kit_box.x), 0.0, 1.0);
				float v = clamp((vkp.y - kit_box.z) / (kit_box.w - kit_box.z), 0.0, 1.0);
				float bk = step(vkn.z, 0.0);
				col = texture(kit_tex, vec2(mix(u * 0.5, 0.5 + (1.0 - u) * 0.5, bk), 1.0 - v)).rgb;
			}
			c = col * shd; tela = 1.0;
		}
		if (boot_on > 0.5 && vkp.y < kit_knee * 0.36) {
			float l2 = dot(c, vec3(0.299, 0.587, 0.114));
			if (l2 < 0.3 && m < 0.5) { c = boot_col * (0.45 + l2 * 2.2); bota = 1.0; }
		}
	}
	// gzSat (en lineal, como la web con la luz nueva)
	float l3 = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l3), c, 1.25);
	c = clamp((c - 0.5) * 1.08 + 0.5, 0.0, 1.0);
	// zonas: piel (tonos cálidos sin uniforme), tela (uniforme), brillante (botas)
	float mxc = max(c.r, max(c.g, c.b)); float mnc = min(c.r, min(c.g, c.b)); float satc = (mxc - mnc) / max(mxc, 0.001);
	float piel = (1.0 - tela) * (1.0 - bota) * step(c.b, c.g) * step(c.g, c.r) * smoothstep(0.12, 0.25, satc) * (1.0 - smoothstep(0.7, 0.85, satc)) * smoothstep(0.03, 0.08, mxc);
	z_skin = piel; z_cloth = tela; z_gloss = bota;
	// tejido de la tela: relieve con las derivadas de pantalla (no necesita tangentes); se apaga solo cuando está lejos
	vec3 N0 = normalize(NORMAL);
	if (tela > 0.5) {
		float f = 340.0 / model_h;
		vec3 q = vkp * f;
		float h = (sin(q.x * 6.2832) * sin(q.y * 6.2832) + 0.35 * sin((q.x + q.z) * 3.1416)) * 0.5;
		float lod = 1.0 - smoothstep(0.25, 0.6, fwidth(q.x) + fwidth(q.y));
		vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX); float hx = dFdx(h) * lod; float hy = dFdy(h) * lod;
		vec3 r1 = cross(dpy, N0); vec3 r2 = cross(N0, dpx); float det = dot(dpx, r1);
		if (abs(det) > 1e-9) N0 = normalize(abs(det) * N0 - sign(det) * (hx * r1 + hy * r2) * 0.0006);
	}
	NORMAL = N0;
	float ao = mix(1.0, pow(clamp(vao * 1.1, 0.0, 1.0), 1.6), ao_k);
	vec3 N = normalize(wn);
	vec3 hemi = mix(hemi_ground, hemi_sky, 0.5 * N.y + 0.5) * hemi_i;
	vec3 Nv = N0; vec3 V = normalize(VIEW);
	float fr = 1.0 - clamp(dot(Nv, V), 0.0, 1.0);
	if (hielo > 0.0) {
		float lu = dot(c, vec3(0.299, 0.587, 0.114));
		vec3 ice = mix(vec3(0.22, 0.52, 0.9), vec3(0.72, 0.9, 1.0), smoothstep(0.05, 0.75, lu));
		vec3 qq = vkp * (60.0 / model_h);
		float esc = fract(sin(dot(floor(qq), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float esc2 = fract(sin(dot(floor(qq * 2.7), vec3(39.3, 11.1, 71.7))) * 24634.63);
		ice = mix(ice, vec3(0.95, 0.99, 1.0), step(0.78, esc) * 0.5 + step(0.86, esc2) * 0.3);   // escarcha blanca en manchitas
		c = mix(c, ice, hielo);
	}
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.62, 0.45, piel), 0.9, tela) * (1.0 - 0.6 * bota);
	// ambiente (cielo/suelo de la arena) con pliegues oscuros + faroles + contorno de luz + golpe
	float w = clamp(dot(N, normalize(sun_dir)) * 0.5 + 0.5, 0.0, 1.0);
	EMISSION = c * (hemi * ao * mix(shade * 0.8, 1.05, smoothstep(0.3, 0.8, w)) + plv * ao) + rim_col * rim * smoothstep(0.0, 0.4, vliso) * pow(fr, 3.0) * mix(1.0, 1.25, tela) + flash;
	if (hielo > 0.0) {   // brillitos que titilan sobre el hielo
		vec3 qg = vkp * (90.0 / model_h);
		float gl = fract(sin(dot(floor(qg), vec3(7.13, 157.1, 113.7))) * 43758.5453);
		float tw = step(0.985, gl) * (0.5 + 0.5 * sin(TIME * 6.0 + gl * 80.0));
		EMISSION = mix(EMISSION, EMISSION * 1.15 + vec3(0.05, 0.1, 0.16), hielo) + vec3(1.0) * tw * hielo * 1.4;
	}
	v_emi = EMISSION; v_nie = up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(wn));
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 s = sun_col * sun_i * ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) s = LIGHT_COLOR * ATTENUATION / PI;
	// piel: luz que envuelve y se pone cálida en el borde de la sombra
	float wrap = clamp((nl + 0.4) / 1.4, 0.0, 1.0);
	float lam = max(nl, 0.0);
	float d = mix(lam, wrap, z_skin);
	vec3 sss = vec3(0.35, 0.08, 0.02) * z_skin * clamp(1.0 - abs(nl) * 2.5, 0.0, 1.0);
	// contraste de luz principal (como el toon de la web, más suave)
	d *= mix(shade, 1.1, smoothstep(-0.2, 0.6, nl));
	vec3 dl = s * (d + sss);
	// tela: pelusa que se ilumina en las orillas
	float vn = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	dl += s * z_cloth * pow(1.0 - vn, 4.0) * 0.45 * clamp(nl + 0.5, 0.0, 1.0);
	// brillo: piel suave, botas/plástico marcado
	vec3 H = normalize(LIGHT + VIEW);
	float shp = mix(18.0, 110.0, z_gloss);
	float sp = pow(max(dot(NORMAL, H), 0.0), shp) * (spec * 2.0 + z_skin * 0.12 + z_gloss * 0.55) * (1.0 - z_cloth * 0.85);
	SPECULAR_LIGHT += LIGHT_IS_DIRECTIONAL ? up_sol(ALBEDO * dl + s * sp * lam) : ALBEDO * dl + s * sp * lam;
}
