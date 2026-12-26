// luz del muro sobre el pasto (v343): franja acostada pegada a la línea. UV.y = 0 en la línea .. 1 hacia la cancha
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0);
uniform float fuerza = 0.42;
void fragment() { float k = pow(1.0 - UV.y, 2.2); ALBEDO = col * (0.9 + 0.1 * sin(UV.x * 0.35 - TIME * 0.8)); ALPHA = k * fuerza; }
