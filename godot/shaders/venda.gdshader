// v398: vendas: tela con orillas deshilachadas y vueltas marcadas. UV.x ancho, UV.y largo en metros, COLOR.r luz, COLOR.a fuerza
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tela : source_color = vec3(0.96, 0.85, 0.62);
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float d = h(vec2(floor(UV.y * 26.0), step(0.5, UV.x))); if (x > 0.86 + 0.14 * d) discard; float hi = 0.97 + 0.05 * sin(UV.y * 60.0); ALBEDO = tela * COLOR.r * hi * mix(1.0, 0.72, smoothstep(0.55, 0.9, x)); ALPHA = COLOR.a; }
