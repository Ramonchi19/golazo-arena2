// v398: granos de arena que saltan y caen; todo lo mueve la gráfica. Instancia: lugar; INSTANCE_CUSTOM = velocidad xyz, w azar
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled, shadows_disabled, fog_disabled;
uniform float t = 0.0; uniform float vida = 1.3; uniform vec3 arena : source_color = vec3(0.87, 0.68, 0.38); uniform float tam = 0.085; uniform vec2 rango = vec2(0.62, 0.62);
varying float z_; varying float a_;
void vertex() {
	vec3 v = INSTANCE_CUSTOM.xyz; z_ = INSTANCE_CUSTOM.w; float dr = 1.5; float e = (1.0 - exp(-dr * t)) / dr; vec3 o = MODEL_MATRIX[3].xyz; vec3 p = o + v * e; p.y += -11.0 * t * t; 
	vec3 vv = v * exp(-dr * t); vv.y -= 22.0 * t; float q = step(0.04, p.y); p.y = max(p.y, 0.04); a_ = 1.0 - smoothstep(vida * 0.72, vida, t + z_ * 0.2);
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec2 d = (VIEW_MATRIX * vec4(vv, 0.0)).xy; float l = length(d); d = l > 0.01 ? d / l : vec2(0.0, 1.0); float s = tam * (0.55 + 1.3 * z_ * z_) * a_;
	vec2 m = d * VERTEX.y * (1.0 + q * min(l * 0.10, 1.6)) + vec2(-d.y, d.x) * VERTEX.x; POSITION = PROJECTION_MATRIX * vec4(c + vec3(m * s * 2.0, 0.0), 1.0);
}
void fragment() { vec2 u = UV * 2.0 - 1.0; if (dot(u, u) > 1.0) discard; ALBEDO = arena * (rango.x + rango.y * fract(z_ * 7.3)) * (0.86 + 0.20 * -u.y); }
