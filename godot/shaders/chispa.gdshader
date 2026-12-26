// chispas alargadas: cada una estirada hacia donde vuela. COLOR = color y fuerza.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() { vec2 q = abs(UV - 0.5) * 2.0; float f = pow(1.0 - q.y, 1.6) * (1.0 - q.x * q.x); float nuc = pow(max(1.0 - q.y * 1.7, 0.0), 1.5) * f; ALBEDO = (vc.rgb * f + vec3(1.0, 0.9, 0.7) * nuc) * vc.a; }
