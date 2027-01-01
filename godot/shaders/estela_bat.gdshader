// v401: rastro muy tenue de cada murciélago. UV.x ancho (0..1), UV.y = hora en que pasó; COLOR.a = qué tanto se marca. Se afina y se borra con la edad
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tono = vec3(0.46, 0.04, 0.13); uniform float fuerza = 0.36; uniform float ahora = 0.0; uniform float dura = 0.34; varying float q_;
void vertex() { float e = clamp((ahora - UV.y) / dura, 0.0, 1.0); q_ = (1.0 - e) * smoothstep(0.02, 0.14, e) * COLOR.a; }
void fragment() { float e = clamp((ahora - UV.y) / dura, 0.0, 1.0); float x = abs(UV.x - 0.5) * 2.0 / max(1.0 - e, 0.05); if (x > 1.0) discard; ALBEDO = tono; ALPHA = q_ * fuerza * (1.0 - x * x); }
