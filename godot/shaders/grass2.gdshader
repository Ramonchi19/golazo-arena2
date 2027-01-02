// Pasto estilo Strikers (22 nov, medido contra la referencia del estadio de la jungla): verde olivo-amarillento poco saturado,
// hojitas finas en diagonal, ondas grandes pintadas (bandas claras/oscuras), el diseño de la arena muy tenue (como las cuadrículas
// de la referencia) y líneas blanco hueso. Sombras definidas y oscuras.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/inc/una_pasada.gdshaderinc"
uniform sampler2D g1 : filter_linear_mipmap_anisotropic;
uniform sampler2D hojas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pintada : source_color, filter_linear_mipmap_anisotropic;   // cancha pintada completa (22 nov)
uniform bool usa_pintada = false;
// pasto con textura real repetida (22 nov, Volcán): tinte + franjas + emblema podado + orilla con sombra y brillo de lava
uniform bool usa_tile = false;
uniform sampler2D tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D emblema : filter_linear_mipmap;
uniform vec3 tinte : source_color = vec3(0.5, 0.56, 0.24);
uniform float tile_m = 3.0;
uniform vec3 tile_avg = vec3(0.58, 0.69, 0.33);   // color medio del tile (para normalizar)
uniform vec3 grava_col : source_color = vec3(0.8);
uniform float grava_k = 0.0;   // franja de grava gris pegada al bordo (desierto)
uniform float emb_k = 0.28;
uniform float seco_k = 0.0;    // Volcán: el pasto se tuesta conservando el dibujo (usa el mismo canal verde y nieve_col)
uniform float nieve_k = 0.0;   // manchas de nieve: canal verde del patrón (tundra)
uniform vec3 nieve_col : source_color = vec3(0.9, 0.95, 1.0);
uniform float borde_k = 0.45;
uniform vec3 lava_col : source_color = vec3(1.0, 0.45, 0.12);
uniform float lava_k = 0.0;
uniform float centro_k = 0.08;
uniform float esquina_k = 0.0;
uniform vec3 rojo_col : source_color = vec3(1.0, 0.35, 0.12);
uniform float rojo_k = 0.0;          // reflejo rojo del fuego/lava cerca de las orillas y del lado de la cámara
uniform vec4 tor[4];                 // antorchas (xyz) y su fuerza (w)
uniform int tor_n = 0;
uniform float cerca_k = 1.0;   // luz de los reflectores detrás de la cámara: lo cercano más claro
uniform float lejos_k = 1.0;
float sd_cancha(vec2 q){ vec2 b = vec2(32.0, 16.0) - vec2(7.0); vec2 d = abs(q) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 7.0; }
uniform sampler2D pelusa : filter_linear_mipmap, repeat_enable;   // pelusa fina visible desde la cámara
uniform float pelusa_m = 1.1;
uniform float pelusa_k = 0.5;
uniform vec3 brillo_col : source_color = vec3(0.86, 0.84, 0.42);  // brillo amarillento del pasto a contraluz
uniform float brillo_k = 0.34;
uniform float poda_k = 0.045;    // franjas de podado que cambian con el ángulo
uniform float poda_m = 8.0;
uniform vec3 c_base : source_color = vec3(0.57, 0.66, 0.26);
uniform vec3 c_onda : source_color = vec3(0.50, 0.60, 0.22);   // banda oscura de las ondas
uniform vec3 c_line : source_color = vec3(0.90, 0.92, 0.84);
uniform float diseno = 0.06;    // qué tanto se nota el diseño de la arena
uniform float grano = 0.16;     // hojitas
uniform float ondas = 1.0;
uniform float hoja_m = 21.0;     // metros por repetición de la textura de hojas
uniform vec2 grosor = vec2(0.0011, 0.0016);
uniform vec3 amb : source_color = vec3(0.55, 0.60, 0.70);
uniform float amb_k = 0.52;
uniform vec3 sol : source_color = vec3(1.0, 0.96, 0.86);
uniform float sol_k = 0.6;
// v308: que el pasto no se vea plano (comparado con la referencia): orillas más oscuras, franjas anchas de corte con verde
// profundo, menos amarillo limón, grano fino que se ve de lejos y sombras más marcadas. Valen para todas las arenas.
uniform float vin_k = 0.0;      // oscurecer orillas y fondos de la cancha
uniform float franja_k = 0.0;   // franjas anchas de podado (a lo ancho)
uniform float franja_m = 4.0;    // metros por franja
uniform float verde_k = 1.0;     // 1 = pasto (las franjas oscuras tiran a verde, menos amarillo); 0 = arena/tierra
uniform float amarillo_k = 0.0; // quitarle amarillo limón
uniform float grano_f = 0.0;    // grano fino visible desde la cámara
uniform float sombra_k = 0.0;   // cuánto de la luz ambiente pasa al sol: sombras más oscuras sin cambiar el brillo general
uniform float emb_suave = 1.0;
// v309: color del pasto por zonas (como la referencia): las zonas claras van a un oliva cálido y las oscuras a verde.
// pinta_k 0 = como antes; 1 = color nuevo. Se conserva el detalle (hojitas, luz) del tile.
uniform float pinta_k = 0.0;
uniform vec3 col_claro : source_color = vec3(0.55, 0.50, 0.33);
uniform vec3 col_oscuro : source_color = vec3(0.40, 0.45, 0.25);
uniform float osc_k = 1.0;
// v309b: retoque suave sobre el pasto actual: quitar un poco de saturación y girar el tono un poco hacia el verde
uniform float desat_k = 0.0;    // 0..1
uniform float verde_g = 0.0;    // + verde, - rojo (0..0.15)
uniform float luz_m = 1.0;   // cuánto más oscuro y verde se ve el dibujo   // dibujo de la arena más sutil para que no pelee con las franjas
#include "res://shaders/inc/media_luna.gdshaderinc"
uniform bool fino = false;
uniform sampler2D fibra : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 pasto_a : source_color = vec3(0.5);   // franja clara
uniform vec3 pasto_b : source_color = vec3(0.4);   // franja oscura y dibujo
uniform float fibra_m = 5.0;
uniform float fibra_k = 0.5;
uniform float pozo_k = 0.0;     // v364: noche con reflectores sobre las porterías: el centro queda esta fracción más oscuro
uniform float tono_k = 1.0;     // v365: cuánto cambia de tono cada mata
uniform float capa2 = 0.4;      // v365: peso de la segunda capa girada (menos = se ven más las matitas)
uniform float filo_k = 0.35;    // v367: filito claro en la orilla del corte (0 = mancha limpia)
uniform float emb_p = 1.0;      // v366: qué tan despeinada sale la orilla del dibujo
uniform float linea_p = 1.0;    // v365: pelusa en la orilla de las líneas
uniform float orilla_l = 0.0;   // v364: ancho (m) de la línea de afuera
uniform float horno = 0.0;   // v400: 1 = se está fotografiando desde arriba: sin lo que depende de la cámara
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float lin(vec2 uv){ return textureLod(g1, uv, 0.0).g; }
float banda(float v, float a, float b){ return smoothstep(a - 0.12, a + 0.12, v) * (1.0 - smoothstep(b - 0.12, b + 0.12, v)); }
void fragment() {
	vec2 p = wp.xz;
	vec3 c;
	float h = 0.5;
	float glow = 0.0; vec3 rojo_g = vec3(0.0);
	vec2 desp = vec2(0.0); float fl = 0.5;
	if (fino) {
		// dos capas de hojitas (la segunda girada) para que no se note la repetición; x del mundo = hacia el fondo de la pantalla
		vec3 f1 = texture(fibra, vec2(p.y, p.x) / fibra_m).rgb; vec3 f2 = texture(fibra, mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * vec2(p.y, p.x) / (fibra_m * 1.63) + 0.37).rgb;
		fl = mix(f1.r, f2.r, capa2); float tono = (mix(f1.g, f2.g, capa2) - 0.5) * tono_k; float mata = texture(fibra, vec2(p.y, p.x) / 23.0).b - 0.5;
		// las orillas del corte y de las líneas salen despeinadas: se leen corridas según la hojita
		float dd = (texture(fibra, vec2(p.y, p.x) / 2.6).r - 0.5); desp = vec2(dd * 0.30 / 68.4, dd * 0.22 / 35.2);
		vec2 ue = UV + desp * emb_p; float e = texture(emblema, ue).r; float e2 = texture(emblema, ue + vec2(0.0, 0.16 / 35.2)).r; float e3 = texture(emblema, ue + vec2(0.16 / 68.4, 0.0)).r;
		float cl = clamp((e - 0.20) / 0.60, 0.0, 1.0);
		c = mix(pasto_b, pasto_a, cl);
		c *= 1.0 + filo_k * clamp(abs(e - e2) + abs(e - e3), 0.0, 0.4);                 // filito claro en la orilla del corte
		c *= 1.0 + fibra_k * (fl - 0.5) * 2.0;
		c *= vec3(1.0 + tono * 0.34 + mata * 0.10, 1.0 + mata * 0.05, 1.0 - tono * 0.30);  // unas hojas más secas, otras más verdes
		h = fl;
		float sd = sd_cancha(p);
		c = mix(c, grava_col * (0.80 + 0.36 * fl), grava_k * smoothstep(-0.95, -0.8, sd + dd * 0.12));
		c *= 1.0 - borde_k * smoothstep(-2.2, 0.0, sd);
		c *= (1.0 + centro_k * (1.0 - clamp(length(p / vec2(30.0, 15.0)), 0.0, 1.0))) * (1.0 - esquina_k * smoothstep(0.55, 1.35, length(p / vec2(32.0, 16.0))));
		if (nieve_k > 0.0) { float nv = smoothstep(0.30, 0.70, texture(emblema, UV + desp * 1.5).g + dd * 0.35) * nieve_k; c = mix(c, nieve_col * (0.84 + 0.22 * fl), nv); }
		if (seco_k > 0.0) { float nv = smoothstep(0.24, 0.80, texture(emblema, UV).g + dd * 0.10) * seco_k; c = mix(c, nieve_col * c / max(pasto_a, vec3(0.02)), nv); }
		c *= mix(cerca_k, lejos_k, horno > 0.5 ? 0.0 : smoothstep(28.0, 72.0, length(CAMERA_POSITION_WORLD - wp)));
		glow = exp(min(sd, 0.0) / 3.0) * lava_k; rojo_g = rojo_col * smoothstep(0.55, 1.2, length(p / vec2(32.0, 16.0))) * rojo_k;
		for (int i = 0; i < 4; i++) { if (i >= tor_n) break; float dt = length(p - tor[i].xz); glow += tor[i].w * exp(-dt * dt / 9.0) * (0.85 + 0.15 * sin(TIME * 17.0 + float(i) * 2.1)); }
	} else if (usa_tile) {
		vec2 q2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
		vec3 t1 = texture(tile, p / tile_m).rgb; vec3 t2 = texture(tile, q2 / (tile_m * 1.9) + 0.37).rgb;
		vec3 tx = (t1 * 0.62 + t2 * 0.38) / tile_avg;
		c = tinte * mix(vec3(1.0), tx, 0.9);
		h = clamp(dot(tx, vec3(0.33)) * 0.5, 0.0, 1.0);
		float e = texture(emblema, UV).r;   // patrón podado: 0.5 = neutro, más claro/oscuro
		c *= 1.0 + emb_k * emb_suave * (e - 0.5) * 2.0 * (1.0 - pinta_k);
		if (pinta_k > 0.0) {
			float det = dot(tx, vec3(0.333));                     // detalle del pasto (≈1 en promedio)
			float dw = clamp((0.5 - e) * 2.0 * osc_k, 0.0, 1.0);    // zona oscura del dibujo
			float lw = clamp((e - 0.5) * 2.0, 0.0, 1.0);           // zona clara
			vec3 nc = mix(col_claro, col_oscuro, dw) * (1.0 + 0.12 * lw) * mix(1.0, det, 0.75);
			c = mix(c, nc, pinta_k);
		}
		if (nieve_k > 0.0) { float nv = smoothstep(0.35, 0.75, texture(emblema, UV).g) * nieve_k; c = mix(c, nieve_col * (0.9 + 0.12 * dot(tx, vec3(0.33))), nv); }
		float sd = sd_cancha(p);
		c = mix(c, grava_col * mix(vec3(1.0), tx, 0.7) * (0.92 + 0.16 * fract(sin(dot(floor(p * 14.0), vec2(12.9, 78.2))) * 43758.5)), grava_k * smoothstep(-0.95, -0.8, sd));
		c *= 1.0 - borde_k * smoothstep(-1.3, 0.0, sd);   // sombra pegada a la reja
		c *= 1.0 + centro_k * (1.0 - clamp(length(p / vec2(30.0, 15.0)), 0.0, 1.0));
		c *= 1.0 - esquina_k * smoothstep(0.85, 1.35, length(p / vec2(32.0, 16.0)));
		c *= mix(cerca_k, lejos_k, horno > 0.5 ? 0.0 : smoothstep(28.0, 72.0, length(CAMERA_POSITION_WORLD - wp)));
		glow = exp(min(sd, 0.0) / 3.0) * lava_k;
		float rj = smoothstep(0.55, 1.2, length(p / vec2(32.0, 16.0))) ;
		rojo_g = rojo_col * rj * rojo_k;
		for (int i = 0; i < 4; i++) { if (i >= tor_n) break; float dd = length(p - tor[i].xz); glow += tor[i].w * exp(-dd * dd / 9.0) * (0.85 + 0.15 * sin(TIME * 17.0 + float(i) * 2.1)); }
	} else if (usa_pintada) {
		c = texture(pintada, UV).rgb;
		vec3 pz = texture(pelusa, p / pelusa_m).rgb * 0.6 + texture(pelusa, p / (pelusa_m * 0.43) + 0.31).rgb * 0.4;
		c *= mix(vec3(1.0), pz * 2.0, pelusa_k);
		h = dot(pz, vec3(0.33));
	} else {
	// ondas grandes: líneas curvas que cruzan la cancha a lo ancho cada ~9 m (como las de la referencia), bandas oscuras con borde suave
	float f = p.x * 0.56 + 2.3 * sin(p.y * 0.115 + p.x * 0.07) + 0.6 * sin(p.y * 0.33 + p.x * 0.11 + 1.7);
	float w1 = sin(f);
	float o = smoothstep(0.42, 0.8, w1) * (1.0 - smoothstep(0.93, 1.0, w1) * 0.3) * (0.65 + 0.35 * sin(p.x * 0.13 + p.y * 0.05));
	c = mix(c_base, c_onda, o * ondas);
	// franja más clara junto a cada onda
	c *= 1.0 + 0.07 * smoothstep(0.3, 0.8, sin(f - 1.15)) * (1.0 - o);
	// diseño de la arena (franjas/cuadros/grabado), tenue
	float r = textureLod(g1, UV, 2.0).r;
	c *= 1.0 + diseno * (smoothstep(0.43, 0.57, r) * 2.0 - 1.0);
	// hojitas: dos escalas para que no se note la repetición
	// matas de pasto en abanico (como las de la referencia)
	vec3 tx = texture(hojas, p / hoja_m).rgb;
	h = dot(tx, vec3(0.33));
	c *= mix(vec3(1.0), tx * 2.0, grano);
	}
	// v308: franjas, orillas, grano y menos amarillo
	if (!fino) {
		float fr = smoothstep(0.42, 0.58, abs(fract(p.x / (franja_m * 2.0)) - 0.5) * 2.0);   // 0 = franja clara, 1 = oscura
		vec3 osc = mix(vec3(0.86), vec3(0.80, 0.90, 0.80), verde_k);
		c *= mix(vec3(1.0 + franja_k * 0.35), mix(vec3(1.0), osc, franja_k / 0.11 * 0.9), fr);
		float vg = length(p / vec2(29.0, 15.5));
		c *= 1.0 - vin_k * smoothstep(0.55, 1.15, vg);
		vec2 gc = floor(p * 5.0);
		float gn = fract(sin(dot(gc, vec2(12.9898, 78.233))) * 43758.5453) + fract(sin(dot(floor(p * 1.7), vec2(39.3, 11.7))) * 24634.63);
		c *= 1.0 + grano_f * (gn - 1.0);
		float yel = clamp((c.r + c.g) * 0.5 - c.b, 0.0, 1.0) * verde_k;
		c.r *= 1.0 - amarillo_k * yel * 1.6; c.b *= 1.0 + amarillo_k * yel * 0.8;
	}
	if (desat_k > 0.0 || verde_g != 0.0 || luz_m != 1.0) {
		float lm = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(c, vec3(lm), desat_k);
		c *= vec3(1.0 - verde_g, 1.0 + verde_g * 0.35, 1.0 + verde_g * 0.6) * luz_m;
	}
	// líneas
	vec2 d = grosor;
	vec2 UVL = UV + desp * 0.55 * linea_p;
	float ln = lin(UVL);
	ln = max(ln, max(max(lin(UVL + vec2(d.x, 0.0)), lin(UVL - vec2(d.x, 0.0))), max(lin(UVL + vec2(0.0, d.y)), lin(UVL - vec2(0.0, d.y)))));
	ln = smoothstep(0.25, 0.65, ln);
	ln = max(ln, media_luna(p));
	if (orilla_l > 0.0) { if (sd_cancha(p) > 0.05) discard; float so = sd_cancha(p) + (fl - 0.5) * 0.16 * linea_p; ln = max(ln, smoothstep(-orilla_l - 0.05, -orilla_l + 0.05, so)); }
	if (pozo_k > 0.0) { vec2 pz = vec2((abs(p.x) - 23.0) / 15.0, p.y / 17.0); float f = exp(-dot(pz, pz) * 1.15); c *= mix(vec3(1.0 - pozo_k), vec3(1.04, 1.0, 0.90), f); }
	c = mix(c, c_line * (0.96 + 0.08 * h) * (pozo_k > 0.0 ? mix(1.0 - pozo_k * 0.45, 1.0, exp(-dot(vec2((abs(p.x) - 23.0) / 15.0, p.y / 17.0), vec2((abs(p.x) - 23.0) / 15.0, p.y / 17.0)))) : 1.0), ln * (fino ? 0.80 + 0.14 * fl : 0.92));
	// brillo según el ángulo de la vista (más amarillo y claro hacia lo lejos) y franjas de podado que alternan claro/oscuro
	float graz = horno > 0.5 ? 0.0 : 1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	float st = mod(floor((p.x + 64.0) / poda_m), 2.0) * 2.0 - 1.0;
	c *= 1.0 + poda_k * st * (0.35 + 2.0 * graz) * (1.0 - ln);
	vec3 br = brillo_col * brillo_k * smoothstep(0.02, 0.5, graz) * (1.0 + 0.6 * st * poda_k * 4.0);
	ALBEDO = c;
	EMISSION = c * amb * amb_k * (1.0 - sombra_k) + br * c * (1.0 - ln * 0.7) + lava_col * glow * c * 1.4 + (usa_tile || fino ? rojo_g * c * 1.4 : vec3(0.0));
	v_emi = EMISSION; v_nie = horno > 0.5 ? 0.0 : up_nie(length(VERTEX)); v_som = up_fija((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += up_sol(ALBEDO * sol * (sol_k + sombra_k * amb_k / 0.75) * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION);
}
