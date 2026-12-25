// pantalla que ya trae el modelo: la transmisión solo donde su textura es negra (embona con la zona negra), el resto se descarta
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D vp : source_color, filter_linear;
uniform vec3 centro; uniform vec3 der; uniform vec3 arriba; uniform vec3 frente;
uniform float w = 5.0; uniform float h = 3.0; uniform float umbral = 0.1;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float l = dot(t, vec3(0.299, 0.587, 0.114));
	vec3 d = wp - centro;
	vec2 uv = vec2(0.5 + dot(d, der) / w, 0.5 - dot(d, arriba) / h);
	if (l > umbral || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) discard;
	ALBEDO = texture(vp, uv).rgb * 1.1;
}
