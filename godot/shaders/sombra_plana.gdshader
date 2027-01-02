// v398: sombra del titán sobre el pasto: su misma malla aplastada en el piso siguiendo al sol. Nítida y sin dibujar el estadio dos veces.
// El "stencil" evita que donde se enciman dos partes salga más oscuro.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
stencil_mode read, write, compare_not_equal, 7;
uniform vec3 sol = vec3(0.4, 0.8, 0.3);
uniform float oscura = 0.7;
void vertex(){ VERTEX.xz -= sol.xz / max(sol.y, 0.2) * max(VERTEX.y - 0.055, 0.0); VERTEX.y = 0.055; }
void fragment(){ ALBEDO = vec3(0.0); ALPHA = oscura; }
