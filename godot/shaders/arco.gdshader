// v396: rayos del balón al piso. Listón que mira a la cámara; UV.x = ancho, UV.y = largo, COLOR.a = fuerza
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.5, 0.85, 1.0);
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float al = smoothstep(0.30, 0.10, x); float re = pow(1.0 - x, 2.2) * 0.75; float k = COLOR.a; ALBEDO = (vec3(1.0) * al + col * re) * k; ALPHA = (al * 0.9 + re * 0.35) * k; }
