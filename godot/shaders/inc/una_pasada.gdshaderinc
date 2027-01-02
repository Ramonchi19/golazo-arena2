// v398: el sol con sombra obliga a Godot a dibujar cada cosa DOS veces (una con la luz de ambiente y otra con el sol, sumadas ya en pantalla).
// Aquí se hace la misma suma en una sola pasada, para que el color salga igual.
global uniform float una_pasada;
global uniform sampler2D sombra_fija : filter_nearest, repeat_disable;   // qué tan lejos del sol está lo primero que toca cada rayo (se pinta UNA vez al cargar)
global uniform mat4 sombra_fija_m;
global uniform vec4 una_niebla;     // color (lineal) y fuerza
global uniform vec4 una_niebla_r;   // empieza, termina, curva
varying vec3 v_emi; varying float v_som; varying float v_nie;
float up_nie(float d){ return una_niebla.a > 0.0 ? min(pow(smoothstep(una_niebla_r.x, una_niebla_r.y, d), una_niebla_r.z) * una_niebla.a, 0.97) : 0.0; }
float up_tap(ivec2 i, float z){ vec2 t = texelFetch(sombra_fija, i, 0).rg; return step(z, t.r + t.g / 255.0); }
float up_fija(vec3 w, vec3 n){   // 1 = le da el sol, 0 = lo tapa el escenario
	if (una_pasada < 1.5) return 1.0;
	vec3 q = (sombra_fija_m * vec4(w + n * 0.12, 1.0)).xyz; if (q.x < 0.005 || q.y < 0.005 || q.x > 0.995 || q.y > 0.995) return 1.0;
	vec2 u = q.xy * 2048.0 - 0.5; ivec2 i = ivec2(floor(u)); vec2 f = fract(u); float z = q.z - 0.0016;
	return mix(mix(up_tap(i, z), up_tap(i + ivec2(1, 0), z), f.x), mix(up_tap(i + ivec2(0, 1), z), up_tap(i + ivec2(1, 1), z), f.x), f.y);
}
vec3 up_s(vec3 c){ vec3 a = sqrt(max(c, vec3(0.0))); vec3 b = sqrt(a); vec3 d = sqrt(b); return max(0.662002687 * a + 0.684122060 * b - 0.323583601 * d - 0.0225411470 * c, vec3(0.0)); }   // puras raíces: mucho más barato que pow
vec3 up_l(vec3 c){ return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
// medido en Godot 4.7: lo que se pone en EMISSION lo pasa él por up_l antes de mostrarlo, así que en pantalla vale tal cual
vec3 up_sol(vec3 d){
	d *= v_som; if (una_pasada < 0.5) return d;
	vec3 e = up_l(v_emi); vec3 f = una_niebla.rgb * v_nie; float k = 1.0 - v_nie;   // la neblina también entraba en cada pasada por separado
	vec3 t = v_nie > 0.0 ? up_s(e * k + f) : v_emi;
	return max((up_l(t + up_s(d * k)) - f) / k - e, -e);
}
